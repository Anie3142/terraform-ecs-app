# =============================================================================
# terraform-ecs-app - Reusable ECS App Deployment Module
# =============================================================================
# This module deploys a containerized application to ECS with:
# - Traefik routing via Docker labels
# - Cloud Map service discovery
# - CloudWatch logging
# - Security group configuration
# - SSM secrets integration
# =============================================================================

# -----------------------------------------------------------------------------
# CloudWatch Log Group
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${var.app_name}"
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name      = "${var.app_name}-logs"
    App       = var.app_name
    ManagedBy = "terraform-ecs-app"
  })
}

# -----------------------------------------------------------------------------
# Security Group for App Tasks
# -----------------------------------------------------------------------------
resource "aws_security_group" "app" {
  name        = "${var.app_name}-sg"
  description = "Security group for ${var.app_name} ECS tasks"
  vpc_id      = var.vpc_id

  # Allow inbound from Traefik
  ingress {
    description     = "Allow from Traefik"
    from_port       = var.container_port
    to_port         = var.container_port
    protocol        = "tcp"
    security_groups = var.traefik_security_group_ids
  }

  # Allow inbound from VPC CIDR (for internal access)
  dynamic "ingress" {
    for_each = var.allow_vpc_access ? [1] : []
    content {
      description = "Allow from VPC"
      from_port   = var.container_port
      to_port     = var.container_port
      protocol    = "tcp"
      cidr_blocks = [var.vpc_cidr]
    }
  }

  # Outbound - allow all (needed for NAT, external APIs, etc.)
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name      = "${var.app_name}-sg"
    App       = var.app_name
    ManagedBy = "terraform-ecs-app"
  })
}

# -----------------------------------------------------------------------------
# Cloud Map Service Discovery (optional)
# Registers <app_name>.<namespace> (A records) in a private DNS namespace
# -----------------------------------------------------------------------------
resource "aws_service_discovery_service" "app" {
  count = var.enable_service_discovery ? 1 : 0

  name = var.app_name

  dns_config {
    namespace_id   = var.cloudmap_namespace_id
    routing_policy = "MULTIVALUE"

    dns_records {
      ttl  = 60
      type = "A"
    }
  }

  # Let ECS report task health to Cloud Map (failure_threshold is fixed at 1 by AWS)
  health_check_custom_config {}

  tags = merge(var.tags, {
    Name      = "${var.app_name}-discovery"
    App       = var.app_name
    ManagedBy = "terraform-ecs-app"
  })
}

# -----------------------------------------------------------------------------
# ECR Repository (optional - create if needed)
# -----------------------------------------------------------------------------
resource "aws_ecr_repository" "app" {
  count = var.create_ecr_repository ? 1 : 0

  name                 = var.app_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.tags, {
    Name      = "${var.app_name}-ecr"
    App       = var.app_name
    ManagedBy = "terraform-ecs-app"
  })
}

# -----------------------------------------------------------------------------
# ECS Task Definition with Traefik Labels
# -----------------------------------------------------------------------------
resource "aws_ecs_task_definition" "app" {
  family                   = var.app_name
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  execution_role_arn       = var.task_execution_role_arn
  task_role_arn            = var.task_role_arn

  cpu    = var.cpu
  memory = var.memory

  container_definitions = jsonencode([
    {
      name      = var.app_name
      image     = var.image
      essential = true

      portMappings = [
        {
          containerPort = var.container_port
          hostPort      = var.container_port
          protocol      = "tcp"
        }
      ]

      environment = [
        for key, value in var.environment : {
          name  = key
          value = value
        }
      ]

      secrets = [
        for key, ssm_path in var.secrets : {
          name      = key
          valueFrom = ssm_path
        }
      ]

      # Traefik labels for dynamic routing
      dockerLabels = merge(
        {
          "traefik.enable"                                                 = "true"
          "traefik.http.routers.${var.app_name}.rule"                      = var.path_prefix != "" ? "Host(`${var.hostname}`) && PathPrefix(`${var.path_prefix}`)" : "Host(`${var.hostname}`)"
          "traefik.http.routers.${var.app_name}.entrypoints"               = "web"
          "traefik.http.services.${var.app_name}.loadbalancer.server.port" = tostring(var.container_port)
        },
        var.additional_traefik_labels
      )

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.app.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = var.health_check_command != null ? {
        command     = var.health_check_command
        interval    = var.health_check_interval
        timeout     = var.health_check_timeout
        retries     = var.health_check_retries
        startPeriod = var.health_check_start_period
      } : null
    }
  ])

  tags = merge(var.tags, {
    Name      = "${var.app_name}-task"
    App       = var.app_name
    ManagedBy = "terraform-ecs-app"
  })
}

# -----------------------------------------------------------------------------
# ECS Service
# -----------------------------------------------------------------------------
resource "aws_ecs_service" "app" {
  name            = var.app_name
  cluster         = var.cluster_arn
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = var.desired_count

  capacity_provider_strategy {
    capacity_provider = var.capacity_provider_name
    weight            = 1
    base              = var.desired_count
  }

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.app.id]
    assign_public_ip = false
  }

  # Service Discovery (if enabled)
  dynamic "service_registries" {
    for_each = var.enable_service_discovery ? [1] : []
    content {
      registry_arn = aws_service_discovery_service.app[0].arn
    }
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 100

  tags = merge(var.tags, {
    Name      = "${var.app_name}-service"
    App       = var.app_name
    ManagedBy = "terraform-ecs-app"
  })

  lifecycle {
    ignore_changes = [task_definition] # Allow external updates (CI/CD)
  }
}
