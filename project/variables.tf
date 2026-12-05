variable "settings" {
  type = object({
    github_owner                      = string
    factory_app_id                    = number
    default_branch                    = optional(string, "main")
    workflows_repository              = optional(string, "platform-workflows")
    workflows_repository_visibility   = optional(string, "internal")
    workflows_ref                     = optional(string, "main")
    org_ruleset_enabled               = optional(bool, true)
    required_approvals                = optional(number, 1)
    aws_region                        = optional(string, "us-east-1")
    aws_role_name                     = optional(string, "platform-factory-apply")
    state_bucket_prefix               = optional(string, "platform-factory-tfstate")
    app_role_prefix                   = optional(string, "gh")
    app_role_permissions_boundary_arn = optional(string)
  })

  validation {
    condition     = contains(["public", "private", "internal"], var.settings.workflows_repository_visibility)
    error_message = "settings.workflows_repository_visibility must be public, private or internal."
  }

  validation {
    condition     = var.settings.required_approvals >= 0 && var.settings.required_approvals <= 10
    error_message = "settings.required_approvals must be between 0 and 10."
  }
}

variable "aws_role_name" {
  type    = string
  default = null
}

variable "web_identity_token_file" {
  type    = string
  default = null
}

variable "project" {
  type = object({
    name                 = string
    description          = optional(string, "")
    approver_team        = optional(string)
    environment_profile  = optional(string, "default")
    promotion_order      = optional(list(string), ["dev", "uat", "prd"])
    retired_environments = optional(list(string), [])
    default_visibility   = optional(string, "private")
  })

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.project.name))
    error_message = "project.name must be 3-32 lowercase letters, digits or hyphens."
  }

  validation {
    condition     = contains(["private", "internal", "public"], var.project.default_visibility)
    error_message = "project.default_visibility must be private, internal or public."
  }
}

variable "aws_accounts" {
  type = map(string)

  validation {
    condition     = alltrue([for id in values(var.aws_accounts) : can(regex("^[0-9]{12}$", id))])
    error_message = "Every aws_accounts value must be a 12-digit AWS account ID."
  }

  validation {
    condition     = alltrue([for env in keys(var.aws_accounts) : can(regex("^[a-z][a-z0-9-]{0,15}$", env))])
    error_message = "Environment names must be lowercase, start with a letter and have at most 16 characters."
  }
}

variable "teams" {
  type = map(object({
    description = optional(string, "")
    maintainers = optional(list(string), [])
    members     = optional(list(string), [])
  }))

  validation {
    condition     = length(var.teams) > 0
    error_message = "Declare at least one team."
  }

  validation {
    condition     = alltrue([for k in keys(var.teams) : can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", k))])
    error_message = "Team keys must be lowercase letters, digits or hyphens."
  }
}

variable "repos" {
  type = map(object({
    archetype             = string
    owner_team            = string
    description           = optional(string, "")
    visibility            = optional(string)
    environments          = optional(list(string))
    branching             = optional(string)
    with                  = optional(map(string), {})
    permission_profile    = optional(string, "default")
    additional_teams      = optional(map(string), {})
    topics                = optional(list(string), [])
    variables             = optional(map(string), {})
    environment_variables = optional(map(map(string)), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.repos) : can(regex("^[a-z][a-z0-9-]{1,62}[a-z0-9]$", k))])
    error_message = "Repository names must be lowercase letters, digits or hyphens."
  }

  validation {
    condition     = alltrue([for r in values(var.repos) : r.branching == null || contains(["trunk", "tag-release"], coalesce(r.branching, "trunk"))])
    error_message = "branching must be trunk or tag-release."
  }

  validation {
    condition     = alltrue(flatten([for r in values(var.repos) : [for p in values(r.additional_teams) : contains(["pull", "triage", "push", "maintain", "admin"], p)]]))
    error_message = "additional_teams permissions must be pull, triage, push, maintain or admin."
  }
}

variable "environment_profiles" {
  type = map(map(object({
    reviewers           = optional(string, "none")
    wait_timer          = optional(number, 0)
    prevent_self_review = optional(bool, true)
    can_admins_bypass   = optional(bool, false)
  })))

  validation {
    condition     = alltrue(flatten([for p in values(var.environment_profiles) : [for e in values(p) : contains(["none", "owner", "approvers"], e.reviewers)]]))
    error_message = "reviewers must be none, owner or approvers."
  }
}

variable "permission_profiles" {
  type = map(object({
    managed_policy_arns      = list(string)
    permissions_boundary_arn = optional(string)
  }))
}
