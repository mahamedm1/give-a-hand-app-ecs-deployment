variable "bucket_name" {
  type        = string
  description = "Name of the S3 bucket"
}

variable "ecr_name" {
  type        = string
  description = "Name of the ECR repository"
}

variable "project_name" {
  type        = string
  description = "Project name used to scope IAM permissions"
}

variable "github_repository" {
  type        = string
  description = "GitHub repo allowed to take the role "
}

variable "github_role_name" {
  type        = string
  description = "Name of the IAM role GitHub Actions uses"
}
