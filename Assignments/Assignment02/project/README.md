
# Assignment 02: Multi-Tier Web Stack with Terraform and Nginx

## 1. Project Overview

This project deploys a multi-tier web application infrastructure on AWS using Terraform. It contains one Nginx reverse proxy server and three Apache backend servers.

The Nginx server distributes incoming requests between two primary Apache servers. A third Apache server is configured as a backup and receives traffic when both primary servers are unavailable.

The infrastructure is deployed in the AWS Singapore region (`ap-southeast-1`).

## 2. Architecture Diagram

```mermaid
flowchart TB
    U["Users / Internet"]
    IGW["Internet Gateway"]
    subgraph VPC["AWS VPC - 10.0.0.0/16"]
        subgraph SUBNET["Public Subnet - 10.0.10.0/24"]
            N["Nginx Reverse Proxy<br/>HTTP / HTTPS / TLS / Cache"]
            W1["Apache web-1<br/>Primary"]
            W2["Apache web-2<br/>Primary"]
            W3["Apache web-3<br/>Backup"]
        end
    end

    U --> IGW
    IGW --> N
    N --> W1
    N --> W2
    N -. "Backup when primaries fail" .-> W3
```

**Architecture explanation:**

- Users access the application through the Nginx public IP.
- HTTP requests are redirected to HTTPS.
- Nginx forwards requests to the Apache backend servers using their private IP addresses.
- Web-1 and web-2 act as primary servers.
- Web-3 acts as the backup server.
- Nginx provides reverse proxying, load balancing, caching, TLS, rate limiting, and custom error responses.

All four EC2 instances are deployed in one public subnet and one Availability Zone.

## 3. Prerequisites

The following tools and resources are required:

- AWS account with permission to create VPC, networking, security groups, key pairs, and EC2 instances.
- Terraform version 1.5.0 or later.
- AWS CLI configured with suitable credentials.
- Git and an SSH key pair.
- Ubuntu or another Linux environment for running Terraform and SSH commands.

The project uses:

- AWS region: `ap-southeast-1`
- Availability Zone: `ap-southeast-1a`
- Operating system: Amazon Linux 2023
- Instance type: `t3.micro`

## 4. Project Structure

```text
project/
├── main.tf
├── variables.tf
├── outputs.tf
├── locals.tf
├── terraform.tfvars.example
├── .gitignore
├── modules/
│   ├── networking/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── security/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── webserver/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── scripts/
    ├── nginx-setup.sh
    ├── apache-setup.sh
    └── health-check.sh
```

## 5. Infrastructure and Networking

### 5.1 VPC Configuration

The VPC is defined in the root `main.tf` file using the `aws_vpc.main_vpc` resource.

- VPC CIDR: `10.0.0.0/16`
- DNS support: Enabled
- DNS hostnames: Enabled

The VPC ID and its default route table ID are passed to the networking module through:

- `aws_vpc.main_vpc.id`
- `aws_vpc.main_vpc.default_route_table_id`

### 5.2 Public Subnet and Internet Gateway

The networking module creates:

- One public subnet with CIDR `10.0.10.0/24`.
- One Internet Gateway attached to the VPC.
- A default route in the VPC's main route table.

The route `0.0.0.0/0` directs internet-bound traffic through the Internet Gateway.

The subnet enables automatic public IPv4 address assignment. It uses the VPC's main route table, which is configured by the networking module.

### 5.3 Security Groups

Two separate security groups are created by the security module.

**Nginx security group**

| Protocol | Port | Source | Purpose |
|---|---:|---|---|
| TCP | 22 | Administrator public IP (/32) | SSH administration |
| TCP | 80 | 0.0.0.0/0 | HTTP access and HTTPS redirection |
| TCP | 443 | 0.0.0.0/0 | HTTPS application access |
| All | All | 0.0.0.0/0 | Outbound traffic |

**Backend security group**

| Protocol | Port | Source | Purpose |
|---|---:|---|---|
| TCP | 22 | Administrator public IP (/32) | SSH administration |
| TCP | 80 | Nginx security group | Apache backend requests |
| All | All | 0.0.0.0/0 | Outbound traffic |

Backend HTTP access is restricted to the Nginx security group rather than being publicly accessible.

## 6. Terraform Modules

The project uses three reusable modules.

### 6.1 Networking Module

**Purpose:** Creates the public subnet, Internet Gateway, and configures the VPC's main route table.

**Inputs:**
- `vpc_id`
- `default_route_table_id`
- `subnet_cidr_block`
- `availability_zone`
- `env_prefix`

**Outputs:**
- `subnet_id`
- `igw_id`
- `route_table_id`
- `vpc_id`

### 6.2 Security Module

**Purpose:** Creates separate security groups for Nginx and Apache backend servers.

**Inputs:**
- `vpc_id`
- `env_prefix`
- `my_ip`

**Outputs:**
- `nginx_sg_id`
- `backend_sg_id`

### 6.3 Webserver Module

**Purpose:** Creates EC2 instances and their individual SSH key pairs. The same module is reused for the Nginx proxy and all three Apache servers.

**Inputs:**
- `env_prefix`
- `instance_name`
- `instance_type`
- `ami_id`
- `availability_zone`
- `subnet_id`
- `security_group_id`
- `public_key`
- `script_path`
- `instance_suffix`
- `common_tags`

**Outputs:**
- `instance_id`
- `public_ip`
- `private_ip`

## 7. Backend Configuration

The Apache setup script installs and starts the Apache HTTP server.

It uses EC2 Instance Metadata Service Version 2 (IMDSv2) to retrieve instance information, including:

- Instance ID
- Private IP address
- Public IP address
- Availability Zone

Each backend displays its server name and role on its webpage.

- Web-1: Primary backend
- Web-2: Primary backend
- Web-3: Backup backend

The Nginx upstream configuration uses the private IP addresses of the backend instances. The `backup` option identifies web-3 as the backup server.

The final deployed Nginx configuration was updated during the assignment to use the actual backend private IP addresses.

## 8. Nginx Configuration and Features

The Nginx setup script installs Nginx and OpenSSL, generates a self-signed SSL certificate, creates the proxy cache directory, and configures the initial reverse proxy.

The deployed Nginx configuration was subsequently updated and tested to include:

- HTTP-to-HTTPS redirection.
- TLS 1.2 and TLS 1.3.
- Reverse proxy and upstream load balancing.
- Proxy caching with MISS and HIT responses.
- Custom 404, 502, and 503 error pages.
- Proxy error interception.
- Request rate limiting with HTTP 429 responses.
- A health endpoint at `/health`.
- A backend test endpoint at `/backend-check`.

The custom error pages and rate-limiting settings were added to the deployed Nginx configuration during the testing tasks.

## 9. Backend Health Monitoring

The script `scripts/health-check.sh` checks the HTTP health of all three Apache backend servers using their private IP addresses.

It:

- Checks each backend using HTTP.
- Repeats the checks every 30 seconds.
- Records healthy responses.
- Generates an alert when a backend is unavailable.
- Logs the results to `/var/log/backend-health.log` on the Nginx instance.

The failure test demonstrated an alert when web-1 was stopped. The monitor detected its recovery after Apache was started again.

The script uses the backend private IP addresses from the deployed environment. These addresses should be updated if the infrastructure is recreated with different private IPs.

## 10. Deployment Instructions

Run the following commands from the project directory.

### Step 1: Configure variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and provide the appropriate AMI ID, region, Availability Zone, environment prefix, and SSH public key path.

### Step 2: Initialize Terraform

```bash
terraform init
```

### Step 3: Validate the configuration

```bash
terraform validate
```

### Step 4: Format the Terraform files

```bash
terraform fmt -recursive
```

### Step 5: Review the execution plan

```bash
terraform plan -out=assignment02.tfplan
```

### Step 6: Apply the configuration

```bash
terraform apply assignment02.tfplan
```

### Step 7: View deployment outputs

```bash
terraform output
```

The outputs provide the VPC, subnet, Internet Gateway, route table, Nginx instance, and backend instance information.

After deployment, configure and verify the final Nginx upstream and the additional Task 5 and Task 6 settings as documented above.

## 11. Testing and Verification

The following tests were performed during the assignment:

| Test | Expected result |
|---|---|
| Nginx health endpoint | HTTP 200 |
| Apache web-1 response | Primary backend response |
| Apache web-2 response | Primary backend response |
| Load balancing | Requests distributed between primary servers |
| Proxy cache | MISS followed by HIT |
| Primary backend failure | Backup server activated when both primaries are unavailable |
| HTTPS test | Successful HTTPS response |
| HTTP redirect | HTTP 301 redirect to HTTPS |
| Custom 404 page | Custom 404 response displayed |
| Custom 502 page | Custom 502 response displayed |
| Rate limiting | Excess requests rejected with HTTP 429 |
| Backend health monitoring | Healthy status and failure alerts logged |

The backup test demonstrated that web-3 can serve requests when both primary servers are unavailable.

## 12. Log Locations

The following log files are used for monitoring and troubleshooting:

| Log file | Purpose |
|---|---|
| `/var/log/nginx/access.log` | Nginx request and access information |
| `/var/log/nginx/error.log` | Nginx errors and upstream failures |
| `/var/log/backend-health.log` | Backend health-check results and failure alerts |
| `/var/log/cloud-init-output.log` | EC2 User Data execution output |

## 13. Security Considerations

- SSH access is restricted to the administrator's public IP address.
- Backend HTTP access is permitted only from the Nginx security group.
- HTTPS is enabled on the Nginx proxy.
- The SSL private key has restricted file permissions.
- EC2 metadata access requires IMDSv2 tokens.
- Terraform state, plans, actual variable files, and private keys are excluded through `.gitignore`.

The generated SSL certificate is self-signed and is intended for this lab environment.

## 14. Troubleshooting

**Terraform cannot find the AMI**

Verify that the AMI ID belongs to the selected AWS region and has the correct architecture.

**Nginx returns HTTP 502**

Check the Nginx configuration with:

```bash
sudo nginx -t
```

Verify that the upstream contains the correct backend private IP addresses, backend security-group access is allowed, and Apache is active.

**HTTPS verification fails**

Check the certificate and its Subject Alternative Name (SAN). If the Nginx instance is replaced, generate and copy the certificate for the new public IP.

**Proxy cache does not show HIT**

Repeat the same request using the same URL and query string. Inspect the Nginx access log for the cache status.

**Terraform destroy fails**

Check whether another Terraform operation is running. Review the error, resolve any dependency or state issue, and verify the remaining AWS resources before retrying.

## 15. Limitations

The deployment uses one Nginx proxy instance in one Availability Zone. Although the Apache backend tier has a backup server, the proxy remains a single point of failure.

If the Nginx instance or its Availability Zone becomes unavailable, users cannot reach the application through the proxy. A production design would require multiple proxy instances across Availability Zones and a highly available load-balancing service.

The deployment also uses a self-signed certificate rather than a certificate issued by a trusted public certificate authority.

## 16. Cleanup

After completing all tests and documentation, remove the assignment infrastructure using:

```bash
terraform destroy
```

Review the resources in the destroy plan carefully before confirming.

After destruction, verify that:

- Terraform has no managed resources remaining in its state.
- No assignment EC2 instances remain active.
- The assignment VPC, subnet, route table, and Internet Gateway have been removed.

Only destroy resources belonging to this assignment.
