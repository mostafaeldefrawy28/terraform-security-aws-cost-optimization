variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.r5.large"
}

variable "multi_az" {
  description = "Enable Multi-AZ for RDS"
  type        = bool
  default     = true
}

variable "backup_retention_days" {
  description = "RDS backup retention days"
  type        = number
  default     = 30
}

variable "notification_email" {
  description = "Email for notifications"
  type        = string
  default     = "your-email@example.com"
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit (USD)"
  type        = number
  default     = 5000
}

variable "cost_optimizer_dry_run" {
  description = "Cost optimizer dry-run mode"
  type        = bool
  default     = true
}
