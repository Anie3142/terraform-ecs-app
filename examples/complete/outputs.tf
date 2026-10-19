output "service_name" {
  description = "ECS service name"
  value       = module.app.service_name
}

output "app_url" {
  description = "Public URL routed by Traefik"
  value       = module.app.app_url
}

output "service_discovery_name" {
  description = "Internal Cloud Map DNS name"
  value       = module.app.service_discovery_name
}

output "ecr_repository_url" {
  description = "ECR repository to push images to"
  value       = module.app.ecr_repository_url
}

output "log_group_name" {
  description = "CloudWatch log group for the container"
  value       = module.app.log_group_name
}
