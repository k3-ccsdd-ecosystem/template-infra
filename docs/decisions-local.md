# template-infra の暫定決定

template-infra の段階 7 と段階 8 の分の構築で、管理リポジトリの決定事項（D 系）、core の暫定決定（core の `docs/explanation/decisions-local.md`、L 系。雛形の中身は L283、L304）、template-be の暫定決定（TB 系）に書かれていない部分を埋めた暫定の決定。拒否・変更する場合は、該当する番号を挙げて管理リポジトリの Issue に積む。

この文書は、GitHub のテンプレートから作った製品リポジトリにもコピーされる。製品リポジトリでは消してよい。

この文書の構成:

1. 雛形の範囲
2. CI と ruleset
3. ライセンスと製品リポジトリの作成
4. core の配布物
5. 段階 8 の雛形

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
