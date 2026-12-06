# platform-factory

A template for a GitHub-native platform control plane. One `terraform.tfvars` per project declares teams, repositories and AWS accounts; OpenTofu, run by GitHub Actions, turns it into GitHub teams, repositories, rulesets, environments, AWS deployment roles and ready-to-run CI/CD pipelines.

This repository holds the idea and the engine only. Create one instance per organization or platform from it and keep that instance's configuration (`config/factory.tfvars`, `projects/*`) in the instance.

```mermaid
flowchart LR
  T[projects/&lt;name&gt;/terraform.tfvars] --> P[pull request: plan + policies]
  P --> M{merge}
  M --> A[apply behind the factory environment]
  A --> G[GitHub: teams, repositories, rulesets, environments, variables]
  A --> W[AWS per environment: OIDC roles, ECR repositories]
  A --> F[repository files: workflows, CODEOWNERS, scaffold]
  F --> R[first push runs the repository's own release pipeline]
```

## How it works

| Piece | What it does |
| --- | --- |
| `projects/<name>/terraform.tfvars` | The only file teams edit. Declares the project, its teams, repositories and AWS accounts. |
| `project/` | OpenTofu root applied once per project, each with its own state. Validates the contract and fans out into modules. |
| `platform/` | OpenTofu root applied once per organization: custom properties, the default branch ruleset and the `platform-workflows` repository. |
| `archetypes/<name>/` | A manifest (`archetype.json`) plus the files seeded into new repositories. Adding a file to `scaffold/` needs no HCL. |
| `templates/stubs/` | Thin workflows rendered into each repository. They call the shared library. |
| `templates/library/` | Reusable workflows published to `platform-workflows`: build, infrastructure, deploy, publish and security. |
| `bootstrap/aws-account/` | Run once per AWS account: GitHub OIDC provider, state bucket, factory plan and apply roles. |
| `.github/workflows/` | The factory's own pipeline: `validate`, `plan` on pull requests, `apply` on merge, scheduled `drift`. |

## Where it fits

platform-factory takes AWS accounts as input. Three sibling templates cover the rest, in this order:

1. [aws-account-factory-template](https://github.com/damianarata/aws-account-factory-template) creates the accounts (Control Tower, AFT, OUs, SCPs, IAM Identity Center).
2. [aws-network-hub-template](https://github.com/damianarata/aws-network-hub-template) builds the network hub in the Network account; workload VPCs attach with its `modules/spoke-vpc`.
3. `bootstrap/aws-account` of this repository runs in each workload account, then projects create teams, repositories and pipelines.
4. [terraform-modules-monorepo-template](https://github.com/damianarata/terraform-modules-monorepo-template) holds versioned modules that the teams' `infrastructure/` roots consume.

```mermaid
flowchart LR
  AF[account factory] --> NH[network hub]
  AF -->|account IDs| PF[platform-factory]
  NH -->|Transit Gateway, IPAM| SP[spoke VPCs in infrastructure/]
  PF --> SP
  MM[modules monorepo] -->|pinned module tags| SP
```

See [Working with the sibling templates](docs/ecosystem.md).

## Archetypes

| Archetype | Build | Artifact | Deploy |
| --- | --- | --- | --- |
| `java-service` | Temurin 21, Gradle or Maven, JaCoCo | Container image | ECS Fargate |
| `java-lambda` | Temurin 21, Gradle or Maven | Zip | Lambda version + alias |
| `java-library` | Gradle or Maven | Maven package | GitHub Packages on `v*` tags |
| `dotnet-service` | .NET 8, xUnit, coverlet | Container image | ECS Fargate |
| `dotnet-lambda` | .NET 8, xUnit | Zip | Lambda version + alias |
| `node-service` | Node 22, TypeScript, Vitest | Container image | ECS Fargate |
| `python-lambda` | Python 3.12, uv, ruff, pytest | Zip | Lambda version + alias |
| `go-service` | Go 1.23, vet, race tests | Distroless image | ECS Fargate |
| `spa-static` | Node 22, Vite, Vitest | Built per environment | S3 + CloudFront |
| `container-image` | Hadolint + Docker | Container image | ECR in each environment |
| `iac-only` | OpenTofu plan per environment | Plan | OpenTofu apply per environment |

Every deployable archetype also gets an `infrastructure/` OpenTofu root that is applied before the application in each environment.

## A project in one file

```hcl
project = {
  name          = "payments"
  approver_team = "release-approvers"
}

aws_accounts = {
  dev = "111111111111"
  uat = "222222222222"
  prd = "333333333333"
}

teams = {
  core = { maintainers = ["octocat"] }
}

repos = {
  payments-api = {
    archetype  = "java-service"
    owner_team = "core"
    with       = { java_version = "21", build_tool = "gradle" }
  }
}
```

See [examples/projects/sample](examples/projects/sample/terraform.tfvars) for every archetype and option.

## Documentation

- [Getting started](docs/getting-started.md): create an instance, the GitHub App, bootstrap AWS and apply the first project.
- [Architecture](docs/architecture.md): roots, state, credentials, trust boundaries and the delivery graph.
- [Configuration reference](docs/configuration.md): `settings`, project files, profiles and validation rules.
- [Archetypes](docs/archetypes.md): the manifest format and how to add a new archetype.
- [Delivery](docs/delivery.md): generated workflows, promotion strategies, environment variables and deployment conventions.
- [Working with the sibling templates](docs/ecosystem.md): adoption order with the account factory, network hub and modules monorepo, and what each one produces and consumes.

## Requirements

- OpenTofu 1.9 or later (provider `for_each` is used to reach every AWS account from one state).
- A GitHub organization. Required reviewers on environments of private repositories need GitHub Enterprise Cloud.
- One or more AWS accounts.
