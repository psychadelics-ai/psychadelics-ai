# ========================================
# Terraform Outputs
# ========================================

# VPC Information
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

# Load Balancer Information
output "alb_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the load balancer"
  value       = aws_lb.main.zone_id
}

output "application_url" {
  description = "URL of the application"
  value       = var.domain_name != "" ? "https://${var.domain_name}" : "http://${aws_lb.main.dns_name}"
}

# ECS Information
output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.main.name
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

# ECR Information
output "frontend_ecr_repository_url" {
  description = "URL of the frontend ECR repository"
  value       = aws_ecr_repository.frontend.repository_url
}

# ACM Certificate Information
output "acm_certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = var.domain_name != "" ? aws_acm_certificate.app[0].arn : null
}

# ACM DNS validation records (for manual DNS setup)
output "acm_dns_validation_records" {
  description = "CNAME records to create for ACM DNS validation (create these in your DNS)"
  value = var.domain_name != "" ? [for dvo in aws_acm_certificate.app[0].domain_validation_options : {
    domain_name = dvo.domain_name
    record_name = dvo.resource_record_name
    record_type = dvo.resource_record_type
    record_value = dvo.resource_record_value
  }] : []
}

# GitHub Actions IAM Role
output "github_actions_role_arn" {
  description = "ARN of the IAM role for GitHub Actions to assume. Add this as a GitHub secret (PRODUCTION_GITHUB_ACTIONS_ROLE_ARN)"
  value       = aws_iam_role.github_actions.arn
}

# CloudFront and S3 Information
output "s3_static_assets_bucket_name" {
  description = "Name of the S3 bucket for static assets"
  value       = aws_s3_bucket.static_assets.id
}

output "s3_static_assets_bucket_arn" {
  description = "ARN of the S3 bucket for static assets"
  value       = aws_s3_bucket.static_assets.arn
}

output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = aws_cloudfront_distribution.static_assets.id
}

output "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution"
  value       = aws_cloudfront_distribution.static_assets.arn
}

output "cloudfront_domain_name" {
  description = "Domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.static_assets.domain_name
}

output "cloudfront_url" {
  description = "Full URL of the CloudFront distribution"
  value       = "https://${aws_cloudfront_distribution.static_assets.domain_name}"
}

output "static_assets_deployment_info" {
  description = "Information for deploying static assets"
  value = {
    bucket_name             = aws_s3_bucket.static_assets.id
    cloudfront_distribution = aws_cloudfront_distribution.static_assets.id
    cloudfront_url          = "https://${aws_cloudfront_distribution.static_assets.domain_name}"
  }
}

