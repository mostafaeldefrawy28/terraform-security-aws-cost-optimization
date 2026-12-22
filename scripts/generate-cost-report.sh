#!/bin/bash

echo "Generating cost and security reports..."

mkdir -p reports

echo "1. Security scan reports..."
bash scripts/security-scan.sh dev

echo "2. Cost estimation..."
if [ -n "$INFRACOST_API_KEY" ]; then
    bash scripts/cost-estimate.sh dev
else
    echo "   Skipping Infracost (set INFRACOST_API_KEY)"
fi

echo "3. Lambda tests..."
cd lambda/cost-optimizer
python -m pytest tests/ -v --cov=app > ../../reports/lambda-test-report.txt 2>&1 || true
cd - > /dev/null

echo "✓ Reports generated in reports/"
ls -lh reports/
