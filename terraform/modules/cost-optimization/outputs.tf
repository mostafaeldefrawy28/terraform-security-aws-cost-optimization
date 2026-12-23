output "event_rule_name" {
  description = "EventBridge rule name"
  value       = aws_cloudwatch_event_rule.cost_optimizer.name
}

output "event_rule_arn" {
  description = "EventBridge rule ARN"
  value       = aws_cloudwatch_event_rule.cost_optimizer.arn
}

output "log_group_name" {
  description = "CloudWatch log group name"
  value       = var.lambda_log_group_name
}
