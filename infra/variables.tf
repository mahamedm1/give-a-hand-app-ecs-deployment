variable "project_name" {
  type        = string
  description = "Name of the project"
}

variable "vpc_cidr_block" {
  type        = string
  description = "CIDR block range for the VPC"
}

variable "availability_zones" {
  type        = list(string)
  description = "Availability Zones for the VPC subnets"
}

variable "https_cidr" {
  type        = string
  description = "Inbound CIDR addresses accepted by the ALB"
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "Cidr ranges for the Subnets"
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "Cidr ranges for the Private Subnets"
}

variable "domain_name" {
  type        = string
  description = "Name of the domain"
}

variable "validation_method" {
  type        = string
  description = "Method to validate ACM certificate"
}

variable "task_definition_cpu" {
  type        = string
  description = "Total CPU units allocated to the ECS task"
}

variable "task_definition_memory" {
  type        = string
  description = "Total memory allocated to the ECS task in MiB"
}

variable "task_definition_container_port" {
  type        = number
  description = "Port on which the container listens"
}

variable "service_desired_count" {
  type        = number
  description = "Desired number of running ECS tasks"
}

variable "image_tag" {
  type        = string
  description = "Tag of the Docker image in ECR to deploy"
}

variable "target_group_names" {
  type        = list(string)
  description = "Names of Target Group"
}
