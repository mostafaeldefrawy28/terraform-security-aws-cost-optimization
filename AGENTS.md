# Repository guidance

This portfolio project contains Terraform AWS modules and backend/dev/staging/prod roots, a Python cost-optimizer Lambda with mocked unit tests, educational secure/insecure examples, and security/cost-tool configuration. The GitHub Actions workflow validates without AWS credentials; Checkov gates every unaccepted finding. Alternate CI definitions under `ci/` are templates requiring operator configuration.

## Boundaries

- Never commit credentials, `.env` files, actual `.tfvars`, Terraform state, provider caches, AWS account identifiers, or private keys. Retain non-secret example files and root provider lockfiles.
- Do not run Terraform apply, destroy, AWS resource mutation, or backend bootstrap without explicit owner authorization. Terraform static validation uses `init -backend=false` and `validate` only.
- Cost-optimizer tests must use mocks and dummy AWS credentials. Keep the default dry-run/report-only behavior; real cost-saving actions require explicit review.
- Keep `examples/insecure-examples/` separate from deployment roots. They intentionally demonstrate scanning findings and must never be applied.
- Describe validation, cost estimates, and deployment status accurately. A passing static check or mocked test is not AWS runtime evidence or measured savings.

## Local checks

- `terraform fmt -check -recursive terraform` and `terraform fmt -check -recursive examples`.
- For `terraform/backend` and `terraform/envs/{dev,staging,prod}`, `terraform init -backend=false -input=false -lockfile=readonly` then `terraform validate`.
- From `lambda/cost-optimizer`, run `python -m pytest tests -q` with dummy AWS credentials and `AWS_EC2_METADATA_DISABLED=true`.
- `checkov -d terraform --framework terraform --compact` as the security gate. Keep any accepted exception resource-specific, justified inline and recorded in `docs/checkov-triage.md`.
