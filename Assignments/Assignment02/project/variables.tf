variable "aws_region" {
  description = "AWS region for deploying the infrastructure"
  type        = string
}

variable "availability_zone" {
  description = "Availability Zone for the deployment"
  type        = string
}

variable "ami_id" {
  description = "Amazon Linux 2023 AMI ID"
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block for the VPC"
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr_block, 0))
    error_message = "The VPC CIDR block must be a valid IPv4 CIDR."
  }
}

variable "subnet_cidr_block" {
  description = "CIDR block for the public subnet"
  type        = string

  validation {
    condition     = can(cidrhost(var.subnet_cidr_block, 0))
    error_message = "The subnet CIDR block must be a valid IPv4 CIDR."
  }
}

variable "env_prefix" {
  description = "Prefix used for naming AWS resources"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "public_key" {
  description = "Path to the SSH public key"
  type        = string
}

variable "backend_servers" {
  description = "Configuration for the Apache backend servers"

  type = list(object({
    name        = string
    suffix      = string
    script_path = string
  }))

  validation {
    condition = (
      length(var.backend_servers) == 3 &&
      length(distinct([for server in var.backend_servers : server.name])) == 3 &&
      alltrue([for server in var.backend_servers : contains(["web-1", "web-2", "web-3"], server.name)]) &&
      alltrue([for server in var.backend_servers : contains(["1", "2", "3"], server.suffix)])
    )
    error_message = "Define exactly three backend servers: web-1, web-2, and web-3, with unique names and suffixes."
  }
}
