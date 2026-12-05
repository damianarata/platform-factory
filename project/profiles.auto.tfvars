environment_profiles = {
  default = {
    dev = { reviewers = "none" }
    uat = { reviewers = "owner" }
    prd = { reviewers = "approvers", prevent_self_review = true }
  }
  strict = {
    dev = { reviewers = "owner" }
    uat = { reviewers = "approvers" }
    prd = { reviewers = "approvers", wait_timer = 15 }
  }
}

permission_profiles = {
  default = {
    managed_policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  }
  read-only = {
    managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
  }
}
