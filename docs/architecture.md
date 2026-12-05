# Architecture

## Roots and state

| Root | Applied | State key | Credentials |
| --- | --- | --- | --- |
| `bootstrap/aws-account` | Once per AWS account, by an administrator | `factory/bootstrap/<account>.tfstate` | Local administrator |
| `platform` | On changes to `platform/`, `templates/library/`, `archetypes/` or `config/` | `factory/platform.tfstate` | GitHub App |
| `project` | Once per folder in `projects/` | `factory/projects/<name>.tfstate` | GitHub App + `platform-factory-apply` in each account |

All state lives in the factory state account's bucket with S3 native locking (`use_lockfile`). Each project has its own state, so a mistake in one project cannot touch another and plans stay small.

Application repositories keep their own infrastructure state in the bucket of each environment account, under `<repository>/<environment>.tfstate`.

## What a project apply creates

```mermaid
flowchart TB
  P[project tfvars] --> C[contract checks]
  C --> T[parent team + one child team per declared team]
  C --> A[per AWS account]
  A --> R1[gh-&lt;repo&gt;-&lt;env&gt; apply role]
  A --> R2[gh-&lt;repo&gt;-&lt;env&gt;-plan role]
  A --> E[ECR repository for container archetypes]
  C --> G[per repository]
  G --> G1[repository, custom properties, team access]
  G --> G2[rulesets]
  G --> G3[environments with reviewers and deployment policies]
  G --> G4[environment and repository variables]
  G --> G5[scaffold files, then managed workflows]
```

Teams are created as `<project>-<team>` under a parent team named after the project, so the organization's team tree mirrors its projects.

## Credentials and trust

No long-lived secret is stored for AWS or GitHub apart from the GitHub App private key in the instance repository.

| Who | Assumes | Trusted for |
| --- | --- | --- |
| Factory pull request plan | `platform-factory-plan` in every account | `repo:<owner>/<factory>:pull_request` and the default branch |
| Factory apply | `platform-factory-apply` in every account | `repo:<owner>/<factory>:environment:factory` |
| Application pull request | `gh-<repo>-<env>-plan` (ReadOnlyAccess) | `repo:<owner>/<repo>:pull_request` |
| Application release | `gh-<repo>-<env>` (permission profile) | `repo:<owner>/<repo>:environment:<env>` |

Because the apply role trusts only one GitHub environment, a job in `dev` cannot assume the `prd` role and a pull request cannot assume any apply role.

`platform-factory-apply` can only manage roles whose name starts with the configured prefix. Set `app_role_permissions_boundary_arn` in the bootstrap and in `settings` to force a permissions boundary on every application role.

## Files the factory writes

| Kind | Examples | Ownership |
| --- | --- | --- |
| Managed | `.github/workflows/pull-request.yml`, `.github/workflows/release.yml`, `.github/CODEOWNERS` | Rewritten on every apply; manual edits are reverted |
| Scaffold | Source code, `Dockerfile`, `infrastructure/`, `README.md` | Written once; the team owns them afterwards |
| Library | `platform-workflows/.github/workflows/*.yml` | Owned by the platform; versioned by `workflows_ref` |

The factory GitHub App is a bypass actor of the default branch ruleset so these commits do not need a pull request. Every other change goes through one.

## Guardrails

- Contract preconditions fail the plan for unknown archetypes, teams, environments, profiles, archetype inputs and over-long role names.
- Conftest checks the plan JSON on every factory pull request: more than five deletions, or deleting a repository, team or ECR repository, needs the `allow-destroy` label.
- Repositories are archived, not deleted, when removed (`archive_on_destroy`).
- The scheduled `drift` workflow plans every target and opens or updates a `drift` issue when reality differs from code.

## Retiring an environment

Provider instances must outlive the resources they manage. To remove an environment from a project, first add it to `project.retired_environments` and apply (this destroys its roles and repositories), then remove it from `aws_accounts`.
