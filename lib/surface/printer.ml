let ( let* ) = Result.bind
let parentheses text = "(" ^ text ^ ")"

let rec format_type = function
  | Kernel.Atom name -> name
  | Kernel.Implication (antecedent, consequent) ->
      let left = format_type antecedent in
      let left =
        match antecedent with
        | Kernel.Implication _ -> parentheses left
        | Kernel.Atom _ -> left
      in
      left ^ " -> " ^ format_type consequent

let format_theorem ~name ~atoms ~goal =
  let declaration = "theorem " ^ name ^ " : " ^ format_type goal in
  match atoms with
  | [] -> "atom\n" ^ declaration
  | _ :: _ -> "atom " ^ String.concat " " atoms ^ "\n" ^ declaration

let rec render_term names = function
  | Kernel.Var index -> (
      let name = if index < 0 then None else List.nth_opt names index in
      match name with
      | Some name -> Ok name
      | None -> Error (Kernel.Unbound_variable index))
  | Kernel.Lambda (parameter_name, parameter_type, body) ->
      let* body = render_term (parameter_name :: names) body in
      let binder = parameter_name ^ " : " ^ format_type parameter_type in
      Ok ("fun " ^ binder ^ " => " ^ body)
  | Kernel.App (fn, arg) ->
      let* fn_text = render_term names fn in
      let* arg_text = render_term names arg in
      let fn_text =
        match fn with
        | Kernel.Lambda _ -> parentheses fn_text
        | Kernel.Var _ | Kernel.App _ -> fn_text
      in
      let arg_text =
        match arg with
        | Kernel.Var _ -> arg_text
        | Kernel.Lambda _ | Kernel.App _ -> parentheses arg_text
      in
      Ok (fn_text ^ " " ^ arg_text)

let format_term ~context term = render_term (List.map fst context) term
