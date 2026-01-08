# ========================================
# Terraform Variables
# ========================================

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "psychadelics-ai"
}

variable "environment" {
  description = "Environment name (production)"
  type        = string
  default     = "production"
}

# VPC Configuration
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Number of availability zones to use"
  type        = number
  default     = 2
}

# ECS Configuration
variable "ecs_task_cpu" {
  description = "CPU units for ECS task"
  type        = number
  default     = 512
}

variable "ecs_task_memory" {
  description = "Memory for ECS task in MB"
  type        = number
  default     = 1024
}

variable "ecs_desired_count" {
  description = "Desired number of ECS tasks"
  type        = number
  default     = 1
}

# Application Configuration
variable "app_port" {
  description = "Port exposed by the application"
  type        = number
  default     = 3000
}

# SSL / Domain Configuration
variable "domain_name" {
  description = "Primary domain name for the application (ACM in us-east-1 for ALB)"
  type        = string
  default     = ""
}

variable "acm_subject_alternative_names" {
  description = "Optional Subject Alternative Names for the certificate"
  type        = list(string)
  default     = []
}

# CloudFront and S3 Configuration
variable "cloudfront_price_class" {
  description = "CloudFront price class (PriceClass_All, PriceClass_200, PriceClass_100)"
  type        = string
  default     = "PriceClass_100"
}

variable "cloudfront_default_ttl" {
  description = "Default TTL for CloudFront cache in seconds"
  type        = number
  default     = 3600  # 1 hour
}

variable "cloudfront_max_ttl" {
  description = "Maximum TTL for CloudFront cache in seconds"
  type        = number
  default     = 86400  # 24 hours
}

variable "s3_old_version_expiration_days" {
  description = "Number of days to keep old S3 object versions"
  type        = number
  default     = 30
}

variable "enable_cloudfront_logging" {
  description = "Enable CloudFront access logging to CloudWatch"
  type        = bool
  default     = false
}

variable "cloudfront_log_retention_days" {
  description = "Number of days to retain CloudFront logs"
  type        = number
  default     = 7
}

# GitHub Repository
variable "github_repository" {
  description = "GitHub repository in format owner/repo-name"
  type        = string
  default     = ""
}

