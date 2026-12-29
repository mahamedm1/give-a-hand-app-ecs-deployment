data "aws_region" "current" {}

resource "aws_ecs_cluster" "cluster" {
  name = var.ecs_cluster_name

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = {
    Name = var.ecs_cluster_name
  }
}

resource "aws_cloudwatch_log_group" "ecs" {
  # checkov:skip=CKV_AWS_338:7 days is enough, keeps cost down
  # checkov:skip=CKV_AWS_158:using default encryption
  name              = var.log_group_name
  retention_in_days = 7

  tags = {
    Name = var.log_group_name
  }
}

resource "aws_ecs_task_definition" "task" {
  # checkov:skip=CKV_AWS_336:nginx needs to write to cache and pid paths
  family                   = var.task_definition_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.task_definition_cpu
  memory                   = var.task_definition_memory
  execution_role_arn       = var.execution_role_arn
  container_definitions = jsonencode([
    {
      name      = var.task_definition_name
      image     = var.task_definition_image
      essential = true
      portMappings = [
        {
          containerPort = var.task_definition_container_port
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.ecs.name
          awslogs-region        = data.aws_region.current.region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])

  tags = {
    Name = var.task_definition_name
  }
}

resource "aws_ecs_service" "ecs" {
  name            = var.service_name
  cluster         = aws_ecs_cluster.cluster.id
  task_definition = aws_ecs_task_definition.task.arn
  desired_count   = var.service_desired_count
  launch_type     = "FARGATE"

  deployment_configuration {
    strategy             = "BLUE_GREEN"
    bake_time_in_minutes = 5

    lifecycle_hook {
      target_type      = "PAUSE"
      lifecycle_stages = ["POST_TEST_TRAFFIC_SHIFT"]

      timeout_configuration {
        action             = "ROLLBACK"
        timeout_in_minutes = 15
      }
    }
  }

  alarms {
    alarm_names = var.alarm_name
    enable      = true
    rollback    = true
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = var.task_definition_name
    container_port   = var.task_definition_container_port

    advanced_configuration {
      alternate_target_group_arn = var.alternate_target_group_arn
      production_listener_rule   = var.production_listener_rule_arn
      test_listener_rule         = var.test_listener_rule_arn
      role_arn                   = var.infrastructure_role_arn
    }
  }


  network_configuration {
    assign_public_ip = false
    security_groups  = var.security_groups
    subnets          = var.subnet_ids
  }

  tags = {
    Name = var.service_name
  }
}
