# tflint の設定（core の L304）。AWS の規則のプラグインを版で固定する
# terraform-check（actions の部品）が --config に絶対パスで渡し、envs/<環境>/、modules/<モジュール>/、observability/<モジュール>/、controls/<モジュール>/ ごとに実行する
plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}
