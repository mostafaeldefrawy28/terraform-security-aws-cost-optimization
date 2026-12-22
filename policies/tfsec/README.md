# tfsec Configuration

tfsec is a security scanner for Terraform code.

## Installation

```bash
brew install tfsec
# or
curl -s https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install.sh | sh
```

## Running tfsec

```bash
# Scan Terraform directory
tfsec terraform/

# With JSON output
tfsec terraform/ --format json -o report.json

# Specific checks only
tfsec terraform/ --checks aws-ec2-security-group-rules
```

## Key Checks

- AWS001: Unrestricted security group ingress
- AWS010: Unrestricted security group egress
- AWS017: ECS task definition with plaintext password
- AWS026: RDS without encryption
- AWS033: S3 bucket not encrypted
- AWS034: S3 bucket not versioned
- AWS035: S3 bucket not protected
- AWS043: Publicly accessible RDS database
- AWS044: EC2 missing IAM profile

## Severity Levels

- CRITICAL: Must fix immediately
- HIGH: Must fix before deployment
- MEDIUM: Should fix
- LOW: Informational

## References

- [tfsec GitHub](https://github.com/aquasecurity/tfsec)
- [tfsec Rules](https://aquasecurity.github.io/tfsec/)
