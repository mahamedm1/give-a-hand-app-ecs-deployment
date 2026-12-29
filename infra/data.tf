data "aws_ecr_repository" "service" {
  name = local.ecr_name
}

data "aws_sns_topic" "alerts" {
  name = local.alerts_topic_name
}
