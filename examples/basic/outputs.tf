output "service_name" {
  description = "ECS service name"
  value       = module.app.service_name
}

output "app_url" {
  description = "Public URL routed by Traefik"
  value       = module.app.app_url
}
