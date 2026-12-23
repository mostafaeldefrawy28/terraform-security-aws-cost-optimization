# EC2 Module

Creates EC2 instances with security groups, IAM instance profiles, and tags for cost optimization.

## Usage

```hcl
module "ec2" {
  source = "../modules/ec2"

  instance_type = "t3.micro"
  ami           = "ami-0c55b159cbfafe1f0"
  instance_count = 2
  subnet_ids    = module.vpc.public_subnet_ids
  vpc_id = module.vpc.vpc_id
  vpc_cidr = module.vpc.vpc_cidr

  enable_monitoring = true
  tags              = local.common_tags
}
```

## Inputs

- `instance_type` - EC2 instance type (default: t3.micro for dev, t3.medium for prod)
- `ami` - AMI ID (default: Amazon Linux 2)
- `instance_count` - Number of instances to launch (default: 1)
- `vpc_id` and `vpc_cidr` - VPC scope of the instance security group
- `subnet_ids` - List of subnet IDs for instance placement
- `enable_monitoring` - Enable detailed CloudWatch monitoring (default: true)
- `enable_auto_stop_tags` - Add AutoStop tag for cost optimization (default: true for non-prod)
- `tags` - Common tags

## Outputs

- `instance_ids` - List of EC2 instance IDs
- `instance_ips` - List of instance private IPs
- `security_group_id` - Security group ID
- `iam_role_name` - IAM role name for instances
