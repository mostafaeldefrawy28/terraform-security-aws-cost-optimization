# Troubleshooting Guide

Common issues and solutions.

## Terraform Issues

### "Error: error reading state"

**Cause**: State file corruption or permission issues

**Solution**:
```bash
# Backup state
aws s3 cp s3://terraform-state-bucket/env:/dev/terraform.tfstate backup.tfstate

# Refresh state
terraform refresh

# Or recreate from remote
rm -f .terraform/terraform.tfstate*
terraform init
```

### "Error: A resource with the ID already exists"

**Cause**: Terraform doesn't recognize existing AWS resource

**Solution**:
```bash
# Import the resource
terraform import aws_instance.example i-1234567890

# Or remove from state and recreate
terraform state rm aws_instance.example
terraform apply
```

### "Error: backend initialization required"

**Cause**: Backend not configured

**Solution**:
```bash
cd terraform/envs/dev
cp backend.tf.example backend.tf
nano backend.tf  # Update bucket and table names
terraform init
```

### "Error: locks could not be acquired"

**Cause**: Another process has state lock

**Solution**:
```bash
# Check lock
terraform force-unlock LOCK_ID

# Find LOCK_ID in DynamoDB
aws dynamodb scan --table-name terraform-state-lock
```

## Security Scanning Issues

### "Checkov not found"

**Solution**:
```bash
pip install checkov
# Or
bash scripts/install-tools.sh
```

### "tfsec command not found"

**Solution**:
```bash
brew install tfsec
# Or Linux:
curl https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install.sh | sh
bash scripts/install-tools.sh
```

### "TFLint initialization failed"

**Solution**:
```bash
rm -rf .tflint.d
tflint --init
```

## Cost Estimation Issues

### "INFRACOST_API_KEY not set"

**Solution**:
```bash
export INFRACOST_API_KEY=your-api-key
bash scripts/cost-estimate.sh dev

# Or add to .env
echo "INFRACOST_API_KEY=your-key" >> .env
source .env
```

### "Infracost cannot find plan"

**Solution**:
```bash
# Ensure terraform plan was run
cd terraform/envs/dev
terraform plan -out=tfplan
cd -

# Then run infracost
infracost breakdown --path terraform/envs/dev/
```

## Lambda Issues

### "Lambda tests fail with boto3 error"

**Cause**: Dependencies not installed

**Solution**:
```bash
cd lambda/cost-optimizer
pip install -r requirements.txt
python -m pytest tests/ -v
```

### "Lambda function timeout"

**Solution**:
```bash
# Increase timeout in Terraform module
# terraform/modules/cost-optimization/main.tf
timeout = 300  # seconds
```

### "Lambda doesn't have EC2 permissions"

**Cause**: IAM role missing permissions

**Solution**:
```bash
# Check IAM role policy
aws iam get-role-policy --role-name lambda-cost-optimizer-role --policy-name lambda-policy

# Update via Terraform
# terraform/modules/iam/main.tf
# Add ec2:DescribeInstances, ec2:StopInstances, etc.
```

## CI/CD Issues

### GitHub Actions: "INFRACOST_API_KEY not found"

**Solution**:
1. Go to GitHub repo Settings → Secrets
2. Add new secret: `INFRACOST_API_KEY=your-key`
3. Workflow automatically uses `${{ secrets.INFRACOST_API_KEY }}`

### GitLab CI: "permission denied"

**Solution**:
```bash
# Add execute permissions to scripts
chmod +x scripts/*.sh

# Commit and push
git add scripts/
git commit -m "Fix script permissions"
git push
```

### Jenkins: "aws-cli command not found"

**Solution**:
1. Install AWS CLI on Jenkins node:
```bash
pip install awscli
```
2. Or use Docker agent:
```groovy
agent {
  docker {
    image 'amazon/aws-cli:latest'
  }
}
```

## AWS Issues

### "AccessDenied: Not Authorized"

**Cause**: AWS credentials insufficient permissions

**Solution**:
```bash
# Check credentials
aws sts get-caller-identity

# Add IAM policy
# IAM → Add policy for Terraform/S3/Lambda permissions
```

### "S3 bucket name already exists"

**Solution**:
```bash
# Bucket names are globally unique
# Edit terraform.tfvars
bucket_name = "my-unique-bucket-${random_id}"

# Or add random suffix in Terraform
resource "random_string" "bucket_suffix" {
  length = 8
}
```

### "RDS subnet group not found"

**Solution**:
```bash
# Ensure subnet group is created first
terraform apply -target=module.vpc

# Then create RDS
terraform apply -target=module.rds
```

## General Issues

### "git: command not found"

**Solution**:
```bash
# macOS
brew install git

# Ubuntu/Debian
apt-get install -y git

# Windows
# Download from https://git-scm.com/download/win
```

### "terraform: command not found"

**Solution**:
```bash
bash scripts/install-tools.sh

# Or manual
brew install terraform
# Or
curl -o terraform.zip https://releases.hashicorp.com/terraform/1.5.0/terraform_1.5.0_linux_amd64.zip
unzip terraform.zip -d /usr/local/bin/
```

### "permission denied" on scripts

**Solution**:
```bash
chmod +x scripts/*.sh
```

## Debugging

### Enable verbose logging

```bash
# Terraform
export TF_LOG=DEBUG
terraform apply

# AWS CLI
aws --debug <command>

# Python
export PYTHONUNBUFFERED=1
python -u lambda/cost-optimizer/app.py
```

### Check logs

```bash
# CloudWatch logs
aws logs tail /aws/lambda/cost-optimizer --follow

# Terraform plan JSON
terraform plan -out=plan.tfplan
terraform show -json plan.tfplan | jq
```

## Support Resources

1. **Terraform Documentation**: https://www.terraform.io/docs
2. **AWS Documentation**: https://docs.aws.amazon.com
3. **Checkov Issues**: https://github.com/bridgecrewio/checkov/issues
4. **tfsec Issues**: https://github.com/aquasecurity/tfsec/issues
5. **Stack Overflow**: Tag [terraform], [aws], [lambda]

## Reporting Issues

When reporting issues, include:
1. Error message (exact output)
2. Terraform version: `terraform --version`
3. AWS CLI version: `aws --version`
4. OS: `uname -a`
5. Reproduction steps
6. Expected vs. actual behavior
