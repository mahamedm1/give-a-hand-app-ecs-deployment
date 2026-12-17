resource "aws_acm_certificate" "certificate" {
  domain_name       = var.domain_name
  validation_method = var.validation_method

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = var.acm_certificate_name
  }
}

data "aws_route53_zone" "dev" {
  name         = var.domain_name
  private_zone = false
}

removed {
  from = aws_route53_zone.dev

  lifecycle {
    destroy = false
  }
}

resource "aws_route53_record" "dns" {
  name            = one(aws_acm_certificate.certificate.domain_validation_options).resource_record_name
  records         = [one(aws_acm_certificate.certificate.domain_validation_options).resource_record_value]
  type            = one(aws_acm_certificate.certificate.domain_validation_options).resource_record_type
  allow_overwrite = true
  ttl             = 60
  zone_id         = data.aws_route53_zone.dev.zone_id
}

resource "aws_acm_certificate_validation" "validation" {
  certificate_arn         = aws_acm_certificate.certificate.arn
  validation_record_fqdns = [aws_route53_record.dns.fqdn]
}

moved {
  from = aws_route53_record.validation
  to   = aws_route53_record.dns
}
