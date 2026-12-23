# AWS Config Module

Creates AWS Config recorder, delivery channel, and compliance rules.

## Usage

```hcl
module "aws_config" {
  source = "../modules/aws-config"

  config_bucket_name = "aws-config-prod-123456789012"
  environment        = var.environment
  access_log_bucket = module.s3_access_logs.bucket_id

  tags = local.common_tags
}
```

## Outputs

- `config_recorder_id` - Config recorder ID
- `config_bucket_name` - S3 bucket for Config
