output "alb_dns_name" {
  description = "DNS name for the ALB"
  value       = aws_lb.alb.dns_name
}

output "target_group_arns" {
  description = "ARN's for the Target Group"
  value       = aws_lb_target_group.tg[*].arn
}

output "production_listener_rule_arn" {
  description = "ARN of the 443 rule that sends users to the live version"
  value       = aws_lb_listener_rule.production.arn
}

output "test_listener_rule_arn" {
  description = "ARN of the 8443 rule that sends the smoke test to the new version"
  value       = aws_lb_listener_rule.test.arn
}

output "alb_arn_suffix" {
  description = "ARN suffix of the ALB, used by CloudWatch metrics"
  value       = aws_lb.alb.arn_suffix
}
