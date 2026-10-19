# Full usage: path-prefix routing, Cloud Map, ECR, SSM secrets, task role,
# container health check, extra Traefik middleware labels, and tags.

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}

locals {
  app_name   = "orders-api"
  ssm_prefix = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/apps/${local.app_name}"
}

module "app" {
  source = "../../"

  app_name       = local.app_name
  image          = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com/${local.app_name}:${var.image_tag}"
  hostname       = "api.example.com"
  path_prefix    = "/orders"
  container_port = 8000
  aws_region     = var.aws_region

  # Platform references (typically from terraform_remote_state)
  vpc_id                     = var.vpc_id
  vpc_cidr                   = var.vpc_cidr
  subnet_ids                 = var.private_subnet_ids
  cluster_arn                = var.cluster_arn
  capacity_provider_name     = var.capacity_provider_name
  task_execution_role_arn    = var.task_execution_role_arn
  task_role_arn              = var.task_role_arn
  traefik_security_group_ids = var.traefik_security_group_ids
  allow_vpc_access           = true

  # Service discovery: orders-api.internal.local
  enable_service_discovery         = true
  cloudmap_namespace_id            = var.cloudmap_namespace_id
  service_discovery_namespace_name = "internal.local"

  create_ecr_repository = true

  cpu           = 512
  memory        = 1024
  desired_count = 2

  environment = {
    APP_ENV       = "production"
    ALLOWED_HOSTS = "api.example.com"
  }

  secrets = {
    DATABASE_URL = "${local.ssm_prefix}/database_url"
    SECRET_KEY   = "${local.ssm_prefix}/secret_key"
  }

  health_check_command      = ["CMD-SHELL", "curl -f http://localhost:8000/health || exit 1"]
  health_check_start_period = 30

  # Strip /orders before forwarding to the container
  additional_traefik_labels = {
    "traefik.http.middlewares.orders-strip.stripprefix.prefixes" = "/orders"
    "traefik.http.routers.orders-api.middlewares"                = "orders-strip"
  }

  log_retention_days = 14

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
