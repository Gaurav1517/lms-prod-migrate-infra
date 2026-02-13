#########################
# Data sources
#########################

# Get default VPC
data "aws_vpc" "default" {
  default = true
}

# Get subnets in the default VPC
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Get the latest Ubuntu AMI image
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["099720109477"] # Canonical
}


#########################
# EC2 Login Key (Infra)
#########################

resource "tls_private_key" "ec2_login_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "ec2_login_key" {
  key_name   = var.key_name
  public_key = tls_private_key.ec2_login_key.public_key_openssh
}

resource "local_file" "ec2_login_private_key" {
  filename        = "${path.root}/${var.key_name}.pem"
  content         = tls_private_key.ec2_login_key.private_key_pem
  file_permission = "0400"
}

#########################
# GitHub Deploy Key (APP SERVER ONLY)
#########################

resource "tls_private_key" "app_github_deploy_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# PUBLIC → add to GitHub
resource "local_file" "app_github_public_key" {
  filename = "${path.root}/app_github_deploy_key.pub"
  content  = tls_private_key.app_github_deploy_key.public_key_openssh
}

# PRIVATE → copied to app-server
resource "local_file" "app_github_private_key" {
  filename        = "${path.root}/app_github_deploy_key.pem"
  content         = tls_private_key.app_github_deploy_key.private_key_pem
  file_permission = "0400"
}

######################################
# Security Group 
#######################################
resource "aws_security_group" "jenkins_sg" {
  name        = var.jenkins_sg
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "${var.jenkins_sg}"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_https" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}
resource "aws_vpc_security_group_ingress_rule" "allow_http" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}
resource "aws_vpc_security_group_ingress_rule" "allow_ssh" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}
resource "aws_vpc_security_group_ingress_rule" "allow_userfrontend" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 8082
  ip_protocol       = "tcp"
  to_port           = 8082
}
resource "aws_vpc_security_group_ingress_rule" "allow_jenkins" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 8080
  ip_protocol       = "tcp"
  to_port           = 8080
}
resource "aws_vpc_security_group_ingress_rule" "allow_testing_port" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 85
  ip_protocol       = "tcp"
  to_port           = 85
}
resource "aws_vpc_security_group_ingress_rule" "allow_redis" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 6379
  ip_protocol       = "tcp"
  to_port           = 6379
}
resource "aws_vpc_security_group_ingress_rule" "allow_mainlanding" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 83
  ip_protocol       = "tcp"
  to_port           = 83
}
resource "aws_vpc_security_group_ingress_rule" "allow_backend" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 3000
  ip_protocol       = "tcp"
  to_port           = 3000
}
resource "aws_vpc_security_group_ingress_rule" "allow_admin_frontend" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 82
  ip_protocol       = "tcp"
  to_port           = 82
}



resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.jenkins_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}


resource "aws_instance" "jenkins_app_server" {
  for_each = var.servers

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = each.value.instance_type
  key_name               = aws_key_pair.ec2_login_key.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2_certbot_profile.name
  subnet_id              = data.aws_subnets.default.ids[0]
  vpc_security_group_ids = [aws_security_group.jenkins_sg.id]
  user_data              = file("${path.module}/${each.value.user_data}")
  monitoring             = true

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name        = each.key
    Environment = var.environment
  }

  #################################
  # SSH connection
  #################################
  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = tls_private_key.ec2_login_key.private_key_pem
    host        = self.public_ip
  }

  # Give the instance a little time to come up fully
  provisioner "remote-exec" {
    inline = ["sleep 25"]
  }

  #################################
  # Copy GitHub PRIVATE key to APP SERVER only
  #################################
  provisioner "file" {
    source      = local_file.app_github_private_key.filename
    destination = "/tmp/app_github_key.pem"
  }

  #################################
  # Configure Git SSH on APP SERVER
  #################################
  provisioner "remote-exec" {
    inline = [
      "if [ \"${each.key}\" = \"app-server\" ]; then",
      "  mkdir -p /home/ubuntu/.ssh",
      "  mv /tmp/app_github_key.pem /home/ubuntu/.ssh/id_rsa",
      "  chmod 700 /home/ubuntu/.ssh",
      "  chmod 600 /home/ubuntu/.ssh/id_rsa",
      "  chown -R ubuntu:ubuntu /home/ubuntu/.ssh",
      "  ssh-keyscan github.com >> /home/ubuntu/.ssh/known_hosts",
      "fi"
    ]
  }
}

###########################
# Elastic IP Resource
###########################
resource "aws_eip" "jenkins_app_eip" {
  for_each = aws_instance.jenkins_app_server

  # Attach to the instance in a VPC
  instance = each.value.id

  tags = {
    Name = "${each.key}-eip"
  }
}

