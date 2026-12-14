data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition

  github_repo_full = "${var.github_org}/${var.github_repo}"

  # OIDC トークンの sub の接頭辞。2026-07-15 より後に作ったリポジトリの既定は repo:<組織>@<ID>/<リポジトリ>@<ID>
  oidc_subject_prefix = var.oidc_subject_prefix != "" ? var.oidc_subject_prefix : "repo:${local.github_repo_full}"

  plan_subjects = var.plan_subjects != null ? var.plan_subjects : [
    "${local.oidc_subject_prefix}:pull_request",
    "${local.oidc_subject_prefix}:ref:refs/heads/main",
  ]
  apply_subjects = [for e in var.github_environments : "${local.oidc_subject_prefix}:environment:${e}"]

  # infra リポジトリの環境の state は <github_repo>/<環境>/terraform.tfstate に置く。plan 用のロールの権限もこの接頭辞に絞る
  workload_state_prefix = var.github_repo
}
