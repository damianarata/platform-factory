locals {
  env_names = [for e in var.environments : e.name]
  envs      = { for e in var.environments : e.name => e }

  has_infra = try(var.spec.infrastructure, false)

  build = try(var.spec.build, null) == null ? null : {
    workflow = var.spec.build.workflow
    inputs   = merge(var.spec.build.inputs, { for k, v in var.with : k => v if contains(keys(var.spec.build.inputs), k) })
  }

  deploy = try(var.spec.deploy, null) == null ? null : {
    workflow = var.spec.deploy.workflow
    inputs   = merge(var.spec.deploy.inputs, { for k, v in var.with : k => v if contains(keys(var.spec.deploy.inputs), k) })
  }

  publish = try(var.spec.publish, null) == null ? null : {
    workflow = var.spec.publish.workflow
    inputs   = merge(var.spec.publish.inputs, { for k, v in var.with : k => v if contains(keys(var.spec.publish.inputs), k) })
  }

  stages = [
    for i, env in local.env_names : {
      name = env
      infra_needs = concat(
        local.build == null ? [] : ["build"],
        i == 0 ? [] : [local.deploy == null ? "infra-${local.env_names[i - 1]}" : "deploy-${local.env_names[i - 1]}"],
      )
      deploy_needs = concat(
        local.build == null ? [] : ["build"],
        local.has_infra ? ["infra-${env}"] : (i == 0 ? [] : ["deploy-${local.env_names[i - 1]}"]),
      )
    }
  ]

  template_vars = {
    owner           = var.settings.github_owner
    repo            = var.name
    description     = var.description
    project         = var.project
    archetype       = var.archetype
    owner_team_slug = var.owner_team_slug
    default_branch  = var.settings.default_branch
    workflows_repo  = var.settings.workflows_repository
    workflows_ref   = var.settings.workflows_ref
    branching       = var.branching
    environments    = local.env_names
    has_infra       = local.has_infra
    build           = local.build
    deploy          = local.deploy
    publish         = local.publish
    stages          = local.stages
  }

  managed_files = {
    ".github/workflows/pull-request.yml" = templatefile("${var.templates_path}/stubs/pull-request.yml.tftpl", local.template_vars)
    ".github/workflows/release.yml"      = templatefile("${var.templates_path}/stubs/release.yml.tftpl", local.template_vars)
    ".github/CODEOWNERS"                 = templatefile("${var.templates_path}/stubs/CODEOWNERS.tftpl", local.template_vars)
  }

  shared_common = {
    for f in fileset("${var.archetypes_path}/_shared/common", "**") : f => "${var.archetypes_path}/_shared/common/${f}"
  }

  shared_infrastructure = local.has_infra ? {
    for f in fileset("${var.archetypes_path}/_shared/infrastructure", "**") :
    "infrastructure/${f}" => "${var.archetypes_path}/_shared/infrastructure/${f}"
  } : {}

  own_scaffold = {
    for f in fileset("${var.archetypes_path}/${var.archetype}/scaffold", "**") :
    f => "${var.archetypes_path}/${var.archetype}/scaffold/${f}"
  }

  scaffold_files = {
    for dest, src in merge(local.shared_common, local.shared_infrastructure, local.own_scaffold) :
    trimsuffix(dest, ".tftpl") => endswith(src, ".tftpl") ? templatefile(src, local.template_vars) : file(src)
  }

  environment_variables = merge([
    for e in var.environments : {
      for k, v in merge(
        {
          AWS_ROLE_ARN    = e.apply_role_arn
          AWS_REGION      = e.region
          AWS_ACCOUNT_ID  = e.account_id
          TF_STATE_BUCKET = e.state_bucket
          TF_STATE_KEY    = e.state_key
        },
        e.ecr_repository == "" ? {} : { ECR_REPOSITORY = e.ecr_repository },
        lookup(var.environment_variables, e.name, {}),
      ) : "${e.name}/${k}" => { environment = e.name, name = k, value = v }
    }
  ]...)

  plan_targets = {
    for e in var.environments : e.name => {
      role_arn = e.plan_role_arn
      region   = e.region
      bucket   = e.state_bucket
      key      = e.state_key
    }
  }

  repository_variables = merge(
    var.variables,
    length(var.environments) == 0 ? {} : { PLAN_TARGETS = jsonencode(local.plan_targets) },
  )
}
