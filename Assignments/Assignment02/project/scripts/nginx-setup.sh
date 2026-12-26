#!/bin/bash

set -euxo pipefail

# Update packages and install Nginx and OpenSSL
dnf update -y
dnf install -y nginx openssl

# Get IMDSv2 token
TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

# Get EC2 public IP
PUBLIC_IP=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-ipv4)

SERVER_NAME="${server_name}"

# Generate SSL certificate
mkdir -p /etc/nginx/ssl

openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/nginx.key \
  -out /etc/nginx/ssl/nginx.crt \
  -subj "/CN=$PUBLIC_IP" \
  -addext "subjectAltName=IP:$PUBLIC_IP"

chmod 600 /etc/nginx/ssl/nginx.key
chmod 644 /etc/nginx/ssl/nginx.crt

# Create proxy cache directory
mkdir -p /var/cache/nginx/proxy_cache
chown -R nginx:nginx /var/cache/nginx

# Remove default configuration
rm -f /etc/nginx/conf.d/default.conf

# Configure Nginx upstream and HTTPS
cat > /etc/nginx/conf.d/assignment.conf <<'NGINX'
upstream backend_servers {
    server 127.0.0.1:8081 max_fails=1 fail_timeout=5s;
    server 127.0.0.1:8082 max_fails=1 fail_timeout=5s;
    server 127.0.0.1:8083 backup max_fails=1 fail_timeout=5s;
}

proxy_cache_path /var/cache/nginx/proxy_cache
    levels=1:2
    keys_zone=backend_cache:10m
    max_size=100m
    inactive=10m
    use_temp_path=off;

# Redirect HTTP to HTTPS
server {
    listen 80;
    server_name _;

    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name _;

    ssl_certificate /etc/nginx/ssl/nginx.crt;
    ssl_certificate_key /etc/nginx/ssl/nginx.key;

    ssl_protocols TLSv1.2 TLSv1.3;

    location = /health {
        default_type text/plain;
        return 200 "Nginx proxy is healthy\n";
    }

    location = /backend-check {
        proxy_pass http://backend_servers;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;

        proxy_connect_timeout 5s;
        proxy_read_timeout 30s;
        proxy_next_upstream error timeout http_502 http_503 http_504;
    }

    location / {
        proxy_pass http://backend_servers;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_connect_timeout 5s;
        proxy_read_timeout 30s;
        proxy_next_upstream error timeout http_502 http_503 http_504;

        proxy_cache backend_cache;
        proxy_cache_valid 200 10m;
        proxy_cache_bypass $http_cache_control;
        proxy_no_cache $http_cache_control;

        add_header X-Cache-Status $upstream_cache_status always;
    }
}
NGINX

# Create default Nginx webpage
cat > /usr/share/nginx/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head>
    <title>Nginx Proxy Server</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            background: #f2f6fa;
            text-align: center;
            padding: 50px;
        }
        .container {
            background: white;
            padding: 35px;
            margin: auto;
            max-width: 650px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        h1 {
            color: #1d5c91;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Nginx Reverse Proxy</h1>
        <h2>$SERVER_NAME</h2>
        <p>Nginx proxy server has been configured successfully.</p>
        <p>HTTPS is enabled.</p>
        <p>Apache backend load balancing is configured.</p>
    </div>
</body>
</html>
HTML

# Set webpage permissions
chown nginx:nginx /usr/share/nginx/html/index.html

# Test and start Nginx
nginx -t
systemctl enable nginx
systemctl restart nginx

echo "Nginx setup completed for $SERVER_NAME"
