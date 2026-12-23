# S3 Module

Creates S3 buckets with encryption, versioning, public access blocking, and lifecycle policies.

## Usage

```hcl
module "s3" {
  source = "../modules/s3"

  bucket_name = "app-data-prod"
  access_log_bucket = module.s3_access_logs.bucket_id
  enable_versioning = true
  enable_lifecycle_policies = true

  tags = local.common_tags
}
```

## Inputs

- `access_log_bucket` - Destination with a scoped app/ access log delivery policy
- `bucket_name` - S3 bucket name (must be globally unique)
- `enable_versioning` - Enable S3 versioning (default: true)
- `enable_lifecycle_policies` - Enable lifecycle policies (default: true)
- `enable_intelligent_tiering` - Enable intelligent tiering (default: true)
- `tags` - Common tags

## Outputs

- `bucket_id` - S3 bucket ID
- `bucket_arn` - S3 bucket ARN
- `bucket_region` - S3 bucket region
