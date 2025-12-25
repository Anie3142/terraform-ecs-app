# terraform-ecs-app

Reusable Terraform module for deploying containerized applications on AWS ECS with Traefik routing.

## Features

- 🚀 **Traefik Integration**: Automatic routing via Docker labels
- 🔒 **Security**: Dedicated security groups per app
- 📊 **Logging**: CloudWatch Logs integration
- 🌐 **Service Discovery**: Optional Cloud Map (DNS: `<app>.nameless.local`)
- 🔐 **Secrets**: SSM Parameter Store integration
- 📦 **ECR**: Optional ECR repository creation

## Usage

```hcl
module "my_app" {
  source = "git::https://github.com/Anie3142/terraform-ecs-app.git?ref=v1.0.0"

  # Required
  app_name       = "personal-finance"
  image          = "123456789012.dkr.ecr.us-east-1.amazonaws.com/my-app:latest"
  hostname       = "app.example.com"
  container_port = 8000

  # Infrastructure references (from nameless-company-infra)
  vpc_id                     = data.terraform_remote_state.network.outputs.vpc_id
  subnet_ids                 = data.terraform_remote_state.network.outputs.private_subnet_ids
  cluster_arn                = data.terraform_remote_state.ecs.outputs.cluster_arn
  capacity_provider_name     = data.terraform_remote_state.ecs.outputs.capacity_provider_name
  task_execution_role_arn    = data.terraform_remote_state.ecs.outputs.task_execution_role_arn
  traefik_security_group_ids = [data.terraform_remote_state.traefik.outputs.security_group_id]

  # Service Discovery
  enable_service_discovery = true
  cloudmap_namespace_id    = data.terraform_remote_state.network.outputs.cloudmap_namespace_id

  # Environment variables
  environment = {
    DJANGO_SETTINGS_MODULE = "config.settings.prod"
    ALLOWED_HOSTS          = "app.example.com"
  }

  # Secrets from SSM
  secrets = {
    DATABASE_URL = "arn:aws:ssm:us-east-1:123456789012:parameter/myproject/database/connection_string"
    SECRET_KEY   = "arn:aws:ssm:us-east-1:123456789012:parameter/myproject/apps/my-app/secret_key"
  }

  # Resources
  cpu           = 256
  memory        = 512
  desired_count = 1

  tags = {
    Environment = "production"
    App         = "personal-finance"
  }
}
```

## Required Inputs

| Name | Description | Type |
|------|-------------|------|
| `app_name` | Name of the application | `string` |
| `image` | Docker image to deploy | `string` |
| `hostname` | Hostname for Traefik routing | `string` |
| `vpc_id` | VPC ID | `string` |
| `subnet_ids` | Private subnet IDs | `list(string)` |
| `cluster_arn` | ECS cluster ARN | `string` |
| `capacity_provider_name` | ECS capacity provider | `string` |
| `task_execution_role_arn` | IAM role for ECS task execution | `string` |
| `traefik_security_group_ids` | Traefik security group IDs | `list(string)` |

## Optional Inputs

| Name | Description | Default |
|------|-------------|---------|
| `container_port` | Container port | `8000` |
| `path_prefix` | Path prefix for routing | `""` |
| `cpu` | CPU units | `256` |
| `memory` | Memory in MiB | `512` |
| `desired_count` | Number of tasks | `1` |
| `environment` | Environment variables | `{}` |
| `secrets` | SSM secrets | `{}` |
| `enable_service_discovery` | Enable Cloud Map | `true` |
| `create_ecr_repository` | Create ECR repo | `false` |

## Outputs

| Name | Description |
|------|-------------|
| `service_name` | ECS service name |
| `service_arn` | ECS service ARN |
| `security_group_id` | Security group ID |
| `log_group_name` | CloudWatch log group |
| `app_url` | Application URL |

## Architecture

```
Internet → Cloudflare Tunnel → Traefik → [terraform-ecs-app service] → RDS/APIs
                                  ↑
                           Docker labels auto-discovered
```

## Versioning

Use git tags for versioning:

```hcl
# Specific version (recommended for production)
source = "git::https://github.com/Anie3142/terraform-ecs-app.git?ref=v1.0.0"

# Latest from main (dev only)
source = "git::https://github.com/Anie3142/terraform-ecs-app.git"
```

## License

MIT
