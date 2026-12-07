output "ecr_repo_url" {
  description = "ECR URL"
  value       = aws_ecr_repository.main.repository_url
}

output "bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.s3.bucket
}
