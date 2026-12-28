output "execution_role_arn" {
  description = "Execution role's ARN to know which IAM role to use"
  value       = aws_iam_role.main.arn
}

output "infrastructure_role_arn" {
  description = "ARN of the role ECS uses to edit the load balancer rules"
  value       = aws_iam_role.ecs_infrastructure.arn
}
