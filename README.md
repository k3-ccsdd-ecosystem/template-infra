# template-infra

CCSDD エコシステム（Claude Code を前提にしたスペック駆動開発）の infra リポジトリの雛形。GitHub のテンプレートとして製品の infra リポジトリ（例: `todo-infra`）を作り、段階 7（非機能要件）、段階 8（インフラ設計・構築）、段階 9（可観測性導入）、段階 10（実環境試験）、段階 11（セキュリティ・コスト評価）、段階 12（リリース）を `claude -p` と対話で進める。[core](https://github.com/k3-ccsdd-ecosystem/core) の配布物（`.ccsdd/`、`.claude/`、`core.lock`）、構成規約（`CLAUDE.md`）、成果物ディレクトリ、Terraform の置き場（`envs/`、`modules/`、`observability/`、`controls/`）、AWS 側の最初の準備（`bootstrap/`）、CI（脆弱性スキャンを含む）と plan / apply・デプロイ・試験の workflow、ruleset の定義を持つ。

製品リポジトリでは、この README を、製品の説明とこの README の手順へのリンクだけを持つ製品の README に書き換え、`docs/decisions-local.md` を消す（「製品リポジトリの作り方」の 5）。

この README の構成:

1. 製品リポジトリの作り方
2. ディレクトリとファイル
3. CI と ruleset
4. AWS と GitHub の連携の準備
5. New Relic の準備
6. core への追従
7. ライセンス

段階の進め方と判定は `.ccsdd/docs/` にある（段階ごとの手順は [`how-to/stages/`](./.ccsdd/docs/how-to/stages/)、段階に共通の操作は [`how-to/common.md`](./.ccsdd/docs/how-to/common.md)、段階ごとの小項目と書く範囲は [`reference/process/stages/`](./.ccsdd/docs/reference/process/stages/)、判定の流れと完了条件は [`reference/process/gates.md`](./.ccsdd/docs/reference/process/gates.md)、gate-checker の使い方は [`reference/tools/gate-checker.md`](./.ccsdd/docs/reference/tools/gate-checker.md)、ID は [`reference/process/ids.md`](./.ccsdd/docs/reference/process/ids.md)）。成果物の置き場は [CLAUDE.md](./CLAUDE.md)（構成規約）。雛形で置いた暫定の決定は [docs/decisions-local.md](./docs/decisions-local.md)（TI 系）。

## 1. 製品リポジトリの作り方

段階 7 の小項目 7-1 に当たり、人が行う。fe の GATE-6 の PR がマージされてから始める。core を配り直すときは core のクローンも使う（「core への追従」）。

| 区切り | 最初に実行するコマンド | 終わりの目印 |
|---|---|---|
| 前提の確かめ | 下の表の「確かめるコマンド」 | すべて「期待する結果」が出る |
| 作成と設定（1〜4） | 1 の `gh repo create` | 4 の確かめのコマンドが期待する結果を出す |
| 初期化の PR（5〜9） | 5 の `git rm` | 8 の `gh pr merge --squash` が「Squashed and merged pull request」を出す |
| 段階 7 の開始（10） | 10 の `run-stage.sh` | 段階 7 の手順の表の 1 の終わりの目印 |

- リポジトリを作った後に所有者が行うリポジトリの設定（ruleset、マージ後のブランチの自動削除、secret scanning と push protection、外部の貢献者の workflow の承認）は、すべて 4 にある。AWS と GitHub の連携（environment、secret、変数）は段階 8 で行い、「AWS と GitHub の連携の準備」にある

前提（手順の前に、端末で確かめる）:

| 前提 | 確かめるコマンド | 期待する結果 |
|---|---|---|
| git | `git --version` | 版が出る |
| gh（組織の管理者のアカウントで認証済み） | `gh auth status` | `Logged in to github.com account <アカウント>` の行が出る |
| Node.js 24 以上 | `node --version` | `v24` 以上の版が出る |
| Claude Code（確かめた版: 2.1.195） | `claude --version` | `2.1.195 (Claude Code)` が出る |
| 段階 8 から: Terraform 1.14 以上の 1 系（CI の版: 1.14.7） | `terraform version` | `Terraform v1.14` 以上の 1 系の版が出る |
| 段階 8 から: TFLint（CI の版: v0.66.0） | `tflint --version` | `TFLint version` の行が出る |
| 段階 8 から: aws CLI（AWS のアカウントの管理者の認証情報を設定済み） | `aws sts get-caller-identity --query Arn --output text` | 管理者の ARN が出る |

- gh が認証されていなければ `gh auth login` で認証する
- Node.js は、段階の起動（`run-stage.sh`）と機械チェック（gate-checker）に使う。依存の導入は無い
- Terraform、TFLint、aws CLI は、段階 8 の AWS 側の最初の準備（「AWS と GitHub の連携の準備」）と、手元での IaC の検査（`CLAUDE.md` の「コマンド」）に使う。段階 7 だけなら要らない
- Claude Code の確かめた版は、段階の起動（`run-stage.sh` と対話の入口）の動きを確かめた版。違う版でも使えるが、skill の読み込みや settings の読まれ方が違う動きに会ったら、版の差を疑う（core の L199）
- 利用者の `~/.claude/rules/` に、工程（段階の進め方、成果物の書き方、Issue・PR・コミットの決まり）と食い違う rule を置かない。配る settings は、利用者の `~/.claude/CLAUDE.md` と auto memory を段階の起動で読ませないが、利用者の `~/.claude/rules/` は除かない（core の L501）

1. GitHub のテンプレートからリポジトリを作り、clone してそのルートに移る。組織が Free プランなら、ruleset を使うために公開リポジトリにする（D12）。Web の画面から作ったときや clone していないときは `gh repo clone <組織>/<製品>-infra` で clone する:

   ```bash
   gh repo create <組織>/<製品>-infra --template k3-ccsdd-ecosystem/template-infra --public --clone
   cd <製品>-infra
   ```

2. 7-1 の仕上げに使う作業ブランチ `init/<製品>-infra` を、リモートの main から作る（TI6）:

   ```bash
   git fetch origin main
   git switch --no-track -c init/<製品>-infra origin/main
   ```

3. 雛形の main に合わせる。作ったリポジトリは作った時点の雛形の写しで、その後の雛形の更新（ci.yml、ruleset の定義、README など）は `core.lock` では分からない。差が無ければ次へ進む:

   ```bash
   git fetch https://github.com/k3-ccsdd-ecosystem/template-infra main
   git diff --stat HEAD FETCH_HEAD                         # 何も出なければ差は無い
   git restore --source=FETCH_HEAD --staged --worktree .   # 差があれば、この行と次の行で雛形の main に合わせる
   git commit -m "chore: 雛形 template-infra の main（$(git rev-parse --short FETCH_HEAD)）に合わせる"
   ```

4. ruleset、マージ後のブランチの自動削除、secret scanning と push protection、外部の貢献者の workflow の承認を適用する。テンプレートからの作成でコピーされるのはファイルで、ruleset とリポジトリの設定（`delete_branch_on_merge`、`security_and_analysis`、フォークからの PR の workflow の承認）は引き継がれない。作ったリポジトリのルートで実行する:

   ```bash
   gh api -X POST repos/<組織>/<製品>-infra/rulesets --input .github/rulesets/main.json
   gh api -X POST repos/<組織>/<製品>-infra/rulesets --input .github/rulesets/stage.json
   gh api repos/<組織>/<製品>-infra/rulesets --jq '.[].name'   # main と stage が出る
   gh api -X PATCH repos/<組織>/<製品>-infra -F delete_branch_on_merge=true --jq .delete_branch_on_merge   # true が出る
   gh api -X PATCH repos/<組織>/<製品>-infra -f 'security_and_analysis[secret_scanning][status]=enabled' -f 'security_and_analysis[secret_scanning_push_protection][status]=enabled' --jq '.security_and_analysis.secret_scanning.status, .security_and_analysis.secret_scanning_push_protection.status'   # enabled が 2 行出る
   gh api -X PUT repos/<組織>/<製品>-infra/actions/permissions/fork-pr-contributor-approval -f approval_policy=all_external_contributors
   gh api repos/<組織>/<製品>-infra/actions/permissions/fork-pr-contributor-approval --jq .approval_policy   # all_external_contributors が出る
   ```

5. 雛形から複製された LICENSE と docs/decisions-local.md を消し（`git rm LICENSE docs/decisions-local.md`）、README.md を製品の README に書き換える
6. 雛形の core が最新かを確かめる。2 つのコミットが違えば core が雛形より新しいので、「core への追従」の 2 と 4 の照合のコマンドで core の main を配り直す（TI6）。2 の `<版の core のコミット>` には、下のコマンドの 2 行目が出す core の main の先端（40 桁）を渡す:

   ```bash
   grep '"commit"' core.lock
   git ls-remote https://github.com/k3-ccsdd-ecosystem/core refs/heads/main
   ```

7. 作った直後の状態を確かめる。gate-check は、段階 7 の成果物が無いため不合格（終了コード 1）になるのが正しい:

   ```bash
   node .ccsdd/gate-checker/dist/gate-check.mjs --stage 7 --root . --no-write
   CCSDD_DRY_RUN=1 bash .ccsdd/scripts/run-stage.sh 7 7-2 "<組織>/<製品>-fe"   # 起動するコマンドを表示する
   ```

8. 変更をコミットして push し、PR を作る。CI（「CI と ruleset」の表の「その他の PR」の列）の合格を確かめてマージする。CI の `gate-check` は、判定記録（`gates/gate-<n>.md`）のある段階と、判定の PR のその段階だけを検査する。作った直後はどちらも無いため、7 の手元の gate-check が不合格でも、CI の `gate-check` は段階を検査せずに合格する（ログに「判定記録（gates/gate-<n>.md）が無く、作業ブランチも stage-<n> ではないため、成果物と判定記録を検査しない」と出る）:

   ```bash
   git status --short                         # 変えたファイルが出る（LICENSE と docs/decisions-local.md の削除、README.md、配り直したときの .ccsdd/ .claude/ core.lock）
   git add -A
   git commit -m "chore: <製品>-infra を雛形から初期化する"
   git push -u origin init/<製品>-infra       # 「* [new branch] init/<製品>-infra -> init/<製品>-infra」が出る
   gh pr create --base main --head init/<製品>-infra --title "chore: <製品>-infra を雛形から初期化する" --body "雛形 template-infra から初期化する（7-1）"   # PR の URL が出る
   gh pr checks --watch                       # すべての検査が pass か skipping になって終わる（終了コード 0）
   gh pr merge --squash                       # 「Squashed and merged pull request」が出る
   ```
9. ローカルの main に切り替えて最新にし、2 の作業ブランチを消す（`git switch main` → `git pull --ff-only origin main` → `git branch -D init/<製品>-infra`）
10. 段階 7 を起動する: `bash .ccsdd/scripts/run-stage.sh 7 7-2 "<組織>/<製品>-fe"`。小項目の順序と引数は [`.ccsdd/docs/how-to/stages/stage-07.md`](./.ccsdd/docs/how-to/stages/stage-07.md) の「手順の表」、起動のしかたは [`.ccsdd/docs/how-to/common.md`](./.ccsdd/docs/how-to/common.md) の「ヘッドレスの起動」

- 1: この手順は template-infra の main の README で読む。作ったリポジトリの README には手順を残さない（5）
- 1: 製品の infra リポジトリが既にあり、テンプレートから作っていない（例: README だけのリポジトリ）ときは、1 の作成の代わりにそのリポジトリを clone してそのルートに移り、2 の作業ブランチで 3 の `git restore` を実行して雛形の main に合わせる。`git restore --source` は雛形の main に無いファイルを消し、同じパスのファイル（README.md など）を雛形の版にするので、残したい内容は 5 で書き直す。4 からは同じ
- 2: `stage-<n>` と `issue-<n>` は使わない。段階の作業ブランチと実装ブランチの名前で、ruleset `stage` の対象になり、CI がそれぞれ判定の PR と実装の PR として検査する（「CI と ruleset」）
- 3: `git restore --source` は、雛形の main に無いファイルを消して、雛形の main と同じ内容にする
- 4: secret scanning は push された秘密情報（トークンや鍵）を検出し、push protection はそれを含む push を拒否する。公開リポジトリは追加の契約なしで使える。設定の変更にはリポジトリの管理者の権限が要る（core の L234）
- 4: 外部の貢献者の承認は、リポジトリのメンバーでない人のフォークからの PR の workflow を、所有者が承認するまで動かさない設定（画面では Settings > Actions > General の「Require approval for all external contributors」。core の L306）
- 5: 製品リポジトリは LICENSE を置かない（全権利保留。D26）。README.md と docs/decisions-local.md は雛形の説明。製品の README は手順を持たず（手順の写しは作った時点のもので古くなるため。core の L328）、次の 2 つだけを書く:
  - 製品の説明: 製品名と 1 文の説明。LICENSE を置かないこと
  - 手順へのリンク: template-infra の main の README（`https://github.com/k3-ccsdd-ecosystem/template-infra/blob/main/README.md`）の「1. 製品リポジトリの作り方」「4. AWS と GitHub の連携の準備」「5. New Relic の準備」「6. core への追従」。「製品リポジトリの作り方」で製品の作業に使う手順: 段階の進め方（9・10）。雛形の暫定決定は template-infra の `docs/decisions-local.md` へのリンクにする
- 7: gate-check の `--no-write` を外すと `gates/gate-7.result.json` が書かれる。この結果はコミットしない。`CCSDD_DRY_RUN=1` は、`claude -p` を起動せずに、起動するコマンドを表示して終わる
- 8: PR のタイトルは、ID の無い PR の形（`<type>: <要約>`。[`.claude/rules/git-issue-pr.md`](./.claude/rules/git-issue-pr.md)）
- 8: 3 で雛形の main に合わせたコミットがあれば、それも同じ PR に入る。変えたファイルが無ければ（`git status --short` が何も出さず、3 のコミットも無い）、コミットと PR を作らずに 9 へ進む
- 8: CI の結果は、PR の画面の検査の一覧（Checks）でも確かめられる。`gh pr checks --watch` は、PR を作った直後に「no checks reported」と出て終わることがある。そのときは数十秒おいて再び実行する。fail の検査があればマージせず、その検査の詳細（`gh pr checks` の出力の URL）を開いて直し、コミットして push する（push で PR が更新され、CI が再び動く）
- 8: main への PR は、ruleset `main` の必須チェックがすべて合格するまでマージできない
- 9: 作業ブランチは、squash merge だと `git branch -d` では消えない（not fully merged）ため `-D` で消す。リモートの作業ブランチは自動削除で消え、その追跡ブランチは `git fetch --prune` で消える
- 10: `run-stage.sh` は作業ツリーの `.claude/` の設定と skill で起動する

## 2. ディレクトリとファイル

配置の意味は [`.ccsdd/docs/reference/process/common.md`](./.ccsdd/docs/reference/process/common.md) の「パスの書き方」にある製品リポジトリの配置と、この雛形の `CLAUDE.md` の「層とディレクトリ」にある。この表は変更のしかたを示す。

| パス | 中身 | 変更のしかた |
|---|---|---|
| `docs/07-nfr/` | 段階 7 の成果物 | skill が作る |
| `docs/08-infra/` | 段階 8 の成果物 | skill が作る |
| `docs/09-observability/` | 段階 9 の成果物 | skill が作る |
| `docs/10-system-test/` | 段階 10 の成果物と試験のスクリプト | skill が作る |
| `docs/11-security-cost/` | 段階 11 の成果物 | skill が作る |
| `.trivyignore.yaml` | 脆弱性スキャンの除外 | 11-4 の skill が作る |
| `docs/12-release/` | 段階 12 の成果物（リリース計画とリリース記録） | skill が作る |
| `gates/` | 判定記録と機械チェックの結果 | skill と判定者 |
| `envs/`、`modules/` | 環境ごとの Terraform と、モジュール | 8-6 の実装ループが作る（9-6 が監視の呼び出しと BE のホストの計装を足す） |
| `observability/` | 監視の SaaS（New Relic）の Terraform のモジュール | 9-6 の実装ループが作る |
| `controls/` | 段階 11 の対策と予算アラートの Terraform のモジュール | 11-6 の実装ループが作る |
| `bootstrap/` | AWS 側の最初の準備の Terraform（独立した stack） | 雛形に合わせる。所有者が手元で apply する（「AWS と GitHub の連携の準備」） |
| `.tflint.hcl` | tflint の設定（AWS の規則のプラグインの版） | 雛形に合わせる |
| `.ccsdd/` | core の配布物、実行記録（`runs/`）、入力の取り出し先（`inputs/`） | 手で変えない |
| `.claude/` | AI 設定 | 手で変えない |
| `core.lock` | 配布元の core のコミットとファイルの hash | 手で変えない |
| `CLAUDE.md` | 構成規約 | 雛形に合わせる |
| `.gitignore`、`.gitattributes` | git の除外と属性 | 雛形に合わせる |
| `.github/workflows/` | CI | 雛形に合わせる |
| `.github/rulesets/` | ruleset の定義 | 雛形に合わせる |
| `docs/decisions-local.md` | 雛形の暫定決定 | 製品リポジトリでは消す |
| `LICENSE` | 雛形のライセンス（MIT） | 製品リポジトリでは消す |

- `.ccsdd/`、`.claude/`、`core.lock` は core から配る。CI が手の変更を検出する（「CI と ruleset」）。直したい点は core へ Issue か PR を出す（D5）
- `.gitignore` で、入力の取り出し先（`.ccsdd/inputs/`）、実行記録（`.ccsdd/runs/`）、Claude Code の個人設定、秘密情報（`.env` 系）、Terraform の作業ファイル（`.terraform/`、state、plan のファイル、`*.tfvars`、`backend.hcl`）をコミットから外す。`.terraform.lock.hcl` と `*.tfvars.example` はコミットする
- 各ディレクトリの `.gitkeep` は、空のディレクトリを git に残すための空ファイル

## 3. CI と ruleset

| 名前 | 種類 | 内容 |
|---|---|---|
| `core-lock` | CI の job（actions の部品 `core-lock` を呼ぶ） | 配布物と `core.lock` の一致 |
| `gate-check` | CI の job（actions の部品 `gate-check` を呼ぶ） | 成果物と判定記録の検査、判定の後の成果物の変更の検査 |
| `stage-issues` | CI の job（actions の部品 `stage-issues` を呼ぶ） | 段階の実装の Issue がすべて閉じている |
| `pr-body` | CI の job（actions の部品 `pr-body` を呼ぶ） | 実装の PR の本文の検査 |
| `close-issues` | CI の job（actions の部品 `close-issues` を呼ぶ） | 既定のブランチ以外へマージした PR の、本文の `Closes #<番号>` の Issue を閉じる |
| `iac-check` | CI の job（actions の部品 `terraform-check` を呼ぶ） | IaC の静的検査（整形、backend なしの初期化と検証、tflint）。認証情報を使わない |
| `security-scan` | CI の job（actions の部品 `trivy-scan` を呼ぶ） | 脆弱性スキャン（IaC の設定と、fe・be の lock ファイルの既知の脆弱性）。認証情報を使わない |
| `plan` | CI の job（actions の部品 `terraform-plan` を呼ぶ） | plan 用のロールで環境ごとに plan し、要約（件数とアドレス、置き換えの理由）を PR に出す |
| `apply` | workflow `apply` の job（actions の部品 `terraform-plan` と `terraform-apply` を呼ぶ） | main へのマージの後に、環境ごとに plan を出し、変更のある環境だけを environment の承認の後に apply する |
| `check`、`read-outputs`、`build-fe`、`build-be`、`deploy-fe`、`deploy-be`、`smoke` | workflow `deploy` の job（actions の部品 `terraform-check`、`terraform-output`、`build-node`、`deploy-static-s3`、`deploy-ec2-ssm`、`smoke` を呼ぶ） | 7-2 の固定先の fe と be をビルドして配り、疎通を確かめる。所有者が手動で起動する |
| `check`、`read-outputs`、`approve`、`run`、`sli` | workflow `system-test` の job（actions の部品 `terraform-check`、`terraform-output`、`k6-run`、`ssm-parameter-env`、`newrelic-nrql` を呼ぶ） | 段階 10 の外部結合試験と負荷試験を稼働環境に対して行い、負荷試験の SLI を測る。所有者が手動で起動する |
| `main` | ruleset | 削除・force push の禁止、PR 必須、必須チェック |
| `stage` | ruleset | `stage-*` と `issue-*` の force push の禁止 |

- actions の部品: 部品を呼ぶ job の中の手順は [actions](https://github.com/k3-ccsdd-ecosystem/actions) の部品にあり、`.github/workflows/` が 40 桁のコミット SHA で固定して呼ぶ。workflow には、トリガー、権限、job の名前と条件、リポジトリの checkout だけが残る。部品の入力と版の上げ方は actions の README

PR の種類（[`reference/process/gates.md`](./.ccsdd/docs/reference/process/gates.md) の「PR ごとの検査」）ごとに動く job:

| job | 実装の PR | 判定の PR | その他の PR | main への push |
|---|---|---|---|---|
| `core-lock` | ○ | ○ | ○ | ○ |
| `gate-check` | 判定記録がある段階 | 判定記録がある段階と n | 判定記録がある段階 | 判定記録がある段階 |
| `stage-issues` | — | ○ | — | — |
| `pr-body` | ○ | — | — | — |
| `iac-check` | ○ | ○ | ○ | ○ |
| `security-scan` | ○ | ○ | ○ | ○ |
| `plan` | 同じリポジトリのブランチから | 同じリポジトリのブランチから | 同じリポジトリのブランチから | — |

- PR の種類: 実装の PR は `issue-<番号>` から、判定の PR は `stage-<n>` から、その他の PR（初期化の `init/<製品>-infra`、core への追従など）はそれ以外のブランチから出る。段階 7 には実装の Issue が無く、実装の PR は出ない。段階 8 の IaC の実装の PR は main に出す
- `core-lock`: `core.lock` の `commit` の core を取得し、その `scripts/sync-core.sh --check --type infra` で、`.ccsdd/` と `.claude/` の配布物（`runs/` と `inputs/` を除く）を `core.lock` と照合する
- `gate-check`: `node .ccsdd/gate-checker/dist/gate-check.mjs --pr-check --base <差分の起点> --branch <PR を出すブランチ> --github --root .` を実行する。main への PR では `--main` を足す。検査する段階（判定記録 `gates/gate-<n>.md` がある段階と、判定の PR ならその段階 n。どちらも無ければ検査しない）、失敗と警告の分け方、判定の後の成果物の変更の検査は gate-checker が決める（[`reference/tools/gate-checker.md`](./.ccsdd/docs/reference/tools/gate-checker.md) の「PR ごとの検査」）。入力記録の固定先は、認証情報なしで `https://github.com/<リポジトリ>.git` から取得する
  - 差分の起点: PR では base の先端（`HEAD^1`。actions/checkout が取り出す `refs/pull/<番号>/merge` の 1 番目の親）、main への push では push の前のコミット。履歴を読むため、checkout は `fetch-depth: 0`
  - 失敗: PR が変えた段階（成果物の置き場か判定記録を変えた段階）と判定の PR の段階 n の不合格。main への PR が、判定記録のある段階の成果物を変え、判定記録を変えていないとき（判定の後の成果物の変更は再判定の PR でだけ main に入る）
  - 警告: PR が変えていない段階の不合格は失敗にせず、「再判定が要る段階」として、PR の注釈と実行の要約（Summary）に出す。警告に出た段階は再判定する（「core への追従」の 6）
- `stage-issues`: ラベル `stage-<n>` の開いている Issue が 0 件であることを確かめる。段階 7 には実装の Issue が無く、0 件で合格になる
- `pr-body`: Issue（`issue-<番号>` の番号）を `gh issue view` で読み、Issue のラベル `stage-<n>` の段階で `gate-check --pr-body --issue` を実行する。workflow `pr-body` にあり、PR の本文を編集したときも動く。段階 8 以降の実装の PR のために置く
- `close-issues`: 実装の PR（`issue-<n>` → `stage-<n>`）のマージで、本文の closing keywords（`Closes #<番号>` など）の Issue を閉じる。GitHub は既定のブランチ以外へのマージでは closing keywords で Issue を閉じない
- 判定の PR（`stage-<n>` → main）は、判定者が判定記録の「人の判定」を書くまで `gate-check` が不合格になる。書いて CI が合格したら、判定者がマージコミットでマージする（GitHub の「Create a merge commit」）。squash と rebase では、判定記録の「対象」のコミットが main の履歴に残らず、以後の `gate-check` が不合格になる（core の L191）
- `iac-check`: `envs/` の下に環境（`*.tf` を持つディレクトリ）があるとき、`terraform fmt -check`、環境ごとの `terraform init -backend=false` と `terraform validate`、環境とモジュールごとの tflint（`.tflint.hcl`）を行う。環境が無ければ（雛形の状態）検査せずに合格する。`observability/` と `controls/` は無ければ検査しない
- `security-scan`（段階 11）: actions の部品 `trivy-scan` が、版と SHA-256 で固定した Trivy で、IaC（`envs/`、`modules/`、`observability/`、`controls/` のうち `*.tf` を持つもの）の設定と、`docs/07-nfr/inputs.md` の 6-3（fe）と 5-7（be）の固定先の `package-lock.json` を検査する（重大度は HIGH と CRITICAL）。job は `permissions: contents: read` だけで、environment、`id-token: write`、AWS の認証、secret を持たない。fe と be は公開のリポジトリを認証情報なしで取り出し、依存を入れない
  - 失敗: 判定記録 `gates/gate-11.md` が木にあるとき、除外（`.trivyignore.yaml`。`CLAUDE.md` の「脆弱性スキャンの除外（段階 11）」）に無い指摘、期限切れの除外、形の誤った除外。無い間は指摘を警告と Summary に出すだけで合格する。入力記録の行が読めない、取り出せない、lock ファイルが無いときは、判定記録の有無によらず失敗する
  - 対象が無いとき: 入力記録が無く（段階 7 の前と雛形の状態）、`*.tf` も無ければ、検査せずに合格する（結果の `skipped` に出る）
  - 結果は job のログに接頭辞 `ccsdd-result ` の 1 行の JSON で出て、11-1 の skill が main の最新の実行から読む。11-1 の前に、main で 1 回以上動いている要がある（段階 11 の手順の「始める条件」）。部品の入力と結果の行の項目は actions の README の「段階 11 の脆弱性スキャンの部品」
- `plan`: 同じリポジトリのブランチからの PR だけで動き、フォークからの PR では skipped になる（`pull_request_target` は使わない）。secret `AWS_PLAN_ROLE_ARN` のロールを OIDC で引き受け、secret `TF_STATE_BUCKET` の state で環境ごとに plan する。要約（追加・変更・削除・置き換えの件数とアドレス、置き換えの理由の属性の名前、変更のある出力の名前）は実行の要約と PR のコメントに出る。Terraform の出力（リソースの ID と属性の値を含む）は実行のログに出さず、ログには件数と、診断の重さと要約（伏せたもの）と位置だけが出る（core の L510）。属性の値の差分は PR のコードの差分で確かめる。workflow `apply` の job `plan` と `apply` も同じ。環境が無ければ、認証もせずに合格する
- `plan` と `apply` の state のロック: PR の plan と workflow `apply` の plan と apply は同じ state のロックを取り、取れなければ 5 分まで待つ（部品の `-lock-timeout=5m`。core の L407）。5 分待っても取れなければ失敗し、workflow `apply` の実行は承認待ちにならない。所有者が、ロックを持つ実行が終わった後に、失敗した実行を再実行する
- `plan` と `apply` の New Relic の値（段階 9）: リポジトリの変数 `NEW_RELIC_API_KEY_PARAMETER` があるときだけ、ロールを引き受けた後に、secret `NEW_RELIC_ACCOUNT_ID`（アカウント ID）と変数 `NEW_RELIC_REGION` を確かめて `NEW_RELIC_ACCOUNT_ID`・`NEW_RELIC_REGION` を環境変数に入れ、actions の部品 `ssm-parameter-env` でそのパラメータ（User キー）を読んで伏せ、`NEW_RELIC_API_KEY` に入れる。変数が無ければ（雛形自身と段階 9 の前の製品）、この 2 つの step は skipped になり、plan と apply は段階 9 の前と同じに動く。secret `ALERT_EMAIL` と変数 `ALERT_TEST_THRESHOLDS`（無ければ `{}`）は、いつも `TF_VAR_alert_email`・`TF_VAR_alert_test_thresholds` で渡す（変数を宣言していなければ Terraform は読まない）。設定は「New Relic の準備」
- `apply`（workflow `apply`）: `envs/`、`modules/`、`observability/`、`controls/` を変えた main への push と手動の起動で動く。環境（`envs/` の下の `*.tf`）が無ければ、job `environments` だけが動き、`plan` と `apply` は skipped になる（認証も承認待ちも無い）。job `plan` が 1 つの job で全環境の plan を出し、リソースか出力の変更（追加・変更・削除）のある環境の一覧を作る。job `apply` は、その一覧の環境ごとに 1 つずつ、environment（環境の名前）の承認で止まる。変更のある環境が無ければ、job `apply` は skipped になり、承認待ちにならない（core の L401。例: 起動の条件のディレクトリの `.gitkeep` だけを変えたマージ）。承認の後に、environment の secret `AWS_APPLY_ROLE_ARN` のロールで、同じ環境の plan のファイルを作って apply する。承認の後に plan し直すため、承認した plan と適用する内容は、その間の AWS 側の変更でずれうる（apply は同時に実行しない。ずれは job `apply` の Summary で確かめる）
- workflow `deploy`: 所有者が `gh workflow run deploy.yml --ref main -f environment=<環境>` で起動する。実行の名前は `deploy <環境>`（`run-name`）。job は次の順で動く

  | job | 権限 | environment | AWS の認証 | 実行するコード |
  |---|---|---|---|---|
  | `check` | `contents: read` | なし | なし | Terraform と tflint（環境の名前と `envs/<環境>/` を確かめる） |
  | `read-outputs` | `contents: read`、`id-token: write` | なし | plan 用のロール | Terraform（出力 `be_url` と、`envs/<環境>/` が宣言していれば `browser_application_id`・`browser_license_key` を読む） |
  | `build-fe`、`build-be` | `contents: read` | なし | なし | 製品の fe と be（`npm ci`、`npm run build`）。`docs/07-nfr/inputs.md` の 6-3 と 5-7 のコミット |
  | `deploy-fe`、`deploy-be` | `contents: read`、`id-token: write` | `<環境>`（承認で止まる） | apply 用のロール | Terraform と AWS CLI だけ（artifact を配る） |
  | `smoke` | `contents: read`、`id-token: write` | なし | plan 用のロール | Terraform と curl（`docs/08-infra/environments.md` の「疎通の確認」の表） |

  - 製品のコードとその依存は、認証情報も `id-token: write` も持たない `build-fe` と `build-be` だけで動かす。配布物は artifact（`fe-<コミット>`、`be-<コミット>`。保持 1 日）でデプロイの job へ渡す
  - `check` は、environment を参照する job より前に、手入力の環境の名前を確かめる（存在しない名前の environment を参照すると、GitHub は保護の無い environment を作る）
  - ロールバックは、前に成功した実行を Re-run all jobs で再実行する。元の実行のコミットの入力記録を読み直し、ビルドからやり直すため、artifact の保持期限を過ぎていても動く。Re-run failed jobs は使わない（成功したビルドの job が再実行されず、期限切れの artifact を取り出せない）
  - BE のホストを入れ替えた apply の後（段階 9 などでユーザーデータを変えたとき）も、8-8 の稼働記録のデプロイの実行を Re-run all jobs で再実行して承認し、job `smoke` の成功を確かめる。入れ替えたホストは配布物を持たない。8-8 のデプロイの実行から 30 日を過ぎたとき、または 8-8 のデプロイの後にデプロイの workflow が読む出力を足した・変えたときは、再実行でなく、8-7 から新しいデプロイの実行でやり直す（`CLAUDE.md` の「BE のホストのライセンスキー」、[`.ccsdd/docs/reference/process/stages/stage-08.md`](./.ccsdd/docs/reference/process/stages/stage-08.md) の「デプロイ」）
  - 配る先の出力の名前は `CLAUDE.md` の「デプロイの workflow が読む出力」
  - `build-fe` は、BE の URL を `VITE_API_BASE_URL`、ブラウザエージェントの値（段階 9）を `VITE_NEW_RELIC_APPLICATION_ID`・`VITE_NEW_RELIC_LICENSE_KEY` でビルドに渡す。ブラウザの出力を宣言していない環境（段階 9 の前）では、ブラウザの 2 つを渡さない
  - リリース（段階 12）: GATE-12 の判定の PR のマージの後に、所有者が 12-1 のリリース計画の「手順」のとおりに起動し、`deploy-fe` と `deploy-be` の承認待ちを build の job の結果を確かめてから承認する。12-3 の skill は、main の実行のうち実行の名前が `deploy <計画の範囲の環境>` のものを読んで記録する（`run-name` の無い workflow では実行の名前が `deploy` だけで、見つからない）。判定の PR のマージより前の実行はリリースとして読まない
  - リリースのロールバック: 計画の「ロールバック」の「デプロイの再実行」の行の実行を、所有者が Re-run all jobs で再実行して承認する。再実行はその実行の日から 30 日まで。12-3 を起動し直すと、実施の履歴にロールバックの行が足される
  - リリース記録の PR（`stage-12` → main。題 `docs: 12-3 リリース記録`）は、12-3 の skill が作る。判定の PR と同じ種類で、`gate-check` が段階 12 を検査する。所有者が CI の合格を確かめてマージコミットでマージし、計画の告知のとおりに利用者へ知らせる。最新の実施が合格でロールバックが「なし」の記録のマージでフローが完了する
  - 手順は [`.ccsdd/docs/how-to/stages/stage-12.md`](./.ccsdd/docs/how-to/stages/stage-12.md) の「手順の表」「デプロイの起動と承認」「ロールバック」「不具合の取り込み」
- workflow `system-test`（段階 10）: 所有者が起動し、job `approve` の承認待ちを実行の画面（Review deployments）で承認する。起動の前に 10-3 の「上限」を確かめ、承認の前に job `check` の成功と実行の入力（環境、試験の種類、シナリオ）を確かめる。手順は [`.ccsdd/docs/how-to/stages/stage-10.md`](./.ccsdd/docs/how-to/stages/stage-10.md) の「試験の起動と承認」:

  ```bash
  gh workflow run system-test.yml --ref main -f environment=<環境> -f test=integration                 # 外部結合試験
  gh workflow run system-test.yml --ref main -f environment=<環境> -f test=load -f scenario=TST-<n>    # 負荷試験（シナリオごとに 1 つずつ）
  gh run list --workflow system-test.yml --limit 5                                                     # 実行の名前は system-test integration <環境>、system-test load TST-<n> <環境>
  ```

  | job | 権限 | environment | AWS の認証 | 実行するコード |
  |---|---|---|---|---|
  | `check` | `contents: read` | なし | なし | Terraform と tflint（環境の名前と `envs/<環境>/`）、k6（スクリプトの検査と負荷の上限の検査。試験はしない） |
  | `read-outputs` | `contents: read`、`id-token: write` | なし | plan 用のロール | Terraform（出力 `fe_url`・`be_url` を読む） |
  | `approve` | なし | `<環境>`（承認で止まる） | なし | 固定の文を出すだけ |
  | `run` | `contents: read` | なし | なし | k6（`check` が検査したコミットのスクリプトで試験する） |
  | `sli` | `contents: read`、`id-token: write` | なし | plan 用のロール | curl と jq（負荷試験だけ。SLI の NRQL を NerdGraph で実行する） |

  - 製品の試験のスクリプトは、認証情報も environment も持たない `check` と `run` だけで動かす。スクリプトの決まりは `CLAUDE.md` の「k6 のスクリプトの決まり（段階 10）」
  - 試験のファイルは、リモートに `stage-10` があればその先端から、無ければ main から読む
  - `sli` は、段階 9 の「New Relic の準備」の値（変数 `NEW_RELIC_API_KEY_PARAMETER`・`NEW_RELIC_REGION`、secret `NEW_RELIC_ACCOUNT_ID`）を使い、plan 用のロールで User キーのパラメータを読む。変数 `NEW_RELIC_API_KEY_PARAMETER` が無ければ失敗する。k6 のしきい値の不合格で `run` が失敗しても動き、k6 を実行する前に止まったときは動かない
  - 結果は `run` と `sli` のログに、接頭辞 `ccsdd-result ` の 1 行の JSON で出て、10-4・10-5 の skill が読む
  - 同じ環境の試験は同時に 1 つだけ動く。後から起動した実行は前の実行が終わるまで待機（Pending）する。待機は 1 つだけで、さらに後の実行を起動すると、待機中の実行は取り消される
  - `system-test.yml` と `docs/10-system-test/` は、workflow `apply` の push の対象（`envs/`、`modules/`、`observability/`、`controls/`）に当たらない
- 段階 11 の成果物（`docs/11-security-cost/`）と `.trivyignore.yaml`、段階 12 の成果物（`docs/12-release/`）と `deploy.yml` も、workflow `apply` の push の対象に当たらない
- ruleset `main` の必須チェックは、PR で動く job のすべて（`core-lock`、`gate-check`、`stage-issues`、`pr-body`、`iac-check`、`security-scan`、`plan`）。条件に当たらずに動かなかった job（skipped）は、GitHub が合格として扱う。承認の件数は 0（TI4）。`security-scan` は判定の後の main で除外に無い指摘が出るとマージを止める（core の L370）
- `stage-<n>` と `issue-<n>` はマージ後に GitHub の自動削除（`delete_branch_on_merge`）で消える。ruleset `stage` は削除を禁止しない

## 4. AWS と GitHub の連携の準備

段階 8 の小項目 8-5 で、所有者が手元で行う（[`.ccsdd/docs/how-to/stages/stage-08.md`](./.ccsdd/docs/how-to/stages/stage-08.md) の手順の表の 6 と 7）。AWS 側の最初の準備（`bootstrap/`）を apply し、その出力を GitHub の secret と変数へ渡し、environment を作る。Claude は apply と GitHub の設定を行わない。

`bootstrap/` が作るもの:

| リソース | 名前 | 用途 |
|---|---|---|
| S3 バケット | `<name_prefix>-tfstate-<アカウント ID>-<リージョン>` | Terraform の state とロックファイル（バージョニング、暗号化、公開の禁止、TLS 以外の拒否、`prevent_destroy`） |
| IAM ロール | `github-actions-<github_repo>-plan` | PR と main の plan、疎通の確認（`ReadOnlyAccess` と state のロックファイルの読み書き） |
| IAM ロール | `github-actions-<github_repo>-apply` | environment の承認の後の apply とデプロイ（`AdministratorAccess`） |
| AWS Budgets の予算 | `<name_prefix>-monthly` | 月額の予算のメール通知（実績 80 %・100 %、予測 100 %） |
| OIDC プロバイダ | `token.actions.githubusercontent.com` | `create_oidc_provider = true` のときだけ作る |

- 予算は、段階 11 の 11-3 の予算アラートの置き場の 1 つ（`bootstrap/budget.tf`）。上限と通知先は値のファイル（コミットしない）にあり Claude は確かめられないため、判定者が GATE-11 の前に AWS の Budgets の画面で確かめる。費用の実績も所有者が AWS の請求の画面で確かめて 11-8 に渡す。手順は [`.ccsdd/docs/how-to/stages/stage-11.md`](./.ccsdd/docs/how-to/stages/stage-11.md) の「費用の実績を渡す」「判定を伝える（11-9）」

### 4-1. 前の確かめ

1. 前提（「製品リポジトリの作り方」の前提の表の段階 8 の行）を確かめる
2. 8-2 の環境（`docs/08-infra/environments.md` の「環境」の表）の名前を控える。`envs/<環境>` と GitHub の environment に同じ名前を使う
3. アカウントに GitHub Actions 用の OIDC プロバイダがあるかを確かめる。`token.actions.githubusercontent.com` で終わる ARN が出れば有る（`create_oidc_provider` は既定の false のまま）。何も出なければ無い（`create_oidc_provider = true` にする）:

   ```bash
   aws iam list-open-id-connect-providers --query "OpenIDConnectProviderList[].Arn" --output text
   ```

4. リポジトリの OIDC トークンの `sub` の接頭辞を控える。`repo:<組織>/<製品>-infra` か `repo:<組織>@<数字>/<製品>-infra@<数字>` の形の 1 行が出る。4-2 の 1 で `oidc_subject_prefix` に書く:

   ```bash
   gh api repos/<組織>/<製品>-infra/actions/oidc/customization/sub --jq .sub_claim_prefix
   ```

### 4-2. bootstrap の apply

すべて `bootstrap/` で実行する。

1. 値のファイルを作り、`name_prefix`、`github_org`、`github_repo`、`github_environments`、`budget_email`、`oidc_subject_prefix`（4-1 の 4 で控えた 1 行。例: `oidc_subject_prefix = "repo:<組織>@<数字>/<製品>-infra@<数字>"`）を書く（`terraform.tfvars` はコミットしない）:

   ```bash
   cd bootstrap
   cp terraform.tfvars.example terraform.tfvars
   ```

2. 初期化して plan する:

   ```bash
   terraform init      # Terraform has been successfully initialized! が出る
   terraform plan      # Plan: 11 to add, 0 to change, 0 to destroy.（OIDC プロバイダを作るときは 12 to add）が出る
   ```

3. apply する。計画を確かめて `yes` を入力する:

   ```bash
   terraform apply     # Apply complete! Resources: 11 added, 0 changed, 0 destroyed.（OIDC プロバイダを作るときは 12 added）が出る
   ```

4. state を作ったバケットへ移す。バケット名をシェルの変数に入れ（何も表示されない）、`backend.tf.example` を写して `region` を `terraform.tfvars` の `region` と揃える。`backend.tf` はバケット名を含まないのでコミットしてよい。Git Bash:

   ```bash
   BUCKET=$(terraform output -raw state_bucket_name)
   cp backend.tf.example backend.tf
   terraform init -migrate-state "-backend-config=bucket=$BUCKET"   # 移すかを聞かれたら yes。Successfully configured the backend "s3"! が出る
   terraform plan      # No changes. Your infrastructure matches the configuration. が出る
   ```

   PowerShell は 1 行目を `$BUCKET = terraform output -raw state_bucket_name` にし、2 行目を `Copy-Item backend.tf.example backend.tf` にする（3・4 行目は同じ）

5. 手元に残った state のファイル（`terraform.tfstate`、`terraform.tfstate.backup`）を消す。`terraform state list` がリソースの一覧を出すこと（S3 の state を読めていること）を確かめてから消す

- 2・3: plan は同じ名前のリソースが既にあるかを確かめない。名前が衝突すると apply の途中で失敗する（下の「名前の衝突」）
- 4: バケット名は `backend.tf` を置く前に読む。置いた後は、init し直すまで `terraform output` が backend の初期化を求めて失敗する
- 4: 別の場所（clone し直した後など）で init するときも `-backend-config=bucket=...` が要る。毎回の入力を省くなら、`bucket = "<バケット名>"` の 1 行を書いた `backend.hcl`（コミットしない）を置き、`terraform init -backend-config=backend.hcl` とする
- 出力のうちアカウント ID を含むもの（`state_bucket_name`、`plan_role_arn`、`apply_role_arn`）は `sensitive` で、apply の表示に出ない。`terraform output -raw <名前>` でだけ読める

名前の衝突（apply の途中のエラー）:

| リソース | エラー | 対処 |
|---|---|---|
| S3 バケット | `BucketAlreadyOwnedByYou` | 以前の apply の残りなら `terraform import aws_s3_bucket.state <バケット名>`。別の用途なら `name_prefix` を変える |
| IAM ロール | `EntityAlreadyExists` | 以前の apply の残りなら `terraform import aws_iam_role.plan github-actions-<github_repo>-plan`（apply も同じ形）。別の用途なら `github_repo` を確かめる |
| 予算 | `DuplicateRecordException` | 以前の apply の残りなら `terraform import aws_budgets_budget.monthly <アカウント ID>:<name_prefix>-monthly`。別の用途なら `name_prefix` を変える |
| OIDC プロバイダ | `EntityAlreadyExists` | `create_oidc_provider = false` にする（同じ URL のプロバイダはアカウントに 1 つ） |

- エラーより前に作れたリソースは state に残る。衝突を解消してから `terraform apply` をやり直せば、残りだけを作る
- `create_oidc_provider = false` で plan が「client_id_list（Audience）に sts.amazonaws.com が無い」で止まったら、既存のプロバイダに Audience `sts.amazonaws.com` を足してから plan し直す

うまくいかないとき（apply の後）:

- 製品の PR の CI の job `plan` が `Not authorized to perform sts:AssumeRoleWithWebIdentity` で失敗した: `terraform.tfvars` の `oidc_subject_prefix` が、4-1 の 4 のコマンドの出力と同じかを確かめる。違えば直して、4-2 の 3 と同じく `terraform apply` で更新する（ロールの信頼ポリシーだけが変わる）

### 4-3. GitHub の設定

`bootstrap/` で、`<組織>/<製品>-infra` と `<環境>` を置き換えて実行する。値は `terraform output -raw` から直接渡し、画面に出さない。`<環境>` が複数あれば、environment と apply 用のロールの secret を環境ごとに行う。

| 名前 | 種類 | 置き場 | 値 |
|---|---|---|---|
| `AWS_PLAN_ROLE_ARN` | secret | リポジトリ | plan 用のロールの ARN |
| `TF_STATE_BUCKET` | secret | リポジトリ | state のバケット名 |
| `AWS_APPLY_ROLE_ARN` | secret | environment `<環境>` | apply 用のロールの ARN |
| `AWS_REGION` | 変数 | リポジトリ | リージョン |

1. environment を作り、承認者を所有者にし、デプロイできるブランチを main に限る（Git Bash）:

   ```bash
   REPO=<組織>/<製品>-infra
   ENV=<環境>
   OWNER_ID=$(gh api user --jq .id)
   gh api -X PUT "repos/$REPO/environments/$ENV" --input - <<EOF
   {"prevent_self_review": false,
    "reviewers": [{"type": "User", "id": $OWNER_ID}],
    "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
   EOF
   gh api -X POST "repos/$REPO/environments/$ENV/deployment-branch-policies" -f name=main -f type=branch
   ```

   PowerShell:

   ```powershell
   $REPO = "<組織>/<製品>-infra"
   $ENV_NAME = "<環境>"
   $OWNER_ID = gh api user --jq .id
   @{ prevent_self_review = $false
      reviewers = @(@{ type = "User"; id = [int64]$OWNER_ID })
      deployment_branch_policy = @{ protected_branches = $false; custom_branch_policies = $true }
   } | ConvertTo-Json -Depth 5 | gh api -X PUT "repos/$REPO/environments/$ENV_NAME" --input -
   gh api -X POST "repos/$REPO/environments/$ENV_NAME/deployment-branch-policies" -f name=main -f type=branch
   ```

   environment の JSON が返り、`protection_rules` に `required_reviewers` がある。2 つ目の呼び出しは `"name": "main"` を返す

2. secret と変数を入れる。各行がエラーなく終わり、値は画面に出ない:

   ```bash
   gh secret set AWS_PLAN_ROLE_ARN --repo <組織>/<製品>-infra --body "$(terraform output -raw plan_role_arn)"
   gh secret set TF_STATE_BUCKET --repo <組織>/<製品>-infra --body "$(terraform output -raw state_bucket_name)"
   gh secret set AWS_APPLY_ROLE_ARN --repo <組織>/<製品>-infra --env <環境> --body "$(terraform output -raw apply_role_arn)"
   gh variable set AWS_REGION --repo <組織>/<製品>-infra --body "$(terraform output -raw region)"
   ```

3. 外部の貢献者の workflow の承認が `all_external_contributors` かを確かめる（「製品リポジトリの作り方」の 4 で設定済み）:

   ```bash
   gh api repos/<組織>/<製品>-infra/actions/permissions/fork-pr-contributor-approval --jq .approval_policy   # all_external_contributors が出る
   ```

4. 設定を読み取りで確かめる。8-5 の skill も同じ読み取りで確かめて記録する:

   ```bash
   gh secret list --repo <組織>/<製品>-infra                 # AWS_PLAN_ROLE_ARN と TF_STATE_BUCKET が出る
   gh secret list --repo <組織>/<製品>-infra --env <環境>    # AWS_APPLY_ROLE_ARN が出る
   gh variable list --repo <組織>/<製品>-infra               # AWS_REGION が出る
   gh api repos/<組織>/<製品>-infra/environments --jq '.environments[].name'   # <環境> が出る
   ```

- 1: `prevent_self_review: false` は、所有者が自分の起動した実行を承認できるようにする。required reviewers は、Free・Pro・Team のプランでは公開リポジトリだけで使える
- 1: apply 用のロールは environment の `sub`（`repo:<組織>/<製品>-infra:environment:<環境>`）だけを信頼し、`sub` はブランチを含まない。ブランチの制限は、environment のデプロイできるブランチ（main）で掛ける
- 2: `TF_STATE_BUCKET` は plan・apply・デプロイ・疎通のすべての job が使うため、リポジトリに置く
- 環境の backend の書き方は `terraform output -raw workload_backend_config_example` で見られる（state の key は `<github_repo>/<環境>/terraform.tfstate`）。8-6 の最初の実装の PR の plan で、OIDC と state の接続を確かめる

## 5. New Relic の準備

段階 9 で、所有者が手元で行う（[`.ccsdd/docs/how-to/stages/stage-09.md`](./.ccsdd/docs/how-to/stages/stage-09.md) の「New Relic の準備」）。キーは SSM Parameter Store に置き、GitHub の secret に置かない。値を Claude に渡さない。Claude はパラメータ、GitHub の変数と secret の設定、BE の停止と再開を行わない。段階 10 の workflow `system-test` の job `sli`（負荷試験の SLI の実測）も、この節の User キーのパラメータ、変数、secret と plan 用のロールを使う。段階 10 で足す値は無い。

置く値:

| 名前 | 種類 | 置き場 | 値 |
|---|---|---|---|
| `/newrelic/user-api-key`（名前は例） | SSM の SecureString | AWS（変数 `AWS_REGION` のリージョン。東京） | New Relic の User キー（Terraform の provider が使う） |
| `/newrelic/license-key` | SSM の SecureString | 同上 | New Relic のライセンスキー（BE のホストのエージェントが使う。名前は `CLAUDE.md` の「BE のホストのライセンスキー」） |
| `NEW_RELIC_API_KEY_PARAMETER` | 変数 | リポジトリ | User キーのパラメータ名 |
| `NEW_RELIC_ACCOUNT_ID` | secret | リポジトリ | New Relic のアカウント ID（数字） |
| `NEW_RELIC_REGION` | 変数 | リポジトリ | New Relic のリージョン（`US` か `EU`） |
| `ALERT_EMAIL` | secret | リポジトリ | 通知先のメールアドレス |
| `ALERT_TEST_THRESHOLDS` | 変数 | リポジトリ | 発報試験のときだけ置く（段階 9 の手順の「発報試験」） |

- 2 つのパラメータは、製品によらず所有者が使う。Terraform で管理せず、環境の破棄でも消さない（core の L337）
- 変数 `NEW_RELIC_API_KEY_PARAMETER` を入れた後の plan と apply は、`NEW_RELIC_ACCOUNT_ID` と `NEW_RELIC_REGION` が無いと失敗する（「CI と ruleset」の `plan` と `apply` の New Relic の値）
- アカウント ID は変数に置かない。変数は実行のログで自動では伏せられず、step の見出しに値が出る（core の L337）

### 5-1. アカウントとキー

1. New Relic のアカウントを用意し、アカウント ID とリージョン（US か EU）を控える
2. New Relic の API キーの画面で User キーを作り、ライセンスキー（License key）を確かめる。どちらも画面から写すだけにし、ファイルとチャットに残さない

### 5-2. SSM のパラメータ

AWS のコンソールか aws CLI で、2 つのパラメータを SecureString（標準、AWS 管理の鍵 `alias/aws/ssm`）で作る。

- コンソール: Systems Manager の Parameter Store で「パラメータの作成」を選び、名前、利用枠「標準」、タイプ「SecureString」、KMS キーのソース「現在のアカウント」と KMS キー ID `alias/aws/ssm` を選び、値を貼り付ける
- aws CLI（Git Bash）: 値を入力の伏せた `read` で受け、端末の履歴に残さない。`--key-id` を省くと AWS 管理の鍵を使う:

  ```bash
  read -rs NR_VALUE   # User キーを貼り付けて Enter（画面に出ない）
  aws ssm put-parameter --name /newrelic/user-api-key --type SecureString --value "$NR_VALUE" --query Version --output text   # 1 が出る
  read -rs NR_VALUE   # ライセンスキーを貼り付けて Enter
  aws ssm put-parameter --name /newrelic/license-key --type SecureString --value "$NR_VALUE" --query Version --output text   # 1 が出る
  unset NR_VALUE
  aws ssm describe-parameters --parameter-filters "Key=Name,Values=/newrelic/user-api-key,/newrelic/license-key" --query "Parameters[].[Name,Type]" --output text   # 2 行とも SecureString が出る
  ```

- 値を直すときは、`put-parameter` に `--overwrite` を足す

### 5-3. GitHub の変数と secret

`<組織>/<製品>-infra` を置き換えて実行する。アカウント ID とメールアドレスは、伏せた `read` で受けて渡す（Git Bash）:

```bash
REPO=<組織>/<製品>-infra
gh variable set NEW_RELIC_API_KEY_PARAMETER --repo "$REPO" --body /newrelic/user-api-key
gh variable set NEW_RELIC_REGION --repo "$REPO" --body US   # EU のアカウントなら EU
read -rs NR_VALUE   # アカウント ID を入力して Enter
gh secret set NEW_RELIC_ACCOUNT_ID --repo "$REPO" --body "$NR_VALUE"
read -rs NR_VALUE   # 通知先のメールアドレスを入力して Enter
gh secret set ALERT_EMAIL --repo "$REPO" --body "$NR_VALUE"
unset NR_VALUE
gh variable list --repo "$REPO"   # NEW_RELIC_API_KEY_PARAMETER、NEW_RELIC_REGION が出る
gh secret list --repo "$REPO"     # NEW_RELIC_ACCOUNT_ID、ALERT_EMAIL が出る
```

- 最初の監視の実装の PR の CI の job `plan` で、plan 用のロールがパラメータを読めることと、New Relic の認証が通ることを確かめる

### 5-4. plan 用のロールがパラメータを読めないとき

job `plan` の step「New Relic の User キーを SSM Parameter Store から読み…」が「読む権限が無い（権限の問題）」で失敗したら（workflow `system-test` の job `sli` の同じ名前の step も同じ）、`bootstrap/` の plan 用のロールに、そのパラメータだけを読む権限を足す。雛形のファイルを直さず、新しいファイル `bootstrap/newrelic.tf` に書く（「core への追従」の 3 は雛形のファイルを名指しで写すため、このファイルは残る）:

```hcl
# plan 用のロールが New Relic の User キーのパラメータを読む（README の「New Relic の準備」の 5-4）
resource "aws_iam_role_policy" "plan_newrelic_parameter" {
  name = "read-newrelic-user-api-key"
  role = aws_iam_role.plan.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ssm:GetParameter"
      Resource = "arn:${local.partition}:ssm:${var.region}:${local.account_id}:parameter/newrelic/user-api-key"
    }]
  })
}
```

1. `Resource` の末尾を、変数 `NEW_RELIC_API_KEY_PARAMETER` のパラメータ名（先頭の `/` を除く）にする
2. `bootstrap/` で `terraform plan`（`Plan: 1 to add, 0 to change, 0 to destroy.` が出る）を確かめてから `terraform apply` する
3. PR の job `plan` を再実行する（`gh run rerun <実行の ID> --failed`）

- パラメータの鍵が AWS 管理の鍵（`alias/aws/ssm`）でなければ、`Action` に、その鍵の ARN に絞った `kms:Decrypt` の文を足す
- `bootstrap/newrelic.tf` はアカウント ID を含まないため、コミットしてよい

### 5-5. BE の停止と再開

発報試験の「BE の停止」（段階 9 の手順の「発報試験」）で、Systems Manager の Run Command でユニット `app` を止め、通知を受けた後に Runbook の初動で再開する（Git Bash）:

```bash
INSTANCE=$(aws ec2 describe-instances --filters "Name=tag:Project,Values=<製品>" "Name=tag:Environment,Values=<環境>" "Name=instance-state-name,Values=running" --query "Reservations[].Instances[].InstanceId" --output text)
CMD=$(aws ssm send-command --instance-ids "$INSTANCE" --document-name AWS-RunShellScript --parameters 'commands=["systemctl stop app"]' --query Command.CommandId --output text)
aws ssm get-command-invocation --command-id "$CMD" --instance-id "$INSTANCE" --query Status --output text   # Success が出る（InProgress なら少し待って繰り返す）
```

- 再開は、2 行目の `systemctl stop app` を `systemctl start app` にして 2・3 行目を実行する。動いているかは `systemctl is-active app`（Run Command の出力に `active`）で確かめる
- 1 行目は、構成規約の `default_tags`（`Project`、`Environment`）でインスタンスを探す。インスタンスの ID が 1 つだけ出ることを確かめる

### 5-6. PoC の終わりに消す物と消さない物

| 対象 | 扱い | 消し方 |
|---|---|---|
| Terraform が作った New Relic のリソース（アラート条件、通知、ダッシュボード、ブラウザのアプリなど） | 消す | 環境の破棄（`terraform destroy`）で消える |
| GitHub の変数 `NEW_RELIC_API_KEY_PARAMETER`・`NEW_RELIC_REGION`・`ALERT_TEST_THRESHOLDS`、secret `NEW_RELIC_ACCOUNT_ID`・`ALERT_EMAIL` | 消す（リポジトリを残すとき） | `gh variable delete <名前> --repo <組織>/<製品>-infra`、`gh secret delete <名前> --repo <組織>/<製品>-infra` |
| SSM のパラメータ（User キー、ライセンスキー） | 消さない | — |
| New Relic のアカウントと User キー | 消さない | — |

- 2 つのパラメータとキーは、製品によらず所有者が使う（core の L337）。キーを無効にするときは、New Relic の画面でキーを消し、パラメータも消す
- 手元で `terraform destroy` するときは、New Relic の provider の認証を環境変数で渡す（`NEW_RELIC_API_KEY` は `aws ssm get-parameter --name <パラメータ名> --with-decryption --query Parameter.Value --output text` を直接代入し、画面に出さない。`NEW_RELIC_ACCOUNT_ID` と `NEW_RELIC_REGION` も入れる）

## 6. core への追従

公開した版（core の [変更履歴](https://github.com/k3-ccsdd-ecosystem/core/blob/main/docs/reference/ecosystem/changelog.md) の 1 件）に上げるとき、製品の spec リポジトリの更新の Issue に書いた版で、上げる製品リポジトリごとに行う。版には、core の配布物と、雛形の変更（雛形の CI が呼ぶ actions の部品の版を含む）が入る。雛形を更新しても、既に作った製品リポジトリには届かない。手順と確かめ方（更新の Issue を作る入口と、閉じる出口を含む）は [`.ccsdd/docs/how-to/common.md`](./.ccsdd/docs/how-to/common.md) の「core への追従」、決まりは [`.ccsdd/docs/reference/process/common.md`](./.ccsdd/docs/reference/process/common.md) の「core への追従」にある。この節は、その手順の番号ごとに、infra で使うコマンドと写すファイルを示す。

1. 追従の作業ブランチを作る:

   ```bash
   git fetch origin main
   git switch --no-track -C chore/sync-core origin/main   # -C: 手元に前の作業ブランチが残っていても作り直す
   ```

2. core のクローンで、更新の Issue に書いた版の core のコミット（40 桁）を表示し、同じコミットを渡して配布スクリプトを実行する。雛形の種類（infra）は `core.lock` から読むので、`--type` は付けない:

   ```bash
   git fetch origin
   git switch --detach <版の core のコミット>   # 配布スクリプトも、版のものを使う
   scripts/sync-core.sh --target <製品リポジトリのパス> --ref <版の core のコミット>
   ```

3. 雛形から写すファイルを、更新の Issue に書いた版の template-infra のコミット（40 桁）から写す。写すのは、「ディレクトリとファイル」で変更のしかたが「雛形に合わせる」のパスのすべて:

   ```bash
   git fetch https://github.com/k3-ccsdd-ecosystem/template-infra <版の template-infra のコミット>   # 40 桁。先頭 7 桁では取れない
   git restore --source=FETCH_HEAD --staged --worktree -- CLAUDE.md .gitignore .gitattributes .tflint.hcl .github/workflows .github/rulesets envs/.gitkeep modules/.gitkeep observability/.gitkeep
   git restore --source=FETCH_HEAD --staged --worktree -- bootstrap/versions.tf bootstrap/variables.tf bootstrap/main.tf bootstrap/state.tf bootstrap/iam.tf bootstrap/budget.tf bootstrap/outputs.tf bootstrap/backend.tf.example bootstrap/terraform.tfvars.example bootstrap/.terraform.lock.hcl
   git status --short   # 雛形と違っていたファイルだけが出る
   ```

4. 配布物を照合してコミットし、PR を作ってマージする。PR の本文に書く事項（core の前の版と新しい版、写した雛形のファイル、写す元の雛形の 40 桁のコミット）は、how-to の「core への追従」の 4 の注記にある。照合は、製品リポジトリで `git add .ccsdd .claude core.lock` を実行してから、core のクローンで行う:

   ```bash
   scripts/sync-core.sh --target <製品リポジトリのパス> --check   # 不一致 0 件
   ```

5. 段階の作業ブランチ `stage-<n>` に main を取り込む:

   ```bash
   git fetch origin
   git switch stage-<n>
   git merge --ff-only origin/stage-<n>   # リモートに stage-<n> があるときだけ。ローカルの stage-<n> をリモートに合わせる
   git merge --no-edit origin/main        # --no-edit: マージコミットのメッセージのエディタを開かない
   git push origin stage-<n>              # リモートに stage-<n> があるときだけ
   ```

6. 作り終えた小項目ごとの機械チェックを行い、再判定する。不合格の小項目は `bash .ccsdd/scripts/run-stage.sh <n> <小項目 ID>` で起動し直す。再判定は、判定の小項目に契機を渡して起動する:

   ```bash
   node .ccsdd/gate-checker/dist/gate-check.mjs --stage <n> --root . --subitem <小項目 ID>
   bash .ccsdd/scripts/run-stage.sh <n> <判定の小項目 ID> "契機: core への追従 <4 の PR の URL>"
   ```

- 1: 4 で作業ブランチの push が拒否されたら（リモートに前の追従の作業ブランチが残っている）、進めずに所有者に報告する
- `core-lock` は `core.lock` の版の sync-core で照合する。`.github/workflows/` は、core を雛形と同じ版以降に配り直してから写す
- 3: `bootstrap/` はファイルを名指しで写す。ディレクトリごと写すと、製品で置いた `bootstrap/backend.tf` が消える（`git restore --source` は雛形に無いファイルを消す）。段階 7 の時点の雛形から作ったリポジトリも、この 3 で段階 8 の分（`bootstrap/`、`envs/`、`modules/`、`.tflint.hcl`、workflow の `apply.yml`・`deploy.yml`）を受け取る。段階 9 の前の雛形から作ったリポジトリも、同じく段階 9 の分（`observability/`、構成規約、workflow の New Relic の値とブラウザの値）を受け取る。段階 10 の前の雛形から作ったリポジトリも、同じく段階 10 の分（workflow の `system-test.yml`、構成規約の「k6 のスクリプトの決まり（段階 10）」）を受け取る。段階 11 の前の雛形から作ったリポジトリも、同じく段階 11 の分（workflow の `ci.yml` の `security-scan` と `apply.yml` の push の対象の `controls/`、ruleset `main` の必須チェックの `security-scan`、構成規約の `controls/` と「脆弱性スキャンの除外（段階 11）」、`.tflint.hcl` のコメント）を受け取る。段階 12 の前の雛形から作ったリポジトリも、同じく段階 12 の分（workflow の `deploy.yml` の `run-name`、構成規約の `docs/12-release/`）を受け取る。`docs/10-system-test/`、`docs/11-security-cost/`、`docs/12-release/` は skill が作るため写さない。製品で置いた `bootstrap/newrelic.tf`（「New Relic の準備」の 5-4）は、名指しで写さないため残る
- 3: `controls/.gitkeep` は写さない。`controls/` は workflow `apply` の push の対象で、製品に無いファイルを写すと、追従の PR のマージで中身の無い apply の実行（全環境の plan。変更が無いため job `apply` は動かない）が起きる（段階 9 の `observability/.gitkeep` で起きた）。`controls/` は 11-6 が最初のモジュールを足すときにでき、無くても `iac-check`、`security-scan`、workflow `apply` は動く（部品 `terraform-check` と `trivy-scan` は無いディレクトリを検査しない）
- 3: `bootstrap/` を既に apply した後に写したら、`bootstrap/` で `terraform plan` を実行し、変更の内容を確かめてから apply する（所有者が行う）
- 3: 写した `.github/rulesets/` の定義（`main.json`、`stage.json`）が変わったら、所有者が、追従の PR のマージの後に、ruleset を適用し直す
  - ruleset の ID: `gh api 'repos/<組織>/<製品>-infra/rulesets?includes_parents=false' --jq '.[] | [.id, .name] | @tsv'` の、名前が定義のファイルの名前（`main`、`stage`）と同じ行の ID
  - 適用: `gh api -X PUT repos/<組織>/<製品>-infra/rulesets/<ID> --input .github/rulesets/<名前>.json`
  - 追従の PR のマージの前に適用すると、足した必須チェックの job を持たない workflow の PR が、報告されない必須チェックを待って止まる
  - 段階 11 の分を写すと `main.json` の必須チェックに `security-scan` が足される。段階 12 の分は必須チェックを変えない
- 3: 段階 12 の 12-3 の前に、`deploy.yml` の `run-name` を写した追従の PR をマージしておく。12-3 は、写した後に起動したデプロイの実行だけを読める（前の実行の名前は `deploy` のまま）
- 製品の README は写さない。手順の写しを持つ製品は、追従の PR のマージの後に、README を「製品リポジトリの作り方」の 5 の形に直す PR を別に出す（追従の PR は配布物と雛形から写すファイルだけを変える）
- 雛形（template-infra）自身も同じ手順で更新する。ただし、更新の Issue は作らず、2 の `<版の core のコミット>` には [core の保守の「版の公開」](https://github.com/k3-ccsdd-ecosystem/core/blob/main/docs/how-to/maintain.md) で決まる core のコミットを渡し、3（雛形から写す）と 5・6（how-to の 5〜9）は行わない。写す元が雛形自身で、雛形は段階の成果物と作業ブランチを持たないため

## 7. ライセンス

この雛形の [LICENSE](./LICENSE)（MIT、`Copyright (c) 2026 k3-ccsdd-ecosystem`）は雛形のファイルに適用される。製品リポジトリは LICENSE を置かない（全権利保留。D26）。テンプレートから作ると LICENSE もコピーされるので、「製品リポジトリの作り方」の 5 で消す。
