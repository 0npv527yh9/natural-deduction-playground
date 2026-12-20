(lang dune 3.20)
(using menhir 3.0)
(name natural-deduction-playground)
(generate_opam_files true)

(package
 (name natural-deduction-playground)
 (synopsis "Interactive natural deduction playground")
 (allow_empty)
 (depends
  (ocaml (= 5.5.2))
  (menhir :build)
  menhirLib
  (ocaml-lsp-server :with-dev-setup)
  (ocamlformat :with-dev-setup)))
