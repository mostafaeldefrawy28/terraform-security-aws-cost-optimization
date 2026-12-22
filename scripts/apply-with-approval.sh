#!/bin/bash
set -e

ENVIRONMENT=${1:-dev}

echo "Applying Terraform for $ENVIRONMENT..."
echo "⚠️  Manual approval required before applying"

cd terraform/envs/$ENVIRONMENT

if [ ! -f tfplan ]; then
    echo "No tfplan found. Run: make plan ENV=$ENVIRONMENT"
    exit 1
fi

read -p "Apply $ENVIRONMENT? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Aborted"
    exit 1
fi

terraform apply tfplan

echo "✓ Apply complete"
