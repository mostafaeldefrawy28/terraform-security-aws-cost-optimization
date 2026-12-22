variable "environment" {
  description = "Environment name"
  type        = string
}

variable "enable_backup" {
  description = "Enable backup vault and plans"
  type        = bool
  default     = false
}

variable "backup_vault_name" {
  description = "Backup vault name"
  type        = string
  default     = "app-backup-vault"
}

variable "backup_plan_name" {
  description = "Backup plan name"
  type        = string
  default     = "app-backup-plan"
}

variable "backup_schedule" {
  description = "Backup schedule (cron expression)"
  type        = string
  default     = "cron(0 2 ? * * *)" # 2 AM daily
}

variable "retention_days" {
  description = "Backup retention days"
  type        = number
  default     = 30
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}
