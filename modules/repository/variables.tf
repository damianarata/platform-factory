variable "name" {
  type = string
}

variable "description" {
  type    = string
  default = ""
}

variable "visibility" {
  type = string
}

variable "topics" {
  type    = list(string)
  default = []
}

variable "project" {
  type = string
}

variable "archetype" {
  type = string
}

variable "spec" {
  type = any
}

variable "branching" {
  type = string
}

variable "with" {
  type    = map(string)
  default = {}
}

variable "variables" {
  type    = map(string)
  default = {}
}

variable "environment_variables" {
  type    = map(map(string))
  default = {}
}

variable "owner_team_id" {
  type = string
}

variable "owner_team_slug" {
  type = string
}

variable "additional_teams" {
  type    = map(string)
  default = {}
}

variable "settings" {
  type = object({
    github_owner         = string
    factory_app_id       = number
    default_branch       = string
    workflows_repository = string
    workflows_ref        = string
    org_ruleset_enabled  = bool
    required_approvals   = number
  })
}

variable "archetypes_path" {
  type = string
}

variable "templates_path" {
  type = string
}

variable "environments" {
  type = list(object({
    name                = string
    account_id          = string
    region              = string
    apply_role_arn      = string
    plan_role_arn       = string
    ecr_repository      = string
    state_bucket        = string
    state_key           = string
    wait_timer          = number
    prevent_self_review = bool
    can_admins_bypass   = bool
    reviewer_team_ids   = list(string)
  }))
  default = []
}
