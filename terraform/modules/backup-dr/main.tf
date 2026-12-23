resource "aws_backup_vault" "main" {
  count = var.enable_backup ? 1 : 0
  name  = var.backup_vault_name

  kms_key_arn = aws_kms_key.backup[0].arn

  tags = var.tags
}

resource "aws_kms_key" "backup" {
  count       = var.enable_backup ? 1 : 0
  description = "KMS key for backup encryption"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "EnableAccountIAMPermissions"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "kms:*"
      Resource  = "*"
    }]
  })
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = var.tags
}

resource "aws_kms_alias" "backup" {
  count         = var.enable_backup ? 1 : 0
  name          = "alias/backup-${var.environment}"
  target_key_id = aws_kms_key.backup[0].key_id
}

resource "aws_backup_plan" "main" {
  count = var.enable_backup ? 1 : 0
  name  = var.backup_plan_name

  rule {
    rule_name         = "daily_backup"
    target_vault_name = aws_backup_vault.main[0].name
    schedule          = var.backup_schedule

    lifecycle {
      delete_after = var.retention_days
    }

    copy_action {
      destination_vault_arn = aws_backup_vault.main[0].arn
    }
  }

  tags = var.tags
}

resource "aws_backup_selection" "main" {
  count        = var.enable_backup ? 1 : 0
  name         = "backup-selection-${var.environment}"
  plan_id      = aws_backup_plan.main[0].id
  iam_role_arn = aws_iam_role.backup[0].arn

  resources = ["*"]

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "BackupRequired"
    value = "true"
  }

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "Environment"
    value = var.environment
  }
}

resource "aws_iam_role" "backup" {
  count = var.enable_backup ? 1 : 0
  name  = "aws-backup-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "backup.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "backup_policy" {
  count      = var.enable_backup ? 1 : 0
  role       = aws_iam_role.backup[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

data "aws_caller_identity" "current" {}
