# RDS Module

Creates RDS database instances with encryption, backups, and multi-AZ support.

## Usage

```hcl
module "rds" {
  source = "../modules/rds"

  engine               = "mysql"
  instance_class       = "db.t3.micro"
  allocated_storage    = 20
  username             = "admin"
  backup_retention_days = 7
  multi_az             = false

  tags = local.common_tags
}
```

## Inputs

- `engine` - Database engine (mysql, postgres, mariadb)
- `instance_class` - RDS instance class
- `allocated_storage` - Storage size in GB
- `username` - Master username
- `backup_retention_days` - Backup retention period (default: 7)
- `multi_az` - Enable Multi-AZ (default: true for prod)
- `skip_final_snapshot` - Skip snapshot on deletion (default: false for prod, true for dev)
- `tags` - Common tags

## Outputs

- `rds_endpoint` - RDS endpoint address
- `rds_port` - RDS port
- `rds_id` - RDS instance ID
