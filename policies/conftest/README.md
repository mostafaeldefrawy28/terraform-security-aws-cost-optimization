# OPA/Conftest Policies

Conftest is a utility tool for writing tests for structured configuration data.

## Installation

```bash
brew install conftest
# or download from https://github.com/open-policy-agent/conftest/releases
```

## Running Conftest

```bash
# Test Terraform files
conftest test -p policies/conftest terraform/

# With namespace
conftest test -p policies/conftest -n terraform terraform/

# Generate report
conftest test -p policies/conftest -o json terraform/ > report.json
```

## Policies

This directory contains OPA/Rego policies for:
- Tag requirements
- Naming conventions
- Resource restrictions
- Encryption requirements
- IAM policy validation

## Example Policy

```rego
package terraform

deny[msg] {
    resource := input.resource.aws_s3_bucket[name]
    not resource.server_side_encryption_configuration
    msg := sprintf("S3 bucket '%s' must have encryption", [name])
}
```

## References

- [Conftest Documentation](https://www.conftest.dev/)
- [OPA Policy Language](https://www.openpolicyagent.org/docs/latest/)
