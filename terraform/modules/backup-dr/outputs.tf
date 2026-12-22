output "backup_vault_arn" {
  description = "Backup vault ARN"
  value       = var.enable_backup ? aws_backup_vault.main[0].arn : null
}

output "backup_vault_name" {
  description = "Backup vault name"
  value       = var.enable_backup ? aws_backup_vault.main[0].name : null
}

output "backup_plan_name" {
  description = "Backup plan name"
  value       = var.enable_backup ? aws_backup_plan.main[0].name : null
}
