.PHONY: help install-tools backend fmt validate security-scan cost-estimate plan apply lambda-test lambda-local reports cleanup

ENV ?= dev
AWS_REGION ?= us-east-1
PROJECT_NAME ?= terraform-security-cost-optimization
TERRAFORM_DIR := terraform/envs/$(ENV)

help:
	@echo "Terraform Security and AWS Cost Optimization Automation"
	@echo ""
	@echo "Usage: make [target] [ENV=dev|staging|prod]"
	@echo ""
	@echo "Targets:"
	@echo "  install-tools          Install required tools (Terraform, Checkov, tfsec, etc.)"
	@echo "  backend                Create remote backend (S3 + DynamoDB)"
	@echo "  fmt                    Format Terraform code"
	@echo "  validate               Validate Terraform syntax"
	@echo "  security-scan          Run all security scans (Checkov, tfsec, TFLint)"
	@echo "  cost-estimate          Run Infracost estimation (ENV=dev|staging|prod)"
	@echo "  plan                   Terraform plan for environment (ENV=dev|staging|prod)"
	@echo "  apply                  Terraform apply for environment (ENV=dev|staging|prod)"
	@echo "  lambda-test            Run Python Lambda unit tests"
	@echo "  lambda-local           Run Lambda locally"
	@echo "  reports                Generate security and cost reports"
	@echo "  validate-all           Run complete validation (fmt, validate, scan, tests)"
	@echo "  cleanup                Remove temporary files and caches"
	@echo ""

install-tools:
	@echo "Installing required tools..."
	@bash scripts/install-tools.sh

backend:
	@echo "Creating Terraform backend (S3 + DynamoDB)..."
	@cd terraform/backend && terraform init && terraform apply

fmt:
	@echo "Formatting Terraform code..."
	@terraform fmt -recursive terraform/

validate:
	@echo "Validating Terraform syntax..."
	@bash scripts/terraform-fmt-validate.sh

security-scan:
	@echo "Running security scans..."
	@bash scripts/security-scan.sh

cost-estimate:
	@echo "Estimating infrastructure costs for $(ENV)..."
	@bash scripts/cost-estimate.sh $(ENV)

plan:
	@echo "Planning Terraform changes for $(ENV)..."
	@bash scripts/plan.sh $(ENV)

apply:
	@echo "Applying Terraform changes for $(ENV)..."
	@bash scripts/apply-with-approval.sh $(ENV)

lambda-test:
	@echo "Running Lambda unit tests..."
	@cd lambda/cost-optimizer && python -m pytest tests/ -v

lambda-local:
	@echo "Running Lambda locally..."
	@bash scripts/run-lambda-local.sh

reports:
	@echo "Generating security and cost reports..."
	@bash scripts/generate-cost-report.sh

validate-all: fmt validate security-scan lambda-test
	@echo "All validations passed!"

cleanup:
	@echo "Cleaning up temporary files..."
	@bash scripts/cleanup.sh
	@find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name .coverage -delete
	@find reports -type f -name "*.json" -o -name "*.html" | head -20
	@echo "Cleanup complete."
