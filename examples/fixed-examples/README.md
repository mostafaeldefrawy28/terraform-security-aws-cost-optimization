# Secure Terraform Examples

This directory contains secure Terraform configurations that follow AWS best practices.

## Examples Included

1. **secure-s3-bucket.tf** - S3 bucket with encryption, versioning, and access controls
2. **restricted-security-group.tf** - Security group with restricted access
3. **encrypted-rds.tf** - RDS database with encryption and backups

## Security Features

### S3 Bucket
- ✓ Encryption enabled
- ✓ Versioning enabled
- ✓ Public access blocked
- ✓ Lifecycle policies
- ✓ Passed: All Checkov/tfsec checks

### Security Group
- ✓ SSH restricted to internal networks
- ✓ Limited egress to necessary services
- ✓ Passed: All security scans

### RDS Database
- ✓ Storage encryption enabled
- ✓ Backup retention configured
- ✓ Deletion protection enabled
- ✓ Not publicly accessible
- ✓ CloudWatch logging enabled
- ✓ Passed: All security scans

## Testing

```bash
# Scan these examples
checkov -d examples/fixed-examples/
tfsec examples/fixed-examples/

# All should pass without HIGH/CRITICAL issues
```

## Use as Templates

These examples are ready to use as templates for your infrastructure. Customize variables and adjust for your needs.
