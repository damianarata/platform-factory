output "workflows_repository" {
  value = github_repository.workflows.full_name
}

output "archetypes" {
  value = local.archetypes
}
