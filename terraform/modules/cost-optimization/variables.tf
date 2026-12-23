variable "lambda_role_arn" {
  description = "Lambda execution role ARN"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "schedule_expression" {
  description = "EventBridge schedule expression"
  type        = string
  default     = "cron(0 2 ? * * *)" # 2 AM UTC daily
}

variable "dry_run" {
  description = "Enable dry-run mode (report only)"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "lambda_log_group_name" {
  description = "Existing Lambda log group managed by the monitoring module"
  type        = string
}
