############################
# Managed Policies
############################

data "aws_cloudfront_cache_policy" "caching_optimized" {
  name = "Managed-CachingOptimized"
}

data "aws_cloudfront_origin_request_policy" "cors_s3" {
  name = "Managed-CORS-S3Origin"
}

############################
# CloudFront Signing Keys
############################

resource "tls_private_key" "cloudfront_signing_key" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "aws_cloudfront_public_key" "lms_video_public_key" {
  name        = "lms-video-public-key"
  comment     = "Public key for LMS signed URLs"
  encoded_key = tls_private_key.cloudfront_signing_key.public_key_pem
}

resource "aws_cloudfront_key_group" "lms_video_key_group" {
  name    = "lms-video-key-group"
  comment = "Key group for LMS video signing"

  items = [
    aws_cloudfront_public_key.lms_video_public_key.id
  ]
}

############################
# Save private key locally
############################

resource "local_file" "lms_video_private_key" {
  filename        = "${path.root}/lms_video_cloudfront_private_key.pem"
  content         = tls_private_key.cloudfront_signing_key.private_key_pem
  file_permission = "0400"
}

############################
# Origin Access Control (OAC)
############################

resource "aws_cloudfront_origin_access_control" "lms_video_oac" {
  name                              = "lms-video-s3-oac"
  description                       = "OAC for LMS video bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

############################
# CloudFront Distribution
############################

resource "aws_cloudfront_distribution" "lms_video_distribution" {
  enabled         = true
  comment         = "LMS DRM video distribution"
  price_class     = "PriceClass_All"
  http_version    = "http2"
  is_ipv6_enabled = true

  origin {
    domain_name              = local.s3_bucket_domain_name
    origin_id                = "lms-video-s3-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.lms_video_oac.id
  }

  default_cache_behavior {
    target_origin_id       = "lms-video-s3-origin"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true

    allowed_methods = ["GET", "HEAD", "OPTIONS"]
    cached_methods  = ["GET", "HEAD", "OPTIONS"]

    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_optimized.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.cors_s3.id

    trusted_key_groups = [
      aws_cloudfront_key_group.lms_video_key_group.id
    ]
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  depends_on = [
    aws_cloudfront_key_group.lms_video_key_group
  ]
}
