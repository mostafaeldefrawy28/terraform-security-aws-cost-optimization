# ❌ INSECURE: Open Security Group
# This configuration is intentionally insecure to demonstrate security scanning

resource "aws_security_group" "insecure_open_sg" {
  name = "insecure-open-sg"

  # ❌ SSH open to the entire internet
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # VERY BAD!
    description = "Unrestricted SSH"
  }

  # ❌ All outbound traffic allowed
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }

  tags = {
    Name = "insecure-sg"
  }
}

# tfsec will flag these issues:
# aws-vpc-no-public-ingress-sgr: SSH exposed to internet
# aws-vpc-no-public-egress: Excessive egress permissions

# Checkov will flag:
# CKV_AWS_24: Unrestricted ingress

# Fix: See ../fixed-examples/restricted-security-group.tf
