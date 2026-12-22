plugin "aws" {
  enabled = true
  version = "0.24.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

plugin "terraform" {
  enabled = true
  version = "0.3.0"
  source  = "github.com/terraform-linters/tflint-ruleset-terraform"
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_comment_syntax" {
  enabled = true
}

rule "terraform_required_version" {
  enabled = true
}

rule "aws_resource_missing_tags" {
  enabled = true
  tags = ["Project", "Environment", "Owner", "ManagedBy"]
}

rule "aws_instance_encrypted_ebs" {
  enabled = true
}

rule "aws_rds_database_encrypted" {
  enabled = true
}

rule "aws_security_group_rule_cidr" {
  enabled = true
}
