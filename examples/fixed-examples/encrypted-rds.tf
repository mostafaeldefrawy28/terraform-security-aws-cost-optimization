# ✓ SECURE: Encrypted RDS Database

resource "aws_db_instance" "secure_mysql" {
  allocated_storage = 20
  engine            = "mysql"
  engine_version    = "8.0"
  instance_class    = "db.t3.micro"
  username          = "admin"
  password          = random_password.db_password.result

  # ✓ Encryption enabled
  storage_encrypted = true
  kms_key_id        = aws_kms_key.rds.arn

  # ✓ Backup retention enabled
  backup_retention_period   = 7
  skip_final_snapshot       = false
  final_snapshot_identifier = "mysql-final-snapshot-${formatdate("YYYY-MM-DD-hhmmss", timestamp())}"

  # ✓ Deletion protection enabled
  deletion_protection = true

  # ✓ NOT publicly accessible
  publicly_accessible = false

  # ✓ Enhanced monitoring
  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]

  tags = {
    Name = "secure-rds"
  }

  depends_on = [aws_kms_key.rds]
}

# Generate secure random password
resource "random_password" "db_password" {
  length  = 32
  special = true
}

# KMS key for encryption
resource "aws_kms_key" "rds" {
  description             = "KMS key for RDS encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = {
    Name = "rds-key"
  }
}

resource "aws_kms_alias" "rds" {
  name          = "alias/rds-key"
  target_key_id = aws_kms_key.rds.key_id
}

# ✓ All security checks pass:
# - Storage encryption enabled with KMS
# - Backup retention configured
# - Deletion protection enabled
# - Not publicly accessible
# - CloudWatch logs exported
# - Random secure password
