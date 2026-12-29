output "alarm_name" {
  description = "Name of the alarm, for the ECS service to watch"
  value       = aws_cloudwatch_metric_alarm.alb_5xx.alarm_name
}
