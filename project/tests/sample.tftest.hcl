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
      for name in [
        "sample-api", "sample-events-handler", "sample-orders", "sample-notifier", "sample-gateway",
        "sample-reports", "sample-ledger", "sample-portal", "sample-base-image", "sample-platform-iac",
        ] : name => {
        apply_role_arn      = "arn:aws:iam::111111111111:role/gh-${name}"
        plan_role_arn       = "arn:aws:iam::111111111111:role/gh-${name}-plan"
        ecr_repository_name = name
        ecr_repository_url  = "111111111111.dkr.ecr.us-east-1.amazonaws.com/${name}"
      }
    }
  }
}

run "sample_project_plans" {
  command = plan

  assert {
    condition     = length(output.repositories) == 11
    error_message = "The sample project must plan all eleven archetypes."
  }
}
