# Backup and Disaster Recovery Module

Creates AWS Backup vault, backup plans, and backup selections.

## Usage

```hcl
module "backup_dr" {
  source = "../modules/backup-dr"

  environment      = var.environment
  enable_backup    = var.environment == "prod"
  backup_vault_name = "production-backup"

  tags = local.common_tags
}
```

## Outputs

- `backup_vault_arn` - Backup vault ARN
- `backup_plan_name` - Backup plan name
