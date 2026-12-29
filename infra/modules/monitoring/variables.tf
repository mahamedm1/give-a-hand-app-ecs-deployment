variable "alarm_name" {
  description = "Name of the load balancer 5xx alarm"
  type        = string
}

variable "alb_arn_suffix" {
  description = "ARN suffix of the ALB, which CloudWatch uses to identify it"
  type        = string
}
