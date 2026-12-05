locals {
  archetypes_path = "${path.module}/../archetypes"
  library_path    = "${path.module}/../templates/library"

  archetypes = sort([
    for f in fileset(local.archetypes_path, "*/archetype.json") : dirname(f)
    if !startswith(dirname(f), "_")
  ])

  library_files = fileset(local.library_path, "*.yml")
}

resource "github_organization_custom_properties" "project" {
  property_name = "project"
  value_type    = "string"
  required      = false
  description   = "Project that owns the repository, managed by platform-factory"
}

resource "github_organization_custom_properties" "archetype" {
  property_name  = "archetype"
  value_type     = "single_select"
  required       = false
  description    = "Archetype used to scaffold the repository, managed by platform-factory"
  allowed_values = local.archetypes
}

resource "github_organization_ruleset" "default_branch" {
  count = var.settings.org_ruleset_enabled ? 1 : 0

  name        = "platform-default-branch"
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }

    repository_name {
      include = ["~ALL"]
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

resource "github_repository" "workflows" {
  name                   = var.settings.workflows_repository
  description            = "Reusable GitHub Actions workflows managed by platform-factory"
  visibility             = var.settings.workflows_repository_visibility
  auto_init              = true
  has_issues             = true
  has_projects           = false
  has_wiki               = false
  allow_merge_commit     = false
  allow_rebase_merge     = false
  allow_squash_merge     = true
  delete_branch_on_merge = true
  archive_on_destroy     = true
}

resource "github_repository_vulnerability_alerts" "workflows" {
  repository = github_repository.workflows.name
}

resource "github_actions_repository_access_level" "workflows" {
  count = var.settings.workflows_repository_visibility == "public" ? 0 : 1

  repository   = github_repository.workflows.name
  access_level = "organization"
}

resource "github_repository_file" "library" {
  for_each = local.library_files

  repository          = github_repository.workflows.name
  branch              = var.settings.default_branch
  file                = ".github/workflows/${each.value}"
  content             = file("${local.library_path}/${each.value}")
  commit_message      = "chore: sync ${each.value} from platform-factory"
  overwrite_on_create = true

  depends_on = [github_organization_ruleset.default_branch]
}

resource "github_repository_file" "library_readme" {
  repository          = github_repository.workflows.name
  branch              = var.settings.default_branch
  file                = "README.md"
  content             = file("${path.module}/../templates/library-readme.md")
  commit_message      = "chore: sync README.md from platform-factory"
  overwrite_on_create = true

  depends_on = [github_organization_ruleset.default_branch]
}
