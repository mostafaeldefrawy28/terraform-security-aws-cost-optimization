# Budgets Module

Creates AWS Budgets with cost and forecasted spend alerts.

## Usage

```hcl
module "budgets" {
  source = "../modules/budgets"

  budget_name            = "prod-budget"
  monthly_limit          = 5000
  notification_email     = "ops@company.com"

  tags = local.common_tags
}
```

## Inputs

- `budget_name` - Budget name
- `monthly_limit` - Monthly spending limit in USD
- `notification_email` - Email for budget alerts
- `tags` - Common tags

## Outputs

- `budget_id` - Budget ID
- `budget_name` - Budget name
