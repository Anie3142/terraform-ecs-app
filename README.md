# terraform-ecs-app

[![CI](https://github.com/Anie3142/terraform-ecs-app/actions/workflows/ci.yml/badge.svg)](https://github.com/Anie3142/terraform-ecs-app/actions/workflows/ci.yml)
![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.3-7B42BC)
![AWS provider](https://img.shields.io/badge/aws-%3E%3D5.0%2C%20%3C7.0-FF9900)
![License](https://img.shields.io/badge/license-MIT-blue)

Terraform module that deploys a containerised app as an ECS service on an existing EC2-backed cluster and exposes it through Traefik using Docker-label service discovery. You don't need an ALB per app.

One `module` block per app gives you a task definition, a service with circuit-breaker rollback, a least-privilege security group, CloudWatch logs, SSM-backed secrets, and optional Cloud Map DNS and ECR. Traefik picks the service up automatically from its container labels.

## Features

- **Traefik routing via Docker labels.** Host and optional `PathPrefix` rules are generated for you, and you can extend them with arbitrary middleware labels.
- **Safe deployments.** The ECS deployment circuit breaker has automatic rollback enabled, and the service uses 200% / 100% max/min healthy for zero-downtime rollouts.
- **CI/CD friendly.** `task_definition` is in `ignore_changes`, so pipelines can roll new revisions without Terraform drift.
- **Least-privilege networking.** Each app gets its own security group. The container port is reachable only from Traefik's security groups (VPC-wide access is opt-in), and tasks run in private subnets with no public IP.
- **Secrets from SSM Parameter Store** (or Secrets Manager ARNs), injected as environment variables at task start.
- **CloudWatch Logs** with configurable, validated retention.
- **Optional Cloud Map service discovery** (`<app>.<namespace>` A records) for service-to-service calls.
- **Optional ECR repository** with scan-on-push.
- **Optional container health check**.
- **Consistent tagging** across every resource (`App`, `ManagedBy`, and your own tags).

## Architecture

```mermaid
flowchart LR
    user([Client]) -->|HTTPS| edge[Edge / Cloudflare Tunnel]
    edge --> traefik[Traefik<br/>ECS provider]

    subgraph vpc[VPC - private subnets]
        traefik -->|"Host() / PathPrefix() rule<br/>container_port"| task

        subgraph module[terraform-ecs-app]
            svc[aws_ecs_service] --> task[ECS task<br/>awsvpc ENI]
            td[aws_ecs_task_definition<br/>dockerLabels: traefik.*] -.-> svc
            sg[aws_security_group<br/>ingress from Traefik SG] -.-> task
            sd[(Cloud Map service<br/>optional)] -.-> task
        end
    end

    traefik -. reads labels via ECS API .-> td
    task -->|awslogs| cw[(CloudWatch Logs)]
    ssm[(SSM Parameter Store)] -->|secrets at start| task
    ecr[(ECR<br/>optional)] -->|image pull| task
```

The module assumes a shared platform layer already provides the VPC, ECS cluster, capacity provider, task execution role, Traefik, and optionally a Cloud Map namespace. The module only creates per-app resources.

## Usage

### Minimal

```hcl
module "app" {
  source = "git::https://github.com/Anie3142/terraform-ecs-app.git?ref=v1.1.0"

  app_name       = "hello-api"
  image          = "public.ecr.aws/nginx/nginx:stable"
  hostname       = "hello.example.com"
  container_port = 80

  vpc_id                     = var.vpc_id
  subnet_ids                 = var.private_subnet_ids
  cluster_arn                = var.cluster_arn
  capacity_provider_name     = var.capacity_provider_name
  task_execution_role_arn    = var.task_execution_role_arn
  traefik_security_group_ids = var.traefik_security_group_ids

  enable_service_discovery = false
}
```

### Complete

```hcl
module "app" {
  source = "git::https://github.com/Anie3142/terraform-ecs-app.git?ref=v1.1.0"

  app_name       = "orders-api"
  image          = "123456789012.dkr.ecr.us-east-1.amazonaws.com/orders-api:1.4.2"
  hostname       = "api.example.com"
  path_prefix    = "/orders"
  container_port = 8000
  aws_region     = "us-east-1"

  # Platform references (typically from terraform_remote_state)
  vpc_id                     = data.terraform_remote_state.network.outputs.vpc_id
  vpc_cidr                   = data.terraform_remote_state.network.outputs.vpc_cidr
  subnet_ids                 = data.terraform_remote_state.network.outputs.private_subnet_ids
  cluster_arn                = data.terraform_remote_state.ecs.outputs.cluster_arn
  capacity_provider_name     = data.terraform_remote_state.ecs.outputs.capacity_provider_name
  task_execution_role_arn    = data.terraform_remote_state.ecs.outputs.task_execution_role_arn
  task_role_arn              = aws_iam_role.orders_api.arn
  traefik_security_group_ids = [data.terraform_remote_state.traefik.outputs.security_group_id]
  allow_vpc_access           = true

  enable_service_discovery         = true
  cloudmap_namespace_id            = data.terraform_remote_state.network.outputs.service_discovery_namespace_id
  service_discovery_namespace_name = "internal.local"

  create_ecr_repository = true

  cpu           = 512
  memory        = 1024
  desired_count = 2

  environment = {
    APP_ENV       = "production"
    ALLOWED_HOSTS = "api.example.com"
  }

  secrets = {
    DATABASE_URL = "arn:aws:ssm:us-east-1:123456789012:parameter/apps/orders-api/database_url"
    SECRET_KEY   = "arn:aws:ssm:us-east-1:123456789012:parameter/apps/orders-api/secret_key"
  }

  health_check_command = ["CMD-SHELL", "curl -f http://localhost:8000/health || exit 1"]

  additional_traefik_labels = {
    "traefik.http.middlewares.orders-strip.stripprefix.prefixes" = "/orders"
    "traefik.http.routers.orders-api.middlewares"                = "orders-strip"
  }

  log_retention_days = 14

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
```

You can run both versions from [`examples/basic`](examples/basic) and [`examples/complete`](examples/complete).

## Traefik routing

The task definition carries these Docker labels. Traefik's [ECS provider](https://doc.traefik.io/traefik/providers/ecs/) reads them from the ECS API, so you don't need any Traefik config changes per app:

| Label | Value |
|-------|-------|
| `traefik.enable` | `true` |
| `traefik.http.routers.<app_name>.rule` | ``Host(`<hostname>`)``, or ``Host(`<hostname>`) && PathPrefix(`<path_prefix>`)`` when `path_prefix` is set |
| `traefik.http.routers.<app_name>.entrypoints` | `web` |
| `traefik.http.services.<app_name>.loadbalancer.server.port` | `<container_port>` |

Notes:

- The router and service are named after `app_name`, so `app_name` must be unique across apps behind the same Traefik.
- The entrypoint is `web` (plain HTTP inside the VPC). TLS is expected to terminate at the edge, for example a Cloudflare Tunnel or a load balancer in front of Traefik. You can override this with `additional_traefik_labels`, for example by setting `traefik.http.routers.<app_name>.entrypoints = "websecure"`.
- `additional_traefik_labels` is merged last, so it can add middlewares (strip-prefix, auth, rate limiting) or override any default label.
- The `awsvpc` network mode gives each task its own ENI, and Traefik routes straight to the task IP on `container_port`. The module's security group allows that port only from `traefik_security_group_ids`.

## IAM

The module creates no IAM roles. You pass in:

- **`task_execution_role_arn`** (required). The ECS agent uses this role to pull the image and write logs. It needs `AmazonECSTaskExecutionRolePolicy`. If you use `secrets`, it also needs `ssm:GetParameters` (plus `kms:Decrypt` for SecureString parameters with a customer-managed key) on those parameter ARNs, or `secretsmanager:GetSecretValue` for Secrets Manager ARNs.
- **`task_role_arn`** (optional). The application assumes this role at runtime for calls to S3, SQS and so on. Keep it scoped to the app.

Keeping IAM outside the module lets the platform team own the shared execution role, and lets each app own a narrowly scoped task role.

## Logging

- The module creates the log group `/ecs/<app_name>` with retention set by `log_retention_days` (default 30, validated against the values CloudWatch accepts).
- The container uses the `awslogs` driver with stream prefix `ecs`, so streams are named `ecs/<app_name>/<task-id>`.
- To tail logs: `aws logs tail /ecs/<app_name> --follow`.

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.3.0 |
| aws | >= 5.0, < 7.0 |

## Providers

| Name | Version |
|------|---------|
| aws | >= 5.0, < 7.0 |

## Resources

| Name | Type |
|------|------|
| [aws_cloudwatch_log_group.app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_ecr_repository.app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_repository) | resource (optional) |
| [aws_ecs_service.app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service) | resource |
| [aws_ecs_task_definition.app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition) | resource |
| [aws_security_group.app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_service_discovery_service.app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/service_discovery_service) | resource (optional) |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| app_name | Name of the application (used for naming resources). Lowercase alphanumerics and hyphens, max 63 chars. | `string` | n/a | yes |
| capacity_provider_name | ECS capacity provider name | `string` | n/a | yes |
| cluster_arn | ECS cluster ARN | `string` | n/a | yes |
| hostname | Hostname for Traefik routing (e.g., api.example.com) | `string` | n/a | yes |
| image | Docker image to deploy | `string` | n/a | yes |
| subnet_ids | List of private subnet IDs for ECS tasks | `list(string)` | n/a | yes |
| task_execution_role_arn | IAM role ARN for ECS task execution | `string` | n/a | yes |
| traefik_security_group_ids | Security group IDs of Traefik (for ingress rules) | `list(string)` | n/a | yes |
| vpc_id | VPC ID where the app will be deployed | `string` | n/a | yes |
| additional_traefik_labels | Additional Traefik docker labels (merged last, can override defaults) | `map(string)` | `{}` | no |
| allow_vpc_access | Allow inbound traffic from the entire VPC CIDR | `bool` | `false` | no |
| aws_region | AWS region (used by the awslogs driver) | `string` | `"us-east-1"` | no |
| cloudmap_namespace_id | Cloud Map namespace ID (required if enable_service_discovery = true) | `string` | `""` | no |
| container_port | Container port the app listens on | `number` | `8000` | no |
| cpu | CPU units for the task (256 = 0.25 vCPU) | `number` | `256` | no |
| create_ecr_repository | Create an ECR repository for this app | `bool` | `false` | no |
| desired_count | Number of task instances to run | `number` | `1` | no |
| enable_service_discovery | Enable Cloud Map service discovery | `bool` | `true` | no |
| environment | Environment variables for the container | `map(string)` | `{}` | no |
| health_check_command | Container health check command | `list(string)` | `null` | no |
| health_check_interval | Health check interval in seconds | `number` | `30` | no |
| health_check_retries | Number of health check retries | `number` | `3` | no |
| health_check_start_period | Grace period in seconds before failed health checks count towards retries | `number` | `60` | no |
| health_check_timeout | Health check timeout in seconds | `number` | `5` | no |
| log_retention_days | CloudWatch log retention in days (must be a CloudWatch-supported value) | `number` | `30` | no |
| memory | Memory in MiB for the task | `number` | `512` | no |
| path_prefix | Path prefix for Traefik routing (e.g., /api). Empty string for host-only routing. | `string` | `""` | no |
| secrets | Secrets from SSM Parameter Store (key = env var name, value = parameter ARN) | `map(string)` | `{}` | no |
| service_discovery_namespace_name | DNS name of the Cloud Map namespace. Only used to build the `service_discovery_name` output. | `string` | `null` | no |
| tags | Tags to apply to all resources | `map(string)` | `{}` | no |
| task_role_arn | IAM role ARN for the ECS task (app permissions) | `string` | `null` | no |
| vpc_cidr | VPC CIDR block (used when allow_vpc_access = true) | `string` | `"10.0.0.0/16"` | no |

## Outputs

| Name | Description |
|------|-------------|
| app_url | Application URL via Traefik (`https://<hostname><path_prefix>`) |
| ecr_repository_url | ECR repository URL (if created) |
| log_group_name | CloudWatch log group name |
| security_group_id | Security group ID for the app |
| service_arn | ECS service ARN |
| service_discovery_arn | Cloud Map service discovery ARN (if enabled) |
| service_discovery_name | Cloud Map DNS name `<app_name>.<namespace>` (null unless service discovery is enabled and `service_discovery_namespace_name` is set) |
| service_name | ECS service name |
| task_definition_arn | ECS task definition ARN |
| task_definition_family | ECS task definition family |

## Design notes and limitations

- **EC2 launch type only.** `requires_compatibilities = ["EC2"]`, and the service uses the capacity provider you pass in. To run on Fargate you would need to change both.
- **`ignore_changes = [task_definition]`.** After the first apply, CI/CD owns the running revision (for example with `aws ecs update-service` or `ecs deploy`). Terraform still creates new task definition revisions, but it won't force the service onto them.
- **Single container per task.** If you need a sidecar, extend `container_definitions`.

## Development

```bash
terraform fmt -recursive
terraform init -backend=false && terraform validate
tflint --init && tflint --recursive
```

CI runs these checks plus Checkov on every push and pull request (see [`.github/workflows/ci.yml`](.github/workflows/ci.yml)).

## Versioning

Releases are git tags that follow [SemVer](https://semver.org/). Pin a tag in production:

```hcl
source = "git::https://github.com/Anie3142/terraform-ecs-app.git?ref=v1.1.0"
```

See [CHANGELOG.md](CHANGELOG.md).

## License

MIT. See [LICENSE](LICENSE).
