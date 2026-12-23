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

- Reusable Terraform modules and independent environment roots keep cloud design consistent while limiting the scope of each state file. Each module change needs checks against backend, dev, staging and prod.
- The S3 and DynamoDB backend bootstrap is a separate root so remote state can be provisioned before workloads. This introduces a bootstrap and access-policy dependency that must be managed deliberately.
- The Lambda cost optimizer defaults to reporting and dry-run, which lets operators review candidates before changing resources. Savings require approval and measured billing data, and the report alone cannot establish realized savings.
- Checkov scans deployment roots while intentionally insecure training examples stay separate. Report-only scanning exposes findings for review but allows a validation run to succeed with unresolved issues.
- GitHub Actions uses backend-free validation and mocked Lambda calls for fast, credential-free feedback. It cannot establish actual IAM permissions, account compliance, recovery behavior or AWS costs.

## What I would do next

- Triage the Checkov findings, fix configuration risks and enforce the agreed security gates.
- Run an approved, cost-bounded AWS plan and deployment, including backend access and backup/restore tests.
- Compare cost-optimizer reports with actual billing and require review before any tagged resource action.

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
