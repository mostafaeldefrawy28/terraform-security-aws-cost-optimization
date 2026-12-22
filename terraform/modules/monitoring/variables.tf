variable "environment" {
  description = "Environment name"
  type        = string
}

variable "notification_email" {
  description = "Email for SNS notifications"
  type        = string
  default     = "your-email@example.com"
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}
