mock_provider "github" {
  mock_resource "github_team" {
    defaults = {
      id   = "1001"
      slug = "mock-team"
    }
  }

  mock_data "github_team" {
    defaults = {
      id = "2002"
    }
  }
}

mock_provider "aws" {
  alias = "env"
}

override_module {
  target = module.aws_environment
  outputs = {
    repositories = {
      for name in ["demo-api", "demo-web", "demo-iac", "broken"] : name => {
        apply_role_arn      = "arn:aws:iam::111111111111:role/gh-${name}"
        plan_role_arn       = "arn:aws:iam::111111111111:role/gh-${name}-plan"
        ecr_repository_name = name
        ecr_repository_url  = "111111111111.dkr.ecr.us-east-1.amazonaws.com/${name}"
      }
    }
  }
}

variables {
  settings = {
    github_owner   = "example-org"
    factory_app_id = 1
  }

  project = {
    name          = "demo"
    approver_team = "release-approvers"
  }

  aws_accounts = {
    dev = "111111111111"
    uat = "222222222222"
    prd = "333333333333"
  }

  teams = {
    core = {
      maintainers = ["octocat"]
    }
  }

  repos = {
    demo-api = {
      archetype  = "java-service"
      owner_team = "core"
      with       = { java_version = "17", build_tool = "maven" }
    }
    demo-lib = {
      archetype  = "java-library"
      owner_team = "core"
    }
    demo-web = {
      archetype    = "spa-static"
      owner_team   = "core"
      environments = ["dev", "prd"]
    }
    demo-iac = {
      archetype  = "iac-only"
      owner_team = "core"
      branching  = "tag-release"
    }
  }
}

run "renders_every_repository" {
  command = plan

  assert {
    condition     = length(output.repositories) == 4
    error_message = "Expected four repositories."
  }

  assert {
    condition     = module.repository["demo-api"].environments == ["dev", "uat", "prd"]
    error_message = "Environments must follow the promotion order."
  }

  assert {
    condition     = module.repository["demo-web"].environments == ["dev", "prd"]
    error_message = "Repository environments must be a subset in promotion order."
  }

  assert {
    condition     = module.repository["demo-lib"].environments == []
    error_message = "Libraries do not get deployment environments."
  }

  assert {
    condition     = strcontains(module.repository["demo-api"].managed_files[".github/workflows/release.yml"], "java_version: \"17\"")
    error_message = "Repository inputs must override archetype defaults."
  }

  assert {
    condition     = strcontains(module.repository["demo-api"].managed_files[".github/workflows/release.yml"], "needs: [\"build\",\"infra-prd\"]")
    error_message = "Deploy to prd must wait for build and its infrastructure."
  }

  assert {
    condition     = strcontains(module.repository["demo-api"].managed_files[".github/workflows/release.yml"], "needs: [\"build\",\"deploy-uat\"]")
    error_message = "Infrastructure for prd must wait for the uat deployment."
  }

  assert {
    condition     = strcontains(module.repository["demo-lib"].managed_files[".github/workflows/release.yml"], "tags: [\"v*\"]")
    error_message = "Libraries release on version tags."
  }

  assert {
    condition     = strcontains(module.repository["demo-iac"].managed_files[".github/workflows/release.yml"], "infra-uat:\n    needs: [\"infra-dev\"]")
    error_message = "Infrastructure-only repositories chain environments directly."
  }

  assert {
    condition     = contains(module.repository["demo-api"].scaffold_paths, "infrastructure/versions.tf") && contains(module.repository["demo-api"].scaffold_paths, "README.md")
    error_message = "Scaffold must merge shared infrastructure and the rendered README."
  }

  assert {
    condition     = !contains(module.repository["demo-lib"].scaffold_paths, "infrastructure/versions.tf")
    error_message = "Archetypes without infrastructure must not get infrastructure files."
  }
}

run "rejects_unknown_archetype" {
  command = plan

  variables {
    repos = {
      broken = {
        archetype  = "cobol-mainframe"
        owner_team = "core"
      }
    }
  }

  expect_failures = [terraform_data.contract]
}

run "rejects_unknown_input" {
  command = plan

  variables {
    repos = {
      broken = {
        archetype  = "java-service"
        owner_team = "core"
        with       = { not_an_input = "x" }
      }
    }
  }

  expect_failures = [terraform_data.contract]
}

run "rejects_environment_without_account" {
  command = plan

  variables {
    repos = {
      broken = {
        archetype    = "java-service"
        owner_team   = "core"
        environments = ["qa"]
      }
    }
  }

  expect_failures = [terraform_data.contract]
}
