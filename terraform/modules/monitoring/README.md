# Monitoring Module

Creates encrypted CloudWatch log groups, a KMS key scoped to the environment log groups, and an encrypted SNS topic for notifications.

## Usage

```hcl
module "monitoring" {
  source = "../modules/monitoring"

  environment = var.environment
  tags        = local.common_tags
}
```

## Outputs

- `sns_topic_arn` - SNS topic ARN
- `log_group_name` - CloudWatch log group name
- `lambda_log_group_name` - Canonical cost optimizer log group
- `log_kms_key_arn` - Key for app, Lambda and VPC flow log encryption
