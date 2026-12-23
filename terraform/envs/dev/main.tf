terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  # Uncomment after running: terraform/backend/main.tf
  # backend "s3" {
  #   bucket         = "terraform-state-123456789012"
  #   key            = "terraform/dev/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-state-lock"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region
}

# Common tags for all resources
locals {
  common_tags = {
    Project     = "terraform-security-cost-optimization"
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = "devops"
    CreatedAt   = timestamp()
  }
}

# VPC
module "vpc" {
  source          = "../../modules/vpc"
  log_kms_key_arn = module.monitoring.log_kms_key_arn

  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
  enable_nat_gateway   = var.environment == "dev" ? false : true

  tags = local.common_tags
}

# EC2
module "ec2" {
  source = "../../modules/ec2"

  instance_type  = var.instance_type
  ami            = data.aws_ami.amazon_linux_2.id
  instance_count = 2
  vpc_id         = module.vpc.vpc_id
  vpc_cidr       = module.vpc.vpc_cidr
  subnet_ids     = module.vpc.public_subnet_ids

  enable_monitoring     = true
  enable_auto_stop_tags = var.environment != "prod"

  tags = local.common_tags
}

# RDS
module "rds" {
  source = "../../modules/rds"

  engine                = "mysql"
  instance_class        = var.db_instance_class
  allocated_storage     = 20
  username              = "admin"
  backup_retention_days = var.backup_retention_days
  multi_az              = var.multi_az
  skip_final_snapshot   = var.environment == "prod" ? false : true

  tags = local.common_tags
}

# S3
module "s3_access_logs" {
  source      = "../../modules/s3-access-logs"
  bucket_name = "s3-access-logs-${var.environment}-${data.aws_caller_identity.current.account_id}"
  source_buckets = {
    app    = "app-data-${var.environment}-${data.aws_caller_identity.current.account_id}"
    config = "aws-config-${var.environment}-${data.aws_caller_identity.current.account_id}"
  }
  tags = local.common_tags
}

module "s3" {
  source            = "../../modules/s3"
  access_log_bucket = module.s3_access_logs.bucket_id

  bucket_name                = "app-data-${var.environment}-${data.aws_caller_identity.current.account_id}"
  enable_versioning          = true
  enable_lifecycle_policies  = true
  enable_intelligent_tiering = true

  tags = local.common_tags
}

# IAM
module "iam" {
  source = "../../modules/iam"

  environment = var.environment
  tags        = local.common_tags
}

# Monitoring
module "monitoring" {
  source = "../../modules/monitoring"

  environment        = var.environment
  notification_email = var.notification_email

  tags = local.common_tags
}

# Budgets
module "budgets" {
  source = "../../modules/budgets"

  budget_name        = "${var.environment}-budget"
  monthly_limit      = var.monthly_budget_limit
  notification_email = var.notification_email

  tags = local.common_tags
}

# AWS Config
module "aws_config" {
  source            = "../../modules/aws-config"
  access_log_bucket = module.s3_access_logs.bucket_id

  config_bucket_name = "aws-config-${var.environment}-${data.aws_caller_identity.current.account_id}"
  environment        = var.environment

  tags = local.common_tags
}

# Cost Optimization
module "cost_optimization" {
  source                = "../../modules/cost-optimization"
  lambda_log_group_name = module.monitoring.lambda_log_group_name

  lambda_role_arn     = module.iam.lambda_role_arn
  environment         = var.environment
  schedule_expression = "cron(0 2 ? * * *)"
  dry_run             = var.cost_optimizer_dry_run

  tags = local.common_tags
}

# Backup/DR
module "backup_dr" {
  source = "../../modules/backup-dr"

  environment       = var.environment
  enable_backup     = var.environment == "prod"
  backup_vault_name = "app-backup-${var.environment}"

  tags = local.common_tags
}

# Data sources
data "aws_caller_identity" "current" {}

data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
