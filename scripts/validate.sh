#!/bin/bash
set -e

echo "Running complete validation..."

echo "1. Installing tools..."
bash scripts/install-tools.sh

echo "2. Validating Terraform..."
bash scripts/terraform-fmt-validate.sh dev

echo "3. Running security scans..."
bash scripts/security-scan.sh dev

echo "4. Running Lambda tests..."
cd lambda/cost-optimizer
python -m pytest tests/ -v
cd - > /dev/null

echo ""
echo "✅ All validations passed!"
