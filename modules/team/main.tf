terraform {
  required_providers {
    github = {
      source = "integrations/github"
    }
  }
}

variable "name" {
  type = string
}

variable "description" {
  type    = string
  default = ""
}

variable "parent_team_id" {
  type    = string
  default = null
}

variable "maintainers" {
  type    = list(string)
  default = []
}

variable "members" {
  type    = list(string)
  default = []
}

resource "github_team" "this" {
  name           = var.name
  description    = var.description
  privacy        = "closed"
  parent_team_id = var.parent_team_id
}

resource "github_team_membership" "this" {
  for_each = merge(
    { for u in var.members : u => "member" },
    { for u in var.maintainers : u => "maintainer" },
  )

  team_id  = github_team.this.id
  username = each.key
  role     = each.value
}

output "id" {
  value = github_team.this.id
}

output "slug" {
  value = github_team.this.slug
}
