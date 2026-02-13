############################
# ECS Cluster
############################

resource "aws_ecs_cluster" "video_worker" {
  name = var.ecs_cluster_name

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

############################
# CloudWatch Log Group
############################

resource "aws_cloudwatch_log_group" "video_worker" {
  name              = var.aws_cloudwatch_log_group_name
  retention_in_days = 30
}

############################
# Local Values
############################

locals {
  redis_host_private_ip = aws_instance.jenkins_app_server["app-server"].private_ip
  worker_image          = "${aws_ecr_repository.video_transcoding_pipeline.repository_url}:${var.worker_image_tag}"
}

############################
# SSM Parameter Store
############################

resource "aws_ssm_parameter" "redis_host" {
  name  = "/video-worker/REDIS_HOST"
  type  = "String"
  value = local.redis_host_private_ip
}

resource "aws_ssm_parameter" "redis_port" {
  name  = "/video-worker/REDIS_PORT"
  type  = "String"
  value = var.redis_port
}

resource "aws_ssm_parameter" "s3_bucket" {
  name  = "/video-worker/AWS_S3_BUCKET"
  type  = "String"
  value = var.s3_bucket_name
}

resource "aws_ssm_parameter" "internal_video_secret" {
  name  = "/video-worker/INTERNAL_VIDEO_SECRET"
  type  = "SecureString"
  value = var.internal_video_secret
}

resource "aws_ssm_parameter" "backend_url" {
  name  = "/video-worker/BACKEND_URL"
  type  = "String"
  value = var.backend_url
}
resource "aws_ssm_parameter" "access_key_id" {
  name  = "/video-worker/AWS_ACCESS_KEY_ID"
  type  = "String"
  value = var.access_key_id
}
resource "aws_ssm_parameter" "secret_key_id" {
  name  = "/video-worker/AWS_SECRET_ACCESS_KEY"
  type  = "String"
  value = var.secret_key_id
}


############################
# ECS Task Definition
############################

resource "aws_ecs_task_definition" "video_worker" {
  family                   = "video-worker"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "1024"
  memory                   = "3072"

  execution_role_arn = aws_iam_role.ecs_execution_role.arn
  task_role_arn      = aws_iam_role.video_worker_task_role.arn

  runtime_platform {
    cpu_architecture        = "X86_64"
    operating_system_family = "LINUX"
  }

  depends_on = [
    aws_cloudwatch_log_group.video_worker
  ]

  container_definitions = jsonencode([
    {
      name      = "lms-worker-cont"
      image     = local.worker_image
      essential = true

      environment = [
        { name = "AWS_REGION", value = var.aws_region },
        { name = "NODE_ENV", value = var.node_env }
      ]

      secrets = [
        { name = "REDIS_HOST", valueFrom = aws_ssm_parameter.redis_host.arn },
        { name = "REDIS_PORT", valueFrom = aws_ssm_parameter.redis_port.arn },
        { name = "AWS_S3_BUCKET", valueFrom = aws_ssm_parameter.s3_bucket.arn },
        { name = "INTERNAL_VIDEO_SECRET", valueFrom = aws_ssm_parameter.internal_video_secret.arn },
        { name = "BACKEND_URL", valueFrom = aws_ssm_parameter.backend_url.arn },
        { name = "AWS_ACCESS_KEY_ID", valueFrom = aws_ssm_parameter.access_key_id.arn },
        { name = "AWS_SECRET_ACCESS_KEY", valueFrom = aws_ssm_parameter.secret_key_id.arn }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.video_worker.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}
