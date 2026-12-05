# Delivery

## Generated workflows

| File | Trigger | Jobs |
| --- | --- | --- |
| `pull-request.yml` | Pull requests to the default branch | `security`, `build`, `plan` (one per environment) |
| `release.yml` | Merge to the default branch (`trunk`) or `v*` tag (`tag-release`), and manual dispatch | `build`, `publish`, then `infra-<env>` and `deploy-<env>` per environment |

The release graph is computed by the factory:

```mermaid
flowchart LR
  B[build] --> I1[infra-dev] --> D1[deploy-dev]
  D1 --> I2[infra-uat] --> D2[deploy-uat]
  D2 --> I3[infra-prd] --> D3[deploy-prd]
  B --> D1
  B --> D2
  B --> D3
```

Each `infra-*` and `deploy-*` job runs inside the GitHub environment of the same name, so reviewers, wait timers and deployment policies from the environment profile apply before it starts. The same build artifact is promoted through every environment; nothing is rebuilt, except single-page apps, which are built per environment with that environment's `VITE_*` variables.

## Promotion strategies

| Strategy | Release trigger | Environment deployment policy |
| --- | --- | --- |
| `trunk` | Push to the default branch | Default branch only |
| `tag-release` | Push of a `v*` tag | `v*` tags only; tags are protected by a ruleset |

## Variables written by the factory

| Scope | Variable | Value |
| --- | --- | --- |
| Environment | `AWS_ROLE_ARN` | `gh-<repo>-<env>` role |
| Environment | `AWS_REGION` | Settings region |
| Environment | `AWS_ACCOUNT_ID` | Environment account |
| Environment | `TF_STATE_BUCKET` | Environment state bucket |
| Environment | `TF_STATE_KEY` | `<repo>/<env>.tfstate` |
| Environment | `ECR_REPOSITORY` | Repository name, container archetypes only |
| Repository | `PLAN_TARGETS` | JSON map of environment to plan role, region, bucket and key, used by pull request plans |

Variables declared in `repos.<name>.variables` and `repos.<name>.environment_variables` are added next to them.

## Deployment targets

The factory creates the pipeline and the permissions, not the runtime resources. Teams create their cluster, service, function, bucket or distribution in `infrastructure/` and point the deploy step at it with environment variables:

| Workflow | Variables | When unset |
| --- | --- | --- |
| `deploy-ecs` | `ECS_CLUSTER`, `ECS_SERVICE` | Pushes the image and skips the rollout |
| `deploy-lambda` | `LAMBDA_FUNCTION_NAME` | Skips the deployment |
| `deploy-spa` | `SPA_BUCKET`, optional `CLOUDFRONT_DISTRIBUTION_ID`, any `VITE_*` | Skips the deployment |

Skipped steps leave a notice on the run, so a new repository's first release is green before its runtime exists.

## Library versioning

Generated workflows call `<owner>/<workflows_repository>/.github/workflows/<name>.yml@<workflows_ref>`. Start with `main` while the library evolves, then tag the library repository (`v1`, `v1.2.0`) and set `workflows_ref = "v1"`. Moving `v1` forward ships a library change to every repository at once; a breaking change gets `v2` and a factory change to roll it out.

Third-party actions in the library are referenced by major version for readability. Pin them to commit SHAs in an instance that requires it.
