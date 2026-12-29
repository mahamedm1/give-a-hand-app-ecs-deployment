module "vpc" {
  source = "./modules/vpc"

  vpc_name           = local.vpc_name
  vpc_cidr_block     = var.vpc_cidr_block
  availability_zones = var.availability_zones

  public_subnet_names  = local.public_subnet_names
  private_subnet_names = local.private_subnet_names
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  igw_name                 = local.igw_name
  nat_gateway_name         = local.nat_gateway_name
  elastic_ip_name          = local.elastic_ip_name
  default_route_table_name = local.default_route_table_name
  nat_route_table_name     = local.nat_route_table_name
}

module "security_groups" {
  source     = "./modules/security_groups"
  vpc_id     = module.vpc.vpc_id
  https_cidr = var.https_cidr

  alb_sg_name = local.alb_sg_name
  ecs_sg_name = local.ecs_sg_name
}



module "alb" {
  source = "./modules/alb"

  vpc_id = module.vpc.vpc_id

  alb_name          = local.alb_name
  alb_sg_id         = module.security_groups.alb_security_group_id
  public_subnet_ids = module.vpc.public_subnet_ids

  target_group_names = local.target_group_names

  certificate_arn = module.acm.acm_certificate_arn
  zone_id         = module.acm.zone_id
  domain_name     = var.domain_name
}

module "acm" {
  source = "./modules/acm"

  domain_name          = var.domain_name
  validation_method    = var.validation_method
  acm_certificate_name = local.certificate_name
}

module "iam" {
  source                   = "./modules/iam"
  role_name                = local.role_name
  infrastructure_role_name = local.infrastructure_role_name
}

module "ecs" {
  source = "./modules/ecs"

  ecs_cluster_name               = local.ecs_cluster_name
  task_definition_family         = local.task_definition_family
  task_definition_name           = local.task_definition_name
  task_definition_image          = "${data.aws_ecr_repository.service.repository_url}:${var.image_tag}"
  task_definition_cpu            = var.task_definition_cpu
  task_definition_memory         = var.task_definition_memory
  task_definition_container_port = var.task_definition_container_port
  execution_role_arn             = module.iam.execution_role_arn
  service_name                   = local.service_name
  service_desired_count          = var.service_desired_count
  target_group_arn               = module.alb.target_group_arns[0]
  security_groups                = [module.security_groups.ecs_security_group_id]
  subnet_ids                     = module.vpc.private_subnet_ids
  log_group_name                 = local.log_group_name
  alternate_target_group_arn     = module.alb.target_group_arns[1]
  production_listener_rule_arn   = module.alb.production_listener_rule_arn
  test_listener_rule_arn         = module.alb.test_listener_rule_arn
  infrastructure_role_arn        = module.iam.infrastructure_role_arn
  alarm_name                     = [module.monitoring.alarm_name]

  depends_on = [module.alb, module.iam]
}

module "monitoring" {
  source = "./modules/monitoring"

  alarm_name       = local.alb_5xx_alarm_name
  alb_arn_suffix   = module.alb.alb_arn_suffix
  alerts_topic_arn = data.aws_sns_topic.alerts.arn
}

output "name_servers" {
  description = "Route 53 nameservers for Cloudflare delegation"
  value       = module.acm.name_servers
}
