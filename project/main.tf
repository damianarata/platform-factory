locals {
  archetypes_path = "${path.module}/../archetypes"
  templates_path  = "${path.module}/../templates"

  archetypes = {
    for f in fileset(local.archetypes_path, "*/archetype.json") :
    dirname(f) => jsondecode(file("${local.archetypes_path}/${f}"))
    if !startswith(dirname(f), "_")
  }

  aws_role_name        = coalesce(var.aws_role_name, var.settings.aws_role_name)
  active_accounts      = { for env, id in var.aws_accounts : env => id if !contains(var.project.retired_environments, env) }
  default_environments = [for e in var.project.promotion_order : e if contains(keys(local.active_accounts), e)]
  environment_profile  = lookup(var.environment_profiles, var.project.environment_profile, {})

  repos = {
    for name, r in var.repos : name => {
      spec                  = lookup(local.archetypes, r.archetype, {})
      archetype             = r.archetype
      owner_team            = r.owner_team
      description           = r.description
      visibility            = coalesce(r.visibility, var.project.default_visibility)
      branching             = coalesce(r.branching, try(local.archetypes[r.archetype].default_branching, "trunk"))
      with                  = r.with
      permission_profile    = r.permission_profile
      additional_teams      = r.additional_teams
      topics                = distinct(concat([var.project.name, r.archetype], r.topics))
      variables             = r.variables
      environment_variables = r.environment_variables
      uses_aws = (
        try(local.archetypes[r.archetype].infrastructure, false) ||
        try(local.archetypes[r.archetype].deploy, null) != null
      )
      requested_environments = r.environments == null ? local.default_environments : r.environments
    }
  }

  repo_environments = {
    for name, r in local.repos : name => r.uses_aws ? [
      for e in var.project.promotion_order : e if contains(r.requested_environments, e)
    ] : []
  }

  aws_repositories = {
    for env in keys(local.active_accounts) : env => {
      for name, r in local.repos : name => {
        ecr                      = try(r.spec.ecr, false)
        managed_policy_arns      = try(var.permission_profiles[r.permission_profile].managed_policy_arns, [])
        permissions_boundary_arn = try(var.permission_profiles[r.permission_profile].permissions_boundary_arn, var.settings.app_role_permissions_boundary_arn)
      } if contains(local.repo_environments[name], env)
    }
  }

  unknown_archetypes   = [for name, r in var.repos : "${name}: ${r.archetype}" if !contains(keys(local.archetypes), r.archetype)]
  unknown_owner_teams  = [for name, r in var.repos : "${name}: ${r.owner_team}" if !contains(keys(var.teams), r.owner_team)]
  unknown_extra_teams  = flatten([for name, r in var.repos : [for t in keys(r.additional_teams) : "${name}: ${t}" if !contains(keys(var.teams), t)]])
  unknown_environments = flatten([for name, r in local.repos : [for e in r.requested_environments : "${name}: ${e}" if !contains(keys(local.active_accounts), e)]])
  unknown_profiles     = [for name, r in var.repos : "${name}: ${r.permission_profile}" if !contains(keys(var.permission_profiles), r.permission_profile)]
  unknown_with_keys = flatten([
    for name, r in local.repos : [
      for k in keys(r.with) : "${name}: ${k}"
      if !contains(concat(
        keys(try(r.spec.build.inputs, {})),
        keys(try(r.spec.deploy.inputs, {})),
        keys(try(r.spec.publish.inputs, {})),
      ), k)
    ]
  ])
  long_role_names = flatten([
    for env, repos in local.aws_repositories : [
      for name, _ in repos : "${var.settings.app_role_prefix}-${name}-${env}-plan"
      if length("${var.settings.app_role_prefix}-${name}-${env}-plan") > 64
    ]
  ])
}

resource "terraform_data" "contract" {
  input = keys(var.repos)

  lifecycle {
    precondition {
      condition     = length(local.unknown_archetypes) == 0
      error_message = "Unknown archetypes: ${join(", ", local.unknown_archetypes)}"
    }
    precondition {
      condition     = length(local.unknown_owner_teams) == 0
      error_message = "owner_team not declared in teams: ${join(", ", local.unknown_owner_teams)}"
    }
    precondition {
      condition     = length(local.unknown_extra_teams) == 0
      error_message = "additional_teams not declared in teams: ${join(", ", local.unknown_extra_teams)}"
    }
    precondition {
      condition     = length(local.unknown_environments) == 0
      error_message = "Environments without an AWS account: ${join(", ", local.unknown_environments)}"
    }
    precondition {
      condition     = length(local.unknown_profiles) == 0
      error_message = "Unknown permission profiles: ${join(", ", local.unknown_profiles)}"
    }
    precondition {
      condition     = length(local.unknown_with_keys) == 0
      error_message = "Inputs not accepted by the archetype: ${join(", ", local.unknown_with_keys)}"
    }
    precondition {
      condition     = length(local.long_role_names) == 0
      error_message = "IAM role names longer than 64 characters: ${join(", ", local.long_role_names)}"
    }
    precondition {
      condition     = contains(keys(var.environment_profiles), var.project.environment_profile)
      error_message = "Unknown environment profile: ${var.project.environment_profile}"
    }
    precondition {
      condition     = !contains(keys(var.repos), "factory")
      error_message = "The repository name \"factory\" is reserved for the factory state prefix."
    }
  }
}

resource "github_team" "project" {
  name        = var.project.name
  description = var.project.description
  privacy     = "closed"
}

module "team" {
  source   = "../modules/team"
  for_each = var.teams

  name           = "${var.project.name}-${each.key}"
  description    = each.value.description
  parent_team_id = github_team.project.id
  maintainers    = each.value.maintainers
  members        = each.value.members
}

data "github_team" "approvers" {
  count = var.project.approver_team == null ? 0 : 1
  slug  = var.project.approver_team
}

module "aws_environment" {
  source   = "../modules/aws-environment"
  for_each = local.active_accounts

  providers = {
    aws = aws.env[each.key]
  }

  environment  = each.key
  github_owner = var.settings.github_owner
  role_prefix  = var.settings.app_role_prefix
  state_bucket = "${var.settings.state_bucket_prefix}-${each.value}"
  repositories = local.aws_repositories[each.key]
}

module "repository" {
  source   = "../modules/repository"
  for_each = local.repos

  name                  = each.key
  description           = each.value.description
  visibility            = each.value.visibility
  topics                = each.value.topics
  project               = var.project.name
  archetype             = each.value.archetype
  spec                  = each.value.spec
  branching             = each.value.branching
  with                  = each.value.with
  variables             = each.value.variables
  environment_variables = each.value.environment_variables
  owner_team_slug       = module.team[each.value.owner_team].slug
  owner_team_id         = module.team[each.value.owner_team].id
  additional_teams = {
    for t, permission in each.value.additional_teams : module.team[t].id => permission
  }
  settings        = var.settings
  archetypes_path = local.archetypes_path
  templates_path  = local.templates_path

  environments = [
    for env in local.repo_environments[each.key] : {
      name                = env
      account_id          = var.aws_accounts[env]
      region              = var.settings.aws_region
      apply_role_arn      = module.aws_environment[env].repositories[each.key].apply_role_arn
      plan_role_arn       = module.aws_environment[env].repositories[each.key].plan_role_arn
      ecr_repository      = module.aws_environment[env].repositories[each.key].ecr_repository_name
      state_bucket        = "${var.settings.state_bucket_prefix}-${var.aws_accounts[env]}"
      state_key           = "${each.key}/${env}.tfstate"
      wait_timer          = try(local.environment_profile[env].wait_timer, 0)
      prevent_self_review = try(local.environment_profile[env].prevent_self_review, true)
      can_admins_bypass   = try(local.environment_profile[env].can_admins_bypass, false)
      reviewer_team_ids = compact([
        for r in [try(local.environment_profile[env].reviewers, "none")] :
        r == "owner" ? module.team[each.value.owner_team].id :
        r == "approvers" ? (var.project.approver_team == null ? module.team[each.value.owner_team].id : data.github_team.approvers[0].id) :
        ""
      ])
    }
  ]

  depends_on = [terraform_data.contract]
}
