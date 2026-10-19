# Changelog

All notable changes to this module are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/).

## [1.1.0] - 2026-10-19

### Added
- `versions.tf` pinning Terraform `>= 1.3.0` and AWS provider `>= 5.0, < 7.0`
  (validated against 5.100 and 6.x).
- `service_discovery_namespace_name` input, used to build the
  `service_discovery_name` output.
- Input validation for `app_name` and `log_retention_days`.
- `examples/basic` and `examples/complete`.
- GitHub Actions CI: `terraform fmt`, `terraform validate` (root and examples),
  TFLint, and Checkov (soft-fail).
- `.tflint.hcl`, `.gitignore`, `LICENSE`, and this changelog.
- Registry-style README with an architecture diagram, input/output tables,
  and notes on Traefik routing, IAM, and logging.

### Changed
- `service_discovery_name` no longer hardcodes a namespace. It now returns
  `<app_name>.<service_discovery_namespace_name>`, or `null` when the
  namespace name isn't set.

### Removed
- Deprecated `failure_threshold` from the Cloud Map
  `health_check_custom_config` (AWS always uses 1).

## [1.0.0] - 2025-12-25

### Added
- Initial release: ECS service and task definition (EC2 capacity provider,
  awsvpc), Traefik routing via Docker labels, per-app security group,
  CloudWatch log group, SSM secrets, optional Cloud Map service discovery,
  optional ECR repository, optional container health check, and deployment
  circuit breaker with rollback.

[1.1.0]: https://github.com/Anie3142/terraform-ecs-app/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/Anie3142/terraform-ecs-app/releases/tag/v1.0.0
