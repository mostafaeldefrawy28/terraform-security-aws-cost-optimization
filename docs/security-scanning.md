# Security Scanning: IaC Scanning Workflow

## Overview

This document explains how infrastructure-as-code security scanning works in this project and how it prevents insecure Terraform from reaching production.

## The Security Scanning Pipeline

```
Developer commits Terraform code
            ↓
   CI/CD pipeline triggered
            ↓
   ┌────────────────────────────────┐
   │  1. terraform fmt              │ → Check code style
   ├────────────────────────────────┤
   │  2. terraform validate         │ → Syntax validation
   ├────────────────────────────────┤
   │  3. TFLint                     │ → Best practices
   ├────────────────────────────────┤
   │  4. Checkov                    │ → Misconfigurations
   ├────────────────────────────────┤
   │  5. tfsec                      │ → Security issues
   ├────────────────────────────────┤
   │  6. Conftest (optional)        │ → Custom policies
   └────────────────────────────────┘
            ↓
   All pass?
       ├─→ YES: Approve for deployment
       └─→ NO: Fail pipeline, report issues
            ↓
   Terraform plan
            ↓
   Manual approval (human review)
            ↓
   Terraform apply (if approved)
```

## Security Scanning Tools

### 1. Terraform Format (terraform fmt)

**Purpose:** Enforce consistent code style

**Command:**
```bash
terraform fmt -recursive terraform/
terraform fmt -check -recursive terraform/  # Check only
```

**Catches:**
- Inconsistent indentation
- Improper spacing
- Unsorted arguments
- Formatting violations

**Example:**
```hcl
# BEFORE (fmt fails)
resource  "aws_s3_bucket"   "example"  {
bucket="my-bucket"
tags={
environment="dev"
}
}

# AFTER (fmt passes)
resource "aws_s3_bucket" "example" {
  bucket = "my-bucket"
  tags = {
    environment = "dev"
  }
}
```

### 2. Terraform Validate (terraform validate)

**Purpose:** Validate Terraform syntax and configuration

**Command:**
```bash
terraform validate
```

**Catches:**
- Invalid HCL syntax
- Missing required arguments
- Invalid resource types
- Circular dependencies
- Type mismatches

**Example:**
```hcl
# INVALID
resource "aws_instance" "example" {
  ami           = "ami-12345"
  instance_type # Missing value
}

# Error:
# Error: Missing required argument
# Line 2: argument "instance_type" is required
```

### 3. TFLint

**Purpose:** Enforce Terraform best practices

**Configuration:** `policies/tflint/.tflint.hcl`

**Command:**
```bash
tflint terraform/
```

**Catches:**
- Unused variables
- Unused locals
- Deprecated syntax
- Invalid resource attributes
- Missing required arguments
- Inconsistent naming conventions

**Example Rules:**
```hcl
# ANTI-PATTERN (TFLint flags)
variable "unused_var" {
  type = string
}

resource "aws_instance" "example" {
  availability_zone = "us-east-1"  # Deprecated
}

# Issues reported:
# - Variable "unused_var" is declared but never used
# - aws_instance: Deprecated argument "availability_zone"
```

### 4. Checkov

**Purpose:** Detect infrastructure misconfigurations

**Configuration:** `policies/checkov/checkov.yml`

**Command:**
```bash
checkov -d terraform/ --framework terraform
checkov -f terraform/modules/s3/main.tf
```

**Key Checks:**
- ✗ S3 buckets publicly readable
- ✗ EC2 security groups allowing unrestricted access
- ✗ RDS without encryption
- ✗ EBS volumes without encryption
- ✗ IAM policies too permissive
- ✗ Logging not enabled
- ✗ No deletion protection

**Example:**
```hcl
# VULNERABLE (Checkov fails)
resource "aws_s3_bucket" "vulnerable" {
  bucket = "my-public-bucket"

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "AES256"
      }
    }
  }
}

resource "aws_s3_bucket_public_access_block" "bad" {
  bucket = aws_s3_bucket.vulnerable.id

  block_public_acls   = false  # VULNERABLE
  block_public_policy = false  # VULNERABLE
}

# Checkov report:
# CKV_AWS_54: S3 Bucket has public ACLs
# CKV_AWS_56: S3 Bucket has public access
```

### 5. tfsec

**Purpose:** Detect infrastructure security vulnerabilities

**Configuration:** `policies/tfsec/tfsec.yml`

**Command:**
```bash
tfsec terraform/
```

**Key Checks:**
- Open security groups (0.0.0.0/0)
- Unencrypted RDS databases
- Unencrypted EBS volumes
- Publicly accessible RDS instances
- S3 buckets without versioning
- IAM access keys exposed in code
- Hardcoded secrets

**Example:**
```hcl
# VULNERABLE (tfsec fails)
resource "aws_security_group" "bad" {
  name = "bad-sg"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # SSH open to world!
  }
}

# tfsec report:
# aws-vpc-no-public-ingress-sgr
# Severity: HIGH
# Rule: Security groups should not allow unrestricted SSH
```

### 6. Conftest / OPA

**Purpose:** Enforce custom organizational policies

**Configuration:** `policies/conftest/terraform.rego`

**Command:**
```bash
conftest test -p policies/conftest terraform/
```

**Custom Policies:**
- Tag requirements
- Resource naming conventions
- Approval workflows
- Cost thresholds
- Compliance standards

## Example Insecure Configurations

The `examples/insecure-examples/` directory contains real security issues:

### Public S3 Bucket

**File:** `examples/insecure-examples/public-s3-bucket.tf`

```hcl
resource "aws_s3_bucket" "insecure" {
  bucket = "my-insecure-bucket"
}

# Missing:
# - Encryption configuration
# - Versioning
# - Public access block
# - Server-side encryption
```

**Checkov Detects:**
- ✗ CKV_AWS_54: S3 Bucket has public access
- ✗ CKV_AWS_55: S3 Bucket not encrypted
- ✗ CKV_AWS_21: S3 Bucket has versioning disabled

**Remediation:** See `examples/fixed-examples/secure-s3-bucket.tf`

### Open Security Group

**File:** `examples/insecure-examples/open-security-group.tf`

```hcl
resource "aws_security_group" "insecure" {
  name = "insecure-sg"

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # All ports open!
  }
}
```

**tfsec Detects:**
- ✗ Rule: AWS_VPC_NO_PUBLIC_INGRESS
- ✗ Severity: CRITICAL
- ✗ Issue: Security group allows unrestricted ingress

### Unencrypted RDS

**File:** `examples/insecure-examples/unencrypted-rds.tf`

```hcl
resource "aws_db_instance" "insecure" {
  allocated_storage    = 20
  engine               = "mysql"
  instance_class       = "db.t3.micro"
  # Missing: storage_encrypted = true
}
```

**Checkov Detects:**
- ✗ CKV_AWS_16: RDS not encrypted
- ✗ CKV_AWS_17: RDS backup not retained

## Running the Security Scan Pipeline

### Automated (CI/CD)

```bash
# Via Makefile
make security-scan

# Via script
bash scripts/security-scan.sh
```

### Manual

```bash
# Format check
terraform fmt -check -recursive terraform/

# Validation
terraform validate

# TFLint
tflint terraform/

# Checkov
checkov -d terraform/ --framework terraform

# tfsec
tfsec terraform/

# Conftest
conftest test -p policies/conftest terraform/
```

### Reporting

All scans generate reports in `reports/`:

```
reports/
├── checkov-report.json
├── checkov-report.html
├── tfsec-report.json
├── tfsec-report.html
└── scan-summary.txt
```

## Interpreting Results

### Severity Levels

| Severity | Meaning | Action |
|----------|---------|--------|
| CRITICAL | Blocks deployment | Must fix immediately |
| HIGH | Serious risk | Must fix before apply |
| MEDIUM | Should fix | Fix recommended |
| LOW | Informational | Fix for best practices |

### Example Report

```
Checkov Report
==============

Check: S3 bucket has versioning enabled (CKV_AWS_21)
Result: FAILED
Resource: aws_s3_bucket.example
Guideline: Enable versioning on S3 buckets for data protection

Fix:
  resource "aws_s3_bucket_versioning" "example" {
    bucket = aws_s3_bucket.example.id
    versioning_configuration {
      status = "Enabled"
    }
  }

---

Check: EC2 Security group allows unrestricted ingress (CKV_AWS_24)
Result: FAILED
Resource: aws_security_group.example
Guideline: Restrict security group ingress to necessary ports only

Fix:
  Change: cidr_blocks = ["0.0.0.0/0"]
  To:     cidr_blocks = ["10.0.0.0/8"]
```

## Integration with CI/CD

### GitHub Actions

The active workflow uses Checkov 3.4.15 against `terraform/` and fails on every unaccepted finding, independent of severity metadata. The intentionally insecure examples remain outside that gate. Accepted findings have a resource-specific inline justification and an entry in [the triage record](checkov-triage.md).

```yaml
- name: Gate unaccepted Terraform security findings
  run: checkov -d terraform --framework terraform --compact
```

### Jenkins

```groovy
stage('Security Scan') {
  steps {
    sh 'tfsec terraform/ --format json -o tfsec-report.json'
    sh 'checkov -d terraform/ --format json -o checkov-report.json'

    script {
      def tfsecReport = readJSON file: 'tfsec-report.json'
      if (tfsecReport.results.size() > 0) {
        currentBuild.result = 'FAILURE'
        error("Security vulnerabilities found in Terraform code")
      }
    }
  }
}
```

## Best Practices

### 1. **Fail Fast**
- Catch issues early in development
- Don't wait for CI/CD to find obvious issues
- Run locally before committing

### 2. **Fix Root Cause**
- Don't disable checks
- Understand why a check fails
- Fix the security issue, not the scanner

### 3. **Review Findings**
- Read the remediation guidance
- Apply suggested fixes
- Test changes locally

### 4. **Keep Policies Updated**
- Review new security checks regularly
- Update organizational policies
- Align with compliance requirements

### 5. **Document Exceptions**
- If a check can't be applied, document why
- Use scan suppression comments when necessary
- Track exceptions for audit

### 6. **Automate Everything**
- Scan in CI/CD, not manual verification
- Make security scanning mandatory
- Block deployments on failures

## Troubleshooting

### Checkov Rule Not Found

```
Error: Rule CKV_AWS_54 not found

Solution:
1. Update Checkov: pip install --upgrade checkov
2. Check rule availability: checkov -l
3. Verify rule ID is correct
```

### tfsec Installation Issues

```
Error: tfsec: command not found

Solution:
1. Install via homebrew: brew install tfsec
2. Or download: https://github.com/aquasecurity/tfsec/releases
3. Verify: tfsec --version
```

### False Positives

```
Checkov reports an issue that's not actually an issue

Solution:
1. Add skip comment (use cautiously):
   resource "aws_s3_bucket" "example" {
     # checkov:skip=CKV_AWS_54:Intentionally public for static site
   }

2. Update Checkov: pip install --upgrade checkov
3. File issue if it's a genuine false positive
```

## References

- [Checkov Documentation](https://www.checkov.io/)
- [tfsec GitHub](https://github.com/aquasecurity/tfsec)
- [TFLint Rules](https://github.com/terraform-linters/tflint/tree/master/docs/rules)
- [Conftest Documentation](https://www.conftest.dev/)

---

**Next:** Learn about cost optimization and AWS Budgets integration.
