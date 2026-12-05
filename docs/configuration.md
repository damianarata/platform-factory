# Configuration reference

## `config/factory.tfvars`

One `settings` object shared by the `platform` and `project` roots.

| Field | Default | Meaning |
| --- | --- | --- |
| `github_owner` | required | Organization managed by the factory |
| `factory_app_id` | required | GitHub App ID, used as ruleset bypass actor |
| `default_branch` | `main` | Default branch of every repository |
| `workflows_repository` | `platform-workflows` | Repository that holds the reusable workflows |
| `workflows_repository_visibility` | `internal` | `public`, `private` or `internal` |
| `workflows_ref` | `main` | Git ref that generated workflows call; pin to a tag once stable |
| `org_ruleset_enabled` | `true` | One organization ruleset for default branches; `false` creates one ruleset per repository |
| `required_approvals` | `1` | Approvals required on default branch pull requests |
| `aws_region` | `us-east-1` | Region for roles, ECR and state |
| `aws_role_name` | `platform-factory-apply` | Role the project root assumes in each account |
| `state_bucket_prefix` | `platform-factory-tfstate` | Buckets are `<prefix>-<account-id>` |
| `app_role_prefix` | `gh` | Prefix of application roles |
| `app_role_permissions_boundary_arn` | none | Boundary attached to every application role |

## `projects/<name>/terraform.tfvars`

### `project`

| Field | Default | Meaning |
| --- | --- | --- |
| `name` | required | Project slug; also the parent team name and a custom property |
| `description` | `""` | Parent team description |
| `approver_team` | none | Existing organization team slug used where a profile asks for `approvers`; falls back to the owner team |
| `environment_profile` | `default` | Key in `environment_profiles` |
| `promotion_order` | `["dev", "uat", "prd"]` | Order in which environments are promoted |
| `retired_environments` | `[]` | Environments being removed; see the architecture guide |
| `default_visibility` | `private` | Visibility for repositories that do not set one |

### `aws_accounts`

Map of environment name to 12-digit account ID. Every environment used by a repository must be listed and bootstrapped.

### `teams`

| Field | Default | Meaning |
| --- | --- | --- |
| `description` | `""` | Team description |
| `maintainers` | `[]` | GitHub usernames with the maintainer team role |
| `members` | `[]` | GitHub usernames with the member team role |

Teams are created as `<project>-<key>`. Organizations that sync teams from an identity provider can leave both lists empty and link the team to an IdP group instead.

### `repos`

| Field | Default | Meaning |
| --- | --- | --- |
| `archetype` | required | Folder name under `archetypes/` |
| `owner_team` | required | Key in `teams`; receives `maintain` and owns `CODEOWNERS` |
| `description` | `""` | Repository description |
| `visibility` | project default | `private`, `internal` or `public` |
| `environments` | every active environment | Subset of `aws_accounts`, deployed in `promotion_order` |
| `branching` | archetype default | `trunk` or `tag-release` |
| `with` | `{}` | Overrides for archetype inputs, for example `java_version` |
| `permission_profile` | `default` | Key in `permission_profiles` for the application role |
| `additional_teams` | `{}` | Team key to `pull`, `triage`, `push`, `maintain` or `admin` |
| `topics` | `[]` | Extra topics; the project and archetype are always added |
| `variables` | `{}` | Repository-level Actions variables |
| `environment_variables` | `{}` | Environment name to map of Actions variables |

## Profiles (`project/profiles.auto.tfvars`)

Owned by the platform team and shared by every project.

`environment_profiles` sets protection per environment name:

| Field | Default | Meaning |
| --- | --- | --- |
| `reviewers` | `none` | `none`, `owner` (owner team) or `approvers` (project approver team) |
| `wait_timer` | `0` | Minutes to wait before a deployment starts |
| `prevent_self_review` | `true` | The person who triggered the run cannot approve it |
| `can_admins_bypass` | `false` | Whether admins can skip protection |

`permission_profiles` sets what application roles can do:

| Field | Meaning |
| --- | --- |
| `managed_policy_arns` | Managed policies attached to `gh-<repo>-<env>` |
| `permissions_boundary_arn` | Optional boundary for that profile |

## Contract checks

The plan fails before touching anything when a repository references an unknown archetype, team, environment, permission profile or archetype input, when a generated role name exceeds 64 characters, or when the environment profile does not exist.
