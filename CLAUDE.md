# 構成規約（infra）

この infra リポジトリの成果物と IaC コードの置き場と書き方、雛形と core が持つファイル。段階 7〜12 の skill は、この規約の置き場に書く。

## 1. 層とディレクトリ

| パス | 置くもの |
|---|---|
| `docs/07-nfr/` | 段階 7 の成果物（入力記録 `inputs.md`、非機能要件書 `requirements.md`） |
| `docs/08-infra/` | 段階 8 の成果物（`architecture.md`、`environments.md`、`requests.md`、`pipeline.md`、`deploy.md`、`operation.md`） |
| `docs/09-observability/` | 段階 9 の成果物（`operations.md`、`sli.md`、`alerts.md`、`requests.md`、`runbook.md`、`alert-tests.md`） |
| `docs/10-system-test/` | 段階 10 の成果物（入力記録 `inputs.md`、`integration.md`、`load.md`、`integration-results.md`、`load-results.md`、`defects.md`）と試験のスクリプト（`integration.js`、`load/TST-<n>.js`） |
| `docs/11-security-cost/` | 段階 11 の成果物（`threats.md`、`countermeasures.md`、`cost.md`、`decisions.md`、`requests.md`、`retest.md`、`evaluation.md`） |
| `.trivyignore.yaml` | 脆弱性スキャンの除外（11-4。「脆弱性スキャンの除外（段階 11）」） |
| `docs/12-release/` | 段階 12 の成果物（リリース計画 `plan.md`、リリース記録 `release-record.md`） |
| `gates/` | 判定記録（`gate-<n>.md`）と機械チェックの結果 |
| `envs/<環境>/` | 環境ごとの Terraform のルートモジュール（backend、provider、版の制約、`.terraform.lock.hcl`、モジュールの呼び出し、出力） |
| `modules/<モジュール>/` | 一緒に作り一緒に変えるリソースのまとまり（8-1 のリソース一覧の「モジュール」） |
| `observability/<モジュール>/` | 監視の SaaS（New Relic）のリソースのまとまり（9-2 の SLI 定義と 9-3 のアラート一覧の「モジュール」） |
| `controls/<モジュール>/` | 段階 11 の新しいリソース（予算アラートと、段階 8 の構成に無い対策のリソース）のまとまり（11-2 の対策一覧と 11-3 の予算アラートの「置き場」） |
| `bootstrap/` | AWS 側の最初の準備（state のバケット、plan 用と apply 用のロール、予算アラート）。所有者が手元で apply する独立した stack |

- `<環境>` の名前は小文字・数字・`_`・`-` で、GitHub の environment の名前と同じにする（apply とデプロイの workflow が、環境の名前を environment に使う）
- 8-6 の実装ループは `envs/` と `modules/` だけを変える。`bootstrap/` と `.github/workflows/` は変えない
- 9-6 の実装ループは `observability/`、`envs/`、`modules/`（BE のホストの計装の分だけ）を変える。`bootstrap/` と `.github/workflows/` は変えない
- 10-2・10-3 は `docs/10-system-test/` だけを変える。試験は workflow `system-test` が行う（「k6 のスクリプトの決まり（段階 10）」）
- `observability/<モジュール>/` は、`envs/<環境>/` から `module` で呼ぶ（別の root にせず、同じ state に入れる）。`modules/` の直下は 8-1 のリソース一覧と照合するため、監視のモジュールを `modules/` に置かない（core の L335）
- 11-6 の実装ループは `controls/`、`envs/`、段階 8・9 のモジュール（`modules/`、`observability/`。既存のリソースの設定を変える対策の分だけ）を変える。`bootstrap/` と `.github/workflows/` は変えない。`.trivyignore.yaml` は 11-4 が書く
- `controls/<モジュール>/` は、`envs/<環境>/` から `module` で呼ぶ（同じ root と同じ state）。`modules/` と `observability/` の直下は段階 8・9 の成果物と照合するため、段階 11 の新しいリソースを置かない（core の L363）。`controls/` が無くても CI、apply、脆弱性スキャンは動く（段階 11 の前の雛形から作ったリポジトリは、追従で `controls/.gitkeep` を写さず、11-6 が最初のモジュールを足すときに `controls/` ができる。README の「core への追従」）
- 12-1・12-3 は `docs/12-release/` だけを変える。デプロイは所有者が起動・承認する workflow `deploy` が行い、12-3 は実行の名前 `deploy <環境>` で実行を見分けて結果を読む（core の L378）

## 2. Terraform の書き方

### 版

- Terraform は 1.14 以上の 1 系（`required_version = ">= 1.14, < 2.0"`）。CI は 1.14.7 で検査する
- AWS provider は 6 系（`version = ">= 6.0, < 7.0"`）。`.terraform.lock.hcl` はコミットする
- New Relic provider（段階 9）は `newrelic/newrelic` の `version = ">= 3.102, < 4.0"`。`.terraform.lock.hcl` に AWS provider と同じプラットフォームの hash を入れてコミットする（`terraform -chdir=envs/<環境> providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=windows_amd64`）
- tflint の規則は `.tflint.hcl`（AWS の規則のプラグインを版で固定）

### 環境（`envs/<環境>/`）

- backend は S3 で、`key = "<リポジトリ名>/<環境>/terraform.tfstate"`、`region`、`encrypt = true`、`use_lockfile = true` を書く。`bucket` は書かず、`terraform init -backend-config="bucket=<state のバケット>"` で渡す（CI は secret `TF_STATE_BUCKET`）
- provider の `default_tags` に、タグ `Project`（製品名）、`Environment`（環境の名前）、`ManagedBy = "terraform"`、`Stack = "envs/<環境>"` を付ける
- 環境の値はコードに書く（`locals` か、モジュールの引数）

### AWS に送る文字列

- AWS に送るリソースの引数の文字列（`description`、`name`、タグの値など）は ASCII で書く。変数の `description` とコメントは対象外で、日本語で書いてよい
- AWS の API は一部の引数で ASCII 以外の文字を拒む（例: EC2 のセキュリティグループとルールの `description` は `InvalidParameterValue`）。validate、tflint、plan では見つからず、apply で失敗する。CI では検査しないため、実装とレビューで守る（core の L325）

### 監視（段階 9）

- New Relic の provider のブロック（`envs/<環境>/`）に認証の値（アカウント ID、キー、リージョン）を書かない。plan と apply の job が、環境変数 `NEW_RELIC_API_KEY`・`NEW_RELIC_ACCOUNT_ID`・`NEW_RELIC_REGION` で渡す（README の「New Relic の準備」）
- アカウント ID は GitHub の secret `NEW_RELIC_ACCOUNT_ID` から読む。GitHub の変数に置かない（変数は実行のログで自動では伏せられず、step の見出しに値が出る。core の L337）。User キーのパラメータ名とリージョンは変数 `NEW_RELIC_API_KEY_PARAMETER`・`NEW_RELIC_REGION`
- `observability/<モジュール>/` は `required_providers` に `newrelic = { source = "newrelic/newrelic" }` を書き、provider のブロックを持たない
- リソースは、アラート条件が `newrelic_nrql_alert_condition`、通知が `newrelic_notification_destination`・`newrelic_notification_channel`・`newrelic_workflow`、ダッシュボードが `newrelic_one_dashboard`（D31）
- 次の変数を `envs/<環境>/` で宣言し、監視のモジュールに渡す

| 変数 | 型と既定値 | CI での渡し方 |
|---|---|---|
| `alert_email` | `string`、`sensitive = true`、既定値なし | secret `ALERT_EMAIL` → `TF_VAR_alert_email` |
| `alert_test_thresholds` | `map(number)`（`ALT` の ID → しきい値）、既定値 `{}` | 変数 `ALERT_TEST_THRESHOLDS`（無ければ `{}`）→ `TF_VAR_alert_test_thresholds` |

- `alert_email` は通知先のメールアドレス。`alert_test_thresholds` は発報試験でしきい値を一時的に変える値で、各アラート条件のしきい値を `lookup(var.alert_test_thresholds, "ALT-<n>", <アラート一覧のしきい値>)` にする（コードを変えずに試験する。core の L338）
- 変数を宣言していないリポジトリ（段階 9 の前）では、Terraform は `TF_VAR_` の環境変数を読まず、plan は変わらない

### アラート条件の作り方（段階 9）

- 各 `newrelic_nrql_alert_condition` は、集計の窓（`aggregation_window`）を 9-3 のアラート一覧の「評価の窓」の秒数にし、しきい値の期間（`critical.threshold_duration`）を同じ値、`threshold_occurrences = "all"` にする（1 つの窓で判定する）。データの無い集計の窓はしきい値の期間のタイマーを戻すため、既定の 60 秒の窓を並べると、データが 1 分ごとに届かない計測元で発報しない（core の L387）
- 集計の方法は、すべての条件で `aggregation_method = "event_timer"` にし、集計のタイマー（`aggregation_timer`）を評価の窓の秒数にする（1200 を超えるときは 1200）。計測元ごとに方法を分けない（core の L387）
- NRQL は 9-2 の SLI 定義の「計測方法」から作り、SLI と同じ値を返す範囲で形が違ってよい
  - 件数を数える条件は、対象を選ぶ条件だけを `WHERE` に置き、数える条件を `filter(count(*), WHERE …)` に入れる（例: `SELECT filter(count(*), WHERE result != 'SUCCESS') FROM SyntheticCheck WHERE monitorName = '<名前>'`）。`count()` は一致が無い窓で 0 を返さず、条件が回復しない（core の L388）
  - SLI の NRQL が期間（`SINCE`）で値の意味を決めているとき（例: 当月の累計）は、`SINCE` を外した窓の中の合計に置き換えず、同じ値を返すイベントを使う。当月のデータ取り込み量は `SELECT latest(GigabytesIngested) FROM NrMTDConsumption WHERE productLine = 'DataPlatform'`（core の L389）
- アラートのポリシー（`newrelic_alert_policy`）は `incident_preference = "PER_CONDITION"`（1 条件に 1 イシュー）にする。既定の `PER_POLICY` では、1 つのイシューが開いている間に別の条件が発報しても同じイシューに足され、開いたときの通知が届かない。`PER_CONDITION_AND_TARGET` にしない（core の L391）

### BE のホストのライセンスキー（段階 9）

- ライセンスキー（APM と Infrastructure エージェント用）は、所有者が SSM Parameter Store の SecureString `/newrelic/license-key` に置く。パラメータ名は BE のホストのモジュールのコード（`locals`）に書く
- Terraform はパラメータを作らず、値を読むデータソース（`aws_ssm_parameter`）を使わない（state に値を入れない。core の L336）
- BE のホストは、ユニット `app` の起動の前に root でパラメータを読み（インスタンスのロールで `aws ssm get-parameter --with-decryption`）、`/run` の下の root だけが読めるファイル（mode `0600`）に `NEW_RELIC_LICENSE_KEY=<値>` を書き、`app` の `EnvironmentFile=` で渡す。`/run` は再起動で消えるため、起動のたびに読み直す
- インスタンスのロールに、そのパラメータの ARN だけに絞った `ssm:GetParameter` を足す
- ユニット `app` の起動の引数は `--import newrelic/esm-loader.mjs -r newrelic` にする（`node --import newrelic/esm-loader.mjs -r newrelic dist/server.js`）。`--import` はモジュールの読み込みのフックを登録するだけで、エージェントの本体は `-r newrelic` がアプリより先に読み込む（core の L383）
- BE のホストの `aws_instance` に `user_data_replace_on_change = true` を置き、ユーザーデータ（ユニットを作る）が変わったらホストを入れ替える。既定では `user_data` の変更は停止と起動で反映され、ユーザーデータは初回の起動でだけ実行されるため、ユニットの変更が届かない。BE のデータ用のボリュームの `aws_volume_attachment` に `stop_instance_before_detaching = true` を置く。入れ替えでボリュームを古いホストから切り離し、マウントしたままの切り離しは止まることがある（core の L384）
- BE のデータ用のボリューム（`aws_ebs_volume`）の `availability_zone` は、BE のサブネットの AZ（ネットワークのモジュールの出力か `data "aws_subnet"`）から取り、`aws_instance` の属性（`aws_instance.<名前>.availability_zone`）から取らない。ホストを入れ替える plan では、ホストの属性が apply まで決まらず、ボリュームも置き換え（データの消失）になる（core の L509）
- ホストを入れ替える apply の後は、入れ替えたホストが配布物を持たないため、所有者が 8-8 の稼働記録のデプロイの実行を再実行（Re-run all jobs）して承認する。(a) 8-8 のデプロイの実行から 30 日を過ぎた、(b) 8-8 のデプロイの後に、デプロイの workflow が読む出力を足した・変えた、のどちらかに当たるときは、再実行でなく、8-7 から新しいデプロイの実行でやり直し、8-8 を記録し直して段階 8 を再判定する（core の L385）
- BE のホストの Node.js は 24.20.0 以上にする。24.15.0〜24.19.0 と 26.0.0〜26.7.0 は、エージェントの読み込みで異常終了する（core の L386）
- 起動の形（`NEW_RELIC_APP_NAME`、ログの転送）と、ユーザーデータを変える Issue の apply の順は、`.ccsdd/docs/reference/process/stages/stage-09.md` の「計装の分担」にある

### デプロイの workflow が読む出力

`envs/<環境>/` は、次の名前の `output` を持つ（デプロイの型が FE を S3 と CloudFront、BE を EC2 に置く型のとき）。

| 出力の名前 | 値 | 読む job |
|---|---|---|
| `fe_bucket_name` | FE の配信元の S3 バケット名 | `deploy-fe` |
| `fe_distribution_id` | FE の CloudFront の配信の ID | `deploy-fe` |
| `fe_url` | FE の URL（`https://` で始める） | `smoke`、workflow `system-test` の `read-outputs`（試験の `FE_URL`） |
| `be_url` | BE の URL（`https://` で始める）。FE のビルドの `VITE_API_BASE_URL` にも使う | `read-outputs`（`build-fe` へ渡す）、`smoke`、workflow `system-test` の `read-outputs`（試験の `BE_URL`） |
| `be_instance_id` | BE の EC2 のインスタンスの ID | `deploy-be` |
| `be_artifact_bucket_name` | BE の配布物を置く S3 バケット名 | `deploy-be` |
| `browser_application_id` | ブラウザのアプリ（`newrelic_browser_application`）のアプリケーション ID（段階 9） | `read-outputs`（`build-fe` の `VITE_NEW_RELIC_APPLICATION_ID` へ） |
| `browser_license_key` | ブラウザエージェントのライセンスキー（段階 9） | `read-outputs`（`build-fe` の `VITE_NEW_RELIC_LICENSE_KEY` へ） |

- 8-2 の「疎通の確認」の表の「URL の出力」には、この表の URL の出力（`fe_url`、`be_url`）を書く
- ブラウザの 2 つの出力は、両方を宣言するか、どちらも宣言しない。宣言しない環境（段階 9 の前）では、`build-fe` はこの 2 つの環境変数を渡さず、fe はブラウザエージェントを初期化しない（template-fe の構成規約）
- ブラウザの値に New Relic のアカウント ID（`accountID`）と `trustKey` を含めない。ブラウザエージェントはこの 2 つが無くても初期化でき、無いと AJAX の分散トレーシングのヘッダーが付かないだけ。ブラウザの値は公開の配信物に入る（core の L336）
- BE のインスタンスは、Systems Manager の管理対象（SSM Agent と `AmazonSSMManagedInstanceCore`）、AWS CLI、Node.js 24（24.20.0 以上。「BE のホストのライセンスキー」）、`be_artifact_bucket_name` の読み取りの権限、systemd のユニット `app`（作業ディレクトリ `/opt/app/current`、起動 `node dist/server.js`、設定値 `PORT`・`CORS_ORIGIN`・`DATABASE_PATH`）を持つ。データベースのファイルは `/opt/app/releases/` の外に置く
- BE のインスタンスの `aws_instance` に `lifecycle { ignore_changes = [ami] }` を置き、作った後の AMI の変化ではホストを入れ替えない。AMI を最新の AMI を指す公開のパラメータから取ると、新しい AMI の公開の後の関係の無い apply でホストが入れ替わり、デプロイの実行の再実行まで BE が止まる。ホストを作るとき（ユーザーデータの変更で入れ替えるときを含む）は、その時点の設定の AMI で作られる（core の L392）
- デプロイは、配布物を `/opt/app/releases/<コミット>/` に展開し、`/opt/app/current` を向け替えて `app` を再起動する（actions の部品 `deploy-ec2-ssm`）
- `be_url` は秘密でない値にする（アカウント ID を含めない）。job `read-outputs` が job の出力で `build-fe` へ渡し、伏せた値を含む出力は渡らない
- BE の配布物は、x86_64 の runner で依存を入れて作る。インスタンスの CPU の種類が違うと、ネイティブの依存を含む配布物は動かない
- fe と be のリポジトリは公開にする（ビルドの job が認証情報なしで取り出す）

### 秘密の値

- 秘密の値を、変数の既定値、`locals`、出力に書かない。秘密の変数と出力には `sensitive = true` を付ける（plan の表示から伏せる。state には残る）
- コミットしない値は、手元では `terraform.tfvars`、CI では secret から `TF_VAR_<名前>` で渡す。`*.tfvars`、`*.tfplan`、`.terraform/`、`backend.hcl` はコミットせず読まない
- アカウント ID、バケット名、ロールの ARN を成果物とコードに書かない
- New Relic のキーとアカウント ID、通知先のメールアドレスを成果物とコードに書かない（SSM のパラメータ名と、変数・secret の名前だけを書く）

## 3. k6 のスクリプトの決まり（段階 10）

段階 10 の試験のスクリプト（`docs/10-system-test/integration.js`、`docs/10-system-test/load/TST-<n>.js`）は、workflow `system-test` の job `check`（承認の前）で actions の部品 `k6-run` が検査し、違反があれば試験を実行しない。決まりの正は `.ccsdd/docs/reference/process/stages/stage-10.md` の「試験のツールとスクリプト」「試験のデータ」「負荷の上限」、検査の項目は actions の README の「`k6-run` の検査」にある。

- モジュール: k6 の組み込みのモジュール（`k6`、`k6/http` など）だけを import する。URL、ファイル、拡張（`k6/x/`）のモジュールを import しない
- 環境変数: 稼働環境の URL と実行の ID は `__ENV.FE_URL`、`__ENV.BE_URL`、`__ENV.RUN_ID` で受け取り、スクリプトに書かない
- 合否: 要求と check にタグ `tst`（値は `TST` の ID）を付け、`options.thresholds` に `checks{tst:<ID>}` の `rate==1` を置く
- `handleSummary` を使わない（語も書かない）。結果は部品が k6 の終了コードと要約から読む
- executor: `integration.js` は `shared-iterations` か `per-vu-iterations` で 1 VU・1 反復。`load/TST-<n>.js` は 1 つのシナリオだけで、`constant-arrival-rate` か `shared-iterations`。`load/TST-<n>.js` は `http_reqs` に `count<=<総リクエスト数の上限>` と `abortOnFail: true` のしきい値を置く
- ブラウザのシナリオ: 計測の NRQL の `FROM` が New Relic のブラウザエージェントのイベント（`PageView`、`PageViewTiming`、`PageAction`、`BrowserInteraction`、`AjaxRequest`、`JavaScriptError`、`UserAction`）の SLI の `load/TST-<n>.js` は、scenario の options に `browser: { type: 'chromium' }` を置く
  - 反復ごとに、`k6/browser` で `__ENV.FE_URL` の画面を開き、その後に、タグ `tst` を付けた目印の `k6/http` の要求を 1 回送る。ブラウザの要求には、タグ `tst` が付かない
  - 画面の表示と目印の要求の応答を、タグ `tst` を付けた check で確かめる
  - ブラウザの要求は `http_reqs` に入らないので、反復の数と目印の要求の数の和を `load.md` の「上限」の総リクエスト数以下にする。この和と、スクリプトがこの形かは、部品 `k6-run` が検査しない
- 時間: `load/TST-<n>.js` は `duration`（`shared-iterations` では `maxDuration`）と `gracefulStop` を明示し、その和を `load.md` の「上限」の時間以下にする（省くと既定の `gracefulStop` 30 秒と `maxDuration` 10 分が足される）
- データ: 作るデータの名前にマーカー `ccsdd-test <RUN_ID>` を含め、作ったデータに対して相対で確かめ、終わりに作ったデータだけを消す。消す操作が契約（4-5）に無ければ残し、シナリオの「確かめること」（負荷試験は「負荷」）に書く
- 手元で k6 を実行しない（配布する settings が拒否する）。検査は job `check` が行う

## 4. 脆弱性スキャンの除外（段階 11）

CI の job `security-scan`（actions の部品 `trivy-scan`）は、IaC（`envs/`、`modules/`、`observability/`、`controls/`）の設定と、7-2 の入力記録の fe と be の固定先の `package-lock.json` を検査する。判定記録 `gates/gate-11.md` が木にあれば、リポジトリのルートの `.trivyignore.yaml` に無い指摘で失敗する。決まりの正は `.ccsdd/docs/reference/process/stages/stage-11.md` の「脆弱性スキャン」、形の検査は actions の README の「除外（`.trivyignore.yaml`）の形」にある。

- 種類は `misconfigurations` と `vulnerabilities` だけを使う
- `id` は Trivy の短い形（`AWS-0095`。`AVD-` を付けない）か `CVE-<年>-<番号>`・`GHSA-…`
- `statement` は `THR-<n>` で始め、判断（受容か見送り）と決めた人を書く。「: 」を含めるなら値の全体を引用符で囲む
- `expired_at` は 11-4 の「次の見直し」の日を、引用符なしの `YYYY-MM-DD` で書く。期限を過ぎると CI が失敗する
- `paths` はリポジトリのルートからのパス（例: `modules/network/main.tf`、lock ファイルは `fe/package-lock.json`・`be/package-lock.json`）

## 5. コマンド

IaC コードを変えたら、リポジトリのルートで次を合格させてからコミットする。plan のほかは認証情報が要らない。

| コマンド | 確かめること |
|---|---|
| `terraform fmt -check -recursive envs modules observability controls`（無いディレクトリは省く） | 整形 |
| `terraform -chdir=envs/<環境> init -backend=false` → `terraform -chdir=envs/<環境> validate` | 構文と参照 |
| `tflint --init` → 環境ごとに `tflint --chdir=envs/<環境> --config=../../.tflint.hcl --call-module-type=local` → モジュールごとに `tflint --chdir=modules/<モジュール> --config=../../.tflint.hcl`（監視のモジュールは `--chdir=observability/<モジュール>`、段階 11 のモジュールは `--chdir=controls/<モジュール>`） | tflint の規則（CI の `terraform-check` と同じ単位。core の L324） |
| `terraform -chdir=envs/<環境> plan`（所有者の認証情報で、backend を初期化した後） | 変更の内容 |

- `terraform apply` と `terraform destroy` は Claude が実行しない。apply は main へのマージの後に、environment の承認の後の workflow `apply` が行う
- 段階の起動は `.ccsdd/scripts/run-stage.sh`、機械チェックは `.ccsdd/gate-checker/dist/gate-check.mjs`（README の「製品リポジトリの作り方」）

## 6. 雛形と core が持つファイル

構成規約、`bootstrap/`、CI・ruleset の定義は雛形が持ち、AI 設定と工程の資材は core が配る。変更は雛形（template-infra）か core へ Issue で依頼する。

- 雛形のリポジトリ: https://github.com/k3-ccsdd-ecosystem/template-infra
- 雛形: `CLAUDE.md`、`.gitignore`、`.gitattributes`、`.tflint.hcl`、`.github/`、`bootstrap/`
- core の配布物: `.claude/`、`.ccsdd/`（`runs/` と `inputs/` を除く）、`core.lock`
- 取り出した入力: `.ccsdd/inputs/`
