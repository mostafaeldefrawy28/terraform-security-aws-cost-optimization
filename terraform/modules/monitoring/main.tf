data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  log_group_names = [
    "/app/${var.environment}",
    "/aws/lambda/cost-optimizer-${var.environment}",
    "/vpc/${var.environment}/flow-logs"
  ]
  log_group_arns = [
    for name in local.log_group_names :
    "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:${name}"
  ]
}

resource "aws_kms_key" "logs" {
  description             = "CloudWatch Logs encryption for ${var.environment}"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableAccountIAMPermissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "AllowScopedCloudWatchLogs"
        Effect    = "Allow"
        Principal = { Service = "logs.${data.aws_region.current.name}.amazonaws.com" }
        Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
        Resource  = "*"
        Condition = {
          ArnEquals = { "kms:EncryptionContext:aws:logs:arn" = local.log_group_arns }
        }
      }
    ]
  })
  tags = var.tags
}

resource "aws_sns_topic" "notifications" {
  name              = "app-notifications-${var.environment}"
  kms_master_key_id = "alias/aws/sns"

  tags = var.tags
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.notifications.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

resource "aws_cloudwatch_log_group" "app" {
  #checkov:skip=CKV_AWS_338:Keep lab retention at 7 days in dev/staging and 30 in prod to bound storage costs.
  name              = "/app/${var.environment}"
  retention_in_days = var.environment == "prod" ? 30 : 7
  kms_key_id        = aws_kms_key.logs.arn

  tags = var.tags
}

resource "aws_cloudwatch_log_group" "lambda" {
  #checkov:skip=CKV_AWS_338:Keep lab retention at 7 days in dev/staging and 30 in prod to bound storage costs.
  name              = "/aws/lambda/cost-optimizer-${var.environment}"
  retention_in_days = var.environment == "prod" ? 30 : 7
  kms_key_id        = aws_kms_key.logs.arn

  tags = var.tags
}
