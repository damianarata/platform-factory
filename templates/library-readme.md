# platform-workflows

Reusable GitHub Actions workflows consumed by every repository created by platform-factory.

This repository is managed by platform-factory. Changes made here directly are overwritten on the next apply; change `templates/library/` in the factory instead.

## Versioning

Repositories reference this library through the `workflows_ref` setting of the factory. Pin it to a tag (for example `v1`) once the library is stable, and move the tag forward after a release.

## Workflows

| Workflow | Kind | Purpose |
| --- | --- | --- |
| `build-java.yml` | build | Gradle or Maven build, tests and JaCoCo; packages an image, zip or jar |
| `build-dotnet.yml` | build | `dotnet test` and `dotnet publish`; packages an image or zip |
| `build-node.yml` | build | npm install, lint, test and build; optionally packages an image |
| `build-python.yml` | build | uv, ruff and pytest; packages a Lambda zip or image |
| `build-go.yml` | build | vet, race tests and a static binary; packages an image |
| `build-image.yml` | build | Hadolint and a Docker build from a Dockerfile |
| `tofu-plan.yml` | infra | OpenTofu plan for one environment, commented on the pull request |
| `tofu-apply.yml` | infra | OpenTofu apply for one environment behind its GitHub environment |
| `deploy-ecs.yml` | deploy | Pushes the image to ECR and rolls the ECS service |
| `deploy-lambda.yml` | deploy | Updates the function code, publishes a version and moves an alias |
| `deploy-spa.yml` | deploy | Builds with the environment `VITE_*` variables and syncs to S3 + CloudFront |
| `publish-image.yml` | deploy | Pushes the image to the environment ECR repository |
| `publish-maven.yml` | publish | Publishes a Java library to GitHub Packages on a version tag |
| `security-scan.yml` | quality | Trivy filesystem scan and gitleaks |

## Environment variables

The factory writes these variables to every GitHub environment: `AWS_ROLE_ARN`, `AWS_REGION`, `AWS_ACCOUNT_ID`, `TF_STATE_BUCKET`, `TF_STATE_KEY` and, for container archetypes, `ECR_REPOSITORY`. Deploy workflows read their targets from optional variables (`ECS_CLUSTER`, `ECS_SERVICE`, `LAMBDA_FUNCTION_NAME`, `SPA_BUCKET`, `CLOUDFRONT_DISTRIBUTION_ID`) and skip the deployment with a notice while they are unset.
