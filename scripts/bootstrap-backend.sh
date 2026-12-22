#!/bin/bash
# Bootstrap Terraform Backend
# Creates S3 bucket and DynamoDB table for remote state

set -e

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=${1:-us-east-1}

echo "Bootstrapping Terraform backend in region $REGION..."
echo "AWS Account ID: $ACCOUNT_ID"

cd terraform/backend

# Initialize and apply
terraform init
terraform apply \
  -var="aws_region=$REGION" \
  -var="account_id=$ACCOUNT_ID" \
  -auto-approve

# Get outputs
echo ""
echo "✓ Backend created successfully!"
echo ""
echo "Outputs:"
terraform output -json | jq '.'

echo ""
echo "Next steps:"
echo "1. Copy backend.tf.example to backend.tf in each environment"
echo "2. Update S3 bucket and DynamoDB table names"
echo "3. Run terraform init in each environment"
