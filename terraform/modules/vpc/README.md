# VPC Module

Creates a VPC with public and private subnets, route tables, NAT gateway, and VPC endpoints.

## Usage

```hcl
module "vpc" {
  source = "../modules/vpc"

  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
  enable_nat_gateway   = true

  tags = local.common_tags
}
```

## Inputs

- `vpc_cidr` - CIDR block for VPC (default: 10.0.0.0/16)
- `public_subnet_cidrs` - List of public subnet CIDR blocks
- `private_subnet_cidrs` - List of private subnet CIDR blocks
- `enable_nat_gateway` - Enable NAT Gateway for cost control (default: true for dev/staging, false for prod baseline)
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
