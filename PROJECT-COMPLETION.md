# Project verification record

This is a portfolio infrastructure design and local validation project. The repository contains AWS Terraform roots and modules, cost reporting and scanning examples, a mocked Lambda test suite, and CI templates. It has not been deployed to an AWS account as part of this validation.

## Local checks — December 22, 2026

| Check | Result |
|---|---|
| `terraform fmt -check -recursive terraform` and `examples` | Passed after formatting the educational examples |
| `terraform init -backend=false -input=false` and `terraform validate` | Backend, dev, staging and prod passed; CI uses committed provider locks |
| Python Lambda tests with dummy credentials and EC2 metadata disabled | 7 tests passed |
| Checkov 3.4.15, `checkov -d terraform --framework terraform --soft-fail --compact` | Report-only: 143 passed, 48 failed, 0 skipped |

The report-only scan identifies outstanding hardening (including S3 encryption, access controls and versioning). Resolve findings against actual environment requirements before deploying; a green report job does not certify compliance. No AWS resources were provisioned and no measured cost savings, recovery outcomes or production availability are claimed.

## Remaining validation

- Review IAM, networking, storage encryption, access policies, logging and all security findings.
- Configure and review backend, environment variables and cost estimates for a specific isolated AWS account.
- Run a reviewed Terraform plan before any approved apply.
- Validate real AWS Config, budgets, backups and recovery behavior; deploy and exercise the Lambda in dry-run mode before approving any mutation.

The intentionally insecure examples are learning artifacts for scanner demonstrations. See the [README](README.md) for local commands and architecture.
