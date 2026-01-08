# ========================================
# PsychadelicsAI AWS Infrastructure
# ========================================
# Main Terraform configuration for PsychadelicsAI
# Architecture: Next.js Application on ECS Fargate
# ========================================

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Terraform Cloud backend configuration
  cloud {
    organization = "psychadelics-ai"
    workspaces {
      name = "psychadelics-ai-production"
    }
  }
}

# Configure AWS Provider
provider "aws" {
  region = var.aws_region
}

# Data sources
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

# Local values
locals {
  name_prefix = "${var.project_name}-${var.environment}"
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

