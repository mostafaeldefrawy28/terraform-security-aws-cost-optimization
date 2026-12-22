package terraform

# Require all resources to have Project tag
deny[msg] {
    resource := input.resource.aws_instance[name]
    not resource.tags.Project
    msg := sprintf("aws_instance '%s' must have 'Project' tag", [name])
}

deny[msg] {
    resource := input.resource.aws_s3_bucket[name]
    not resource.tags.Project
    msg := sprintf("aws_s3_bucket '%s' must have 'Project' tag", [name])
}

deny[msg] {
    resource := input.resource.aws_db_instance[name]
    not resource.tags.Project
    msg := sprintf("aws_db_instance '%s' must have 'Project' tag", [name])
}

# Require all resources to have Environment tag
deny[msg] {
    resource := input.resource.aws_instance[name]
    not resource.tags.Environment
    msg := sprintf("aws_instance '%s' must have 'Environment' tag", [name])
}

# S3 bucket must have encryption
deny[msg] {
    resource := input.resource.aws_s3_bucket[name]
    not resource.server_side_encryption_configuration
    msg := sprintf("S3 bucket '%s' must have encryption configured", [name])
}

# RDS must have encryption
deny[msg] {
    resource := input.resource.aws_db_instance[name]
    not resource.storage_encrypted
    msg := sprintf("RDS instance '%s' must have storage encryption enabled", [name])
}

# EBS volumes must be encrypted
deny[msg] {
    resource := input.resource.aws_ebs_volume[name]
    not resource.encrypted
    msg := sprintf("EBS volume '%s' must be encrypted", [name])
}

# Security group must not allow all traffic
deny[msg] {
    resource := input.resource.aws_security_group[name]
    rule := resource.ingress[_]
    rule.cidr_blocks[_] == "0.0.0.0/0"
    rule.from_port == 0
    rule.to_port == 65535
    msg := sprintf("Security group '%s' must not allow all traffic", [name])
}
