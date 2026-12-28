variable "vpc_id" {
  type        = string
  description = "ID of the VPC"
}

variable "alb_name" {
  type        = string
  description = "Name for the ALB"
}

variable "alb_sg_id" {
  type        = string
  description = "ID of the ALB Security Group"
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "ID of the subnets"
}

variable "target_group_names" {
  type        = list(string)
  description = "Names of Target Group"
}

variable "certificate_arn" {
  type        = string
  description = "ARN for the ACM validated certificate"
}

variable "zone_id" {
  type        = string
  description = "ID of the Route 53 hosted zone"
}

variable "domain_name" {
  type        = string
  description = "Domain name that points to the ALB"
}
