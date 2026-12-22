output "lambda_role_arn" {
  description = "Lambda role ARN"
  value       = aws_iam_role.lambda_role.arn
}

output "lambda_role_name" {
  description = "Lambda role name"
  value       = aws_iam_role.lambda_role.name
}
