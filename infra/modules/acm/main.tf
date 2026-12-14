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

resource "aws_route53_zone" "dev" {
  # checkov:skip=CKV2_AWS_39:not needed
  # checkov:skip=CKV2_AWS_38:would need DS record set up in Cloudflare
  name = var.domain_name

  tags = {
    Name = var.zone_name
  }
}

resource "aws_route53_record" "dns" {
  name            = one(aws_acm_certificate.certificate.domain_validation_options).resource_record_name
  records         = [one(aws_acm_certificate.certificate.domain_validation_options).resource_record_value]
  type            = one(aws_acm_certificate.certificate.domain_validation_options).resource_record_type
  allow_overwrite = true
  ttl             = 60
  zone_id         = aws_route53_zone.dev.id
}

resource "aws_acm_certificate_validation" "validation" {
  certificate_arn         = aws_acm_certificate.certificate.arn
  validation_record_fqdns = [aws_route53_record.dns.fqdn]
}

moved {
  from = aws_route53_record.validation
  to   = aws_route53_record.dns
}
