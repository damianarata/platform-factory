# Working with the sibling templates

platform-factory starts where AWS accounts already exist. Three other templates cover what comes before it and what the teams' `infrastructure/` roots consume. None of them is required, but they are designed to fit together.

| Template | What it is |
| --- | --- |
| [aws-account-factory-template](https://github.com/damianarata/aws-account-factory-template) | AWS multi-account landing zone on AWS Control Tower: OUs, SCPs, IAM Identity Center and Account Factory for Terraform (AFT) with one customization per account type. |
| [aws-network-hub-template](https://github.com/damianarata/aws-network-hub-template) | Centralized network hub in the Network account: Transit Gateway, IPAM, egress and inspection, interface endpoints, Route 53 Resolver. Also ships `modules/spoke-vpc`. |
| [terraform-modules-monorepo-template](https://github.com/damianarata/terraform-modules-monorepo-template) | Monorepo of small Terraform/OpenTofu modules, tested with `tofu test` and released per module as `<module>/vX.Y.Z`. |

```mermaid
flowchart LR
  AF[account factory] -->|vends the Network account| NH[network hub]
  AF -->|vends workload accounts| PF[platform-factory]
  NH -->|Transit Gateway, IPAM pools| SP[spoke VPCs in team infrastructure/]
  PF -->|repositories, roles, pipelines| SP
  MM[modules monorepo] -->|versioned modules| SP
```

## Order of adoption

1. **Account factory.** Create the Control Tower landing zone, deploy AFT and vend accounts: Network, Shared Services and one account per workload and environment.
2. **Network hub.** Deploy it in the Network account. The account factory's `network` customization calls `modules/network-hub` of the hub template pinned to `?ref=v0.1.0`; the hub template can also be applied standalone from `live/hub`. Use one way or the other for a given Network account, never both.
3. **platform-factory `bootstrap/aws-account`.** Run it once in every workload account, as described in [Getting started](getting-started.md#3-bootstrap-every-aws-account).
4. **Projects.** Add `projects/<name>/terraform.tfvars` with the account IDs and let the factory create teams, repositories and pipelines.

Spoke VPCs and module consumption happen inside the repositories the factory creates, so they start once step 4 has produced the first repository.

## What each repository produces and what the next one consumes

| Repository | Produces | Consumed by |
| --- | --- | --- |
| Account factory | Vended AWS accounts (their 12-digit IDs) in the OUs for Network, Shared Services, Workloads/Prod, Workloads/NonProd and Sandbox. | The hub is deployed in the Network account. platform-factory takes the workload account IDs as input. |
| Network hub | Transit Gateway with a route table per segment, IPAM pools per segment shared through RAM, inspection and egress, central DNS. Outputs such as `transit_gateway_id`, `ipam_pool_ids` and `segments`. | `modules/spoke-vpc` in workload accounts. |
| platform-factory | GitHub teams, repositories, rulesets, environments, OIDC deployment roles in each workload account and a pipeline per repository. | Application teams, who own the `infrastructure/` root scaffolded into each repository. |
| Modules monorepo | Tagged modules such as `s3-bucket`, `kms-key` and `iam-oidc-github-role`. | `infrastructure/` roots, or `examples`, through a pinned `ref`. |

### Account IDs into platform-factory

Copy the IDs of the workload accounts into `aws_accounts` of the project file, one per environment:

```hcl
aws_accounts = {
  dev = "111111111111"
  uat = "222222222222"
  prd = "333333333333"
}
```

The account factory decides which accounts exist; platform-factory only reads their IDs.

The GitHub OIDC provider is created by `bootstrap/aws-account`. If a vended account already has one, set `create_oidc_provider = false`.

### Network hub into team repositories

The hub exposes a Transit Gateway and one IPAM pool per segment (for example `prod` and `nonprod`, matching the Workloads/Prod and Workloads/NonProd OUs). A team that needs a VPC adds `modules/spoke-vpc` to the `infrastructure/` root of its repository:

```hcl
module "spoke" {
  source = "git::https://github.com/damianarata/aws-network-hub-template.git//modules/spoke-vpc?ref=v0.1.0"
  # ...
}
```

The module uses two providers, the workload account and the Network account, and needs the hub outputs. See the hub's [getting started](https://github.com/damianarata/aws-network-hub-template/blob/main/docs/getting-started.md) and its [`examples/spoke`](https://github.com/damianarata/aws-network-hub-template/tree/main/examples/spoke) for the inputs and for the `spoke_association_role` that spoke pipelines assume in the Network account. Check which tag of the hub template you pin before copying the line above. The permission profile of the repository's deployment role must allow what the spoke needs, including that role assumption.

### Modules into `infrastructure/`

Modules from the monorepo are consumed with a Git source pinned to a per-module tag:

```hcl
module "bucket" {
  source = "git::https://github.com/damianarata/terraform-modules-monorepo-template.git//modules/s3-bucket?ref=s3-bucket/v0.1.0"

  bucket_name = "acme-app-artifacts"
}
```

Always pin the full tag. Modules do not call each other; compose them in the `infrastructure/` root by passing outputs as inputs. See [Consuming a module](https://github.com/damianarata/terraform-modules-monorepo-template/blob/main/docs/consuming.md).

## Things to keep in mind

- AFT runs HashiCorp Terraform inside its CodeBuild jobs, while platform-factory needs OpenTofu 1.9 or later. They are separate stacks and do not share state or tooling.
- The `workloads-network-guardrails` SCP of the account factory lets spokes create their Transit Gateway attachment but not change Transit Gateway routing. Association and propagation belong to the hub.
- The account factory template is a landing zone for the whole organization; platform-factory stays a GitHub control plane and does not create accounts, OUs or shared networking.

## Optional idea, not implemented

The account factory applies a global customization to every vended account, so in principle it could also run platform-factory's `bootstrap/aws-account` for workload accounts and remove the manual step 3. Nothing in either repository does this today. Before trying it, check that the bootstrap runs with HashiCorp Terraform at the version AFT uses, and decide where its state lives, since the bootstrap normally migrates it into the bucket it creates.
