############################
# ECR Repository (Private)
############################

resource "aws_ecr_repository" "video_transcoding_pipeline" {
  name                 = var.ecr_repository_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name        = var.ecr_repository_name
    Environment = "production"
  }
}

############################
# ECR Lifecycle Policy
############################

resource "aws_ecr_lifecycle_policy" "video_transcoding_pipeline" {
  repository = aws_ecr_repository.video_transcoding_pipeline.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}




# bash
# # Build & Push Example (after terraform apply)

# aws ecr get-login-password --region us-east-1 \
# | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com

# docker build -t lms/video-transcoding-pipeline:amd64 .
# docker tag lms/video-transcoding-pipeline:amd64 <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/lms/video-transcoding-pipeline:amd64
# docker push <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/lms/video-transcoding-pipeline:amd64
# 
