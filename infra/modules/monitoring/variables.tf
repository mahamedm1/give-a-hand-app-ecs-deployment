variable "alarm_name" {
  description = "Name of the load balancer 5xx alarm"
  type        = string
}

variable "alb_arn_suffix" {
  description = "ARN suffix of the ALB, which CloudWatch uses to identify it"
  type        = string
}

variable "alerts_topic_arn" {
  description = "ARN of the SNS topic that sends the alarm emails"
  type        = string
}
