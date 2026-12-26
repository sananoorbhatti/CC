variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "env_prefix" {
  description = "Prefix for security group names"
  type        = string
}

variable "my_ip" {
  description = "Public IP address of the administrator"
  type        = string
}
