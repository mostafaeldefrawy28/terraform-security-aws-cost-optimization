# CI/CD Pipeline Documentation

Complete guide to running CI/CD pipelines for this project.

## Overview

This project supports three CI/CD platforms:
- **GitHub Actions** - Native GitHub integration
- **GitLab CI** - Full DevOps pipeline
- **Jenkins** - Enterprise CI/CD

## GitHub Actions Workflow

**File**: `.github/workflows/terraform-security-cost.yml`

### Trigger Events

```yaml
on:
  pull_request:
    paths:
      - 'terraform/**'
      - 'policies/**'
  push:
    branches:
      - main
```

### Jobs

1. **Validation** (ubuntu-latest)
   - Terraform format check
   - Terraform validate

2. **Security Scanning** (ubuntu-latest)
   - TFLint
   - Checkov
   - tfsec

3. **Cost Estimation** (ubuntu-latest, PR only)
   - Infracost breakdown
   - Comment on PR

4. **Lambda Tests** (ubuntu-latest)
   - pytest
   - Coverage report

### Running Locally

```bash
# Install act (GitHub Actions local runner)
brew install act

# Run specific job
act -j security-scan

# Run with secrets
act -s INFRACOST_API_KEY=your-key
```

### Viewing Results

1. Go to Pull Request
2. Click "Checks" tab
3. View job logs and scan results

## GitLab CI Pipeline

**File**: `ci/gitlab-ci.yml`

### Stages

```yaml
stages:
  - validate    # Format, validate, tflint
  - scan        # Checkov, tfsec
  - estimate    # Infracost
  - test        # Lambda tests
```

### Running Locally

```bash
# Install gitlab-runner
brew install gitlab-runner

# Run pipeline locally
gitlab-runner exec docker validate:terraform

# Run all jobs
gitlab-runner exec docker
```

### Viewing Results

1. Go to GitLab project
2. Click "CI/CD" → "Pipelines"
3. Click pipeline to view job details
4. SARIF reports available in artifacts

## Jenkins Pipeline

**File**: `ci/Jenkinsfile`

### Stages

1. Checkout
2. Install Tools
3. Terraform Format
4. Terraform Validate
5. TFLint
6. Checkov Scan
7. tfsec Scan
8. Conftest
9. Infracost Estimate
10. Terraform Plan
11. Publish Reports
12. Manual Approval (main branch only)
13. Terraform Apply

### Setup

```groovy
pipeline {
  agent any

  environment {
    AWS_REGION = 'us-east-1'
    ENV = 'dev'
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }
    // ... more stages
  }
}
```

### Running Locally

```bash
# Install Jenkins
brew install jenkins-lts

# Start Jenkins
jenkins-start

# Access at http://localhost:8080
```

### Manual Approval

```groovy
stage('Manual Approval') {
  when {
    branch 'main'
  }
  steps {
    input 'Approve terraform apply?'
  }
}
```

To approve:
1. Jenkins → Project → Build
2. Click "Approve" in build logs

## CI/CD Workflow

### Pull Request

```
1. Developer creates PR
   ↓
2. GitHub/GitLab triggers pipeline
   ↓
3. Validation job runs
   ├─ terraform fmt -check
   ├─ terraform validate
   └─ Pass/Fail?
   ↓
4. Security scanning job runs
   ├─ tflint
   ├─ checkov
   ├─ tfsec
   └─ conftest
   ↓
5. Results reported to PR
   ├─ Comments with findings
   ├─ Block merge if CRITICAL
   └─ Require approval for fixes
   ↓
6. Developer fixes issues
   ↓
7. Re-run pipeline
   ↓
8. Review and merge
```

### Merge to Main

```
1. PR approved and merged
   ↓
2. Pipeline runs on main branch
   ↓
3. All security checks pass
   ↓
4. Terraform plan generated
   ↓
5. Manual approval required
   ↓
6. Terraform apply executed
   ↓
7. Reports published
```

## Environment Variables

### GitHub Actions

Set in GitHub repo Settings → Secrets:

```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
INFRACOST_API_KEY
```

### GitLab CI

Set in GitLab project Settings → CI/CD → Variables:

```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
INFRACOST_API_KEY
```

### Jenkins

Set in Jenkins UI:
1. Manage Jenkins → Manage Credentials
2. Add credentials (AWS, Infracost API key)
3. Reference in Jenkinsfile: `credentials('aws-access-key')`

## Cost Estimation in CI/CD

### GitHub Actions PR Comment

```python
# Automatically adds comment on PR:
# "Cost estimation for changes:
#  - Dev: +$15/month
#  - Prod: +$250/month"
```

### GitLab CI Artifacts

```yaml
artifacts:
  paths:
    - infracost.json
  reports:
    sarif: infracost.json
```

### Jenkins Reporting

```groovy
archiveArtifacts artifacts: 'reports/**'
```

## Security Gate Configuration

### GitHub Branch Protection

1. Settings → Branches
2. Add branch protection rule for `main`
3. Require checks to pass:
   - validate:terraform
   - security-scan:checkov
   - security-scan:tfsec

### GitLab Protected Branches

1. Project Settings → Protected branches
2. Protect main branch
3. Require pipeline to succeed

## Troubleshooting

### Pipeline Not Triggering

**Check**:
- Branch name matches `main` or PR target
- File paths match trigger conditions
- Webhook is configured
- Runner has capacity

**Solution**:
```bash
# Force manual trigger
# GitHub: Re-run workflow
# GitLab: Pipelines → Run Pipeline
# Jenkins: Build Now
```

### Scan Reports Not Generated

**Check**:
- Scanner installed correctly
- Paths are correct
- Permissions for artifact upload

**Solution**:
```bash
# Run locally to debug
bash scripts/security-scan.sh dev
```

### INFRACOST_API_KEY Error

**Solution**:
1. Verify API key is valid at https://dashboard.infracost.io
2. Set as secret in CI/CD platform
3. Reference correctly in pipeline:
   - GitHub: `${{ secrets.INFRACOST_API_KEY }}`
   - GitLab: `$INFRACOST_API_KEY`
   - Jenkins: `${INFRACOST_API_KEY}`

## Best Practices

1. **Require All Checks**: Disable merge without passing scans
2. **Manual Approval**: Require approval before production apply
3. **Report Artifacts**: Archive all scan reports
4. **Secrets Management**: Use platform-native secrets, not in code
5. **Notifications**: Send alerts on failures
6. **Audit Trail**: Keep logs for compliance

## Performance Optimization

### Caching

```yaml
# GitHub Actions
- uses: actions/cache@v3
  with:
    path: .terraform
    key: terraform-${{ hashFiles('**/.terraform.lock.hcl') }}

# GitLab CI
cache:
  paths:
    - .terraform
```

### Parallel Jobs

```yaml
# GitLab CI - parallel scanning
scan:checkov:
  stage: scan
  parallel: 3
```

## References

- [GitHub Actions Documentation](https://docs.github.com/actions)
- [GitLab CI Documentation](https://docs.gitlab.com/ee/ci/)
- [Jenkins Pipeline](https://www.jenkins.io/doc/book/pipeline/)
