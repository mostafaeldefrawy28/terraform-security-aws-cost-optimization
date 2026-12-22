variable "budget_name" {
  description = "Budget name"
  type        = string
}

variable "monthly_limit" {
  description = "Monthly spending limit (USD)"
  type        = number
  default     = 1000
}

variable "notification_email" {
  description = "Email for notifications"
  type        = string
  default     = "your-email@example.com"
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}
