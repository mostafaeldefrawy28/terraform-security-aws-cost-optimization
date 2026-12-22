#!/bin/bash
set -e

echo "Installing Terraform tools..."

# Terraform
if ! command -v terraform &> /dev/null; then
    echo "Installing Terraform..."
    brew install terraform || apt-get install -y terraform
else
    echo "Terraform already installed: $(terraform --version | head -1)"
fi

# TFLint
if ! command -v tflint &> /dev/null; then
    echo "Installing TFLint..."
    brew install tflint || curl https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash
else
    echo "TFLint already installed: $(tflint --version)"
fi

# Checkov
if ! command -v checkov &> /dev/null; then
    echo "Installing Checkov..."
    pip install checkov
else
    echo "Checkov already installed: $(checkov --version)"
fi

# tfsec
if ! command -v tfsec &> /dev/null; then
    echo "Installing tfsec..."
    brew install tfsec || curl https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install.sh | sh
else
    echo "tfsec already installed: $(tfsec --version)"
fi

# Infracost (optional)
if ! command -v infracost &> /dev/null; then
    echo "Installing Infracost (optional)..."
    brew install infracost || curl -fsSL https://raw.githubusercontent.com/infracost/infracost/master/scripts/install.sh | sh
fi

# Conftest (optional)
if ! command -v conftest &> /dev/null; then
    echo "Installing Conftest (optional)..."
    brew install conftest || apt-get install -y conftest
fi

# AWS CLI
if ! command -v aws &> /dev/null; then
    echo "Installing AWS CLI..."
    pip install awscli
else
    echo "AWS CLI already installed: $(aws --version)"
fi

# Python 3
if ! command -v python3 &> /dev/null; then
    echo "Installing Python 3..."
    brew install python3 || apt-get install -y python3
else
    echo "Python 3 already installed: $(python3 --version)"
fi

echo ""
echo "✓ All tools installed successfully!"
echo ""
echo "Verify installations:"
terraform --version
tflint --version
checkov --version
tfsec --version
python3 --version
