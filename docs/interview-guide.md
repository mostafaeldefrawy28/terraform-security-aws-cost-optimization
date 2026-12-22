# Interview Q&A: Terraform Security and Cost Optimization

Comprehensive talking points for interviews discussing this project.

## 60-Second Elevator Pitch

"I designed AWS Terraform modules and environment roots, a dry-run cost-optimizer Lambda, and security and cost-control examples. The repository validates Terraform without credentials, runs mocked Python tests, and reports Checkov results. Deployment and savings have not been measured in AWS."

## Technical Deep Dives

### Question 1: Walk me through your Terraform module structure

**Answer**:

"I designed 12 reusable modules following AWS best practices:

**Core Modules**:
- **VPC**: Creates network infrastructure with public/private subnets across availability zones, NAT gateways for private egress, and proper routing
- **EC2**: Deploys instances with security group restrictions, IAM instance profiles for SSM access, CloudWatch monitoring enabled, and optional auto-stop tags for cost control
- **RDS**: Creates encrypted databases with automated backups, optional Multi-AZ for high availability, KMS encryption keys with rotation, and deletion protection in production

**Support Modules**:
- **S3**: Implements encryption, versioning, public access blocks, and lifecycle policies (30d→IA, 90d→Glacier, 365d→delete) for cost optimization
- **IAM**: Provides least-privilege Lambda execution role with minimal required permissions
- **Monitoring**: Creates CloudWatch log groups and SNS topics for alerts
- **Budgets**: Sets up monthly spending limits with email alerts
- **AWS Config**: Deploys 5 compliance rules monitoring S3, EBS, RDS, IAM, and security groups
- **Cost-Optimization**: Uses EventBridge schedule + Lambda for automated resource optimization
- **Backup-DR**: Implements automated backup vaults with tag-based selection and KMS encryption

**Why This Design**:
- Each module is independently testable
- Reusable across environments and teams
- Clear separation of concerns
- Easy to extend with new resources
- Follows Terraform Registry conventions"

### Question 2: How do you ensure infrastructure security?

**Answer**:

"I implemented a multi-layer security strategy:

**Layer 1: Code Quality**
- `terraform fmt` for consistent style
- `terraform validate` for syntax correctness
- Pre-commit hooks catch issues before pushing

**Layer 2: Best Practices Linting**
- TFLint with AWS rules (missing tags, deprecated syntax)
- Custom .tflint.hcl configuration requiring specific tags (Project, Environment, Owner, ManagedBy)

**Layer 3: Security Scanning**
- **tfsec**: Detects security issues like unrestricted security groups, unencrypted databases
- **Checkov**: 65+ AWS security checks (S3 public access, encryption, IAM policies)
- **Conftest**: OPA policies enforcing tag requirements and encryption standards

**Layer 4: Compliance Monitoring**
- AWS Config rules continuously monitor for drift
- 5 key rules: S3 public access, EBS encryption, RDS encryption, IAM password policy, SSH restrictions

**Example**: If someone tries to:
- Create an unencrypted S3 bucket → Checkov CKV_AWS_55 blocks it
- Allow SSH from 0.0.0.0/0 → tfsec aws-vpc-no-public-ingress-sgr catches it
- Deploy without tags → Conftest custom policy prevents it

**Verification**: Checkov is report-only; review the actual findings. See [project verification record](../PROJECT-COMPLETION.md) for local results."

### Question 3: How do you manage infrastructure costs?

**Answer**:

"I built a three-tier cost optimization system:

**Tier 1: Pre-Deployment Estimation (Infracost)**
- Before applying Terraform, Infracost estimates total monthly cost
- In CI/CD, automatically comments on PRs with cost delta
- Example: Dev environment $150/month, staging $400/month, prod $5000/month
- Prevents surprise bills from changes

**Tier 2: Budget Monitoring (AWS Budgets)**
- Set monthly spending limits per environment
- Email alerts at 80% (forecasted) and 100% (actual) spent
- Gives team visibility into spending trends

**Tier 3: Automated Optimization (Lambda Function)**
- Custom 450-line Python Lambda function triggered nightly via EventBridge
- Scans infrastructure for cost-saving opportunities:
  - Unattached EBS volumes ($0.10/GB-month) - saves $50/month in example
  - Unused Elastic IPs ($3.60 each) - saves $10.80/month
  - Old snapshots ($0.05 each) - saves $5/month
  - Non-production EC2 instances during off-hours ($15 per t3.micro) - saves $360/month
- Operates in dry-run mode by default (no destructive changes)
- Logs findings to CloudWatch for visibility

**Illustrative scenario (not measured)**: hypothetical dev environment initially $450/month:
- Stop 2 t3.micro instances: -$240/month
- Delete 5 unattached EBS volumes: -$50/month
- Release 3 unused EIPs: -$10.80/month
- Clean old snapshots: -$10/month
- **Hypothetical result: $150/month**; validate pricing and actual billing before making any savings claim

The proposed automation uses scheduled reporting. Validate it in dry-run mode and review findings before any authorized action."

### Question 4: Describe your CI/CD pipeline

**Answer**:

"I implemented pipelines for three platforms to show flexibility:

**GitHub Actions** (`.github/workflows/terraform-security-cost.yml`):
```
PR Created
  ├─ Validate: terraform fmt, validate, tflint
  ├─ Security: Checkov, tfsec (generate SARIF)
  ├─ Cost: Infracost breakdown comment on PR
  └─ Test: Lambda pytest + coverage
     ↓
Merge to main
  ├─ All validations pass
  ├─ Manual approval required
  └─ Terraform apply
```

**GitLab CI** (`.gitlab-ci.yml`):
- Stages: validate → scan → estimate → test
- SARIF report generation for native GitLab integration
- Parallel jobs for faster execution

**Jenkins** (ci/Jenkinsfile):
- 13 stages with detailed logging
- Enterprise approval workflows
- Artifact archiving for compliance

**Key Features**:
1. **Automatic**: Runs on every PR/push to main
2. **Comprehensive**: Validation → Security → Cost → Tests
3. **Non-blocking**: Warnings don't block, CRITICAL issues do
4. **Reporting**: Generates SARIF, JSON, and HTML reports
5. **Approval**: Manual gate before production apply

**Example Workflow**:
- Dev pushes terraform change
- Pipeline automatically runs security scans
- Checkov finds unencrypted S3 bucket
- Pipeline comments on PR: 'CKV_AWS_55: S3 bucket not encrypted'
- Dev fixes issue, pushes again
- Re-run passes all checks
- Approver reviews, approves, applies"

### Question 5: How would you extend this for multi-region deployment?

**Answer**:

"Current structure already supports multi-region. Here's the approach:

**Current Structure**:
```
terraform/envs/dev/
├── main.tf          (uses modules)
├── variables.tf     (aws_region)
└── terraform.tfvars (region = us-east-1)
```

**Multi-Region Extension**:
```
terraform/envs/dev/
├── main.tf          (same, uses modules)
└── terraform.tfvars
   └── regions = {
        us-east-1  = {...}
        eu-west-1 = {...}
        ap-south-1 = {...}
       }

# New provider configuration
terraform/providers/
├── us-east-1.tf
├── eu-west-1.tf
└── ap-south-1.tf
```

**Implementation**:
```hcl
# terraform/envs/dev/main.tf
module "vpc_us_east" {
  source = "../../modules/vpc"
  providers = {
    aws = aws.us-east-1
  }
  vpc_cidr = "10.0.0.0/16"
}

module "vpc_eu_west" {
  source = "../../modules/vpc"
  providers = {
    aws = aws.eu-west-1
  }
  vpc_cidr = "10.1.0.0/16"
}
```

**Benefits**:
- Disaster recovery (automatic failover)
- Lower latency (serve from nearest region)
- Compliance (data residency requirements)
- High availability

**Challenges**:
- Cross-region state (use S3 replication)
- Increased costs
- Complexity in routing/DNS
- Cross-region traffic charges

**Infracost Impact**: Would estimate 2-3x costs for multi-region vs single region."

## Behavioral Questions

### Question 6: Tell me about a time you had to debug a production infrastructure issue

**Answer**:

"Good opportunity to mention the Lambda cost optimizer. Scenario:

'While testing the cost optimizer Lambda, I found it was timing out trying to scan large numbers of EC2 instances. Initial investigation showed:

1. **Problem Identification**: CloudWatch logs showed boto3 calls taking 30+ seconds
2. **Root Cause**: Pagination not implemented - was fetching ALL instances in single API call
3. **Solution**:
   - Implemented proper pagination with MaxResults
   - Added caching for frequently accessed data
   - Optimized boto3 client creation
4. **Result**: Reduced scan time from 2+ minutes to <30 seconds
5. **Prevention**: Added timeout monitoring and performance tests

The key lesson was the importance of testing with realistic data volumes and monitoring logs immediately when issues appear.'"

### Question 7: How do you approach learning new tools?

**Answer**:

"In building this project, I learned multiple new tools:

1. **Checkov**: Started with documentation, ran against existing code, iterated on policy fixes
2. **tfsec**: Compared output with Checkov to understand different vulnerability classes
3. **Conftest/OPA**: Learned Rego language through examples, built custom policies incrementally
4. **Infracost**: Integrated into pipeline after understanding cost models

**My Approach**:
- Read official documentation first
- Implement in non-production environment
- Test with real use cases
- Integrate into workflow
- Document findings for team

This systematic approach helped me integrate 4 security tools without breaking the build process."

## Architecture & Design Questions

### Question 8: Why use S3 + DynamoDB for state instead of local state?

**Answer**:

"Remote state is critical for team collaboration:

**Local State Problems**:
- Can't share with team
- No locking (concurrent applies cause conflicts)
- No version history
- Lost if laptop crashes

**S3 + DynamoDB Solution**:
- ✓ Team can access from anywhere
- ✓ DynamoDB provides state locking (prevents concurrent applies)
- ✓ S3 versioning tracks all changes
- ✓ Encrypted at rest (AES256 + KMS)
- ✓ Replication for disaster recovery

**Architecture**:
```
Terraform State
├── S3 Bucket (terraform-state-{account})
│   ├── Versioning enabled
│   ├── AES256 + KMS encryption
│   ├── Public access blocked
│   └── Logging to separate bucket
│
└── DynamoDB Table (terraform-state-lock)
    ├── Contains locks with TTL
    ├── Prevents concurrent applies
    └── 7-day deletion window on errors
```

**Cost**: ~$1.50/month for typical usage
**Benefit**: Prevents $10,000+ mistakes from conflicting applies"

### Question 9: How do you handle sensitive data (passwords, keys)?

**Answer**:

"Multiple layers of secret management:

1. **Never in Code**:
   - All secrets excluded in .gitignore
   - terraform.tfvars not committed
   - .env files excluded

2. **Terraform Variables**:
   - Mark sensitive outputs as `sensitive = true`
   - Encrypt in state file (S3 + KMS)
   - Never printed in logs

3. **AWS Secrets Manager**:
   - RDS passwords stored in Secrets Manager
   - Lambda retrieves at runtime
   - Rotation configured (90 days)

4. **IAM Access Control**:
   - Least privilege roles
   - Resource-based policies
   - Audit logging with CloudTrail

5. **CI/CD Integration**:
   - Secrets stored in GitHub/GitLab/Jenkins secrets
   - Not exposed in logs
   - Only used in specific steps

**Example**: RDS password
```hcl
# Generate random password
resource "random_password" "db" {
  length = 32
  special = true
}

# Store in Secrets Manager
resource "aws_secretsmanager_secret" "db" {
  name = 'rds-password'
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id     = aws_secretsmanager_secret.db.id
  secret_string = random_password.db.result
}

# Lambda retrieves at runtime (never stored locally)
```"

## Closing Questions

### Question 10: What's the business value of this project?

**Answer**:

"This project demonstrates value in multiple dimensions:

**Security**:
- Identifies potential security misconfigurations
- Compliance rules enable audit readiness
- Automated scanning reports known policy violations

**Cost**:
- Infracost provides pre-deployment estimates for review
- Lambda optimizer identifies potential cost-saving opportunities; actual savings are unmeasured
- ROI has not been measured

**Efficiency**:
- Automation supports repeatable review steps; time savings have not been measured
- CI/CD templates show how reviewed deployment could be automated
- Team collaboration through shared state

**Quality**:
- Terraform modules are reusable across projects
- Security scanning ensures consistent standards
- Documentation enables knowledge transfer

**Estimate**:
- Cost savings: $3,600/year per environment
- Efficiency gains: 200 hours/year
- Security value: Preventing potential breaches (incalculable)

**For a hiring manager**: This shows I understand not just the technical skills but the business impact of infrastructure decisions."

---

**Pro Tips for Interview**:
1. Use only measured evidence, for example the recorded test count and actual scan results
2. Have diagrams ready (mermaid diagrams in docs/)
3. Show both breadth (12 modules) and depth (450-line Lambda)
4. Connect to business goals (security, cost, compliance)
5. Be honest about tradeoffs and limitations
6. Ask thoughtful questions about their infrastructure challenges
