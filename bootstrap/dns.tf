resource "aws_route53_zone" "app" {
  # checkov:skip=CKV2_AWS_39:not needed
  # checkov:skip=CKV2_AWS_38:would need DS record set up in Cloudflare
  name = var.domain_name

  tags = {
    Name = "${var.project_name}-zone"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Adopts the zone that infra originally created, instead of making a new one.
import {
  to = aws_route53_zone.app
  id = var.hosted_zone_id
}
