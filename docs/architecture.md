# Architecture and Design Decisions

## Project Goals

This project demonstrates an AWS governance platform that combines:

1. **Secure IaC Delivery** - Terraform code scanning and compliance gates
2. **Cost Control** - Budget alerts, cost estimation, automated optimization
3. **Compliance Enforcement** - AWS Config rules and policy scanning
4. **Disaster Recovery** - Backup automation and recovery planning
5. **Multi-Environment** - Dev, staging, and production isolation
6. **Deployment design** - infrastructure patterns for evaluation and review

> The architecture is a design. Static tests do not establish production readiness; review the [verification record](../PROJECT-COMPLETION.md) and outstanding findings before deployment.

## Core Design Principles

### 1. Security by Default

- ✅ Encryption enabled on all storage (S3, RDS, EBS)
- ✅ Public access blocked by default
- ✅ Least-privilege IAM policies
- ✅ No hardcoded credentials
- ✅ Deletion protection on critical resources
- ✅ Security scanning before deployment

### 2. Cost Optimization

- ✅ Right-sized resources by environment
- ✅ Auto-stop non-production resources
- ✅ Infracost pre-deployment estimates
- ✅ AWS Budgets with alerts
- ✅ S3 lifecycle policies
- ✅ Efficient database configurations

### 3. Environment Isolation

```
┌─────────────────────────────────────────────┐
│ Terraform State (Remote Backend)            │
├──────────────┬──────────────┬───────────────┤
│ dev/         │ staging/     │ prod/         │
│ Low-cost     │ Medium-size  │ High-secure   │
│ Rapid iter   │ Pre-prod val │ Strict rules  │
└──────────────┴──────────────┴───────────────┘
```

- **Dev:** Low-cost, frequent changes, minimal compliance
- **Staging:** Production-like, compliance testing, cost-controlled
- **Prod:** Strict security, expensive resources, full compliance, backup/DR

### 4. Modular Architecture

Terraform modules enable:
- Reusability across environments
- Consistent configurations
- Easy updates and maintenance
- Clear dependency management

```
terraform/
├── modules/
│   ├── vpc/              # Networking layer
│   ├── ec2/              # Compute layer
│   ├── rds/              # Database layer
│   ├── s3/               # Storage layer
│   ├── iam/              # Security layer
│   ├── monitoring/       # Observability
│   ├── budgets/          # Cost management
│   ├── aws-config/       # Compliance
│   ├── cost-optimization/# Automation
│   └── backup-dr/        # Resilience
└── envs/
    ├── dev/              # Module composition for dev
    ├── staging/          # Module composition for staging
    └── prod/             # Module composition for prod
```

## Terraform Module Structure

Each module follows AWS best practices:

```
vpc/
├── main.tf          # Resource definitions
├── variables.tf     # Input parameters
├── outputs.tf       # Return values
└── README.md        # Module documentation
```

### Module Characteristics

- **Configurable inputs** - Variables for customization
- **Sensible defaults** - Safe configurations
- **Tagged resources** - Consistent tagging strategy
- **Documentation** - Clear README for each module
- **No side effects** - Each module is independent

## Security Scanning Architecture

```
Git Repository
    ↓ (push/PR)
CI/CD Pipeline
    ├→ terraform fmt          (code style)
    ├→ terraform validate     (syntax)
    ├→ tflint                 (best practices)
    ├→ checkov                (misconfigurations)
    ├→ tfsec                  (vulnerabilities)
    ├→ conftest               (custom policies)
    └→ All pass?
        ├→ YES: Proceed to approval
        └→ NO: Block and report findings
```

### Scanning Tools

| Tool | Purpose | Catches |
|------|---------|---------|
| **terraform fmt** | Code formatting | Style inconsistencies |
| **terraform validate** | Syntax validation | Invalid HCL |
| **TFLint** | Best practices | Unused variables, deprecated syntax |
| **Checkov** | IaC scanning | Misconfigurations, security issues |
| **tfsec** | Security scanning | Vulnerability patterns |
| **Conftest** | Policy enforcement | Custom organizational policies |

## Cost Optimization Architecture

```
Developer deploys
    ↓
Infracost estimates cost delta
    ↓
Cost estimate reviewed
    ↓
Terraform apply
    ↓ AWS resources created
    ↓
EventBridge schedule triggers
    ↓
Lambda function runs (if non-prod && enabled)
    ├→ Identify resources by tags
    ├→ Stop/start EC2 instances
    ├→ Report unused EBS/EIP/snapshots
    └→ Log results to CloudWatch
    ↓
AWS Budgets monitors spend
    ├→ Actual spend alert (threshold)
    ├→ Forecasted spend alert
    └→ SNS notification to ops email
```

### Cost Control Mechanisms

1. **Infracost** - Pre-deployment estimation
   - Estimates monthly spend
   - Shows cost delta from baseline
   - Integrates into CI/CD

2. **AWS Budgets** - Spend monitoring
   - Monthly cost budget
   - Forecasted spend alerts
   - Actual spend alerts
   - SNS email notifications

3. **Lambda Automation** - Resource optimization
   - Runs on schedule (daily/hourly)
   - Dry-run mode by default
   - Targeted non-production resources
   - Taggable resource selection

4. **S3 Lifecycle** - Storage cost reduction
   - Auto-transition to cheaper tiers
   - Archive policies
   - Deletion policies

## Compliance and Governance

```
Infrastructure deployed
    ↓
AWS Config evaluates resources
    ├→ s3-bucket-public-read-prohibited
    ├→ encrypted-volumes
    ├→ rds-storage-encrypted
    ├→ iam-password-policy
    └→ restricted-ssh
    ↓
Compliance Dashboard
├→ Compliant resources: green
├→ Non-compliant resources: red
└→ Reports generated
```

### Compliance Rules

- **S3:** Buckets must not be publicly readable
- **EBS:** Volumes must be encrypted
- **RDS:** Databases must use encryption
- **IAM:** Password policy must be enforced
- **Security Groups:** SSH must not be unrestricted

## Multi-Environment Strategy

### Environment Characteristics

```
┌─────────────┬──────────────┬──────────────┬───────────────┐
│ Aspect      │ Dev          │ Staging      │ Prod          │
├─────────────┼──────────────┼──────────────┼───────────────┤
│ State Key   │ dev/         │ staging/     │ prod/         │
│ EC2 Size    │ t3.micro     │ t3.small     │ t3.medium     │
│ RDS Class   │ db.t3.micro  │ db.t3.small  │ db.r5.large   │
│ Multi-AZ    │ false        │ false        │ true          │
│ Backup      │ 7 days       │ 14 days      │ 30 days       │
│ Compliance  │ Relaxed      │ Enforced     │ Strict        │
│ DR enabled  │ false        │ false        │ true          │
│ Cost        │ $100-150/mo  │ $300-400/mo  │ $1000+/mo     │
└─────────────┴──────────────┴──────────────┴───────────────┘
```

### Configuration Pattern

Each environment provides:

```hcl
# terraform/envs/dev/terraform.tfvars
environment = "dev"
instance_type = "t3.micro"
db_instance_class = "db.t3.micro"
multi_az = false
backup_retention_days = 7
enable_backup_dr = false
```

## Disaster Recovery Strategy

```
Production Infrastructure
    ↓
AWS Backup vault configured
    ↓
Backup plan with schedule (daily)
    ↓
Resources selected by tags
├→ RDS databases
├→ EBS volumes
└→ EC2 instances
    ↓
Backup vault stores snapshots
    ├→ Daily backups retained 30 days
    ├→ Weekly backups retained 90 days
    └→ Monthly backups retained 365 days
    ↓
Recovery Point Objective (RPO): 24 hours
Recovery Time Objective (RTO): 4 hours
```

### Backup Configuration

```hcl
module "backup_dr" {
  source = "../modules/backup-dr"

  enable_backup         = true
  backup_vault_name     = "production-backup-vault"
  backup_plan_name      = "production-backup-plan"
  backup_schedule       = "cron(0 2 ? * * *)"  # 2 AM daily
  retention_days        = 30
  retention_vault_days  = 365

  tags_to_backup = {
    BackupRequired = "true"
  }
}
```

## Tagging Strategy

All resources are tagged for:
- **Cost allocation** - Chargeback and cost center tracking
- **Automation** - CloudWatch events and Lambda targeting
- **Compliance** - AWS Config rule filtering
- **Lifecycle** - Auto-start/stop scheduling

### Standard Tags

```hcl
locals {
  common_tags = {
    Project     = "terraform-security-cost-optimization"
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = "devops"
    CreatedAt   = timestamp()
    CostCenter  = "engineering"
    BackupRequired = var.environment == "prod" ? "true" : "false"
    AutoStop    = var.environment == "prod" ? "false" : "true"
  }
}
```

## Data Flow Diagram

```
┌──────────────────────────────────────────────────┐
│            Developer/DevOps Team                 │
└─────────────────┬────────────────────────────────┘
                  │
         ┌────────▼─────────┐
         │ Git Repository   │
         └────────┬─────────┘
                  │
    ┌─────────────▼──────────────┐
    │  CI/CD Pipeline (security  │
    │  scanning, cost estimate)  │
    └─────────────┬──────────────┘
                  │
    ┌─────────────▼──────────────┐
    │  Manual Approval Gate      │
    └─────────────┬──────────────┘
                  │
    ┌─────────────▼──────────────┐
    │  Terraform Apply           │
    │  (deploy to AWS)           │
    └─────────────┬──────────────┘
                  │
       ┌──────────┼──────────┬─────────┐
       │          │          │         │
   ┌───▼──┐  ┌───▼──┐  ┌───▼──┐  ┌──▼────┐
   │ VPC  │  │ EC2  │  │ RDS  │  │ S3    │
   └──────┘  └──────┘  └──────┘  └───────┘
       │
   ┌───▼──────────────────────────┐
   │ Monitoring & Compliance      │
   ├──────────────┬───────────────┤
   │ CloudWatch   │ AWS Config    │
   │ + Alarms     │ + Rules       │
   ├──────────────┼───────────────┤
   │ EventBridge  │ AWS Budgets   │
   │ + Lambda     │ + Alerts      │
   └──────────────┴───────────────┘
       │
   ┌───▼──────────────────────────┐
   │ Notifications & Reports      │
   ├──────────────┬───────────────┤
   │ SNS Email    │ CloudWatch    │
   │ Alerts       │ Logs & Metrics│
   └──────────────┴───────────────┘
```

## References

- [Terraform Best Practices](https://www.terraform.io/language)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [Infrastructure as Code Best Practices](https://www.hashicorp.com/resources/infrastructure-as-code-best-practices)
- [Security Scanning Tools Comparison](https://www.checkov.io/)

---

**Next:** Review individual module implementations and security scanning workflows.
