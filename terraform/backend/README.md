# Terraform Backend Bootstrap

This module creates the S3 bucket and DynamoDB table for remote state management.

## Purpose

- Creates a centralized location for Terraform state files
- Enables team collaboration with state locking
- Encrypts state at rest
- Maintains state versions for rollback

## Usage

Run from this directory to create the backend:

```bash
cd terraform/backend
terraform init
terraform plan
terraform apply
```

This will output the bucket name and DynamoDB table name needed for `backend.tf` in environment directories.

## Outputs

- `state_bucket_name` - S3 bucket for state storage
- `dynamodb_table_name` - DynamoDB table for state locking
- `kms_key_id` - KMS key for encryption
