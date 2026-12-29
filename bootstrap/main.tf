# Run once from your machine with admin credentials.
# Creates what the pipeline needs: the state bucket and the IAM roles GitHub Actions assumes.

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-southeast-2"
}

variable "project_name" {
  type    = string
  default = "multienvinfra"
}

variable "github_repo" {
  description = "Repository as it appears in GitHub's OIDC subject: OWNER@OWNER_ID/REPO@REPO_ID (see README)"
  type        = string

  validation {
    condition     = can(regex("^[^/*?]+/[^/*?]+$", var.github_repo))
    error_message = "github_repo must look like OWNER@OWNER_ID/REPO@REPO_ID, without wildcards."
  }
}

data "aws_caller_identity" "current" {}

locals {
  environments = toset(["dev", "staging", "prod"])
  oidc_host    = "token.actions.githubusercontent.com"
}

# ---------- State bucket ----------

module "state_bucket" {
  source = "../modules/s3"

  bucket_name                        = "tfstate-${var.project_name}-${data.aws_caller_identity.current.account_id}"
  noncurrent_version_expiration_days = 90
}

# ---------- GitHub OIDC (no long-lived AWS keys) ----------

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://${local.oidc_host}"
  client_id_list = ["sts.amazonaws.com"]
}

# ---------- Plan role: read-only, used by pull requests ----------

resource "aws_iam_role" "plan" {
  name = "${var.project_name}-plan"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Condition = {
        StringEquals = {
          "${local.oidc_host}:aud" = "sts.amazonaws.com"
          "${local.oidc_host}:sub" = "repo:${var.github_repo}:pull_request"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "plan" {
  name = "terraform-plan"
  role = aws_iam_role.plan.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListState"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = module.state_bucket.bucket_arn
      },
      {
        Sid      = "ReadState"
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${module.state_bucket.bucket_arn}/*"
      },
      {
        Sid      = "ReadBucketSettings"
        Effect   = "Allow"
        Action   = local.read_bucket_actions
        Resource = "arn:aws:s3:::${var.project_name}-*"
      },
    ]
  })
}

# ---------- Apply roles: one per environment, limited to that environment ----------

resource "aws_iam_role" "apply" {
  for_each = local.environments

  name = "${var.project_name}-${each.key}-apply"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Condition = {
        StringEquals = {
          "${local.oidc_host}:aud" = "sts.amazonaws.com"
          "${local.oidc_host}:sub" = "repo:${var.github_repo}:environment:${each.key}"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "apply" {
  for_each = local.environments

  name = "terraform-apply"
  role = aws_iam_role.apply[each.key].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListState"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = module.state_bucket.bucket_arn
      },
      {
        Sid      = "ReadWriteState"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${module.state_bucket.bucket_arn}/${each.key}/*"
      },
      {
        Sid      = "ReleaseStateLock"
        Effect   = "Allow"
        Action   = "s3:DeleteObject"
        Resource = "${module.state_bucket.bucket_arn}/${each.key}/*.tflock"
      },
      {
        Sid    = "ManageBuckets"
        Effect = "Allow"
        Action = concat(local.read_bucket_actions, [
          "s3:CreateBucket",
          "s3:DeleteBucket",
          "s3:DeleteBucketPolicy",
          "s3:PutBucket*",
          "s3:PutEncryptionConfiguration",
          "s3:PutLifecycleConfiguration",
          "s3:TagResource",
          "s3:UntagResource",
        ])
        Resource = "arn:aws:s3:::${var.project_name}-${each.key}-*"
      },
    ]
  })
}

locals {
  # Bucket settings only, not the objects inside
  read_bucket_actions = [
    "s3:GetAccelerateConfiguration",
    "s3:GetBucket*",
    "s3:GetEncryptionConfiguration",
    "s3:GetLifecycleConfiguration",
    "s3:GetReplicationConfiguration",
    "s3:ListBucket",
    "s3:ListTagsForResource",
  ]
}

output "aws_account_id" {
  description = "Save this as the AWS_ACCOUNT_ID repository variable in GitHub"
  value       = data.aws_caller_identity.current.account_id
}

output "state_bucket" {
  value = module.state_bucket.bucket_name
}
