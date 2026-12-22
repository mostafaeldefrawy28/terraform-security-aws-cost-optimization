#!/bin/bash

echo "Cleaning up temporary files..."

# Remove Terraform files
find . -type f -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
find . -type f -name "*.tfstate*" -delete
find . -type f -name ".terraform.lock.hcl" -delete
find . -type f -name "tfplan" -delete
find . -type f -name "terraform.tfvars" -delete

# Remove Python caches
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
find . -type f -name "*.pyc" -delete
find . -type f -name ".coverage" -delete

# Remove IDE files
find . -type d -name ".vscode" -exec rm -rf {} + 2>/dev/null || true
find . -type d -name ".idea" -exec rm -rf {} + 2>/dev/null || true

# Remove OS files
find . -type f -name ".DS_Store" -delete
find . -type f -name "Thumbs.db" -delete

echo "✓ Cleanup complete"
