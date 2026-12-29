variable "name" {
  description = "Name of the instance and its security group"
  type        = string
}

variable "vpc_id" {
  description = "VPC for the security group; must be the one that contains subnet_id"
  type        = string
}

variable "subnet_id" {
  description = "Subnet to launch the instance in"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type (x86_64)"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "AMI to use; leave null for the latest Amazon Linux 2023. Only applied when the instance is created"
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root disk size in GiB"
  type        = number
  default     = 8
}
