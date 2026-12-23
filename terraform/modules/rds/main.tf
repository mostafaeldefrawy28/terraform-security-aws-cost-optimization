resource "random_password" "db_password" {
  length  = 32
  special = true
}

resource "aws_db_instance" "main" {
  #checkov:skip=CKV_AWS_157:Multi-AZ defaults on in prod and off in dev/staging to bound lab spend.
  #checkov:skip=CKV_AWS_293:Deletion protection is enabled in prod; disposable dev/staging databases allow intentional teardown.
  #checkov:skip=CKV_AWS_353:Database performance telemetry is deferred pending an approved workload and monitoring budget.
  #checkov:skip=CKV_AWS_118:Enhanced OS monitoring is deferred for the cost-bounded lab; review before a real production deployment.
  identifier        = "db-${var.tags["Environment"]}-${data.aws_caller_identity.current.account_id}"
  engine            = var.engine
  engine_version    = var.engine == "mysql" ? "8.0" : "14"
  instance_class    = var.instance_class
  allocated_storage = var.allocated_storage
  storage_encrypted = true
  kms_key_id        = aws_kms_key.rds.arn

  db_name  = "appdb"
  username = var.username
  password = random_password.db_password.result

  multi_az                   = var.multi_az
  publicly_accessible        = false
  auto_minor_version_upgrade = true
  storage_type               = "gp3"
  iops                       = 3000
  backup_retention_period    = var.backup_retention_days
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier  = var.skip_final_snapshot ? null : "db-final-snapshot-${formatdate("YYYY-MM-DD-hhmmss", timestamp())}"
  copy_tags_to_snapshot      = true
  deletion_protection        = var.tags["Environment"] == "prod"

  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]

  tags = merge(
    var.tags,
    {
      Name = "rds-${var.tags["Environment"]}"
    }
  )

  depends_on = [aws_kms_key.rds]
}

resource "aws_kms_key" "rds" {
  description = "KMS key for RDS encryption"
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

resource "aws_kms_alias" "rds" {
  name          = "alias/rds-${var.tags["Environment"]}"
  target_key_id = aws_kms_key.rds.key_id
}

data "aws_caller_identity" "current" {}
