# VPC Module

Creates a VPC with public and private subnets, route tables, optional NAT gateway, an empty default security group, and encrypted VPC flow logs.

## Usage

```hcl
module "vpc" {
  source = "../modules/vpc"

  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
  enable_nat_gateway   = true
  log_kms_key_arn = module.monitoring.log_kms_key_arn

  tags = local.common_tags
}
```

## Inputs

- `vpc_cidr` - CIDR block for VPC (default: 10.0.0.0/16)
- `public_subnet_cidrs` - List of public subnet CIDR blocks
- `private_subnet_cidrs` - List of private subnet CIDR blocks
- `enable_nat_gateway` - Enable NAT Gateway for cost control (default: true for dev/staging, false for prod baseline)
- `log_kms_key_arn` - KMS key scoped to the VPC flow log group
- `tags` - Common tags for all resources

## Outputs

- `vpc_id` - VPC ID
- `public_subnet_ids` - List of public subnet IDs
- `private_subnet_ids` - List of private subnet IDs
- `nat_gateway_ip` - NAT gateway Elastic IP (if enabled)

## Resources

- AWS VPC
- Public and private subnets
- Internet Gateway
- NAT Gateway (optional)
- Route tables
- Route table associations
