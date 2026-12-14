variable "region" {
  description = "リソースを作るリージョン。backend.tf の region と、GitHub の変数 AWS_REGION にもこの値を使う"
  type        = string
  default     = "ap-northeast-1"
}

variable "name_prefix" {
  description = "リソース名の接頭辞。state のバケット名は <name_prefix>-tfstate-<アカウント ID>-<リージョン>、予算名は <name_prefix>-monthly になる"
  type        = string

  validation {
    # バケット名の規則（小文字・数字・ハイフン）と 63 文字の上限に収めるため
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,19}$", var.name_prefix))
    error_message = "name_prefix は小文字・数字・ハイフンの 1〜20 文字で、先頭は小文字か数字にする。"
  }
}

variable "github_org" {
  description = "OIDC で AWS を使う GitHub の組織（またはユーザー）"
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9-]*$", var.github_org))
    error_message = "github_org は英数字とハイフンにする。"
  }
}

variable "github_repo" {
  description = "OIDC で AWS を使う GitHub のリポジトリ（組織名を含めない。例: <製品>-infra）。ロール名と state の key の接頭辞にも使う"
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+$", var.github_repo))
    error_message = "github_repo は英数字と _.- にする（組織名と / を含めない）。"
  }
}

variable "oidc_subject_prefix" {
  description = "GitHub の OIDC トークンの sub の接頭辞。gh api repos/<組織>/<リポジトリ>/actions/oidc/customization/sub --jq .sub_claim_prefix の値（例: repo:<組織>@<ID>/<リポジトリ>@<ID>）。空のときは repo:<github_org>/<github_repo>"
  type        = string
  default     = ""

  validation {
    condition     = var.oidc_subject_prefix == "" || can(regex("^repo:[^:*\\s]+$", var.oidc_subject_prefix))
    error_message = "oidc_subject_prefix は repo: で始め、: とワイルドカード（*）と空白を含めない（:pull_request などを後ろに付けて StringEquals で比べるため）。"
  }
}

variable "github_environments" {
  description = "apply 用のロールを引き受けられる GitHub の environment の名前（envs/<環境> と同じ名前）"
  type        = list(string)

  validation {
    condition     = length(var.github_environments) > 0 && alltrue([for e in var.github_environments : can(regex("^[a-z0-9][a-z0-9_-]*$", e))])
    error_message = "github_environments は 1 つ以上で、各要素は小文字・数字・_・- にする（envs/<環境> の名前と同じ）。"
  }
}

variable "plan_subjects" {
  description = "plan 用のロールを引き受けられる OIDC トークンの sub。null のときは <oidc_subject_prefix>:pull_request と <oidc_subject_prefix>:ref:refs/heads/main"
  type        = list(string)
  default     = null

  validation {
    condition     = var.plan_subjects == null || alltrue([for s in coalesce(var.plan_subjects, []) : startswith(s, "repo:") && !strcontains(s, "*")])
    error_message = "plan_subjects の各要素は repo: で始め、ワイルドカード（*）を含めない（StringEquals で比べるため）。"
  }
}

variable "create_oidc_provider" {
  description = "GitHub Actions 用の OIDC プロバイダ（token.actions.githubusercontent.com）をこの stack で作るか。false はアカウントに既にあるものを参照する（同じ URL のプロバイダはアカウントに 1 つ）"
  type        = bool
  default     = false
}

variable "budget_limit_usd" {
  description = "月額の予算（USD）。対象はアカウント全体"
  type        = number
  default     = 15

  validation {
    condition     = var.budget_limit_usd > 0
    error_message = "budget_limit_usd は 0 より大きくする。"
  }
}

variable "budget_email" {
  description = "予算アラートの通知先のメールアドレス。terraform.tfvars（コミットしない）で渡す"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.budget_email))
    error_message = "budget_email はメールアドレスの形にする。"
  }
}
