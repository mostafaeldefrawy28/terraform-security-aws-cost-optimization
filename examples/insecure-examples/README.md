# Insecure Terraform Examples

This directory contains intentionally insecure Terraform configurations that demonstrate common security issues.

## Purpose

These examples show what Checkov, tfsec, and TFLint will catch. They're useful for:
- Understanding security vulnerabilities
- Learning what NOT to do
- Testing your security scanning tools

## Examples Included

1. **public-s3-bucket.tf** - S3 bucket with public access (bad!)
2. **open-security-group.tf** - Security group allowing all traffic (bad!)
3. **unencrypted-rds.tf** - RDS without encryption (bad!)

## Security Issues Demonstrated

### S3 Public Bucket
- ❌ No encryption configuration
- ❌ No versioning
- ❌ No public access block
- ✓ Caught by: Checkov (CKV_AWS_54, CKV_AWS_55)

### Open Security Group
- ❌ SSH open to 0.0.0.0/0
- ❌ All ports open in egress
- ✓ Caught by: tfsec, Checkov

### Unencrypted RDS
- ❌ No storage encryption
- ❌ No backup retention
- ✓ Caught by: Checkov (CKV_AWS_16)

## Running Security Scans

```bash
# Scan this directory
checkov -d examples/insecure-examples/
tfsec examples/insecure-examples/
```

## Expected Findings

You should see multiple HIGH and CRITICAL issues reported. This is correct!

## Learn More

See `../fixed-examples/` for secure versions of these configurations.
