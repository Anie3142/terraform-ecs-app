# =============================================================================
# terraform-ecs-app - Module Variables
# =============================================================================

# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------
variable "app_name" {
  description = "Name of the application (used for naming resources)"
  type        = string
}

variable "image" {
  description = "Docker image to deploy (e.g., 123456789.dkr.ecr.us-east-1.amazonaws.com/myapp:v1)"
  type        = string
}

variable "hostname" {
  description = "Hostname for Traefik routing (e.g., api.example.com)"
  type        = string
}

variable "container_port" {
  description = "Container port the app listens on"
  type        = number
  default     = 8000
}

variable "vpc_id" {
  description = "VPC ID where the app will be deployed"
  type        = string
}

variable "subnet_ids" {
  description = "List of private subnet IDs for ECS tasks"
  type        = list(string)
}

variable "cluster_arn" {
  description = "ECS cluster ARN"
  type        = string
}

variable "capacity_provider_name" {
  description = "ECS capacity provider name"
  type        = string
}

variable "task_execution_role_arn" {
  description = "IAM role ARN for ECS task execution"
  type        = string
}

variable "traefik_security_group_ids" {
  description = "Security group IDs of Traefik (for ingress rules)"
  type        = list(string)
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------
variable "task_role_arn" {
  description = "IAM role ARN for the ECS task (app permissions)"
  type        = string
  default     = null
}

variable "path_prefix" {
  description = "Path prefix for Traefik routing (e.g., /api). Empty string for host-only routing."
  type        = string
  default     = ""
}

variable "cpu" {
  description = "CPU units for the task (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory in MiB for the task"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Number of task instances to run"
  type        = number
  default     = 1
}

variable "environment" {
  description = "Environment variables for the container"
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Secrets from SSM Parameter Store (key = env var name, value = SSM path)"
  type        = map(string)
  default     = {}
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 30
}

# -----------------------------------------------------------------------------
# Service Discovery (Cloud Map)
# -----------------------------------------------------------------------------
variable "enable_service_discovery" {
  description = "Enable Cloud Map service discovery"
  type        = bool
  default     = true
}

variable "cloudmap_namespace_id" {
  description = "Cloud Map namespace ID (required if enable_service_discovery = true)"
  type        = string
  default     = ""
}

# -----------------------------------------------------------------------------
# ECR Repository
# -----------------------------------------------------------------------------
variable "create_ecr_repository" {
  description = "Create an ECR repository for this app"
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# Networking
# -----------------------------------------------------------------------------
variable "vpc_cidr" {
  description = "VPC CIDR block (for internal access rules)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "allow_vpc_access" {
  description = "Allow inbound traffic from entire VPC"
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# Health Check
# -----------------------------------------------------------------------------
variable "health_check_command" {
  description = "Container health check command (e.g., [\"CMD-SHELL\", \"curl -f http://localhost:8000/health || exit 1\"])"
  type        = list(string)
  default     = null
}

variable "health_check_interval" {
  description = "Health check interval in seconds"
  type        = number
  default     = 30
}

variable "health_check_timeout" {
  description = "Health check timeout in seconds"
  type        = number
  default     = 5
}

variable "health_check_retries" {
  description = "Number of health check retries"
  type        = number
  default     = 3
}

variable "health_check_start_period" {
  description = "Grace period before health checks start"
  type        = number
  default     = 60
}

# -----------------------------------------------------------------------------
# Traefik Labels
# -----------------------------------------------------------------------------
variable "additional_traefik_labels" {
  description = "Additional Traefik docker labels"
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# Tags
# -----------------------------------------------------------------------------
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
