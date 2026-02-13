#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

#################################
# Update + base tools
#################################
sudo apt update -y
sudo apt install -y git curl wget vim

#################################
# Hostname
#################################
sudo hostnamectl set-hostname jenkins-server

#################################
# Swap (2GB)
#################################
if ! sudo swapon --show | grep -q /swapfile; then
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
fi

#################################
# Docker
#################################
sudo apt install -y docker.io
sudo systemctl enable docker --now
sudo usermod -aG docker ubuntu || true

#################################
# Java
#################################
sudo apt install -y fontconfig openjdk-21-jre

#################################
# Jenkins install
#################################
sudo mkdir -p /etc/apt/keyrings

sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] \
https://pkg.jenkins.io/debian-stable binary/" | \
sudo tee /etc/apt/sources.list.d/jenkins.list >/dev/null

sudo apt update
sudo apt install -y jenkins
sudo systemctl enable jenkins --now

#################################
# NGINX + Certbot + Route53
#################################
sudo apt install -y nginx \
  certbot \
  python3-certbot-nginx \
  python3-certbot-dns-route53

sudo systemctl enable nginx --now

#################################
# SSL Certificate (DNS-01)
#################################
if [ ! -d "/etc/letsencrypt/live/jenkins.bizz.social" ]; then
  sudo certbot certonly \
    --dns-route53 \
    --non-interactive \
    --agree-tos \
    -m ram.prof.work@gmail.com \
    -d jenkins.bizz.social || true
fi

#################################
# NGINX reverse proxy (only after cert)
#################################
sudo tee /etc/nginx/sites-available/jenkins.conf >/dev/null <<'EOF'
server {
  listen 80;
  server_name jenkins.bizz.social;
  return 301 https://$host$request_uri;
}

server {
  listen 443 ssl;
  server_name jenkins.bizz.social;

  ssl_certificate /etc/letsencrypt/live/jenkins.bizz.social/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/jenkins.bizz.social/privkey.pem;

  location / {
    proxy_pass http://127.0.0.1:8080;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto https;
    proxy_set_header X-Forwarded-For $remote_addr;
  }
}
EOF

sudo rm -f /etc/nginx/sites-enabled/default
sudo ln -sf /etc/nginx/sites-available/jenkins.conf /etc/nginx/sites-enabled/

#################################
# Reload nginx safely
#################################
sudo nginx -t && sudo systemctl reload nginx || true

#################################
# Certbot renewal
#################################
sudo systemctl list-timers | grep certbot || true
