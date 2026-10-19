# Minimal usage: host-based Traefik routing, no service discovery.

provider "aws" {
  region = var.aws_region
}

module "app" {
  source = "../../"

  app_name = "hello-api"
  image    = "public.ecr.aws/nginx/nginx:stable"
  hostname = "hello.example.com"

  container_port = 80
  aws_region     = var.aws_region

  vpc_id                     = var.vpc_id
  subnet_ids                 = var.private_subnet_ids
  cluster_arn                = var.cluster_arn
  capacity_provider_name     = var.capacity_provider_name
  task_execution_role_arn    = var.task_execution_role_arn
  traefik_security_group_ids = var.traefik_security_group_ids

  enable_service_discovery = false
}
