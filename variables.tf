# =============================================================================
# terraform-ecs-app - Module Variables
# =============================================================================

# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------
variable "app_name" {
  description = "Name of the application (used for naming resources). Lowercase alphanumerics and hyphens, max 63 chars."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,62}$", var.app_name))
    error_message = "app_name must be lowercase alphanumeric/hyphens, start with a letter or digit, max 63 chars."
  }
}

variable "image" {
  description = "Docker image to deploy (e.g., 123456789012.dkr.ecr.us-east-1.amazonaws.com/myapp:v1)"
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
  description = "AWS region (used by the awslogs driver)"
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
  description = "Secrets from SSM Parameter Store (key = env var name, value = parameter ARN)"
  type        = map(string)
  default     = {}
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days (must be a CloudWatch-supported value)"
  type        = number
  default     = 30

  validation {
    condition     = contains([0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days must be a value supported by CloudWatch Logs (0 = never expire)."
  }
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

variable "service_discovery_namespace_name" {
  description = "DNS name of the Cloud Map namespace (e.g., internal.local). Only used to build the service_discovery_name output."
  type        = string
  default     = null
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
  description = "VPC CIDR block (used when allow_vpc_access = true)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "allow_vpc_access" {
  description = "Allow inbound traffic from the entire VPC CIDR"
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
  description = "Grace period in seconds before failed health checks count towards retries"
  type        = number
  default     = 60
}

# -----------------------------------------------------------------------------
# Traefik Labels
# -----------------------------------------------------------------------------
variable "additional_traefik_labels" {
  description = "Additional Traefik docker labels (merged last, can override defaults)"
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
