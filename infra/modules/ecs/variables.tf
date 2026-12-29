variable "ecs_cluster_name" {
  type        = string
  description = "Name of the ECS Cluster"
}

variable "task_definition_family" {
  type        = string
  description = "Family of the Task Definition"
}

variable "task_definition_name" {
  type        = string
  description = "Name of the Task Definition"
}

variable "task_definition_image" {
  type        = string
  description = "Image used to start a container."
}

variable "task_definition_cpu" {
  type        = string
  description = "Total CPU used for the task"
}

variable "task_definition_memory" {
  type        = string
  description = "Total Memory needed to present the container"
}

variable "task_definition_container_port" {
  type        = number
  description = "Port on which the container listens for incoming traffic"
}

variable "execution_role_arn" {
  type        = string
  description = "ARN of the task execution role"
}

variable "service_name" {
  type        = string
  description = "Name of the service"
}

variable "service_desired_count" {
  type        = number
  description = "Number of instances of the task definition to place and run"
}

variable "target_group_arn" {
  type        = string
  description = "ARN for the Target Group"
}

variable "subnet_ids" {
  type        = list(string)
  description = "List of private subnet IDs in which the ECS tasks are deployed"
}

variable "security_groups" {
  type        = list(string)
  description = "List of security group IDs associated with the ECS tasks"
}

variable "log_group_name" {
  type        = string
  description = "Name of the CloudWatch log group for container logs"
}

variable "alternate_target_group_arn" {
  type        = string
  description = "ARN of the second target group for blue-green"
}

variable "production_listener_rule_arn" {
  type        = string
  description = "ARN of the 443 listener rule"
}

variable "test_listener_rule_arn" {
  type        = string
  description = "ARN of the 8443 listener rule"
}

variable "infrastructure_role_arn" {
  type        = string
  description = "ARN of the role ECS uses to edit the load balancer rules"
}

variable "alarm_name" {
  description = "CloudWatch alarms that ECS watches during a deployment"
  type        = list(string)
}
