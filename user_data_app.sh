#!/bin/bash
exec > /var/log/user-data.log 2>&1
set -x

export DEBIAN_FRONTEND=noninteractive
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1

echo "===== USER DATA START ====="

############################
# 1. Base system
############################
sudo apt update -y
sudo apt install -y curl vim git nginx unzip
sudo systemctl enable nginx --now

############################
# 2. Hostname
############################
sudo hostnamectl set-hostname app-server

############################
# 3. Swap (2GB)
############################
if ! swapon --show | grep -q swapfile; then
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
fi

#############################
# 3. AWS CLI v2
#############################
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

############################
# 4. Certbot + Route53
############################
sudo apt install -y certbot python3-certbot-dns-route53

sudo mkdir -p /etc/letsencrypt /var/log/letsencrypt
sudo chmod 755 /etc/letsencrypt /var/log/letsencrypt

############################
# 5. SSL Certificates (RETRY SAFE)
############################
CERTBOT_CMD="certbot certonly --dns-route53 --non-interactive --agree-tos -m ram.prof.work@gmail.com"

for i in {1..5}; do
  $CERTBOT_CMD -d synappses.in -d '*.synappses.in' && break
  sleep 30
done

for i in {1..5}; do
  $CERTBOT_CMD -d bizz.social -d '*.bizz.social' && break
  sleep 30
done

for i in {1..5}; do
  $CERTBOT_CMD -d api.synappses.in && break
  sleep 30
done

for i in {1..5}; do
  $CERTBOT_CMD -d api.bizz.social && break
  sleep 30
done

############################
# 6. Disable default site
############################
sudo rm -f /etc/nginx/sites-enabled/default || true


############################
# 7. Controlled default server
############################
sudo tee /etc/nginx/sites-available/00-default.conf >/dev/null <<'EOF'
server {
    listen 80 default_server;
    listen 443 ssl default_server;

    ssl_certificate /etc/letsencrypt/live/synappses.in/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/synappses.in/privkey.pem;

    return 444;
}
EOF

sudo ln -sf /etc/nginx/sites-available/00-default.conf /etc/nginx/sites-enabled/

############################
# 8. User + Landing Frontend
############################
sudo tee /etc/nginx/sites-available/user-frontend.conf >/dev/null <<'EOF'
server {
    listen 80;
    server_name synappses.in;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name synappses.in;

    ssl_certificate /etc/letsencrypt/live/synappses.in/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/synappses.in/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:83;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}

server {
    listen 80;
    server_name *.synappses.in;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name *.synappses.in;

    ssl_certificate /etc/letsencrypt/live/synappses.in/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/synappses.in/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:81;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/user-frontend.conf /etc/nginx/sites-enabled/

############################
# 9. Admin Frontend
############################
sudo tee /etc/nginx/sites-available/admin-frontend.conf >/dev/null <<'EOF'
server {
    listen 80;
    server_name bizz.social;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name bizz.social;

    ssl_certificate /etc/letsencrypt/live/bizz.social/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/bizz.social/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:82;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}

server {
    listen 80;
    server_name *.bizz.social;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name *.bizz.social;

    ssl_certificate /etc/letsencrypt/live/bizz.social/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/bizz.social/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:82;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/admin-frontend.conf /etc/nginx/sites-enabled/

############################
# 10. APIs
############################
sudo tee /etc/nginx/sites-available/api.conf >/dev/null <<'EOF'
server {
    listen 80;
    server_name api.synappses.in;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name api.synappses.in;

    ssl_certificate /etc/letsencrypt/live/api.synappses.in/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.synappses.in/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
    }
}
EOF

sudo tee /etc/nginx/sites-available/api-admin.conf >/dev/null <<'EOF'
server {
    listen 80;
    server_name api.bizz.social;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name api.bizz.social;

    ssl_certificate /etc/letsencrypt/live/api.bizz.social/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.bizz.social/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/api.conf /etc/nginx/sites-enabled/
sudo ln -sf /etc/nginx/sites-available/api-admin.conf /etc/nginx/sites-enabled/

############################
# 7–10. NGINX CONFIGS
############################
# (UNCHANGED from your script – assumed correct)

# Validate & reload
sudo nginx -t
sudo systemctl reload nginx

############################
# 11. Certbot auto-renew
############################
sudo systemctl list-timers | grep certbot || true
sudo certbot renew --dry-run || true

############################
# 12. Docker
############################
sudo apt install -y docker.io
sudo systemctl enable docker --now
sudo usermod -aG docker ubuntu || true

# 13. Docker Buildx

mkdir -p ~/.docker/cli-plugins

curl -SL https://github.com/docker/buildx/releases/download/v0.12.1/buildx-v0.12.1.linux-amd64 \
  -o ~/.docker/cli-plugins/docker-buildx

chmod +x ~/.docker/cli-plugins/docker-buildx


############################
# Docker Compose v2
############################
sudo mkdir -p /usr/local/lib/docker/cli-plugins

sudo curl -SL \
  https://github.com/docker/compose/releases/download/v2.25.0/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose

sudo chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

docker compose version || true


echo "===== USER DATA COMPLETE ====="
