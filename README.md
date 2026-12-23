# Terraform Security and AWS Cost Optimization Automation

[![CI](https://github.com/mostafaeldefrawy28/terraform-security-aws-cost-optimization/actions/workflows/ci.yml/badge.svg)](https://github.com/mostafaeldefrawy28/terraform-security-aws-cost-optimization/actions/workflows/ci.yml)

A portfolio project demonstrating security-conscious AWS infrastructure design, multi-environment Terraform, cost monitoring, and a Python Lambda cost-optimizer. The repository includes reusable modules, a remote-state bootstrap design, security scanning examples, and optional disaster recovery components.

## Architecture

```mermaid
flowchart TD
    Developer[Developer / Pull request] --> Repo[GitHub repository]
    Repo --> CI[GitHub Actions validation]
    CI --> Fmt[Terraform format and validate]
    CI --> Tests[Mocked Lambda tests]
    CI --> Scan[Checkov security gate]
    Repo --> Review[Reviewed deployment plan - optional]
    Review --> TF[Terraform dev / staging / prod]
    TF --> State[S3 state and DynamoDB lock design]
    TF --> Resources[VPC / EC2 / RDS / S3]
    TF --> Governance[AWS Config / IAM / CloudWatch / Budgets]
    TF --> Backup[Optional AWS Backup]
    Governance --> Schedule[EventBridge schedule]
    Schedule --> Lambda[Cost optimizer - dry run / report only by default]
```

The validation path runs without AWS credentials. The lower AWS deployment path is a design that requires a configured account, reviewed Terraform plan, and explicit approval before any resources are created.

## What is included

- `terraform/backend/` — S3 state and DynamoDB locking bootstrap design.
- `terraform/envs/` — dev, staging and prod root configurations with environment-specific inputs.
- `terraform/modules/` — reusable network, compute, database, storage, IAM, monitoring, budget, compliance, cost and backup components.
- `lambda/cost-optimizer/` — Python Lambda source and mocked unit tests for reporting and optional tagged EC2 stop/start workflows.
- `examples/` — intentionally insecure and corrected Terraform examples for scanning practice.
- `policies/`, `infracost/`, `ci/` — scanning and estimate configuration, and alternate CI pipeline templates.

## Local verification

Requirements: Terraform 1.17.2, Python 3.12 or compatible, and pip. No AWS account is needed for these checks.

```bash
git clone https://github.com/mostafaeldefrawy28/terraform-security-aws-cost-optimization.git
cd terraform-security-aws-cost-optimization

terraform fmt -check -recursive terraform
terraform fmt -check -recursive examples

export TF_PLUGIN_CACHE_DIR="$(mktemp -d)"
for root in terraform/backend terraform/envs/dev terraform/envs/staging terraform/envs/prod; do
  export TF_DATA_DIR="$(mktemp -d)"
  terraform -chdir="$root" init -backend=false -input=false -lockfile=readonly
  terraform -chdir="$root" validate
done
unset TF_DATA_DIR TF_PLUGIN_CACHE_DIR
```

Run the Lambda unit tests with fake credentials and the EC2 metadata endpoint disabled:

```bash
cd lambda/cost-optimizer
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
AWS_EC2_METADATA_DISABLED=true AWS_DEFAULT_REGION=us-east-1 \
AWS_ACCESS_KEY_ID=testing AWS_SECRET_ACCESS_KEY=testing AWS_SESSION_TOKEN=testing \
python -m pytest tests -q
cd ../..
```

Security scanning (the same blocking gate as CI):

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install checkov==3.4.15
checkov -d terraform --framework terraform --compact
```

## Verification status

GitHub Actions runs the format check, backend and three environment validations, mocked Python tests, and a blocking Checkov gate on pushes to main and pull requests. The intentionally insecure examples are excluded from the deployment-root security scan. Dependabot tracks the Actions and Terraform providers.

See [project status](PROJECT-COMPLETION.md) for the local evidence and remaining validation work. AWS deployment, real compliance status, billing savings, disaster recovery and scheduled Lambda actions require separate authenticated runtime validation. Savings examples in the documentation are illustrative, and actual cost depends on usage and current pricing. See the [Checkov triage](docs/checkov-triage.md) for the original findings, fixes and individually accepted lab exceptions. Review the exceptions and runtime prerequisites before any deployment.

## Security and cost workflow

Use the [security scanning guide](docs/security-scanning.md) and [cost optimization guide](docs/cost-optimization.md) to evaluate a proposed infrastructure change. The Lambda defaults to dry-run/report-only. Detection of unattached EBS volumes, elastic IPs and old snapshots identifies potential waste; it does not establish realized savings. Never apply the intentionally insecure examples.

For a real AWS account, configure `.env` from `.env.example` and environment `terraform.tfvars` from the supplied examples. Keep those local, provision the backend after owner approval, and review a Terraform plan and scanner findings before any apply. The alternate GitLab/Jenkins and original GitHub pipeline templates need credential, approval, and deployment configuration.

## Design decisions & trade-offs

- Reusable Terraform modules and independent environment roots keep cloud design consistent while limiting the scope of each state file. Shared module changes require validation across backend, dev, staging and prod.
- The separate S3/DynamoDB backend bootstrap uses KMS encryption, versioning, scoped access logging and lifecycle rules. Recoverable state history introduces a bootstrap dependency and ongoing key, log and version-storage costs.
- Checkov now blocks every unaccepted finding, with resource-specific lab exceptions documented in the [triage record](docs/checkov-triage.md). The stricter gate provides repeatable feedback, while each accepted cost or retention trade-off needs review before an actual deployment.
- VPC flow logs, KMS-encrypted CloudWatch log groups, and private S3 access-log destinations improve visibility and data protection. Additional keys, retained objects and log ingestion add charges and delivery permissions that need runtime validation.
- The Lambda cost optimizer defaults to dry-run and report-only, and optional instance actions require matching environment and opt-in tags outside production. This protects against broad mutations, while realized savings still require approved actions and billing evidence.
- Backend-free Terraform checks and mocked Lambda tests run without AWS credentials. This reduces validation cost and credential exposure, while actual IAM permissions, regional configuration and recovery remain runtime questions.

## What I would do next

- Run an approved, cost-bounded AWS plan and deployment, testing KMS grants, Config and flow-log delivery, and the state backend.
- Exercise backup/restore and review the retained Checkov exceptions against target availability, retention and recovery requirements.
- Compare cost-optimizer reports with actual billing and require explicit review before any tagged resource action.

## Documentation

- [Architecture](docs/architecture.md)
- [Terraform remote state](docs/terraform-backend.md)
- [Security scanning](docs/security-scanning.md)
- [AWS Config](docs/aws-config-guide.md)
- [Cost optimization](docs/cost-optimization.md)
- [Alternative CI/CD pipeline guide](docs/ci-cd-guide.md)
- [Lambda implementation](lambda/cost-optimizer/README.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Interview examples](docs/interview-guide.md)
- [CV draft](CV-BULLETS.md)
