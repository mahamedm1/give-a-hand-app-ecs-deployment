resource "aws_security_group" "alb" {
  # checkov:skip=CKV2_AWS_5:attached to the ALB in the alb module
  name        = var.alb_sg_name
  description = "Security group for the ALB"
  vpc_id      = var.vpc_id

  tags = {
    Name = var.alb_sg_name
  }
}

resource "aws_vpc_security_group_ingress_rule" "https" {
  description       = "HTTPS from internet"
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = var.https_cidr
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443

  tags = {
    Name = "${var.alb_sg_name}-https-in"
  }
}


resource "aws_vpc_security_group_ingress_rule" "test" {
  description       = "HTTPS on port 8443 from internet"
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = var.https_cidr
  from_port         = 8443
  ip_protocol       = "tcp"
  to_port           = 8443

  tags = {
    Name = "${var.alb_sg_name}-https-port-8443"
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  # checkov:skip=CKV_AWS_260:port 80 only redirects to HTTPS
  description       = "HTTP from internet, redirected to HTTPS"
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = var.https_cidr
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80

  tags = {
    Name = "${var.alb_sg_name}-http-in"
  }
}

resource "aws_vpc_security_group_egress_rule" "alb" {
  description       = "ALB outbound"
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = var.egress_cidr
  ip_protocol       = "-1"

  tags = {
    Name = "${var.alb_sg_name}-all-out"
  }
}

resource "aws_security_group" "ecs" {
  # checkov:skip=CKV2_AWS_5:attached to the ECS service in the ecs module
  name        = var.ecs_sg_name
  description = "Security group for ECS tasks"
  vpc_id      = var.vpc_id

  tags = {
    Name = var.ecs_sg_name
  }
}

resource "aws_vpc_security_group_ingress_rule" "ecs" {
  # checkov:skip=CKV_AWS_260:only allows traffic from the ALB SG
  description                  = "HTTP from ALB"
  security_group_id            = aws_security_group.ecs.id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 80
  ip_protocol                  = "tcp"
  to_port                      = 80

  tags = {
    Name = "${var.ecs_sg_name}-http-from-alb"
  }
}

resource "aws_vpc_security_group_egress_rule" "ecs" {
  description       = "ECS outbound"
  security_group_id = aws_security_group.ecs.id
  cidr_ipv4         = var.egress_cidr
  ip_protocol       = "-1"

  tags = {
    Name = "${var.ecs_sg_name}-all-out"
  }
}
