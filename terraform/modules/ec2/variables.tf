variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ami" {
  description = "AMI ID"
  type        = string
  default     = "ami-0c55b159cbfafe1f0" # Amazon Linux 2 - adjust per region
}

variable "instance_count" {
  description = "Number of instances"
  type        = number
  default     = 1
}

variable "subnet_ids" {
  description = "List of subnet IDs"
  type        = list(string)
}

variable "enable_monitoring" {
  description = "Enable detailed CloudWatch monitoring"
  type        = bool
  default     = true
}

variable "enable_auto_stop_tags" {
  description = "Add AutoStop tag for cost optimization"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "vpc_id" {
  description = "VPC containing the EC2 instances and security group"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR allowed to reach the EC2 instances"
  type        = string
}
