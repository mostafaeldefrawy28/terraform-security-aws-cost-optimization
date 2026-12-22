# AWS Config Compliance Rules Guide

AWS Config continuously monitors your infrastructure for compliance with defined rules.

## Overview

This project deploys 5 key AWS Config rules:

```
✓ s3-bucket-public-read-prohibited
✓ encrypted-volumes
✓ rds-storage-encrypted
✓ iam-password-policy
✓ restricted-ssh
```

## Rule Details

### 1. S3 Bucket Public Read Prohibited

**What it checks**: S3 buckets should not allow public read access

**Compliance**: PASSED if:
- S3 buckets do not have public ACLs
- S3 buckets have public access block enabled

**Remediation**:
```hcl
resource "aws_s3_bucket_public_access_block" "example" {
  bucket = aws_s3_bucket.example.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
```

### 2. Encrypted Volumes

**What it checks**: EBS volumes should be encrypted

**Compliance**: PASSED if:
- All new EBS volumes have encryption enabled

**Remediation**:
```hcl
resource "aws_ebs_volume" "example" {
  encrypted = true
  ...
}
```

### 3. RDS Storage Encrypted

**What it checks**: RDS databases should have encryption enabled

**Compliance**: PASSED if:
- All RDS instances have `storage_encrypted = true`
- KMS encryption key is configured

**Remediation**:
```hcl
resource "aws_db_instance" "example" {
  storage_encrypted = true
  kms_key_id        = aws_kms_key.rds.arn
  ...
}
```

### 4. IAM Password Policy

**What it checks**: IAM password policy enforces strong passwords

**Compliance**: PASSED if password policy requires:
- Minimum 8 characters
- Mixed case (upper and lower)
- Numbers
- Special characters
- Maximum age: 90 days

**Remediation**:
```hcl
resource "aws_iam_account_password_policy" "example" {
  minimum_password_length        = 8
  require_lowercase_characters   = true
  require_numbers                = true
  require_uppercase_characters   = true
  require_symbols                = true
  max_password_age               = 90
  password_reuse_prevention      = 24
}
```

### 5. Restricted SSH

**What it checks**: Security groups should not allow unrestricted SSH (port 22)

**Compliance**: PASSED if:
- Port 22 is not open to 0.0.0.0/0 or ::/0
- SSH only allowed from specific IPs

**Remediation**:
```hcl
# ❌ Bad
ingress {
  from_port   = 22
  to_port     = 22
  cidr_blocks = ["0.0.0.0/0"]
}

# ✓ Good
ingress {
  from_port   = 22
  to_port     = 22
  cidr_blocks = ["10.0.0.0/8"]  # Internal only
}
```

## Viewing Compliance Status

### AWS Console

1. Go to AWS Config Dashboard
2. Select "Rules"
3. View compliance status for each rule

### AWS CLI

```bash
# List all rules
aws configservice describe-config-rules

# Check specific rule compliance
aws configservice describe-compliance-by-config-rule \
  --config-rule-names "s3-bucket-public-read-prohibited"

# Get non-compliant resources
aws configservice get-compliance-details-by-config-rule \
  --config-rule-name "encrypted-volumes" \
  --compliance-types NON_COMPLIANT
```

### Terraform Output

```bash
terraform output config_rules
```

## Remediation Workflow

### 1. Identify Non-Compliant Resources

```bash
# Check AWS Config console or run:
aws configservice get-compliance-details-by-config-rule \
  --config-rule-name "rds-storage-encrypted" \
  --compliance-types NON_COMPLIANT \
  --query 'EvaluationResults[*].EvaluationResultIdentifier.EvaluationResultQualifier'
```

### 2. Fix in Terraform

```hcl
# Add encryption
resource "aws_db_instance" "non_compliant" {
  storage_encrypted = true  # Add this
  kms_key_id        = aws_kms_key.rds.arn
}
```

### 3. Re-evaluate Rule

```bash
# Trigger AWS Config evaluation
aws configservice start-config-rules-evaluation \
  --config-rule-names "rds-storage-encrypted"

# Wait 5-10 minutes for re-evaluation
```

### 4. Verify Compliance

```bash
aws configservice describe-compliance-by-config-rule \
  --config-rule-names "rds-storage-encrypted"
```

## Custom Rules

To add custom rules:

```hcl
# terraform/modules/aws-config/main.tf

resource "aws_config_config_rule" "custom_tag_compliance" {
  name = "custom-tag-compliance"

  source {
    owner             = "CUSTOM_LAMBDA"
    source_identifier = aws_lambda_function.config_rule.arn
    source_details {
      event_source = "aws.config"
      message_type = "ConfigurationItemChangeNotification"
    }
  }

  depends_on = [aws_config_configuration_recorder.recorder]
}
```

## Monitoring Compliance

### CloudWatch Alarm for Non-Compliance

```hcl
resource "aws_cloudwatch_metric_alarm" "config_compliance" {
  alarm_name          = "config-non-compliance-alert"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "ComplianceScore"
  namespace           = "AWS/Config"
  period              = "3600"
  statistic           = "Average"
  threshold           = "100"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}
```

### EventBridge Notification

```hcl
resource "aws_cloudwatch_event_rule" "config_change" {
  name        = "config-compliance-change"
  description = "Alert on Config rule compliance changes"

  event_pattern = jsonencode({
    source      = ["aws.config"]
    detail-type = ["Config Rules – Compliance Change"]
    detail = {
      messageType      = ["ComplianceChangeNotification"]
      configRuleName   = ["s3-bucket-public-read-prohibited", "rds-storage-encrypted"]
      newEvaluationResult = {
        complianceType = ["NON_COMPLIANT"]
      }
    }
  })
}
```

## Best Practices

1. **Regular Reviews**: Check compliance dashboard weekly
2. **Automatic Remediation**: Use Config auto-remediation for common issues
3. **Exclude Exceptions**: Document and tag resources that intentionally don't comply
4. **Testing**: Test rule changes in non-prod first
5. **Audit Trail**: Enable CloudTrail for compliance audits

## Compliance Score Calculation

```
Compliance Score = (Compliant Resources / Total Resources) × 100%

Example:
- 19 compliant resources
- 1 non-compliant resource
= (19 / 20) × 100 = 95% compliant
```

## References

- [AWS Config Rules](https://docs.aws.amazon.com/config/latest/developerguide/managed-rules-by-aws-config.html)
- [Config Managed Rules](https://docs.aws.amazon.com/config/latest/developerguide/managed-rules-by-aws-config.html)
- [Custom Rules](https://docs.aws.amazon.com/config/latest/developerguide/custom-rules.html)
