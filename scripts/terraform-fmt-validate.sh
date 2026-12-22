#!/bin/bash
set -e

echo "Running Terraform format and validation..."

# Format check
echo "Checking Terraform formatting..."
if ! terraform fmt -check -recursive terraform/; then
    echo "❌ Terraform formatting issues found"
    echo "Run: terraform fmt -recursive terraform/"
    exit 1
fi

echo "✓ Terraform formatting OK"

# Validate
echo "Validating Terraform..."
for env in dev staging prod; do
    echo "  Validating $env..."
    cd terraform/envs/$env
    terraform init -backend=false > /dev/null 2>&1
    terraform validate
    cd - > /dev/null
done

echo "✓ Terraform validation OK"
