# AGENTS.md

## 参照する文書

- [README.md](README.md) — プロジェクトの概要、現在の開発状況、開発環境のセットアップ。
- [docs/DESIGN.md](docs/DESIGN.md) — 型体系、推論規則、UI、実装方針、各段階の完了条件。

作業開始時に両方の文書を確認し、設計文書の開発順序と現在の進捗に従って実装を進める。仕様を変更した場合は設計文書を更新する。README の進捗は、対応する段階の完了条件を確認できたときに更新する。

## 実装方針

- OCaml でカーネル、表層言語の処理、証明構築を実装し、js_of_ocaml を経由して TypeScript の Web UI と接続する。
- 推論規則、証明項、型付け導出、証明木の対応を設計文書の規則に従って維持する。
- 証明構築中の穴を含む項と、カーネルで検証可能な完成項を区別する。証明の正しさは独立したカーネルで判定する。
- カーネルを UI やブラウザ API に依存させない。各段階で必要な機能を実装し、将来の型体系向けの抽象化は必要になった時点で行う。

## リポジトリとビルド

- OCaml の Dune プロジェクトはリポジトリのルートに置く。TypeScript の Web UI は `web/` 配下に置く。
- OCaml のバージョンとパッケージ依存関係は `dune-project` で管理する。`natural-deduction-playground.opam` は生成ファイルとして扱い、変更時には `dune build @opam` で再生成する。
- OCaml LSP や OCamlFormat など開発専用の依存関係は `:with-dev-setup` を付けて宣言し、`opam install . --deps-only --with-dev-setup` で導入する。
- ローカル switch は `_opam/`、Dune のビルド出力は `_build/` に置く。これらのディレクトリは Git の管理対象外とする。

OCaml の変更後は local switch の環境を有効にして、リポジトリのルートで次の確認を行う。

```sh
dune build
dune runtest
```

推論規則や型検査の実装では、設計文書の検証例を用いて正しい証明の受理と不正な証明の拒否を確認する。
