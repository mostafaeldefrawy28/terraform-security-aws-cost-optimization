# Terraform Modules

This directory contains reusable Terraform modules for AWS infrastructure components.

## Available Modules

### vpc/
- VPC with public/private subnets
- Route tables and NAT gateway (optional)
- VPC endpoints for cost optimization
- Network ACLs and flow logs

### ec2/
- EC2 instances with security groups
- IAM instance profiles
- Auto-scaling groups
- Security group rules for restricted access

### rds/
- RDS instances (MySQL, PostgreSQL, etc.)
- Encryption by default
- Backup retention policies
- Multi-AZ support (configurable)
- Deletion protection

### s3/
- S3 buckets with encryption
- Versioning and lifecycle policies
- Public access blocking
- Server-side encryption
- Intelligent tiering

### iam/
- IAM roles and policies
- Least-privilege access
- Lambda execution roles
- EC2 instance profiles

### monitoring/
- CloudWatch alarms
- SNS topics
- CloudWatch log groups
- Custom metrics

### budgets/
- AWS Budgets creation
- Forecasted spend alerts
- Actual spend alerts
- SNS email notifications

### aws-config/
- AWS Config recorder
- Delivery channel
- Managed rules (compliance)
- Compliance dashboard

### cost-optimization/
- EventBridge schedule rules
- Lambda deployment configuration
- CloudWatch log groups
- IAM permissions for Lambda

### backup-dr/
- AWS Backup vault
- Backup plans and selections
- RDS backup configuration
- EBS backup configuration

## Module Usage

Each module is used from `terraform/envs/[environment]/` like:

```hcl
module "vpc" {
  source = "../../modules/vpc"

  vpc_cidr              = "10.0.0.0/16"
  public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs  = ["10.0.10.0/24", "10.0.11.0/24"]
  enable_nat_gateway    = true

  environment = var.environment
  tags        = local.common_tags
}
```

## Module Structure

Each module follows this structure:
- `main.tf` - Resource definitions
- `variables.tf` - Input parameters
- `outputs.tf` - Output values
- `README.md` - Module documentation

## Tagging

All modules include automatic tagging via the `tags` input variable:

```hcl
tags = {
  Project     = "terraform-security-cost-optimization"
  Environment = var.environment
  ManagedBy   = "terraform"
  Owner       = "devops"
}
```

---

See individual module READMEs for detailed documentation.
