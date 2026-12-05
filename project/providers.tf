provider "github" {
  owner = var.settings.github_owner
}

provider "aws" {
  alias    = "env"
  for_each = var.aws_accounts

  region = var.settings.aws_region

  assume_role_with_web_identity {
    role_arn                = "arn:aws:iam::${each.value}:role/${local.aws_role_name}"
    session_name            = "platform-factory-${var.project.name}"
    web_identity_token_file = var.web_identity_token_file
  }

  default_tags {
    tags = {
      "managed-by"               = "platform-factory"
      "platform-factory/project" = var.project.name
    }
  }
}
