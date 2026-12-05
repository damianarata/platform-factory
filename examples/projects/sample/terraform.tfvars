project = {
  name          = "sample"
  description   = "Sample project showing every archetype"
  approver_team = "platform-approvers"
}

aws_accounts = {
  dev = "111111111111"
  uat = "222222222222"
  prd = "333333333333"
}

teams = {
  core = {
    description = "Core service team"
    maintainers = ["octocat"]
    members     = []
  }
  web = {
    description = "Web team"
    maintainers = ["octocat"]
  }
}

repos = {
  sample-api = {
    archetype  = "java-service"
    owner_team = "core"
    with       = { java_version = "21", build_tool = "gradle" }
    environment_variables = {
      dev = { ECS_CLUSTER = "sample-dev", ECS_SERVICE = "sample-api" }
    }
  }
  sample-events-handler = {
    archetype  = "java-lambda"
    owner_team = "core"
  }
  sample-commons = {
    archetype  = "java-library"
    owner_team = "core"
  }
  sample-orders = {
    archetype  = "dotnet-service"
    owner_team = "core"
  }
  sample-notifier = {
    archetype  = "dotnet-lambda"
    owner_team = "core"
  }
  sample-gateway = {
    archetype  = "node-service"
    owner_team = "core"
  }
  sample-reports = {
    archetype          = "python-lambda"
    owner_team         = "core"
    permission_profile = "read-only"
  }
  sample-ledger = {
    archetype  = "go-service"
    owner_team = "core"
  }
  sample-portal = {
    archetype        = "spa-static"
    owner_team       = "web"
    environments     = ["dev", "prd"]
    additional_teams = { core = "pull" }
  }
  sample-base-image = {
    archetype  = "container-image"
    owner_team = "core"
  }
  sample-platform-iac = {
    archetype  = "iac-only"
    owner_team = "core"
    branching  = "tag-release"
  }
}
