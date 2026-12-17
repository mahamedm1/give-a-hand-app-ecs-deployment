output "acm_certificate_arn" {
  description = "ARN for my ACM certificate"
  value       = aws_acm_certificate_validation.validation.certificate_arn
}

output "zone_id" {
  description = "ID for the Route53 public zone"
  value       = data.aws_route53_zone.dev.zone_id
}

output "name_servers" {
  description = "Name server list"
  value       = data.aws_route53_zone.dev.name_servers
}
