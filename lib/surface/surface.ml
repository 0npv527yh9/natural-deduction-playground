type position = { offset : int; line : int; column : int }

type error =
  | Syntax_error of { position : position; message : string }
  | Duplicate_declaration of { position : position; name : string }
  | Unknown_variable of { position : position; name : string }
  | Kernel_error of { position : position option; error : Kernel.error }

type theorem = { name : string; atoms : string list; goal : Kernel.ty }

let ( let* ) = Result.bind

let source_position (position : Lexing.position) =
  {
    offset = position.pos_cnum;
    line = position.pos_lnum;
    column = position.pos_cnum - position.pos_bol + 1;
  }

let token_examples =
  let open Parser in
  [
    (IDENT "x", "identifier");
    (ATOM, "atom");
    (THEOREM, "theorem");
    (FUN, "fun");
    (ARROW, "->");
    (FAT_ARROW, "=>");
    (COLON, ":");
    (LPAREN, "(");
    (RPAREN, ")");
    (EOF, "end of input");
  ]

let parse ~entry source =
  let module Interpreter = Parser.MenhirInterpreter in
  let lexbuf = Lexing.from_string source in
  let supplier = Interpreter.lexer_lexbuf_to_supplier Lexer.token lexbuf in
  let on_error checkpoint _ =
    let position = Lexing.lexeme_start_p lexbuf in
    let expected =
      List.filter_map
        (fun (token, description) ->
          if Interpreter.acceptable checkpoint token position then
            Some description
          else None)
        token_examples
    in
    let found =
      match Lexing.lexeme lexbuf with "" -> "end of input" | token -> token
    in
    let message =
      match expected with
      | [] -> "unexpected token " ^ found
      | _ :: _ ->
          Printf.sprintf "expected %s, found %s"
            (String.concat " or " expected)
            found
    in
    Error (Syntax_error { position = source_position position; message })
  in
  try
    Interpreter.loop_handle_undo
      (fun value -> Ok value)
      on_error supplier (entry lexbuf.lex_curr_p)
  with Lexer.Invalid_character (c, position) ->
    Error
      (Syntax_error
         {
           position = source_position position;
           message = Printf.sprintf "unexpected character %C" c;
         })

let validate_goal ~atoms (ty, position) =
  match Kernel.validate_type ~atoms ty with
  | Ok () -> Ok ty
  | Error error ->
      Error (Kernel_error { position = Some (source_position position); error })

let rec validate_atoms atoms = function
  | [] -> Ok (List.rev atoms)
  | (atom : Syntax.identifier) :: rest ->
      if List.mem atom.text atoms then
        Error
          (Duplicate_declaration
             { position = source_position atom.position; name = atom.text })
      else validate_atoms (atom.text :: atoms) rest

let parse_theorem source =
  let* theorem = parse ~entry:Parser.Incremental.theorem_input source in
  let* atoms = validate_atoms [] theorem.atoms in
  let* goal = validate_goal ~atoms theorem.goal in
  Ok { name = theorem.name.text; atoms; goal }

let rec resolve names = function
  | Syntax.Var { text = name; position } -> (
      match List.find_index (String.equal name) names with
      | Some index -> Ok (Kernel.Var index)
      | None ->
          Error (Unknown_variable { name; position = source_position position })
      )
  | Syntax.Lambda (parameter, ty, body) ->
      let* body = resolve (parameter.text :: names) body in
      Ok (Kernel.Lambda (parameter.text, ty, body))
  | Syntax.App (fn, arg) ->
      let* fn = resolve names fn in
      let* arg = resolve names arg in
      Ok (Kernel.App (fn, arg))

let parse_term ~context source =
  let* term = parse ~entry:Parser.Incremental.term_input source in
  resolve (List.map fst context) term

let check_term ~atoms ~context ~expected source =
  let* term = parse_term ~context source in
  Kernel.check ~atoms ~context ~expected term
  |> Result.map_error @@ fun error -> Kernel_error { position = None; error }

module Printer = Printer
