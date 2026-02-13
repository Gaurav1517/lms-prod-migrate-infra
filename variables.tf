variable "aws_region" {
  default     = "us-east-1"
  description = "provider region"
  type        = string
}

variable "profile_name" {
  default     = "lms-user"
  description = "profile name for lms"
  type        = string
}


variable "servers" {
  description = "Server configuration"
  type = map(object({
    instance_type = string
    user_data     = string
  }))

  default = {
    jenkins-server = {
      instance_type = "t2.medium"
      # instance_type = "t3.small"
      user_data = "user_data_jenkins.sh"
    }
    app-server = {
      # instance_type = "t2.small"
      instance_type = "t2.medium"
      user_data     = "user_data_app.sh"
    }
  }
}

variable "key_name" {
  description = "jenkin key"
  type        = string
  default     = "jenkins_key"
}

variable "jenkins_sg" {
  description = "jenkins security group"
  type        = string
  default     = "jenkins_sg"
}

variable "server_name" {
  description = "server name"
  type        = string
  default     = "jenkins_server"
}

variable "root_volume_size" {
  description = "Root volume size"
  default     = 40
}
variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "production"
}


# ############################
# # Route53 Variables
# ############################


variable "user_frontend_domain" {
  type        = string
  description = "User-frontend domain name"
  default     = "synappses.in"
}

variable "admin_frontend_domain" {
  type        = string
  description = "Admin-frontend domain name"
  default     = "bizz.social"
}

variable "user_frontend_api_subdomain" {
  type    = string
  default = "api"
}

variable "admin_frontend_api_subdomain" {
  type    = string
  default = "api"
}

variable "record_ttl" {
  type    = number
  default = 300
}

variable "app_server_key" {
  type    = string
  default = "app-server"
}

variable "txt_record_value" {
  description = "TXT record value for primary domain"
  type        = string
  default     = "brevo-code:5011bea15a26aea2d9203fdacb6a1cc1"
}

variable "dmarc_txt_value" {
  description = "DMARC TXT record value"
  type        = string
  default     = "v=DMARC1; p=none; rua=mailto:rua@dmarc.brevo.com"
}

variable "brevo1_cname_value" {
  description = "CNAME value for brevo1._domainkey"
  type        = string
  default     = "b1.upscaledu-in.dkim.brevo.com"
}

variable "brevo2_cname_value" {
  description = "CNAME value for brevo2._domainkey"
  type        = string
  default     = "b2.upscaledu-in.dkim.brevo.com"
}


############# s3 bucket variable #############
variable "s3_bucket_name" {
  description = "Name of the S3 bucket for LMS videos"
  type        = string
  default     = "lms-videos2026"
}


#############################
# ECS Variables
#############################

variable "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  type        = string
  default     = "video-worker-cluster"
}

variable "aws_cloudwatch_log_group_name" {
  description = "CloudWatch log group name"
  type        = string
  default     = "/ecs/video-worker"
}

variable "redis_port" {
  description = "Redis port"
  type        = string
  default     = "6379"
}

variable "internal_video_secret" {
  description = "Internal video secret"
  type        = string
  default     = "internalvideosecretforlms"
}

variable "backend_url" {
  description = "Backend URL"
  type        = string
  default     = "https://api.synappses.in"
}

variable "node_env" {
  description = "Node environment"
  type        = string
  default     = "production"
}

variable "worker_image_tag" {
  description = "Docker image tag for video worker"
  type        = string
  default     = "latest"
}

variable "access_key_id" {
  description = "AWS Access Key ID for video worker"
  type        = string
}

variable "secret_key_id" {
  description = "AWS secret key id"
  type = string
}

############################
# ECR Variables
############################
variable "ecr_repository_name" {
  description = "Name of the ECR repository for video transcoding pipeline"
  type        = string
  default     = "lms/video-transcoding-pipeline"
}
variable "ecr_image_tag" {
  description = "Tag for the ECR image"
  type        = string
  default     = "latest"
}


