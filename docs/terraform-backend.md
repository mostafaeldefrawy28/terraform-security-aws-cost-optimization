# Terraform Backend: Remote State and Locking

## Overview

This project uses AWS S3 and DynamoDB to manage Terraform state remotely, enabling:

- **State Sharing** - Team members access the same infrastructure state
- **State Locking** - DynamoDB prevents concurrent modifications
- **Encryption** - S3 encryption protects sensitive data
- **Versioning** - S3 versioning enables state recovery
- **Auditability** - CloudTrail tracks state bucket access

## Architecture

```
┌─────────────────┐
│   Developer     │
│   (Local CLI)   │
└────────┬────────┘
         │
    ┌────▼────────────────┐
    │  Terraform Backend  │
    │  (S3 + DynamoDB)    │
    └────┬──────┬─────────┘
         │      │
    ┌────▼┐  ┌──▼──────┐
    │ S3  │  │ DynamoDB│
    │State│  │  Locks  │
    └─────┘  └─────────┘
```

## Backend Bootstrap (`terraform/backend/`)

### Purpose

The `backend/` directory contains the infrastructure-as-code for creating the backend itself:

- S3 bucket for state storage
- DynamoDB table for state locking
- Encryption configuration
- Versioning and lifecycle policies
- Public access blocking

### Files

- `main.tf` - S3 bucket, DynamoDB table, encryption, logging
- `variables.tf` - Configurable backend parameters
- `outputs.tf` - Backend details for reference
- `README.md` - Detailed setup instructions

### Creating the Backend

```bash
# 1. Navigate to backend directory
cd terraform/backend

# 2. Initialize with local state
terraform init

# 3. Review the plan
terraform plan

# 4. Create the backend
terraform apply

# 5. Note the S3 bucket name and DynamoDB table name
# These will be used in environment backend configurations
```

## Environment Configuration

Each environment (dev, staging, prod) has a `backend.tf.example` file:

```hcl
terraform {
  backend "s3" {
    bucket         = "terraform-state-123456789012"
    key            = "terraform/dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}
```

### Setup Steps

1. **Copy the example file:**
   ```bash
   cd terraform/envs/dev
   cp backend.tf.example backend.tf
   ```

2. **Edit backend.tf:**
   - Replace `bucket` with your S3 bucket name
   - Update `region` if different
   - Verify `dynamodb_table` name matches

3. **Initialize:**
   ```bash
   terraform init
   ```

4. **Verify:**
   ```bash
   terraform state list
   ```

## State File Structure

```
s3://terraform-state-123456789012/
├── terraform/
│   ├── dev/
│   │   └── terraform.tfstate
│   ├── staging/
│   │   └── terraform.tfstate
│   └── prod/
│       └── terraform.tfstate
└── terraform.tfstate.backup  # Manual backups
```

## Environment Isolation

Each environment maintains separate state:

| Environment | State Key | Use Case |
|-------------|-----------|----------|
| dev | `terraform/dev/terraform.tfstate` | Development/testing |
| staging | `terraform/staging/terraform.tfstate` | Pre-production validation |
| prod | `terraform/prod/terraform.tfstate` | Production infrastructure |

This isolation prevents:
- Accidental production changes
- Environment contamination
- State corruption across environments

## State Locking

### How It Works

```
Developer A wants to apply changes
    ↓
Acquires lock in DynamoDB (terraform/dev/terraform.tfstate.lock)
    ↓
Runs terraform apply
    ↓
Completes and releases lock
    ↓
Lock is available for next user
```

### Deadlock Prevention

If a lock becomes stuck (e.g., crashed process):

```bash
# View locks
aws dynamodb scan --table-name terraform-state-lock

# Force unlock (use with caution)
terraform force-unlock <LOCK_ID>
```

## Encryption and Security

### S3 Encryption

- Algorithm: AES-256 (AWS KMS optional)
- Encryption enabled by default
- Blocks public access
- Versioning enabled for recovery

### State File Contents

⚠️ **Warning:** State files may contain sensitive data:
- Database passwords
- API keys
- SSH private keys
- Resource IDs

### Best Practices

1. **Never commit state files to Git** (configured in .gitignore)
2. **Restrict S3 bucket access** (IAM policies, bucket policies)
3. **Enable versioning** for recovery
4. **Enable MFA delete** for extra protection
5. **Use S3 bucket logging** to track access
6. **Rotate credentials** regularly

## Troubleshooting

### Problem: Lock Timeout

```
Error: Error acquiring the state lock

Causes:
- Another process holds the lock
- Network connectivity issue
- DynamoDB table is throttled

Solution:
1. Check if another terraform process is running
2. Review CloudWatch logs for DynamoDB
3. Verify IAM permissions
4. If stuck, use: terraform force-unlock <LOCK_ID>
```

### Problem: State Corruption

```
Error: Failed to decode state

Cause: State file corrupted or encryption key issues

Solution:
1. Restore from S3 versioning: aws s3api get-object --bucket <BUCKET> --key terraform/dev/terraform.tfstate --version-id <VERSION_ID> terraform.tfstate
2. Restore from backup
3. Rebuild state: terraform refresh
```

### Problem: Permission Denied

```
Error: AccessDenied when accessing S3

Cause: IAM policy missing S3 or DynamoDB permissions

Solution:
1. Verify IAM user/role has:
   - s3:GetObject
   - s3:PutObject
   - s3:DeleteObject
   - dynamodb:DescribeTable
   - dynamodb:GetItem
   - dynamodb:PutItem
   - dynamodb:DeleteItem

2. Check AWS credentials: aws sts get-caller-identity
```

## Advanced: Multi-Account Setup

For multi-account scenarios (audit, backup, etc.):

```hcl
# Primary account backend
terraform {
  backend "s3" {
    bucket = "terraform-state-prod"
    ...
  }
}

# Backup account (read-only)
# Use S3 cross-account replication
data "aws_s3_bucket_replication_configuration" "backup" {
  ...
}
```

## Migration: Local to Remote

```bash
# 1. Create remote backend (S3 + DynamoDB)
cd terraform/backend && terraform apply

# 2. Configure backend.tf
cp backend.tf.example backend.tf
# (edit with correct bucket/table)

# 3. Initialize remote backend
terraform init
# When asked: "Do you want to copy existing state to the new backend?"
# → Say "yes"

# 4. Verify migration
terraform state list

# 5. Remove local state file (if confirmed)
rm terraform.tfstate*
```

## Monitoring Backend Health

### CloudWatch Metrics

Monitor S3 and DynamoDB:

```bash
# S3 bucket size
aws cloudwatch get-metric-statistics \
  --namespace AWS/S3 \
  --metric-name BucketSizeBytes \
  --dimensions Name=BucketName,Value=terraform-state-123456789012

# DynamoDB read/write capacity
aws cloudwatch get-metric-statistics \
  --namespace AWS/DynamoDB \
  --metric-name UserErrors \
  --dimensions Name=TableName,Value=terraform-state-lock
```

### Health Check

```bash
#!/bin/bash
# Verify backend accessibility

echo "Checking S3 backend bucket..."
aws s3 ls s3://terraform-state-123456789012/

echo "Checking DynamoDB lock table..."
aws dynamodb describe-table \
  --table-name terraform-state-lock \
  --query 'Table.[TableName,TableStatus,ItemCount]'

echo "Backend health check complete!"
```

## References

- [Terraform Remote Backend Documentation](https://www.terraform.io/language/settings/backends/s3)
- [S3 State Storage Best Practices](https://www.terraform.io/language/settings/backends/s3#backend-lock-table-arn)
- [State Locking with DynamoDB](https://www.terraform.io/language/state/locking)

---

**Next:** Configure backend for each environment and run `terraform init` to establish remote state management.
