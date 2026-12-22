output "instance_ids" {
  description = "List of EC2 instance IDs"
  value       = aws_instance.main[*].id
}

output "instance_private_ips" {
  description = "List of EC2 instance private IPs"
  value       = aws_instance.main[*].private_ip
}

output "security_group_id" {
  description = "Security group ID"
  value       = aws_security_group.main.id
}

output "iam_role_name" {
  description = "IAM role name"
  value       = aws_iam_role.ec2_role.name
}
