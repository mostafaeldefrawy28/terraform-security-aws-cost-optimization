# Cost Optimization: Strategy and Implementation

## Overview

This project implements a multi-layered cost optimization strategy that combines:

1. **Cost Estimation** - Infracost for pre-deploy cost visibility
2. **Budget Enforcement** - AWS Budgets with alerts
3. **Resource Optimization** - Automated non-production resource management
4. **Lifecycle Management** - S3 lifecycle policies
5. **Architectural Efficiency** - Right-sized resources per environment

## Cost Optimization Architecture

```
                    Developer Decision
                           │
         ┌─────────────────┼─────────────────┐
         │                 │                 │
    ┌────▼─────┐      ┌───▼────┐      ┌────▼────┐
    │ Infracost │      │  Plan   │      │ Budgets  │
    │ Estimate  │      │ Review  │      │ Check    │
    └────┬─────┘      └───┬────┘      └────┬────┘
         │                 │                 │
         └─────────────────┼─────────────────┘
                           │
                    ┌──────▼──────┐
                    │   APPLY OK? │
                    └──────┬──────┘
                           │
         ┌─────────────────┴─────────────────┐
         │     AWS Resources Created         │
         ├──────────────────────────────────┤
         │ VPC | EC2 | RDS | S3 | etc      │
         └─────────────────┬─────────────────┘
                           │
         ┌─────────────────┴─────────────────┐
         │   Ongoing Cost Monitoring         │
         ├──────────────────────────────────┤
         │  AWS Budgets          → Alerts    │
         │  EventBridge Schedule → Lambda    │
         │  Cost Optimizer       → Reports   │
         └──────────────────────────────────┘
```

## Cost Control Mechanisms

### 1. Infracost: Pre-Deployment Estimation

**Purpose:** Estimate infrastructure cost changes before terraform apply

**Integration Points:**
- CI/CD pipeline (GitHub Actions, Jenkins, GitLab CI)
- Pull request comments with cost delta
- Cost threshold checks
- Baseline comparisons

**Example Flow:**

```
Developer submits PR with new EC2 instance
             ↓
GitHub Actions runs terraform plan
             ↓
Infracost estimates: +$50/month
             ↓
Infracost comment posted to PR:
  "This PR will increase monthly costs by $50"
  "Est. prod spend: $2,050 (+2.4%)"
             ↓
Developer reviews cost impact
             ↓
Team approves or suggests optimization
             ↓
Terraform apply approved
```

**Usage:**

```bash
# Install
brew install infracost
# or via Docker
docker run --rm -it -v $PWD:/code infracost/infracost

# Set API key
export INFRACOST_API_KEY=your-api-key

# Estimate current plan
infracost breakdown --path terraform/envs/prod/

# Compare against baseline
infracost diff --path terraform/envs/prod/ --compare-to baseline.json

# Generate report
infracost breakdown --path terraform/envs/prod/ --format json > cost-report.json
infracost breakdown --path terraform/envs/prod/ --format html > cost-report.html
```

### 2. AWS Budgets: Spend Monitoring

**Purpose:** Monitor infrastructure spending and alert on overruns

**Implementation:** `terraform/modules/budgets/`

**Alert Types:**

| Alert Type | When Triggered | Action |
|------------|---|---|
| **Forecasted** | Month-to-date spending forecasts overrun | Early warning |
| **Actual** | Real spending hits threshold | Immediate action |
| **Percentage** | Spending at 80%/100% of budget | Escalating alerts |

**Example Budget Configuration:**

```hcl
module "aws_budgets" {
  source = "../modules/budgets"

  budget_name = "production-monthly"
  budget_limit = 5000  # $5,000/month

  alerts = [
    {
      comparison_operator = "GREATER_THAN"
      threshold          = 80      # Alert at 80%
      threshold_type     = "PERCENTAGE"
      notification_type  = "FORECASTED"
      email             = "ops@company.com"
    },
    {
      comparison_operator = "EQUAL_TO"
      threshold          = 100     # Alert at 100%
      threshold_type     = "PERCENTAGE"
      notification_type  = "ACTUAL"
      email             = "ops@company.com"
    }
  ]
}
```

**AWS Console View:**

```
Budget Dashboard
├─ Production Monthly Budget: $5,000
├─ Budgeted: $5,000
├─ Forecasted: $4,850
├─ Actual (YTD): $3,200 (64%)
├─ Remaining: $1,800
└─ Status: ON TRACK ✓
```

### 3. EventBridge + Lambda: Automated Optimization

**Purpose:** Automatically optimize non-production resources

**Implementation:** `terraform/modules/cost-optimization/` + `lambda/cost-optimizer/`

**Flow:**

```
Daily 02:00 UTC
        ↓
EventBridge schedule triggers
        ↓
Lambda function starts
        ├─→ Check environment (skip prod)
        ├─→ Scan resources by tags
        ├─→ Identify optimization candidates
        ├─→ Apply optimizations (if dry_run=false)
        └─→ Generate report
        ↓
CloudWatch logs recorded
        ↓
SNS notification sent
```

**Configuration:**

```hcl
module "cost_optimization" {
  source = "../modules/cost-optimization"

  # Safety controls
  dry_run               = true  # Report-only by default
  enabled_environments  = ["dev", "staging"]  # Never prod

  # Schedules
  schedule_expression   = "cron(0 2 ? * * *)"  # 2 AM daily

  # Automation modes
  enable_ec2_stop_start = true
  enable_ebs_cleanup    = true
  enable_eip_detection  = true
  enable_snapshot_cleanup = true

  # Retention policies
  snapshot_retention_days = 30

  # Resource targeting
  tags_to_optimize = {
    AutoStop       = "true"
    Environment    = ["dev", "staging"]
    Schedule       = "office-hours"
  }
}
```

### 4. S3 Lifecycle Policies

**Purpose:** Automatically transition S3 objects to cheaper storage tiers

**Implementation:** `terraform/modules/s3/`

**Transition Strategy:**

```
S3 Standard (Hot)
└─ 30 days
   └─ S3 Standard-IA (Warm)
      └─ 90 days
         └─ S3 Glacier (Cold)
            └─ 365 days
               └─ Delete
```

**Cost Impact:**

| Tier | Storage Cost | Retrieval | Use Case |
|------|---|---|---|
| Standard | $0.023/GB/month | Immediate | Active data |
| Standard-IA | $0.0125/GB/month | Slower | Infrequent access |
| Glacier | $0.004/GB/month | Hours | Archive |

**Configuration:**

```hcl
module "s3" {
  source = "../modules/s3"

  bucket_name = "app-data-prod"

  # Lifecycle policy
  lifecycle_rules = [
    {
      name = "archive-old-logs"
      filter_prefix = "logs/"

      transition_to_ia_days = 30
      transition_to_glacier_days = 90
      transition_to_deep_archive_days = 180
      expiration_days = 365
    },
    {
      name = "delete-old-temp"
      filter_prefix = "temp/"

      expiration_days = 7
    }
  ]
}
```

## Environment-Based Cost Optimization

### Development Environment

**Goal:** Minimize cost for rapid iteration

**Strategies:**
- Use smallest instance types (t3.micro)
- Single-AZ deployments
- Minimal backups
- No redundancy
- Shared resources where possible

**Estimated Monthly Cost:** $100-150

**Configuration:**
```hcl
# terraform/envs/dev/terraform.tfvars
environment = "dev"
instance_type = "t3.micro"
db_instance_class = "db.t3.micro"
multi_az = false
backup_retention_days = 7
enable_backup_dr = false
```

### Staging Environment

**Goal:** Test production-like setup with cost control

**Strategies:**
- Medium instance sizes (t3.small)
- Single-AZ with optional Multi-AZ testing
- 2-week backups
- Limited redundancy
- Cost monitoring enabled

**Estimated Monthly Cost:** $300-400

**Configuration:**
```hcl
# terraform/envs/staging/terraform.tfvars
environment = "staging"
instance_type = "t3.small"
db_instance_class = "db.t3.small"
multi_az = false
backup_retention_days = 14
enable_backup_dr = false
```

### Production Environment

**Goal:** Optimize cost with reliability

**Strategies:**
- Appropriate instance sizes (t3.medium+)
- Multi-AZ deployments
- 30-day backup retention
- Auto-scaling groups
- Reserved instances (optional)
- Comprehensive monitoring

**Estimated Monthly Cost:** $1,000+

**Configuration:**
```hcl
# terraform/envs/prod/terraform.tfvars
environment = "prod"
instance_type = "t3.medium"
db_instance_class = "db.r5.large"
multi_az = true
backup_retention_days = 30
enable_backup_dr = true
```

## Lambda Cost Optimizer Function

**Location:** `lambda/cost-optimizer/app.py`

**Modes of Operation:**

### report-only
Scan and report without making changes
```bash
LAMBDA_MODE=report-only python app.py
```

### ec2-stop-non-prod
Stop EC2 instances in non-prod environments
```bash
LAMBDA_MODE=ec2-stop python app.py
DRY_RUN=false
```

### ec2-start-non-prod
Start stopped EC2 instances
```bash
LAMBDA_MODE=ec2-start python app.py
```

### detect-unused-ebs
Find unattached EBS volumes
```bash
LAMBDA_MODE=detect-ebs python app.py
```

### detect-unused-eip
Find unused Elastic IPs
```bash
LAMBDA_MODE=detect-eip python app.py
```

### detect-old-snapshots
Find snapshots older than retention policy
```bash
LAMBDA_MODE=detect-snapshots python app.py
SNAPSHOT_RETENTION_DAYS=30
```

## Cost Reporting

### Daily Report

Lambda generates CloudWatch logs:

```json
{
  "timestamp": "2024-05-21T02:00:00Z",
  "environment": "dev",
  "dry_run": true,
  "summary": {
    "ec2_instances_scanned": 12,
    "ec2_instances_stopped": 3,
    "potential_savings": 45.50,
    "unattached_ebs_volumes": 2,
    "unused_elastic_ips": 1,
    "old_snapshots": 5
  },
  "actions": [
    {
      "resource": "i-0123456789abcdef0",
      "action": "stop",
      "reason": "dev-instance, AutoStop=true",
      "status": "would_stop_dry_run",
      "potential_savings": 15.17
    }
  ]
}
```

### Monthly Report

Generated via:
```bash
make reports
```

Includes:
- Actual spending vs budget
- Cost trends
- Optimization opportunities
- Resource efficiency metrics
- Forecast for next month

## Cost Optimization Best Practices

### 1. **Right-Size Resources**
- Monitor actual usage (CPU, memory, I/O)
- Use CloudWatch metrics to guide sizing
- Start small, scale up only if needed

### 2. **Schedule Non-Production Resources**
- Stop dev/staging instances outside business hours
- Use tags to automate scheduling
- Verify schedules don't impact critical processes

### 3. **Clean Up Unused Resources**
- Regularly audit for orphaned resources
- Delete unused EBS volumes, snapshots, IPs
- Remove old backups per retention policy
- Terminate unused EC2 instances

### 4. **Use Reserved Instances (Optional)**
- For predictable production workloads
- 1-year or 3-year commitments
- Can save 30-70% vs on-demand

### 5. **Implement Tagging Strategy**
- Consistent tags for cost allocation
- Enable cost center chargeback
- Automate resource lifecycle via tags

### 6. **Monitor Continuously**
- Set up AWS Budgets alerts
- Review AWS Cost Explorer monthly
- Track trends and anomalies
- Act on recommendations

## Troubleshooting

### Problem: Infracost API Key Not Set

```bash
Error: INFRACOST_API_KEY not set

Solution:
1. Get free API key: https://www.infracost.io/pricing/
2. Export: export INFRACOST_API_KEY=your-key
3. Verify: infracost status
```

### Problem: Budget Alert Not Triggered

```
AWS Budgets shows no alert despite overspend

Solution:
1. Verify threshold percentage is set correctly
2. Check email subscription in AWS SNS
3. Ensure budget is "Active" not "Inactive"
4. Wait 24 hours for spend data to update
```

### Problem: Lambda Function Times Out

```
Lambda cost optimizer times out scanning resources

Solution:
1. Increase Lambda timeout: timeout = 300  # 5 minutes
2. Increase memory: memory_size = 512  # 256 MB default
3. Reduce scope: limit regions or tags scanned
4. Check CloudWatch logs for bottlenecks
```

## References

- [Infracost Documentation](https://www.infracost.io/docs/)
- [AWS Budgets Best Practices](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-best-practices.html)
- [AWS Cost Explorer](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/cost-explorer-what-is.html)
- [S3 Lifecycle Policies](https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lifecycle-mgmt.html)

---

**Next:** Learn about AWS Budgets configuration and monitoring strategies.
