resource "aws_lb" "alb" {
  # checkov:skip=CKV_AWS_150:off so the infra can be destroyed
  # checkov:skip=CKV_AWS_91:access logs not needed for development, saves cost
  # checkov:skip=CKV2_AWS_28:no WAF for development, saves cost
  name               = var.alb_name
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_sg_id]
  subnets            = var.public_subnet_ids

  drop_invalid_header_fields = true
  enable_deletion_protection = false

  tags = {
    Name = var.alb_name
  }
}

resource "aws_lb_target_group" "tg" {
  # checkov:skip=CKV_AWS_378:TLS ends at the ALB, traffic to tasks stays inside the VPC
  count = length(var.target_group_names)

  name        = var.target_group_names[count.index]
  port        = 80
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  deregistration_delay = 30

  health_check {
    enabled             = true
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
    matcher             = "200"
  }

  tags = {
    Name = var.target_group_names[count.index]
  }
}

resource "aws_lb_listener" "alb" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg[0].arn
  }

  tags = {
    Name = "${var.alb_name}-https-listener"
  }
}

resource "aws_lb_listener_rule" "production" {
  listener_arn = aws_lb_listener.alb.arn
  priority     = 1

  condition {
    path_pattern {
      values = ["/*"]
    }
  }

  action {
    type = "forward"

    forward {
      target_group {
        arn    = aws_lb_target_group.tg[1].arn
        weight = 0
      }
      target_group {
        arn    = aws_lb_target_group.tg[0].arn
        weight = 100
      }
    }
  }

  lifecycle {
    ignore_changes = [action]
  }

}

resource "aws_lb_listener" "test" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "8443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg[1].arn
  }

  tags = {
    Name = "${var.alb_name}-https-8443-listener"
  }
}

resource "aws_lb_listener_rule" "test" {
  listener_arn = aws_lb_listener.test.arn
  priority     = 1

  condition {
    path_pattern {
      values = ["/*"]
    }
  }

  action {
    type = "forward"

    forward {
      target_group {
        arn    = aws_lb_target_group.tg[0].arn
        weight = 0
      }
      target_group {
        arn    = aws_lb_target_group.tg[1].arn
        weight = 100
      }
    }
  }

  lifecycle {
    ignore_changes = [action]
  }

}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = {
    Name = "${var.alb_name}-http-listener"
  }
}

resource "aws_route53_record" "app" {
  zone_id = var.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_lb.alb.dns_name
    zone_id                = aws_lb.alb.zone_id
    evaluate_target_health = true
  }
}
