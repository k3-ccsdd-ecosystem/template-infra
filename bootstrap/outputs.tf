# アカウント ID を含む値は sensitive にし、apply の表示に出さない。GitHub へは terraform output -raw から直接渡す（README の「AWS と GitHub の連携の準備」）

output "state_bucket_name" {
  description = "Terraform の state の S3 バケット名（アカウント ID を含む）。GitHub の secret TF_STATE_BUCKET に入れる"
  value       = aws_s3_bucket.state.bucket
  sensitive   = true
}

output "plan_role_arn" {
  description = "plan 用のロールの ARN。GitHub のリポジトリの secret AWS_PLAN_ROLE_ARN に入れる"
  value       = aws_iam_role.plan.arn
  sensitive   = true
}

output "apply_role_arn" {
  description = "apply 用のロールの ARN。GitHub の environment の secret AWS_APPLY_ROLE_ARN に入れる"
  value       = aws_iam_role.apply.arn
  sensitive   = true
}

output "region" {
  description = "リージョン。GitHub の変数 AWS_REGION に入れる"
  value       = var.region
}

output "github_environments" {
  description = "apply 用のロールを引き受けられる environment"
  value       = var.github_environments
}

# infra リポジトリは公開なので、バケット名はコードに書かず init の -backend-config で渡す
output "workload_backend_config_example" {
  description = "envs/<環境>/ の backend の設定例"
  value       = <<-EOT
    terraform {
      backend "s3" {
        key          = "${local.workload_state_prefix}/<環境>/terraform.tfstate"
        region       = "${var.region}"
        encrypt      = true
        use_lockfile = true
      }
    }

    # init（バケット名は secret の TF_STATE_BUCKET か、コミットしない backend.hcl から渡す）
    # terraform init -backend-config="bucket=$TF_STATE_BUCKET"
  EOT
}
