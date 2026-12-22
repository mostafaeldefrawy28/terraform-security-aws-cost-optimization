# Checkov Configuration

Checkov is a static analysis framework for infrastructure-as-code scanning.

## Installation

```bash
pip install checkov
```

## Running Checkov

```bash
# Scan Terraform directory
checkov -d terraform/ --framework terraform

# Scan specific file
checkov -f terraform/modules/s3/main.tf

# Output formats
checkov -d terraform/ --output cli --output json --output junitxml
```

## Key Checks

This configuration enables:
- S3 bucket public access detection
- Encryption enforcement
- IAM least-privilege validation
- Security group restrictions
- RDS encryption requirements

## Suppression

To suppress a check in code:

```hcl
# checkov:skip=CKV_AWS_54:Intentional public bucket for static site
resource "aws_s3_bucket" "public" {
  ...
}
```

## References

- [Checkov Documentation](https://www.checkov.io/)
- [Checkov Rules Registry](https://www.checkov.io/1.Introduction/Checkov%20Rules%20Registry)
