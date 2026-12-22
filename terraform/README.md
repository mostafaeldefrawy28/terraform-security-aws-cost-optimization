# Main Terraform Directory

This directory contains Terraform configurations for AWS infrastructure.

## Structure

- `backend/` - Bootstrap backend (S3 + DynamoDB) for remote state
- `modules/` - Reusable Terraform modules
- `envs/` - Environment-specific configurations (dev, staging, prod)

## Quick Start

1. **Create backend:**
   ```bash
   cd backend
   terraform init
   terraform apply
   # Note the S3 bucket and DynamoDB table names
   ```

2. **Configure environment:**
   ```bash
   cd envs/dev
   cp backend.tf.example backend.tf
   # Edit backend.tf with bucket name and table name
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

3. **Deploy:**
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

## Environment Variables

Each environment (dev, staging, prod) has different configurations for cost optimization and compliance.

See individual environment READMEs for details.
