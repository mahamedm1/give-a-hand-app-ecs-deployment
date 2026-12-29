locals {
  vpc_name                 = "${var.project_name}-vpc"
  igw_name                 = "${var.project_name}-internet-gateway"
  nat_gateway_name         = "${var.project_name}-nat-gateway"
  elastic_ip_name          = "${var.project_name}-elastic-ip"
  default_route_table_name = "${var.project_name}-route-table"
  nat_route_table_name     = "${var.project_name}-route-table"
  role_name                = "${var.project_name}-execution-role"
  infrastructure_role_name = "${var.project_name}-ecs-infrastructure-role"
  alb_sg_name              = "${var.project_name}-alb-sg"
  ecs_sg_name              = "${var.project_name}-ecs-sg"
  ecr_name                 = "${var.project_name}-ecr-repo"
  alb_name                 = "${var.project_name}-ecs-alb"
  certificate_name         = "${var.project_name}-acm-certificate"
  ecs_cluster_name         = "${var.project_name}-cluster"
  task_definition_family   = "${var.project_name}-task"
  task_definition_name     = "${var.project_name}-container"
  service_name             = "${var.project_name}-service"
  log_group_name           = "/ecs/${var.project_name}"
  alb_5xx_alarm_name       = "${var.project_name}-alb-5xx"
  alerts_topic_name        = "${var.project_name}-alerts"



  public_subnet_names = [
    for az in var.availability_zones : "${var.project_name}-public-subnet-${az}"
  ]

  private_subnet_names = [
    for az in var.availability_zones : "${var.project_name}-private-subnet-${az}"
  ]

  target_group_names = [
    for tg in var.target_group_names : "${var.project_name}-target-group-${tg}"
  ]

}
