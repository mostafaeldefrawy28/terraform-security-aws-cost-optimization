# ❌ INSECURE: Unencrypted RDS Database
# This configuration is intentionally insecure to demonstrate security scanning

resource "aws_db_instance" "insecure_mysql" {
  allocated_storage = 20
  engine            = "mysql"
  engine_version    = "8.0"
  instance_class    = "db.t3.micro"
  username          = "admin"
  password          = "REPLACE_ME_INSECURE_EXAMPLE"

  # ❌ NO ENCRYPTION ENABLED
  storage_encrypted = false

  # ❌ NO BACKUP RETENTION
  backup_retention_period = 0

  # ❌ Deletion protection disabled
  deletion_protection = false

  # ❌ Publicly accessible (bad!)
  publicly_accessible = true

  skip_final_snapshot = true

  tags = {
    Name = "insecure-rds"
  }
}

# Checkov will flag these issues:
# CKV_AWS_16: RDS instance is not encrypted
# CKV_AWS_17: RDS backup is not enabled
# CKV_AWS_18: RDS instance is publicly accessible

# tfsec will flag:
# aws-rds-enable-encryption-at-rest
# aws-rds-enable-deletion-protection

# Fix: See ../fixed-examples/encrypted-rds.tf
