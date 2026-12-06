data "aws_ecr_repository" "service" {
  name = local.ecr_name
}
