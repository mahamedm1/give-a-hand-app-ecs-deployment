resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name        = var.alarm_name
  alarm_description = "Users are getting 5xx errors from the load balancer"

  # What to count, and on which load balancer
  namespace   = "AWS/ApplicationELB"
  metric_name = "HTTPCode_ELB_5XX_Count"
  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }

  # When to go off
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"


  alarm_actions = [var.alerts_topic_arn]
  ok_actions    = [var.alerts_topic_arn]

  tags = {
    Name = var.alarm_name
  }
}
