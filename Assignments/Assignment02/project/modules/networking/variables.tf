variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "default_route_table_id" {
  description = "ID of the VPC default route table"
  type        = string
}

variable "subnet_cidr_block" {
  description = "CIDR block for the public subnet"
  type        = string
}

variable "availability_zone" {
  description = "Availability Zone for the subnet"
  type        = string
}

variable "env_prefix" {
  description = "Prefix for resource names"
  type        = string
}
