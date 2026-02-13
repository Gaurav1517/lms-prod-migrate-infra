############################
# Elastic IP Outputs
############################

output "server_public_ips" {
  description = "Elastic IPs for all servers"
  value = {
    for k, eip in aws_eip.jenkins_app_eip : k => eip.public_ip
  }
}

output "jenkins_public_ip" {
  description = "Jenkins server Elastic IP"
  value       = aws_eip.jenkins_app_eip["jenkins-server"].public_ip
}

output "app_server_public_ip" {
  description = "App server Elastic IP"
  value       = aws_eip.jenkins_app_eip["app-server"].public_ip
}

############################
# App Server Private IP (for Redis / ECS)
############################

output "app_server_private_ip" {
  description = "Private IP of app-server"
  value       = aws_instance.jenkins_app_server["app-server"].private_ip
}

############################
# Hosted Zone Info
############################

output "user_frontend_zone_id" {
  value = data.aws_route53_zone.user_frontend.zone_id
}

output "admin_frontend_zone_id" {
  value = data.aws_route53_zone.admin_frontend.zone_id
}

output "user_frontend_nameservers" {
  value = data.aws_route53_zone.user_frontend.name_servers
}

output "admin_frontend_nameservers" {
  value = data.aws_route53_zone.admin_frontend.name_servers
}


# ###########################
# # ecs_outputs.tf
# ##########################

# output "ecs_cluster_name" {
#   value = aws_ecs_cluster.video_worker.name
# }

# output "task_definition_arn" {
#   value = aws_ecs_task_definition.video_worker.arn
# }

# output "task_definition_revision" {
#   value = aws_ecs_task_definition.video_worker.revision
# }

# ############################
# # CloudFront Outputs
# ############################

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.lms_video_distribution.domain_name
}

output "cloudfront_key_pair_id" {
  value = aws_cloudfront_public_key.lms_video_public_key.id
}

# output "cloudfront_domain_name" {
#   value = aws_cloudfront_distribution.lms_video_distribution.domain_name
# }

# output "cloudfront_distribution_id" {
#   value = aws_cloudfront_distribution.lms_video_distribution.id
# }

# output "cloudfront_public_key_id" {
#   value = aws_cloudfront_public_key.lms_video_public_key.id
# }

# output "cloudfront_key_group_id" {
#   value = aws_cloudfront_key_group.lms_video_key_group.id
# }

# output "cloudfront_private_key_path" {
#   value = local_file.lms_video_private_key.filename
# }


# ############################
# # ECR Outputs
# ############################

# output "ecr_repository_name" {
#   value = aws_ecr_repository.video_transcoding_pipeline.name
# }

# output "ecr_repository_url" {
#   value = aws_ecr_repository.video_transcoding_pipeline.repository_url
# }

# output "ecr_repository_arn" {
#   value = aws_ecr_repository.video_transcoding_pipeline.arn
# }
