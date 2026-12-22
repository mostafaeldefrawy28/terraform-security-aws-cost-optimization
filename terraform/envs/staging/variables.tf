variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "staging"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.small"
}

variable "multi_az" {
  description = "Enable Multi-AZ for RDS"
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "RDS backup retention days"
  type        = number
  default     = 14
}

variable "notification_email" {
  description = "Email for notifications"
  type        = string
  default     = "your-email@example.com"
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit (USD)"
  type        = number
  default     = 400
}

variable "cost_optimizer_dry_run" {
  description = "Cost optimizer dry-run mode"
  type        = bool
  default     = true
}
