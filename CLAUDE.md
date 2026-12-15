# 構成規約（infra）

この infra リポジトリの成果物と IaC コードの置き場と書き方、雛形と core が持つファイル。段階 7 と段階 8 の skill は、この規約の置き場に書く。

## 1. 層とディレクトリ

| パス | 置くもの |
|---|---|
| `docs/07-nfr/` | 段階 7 の成果物（入力記録 `inputs.md`、非機能要件書 `requirements.md`） |
| `docs/08-infra/` | 段階 8 の成果物（`architecture.md`、`environments.md`、`requests.md`、`pipeline.md`、`deploy.md`、`operation.md`） |
| `gates/` | 判定記録（`gate-<n>.md`）と機械チェックの結果 |
| `envs/<環境>/` | 環境ごとの Terraform のルートモジュール（backend、provider、版の制約、`.terraform.lock.hcl`、モジュールの呼び出し、出力） |
| `modules/<モジュール>/` | 一緒に作り一緒に変えるリソースのまとまり（8-1 のリソース一覧の「モジュール」） |
| `bootstrap/` | AWS 側の最初の準備（state のバケット、plan 用と apply 用のロール、予算アラート）。所有者が手元で apply する独立した stack |

- `<環境>` の名前は小文字・数字・`_`・`-` で、GitHub の environment の名前と同じにする（apply とデプロイの workflow が、環境の名前を environment に使う）
- 8-6 の実装ループは `envs/` と `modules/` だけを変える。`bootstrap/` と `.github/workflows/` は変えない

## 2. Terraform の書き方

### 版

- Terraform は 1.14 以上の 1 系（`required_version = ">= 1.14, < 2.0"`）。CI は 1.14.7 で検査する
- AWS provider は 6 系（`version = ">= 6.0, < 7.0"`）。`.terraform.lock.hcl` はコミットする
- tflint の規則は `.tflint.hcl`（AWS の規則のプラグインを版で固定）

### 環境（`envs/<環境>/`）

- backend は S3 で、`key = "<リポジトリ名>/<環境>/terraform.tfstate"`、`region`、`encrypt = true`、`use_lockfile = true` を書く。`bucket` は書かず、`terraform init -backend-config="bucket=<state のバケット>"` で渡す（CI は secret `TF_STATE_BUCKET`）
- provider の `default_tags` に、タグ `Project`（製品名）、`Environment`（環境の名前）、`ManagedBy = "terraform"`、`Stack = "envs/<環境>"` を付ける
- 環境の値はコードに書く（`locals` か、モジュールの引数）

### AWS に送る文字列

- AWS に送るリソースの引数の文字列（`description`、`name`、タグの値など）は ASCII で書く。変数の `description` とコメントは対象外で、日本語で書いてよい
- AWS の API は一部の引数で ASCII 以外の文字を拒む（例: EC2 のセキュリティグループとルールの `description` は `InvalidParameterValue`）。validate、tflint、plan では見つからず、apply で失敗する。CI では検査しないため、実装とレビューで守る（core の L325）

### デプロイの workflow が読む出力

`envs/<環境>/` は、次の名前の `output` を持つ（デプロイの型が FE を S3 と CloudFront、BE を EC2 に置く型のとき）。

| 出力の名前 | 値 | 読む job |
|---|---|---|
| `fe_bucket_name` | FE の配信元の S3 バケット名 | `deploy-fe` |
| `fe_distribution_id` | FE の CloudFront の配信の ID | `deploy-fe` |
| `fe_url` | FE の URL（`https://` で始める） | `smoke` |
| `be_url` | BE の URL（`https://` で始める）。FE のビルドの `VITE_API_BASE_URL` にも使う | `read-outputs`（`build-fe` へ渡す）、`smoke` |
| `be_instance_id` | BE の EC2 のインスタンスの ID | `deploy-be` |
| `be_artifact_bucket_name` | BE の配布物を置く S3 バケット名 | `deploy-be` |

- 8-2 の「疎通の確認」の表の「URL の出力」には、この表の URL の出力（`fe_url`、`be_url`）を書く
- BE のインスタンスは、Systems Manager の管理対象（SSM Agent と `AmazonSSMManagedInstanceCore`）、AWS CLI、Node.js 24、`be_artifact_bucket_name` の読み取りの権限、systemd のユニット `app`（作業ディレクトリ `/opt/app/current`、起動 `node dist/server.js`、設定値 `PORT`・`CORS_ORIGIN`・`DATABASE_PATH`）を持つ。データベースのファイルは `/opt/app/releases/` の外に置く
- デプロイは、配布物を `/opt/app/releases/<コミット>/` に展開し、`/opt/app/current` を向け替えて `app` を再起動する（actions の部品 `deploy-ec2-ssm`）
- `be_url` は秘密でない値にする（アカウント ID を含めない）。job `read-outputs` が job の出力で `build-fe` へ渡し、伏せた値を含む出力は渡らない
- BE の配布物は、x86_64 の runner で依存を入れて作る。インスタンスの CPU の種類が違うと、ネイティブの依存を含む配布物は動かない
- fe と be のリポジトリは公開にする（ビルドの job が認証情報なしで取り出す）

### 秘密の値

- 秘密の値を、変数の既定値、`locals`、出力に書かない。秘密の変数と出力には `sensitive = true` を付ける（plan の表示から伏せる。state には残る）
- コミットしない値は、手元では `terraform.tfvars`、CI では secret から `TF_VAR_<名前>` で渡す。`*.tfvars`、`*.tfplan`、`.terraform/`、`backend.hcl` はコミットせず読まない
- アカウント ID、バケット名、ロールの ARN を成果物とコードに書かない

## 3. コマンド

IaC コードを変えたら、リポジトリのルートで次を合格させてからコミットする。plan のほかは認証情報が要らない。

| コマンド | 確かめること |
|---|---|
| `terraform fmt -check -recursive envs modules` | 整形 |
| `terraform -chdir=envs/<環境> init -backend=false` → `terraform -chdir=envs/<環境> validate` | 構文と参照 |
| `tflint --init` → 環境ごとに `tflint --chdir=envs/<環境> --config=../../.tflint.hcl --call-module-type=local` → モジュールごとに `tflint --chdir=modules/<モジュール> --config=../../.tflint.hcl` | tflint の規則（CI の `terraform-check` と同じ単位。core の L324） |
| `terraform -chdir=envs/<環境> plan`（所有者の認証情報で、backend を初期化した後） | 変更の内容 |

- `terraform apply` と `terraform destroy` は Claude が実行しない。apply は main へのマージの後に、environment の承認の後の workflow `apply` が行う
- 段階の起動は `.ccsdd/scripts/run-stage.sh`、機械チェックは `.ccsdd/gate-checker/dist/gate-check.mjs`（README の「製品リポジトリの作り方」）

## 4. 雛形と core が持つファイル

構成規約、`bootstrap/`、CI・ruleset の定義は雛形が持ち、AI 設定と工程の資材は core が配る。変更は雛形（template-infra）か core へ Issue で依頼する。

- 雛形のリポジトリ: https://github.com/k3-ccsdd-ecosystem/template-infra
- 雛形: `CLAUDE.md`、`.gitignore`、`.gitattributes`、`.tflint.hcl`、`.github/`、`bootstrap/`
- core の配布物: `.claude/`、`.ccsdd/`（`runs/` と `inputs/` を除く）、`core.lock`
- 取り出した入力: `.ccsdd/inputs/`
