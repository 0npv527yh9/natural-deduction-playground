# Natural Deduction Playground

自然演繹の推論規則を操作しながら証明木を構築し、証明項や型付け導出との対応を観察できる Web 定理証明支援系。

処理系を OCaml、Web UI を TypeScript で実装し、js_of_ocaml を利用して GitHub Pages で公開することを目指す。

型体系や推論規則、実装方針の詳細は [DESIGN.md](docs/DESIGN.md)、表層言語の仕様は [LANGUAGE.md](docs/LANGUAGE.md) を参照。

## 開発状況

現在は STLC の表層処理（段階 2）まで実装・検証が完了した段階。

- [x] 初期設計・開発環境の整備
- [x] STLC のカーネル
- [x] STLC の表層言語
- [ ] STLC の証明構築
- [ ] Web UI（含意断片）
- [ ] 直観主義命題論理への拡張
- [ ] 依存型の導入
- [ ] 全称量化と最初の完成版
- [ ] 存在量化と一階述語論理への拡張
- [ ] 高階論理への拡張

## 開発環境

OCaml 5.5.2、opam、Dune を使用する。リポジトリのルートで開発環境を作成する。

```sh
opam switch create . --deps-only
opam install . --deps-only --with-dev-setup
```

開発専用の依存関係として、エディタ補完用の OCaml LSP とコード整形用の OCamlFormat を導入する。

local switch の環境をシェルに反映してからビルドとテストを実行する。

```sh
dune build
dune runtest
```

`lib/kernel/` に STLC のカーネル、`lib/surface/` に表層処理、`test/` にそれぞれのテストを置く。
