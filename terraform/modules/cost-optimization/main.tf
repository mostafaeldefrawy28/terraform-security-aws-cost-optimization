resource "aws_cloudwatch_log_group" "cost_optimizer" {
  name              = "/aws/lambda/cost-optimizer-${var.environment}"
  retention_in_days = var.environment == "prod" ? 30 : 7

  tags = var.tags
}

resource "aws_cloudwatch_event_rule" "cost_optimizer" {
  name                = "cost-optimizer-${var.environment}"
  description         = "Trigger cost optimization Lambda"
  schedule_expression = var.schedule_expression
  is_enabled          = var.environment != "prod" # Disabled by default in prod

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "cost_optimizer_lambda" {
  rule      = aws_cloudwatch_event_rule.cost_optimizer.name
  target_id = "cost-optimizer-lambda"
  arn       = "arn:aws:lambda:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:function:cost-optimizer"
  role_arn  = var.lambda_role_arn

  input = jsonencode({
    dry_run     = var.dry_run
    environment = var.environment
  })
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
