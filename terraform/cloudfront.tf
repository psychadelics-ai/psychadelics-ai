# ========================================
# CloudFront & S3 for Next.js Static Assets
# ========================================
# This configuration serves ONLY static assets (JS, CSS, images, fonts).
# HTML files are served dynamically by ALB/ECS and NOT cached by CloudFront.
# ========================================

# S3 Bucket for Static Assets
resource "aws_s3_bucket" "static_assets" {
  bucket = "${local.name_prefix}-static-assets"

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-static-assets"
    }
  )
}

# S3 Bucket Public Access Block
resource "aws_s3_bucket_public_access_block" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 Bucket Versioning
resource "aws_s3_bucket_versioning" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Bucket Server-Side Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# S3 Bucket Lifecycle Configuration
resource "aws_s3_bucket_lifecycle_configuration" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id

  rule {
    id     = "delete-old-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.s3_old_version_expiration_days
    }
  }

  rule {
    id     = "abort-incomplete-multipart-upload"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# CloudFront Origin Access Control
resource "aws_cloudfront_origin_access_control" "static_assets" {
  name                              = "${local.name_prefix}-static-assets-oac"
  description                       = "OAC for ${local.name_prefix} static assets"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# S3 Bucket Policy to allow CloudFront access
resource "aws_s3_bucket_policy" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.static_assets.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.static_assets.arn
          }
        }
      }
    ]
  })
}

# CloudFront Cache Policy for default static assets
# Forwards CORS headers for cross-origin requests
resource "aws_cloudfront_cache_policy" "static_assets_default" {
  name        = "${local.name_prefix}-static-assets-default"
  comment     = "Cache policy for static assets with CORS support"
  default_ttl = var.cloudfront_default_ttl
  max_ttl     = var.cloudfront_max_ttl
  min_ttl     = 0

  parameters_in_cache_key_and_forwarded_to_origin {
    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip    = true

    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "whitelist"
      headers {
        items = ["Origin", "Access-Control-Request-Method", "Access-Control-Request-Headers"]
      }
    }

    query_strings_config {
      query_string_behavior = "none"
    }
  }
}

# CloudFront Cache Policy for Next.js static files (immutable, long TTL)
resource "aws_cloudfront_cache_policy" "nextjs_static" {
  name        = "${local.name_prefix}-nextjs-static"
  comment     = "Cache policy for Next.js immutable static files"
  default_ttl = 31536000  # 1 year
  max_ttl     = 31536000
  min_ttl     = 31536000  # Force caching for immutable files

  parameters_in_cache_key_and_forwarded_to_origin {
    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip    = true

    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"  # No headers needed for immutable files
    }

    query_strings_config {
      query_string_behavior = "none"
    }
  }
}

# CloudFront Cache Policy for images
resource "aws_cloudfront_cache_policy" "images" {
  name        = "${local.name_prefix}-images"
  comment     = "Cache policy for images"
  default_ttl = 86400  # 1 day
  max_ttl     = 31536000
  min_ttl     = 0

  parameters_in_cache_key_and_forwarded_to_origin {
    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip    = true

    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "whitelist"
      headers {
        items = ["Origin"]
      }
    }

    query_strings_config {
      query_string_behavior = "none"
    }
  }
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "static_assets" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${local.name_prefix} static assets distribution"
  price_class         = var.cloudfront_price_class

  origin {
    domain_name              = aws_s3_bucket.static_assets.bucket_regional_domain_name
    origin_id                = "S3-${aws_s3_bucket.static_assets.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.static_assets.id
  }

  # Default cache behavior for static assets
  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.static_assets_default.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  # Cache behavior for Next.js static files (longer TTL)
  # Next.js uses content hashing (e.g., main-abc123.js) so these files are immutable
  # No CloudFront invalidation needed - new deploys create new filenames
  ordered_cache_behavior {
    path_pattern           = "/_next/static/*"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.nextjs_static.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  # Cache behavior for images
  ordered_cache_behavior {
    path_pattern           = "*.jpg"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  ordered_cache_behavior {
    path_pattern           = "*.jpeg"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  ordered_cache_behavior {
    path_pattern           = "*.png"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  ordered_cache_behavior {
    path_pattern           = "*.gif"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  ordered_cache_behavior {
    path_pattern           = "*.ico"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  ordered_cache_behavior {
    path_pattern           = "*.svg"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  ordered_cache_behavior {
    path_pattern           = "*.webp"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_assets.id}"
    cache_policy_id        = aws_cloudfront_cache_policy.images.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  # Restrictions
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # SSL Certificate
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  # Ignore protocol version drift for default certificate
  lifecycle {
    ignore_changes = [
      viewer_certificate[0].minimum_protocol_version
    ]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-static-assets-cdn"
    }
  )
}

# CloudWatch Log Group for CloudFront access logs (optional)
resource "aws_cloudwatch_log_group" "cloudfront_logs" {
  count             = var.enable_cloudfront_logging ? 1 : 0
  name              = "/aws/cloudfront/${local.name_prefix}"
  retention_in_days = var.cloudfront_log_retention_days

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-cloudfront-logs"
    }
  )
}

