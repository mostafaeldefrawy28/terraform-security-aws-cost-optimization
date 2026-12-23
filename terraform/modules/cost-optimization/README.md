# Cost Optimization Module

Creates the EventBridge schedule and target for the cost optimizer. Pass the existing encrypted log group name from the monitoring module.

## Usage

```hcl
module "cost_optimization" {
  source = "../modules/cost-optimization"

  lambda_role_arn = module.iam.lambda_role_arn
  environment     = var.environment
  lambda_log_group_name = module.monitoring.lambda_log_group_name

  tags = local.common_tags
}
```

## Outputs

- `event_rule_name` - EventBridge rule name
- `event_rule_arn` - EventBridge rule ARN
