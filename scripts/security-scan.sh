#!/bin/bash
set -e

ENVIRONMENT=${1:-dev}

echo "Running security scans for $ENVIRONMENT environment..."

# Create reports directory
mkdir -p reports

# Terraform format
echo "1. Checking Terraform format..."
if terraform fmt -check -recursive terraform/ 2>/dev/null; then
    echo "   ✓ Formatting OK"
else
    echo "   ✗ Formatting issues found"
    terraform fmt -recursive terraform/
fi

# Terraform validate
echo "2. Validating Terraform..."
cd terraform/envs/$ENVIRONMENT
terraform init -backend=false > /dev/null 2>&1
terraform validate
cd - > /dev/null
echo "   ✓ Validation OK"

# TFLint
echo "3. Running TFLint..."
if command -v tflint &> /dev/null; then
    tflint terraform/ --format json > reports/tflint-report.json 2>/dev/null || true
    tflint terraform/
    echo "   ✓ TFLint report saved to reports/tflint-report.json"
else
    echo "   ⚠ TFLint not found. Install with: brew install tflint"
fi

# Checkov
echo "4. Running Checkov..."
if command -v checkov &> /dev/null; then
    checkov -d terraform/ \
        --framework terraform \
        --output json \
        > reports/checkov-report.json 2>/dev/null || true
    checkov -d terraform/ --framework terraform
    echo "   ✓ Checkov report saved to reports/checkov-report.json"
else
    echo "   ⚠ Checkov not found. Install with: pip install checkov"
fi

# tfsec
echo "5. Running tfsec..."
if command -v tfsec &> /dev/null; then
    tfsec terraform/ \
        --format json \
        -o reports/tfsec-report.json 2>/dev/null || true
    tfsec terraform/
    echo "   ✓ tfsec report saved to reports/tfsec-report.json"
else
    echo "   ⚠ tfsec not found. Install with: brew install tfsec"
fi

# Conftest
echo "6. Running Conftest (optional)..."
if command -v conftest &> /dev/null; then
    conftest test -p policies/conftest terraform/ || true
    echo "   ✓ Conftest check complete"
else
    echo "   ⚠ Conftest not found. Install with: brew install conftest (optional)"
fi

echo ""
echo "✓ Security scan complete!"
echo "Reports saved to reports/ directory"
