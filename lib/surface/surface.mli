type position = { offset : int; line : int; column : int }
(** Byte offset from zero, line and column from one. *)

type error =
  | Syntax_error of { position : position; message : string }
  | Duplicate_declaration of { position : position; name : string }
  | Unknown_variable of { position : position; name : string }
  | Kernel_error of { position : position option; error : Kernel.error }

type theorem = { name : string; atoms : string list; goal : Kernel.ty }

val parse_theorem : string -> (theorem, error) result
(** Parse an atom declaration followed by one theorem with an empty context. *)

val parse_term : context:Kernel.context -> string -> (Kernel.term, error) result
(** Parse a named term and resolve its variables to de Bruijn indices. *)

val check_term :
  atoms:string list ->
  context:Kernel.context ->
  expected:Kernel.ty ->
  string ->
  (Kernel.derivation, error) result
(** Parse and independently check a complete term against its expected type. *)

module Printer = Printer
