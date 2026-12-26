#!/bin/bash

set -euxo pipefail

# Update installed packages
dnf update -y

# Install Apache web server
dnf install -y httpd

# Get an IMDSv2 token
TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

# Retrieve EC2 instance information
INSTANCE_ID=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/instance-id)

PRIVATE_IP=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/local-ipv4)

PUBLIC_IP=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-ipv4)

AVAILABILITY_ZONE=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Receive server details from Terraform
SERVER_NAME="${server_name}"
SERVER_ROLE="${server_role}"

# Create the backend webpage
cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head>
    <title>Apache Backend - $SERVER_NAME</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            background: #f2f6fa;
            text-align: center;
            padding: 40px;
        }
        .container {
            background: white;
            padding: 30px;
            margin: auto;
            max-width: 650px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        h1 {
            color: #1d5c91;
        }
        table {
            margin: auto;
            border-collapse: collapse;
            text-align: left;
        }
        td {
            padding: 10px;
            border-bottom: 1px solid #ddd;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Apache Backend Server</h1>
        <h2>$SERVER_NAME</h2>
        <p>Role: $SERVER_ROLE</p>
        <table>
            <tr><td><b>Instance ID</b></td><td>$INSTANCE_ID</td></tr>
            <tr><td><b>Private IP</b></td><td>$PRIVATE_IP</td></tr>
            <tr><td><b>Public IP</b></td><td>$PUBLIC_IP</td></tr>
            <tr><td><b>Availability Zone</b></td><td>$AVAILABILITY_ZONE</td></tr>
        </table>
        <p>Apache web server is running successfully.</p>
    </div>
</body>
</html>
HTML

# Set permissions and start Apache
chown apache:apache /var/www/html/index.html
systemctl enable httpd
systemctl start httpd

echo "Apache setup completed for $SERVER_NAME"
