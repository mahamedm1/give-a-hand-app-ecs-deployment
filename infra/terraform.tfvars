# Project
project_name = "give-a-hand"

# VPC
vpc_cidr_block     = "10.0.0.0/16"
availability_zones = ["eu-west-2a", "eu-west-2b"]

public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24"]

# Security groups
https_cidr = "0.0.0.0/0"

# ACM and Route 53
domain_name       = "app.giveahand.uk"
validation_method = "DNS"

# ECS
task_definition_cpu            = "256"
task_definition_memory         = "512"
task_definition_container_port = 80
service_desired_count          = 2

# Target Groups
target_group_names = ["a", "b"]
