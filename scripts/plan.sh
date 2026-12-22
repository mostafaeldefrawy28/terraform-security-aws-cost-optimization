#!/bin/bash
set -e

ENVIRONMENT=${1:-dev}

echo "Planning Terraform for $ENVIRONMENT..."

cd terraform/envs/$ENVIRONMENT

terraform init
terraform plan -out=tfplan

echo "✓ Plan complete"
echo "Review the plan above and run: make apply ENV=$ENVIRONMENT"
