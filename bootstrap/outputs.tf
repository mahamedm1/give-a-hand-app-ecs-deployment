output "ecr_repo_url" {
  description = "ECR URL"
  value       = aws_ecr_repository.main.repository_url
}

output "bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.s3.bucket
}

output "github_actions_role_arn" {
  description = "ARN of the role GitHub Actions assumes"
  value       = aws_iam_role.github_actions.arn
}

output "name_servers" {
  description = "Route 53 name servers to set as NS records in Cloudflare"
  value       = aws_route53_zone.app.name_servers
}
