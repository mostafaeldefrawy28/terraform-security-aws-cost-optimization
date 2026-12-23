# Checkov triage — December 23, 2026

## Reproduction and gate

Scan scope is the `terraform/` deployment and backend design, excluding the intentionally insecure teaching examples. Both scans used Checkov 3.4.15 without AWS credentials or Prisma Cloud API configuration. The baseline was commit `9f9d082`.

```bash
python3 -m venv .venv
.venv/bin/pip install checkov==3.4.15
.venv/bin/checkov -d terraform --framework terraform --compact
```

| Scan | Passed | Failed | Skipped | Parsing errors |
|---|---:|---:|---:|---:|
| Baseline | 143 | 48 | 0 | 0 |
| Hardened | 218 | 0 | 37 | 0 |

The 48 original findings comprise **32 fixed and 16 accepted**. New resources introduced five additional distinct exceptions. The 37 scanner skip records represent 21 distinct check/resource pairs because the graph scanner can report the same inline suppression through multiple environment roots. All 21 have explicit resource-level comments. The CI gate now fails on every unaccepted finding, including new high or critical findings. No blanket skips or soft-fail flags are used in the active workflow.

Checkov's offline JSON supplied no vendor severity values. The following severity is a local risk prioritization based on the affected control: High for direct confidentiality/access or audit visibility risk, Medium for material defense-in-depth or resilience, Low for cost and auxiliary operational controls. The classification is independent of the CI exit gate.

## Original findings

| Check | Resource | Severity | Disposition | Reason |
|---|---|---|---|---|---|
| `CKV_AWS_338` | `module.cost_optimization.aws_cloudwatch_log_group.cost_optimizer` | Medium | Fixed | Removed duplicate cost-optimizer log group; the canonical Lambda group has an explicit retention exception. |
| `CKV_AWS_158` | `module.cost_optimization.aws_cloudwatch_log_group.cost_optimizer` | High | Fixed | Configured a customer-managed KMS key scoped to the environment log group ARNs; duplicate Lambda log group ownership removed. |
| `CKV_AWS_260` | `module.ec2.aws_security_group.main` | High | Fixed | Restricted HTTP and HTTPS ingress to the actual VPC CIDR and associated the security group with that VPC. |
| `CKV_AWS_382` | `module.ec2.aws_security_group.main` | High | Fixed | Limited outbound traffic to TCP 80/443 for package retrieval and SSM, replacing unrestricted protocol/port egress. |
| `CKV_AWS_8` | `module.ec2.aws_instance.main[0]` | High | Fixed | Encrypted the EC2 root EBS volume. |
| `CKV_AWS_79` | `module.ec2.aws_instance.main[0]` | High | Fixed | Required IMDSv2 session tokens. |
| `CKV_AWS_135` | `module.ec2.aws_instance.main[0]` | Low | Fixed | Enabled EBS optimization for the EC2 instance configuration. |
| `CKV_AWS_8` | `module.ec2.aws_instance.main[1]` | High | Fixed | Encrypted the EC2 root EBS volume. |
| `CKV_AWS_79` | `module.ec2.aws_instance.main[1]` | High | Fixed | Required IMDSv2 session tokens. |
| `CKV_AWS_135` | `module.ec2.aws_instance.main[1]` | Low | Fixed | Enabled EBS optimization for the EC2 instance configuration. |
| `CKV_AWS_26` | `module.monitoring.aws_sns_topic.notifications` | High | Fixed | Enabled SNS server-side encryption with the AWS-managed SNS key. |
| `CKV_AWS_338` | `module.monitoring.aws_cloudwatch_log_group.app` | Medium | Accepted | Keep lab retention at 7 days in dev/staging and 30 in prod to bound storage costs. |
| `CKV_AWS_158` | `module.monitoring.aws_cloudwatch_log_group.app` | High | Fixed | Configured a customer-managed KMS key scoped to the environment log group ARNs; duplicate Lambda log group ownership removed. |
| `CKV_AWS_338` | `module.monitoring.aws_cloudwatch_log_group.lambda` | Medium | Accepted | Keep lab retention at 7 days in dev/staging and 30 in prod to bound storage costs. |
| `CKV_AWS_158` | `module.monitoring.aws_cloudwatch_log_group.lambda` | High | Fixed | Configured a customer-managed KMS key scoped to the environment log group ARNs; duplicate Lambda log group ownership removed. |
| `CKV_AWS_157` | `module.rds.aws_db_instance.main` | Medium | Accepted | Multi-AZ defaults on in prod and off in dev/staging to bound lab spend. |
| `CKV_AWS_353` | `module.rds.aws_db_instance.main` | Low | Accepted | Database performance telemetry is deferred pending an approved workload and monitoring budget. |
| `CKV_AWS_293` | `module.rds.aws_db_instance.main` | Medium | Accepted | Deletion protection is enabled in prod; disposable dev/staging databases allow intentional teardown. |
| `CKV_AWS_118` | `module.rds.aws_db_instance.main` | Medium | Accepted | Enhanced OS monitoring is deferred for the cost-bounded lab; review before a real production deployment. |
| `CKV_AWS_226` | `module.rds.aws_db_instance.main` | Medium | Fixed | Enabled automatic minor database upgrades. |
| `CKV_AWS_300` | `module.s3.aws_s3_bucket_lifecycle_configuration.main[0]` | Low | Fixed | Abort incomplete multipart uploads after seven days. |
| `CKV_AWS_394` | `module.vpc.aws_availability_zones.available` | Medium | Accepted | Region-portable lab discovers available zones; pin zone IDs before managing long-lived deployed subnets. |
| `CKV_AWS_130` | `module.vpc.aws_subnet.public[0]` | High | Fixed | Disabled automatic public-IP assignment; the public route and explicit NAT EIP remain. |
| `CKV_AWS_130` | `module.vpc.aws_subnet.public[1]` | High | Fixed | Disabled automatic public-IP assignment; the public route and explicit NAT EIP remain. |
| `CKV2_AWS_11` | `module.vpc.aws_vpc.main` | High | Fixed | Added encrypted VPC flow logs with a dedicated account/region-scoped delivery role. |
| `CKV2_AWS_12` | `module.vpc.aws_vpc.main` | High | Fixed | Managed the default security group with no ingress or egress rules. |
| `CKV2_AWS_62` | `aws_s3_bucket.terraform_state` | Low | Accepted | State access is captured by S3 logging; no event consumer is provisioned in this lab. |
| `CKV2_AWS_62` | `aws_s3_bucket.terraform_state_logs` | Low | Accepted | Terminal access-log bucket has no event-processing consumer. |
| `CKV2_AWS_62` | `module.aws_config.aws_s3_bucket.config` | Low | Accepted | Config delivers history and evaluates rules without an S3 event consumer. |
| `CKV2_AWS_62` | `module.s3.aws_s3_bucket.main` | Low | Accepted | No event-driven workload consumes application bucket notifications in this lab. |
| `CKV2_AWS_48` | `module.aws_config.aws_config_configuration_recorder.main` | Medium | Fixed | Explicitly enabled recording of supported global resource types. |
| `CKV2_AWS_61` | `aws_s3_bucket.terraform_state` | Medium | Fixed | Added lifecycle rules for old object versions and incomplete uploads; retain current state and Config history. Access logs expire after 365 days. |
| `CKV2_AWS_61` | `aws_s3_bucket.terraform_state_logs` | Medium | Fixed | Added lifecycle rules for old object versions and incomplete uploads; retain current state and Config history. Access logs expire after 365 days. |
| `CKV2_AWS_61` | `module.aws_config.aws_s3_bucket.config` | Medium | Fixed | Added lifecycle rules for old object versions and incomplete uploads; retain current state and Config history. Access logs expire after 365 days. |
| `CKV2_AWS_6` | `module.aws_config.aws_s3_bucket.config` | High | Fixed | Enabled all four S3 public-access blocking controls for the Config bucket. |
| `CKV_AWS_18` | `module.aws_config.aws_s3_bucket.config` | Medium | Fixed | Configured S3 server access logging to a private per-environment destination with source-scoped delivery. |
| `CKV_AWS_18` | `module.s3.aws_s3_bucket.main` | Medium | Fixed | Configured S3 server access logging to a private per-environment destination with source-scoped delivery. |
| `CKV_AWS_145` | `aws_s3_bucket.terraform_state_logs` | Medium | Accepted | S3 server access log destinations require SSE-S3 for reliable delivery. |
| `CKV_AWS_145` | `module.aws_config.aws_s3_bucket.config` | Medium | Fixed | Enabled SSE-KMS for the application bucket (AWS-managed S3 key) and Config delivery (customer-managed key with scoped delivery permissions). |
| `CKV_AWS_145` | `module.s3.aws_s3_bucket.main` | Medium | Fixed | Enabled SSE-KMS for the application bucket (AWS-managed S3 key) and Config delivery (customer-managed key with scoped delivery permissions). |
| `CKV2_AWS_64` | `aws_kms_key.terraform_state` | Medium | Fixed | Explicitly defined the account-local IAM delegation policy on the KMS key, equivalent to AWS default key-policy delegation. No external principals are granted access. |
| `CKV2_AWS_64` | `module.backup_dr.aws_kms_key.backup` | Medium | Fixed | Explicitly defined the account-local IAM delegation policy on the KMS key, equivalent to AWS default key-policy delegation. No external principals are granted access. |
| `CKV2_AWS_64` | `module.rds.aws_kms_key.rds` | Medium | Fixed | Explicitly defined the account-local IAM delegation policy on the KMS key, equivalent to AWS default key-policy delegation. No external principals are granted access. |
| `CKV_AWS_144` | `aws_s3_bucket.terraform_state` | Medium | Accepted | Single-region lab state; versioning and retained history protect against accidental edits, not regional loss. |
| `CKV_AWS_144` | `aws_s3_bucket.terraform_state_logs` | Medium | Accepted | Single-region lab avoids replication storage and transfer charges. |
| `CKV_AWS_144` | `module.aws_config.aws_s3_bucket.config` | Medium | Accepted | Single-region lab retains Config history locally without cross-region copy charges. |
| `CKV_AWS_144` | `module.s3.aws_s3_bucket.main` | Medium | Accepted | Single-region cost-control design; cross-region disaster recovery is a separate decision. |
| `CKV_AWS_21` | `aws_s3_bucket.terraform_state_logs` | Medium | Fixed | Enabled versioning for the state access-log bucket. |

## Additional accepted exceptions for new resources

| Check | Resource | Severity | Reason |
|---|---|---|---|
| `CKV2_AWS_62` | `module.s3_access_logs.aws_s3_bucket.main` | Low | Terminal access-log bucket has no event-processing consumer. |
| `CKV_AWS_144` | `module.s3_access_logs.aws_s3_bucket.main` | Medium | Single-region lab avoids replication storage and transfer charges. |
| `CKV_AWS_145` | `module.s3_access_logs.aws_s3_bucket.main` | Medium | S3 server access log destinations require SSE-S3 for reliable delivery. |
| `CKV_AWS_18` | `module.s3_access_logs.aws_s3_bucket.main` | Medium | Terminal log destination avoids recursive access logging; app and Config source buckets log here. |
| `CKV_AWS_338` | `module.vpc.aws_cloudwatch_log_group.flow` | Medium | Flow logs use 7-day dev/staging or 30-day prod retention to cap lab ingestion and storage costs. |

## Related least-privilege changes

- EC2 start/stop IAM permissions use the caller account and configured region, require both `Environment` and `AutoStop=true` tags, and exclude production. Lambda action selection enforces the same requirements in dry-run and active modes. The default remains report-only and dry-run. Eleven mocked tests include non-production opt-in and production exclusion.
- AWS Config delivery uses an explicit KMS key and restricted IAM role actions; the AWS-managed `AWS_ConfigRole` policy records resource configuration. The S3 bucket and object permissions are separately scoped.
- The S3 log destination policies restrict the logging service by source account, bucket and prefix. Terminal buckets use SSE-S3 for supported server-access-log delivery. CloudWatch Logs uses a scoped CMK and the VPC flow-log publishing role is limited to its log destination, with the required log-group discovery permission.
- The duplicate cost-optimizer Lambda log group was removed from its schedule module, retaining the canonical monitoring module output and one owner for the log group.

## Runtime and cost boundaries

Terraform formatting and backend-free validation passed for the backend, dev, staging and prod roots using the existing provider lockfiles. No plan, apply, real AWS API mutation, measured cost reduction or runtime delivery test was performed. Before any authorized deployment, review the additional KMS keys, flow-log ingestion, retained log objects and version storage costs; verify S3 log delivery, Config snapshots, KMS grants and SNS publishers in the target account. The state bucket retains current state indefinitely and noncurrent versions for 365 days. AWS Config currently assumes one recorder per account/region; use separate account/region boundaries or shared Config ownership for multiple environments. For durable production use, resolve the accepted retention, HA, telemetry, replication and zone-pinning trade-offs according to recovery and compliance requirements. Existing deployed state, if any, needs a reviewed migration plan before changing duplicate log ownership or replacing resources.

## AWS references

- [S3 server access log delivery permissions](https://docs.aws.amazon.com/AmazonS3/latest/userguide/enable-server-access-logging.html) and [destination encryption requirements](https://docs.aws.amazon.com/AmazonS3/latest/userguide/troubleshooting-server-access-logging.html)
- [CloudWatch Logs KMS encryption context](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/encrypt-log-data-kms.html)
- [VPC flow log delivery role](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-iam-role.html)
- [AWS Config KMS delivery permissions](https://docs.aws.amazon.com/config/latest/developerguide/s3-kms-key-policy.html) and [Config IAM permissions](https://docs.aws.amazon.com/config/latest/developerguide/iamrole-permissions.html)
- [KMS default key policy and IAM delegation](https://docs.aws.amazon.com/kms/latest/developerguide/key-policy-default.html)
