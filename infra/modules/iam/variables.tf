variable "role_name" {
  type        = string
  description = "Role Name for task exection role"
}

variable "infrastructure_role_name" {
  type        = string
  description = "Name of the role ECS uses to edit the load balancer rules"
}
