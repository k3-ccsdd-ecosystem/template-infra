data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition

  github_repo_full = "${var.github_org}/${var.github_repo}"

  plan_subjects = var.plan_subjects != null ? var.plan_subjects : [
    "repo:${local.github_repo_full}:pull_request",
    "repo:${local.github_repo_full}:ref:refs/heads/main",
  ]
  apply_subjects = [for e in var.github_environments : "repo:${local.github_repo_full}:environment:${e}"]

  # infra リポジトリの環境の state は <github_repo>/<環境>/terraform.tfstate に置く。plan 用のロールの権限もこの接頭辞に絞る
  workload_state_prefix = var.github_repo
}
