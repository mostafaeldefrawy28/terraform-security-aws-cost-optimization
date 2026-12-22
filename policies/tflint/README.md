# TFLint Configuration

TFLint is a Terraform linter for best practices and security.

## Installation

```bash
brew install tflint
# or
curl https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash
```

## Configuration

Place .tflint.hcl in your Terraform directory root.

## Running TFLint

```bash
tflint terraform/

# With format flag
tflint terraform/ --format json

# Initialize plugins
tflint --init
```

## Rules Configured

- terraform/required_version
- terraform/required_providers
- terraform/empty_list_expression
- terraform/terraform_comment_syntax
- terraform/terraform_required_version
- terraform/terraform_standard_module_structure
- terraform/terraform_unused_declarations
- terraform/terraform_unused_required_version

## AWS-specific Rules

- aws/terraform_deprecated_attributes
- aws/terraform_deprecated_data_source

## References

- [TFLint Documentation](https://github.com/terraform-linters/tflint)
- [TFLint Rules](https://github.com/terraform-linters/tflint/tree/master/docs/rules)
