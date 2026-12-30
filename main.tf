data "aws_caller_identity" "current" {}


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
