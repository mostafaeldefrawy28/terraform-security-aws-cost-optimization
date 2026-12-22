# Cost Optimization Module

Creates EventBridge schedule, Lambda deployment, and IAM permissions for cost optimization.

## Usage

```hcl
module "cost_optimization" {
  source = "../modules/cost-optimization"

  lambda_role_arn = module.iam.lambda_role_arn
  environment     = var.environment

  tags = local.common_tags
}
```

## Outputs

- `event_rule_name` - EventBridge rule name
- `event_rule_arn` - EventBridge rule ARN
