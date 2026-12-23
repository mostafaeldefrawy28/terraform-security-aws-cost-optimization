variable "config_bucket_name" {
  description = "S3 bucket for AWS Config"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "access_log_bucket" {
  description = "S3 server access log destination with a scoped config/ delivery policy"
  type        = string
}
