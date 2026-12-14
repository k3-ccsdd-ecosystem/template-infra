# apply の後に backend.tf へ写し、terraform init -migrate-state で state を S3 へ移す（README の「AWS と GitHub の連携の準備」）
# バケット名はアカウント ID を含むので書かない。init の -backend-config="bucket=..." で渡す
# region は terraform.tfvars の region と揃える（backend の設定には変数を使えない）
terraform {
  backend "s3" {
    key          = "bootstrap/terraform.tfstate"
    region       = "ap-northeast-1"
    encrypt      = true
    use_lockfile = true
  }
}
