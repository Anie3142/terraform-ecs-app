variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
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
  description = "ARN of the ECS task execution role"
  type        = string
}

variable "traefik_security_group_ids" {
  description = "Security group IDs attached to the Traefik tasks/instances"
  type        = list(string)
}
