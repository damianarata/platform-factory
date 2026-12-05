output "teams" {
  value = { for k, t in module.team : k => t.slug }
}

output "repositories" {
  value = { for k, r in module.repository : k => r.full_name }
}

output "aws_roles" {
  value = { for env, m in module.aws_environment : env => m.repositories }
}
