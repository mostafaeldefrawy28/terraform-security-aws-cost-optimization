variable "bucket_name" {
  description = "Globally unique name of the access-log destination bucket"
  type        = string
}

variable "source_buckets" {
  description = "Map of access-log prefixes to authorized source bucket names"
  type        = map(string)
}

variable "tags" {
  description = "Common resource tags"
  type        = map(string)
  default     = {}
}
