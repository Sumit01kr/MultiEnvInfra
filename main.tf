data "aws_caller_identity" "current" {}

module "s3" {
  source = "./modules/s3"

  # The account ID keeps the name globally unique.
  # The IAM roles in bootstrap/ only allow names starting with "<project>-<environment>-".
  bucket_name = "${var.project_name}-${var.environment}-${var.bucket_suffix}-${data.aws_caller_identity.current.account_id}"

  versioning_enabled                 = var.versioning_enabled
  noncurrent_version_expiration_days = var.noncurrent_version_expiration_days
}
