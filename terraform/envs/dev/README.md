# Terraform Development Environment

Configuration for development environment.

## Setup

1. Copy backend configuration:
```bash
cp backend.tf.example backend.tf
# Edit backend.tf with your bucket name and table name
```

2. Initialize:
```bash
terraform init
```

3. Plan and apply:
```bash
terraform plan
terraform apply
```

## Variables

Edit `terraform.tfvars.example` and save as `terraform.tfvars` with:
- AWS region
- Environment name
- Instance types
- Database settings
