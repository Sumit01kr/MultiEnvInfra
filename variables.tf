variable "aws_region" {
  type    = string
  default = "ap-southeast-2"
}

variable "project_name" {
  description = "Must match project_name in bootstrap/ and PROJECT_NAME in the workflows"
  type        = string
  default     = "multienvinfra"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "bucket_suffix" {
  description = "Purpose of the bucket, used in its name"
  type        = string
  default     = "data"
}

variable "versioning_enabled" {
  type    = bool
  default = true
}

variable "noncurrent_version_expiration_days" {
  type    = number
  default = 30
}

variable "instance_type" {
  description = "EC2 instance type for the server"
  type        = string
  default     = "t3.micro"
}
