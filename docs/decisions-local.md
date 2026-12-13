# template-infra の暫定決定

template-infra の段階 7 の分の構築で、管理リポジトリの決定事項（D 系）、core の暫定決定（core の `docs/explanation/decisions-local.md`、L 系。雛形の中身は L283）、template-be の暫定決定（TB 系）に書かれていない部分を埋めた暫定の決定。拒否・変更する場合は、該当する番号を挙げて管理リポジトリの Issue に積む。

この文書は、GitHub のテンプレートから作った製品リポジトリにもコピーされる。製品リポジトリでは消してよい。

この文書の構成:

1. 雛形の範囲
2. CI と ruleset
3. ライセンスと製品リポジトリの作成
4. core の配布物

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
