variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "image_tag" {
  description = "Container image tag to deploy"
  type        = string
  default     = "latest"
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block (used for the optional VPC-wide ingress rule)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for the ECS tasks"
  type        = list(string)
}

variable "cluster_arn" {
  description = "ARN of an existing ECS cluster (EC2 capacity)"
  type        = string
}

variable "capacity_provider_name" {
  description = "Name of the cluster's EC2 capacity provider"
  type        = string
}

variable "task_execution_role_arn" {
  description = "ARN of the ECS task execution role (needs ssm:GetParameters for the secrets)"
  type        = string
}

variable "task_role_arn" {
  description = "ARN of the IAM role the application assumes at runtime"
  type        = string
  default     = null
}

variable "traefik_security_group_ids" {
  description = "Security group IDs attached to the Traefik tasks/instances"
  type        = list(string)
}

variable "cloudmap_namespace_id" {
  description = "ID of an existing Cloud Map private DNS namespace"
  type        = string
}
