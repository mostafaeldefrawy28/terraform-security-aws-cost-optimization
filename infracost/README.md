# Infracost Integration Guide

Infracost estimates cloud infrastructure costs before deployment.

## Setup

1. **Get API Key:**
   - Visit https://dashboard.infracost.io
   - Create free account and copy API key

2. **Install Infracost:**
```bash
brew install infracost
# or
curl -fsSL https://raw.githubusercontent.com/infracost/infracost/master/scripts/install.sh | sh
```

3. **Configure API Key:**
```bash
export INFRACOST_API_KEY=your-api-key
```

## Usage

### Estimate Current Infrastructure

```bash
infracost breakdown --path terraform/envs/dev/

# With HTML report
infracost breakdown --path terraform/envs/dev/ --format html > report.html

# With JSON
infracost breakdown --path terraform/envs/dev/ --format json > report.json
```

### Estimate Cost Delta

```bash
# Save baseline
infracost breakdown --path terraform/envs/dev/ --format json > baseline.json

# Run terraform plan
terraform plan -out plan.tfplan

# Compare costs
infracost diff --path plan.tfplan --compare-to baseline.json
```

### CI/CD Integration

**GitHub Actions:**
```yaml
- name: Run Infracost
  run: infracost breakdown --path terraform/ --format json
  env:
    INFRACOST_API_KEY: ${{ secrets.INFRACOST_API_KEY }}
```

**Jenkins:**
```groovy
sh '''
  export INFRACOST_API_KEY=$INFRACOST_API_KEY
  infracost breakdown --path terraform/envs/${ENV}/
'''
```

## Cost Configuration Files

- `infracost.yml` - Global configuration
- `usage-dev.yml` - Dev usage assumptions
- `usage-staging.yml` - Staging usage assumptions
- `usage-prod.yml` - Production usage assumptions

## References

- [Infracost Documentation](https://www.infracost.io/docs/)
- [Infracost Config Reference](https://www.infracost.io/docs/features/config_file)
