# template-infra

CCSDD エコシステム（Claude Code を前提にしたスペック駆動開発）の infra リポジトリの雛形。GitHub のテンプレートとして製品の infra リポジトリ（例: `todo-infra`）を作り、段階 7（非機能要件）を `claude -p` と対話で進める。[core](https://github.com/k3-ccsdd-ecosystem/core) の配布物（`.ccsdd/`、`.claude/`、`core.lock`）、構成規約（`CLAUDE.md`）、成果物ディレクトリ、CI、ruleset の定義を持つ。Terraform の骨組み、plan / apply の workflow、GitHub と AWS の連携は、段階 8 の設計で足す。

製品リポジトリでは、この README を製品の README に書き換え、`docs/decisions-local.md` を消す（「製品リポジトリの作り方」の 5）。

この README の構成:

1. 製品リポジトリの作り方
2. ディレクトリとファイル
3. CI と ruleset
4. core への追従
5. ライセンス

段階の進め方と判定は `.ccsdd/docs/` にある（段階ごとの手順は [`how-to/stages/`](./.ccsdd/docs/how-to/stages/)、段階に共通の操作は [`how-to/common.md`](./.ccsdd/docs/how-to/common.md)、段階ごとの小項目と書く範囲は [`reference/process/stages/`](./.ccsdd/docs/reference/process/stages/)、判定の流れと完了条件は [`reference/process/gates.md`](./.ccsdd/docs/reference/process/gates.md)、gate-checker の使い方は [`reference/tools/gate-checker.md`](./.ccsdd/docs/reference/tools/gate-checker.md)、ID は [`reference/process/ids.md`](./.ccsdd/docs/reference/process/ids.md)）。成果物の置き場は [CLAUDE.md](./CLAUDE.md)（構成規約）。雛形で置いた暫定の決定は [docs/decisions-local.md](./docs/decisions-local.md)（TI 系）。

## 1. 製品リポジトリの作り方

段階 7 の小項目 7-1 に当たり、人が行う。fe の GATE-6 の PR がマージされてから始める。core を配り直すときは core のクローンも使う（「core への追従」）。

前提（手順の前に、端末で確かめる）:

| 前提 | 確かめるコマンド | 期待する結果 |
|---|---|---|
| git | `git --version` | 版が出る |
| gh（組織の管理者のアカウントで認証済み） | `gh auth status` | `Logged in to github.com account <アカウント>` の行が出る |
| Node.js 24 以上 | `node --version` | `v24` 以上の版が出る |
| Claude Code（確かめた版: 2.1.195） | `claude --version` | `2.1.195 (Claude Code)` が出る |

- gh が認証されていなければ `gh auth login` で認証する
- Node.js は、段階の起動（`run-stage.sh`）と機械チェック（gate-checker）に使う。依存の導入は無い
- Claude Code の確かめた版は、段階の起動（`run-stage.sh` と対話の入口）の動きを確かめた版。違う版でも使えるが、skill の読み込みや settings の読まれ方が違う動きに会ったら、版の差を疑う（core の L199）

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

4. ruleset、マージ後のブランチの自動削除、secret scanning と push protection を適用する。テンプレートからの作成でコピーされるのはファイルで、ruleset とリポジトリの設定（`delete_branch_on_merge`、`security_and_analysis`）は引き継がれない。作ったリポジトリのルートで実行する:

   ```bash
   gh api -X POST repos/<組織>/<製品>-infra/rulesets --input .github/rulesets/main.json
   gh api -X POST repos/<組織>/<製品>-infra/rulesets --input .github/rulesets/stage.json
   gh api repos/<組織>/<製品>-infra/rulesets --jq '.[].name'   # main と stage が出る
   gh api -X PATCH repos/<組織>/<製品>-infra -F delete_branch_on_merge=true --jq .delete_branch_on_merge   # true が出る
   gh api -X PATCH repos/<組織>/<製品>-infra -f 'security_and_analysis[secret_scanning][status]=enabled' -f 'security_and_analysis[secret_scanning_push_protection][status]=enabled' --jq '.security_and_analysis.secret_scanning.status, .security_and_analysis.secret_scanning_push_protection.status'   # enabled が 2 行出る
   ```

5. 雛形から複製された LICENSE と docs/decisions-local.md を消し（`git rm LICENSE docs/decisions-local.md`）、README.md を製品の README に書き換える
6. 雛形の core が最新かを確かめる。2 つのコミットが違えば core が雛形より新しいので、「core への追従」の 2 と 4 の照合のコマンドで core の main を配り直す（TI6）:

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

- 1: この手順は template-infra の main の README で読む。作ったリポジトリの README は作った時点の写しで、古いことがある
- 1: 製品の infra リポジトリが既にあり、テンプレートから作っていない（例: README だけのリポジトリ）ときは、1 の作成の代わりにそのリポジトリを clone してそのルートに移り、2 の作業ブランチで 3 の `git restore` を実行して雛形の main に合わせる。`git restore --source` は雛形の main に無いファイルを消し、同じパスのファイル（README.md など）を雛形の版にするので、残したい内容は 5 で書き直す。4 からは同じ
- 2: `stage-<n>` と `issue-<n>` は使わない。段階の作業ブランチと実装ブランチの名前で、ruleset `stage` の対象になり、CI がそれぞれ判定の PR と実装の PR として検査する（「CI と ruleset」）
- 3: `git restore --source` は、雛形の main に無いファイルを消して、雛形の main と同じ内容にする
- 4: secret scanning は push された秘密情報（トークンや鍵）を検出し、push protection はそれを含む push を拒否する。公開リポジトリは追加の契約なしで使える。設定の変更にはリポジトリの管理者の権限が要る（core の L234）
- 5: 製品リポジトリは LICENSE を置かない（全権利保留。D26）。README.md と docs/decisions-local.md は雛形の説明。製品の README は、この README を次のように書き換えて作る:
  - 冒頭: 製品名と 1 文の説明。雛形の暫定決定は template-infra の `docs/decisions-local.md` へのリンクにする
  - 「製品リポジトリの作り方」: 段階の進め方（この節の 9・10）
  - ほかの節: 雛形だけの記述を除いて残す。「ディレクトリとファイル」の表から `docs/decisions-local.md` と `LICENSE` の行を、「core への追従」から雛形自身の更新の注記を除き、「ライセンス」は LICENSE を置かないことだけにする。「core への追従」には、手順の更新の確かめ先として template-infra の README の「core への追従」へのリンクを添える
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
| `gates/` | 判定記録と機械チェックの結果 | skill と判定者 |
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
- `.gitignore` で、入力の取り出し先（`.ccsdd/inputs/`）、実行記録（`.ccsdd/runs/`）、Claude Code の個人設定、秘密情報（`.env` 系）をコミットから外す
- 各ディレクトリの `.gitkeep` は、空のディレクトリを git に残すための空ファイル

## 3. CI と ruleset

| 名前 | 種類 | 内容 |
|---|---|---|
| `core-lock` | CI の job（actions の部品 `core-lock` を呼ぶ） | 配布物と `core.lock` の一致 |
| `gate-check` | CI の job（actions の部品 `gate-check` を呼ぶ） | 成果物と判定記録の検査、判定の後の成果物の変更の検査 |
| `stage-issues` | CI の job（actions の部品 `stage-issues` を呼ぶ） | 段階の実装の Issue がすべて閉じている |
| `pr-body` | CI の job（actions の部品 `pr-body` を呼ぶ） | 実装の PR の本文の検査 |
| `close-issues` | CI の job（actions の部品 `close-issues` を呼ぶ） | 既定のブランチ以外へマージした PR の、本文の `Closes #<番号>` の Issue を閉じる |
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

- PR の種類: 実装の PR は `issue-<番号>` から、判定の PR は `stage-<n>` から、その他の PR（初期化の `init/<製品>-infra`、core への追従など）はそれ以外のブランチから出る。段階 7 には実装の Issue が無く、実装の PR は出ない
- `core-lock`: `core.lock` の `commit` の core を取得し、その `scripts/sync-core.sh --check --type infra` で、`.ccsdd/` と `.claude/` の配布物（`runs/` と `inputs/` を除く）を `core.lock` と照合する
- `gate-check`: `node .ccsdd/gate-checker/dist/gate-check.mjs --pr-check --base <差分の起点> --branch <PR を出すブランチ> --github --root .` を実行する。main への PR では `--main` を足す。検査する段階（判定記録 `gates/gate-<n>.md` がある段階と、判定の PR ならその段階 n。どちらも無ければ検査しない）、失敗と警告の分け方、判定の後の成果物の変更の検査は gate-checker が決める（[`reference/tools/gate-checker.md`](./.ccsdd/docs/reference/tools/gate-checker.md) の「PR ごとの検査」）。入力記録の固定先は、認証情報なしで `https://github.com/<リポジトリ>.git` から取得する
  - 差分の起点: PR では base の先端（`HEAD^1`。actions/checkout が取り出す `refs/pull/<番号>/merge` の 1 番目の親）、main への push では push の前のコミット。履歴を読むため、checkout は `fetch-depth: 0`
  - 失敗: PR が変えた段階（成果物の置き場か判定記録を変えた段階）と判定の PR の段階 n の不合格。main への PR が、判定記録のある段階の成果物を変え、判定記録を変えていないとき（判定の後の成果物の変更は再判定の PR でだけ main に入る）
  - 警告: PR が変えていない段階の不合格は失敗にせず、「再判定が要る段階」として、PR の注釈と実行の要約（Summary）に出す。警告に出た段階は再判定する（「core への追従」の 6）
- `stage-issues`: ラベル `stage-<n>` の開いている Issue が 0 件であることを確かめる。段階 7 には実装の Issue が無く、0 件で合格になる
- `pr-body`: Issue（`issue-<番号>` の番号）を `gh issue view` で読み、Issue のラベル `stage-<n>` の段階で `gate-check --pr-body --issue` を実行する。workflow `pr-body` にあり、PR の本文を編集したときも動く。段階 8 以降の実装の PR のために置く
- `close-issues`: 実装の PR（`issue-<n>` → `stage-<n>`）のマージで、本文の closing keywords（`Closes #<番号>` など）の Issue を閉じる。GitHub は既定のブランチ以外へのマージでは closing keywords で Issue を閉じない
- 判定の PR（`stage-<n>` → main）は、判定者が判定記録の「人の判定」を書くまで `gate-check` が不合格になる。書いて CI が合格したら、判定者がマージコミットでマージする（GitHub の「Create a merge commit」）。squash と rebase では、判定記録の「対象」のコミットが main の履歴に残らず、以後の `gate-check` が不合格になる（core の L191）
- ruleset `main` の必須チェックは、PR で動く job のすべて（`core-lock`、`gate-check`、`stage-issues`、`pr-body`）。条件に当たらずに動かなかった job（skipped）は、GitHub が合格として扱う。承認の件数は 0（TI4）
- `stage-<n>` と `issue-<n>` はマージ後に GitHub の自動削除（`delete_branch_on_merge`）で消える。ruleset `stage` は削除を禁止しない

## 4. core への追従

core を更新したとき、または雛形の CI が呼ぶ actions の部品の版を上げたとき、作った製品リポジトリごとに行う。雛形を更新しても、既に作った製品リポジトリには届かない。手順と確かめ方は [`.ccsdd/docs/how-to/common.md`](./.ccsdd/docs/how-to/common.md) の「core への追従」、決まりは [`.ccsdd/docs/reference/process/common.md`](./.ccsdd/docs/reference/process/common.md) の「core への追従」にある。この節は、その手順の番号ごとに、infra で使うコマンドと写すファイルを示す。

1. 追従の作業ブランチを作る:

   ```bash
   git fetch origin main
   git switch --no-track -c chore/sync-core origin/main
   ```

2. core のクローンで配布スクリプトを実行する。雛形の種類（infra）は `core.lock` から読むので、`--type` は付けない:

   ```bash
   git switch main
   git pull --ff-only origin main
   scripts/sync-core.sh --target <製品リポジトリのパス> --ref main
   ```

3. 雛形から写すファイルを写す。写すのは、「ディレクトリとファイル」で変更のしかたが「雛形に合わせる」のパスのすべて:

   ```bash
   git fetch https://github.com/k3-ccsdd-ecosystem/template-infra main
   git restore --source=FETCH_HEAD --staged --worktree -- CLAUDE.md .gitignore .gitattributes .github/workflows .github/rulesets
   git status --short   # 雛形と違っていたファイルだけが出る
   ```

4. 配布物を照合してコミットし、PR を作ってマージする。照合は、製品リポジトリで `git add .ccsdd .claude core.lock` を実行してから、core のクローンで行う:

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

- `core-lock` は `core.lock` の版の sync-core で照合する。`.github/workflows/` は、core を雛形と同じ版以降に配り直してから写す
- 雛形（template-infra）自身も同じ手順で更新する

## 5. ライセンス

この雛形の [LICENSE](./LICENSE)（MIT、`Copyright (c) 2026 k3-ccsdd-ecosystem`）は雛形のファイルに適用される。製品リポジトリは LICENSE を置かない（全権利保留。D26）。テンプレートから作ると LICENSE もコピーされるので、「製品リポジトリの作り方」の 5 で消す。
