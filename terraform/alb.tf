# ========================================
# Application Load Balancer Configuration
# ========================================

# ALB
resource "aws_lb" "main" {
  name               = "${local.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  enable_deletion_protection = false

  tags = local.common_tags
}

# Frontend Target Group
resource "aws_lb_target_group" "frontend" {
  name        = "${substr(replace(local.name_prefix, "-", ""), 0, 15)}-fe"
  port        = var.app_port
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    path                = "/"
    matcher             = "200"
    port                = "traffic-port"
    protocol            = "HTTP"
  }

  tags = local.common_tags

  lifecycle {
    create_before_destroy = true
  }
}

# Frontend Listener (HTTP)
# Matches SignalDashboard pattern: redirects to HTTPS if domain is configured,
# otherwise forwards directly to target group
resource "aws_lb_listener" "frontend" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = var.domain_name != "" ? "redirect" : "forward"
    
    # Redirect to HTTPS when domain is configured (matches SignalDashboard)
    dynamic "redirect" {
      for_each = var.domain_name != "" ? [1] : []
      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
    
    # Forward directly when no domain (allows ECS service to work without domain)
    dynamic "forward" {
      for_each = var.domain_name == "" ? [1] : []
      content {
        target_group {
          arn = aws_lb_target_group.frontend.arn
        }
      }
    }
  }

  tags = local.common_tags
}

# ========================================
# ACM Certificate (DNS validation; user will add DNS records manually)
# ========================================
resource "aws_acm_certificate" "app" {
  count                     = var.domain_name != "" ? 1 : 0
  domain_name               = var.domain_name
  validation_method         = "DNS"
  subject_alternative_names = var.acm_subject_alternative_names

  lifecycle {
    create_before_destroy = true
  }

  tags = local.common_tags
}

# ========================================
# HTTPS Listener (443)
# ========================================
resource "aws_lb_listener" "https" {
  count             = var.domain_name != "" ? 1 : 0
  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"
  certificate_arn   = aws_acm_certificate.app[0].arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }

  tags = local.common_tags
}

