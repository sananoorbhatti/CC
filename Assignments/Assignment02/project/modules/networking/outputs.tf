output "subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public_subnet.id
}

output "igw_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.myapp_igw.id
}

output "route_table_id" {
  description = "ID of the public route table"
  value       = aws_default_route_table.public_route_table.id
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = var.vpc_id
}
