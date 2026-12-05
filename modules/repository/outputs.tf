output "full_name" {
  value = github_repository.this.full_name
}

output "name" {
  value = github_repository.this.name
}

output "environments" {
  value = local.env_names
}

output "managed_files" {
  value = local.managed_files
}

output "scaffold_paths" {
  value = sort(keys(local.scaffold_files))
}
