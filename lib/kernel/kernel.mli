type ty = Atom of string | Implication of ty * ty

(** A variable is a zero-based de Bruijn index. Lambda names are retained for
    display. *)
type term = Var of int | Lambda of string * ty * term | App of term * term

type context = (string * ty) list
(** Most recent binding first. *)

type rule = Assumption | Imp_intro | Imp_elim

type derivation = private {
  context : context;
  term : term;
  ty : ty;
  rule : rule;
  premises : derivation list;
}

type error =
  | Unknown_atom of string
  | Unbound_variable of int
  | Expected_function of ty
  | Type_mismatch of { expected : ty; actual : ty }

val validate_type : atoms:string list -> ty -> (unit, error) result
(** Validate the type against the declared atoms. *)

val infer :
  atoms:string list -> context:context -> term -> (derivation, error) result
(** Validate the context and infer the type of a complete term. *)

val check :
  atoms:string list ->
  context:context ->
  expected:ty ->
  term ->
  (derivation, error) result
(** Check a complete term against its expected type. *)
