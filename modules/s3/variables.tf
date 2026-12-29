variable "bucket_name" {
  description = "Globally unique bucket name"
  type        = string
}

variable "versioning_enabled" {
  description = "Keep old versions of overwritten or deleted objects"
  type        = bool
  default     = true
}

variable "noncurrent_version_expiration_days" {
  description = "Days to keep old object versions before deleting them"
  type        = number
  default     = 30
}
