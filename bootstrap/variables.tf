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

variable "github_oidc_subject_prefix" {
  type        = string
  description = "GitHub OIDC sub prefix for the repo (immutable format with user and repo IDs)"
}

variable "github_role_name" {
  type        = string
  description = "Name of the IAM role GitHub Actions uses"
}

variable "domain_name" {
  type        = string
  description = "Domain for the Route 53 hosted zone"
}

variable "hosted_zone_id" {
  type        = string
  description = "ID of the existing Route 53 zone to import into bootstrap"
}

variable "alert_email" {
  type        = string
  description = "Email address that receives alarm notifications"
  sensitive   = true
}
