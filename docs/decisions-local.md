# template-infra の暫定決定

template-infra の段階 7〜12 の分の構築で、管理リポジトリの決定事項（D 系）、core の暫定決定（core の `docs/explanation/decisions-local.md`、L 系。雛形の中身は L283、L304、L342、L355、L370、L382）、template-be の暫定決定（TB 系）に書かれていない部分を埋めた暫定の決定。拒否・変更の提案は、該当する番号を挙げて、改善提案として core の Issue（ラベル `backlog`。core の決定 L417）に積む。

この文書は、GitHub のテンプレートから作った製品リポジトリにもコピーされる。製品リポジトリでは消してよい。

この文書の構成:

1. 雛形の範囲
2. CI と ruleset
3. ライセンスと製品リポジトリの作成
4. core の配布物
5. 段階 8 の雛形
6. 段階 9 の雛形
7. 段階 10 の雛形
8. 段階 11 の雛形
9. 段階 12 の雛形
10. 段階 9 の縦断で直した構成規約
11. 段階 9〜12 の縦断で直した apply の workflow
12. 段階 10 のブラウザのシナリオ

表の「関連」は関係する上位の決定、「見直し」は決定を見直す時期。理由は各表の下に番号ごとに書く。

## 1. 雛形の範囲

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI1 | 段階 7 の分は、構成規約、README、CI、ruleset の定義、`.gitignore`、`.gitattributes`、成果物ディレクトリ（`docs/07-nfr/`、`gates/`）、LICENSE、core の配布物だけを持つ。依存（`package.json`）とビルド・試験・lint の設定を持たない | L283 | 段階 8 の設計 |
| TI2 | `.gitignore` は、入力の取り出し先（`.ccsdd/inputs/`）、実行記録（`.ccsdd/runs/`）、Claude Code の個人設定（`.claude/settings.local.json`）、秘密情報（`.env` 系）を外す | L283、TB20 | 段階 8 の設計 |

- TI1: 段階 7 はコードを持たず、成果物は Markdown だけ（L283）。Terraform の骨組み、plan / apply の workflow、GitHub と AWS の連携は段階 8 の設計で足す
- TI2: template-be の `.gitignore` から、依存とビルドの出力、データベースのファイルの行を除いたもの

## 2. CI と ruleset

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI3 | CI は workflow `ci` の job `core-lock`、`gate-check`、`stage-issues`、workflow `pr-body` の job `pr-body`、workflow `close-issues` の job `close-issues`。actions の部品を template-be と同じ版（40 桁の SHA）で呼ぶ | L283、TB14 | — |
| TI4 | ruleset `main` の必須チェックは `core-lock`、`gate-check`、`stage-issues`、`pr-body`。`stage` は template-be と同じ | L283、TB16 | 判定者が複数になったとき |

- TI3: template-be から `code-check`、`contract`、`be-start` を除いたもの。`core-lock` は `--type infra` で照合する。段階 7 には実装の Issue が無く、`stage-issues` は 0 件で合格になる。`pr-body` と `close-issues` は段階 8 以降の実装の PR のために置く
- TI4: 必須チェックは PR で動く job のすべて。ruleset の名前と定義のファイル名は template-be と同じにし、適用の手順をそろえる

## 3. ライセンスと製品リポジトリの作成

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI5 | 雛形の LICENSE は MIT（`Copyright (c) 2026 k3-ccsdd-ecosystem`）。製品リポジトリは LICENSE を置かず、作成時（7-1）に消す | D26、TB17 | — |
| TI6 | 7-1 の仕上げは、リモートの main から作る作業ブランチ `init/<製品>-infra` で行い、PR でマージする。作成時に `core.lock` の `commit` が core の main と違えば、core の main を配り直す | TB18、TB27 | core が版のタグを付けたとき |
| TI7 | README の「製品リポジトリの作り方」に、前提の確かめ方（`gh auth status`、確かめた版の Claude Code 2.1.195 と `claude --version`）と、作業ブランチのコミット・push・PR の作成・CI の確かめ方・マージのコマンドと期待する結果を書く | L199、L201、TB31 | 起動の動きに依る core の変更のとき |

- TI5: template-be の TB17 と同じ
- TI6: template-be の TB18、TB27 と同じ。Node.js は段階の起動と機械チェックに使い、依存の導入（`npm ci`）は無い
- TI7: 確かめた版は、すべての雛形で同じ値にする（core の L199）

## 4. core の配布物

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI8 | 雛形の配布物は、core の main のコミットから `sync-core.sh --type infra` で配る | L90、TB19 | core が版のタグを付けたとき |

- TI8: 種類は `core.lock` の `type` に残り、2 回目からは省ける

## 5. 段階 8 の雛形

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI9 | `bootstrap/` の apply 用のロールを引き受けられる environment は、変数 `github_environments`（リスト）で渡す。environment の名前は `envs/<環境>` の名前と同じにする | L294、L296 | 1 つの AWS アカウントに複数の製品を載せるとき |
| TI10 | `bootstrap/` の出力のうち、アカウント ID を含む値（state のバケット名、2 つのロールの ARN）は `sensitive` にする | L295 | — |
| TI11 | デプロイの workflow が読む IaC の出力の名前は `fe_bucket_name`、`fe_distribution_id`、`fe_url`、`be_url`、`be_instance_id`、`be_artifact_bucket_name` とし、構成規約に書く | L298 | 2 つ目のデプロイの型を足すとき |
| TI12 | デプロイの部品は、入力記録 `docs/07-nfr/inputs.md` の「固定する参照先」の表の `6-3`（fe）と `5-7`（be）の行から、リポジトリとコミットを読む | L298 | gate-checker が入力記録の読み取りの CLI を持ったとき |
| TI13 | job `smoke` は plan 用のロールで IaC の出力を読み、`docs/08-infra/environments.md` の「疎通の確認」の表の全行（ヘルスチェック、代表画面、代表 API）の状態コードを確かめる | L299 | 段階 8 の縦断の後 |
| TI14 | `apply.yml` は、`envs/` と `modules/` を変えた main への push だけで動く。apply の job は、環境ごとの plan の job の後に、環境ごとに 1 つずつ動く | L296、L297 | 段階 8 の縦断の後 |
| TI15 | 段階 8 で TI1〜TI4 を core の L304 のとおり広げる。TI1 に `bootstrap/`、`envs/`、`modules/`、`.tflint.hcl`、TI2 に Terraform の作業ファイル、TI3 に workflow `ci` の job `iac-check`・`plan` と workflow `apply`・`deploy`、TI4 の必須チェックに `iac-check`・`plan` を足す。actions の部品は、infra の部品を足した版で呼び、template-be の版と一時的に違ってよい | L304、TI1〜TI4 | template-be が actions の版を上げたとき |
| TI16 | workflow `deploy` は、製品のコードのビルド（`build-fe`、`build-be`）を、認証情報も `id-token: write` も environment も持たない job で行い、artifact でデプロイの job へ渡す。fe のビルドに要る BE の URL は、plan 用のロールで出力を読むだけの job `read-outputs` が渡す。手入力の環境の名前は、environment を参照する job の前の job `check` で確かめる | L296、L298 | 2 つ目のデプロイの型を足すとき |

- TI9: 複数の環境を持つ製品でも、`bootstrap/` を書き換えずに apply 用のロールを使える。名前をそろえると、workflow が環境の名前から environment を決められる
- TI10: apply の表示と `terraform output` の一覧に出さず、`terraform output -raw` から `gh secret set` へ直接渡すため
- TI11: 製品のコードは出力を作るだけで済み、workflow を製品ごとに書かない
- TI12: core の L298 は gate-checker の入力記録の読み方を使うとするが、その CLI のオプションがまだ無いため、部品の中で表を読む。CLI ができたら部品を置き換える
- TI13: 疎通を CI の job で行うと、Claude に外部への HTTP の許可を足さずに済む（L299）。出力を読むだけなので、apply 用のロールを使わない
- TI14: 成果物や判定記録だけの main への push で、apply の承認待ちが残らないようにする。`envs/` と `modules/` の外で IaC が変わる場合は、手動の起動（`workflow_dispatch`）で apply する
- TI15: TI1〜TI4 は段階 7 の時点の決定で、見直しの時期を「段階 8 の設計」としていた。部品の版は、雛形ごとに上げる（actions の README の「版の上げ方」）
- TI16: 依存の install スクリプトは、同じ job の認証情報を読め、`id-token: write` の job では OIDC のトークンを取り直してロールを引き受けられる。fe の BE の URL はビルドの時に埋め込まれる（todo2-fe の `src/config.ts` が `VITE_API_BASE_URL` を読み、無ければ手元の BE）ため、相対パスにできない

## 6. 段階 9 の雛形

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI17 | 段階 9 で TI1、TI14、TI15 を広げる。TI1 に `observability/` と `docs/09-observability/`、TI14 の `apply.yml` の push の対象に `observability/` を足す。actions の部品は `ssm-parameter-env` を足した版で呼ぶ | L335、L342、TI1、TI14、TI15 | 段階 9 の縦断の後 |
| TI18 | plan と apply の job の New Relic の認証は、変数 `NEW_RELIC_API_KEY_PARAMETER` があるときだけ、ロールを引き受けた後の 2 つの step で入れる。1 つ目は secret `NEW_RELIC_ACCOUNT_ID` のアカウント ID（数字）と変数 `NEW_RELIC_REGION` のリージョン（`US` か `EU`）を確かめて `GITHUB_ENV` に書く。2 つ目は部品 `ssm-parameter-env` で `NEW_RELIC_API_KEY` を入れる。`TF_VAR_alert_email` と `TF_VAR_alert_test_thresholds` は job の環境変数でいつも渡す | L337 | core の L337 が値の渡し方を変えたとき |
| TI19 | デプロイの workflow は、`envs/<環境>/` が出力 `browser_application_id`・`browser_license_key` を宣言しているときだけ読み、`build-fe` に `VITE_NEW_RELIC_APPLICATION_ID`・`VITE_NEW_RELIC_LICENSE_KEY` で渡す。宣言が無ければ 2 つを渡さない。片方だけの宣言は失敗にする | L336 | template-fe の構成規約が値の名前を変えたとき |
| TI20 | ライセンスキーのパラメータ名は `/newrelic/license-key`。BE のホストは、ユニットの起動の前に root で読み、`/run` の下の mode `0600` のファイルを `EnvironmentFile=` で渡す | L336 | 2 つ目の製品が同じ New Relic のアカウントを使うとき |
| TI21 | plan 用のロールがパラメータを読めないときの権限は、雛形の `bootstrap/` のファイルを変えず、製品が置く `bootstrap/newrelic.tf` に、パラメータの ARN に絞った `ssm:GetParameter` を書く（README の「New Relic の準備」の 5-4） | L337 | 最初の監視の実装の PR の plan の後 |

- TI17: TI15 と同じく、段階ごとに雛形の範囲と部品の版を広げる
- TI18: 変数が無い雛形自身と段階 9 の前の製品では、2 つの step が skipped になり、plan と apply は変わらない。モジュールが変数を宣言していなければ Terraform は `TF_VAR_` を読まないため、`TF_VAR_` は条件なしで渡す。アカウント ID を secret で渡すのは、GitHub の変数は実行のログで自動では伏せられず、step の見出し（`env:`）に値が出るため。secret は実行のログで自動で伏せられる。エラーの文には値を出さない
- TI19: 段階 9 の前の環境では出力が無く、部品 `terraform-output` は無い出力で失敗するため、コードの宣言を見て読む出力を決める。部品 `build-node` は値が空の行を拒むため、値が無ければ行ごと渡さない（fe から見ると値が無いのと同じ）。アカウント ID は、ブラウザエージェントの初期化に要らず（`@newrelic/browser-agent` の必須の値は `applicationID` と `licenseKey`）、公開の配信物に入るため出力にしない
- TI20: 構成規約がパラメータ名を決めると、所有者が実装の前にパラメータを置ける。ライセンスキーはアカウントごとの値で、User キーの例（`/newrelic/user-api-key`）と同じ接頭辞にする。`EnvironmentFile=` は systemd（root）が読むため、ユニットの実行のユーザーに読む権限が要らない
- TI21: README の「core への追従」の 3 は `bootstrap/` を名指しで写すため、製品のファイルは追従で消えない。plan 用のロールの `ReadOnlyAccess` で SecureString を復号して読めるかは、最初の監視の実装の PR の plan で確かめる（core の L337）

## 7. 段階 10 の雛形

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI22 | 段階 10 で TI1、TI3、TI15 を広げる。TI1 に `docs/10-system-test/`、TI3 に workflow `system-test` を足す。actions の部品は `k6-run`・`newrelic-nrql` を足した版で呼び、すべての workflow の部品を同じ版に上げる。`apply.yml` の push の対象は変えない | L349、L355、TI1、TI3、TI15 | 段階 10 の縦断の後 |
| TI23 | `system-test.yml` の `run-name` は、`integration` では `system-test integration <環境>`、`load` では `system-test load <TST の ID> <環境>` にする。`scenario` は `load` のときだけ部品 `k6-run` に渡す | L349 | core の skill が実行の見分け方を変えたとき |
| TI24 | job `approve` は、`permissions: {}` で、固定の文を出す step を 1 つだけ持つ。checkout も製品のスクリプトも実行しない | L349 | — |
| TI25 | workflow `system-test` は、環境ごとに同時に 1 つだけ動かす（`concurrency` の group `system-test-<環境>`、取り消さない） | L347 | 段階 10 の縦断の後 |
| TI26 | job `sli` は、変数 `NEW_RELIC_API_KEY_PARAMETER` が無ければ、ロールを引き受ける前に失敗する | L348、TI18 | — |

- TI22: TI17 と同じく、段階ごとに雛形の範囲と部品の版を広げる。1 つのリポジトリの中の部品は同じ SHA で呼ぶ（actions の README の「部品の呼び出し方」）。`system-test.yml` と `docs/10-system-test/` は `envs/`、`modules/`、`observability/` の外にあり、成果物とスクリプトだけの main への push で apply の承認待ちが残らない（TI14 と同じ）
- TI23: core の skill（`ccsdd-test-result`）は、`run-name` を空白で区切った 2 語目で試験の種類を、`load` では 3 語目で `TST` の ID を読む。`integration` で空の `scenario` の語を置くと空白が 2 つ続くため、語ごと置かない。部品 `k6-run` は `integration` で `scenario` を渡すと失敗するため、`integration` では手入力の `scenario` を使わない
- TI24: GitHub Actions の job は step を 1 つ以上持つ要がある。environment を持つ job は認証情報のある job に当たり、製品のスクリプトを動かさない（core の L349）
- TI25: 負荷試験のシナリオは 1 つずつ起動する（段階 10 の手順の「試験の起動と承認」）。同じ環境に 2 つの試験が同時に負荷を掛けると、上限（L347）の検査が実行ごとの値だけを見るため超えうる
- TI26: plan と apply（TI18）は、変数が無ければ New Relic の step を skipped にして段階 9 の前と同じに動くが、負荷試験の合否は SLI の実測で決まるため、測れないことをエラーで示す。認証の失敗の手当ては段階 10 の手順の「うまくいかないとき」にある

## 8. 段階 11 の雛形

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI27 | 段階 11 で TI1、TI3、TI4、TI14、TI15 を広げる。TI1 に `controls/` と `docs/11-security-cost/`、TI3 に workflow `ci` の job `security-scan`、TI4 の必須チェックに `security-scan`、TI14 の `apply.yml` の push の対象に `controls/` を足す。actions の部品は `trivy-scan` を足した版で呼び、すべての workflow の部品を同じ版に上げる | L358、L363、L370、TI1、TI3、TI4、TI14、TI15 | 段階 11 の縦断の後 |
| TI28 | job `security-scan` は `permissions: contents: read` だけで、checkout（`persist-credentials: false`）と部品 `trivy-scan` の 2 つの step を持つ。部品の入力は渡さず既定（`fail-on-findings: auto` ほか）で呼ぶ | L358 | 2 つ目の製品の評価が決まったとき |
| TI29 | 雛形は `controls/.gitkeep` を持つ。作った後の製品リポジトリは、README の「core への追従」で `controls/.gitkeep` を写さない | L363、L370、TI14 | 段階 11 の縦断の後 |

- TI27: TI17・TI22 と同じく、段階ごとに雛形の範囲と部品の版を広げる。`docs/11-security-cost/` と `.trivyignore.yaml` は `envs/`、`modules/`、`observability/`、`controls/` の外にあり、成果物と除外だけの main への push で apply の承認待ちが残らない（TI14 と同じ）
- TI28: job に environment、`id-token: write`、AWS の認証、secret を持たせない（core の L358。Trivy の 2026-03 の供給網の事故を受け、盗まれる秘密の無い job でだけ動かす）。部品は `github.token` も使わない。入力の既定は core の L370 の値と同じで、製品ごとに変える値が無い。`gates/gate-11.md` が無い間は失敗にしないため、段階 7〜10 の PR は指摘で止まらない。雛形そのもの（入力記録も `*.tf` も無い）では、対象なしで合格する
- TI29: 雛形の main への `controls/.gitkeep` の push は workflow `apply` を動かすが、雛形には環境（`envs/` の下の `*.tf`）が無く、job `environments` だけが動いて `plan` と `apply` は skipped になる（段階 9 の `observability/.gitkeep` の push の実行で、job `environments` が success、`plan`・`apply` が skipped）。AWS の認証も承認待ちも起きない。テンプレートから作った直後の製品も環境を持たないため同じ。環境を持つ製品で `controls/.gitkeep` を新しく写すと、追従の PR のマージで、差分の無い plan の実行が起きる（段階 9 の `observability/.gitkeep` で起きた。変更が無いため job `apply` は動かない。TI36）。`controls/` が無くても、部品 `terraform-check` と `trivy-scan` は無いディレクトリを検査せず、CI と apply は動く。製品の `controls/` は 11-6 が最初のモジュールを足すときにできる

## 9. 段階 12 の雛形

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI30 | 段階 12 で TI1 を広げ、`docs/12-release/` を足す。CI、ruleset、`apply.yml` の push の対象、actions の部品の版は変えない | L382、TI1 | 段階 12 の縦断の後 |
| TI31 | `deploy.yml` の `run-name` は `deploy <環境>`（`deploy ${{ inputs.environment }}`）にする。job、step、入力、`concurrency` は変えない | L378、L382 | core の skill が実行の見分け方を変えたとき |

- TI30: 段階 12 のデプロイと疎通は段階 8 の workflow `deploy` と部品のまま行う（core の L382）。`docs/12-release/` と `deploy.yml` は `envs/`、`modules/`、`observability/`、`controls/` の外にあり、成果物と workflow だけの main への push で workflow `apply` は動かない（TI14 と同じ）
- TI31: core の skill（`ccsdd-pipeline` の 12-3）は、`gh run list` の実行の名前（`displayTitle`）が `deploy <計画の範囲の環境>` の実行をリリースの実施として読む。`gh run view` の項目は手動の起動の入力を持たないため、環境を実行の名前に入れる（TI23 と同じ）。雛形は環境を持たず `deploy.yml` を起動しないため、式を展開した値が実行の名前に出ることは、製品の最初のリリースのデプロイの実行で確かめる（core の段階 12 の「実装で確かめること」）

## 10. 段階 9 の縦断で直した構成規約

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI32 | 構成規約の「BE のホストのライセンスキー」に、ユニット `app` の起動の引数 `--import newrelic/esm-loader.mjs -r newrelic`、BE のホストの `aws_instance` の `user_data_replace_on_change = true`、BE のデータ用のボリュームの `aws_volume_attachment` の `stop_instance_before_detaching = true`、入れ替えの後のデプロイの実行の再実行と再実行できないときのやり直し、BE のホストの Node.js 24.20.0 以上を書く。README のデプロイの workflow の再実行の用途に、入れ替えの後の再実行を足す。workflow とコードは変えない | L383、L384、L385、L386、TI20 | core の L383〜L386 を見直したとき |
| TI33 | 構成規約に「アラート条件の作り方」を足し、`newrelic_nrql_alert_condition` の集計の窓としきい値の期間を評価の窓の秒数、`threshold_occurrences = "all"`、`aggregation_method = "event_timer"`、集計のタイマーを評価の窓の秒数（上限 1200）、件数の `filter(count(*), WHERE …)`、期間で意味が決まる値の同じ値を返すイベントを書く。workflow とコードは変えない | L387、L388、L389 | core の L387〜L389 を見直したとき |
| TI34 | 構成規約の「アラート条件の作り方」に、`newrelic_alert_policy` の `incident_preference = "PER_CONDITION"` を書く。workflow とコードは変えない | L391、TI33 | core の L391 を見直したとき |
| TI35 | 構成規約の「デプロイの workflow が読む出力」の BE のインスタンスの項に、`aws_instance` の `lifecycle { ignore_changes = [ami] }` を書く。workflow とコードは変えない | L392、TI32 | core の L392 を見直したとき |

- TI32: 雛形は BE のホストのモジュールを持たず、製品の 8-6 と 9-6 が構成規約に従って書くため、構成規約で決める。入れ替えの後のデプロイは既存の workflow `deploy` の再実行で行い、workflow を変えない
- TI33: 雛形は監視のモジュールを持たず、製品の 9-6 が構成規約に従ってアラート条件を書くため、構成規約で決める（TI32 と同じ）
- TI34: 雛形はアラートのポリシーを持たず、製品の 9-6 が構成規約に従って書くため、構成規約で決める（TI33 と同じ）
- TI35: 雛形は BE のホストのモジュールを持たず、製品の 8-6 が構成規約に従って書くため、構成規約で決める（TI32 と同じ）。段階 8 から効く決まりのため、段階 9 の「BE のホストのライセンスキー」でなく、BE のインスタンスの項に書く

## 11. 段階 9〜12 の縦断で直した apply の workflow

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI36 | TI14 の job の形を改める。`apply.yml` の job `plan` は matrix にせず、job `environments` の全環境を 1 つの job で plan し、部品 `terraform-plan` の出力 `changed-environments`（リソースか出力の変更のある環境の JSON 配列）を job の出力にする。job `apply` は、その一覧が `[]` でないときだけ動き、matrix をその一覧から作り、環境ごとに 1 つずつ environment の承認で止まる。push の起動の条件（paths）、手動の起動、`concurrency`、job の step、secret と変数の渡し方は変えない | L401、TI14、TI18 | core の L401 を見直したとき |
| TI37 | すべての workflow の actions の部品を、`terraform-plan` に `changed-environments` を足し、`terraform-plan` と `terraform-apply` の plan と apply に `-lock-timeout=5m` を付けた版で呼ぶ | L401、L407、TI22 | core の L407 を見直したとき |

- TI36: 変更の無い環境で承認待ちを作ると、承認の手間が増え、`concurrency` の group `apply` を占めて後のマージの実行を待たせる（core の L401、L326）。job `plan` は environment を持たないため、secret と変数はどの環境でもリポジトリの値になり、matrix をやめても環境ごとに渡る値は変わらない。environment の値（`AWS_APPLY_ROLE_ARN` など）は、environment を持つ job `apply` だけが読む。手動の起動も同じ job を動かすため、変更の無い環境は apply しない（state のロックで失敗した実行は、変更が残っていれば再実行の plan に出る）
- TI37: 1 つのリポジトリの中の部品は同じ SHA で呼ぶ（TI22）。PR の plan と workflow `apply` の plan と apply は同じ state をロックし、Terraform の既定（`-lock-timeout=0s`）では後から来た方が待たずに失敗する（core の L407）

## 12. 段階 10 のブラウザのシナリオ

| # | 決定 | 関連 | 見直し |
|---|---|---|---|
| TI38 | 構成規約の「k6 のスクリプトの決まり（段階 10）」に、ブラウザのシナリオ（`browser: { type: 'chromium' }`、反復ごとに画面を開いてタグ `tst` の目印の要求を 1 回送る形、check のタグ、反復の数と目印の要求の数の和を総リクエスト数の上限以下にすること）を書く。workflow とコードは変えない | L505、L506、TI22 | core の L505、L506 を見直したとき |

- TI38: 雛形は負荷試験のスクリプトを持たず、製品の 10-3 が構成規約に従って書くため、構成規約で決める（TI32 と同じ）。workflow の部品の SHA は、同じ変更で、actions の部品 `k6-run` のブラウザの変更を入れた先端に上げる
