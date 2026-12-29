resource "aws_sns_topic" "alerts" {
  # checkov:skip=CKV_AWS_26:CloudWatch can't publish with the default SNS key, alerts aren't sensitive
  name = "${var.project_name}-alerts"

  tags = {
    Name = "${var.project_name}-alerts"
  }
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}
