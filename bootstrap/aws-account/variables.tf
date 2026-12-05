variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "github_owner" {
  type = string
}

variable "factory_repository" {
  type    = string
  default = "platform-factory"
}

variable "factory_environment" {
  type    = string
  default = "factory"
}

variable "factory_default_branch" {
  type    = string
  default = "main"
}

variable "state_bucket_prefix" {
  type    = string
  default = "platform-factory-tfstate"
}

variable "apply_role_name" {
  type    = string
  default = "platform-factory-apply"
}

variable "plan_role_name" {
  type    = string
  default = "platform-factory-plan"
}

variable "app_role_prefix" {
  type    = string
  default = "gh"
}

variable "app_role_permissions_boundary_arn" {
  type    = string
  default = null
}

variable "create_oidc_provider" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
