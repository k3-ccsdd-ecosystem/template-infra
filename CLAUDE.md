# 構成規約（infra）

この infra リポジトリの成果物の置き場と、雛形と core が持つファイル。段階 7 の skill は、この規約の置き場に書く。

## 1. 層とディレクトリ

| パス | 置くもの |
|---|---|
| `docs/07-nfr/` | 段階 7 の成果物（入力記録 `inputs.md`、非機能要件書 `requirements.md`） |
| `gates/` | 判定記録（`gate-<n>.md`）と機械チェックの結果 |

- Terraform の骨組み、CD、可観測性などの置き場は、段階 8 以降の設計で足す

## 2. コマンド

段階 7 で使うコマンドは無い（コードとビルド・試験を持たない）。段階の起動は `.ccsdd/scripts/run-stage.sh`、機械チェックは `.ccsdd/gate-checker/dist/gate-check.mjs`（README の「製品リポジトリの作り方」）。

## 3. 雛形と core が持つファイル

構成規約と CI・ruleset の定義は雛形が持ち、AI 設定と工程の資材は core が配る。変更は雛形（template-infra）か core へ Issue で依頼する。

- 雛形のリポジトリ: https://github.com/k3-ccsdd-ecosystem/template-infra
- 雛形: `CLAUDE.md`、`.gitignore`、`.gitattributes`、`.github/`
- core の配布物: `.claude/`、`.ccsdd/`（`runs/` と `inputs/` を除く）、`core.lock`
- 取り出した入力: `.ccsdd/inputs/`
