output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.main_vpc.id
}

output "subnet_id" {
  description = "ID of the public subnet"
  value       = module.networking.subnet_id
}

output "igw_id" {
  description = "ID of the Internet Gateway"
  value       = module.networking.igw_id
}

output "route_table_id" {
  description = "ID of the public route table"
  value       = module.networking.route_table_id
}

output "nginx_instance_id" {
  description = "ID of the Nginx proxy instance"
  value       = module.nginx.instance_id
}

output "nginx_public_ip" {
  description = "Public IP of the Nginx proxy"
  value       = module.nginx.public_ip
}

output "backend_instances" {
  description = "Details of all Apache backend instances"
  value = {
    for name, server in module.backend : name => {
      instance_id = server.instance_id
      public_ip   = server.public_ip
      private_ip  = server.private_ip
    }
  }
}

output "nginx_url" {
  description = "HTTPS URL of the Nginx proxy"
  value       = "https://${module.nginx.public_ip}"
}
