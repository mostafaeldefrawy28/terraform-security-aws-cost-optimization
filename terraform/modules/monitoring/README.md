# Monitoring Module

Creates CloudWatch log groups, alarms, and SNS topics for notifications.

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
