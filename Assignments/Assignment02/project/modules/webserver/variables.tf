variable "env_prefix" {
  description = "Prefix used for naming AWS resources"
  type        = string
}

variable "instance_name" {
  description = "Name of the EC2 instance"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "ami_id" {
  description = "Amazon Linux 2023 AMI ID"
  type        = string
}

variable "availability_zone" {
  description = "Availability Zone for the EC2 instance"
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet where the instance will be launched"
  type        = string
}

variable "security_group_id" {
  description = "ID of the security group attached to the instance"
  type        = string
}

variable "public_key" {
  description = "Path to the SSH public key"
  type        = string
}

variable "script_path" {
  description = "Path to the EC2 user data setup script"
  type        = string
}

variable "instance_suffix" {
  description = "Unique suffix for the EC2 key pair"
  type        = string
}

variable "common_tags" {
  description = "Common tags applied to AWS resources"
  type        = map(string)
}
