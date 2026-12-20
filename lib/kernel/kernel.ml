type ty = Atom of string | Implication of ty * ty
type term = Var of int | Lambda of string * ty * term | App of term * term
type context = (string * ty) list
type rule = Assumption | Imp_intro | Imp_elim

type derivation = {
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

let ( let* ) = Result.bind

let rec validate_type ~atoms = function
  | Atom name ->
      if List.mem name atoms then Ok () else Error (Unknown_atom name)
  | Implication (antecedent, consequent) ->
      let* () = validate_type ~atoms antecedent in
      validate_type ~atoms consequent

let rec validate_context ~atoms = function
  | [] -> Ok ()
  | (_, ty) :: rest ->
      let* () = validate_type ~atoms ty in
      validate_context ~atoms rest

let match_type ~expected actual =
  if expected = actual then Ok ()
  else Error (Type_mismatch { expected; actual })

let rec infer_term ~atoms ~context term =
  match term with
  | Var index -> (
      if index < 0 then Error (Unbound_variable index)
      else
        match List.nth_opt context index with
        | None -> Error (Unbound_variable index)
        | Some (_, ty) ->
            Ok { context; term; ty; rule = Assumption; premises = [] })
  | Lambda (parameter_name, parameter_type, body) ->
      let* () = validate_type ~atoms parameter_type in
      let* body_premise =
        infer_term ~atoms
          ~context:((parameter_name, parameter_type) :: context)
          body
      in
      Ok
        {
          context;
          term;
          ty = Implication (parameter_type, body_premise.ty);
          rule = Imp_intro;
          premises = [ body_premise ];
        }
  | App (fn, arg) -> (
      let* fn_premise = infer_term ~atoms ~context fn in
      match fn_premise.ty with
      | Implication (antecedent, consequent) ->
          let* arg_premise = infer_term ~atoms ~context arg in
          let* () = match_type ~expected:antecedent arg_premise.ty in
          Ok
            {
              context;
              term;
              ty = consequent;
              rule = Imp_elim;
              premises = [ fn_premise; arg_premise ];
            }
      | Atom _ as non_function_type ->
          Error (Expected_function non_function_type))

let infer ~atoms ~context term =
  let* () = validate_context ~atoms context in
  infer_term ~atoms ~context term

let check ~atoms ~context ~expected term =
  let* () = validate_type ~atoms expected in
  let* derivation = infer ~atoms ~context term in
  let* () = match_type ~expected derivation.ty in
  Ok derivation
