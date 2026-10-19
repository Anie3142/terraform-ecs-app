# =============================================================================
# terraform-ecs-app - Module Outputs
# =============================================================================

output "service_name" {
  description = "ECS service name"
  value       = aws_ecs_service.app.name
}

output "service_arn" {
  description = "ECS service ARN"
  value       = aws_ecs_service.app.id
}

output "task_definition_arn" {
  description = "ECS task definition ARN"
  value       = aws_ecs_task_definition.app.arn
}

output "task_definition_family" {
  description = "ECS task definition family"
  value       = aws_ecs_task_definition.app.family
}

output "security_group_id" {
  description = "Security group ID for the app"
  value       = aws_security_group.app.id
}

output "log_group_name" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.app.name
}

output "service_discovery_arn" {
  description = "Cloud Map service discovery ARN (if enabled)"
  value       = var.enable_service_discovery ? aws_service_discovery_service.app[0].arn : null
}

output "service_discovery_name" {
  description = "Cloud Map DNS name, e.g. <app_name>.<namespace> (null unless service discovery is enabled and service_discovery_namespace_name is set)"
  value       = var.enable_service_discovery && var.service_discovery_namespace_name != null ? "${var.app_name}.${var.service_discovery_namespace_name}" : null
}

output "ecr_repository_url" {
  description = "ECR repository URL (if created)"
  value       = var.create_ecr_repository ? aws_ecr_repository.app[0].repository_url : null
}

output "app_url" {
  description = "Application URL via Traefik (https://<hostname><path_prefix>)"
  value       = "https://${var.hostname}${var.path_prefix}"
}
