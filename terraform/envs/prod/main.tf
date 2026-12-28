terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  common_tags = {
    Project     = "terraform-security-cost-optimization"
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = "devops"
    CreatedAt   = timestamp()
  }
}

module "vpc" {
  source               = "../../modules/vpc"
  log_kms_key_arn      = module.monitoring.log_kms_key_arn
  vpc_cidr             = "10.2.0.0/16"
  public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24"]
  private_subnet_cidrs = ["10.2.10.0/24", "10.2.11.0/24"]
  enable_nat_gateway   = true
  tags                 = local.common_tags
}

module "ec2" {
  source                = "../../modules/ec2"
  instance_type         = var.instance_type
  ami                   = data.aws_ami.amazon_linux_2.id
  instance_count        = 2
  vpc_id                = module.vpc.vpc_id
  vpc_cidr              = module.vpc.vpc_cidr
  subnet_ids            = module.vpc.public_subnet_ids
  enable_monitoring     = true
  enable_auto_stop_tags = var.environment != "prod"
  tags                  = local.common_tags
}

module "rds" {
  source                = "../../modules/rds"
  engine                = "mysql"
  instance_class        = var.db_instance_class
  allocated_storage     = 100
  username              = "admin"
  backup_retention_days = var.backup_retention_days
  multi_az              = var.multi_az
  skip_final_snapshot   = var.environment == "prod" ? false : true
  tags                  = local.common_tags
}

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
  source                     = "../../modules/s3"
  access_log_bucket          = module.s3_access_logs.bucket_id
  bucket_name                = "app-data-${var.environment}-${data.aws_caller_identity.current.account_id}"
  enable_versioning          = true
  enable_lifecycle_policies  = true
  enable_intelligent_tiering = true
  tags                       = local.common_tags
}

module "iam" {
  source      = "../../modules/iam"
  environment = var.environment
  tags        = local.common_tags
}

module "monitoring" {
  source             = "../../modules/monitoring"
  environment        = var.environment
  notification_email = var.notification_email
  tags               = local.common_tags
}

module "budgets" {
  source             = "../../modules/budgets"
  budget_name        = "${var.environment}-budget"
  monthly_limit      = var.monthly_budget_limit
  notification_email = var.notification_email
  tags               = local.common_tags
}

module "aws_config" {
  source             = "../../modules/aws-config"
  access_log_bucket  = module.s3_access_logs.bucket_id
  config_bucket_name = "aws-config-${var.environment}-${data.aws_caller_identity.current.account_id}"
  environment        = var.environment
  tags               = local.common_tags
}

module "cost_optimization" {
  source                = "../../modules/cost-optimization"
  lambda_log_group_name = module.monitoring.lambda_log_group_name
  lambda_role_arn       = module.iam.lambda_role_arn
  environment           = var.environment
  schedule_expression   = "cron(0 2 ? * * *)"
  dry_run               = var.cost_optimizer_dry_run
  tags                  = local.common_tags
}

module "backup_dr" {
  source            = "../../modules/backup-dr"
  environment       = var.environment
  enable_backup     = var.environment == "prod"
  backup_vault_name = "app-backup-${var.environment}"
  tags              = local.common_tags
}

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
