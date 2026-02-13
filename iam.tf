############################
# IAM ECS Roles and Policies
############################

############################
# ECS TASK EXECUTION ROLE
############################

resource "aws_iam_role" "ecs_execution_role" {
  name = "ecsTaskExecutionRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution_policy" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

############################
# SSM Access for Execution Role
############################

resource "aws_iam_policy" "ecs_execution_ssm_policy" {
  name = "ecs-execution-ssm-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ssm:GetParameter",
        "ssm:GetParameters",
        "ssm:GetParametersByPath"
      ]
      Resource = "arn:aws:ssm:us-east-1:063089649136:parameter/video-worker/*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution_ssm_attach" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = aws_iam_policy.ecs_execution_ssm_policy.arn
}

############################
# Logs Access for Execution Role
############################

resource "aws_iam_policy" "ecs_execution_logs_policy" {
  name = "ecs-execution-logs-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution_logs_attach" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = aws_iam_policy.ecs_execution_logs_policy.arn
}

############################
# ECS VIDEO WORKER TASK ROLE
############################

resource "aws_iam_role" "video_worker_task_role" {
  name = "ecs-video-worker-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "video_worker_policy" {
  name = "ecs-video-worker-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [

      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = "${aws_s3_bucket.lms_video.arn}/*"
      },

      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.lms_video.arn
      },

      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      },

      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "video_worker_attach" {
  role       = aws_iam_role.video_worker_task_role.name
  policy_arn = aws_iam_policy.video_worker_policy.arn
}

############################
# ECR Repository Policy (ECS Pull)
############################

resource "aws_ecr_repository_policy" "video_transcoding_pipeline" {
  repository = aws_ecr_repository.video_transcoding_pipeline.name

  policy = jsonencode({
    Version = "2008-10-17"
    Statement = [{
      Sid    = "AllowECSTasksPull"
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = [
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage",
        "ecr:BatchCheckLayerAvailability"
      ]
    }]
  })
}

############################
# EC2 ROLE (Certbot)
############################

resource "aws_iam_role" "ec2_certbot_role" {
  name = "ec2-certbot-route53-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

############################
# Route53 Policy
############################

resource "aws_iam_policy" "certbot_route53_policy" {
  name = "certbot-route53-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "route53:ListHostedZones",
        "route53:GetChange",
        "route53:ChangeResourceRecordSets"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "certbot_route53_attach" {
  role       = aws_iam_role.ec2_certbot_role.name
  policy_arn = aws_iam_policy.certbot_route53_policy.arn
}

############################
# 🔥 NEW: ECR PUSH ACCESS FOR EC2 (JENKINS FIX)
############################

resource "aws_iam_policy" "ec2_ecr_push_policy" {
  name = "ec2-ecr-push-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [

      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },

      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
          "ecr:DescribeRepositories",
          "ecr:DescribeImages",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = aws_ecr_repository.video_transcoding_pipeline.arn
      }
    ]
  })
}


resource "aws_iam_role_policy_attachment" "ec2_ecr_push_attach" {
  role       = aws_iam_role.ec2_certbot_role.name
  policy_arn = aws_iam_policy.ec2_ecr_push_policy.arn
}

############################
# EC2 Instance Profile
############################

resource "aws_iam_instance_profile" "ec2_certbot_profile" {
  name = "ec2-certbot-route53-profile"
  role = aws_iam_role.ec2_certbot_role.name
}
