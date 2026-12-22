# Security Scanning Best Practices

This guide explains how security scanning works in this project and how to interpret results.

## Overview

Security scanning is a multi-layer defense strategy:

1. **Format/Syntax** (Terraform fmt, validate)
2. **Linting** (TFLint)
3. **Security Issues** (tfsec, Checkov)
4. **Policy Compliance** (Conftest/OPA)

## Tool Descriptions

### Terraform Format & Validate

**What it does**: Ensures consistent code formatting and valid HCL syntax

```bash
terraform fmt -check -recursive terraform/    # Check only
terraform fmt -recursive terraform/            # Fix automatically
terraform validate                             # Check syntax
```

**Severity**: CRITICAL - Blocks all other operations

### TFLint

**What it does**: Best practices linting for Terraform code

Configuration: `policies/tflint/.tflint.hcl`

```bash
tflint terraform/
```

**Example Issues**:
- Missing required tags
- Unused variables
- Deprecated syntax

**Severity**: MEDIUM - Should fix before merge

### tfsec

**What it does**: Security-focused static analysis for Terraform

Configuration: `policies/tfsec/tfsec.yml`

```bash
tfsec terraform/
tfsec terraform/ --format json > report.json
```

**Example Issues**:
- AWS001: Unrestricted security group ingress
- AWS018: RDS publicly accessible
- AWS043: Unencrypted EBS volumes

**Severity**: HIGH/CRITICAL - Must fix before deployment

### Checkov

**What it does**: Infrastructure-as-code scanning for compliance misconfigurations

Configuration: `policies/checkov/checkov.yml`

```bash
checkov -d terraform/ --framework terraform
checkov -d terraform/ --output json > report.json
```

**Example Checks** (65+ total):
- CKV_AWS_1: ELB access logging enabled
- CKV_AWS_54: S3 bucket not publicly accessible
- CKV_AWS_63: EC2 IMDSv2 enforced

**Severity**: HIGH/CRITICAL - Must fix before deployment

### Conftest (OPA/Rego)

**What it does**: Custom policy enforcement using OPA language

Configuration: `policies/conftest/terraform.rego`

```bash
conftest test -p policies/conftest terraform/
```

**Example Policies**:
- All resources must have 'Project' tag
- S3 buckets must be encrypted
- RDS must have encryption enabled
- Security groups must not allow all traffic

**Severity**: HIGH - Enforces organizational standards

## Running Scans

### Individual Tool

```bash
# TFLint
tflint terraform/

# Checkov
checkov -d terraform/ --framework terraform

# tfsec
tfsec terraform/

# Conftest
conftest test -p policies/conftest terraform/
```

### Complete Security Scan

```bash
bash scripts/security-scan.sh dev
```

This runs all tools and generates reports in `reports/`

### In CI/CD

```bash
# GitHub Actions
git push
# Automatically runs security-scan job

# GitLab CI
git push
# Automatically runs scan:checkov and scan:tfsec jobs

# Jenkins
# Manually trigger pipeline or webhook integration
```

## Interpreting Results

### Severity Levels

| Severity | Action | Timeline |
|----------|--------|----------|
| CRITICAL | Block deployment | Immediately |
| HIGH | Fix before merge | Within 1 day |
| MEDIUM | Fix before next release | Within 1 week |
| LOW | Informational | As needed |

### Example Output

```
Checkov
-------
CKV_AWS_54: S3 bucket has public ACLs
  Severity: HIGH
  Resource: aws_s3_bucket.example
  File: terraform/modules/s3/main.tf:12
  Fix: Add aws_s3_bucket_public_access_block
```

### Common Issues and Fixes

#### Issue: S3 Bucket Without Encryption

```hcl
# ❌ Fails Checkov (CKV_AWS_55)
resource "aws_s3_bucket" "bad" {
  bucket = "my-bucket"
}

# ✓ Passes - Add encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "good" {
  bucket = aws_s3_bucket.good.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
```

#### Issue: Security Group Allows All Traffic

```hcl
# ❌ Fails tfsec (aws-vpc-no-public-ingress-sgr)
resource "aws_security_group_rule" "bad" {
  from_port   = 22
  to_port     = 22
  cidr_blocks = ["0.0.0.0/0"]  # DANGEROUS!
}

# ✓ Passes - Restrict to internal networks
resource "aws_security_group_rule" "good" {
  from_port   = 22
  to_port     = 22
  cidr_blocks = ["10.0.0.0/8"]  # Internal only
}
```

#### Issue: RDS Without Encryption

```hcl
# ❌ Fails Checkov (CKV_AWS_16)
resource "aws_db_instance" "bad" {
  storage_encrypted = false
}

# ✓ Passes - Enable encryption
resource "aws_db_instance" "good" {
  storage_encrypted = true
  kms_key_id        = aws_kms_key.rds.arn
}
```

## Suppressing Issues (When Justified)

### In Code Comment

```hcl
# checkov:skip=CKV_AWS_54:Public bucket intentional for static site
resource "aws_s3_bucket" "public_site" {
  bucket = "my-public-site"
}
```

### In Checkov Config

```yaml
exclude-checks:
  - CKV_AWS_54  # Only if justified
```

### Best Practice

**Only suppress with documented justification!**

## Continuous Scanning

### Local Development

Before commit:
```bash
bash scripts/security-scan.sh dev
```

### In Git Hook

Create `.git/hooks/pre-commit`:
```bash
#!/bin/bash
terraform fmt -check -recursive terraform/ || exit 1
tflint terraform/ || exit 1
```

### In CI/CD

Every PR automatically runs:
```yaml
- tflint
- checkov
- tfsec
- conftest
```

## Reports and Dashboards

### JSON Reports

```bash
checkov -d terraform/ --output json > reports/checkov.json
tfsec terraform/ --format json > reports/tfsec.json
```

### SARIF Format (for GitHub/GitLab)

Both Checkov and tfsec support SARIF format for native integration:
```bash
checkov -d terraform/ --output sarif > reports/checkov.sarif
tfsec terraform/ --format sarif > reports/tfsec.sarif
```

## Troubleshooting

### "TFLint plugin not found"

```bash
tflint --init  # Initialize plugins
```

### "Checkov says issue that isn't there"

```bash
# Check latest docs
checkov --list | grep CKV_AWS_54
```

### "How do I update security policies?"

1. Edit `policies/checkov/checkov.yml` or `policies/conftest/terraform.rego`
2. Re-run scans: `bash scripts/security-scan.sh`
3. Update documentation

## Security Gate in CI/CD

This project enforces security gates:

1. **PR Created** → Automatic security scan
2. **Scan Results** → Comment on PR with findings
3. **Critical Issues** → Block merge until fixed
4. **Approval** → Manual review for suppressions
5. **Merge** → Only if all checks pass

## Resources

- [Checkov Rules](https://www.checkov.io/1.Introduction/Checkov%20Rules%20Registry)
- [tfsec Rules](https://aquasecurity.github.io/tfsec/)
- [TFLint Rules](https://github.com/terraform-linters/tflint/tree/master/docs/rules)
- [OPA Policy Language](https://www.openpolicyagent.org/docs/latest/)
