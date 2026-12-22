# IAM Module

Creates IAM roles, policies, and instance profiles with least-privilege access.

## Usage

```hcl
module "iam" {
  source = "../modules/iam"

  environment = var.environment
  tags        = local.common_tags
}
```

## Outputs

- `lambda_role_arn` - Lambda execution role ARN
- `lambda_role_name` - Lambda execution role name
