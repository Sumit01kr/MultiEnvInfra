data "aws_caller_identity" "current" {}

# module "s3" {
#   source = "./modules/s3"

#   # The account ID keeps the name globally unique.
#   # The IAM roles in bootstrap/ only allow names starting with "<project>-<environment>-".
#   bucket_name = "${var.project_name}-${var.environment}-${var.bucket_suffix}-${data.aws_caller_identity.current.account_id}"

#   versioning_enabled                 = var.versioning_enabled
#   noncurrent_version_expiration_days = var.noncurrent_version_expiration_days
# }

# Each AWS account has its own default VPC, so no IDs need to be hardcoded per environment
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

module "server" {
  source = "./modules/server"

  name          = "${var.project_name}-${var.environment}-server"
  vpc_id        = data.aws_vpc.default.id
  subnet_id     = sort(data.aws_subnets.default.ids)[0]
  instance_type = var.instance_type
}
