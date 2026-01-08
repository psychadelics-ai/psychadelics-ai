# ========================================
# Production Environment Configuration
# ========================================

# AWS Configuration
aws_region = "us-east-2"

# Project Configuration
project_name = "psychadelics-ai"
environment  = "production"

# VPC Configuration
vpc_cidr           = "10.0.0.0/16"
availability_zones = 2

# ECS Configuration
ecs_task_cpu        = 512
ecs_task_memory     = 1024
ecs_desired_count   = 1

# Application Configuration
app_port = 3000

# Domain and SSL
domain_name                     = ""
acm_subject_alternative_names   = []

# CloudFront and S3 Configuration
cloudfront_price_class          = "PriceClass_100"
cloudfront_default_ttl          = 3600              # 1 hour
cloudfront_max_ttl              = 86400             # 24 hours
s3_old_version_expiration_days  = 30
enable_cloudfront_logging       = false
cloudfront_log_retention_days   = 7

# GitHub Repository
github_repository = "psychadelics-ai/psychadelics-ai"

