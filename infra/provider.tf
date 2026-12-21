provider "aws" {
  region = "eu-west-2"

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "terraform"
      Stack     = "infra"
    }
  }
}
