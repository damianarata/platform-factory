terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

variable "environment" {
  type = string
}

variable "github_owner" {
  type = string
}

variable "role_prefix" {
  type = string
}

variable "state_bucket" {
  type = string
}

variable "repositories" {
  type = map(object({
    ecr                      = bool
    managed_policy_arns      = list(string)
    permissions_boundary_arn = optional(string)
  }))
}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  partition         = data.aws_partition.current.partition
  oidc_host         = "token.actions.githubusercontent.com"
  oidc_provider_arn = "arn:${local.partition}:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/${local.oidc_host}"
  state_bucket_arn  = "arn:${local.partition}:s3:::${var.state_bucket}"
  ecr_repositories  = { for name, r in var.repositories : name => r if r.ecr }

  policy_attachments = merge([
    for name, r in var.repositories : {
      for arn in r.managed_policy_arns : "${name}|${arn}" => { repository = name, policy_arn = arn }
    }
  ]...)
}

data "aws_iam_policy_document" "apply_trust" {
  for_each = var.repositories

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["repo:${var.github_owner}/${each.key}:environment:${var.environment}"]
    }
  }
}

data "aws_iam_policy_document" "plan_trust" {
  for_each = var.repositories

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["repo:${var.github_owner}/${each.key}:pull_request"]
    }
  }
}

data "aws_iam_policy_document" "apply" {
  for_each = var.repositories

  statement {
    sid       = "StateList"
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket_arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${each.key}/*"]
    }
  }

  statement {
    sid       = "StateObjects"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${local.state_bucket_arn}/${each.key}/*"]
  }

  dynamic "statement" {
    for_each = each.value.ecr ? [1] : []

    content {
      sid       = "EcrAuth"
      actions   = ["ecr:GetAuthorizationToken"]
      resources = ["*"]
    }
  }

  dynamic "statement" {
    for_each = each.value.ecr ? [1] : []

    content {
      sid = "EcrPush"
      actions = [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:CompleteLayerUpload",
        "ecr:DescribeImages",
        "ecr:GetDownloadUrlForLayer",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart",
      ]
      resources = [aws_ecr_repository.this[each.key].arn]
    }
  }
}

resource "aws_iam_role" "apply" {
  for_each = var.repositories

  name                 = "${var.role_prefix}-${each.key}-${var.environment}"
  assume_role_policy   = data.aws_iam_policy_document.apply_trust[each.key].json
  permissions_boundary = each.value.permissions_boundary_arn
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "apply" {
  for_each = var.repositories

  name   = "platform-factory-delivery"
  role   = aws_iam_role.apply[each.key].id
  policy = data.aws_iam_policy_document.apply[each.key].json
}

resource "aws_iam_role_policy_attachment" "apply" {
  for_each = local.policy_attachments

  role       = aws_iam_role.apply[each.value.repository].name
  policy_arn = each.value.policy_arn
}

resource "aws_iam_role" "plan" {
  for_each = var.repositories

  name                 = "${var.role_prefix}-${each.key}-${var.environment}-plan"
  assume_role_policy   = data.aws_iam_policy_document.plan_trust[each.key].json
  permissions_boundary = each.value.permissions_boundary_arn
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "plan" {
  for_each = var.repositories

  role       = aws_iam_role.plan[each.key].name
  policy_arn = "arn:${local.partition}:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_ecr_repository" "this" {
  for_each = local.ecr_repositories

  name                 = each.key
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}

resource "aws_ecr_lifecycle_policy" "this" {
  for_each = local.ecr_repositories

  repository = aws_ecr_repository.this[each.key].name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep the last 50 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 50
      }
      action = { type = "expire" }
    }]
  })
}

output "repositories" {
  value = {
    for name, _ in var.repositories : name => {
      apply_role_arn      = aws_iam_role.apply[name].arn
      plan_role_arn       = aws_iam_role.plan[name].arn
      ecr_repository_name = try(aws_ecr_repository.this[name].name, "")
      ecr_repository_url  = try(aws_ecr_repository.this[name].repository_url, "")
    }
  }
}
