###########################
# S3 Bucket for LMS Videos
###########################

resource "aws_s3_bucket" "lms_video" {
  bucket = var.s3_bucket_name

  tags = {
    Name        = var.s3_bucket_name
    Environment = "production"
  }
}

############################
# Object Ownership
############################

resource "aws_s3_bucket_ownership_controls" "ownership" {
  bucket = aws_s3_bucket.lms_video.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

############################
# Block ALL Public Access
############################

resource "aws_s3_bucket_public_access_block" "public_access" {
  bucket = aws_s3_bucket.lms_video.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

############################
# CORS (DEV MODE – ALL *)
############################

resource "aws_s3_bucket_cors_configuration" "cors" {
  bucket = aws_s3_bucket.lms_video.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD", "PUT", "POST", "DELETE"]
    allowed_origins = ["*"]
    expose_headers  = ["Content-Length", "Content-Range", "ETag"]
    max_age_seconds = 3000
  }
}

############################
# Bucket Policy (ONLY CloudFront via OAC)
############################

resource "aws_s3_bucket_policy" "cloudfront_policy" {
  bucket = aws_s3_bucket.lms_video.id

  depends_on = [
    aws_cloudfront_distribution.lms_video_distribution
  ]

  policy = jsonencode({
    Version = "2008-10-17"
    Id      = "PolicyForCloudFrontPrivateContent"

    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"

        Principal = {
          Service = "cloudfront.amazonaws.com"
        }

        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.lms_video.arn}/*"

        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.lms_video_distribution.arn
          }
        }
      }
    ]
  })
}

############################
# Local Values
############################

locals {
  s3_bucket_domain_name = aws_s3_bucket.lms_video.bucket_regional_domain_name
}
