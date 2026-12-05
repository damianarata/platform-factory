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
