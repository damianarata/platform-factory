resource "github_repository" "this" {
  name                        = var.name
  description                 = var.description
  visibility                  = var.visibility
  topics                      = var.topics
  auto_init                   = true
  has_issues                  = true
  has_projects                = false
  has_wiki                    = false
  allow_merge_commit          = false
  allow_rebase_merge          = false
  allow_squash_merge          = true
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "PR_BODY"
  delete_branch_on_merge      = true
  archive_on_destroy          = true
}

resource "github_repository_vulnerability_alerts" "this" {
  repository = github_repository.this.name
}

resource "github_repository_custom_property" "project" {
  repository     = github_repository.this.name
  property_name  = "project"
  property_type  = "string"
  property_value = [var.project]
}

resource "github_repository_custom_property" "archetype" {
  repository     = github_repository.this.name
  property_name  = "archetype"
  property_type  = "single_select"
  property_value = [var.archetype]
}

resource "github_team_repository" "owner" {
  team_id    = var.owner_team_id
  repository = github_repository.this.name
  permission = "maintain"
}

resource "github_team_repository" "additional" {
  for_each = var.additional_teams

  team_id    = each.key
  repository = github_repository.this.name
  permission = each.value
}

resource "github_repository_ruleset" "default_branch" {
  count = var.settings.org_ruleset_enabled ? 0 : 1

  name        = "default-branch"
  repository  = github_repository.this.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  bypass_actors {
    actor_id    = var.settings.factory_app_id
    actor_type  = "Integration"
    bypass_mode = "always"
  }

  rules {
    deletion         = true
    non_fast_forward = true

    pull_request {
      required_approving_review_count   = var.settings.required_approvals
      dismiss_stale_reviews_on_push     = true
      require_code_owner_review         = true
      require_last_push_approval        = true
      required_review_thread_resolution = true
    }
  }
}

resource "github_repository_ruleset" "release_tags" {
  count = var.branching == "tag-release" ? 1 : 0

  name        = "release-tags"
  repository  = github_repository.this.name
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  bypass_actors {
    actor_id    = var.settings.factory_app_id
    actor_type  = "Integration"
    bypass_mode = "always"
  }

  bypass_actors {
    actor_id    = 2
    actor_type  = "RepositoryRole"
    bypass_mode = "always"
  }

  rules {
    creation = true
    update   = true
    deletion = true
  }
}

resource "github_repository_environment" "this" {
  for_each = local.envs

  repository          = github_repository.this.name
  environment         = each.key
  wait_timer          = each.value.wait_timer
  can_admins_bypass   = each.value.can_admins_bypass
  prevent_self_review = each.value.prevent_self_review

  dynamic "reviewers" {
    for_each = length(each.value.reviewer_team_ids) > 0 ? [1] : []

    content {
      teams = [for id in each.value.reviewer_team_ids : tonumber(id)]
    }
  }

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "this" {
  for_each = local.envs

  repository     = github_repository.this.name
  environment    = github_repository_environment.this[each.key].environment
  branch_pattern = var.branching == "trunk" ? var.settings.default_branch : null
  tag_pattern    = var.branching == "tag-release" ? "v*" : null
}

resource "github_actions_environment_variable" "this" {
  for_each = local.environment_variables

  repository    = github_repository.this.name
  environment   = github_repository_environment.this[each.value.environment].environment
  variable_name = each.value.name
  value         = each.value.value
}

resource "github_actions_variable" "this" {
  for_each = local.repository_variables

  repository    = github_repository.this.name
  variable_name = each.key
  value         = each.value
}

resource "github_repository_file" "scaffold" {
  for_each = local.scaffold_files

  repository          = github_repository.this.name
  branch              = var.settings.default_branch
  file                = each.key
  content             = each.value
  commit_message      = "chore: scaffold ${each.key} from platform-factory"
  overwrite_on_create = true

  lifecycle {
    ignore_changes = [content, commit_message]
  }

  depends_on = [
    github_repository_ruleset.default_branch,
    github_actions_environment_variable.this,
    github_actions_variable.this,
    github_team_repository.owner,
  ]
}

resource "github_repository_file" "managed" {
  for_each = local.managed_files

  repository          = github_repository.this.name
  branch              = var.settings.default_branch
  file                = each.key
  content             = each.value
  commit_message      = "chore: sync ${each.key} from platform-factory"
  overwrite_on_create = true

  depends_on = [github_repository_file.scaffold]
}
