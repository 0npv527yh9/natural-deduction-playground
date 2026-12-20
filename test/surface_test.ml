let ( @-> ) antecedent consequent = Kernel.Implication (antecedent, consequent)
let atoms = [ "P"; "Q"; "R" ]
let p = Kernel.Atom "P"
let q = Kernel.Atom "Q"
let r = Kernel.Atom "R"

let expect_ok name = function
  | Ok value -> value
  | Error _ -> failwith (name ^ ": expected success")

let expect_error name matches = function
  | Error error when matches error -> ()
  | _ -> failwith (name ^ ": expected matching error")

let is_syntax_error = function Surface.Syntax_error _ -> true | _ -> false

let () =
  let parse_goal text =
    Surface.parse_theorem ("atom P Q R\ntheorem example :\n" ^ text)
  in
  let goal text = (expect_ok text (parse_goal text)).goal in
  let ty = goal "P -> Q -> R" in
  assert (ty = p @-> q @-> r);
  assert (Surface.Printer.format_type ty = "P -> Q -> R");
  let ty = goal "(P -> Q) -> R" in
  assert (ty = (p @-> q) @-> r);
  assert (Surface.Printer.format_type ty = "(P -> Q) -> R");
  assert (goal (Surface.Printer.format_type ty) = ty);
  expect_error "unknown atom"
    (function
      | Surface.Kernel_error
          { error = Kernel.Unknown_atom "S"; position = Some _ } ->
          true
      | _ -> false)
    (parse_goal "P -> S");
  expect_error "missing right parenthesis" is_syntax_error
    (parse_goal "(P -> Q");
  expect_error "expected token diagnostics"
    (function
      | Surface.Syntax_error
          {
            position = { offset = 34; line = 3; column = 6 };
            message = "expected identifier or (, found )";
          } ->
          true
      | _ -> false)
    (parse_goal "P -> )");
  expect_error "trailing tokens" is_syntax_error (parse_goal "P Q")

let () =
  let theorem =
    expect_ok "design example"
      (Surface.parse_theorem
         "atom P\r\nQ\r\n\r\ntheorem example : (((P -> Q) -> Q) -> Q) -> P -> Q")
  in
  assert (theorem.name = "example");
  assert (theorem.atoms = [ "P"; "Q" ]);
  assert (theorem.goal = (((p @-> q) @-> q) @-> q) @-> p @-> q);
  let text =
    Surface.Printer.format_theorem ~name:theorem.name ~atoms:theorem.atoms
      ~goal:theorem.goal
  in
  assert (text = "atom P Q\ntheorem example : (((P -> Q) -> Q) -> Q) -> P -> Q");
  assert (expect_ok "theorem round trip" (Surface.parse_theorem text) = theorem);
  let derivation =
    expect_ok "design example proof"
      (Surface.check_term ~atoms:theorem.atoms ~context:[]
         ~expected:theorem.goal
         "fun (f : ((P -> Q) -> Q) -> Q) => fun (p : P) => f (fun (g : P -> Q) \
          => g p)")
  in
  assert (derivation.ty = theorem.goal);
  let context = [ ("x", p); ("f", p @-> q) ] in
  let derivation =
    expect_ok "proof using local assumptions"
      (Surface.check_term ~atoms:theorem.atoms ~context ~expected:q "f x")
  in
  assert (derivation.term = Kernel.App (Kernel.Var 1, Kernel.Var 0))

let () =
  let is_duplicate = function
    | Surface.Duplicate_declaration _ -> true
    | _ -> false
  in
  expect_error "duplicate atom" is_duplicate
    (Surface.parse_theorem "atom P P theorem example : P");
  expect_error "multiple atom declarations" is_syntax_error
    (Surface.parse_theorem "atom P atom Q theorem example : P");
  expect_error "empty atom declaration"
    (function
      | Surface.Kernel_error { error = Kernel.Unknown_atom "P"; _ } -> true
      | _ -> false)
    (Surface.parse_theorem "atom theorem example : P");
  expect_error "omitted atom declaration" is_syntax_error
    (Surface.parse_theorem "theorem example : P");
  assert (
    Surface.Printer.format_theorem ~name:"example" ~atoms:[] ~goal:p
    = "atom\ntheorem example : P");
  expect_error "constant declaration is unsupported" is_syntax_error
    (Surface.parse_theorem "atom P constant x : P theorem example : P");
  expect_error "undeclared theorem atom"
    (function
      | Surface.Kernel_error { error = Kernel.Unknown_atom "Q"; _ } -> true
      | _ -> false)
    (Surface.parse_theorem "atom P theorem example : Q");
  expect_error "missing theorem" is_syntax_error
    (Surface.parse_theorem "atom P");
  expect_error "multiple theorems" is_syntax_error
    (Surface.parse_theorem "atom P theorem first : P theorem second : P");
  expect_error "invalid token position"
    (function
      | Surface.Syntax_error
          { position = { offset = 15; line = 2; column = 9 }; _ } ->
          true
      | _ -> false)
    (Surface.parse_theorem "atom P\ntheorem @ : P")

let () =
  let verify expected text =
    ignore
      (expect_ok text (Surface.check_term ~atoms ~context:[] ~expected text))
  in
  verify (p @-> p) "fun (x : P) => x";
  verify (p @-> p) "fun x : P => x";
  verify (p @-> p) "fun ((x : P)) => x";
  verify ((p @-> q) @-> p @-> q) "fun f : P -> Q => fun x : P => f x";
  verify ((p @-> q) @-> p @-> q) "fun (f : P -> Q) => fun x : P => f x";
  verify (p @-> q @-> p) "fun (x : P) => fun (y : Q) => x";
  verify
    ((p @-> q) @-> (q @-> r) @-> p @-> r)
    "fun (f : P -> Q) => fun (g : Q -> R) => fun (x : P) => g (f x)";
  verify
    ((p @-> q @-> r) @-> (p @-> q) @-> p @-> r)
    "fun (f : P -> Q -> R) => fun (g : P -> Q) => fun (x : P) => f x (g x)";
  let term =
    expect_ok "shadowing"
      (Surface.parse_term ~context:[] "fun (x : P) => fun (x : Q) => x")
  in
  assert (term = Kernel.Lambda ("x", p, Kernel.Lambda ("x", q, Kernel.Var 0)));
  let term =
    expect_ok "outer variable"
      (Surface.parse_term ~context:[] "fun (x : P) => fun (y : Q) => x")
  in
  assert (term = Kernel.Lambda ("x", p, Kernel.Lambda ("y", q, Kernel.Var 1)));
  let context = [ ("f", p @-> q @-> r); ("x", p); ("y", q) ] in
  let term =
    expect_ok "left associative application"
      (Surface.parse_term ~context "f x y")
  in
  assert (
    term = Kernel.App (Kernel.App (Kernel.Var 0, Kernel.Var 1), Kernel.Var 2));
  let context = [ ("f", p @-> q); ("g", r @-> p); ("x", r) ] in
  let term =
    expect_ok "parenthesized application"
      (Surface.parse_term ~context "f (g x)")
  in
  assert (
    term = Kernel.App (Kernel.Var 0, Kernel.App (Kernel.Var 1, Kernel.Var 2)))

let () =
  expect_error "unbound variable position"
    (function
      | Surface.Unknown_variable
          { name = "x"; position = { offset = 15; line = 1; column = 16 } } ->
          true
      | _ -> false)
    (Surface.parse_term ~context:[] "fun (y : P) => x");
  expect_error "sibling variable out of scope"
    (function Surface.Unknown_variable { name = "x"; _ } -> true | _ -> false)
    (Surface.parse_term ~context:[] "(fun (x : P) => x) x");
  expect_error "missing annotation" is_syntax_error
    (Surface.parse_term ~context:[] "fun (x) => x");
  expect_error "missing annotation without parentheses" is_syntax_error
    (Surface.parse_term ~context:[] "fun x => x");
  expect_error "hole" is_syntax_error (Surface.parse_term ~context:[] "?0");
  expect_error "type mismatch"
    (function
      | Surface.Kernel_error
          { error = Kernel.Type_mismatch { expected; actual }; _ } ->
          expected = q && actual = p
      | _ -> false)
    (Surface.check_term ~atoms ~context:[ ("x", p) ] ~expected:q "x");
  expect_error "undeclared annotation despite valid expected type"
    (function
      | Surface.Kernel_error { error = Kernel.Unknown_atom "S"; _ } -> true
      | _ -> false)
    (Surface.check_term ~atoms ~context:[] ~expected:(p @-> p)
       "(fun (f : S -> S) => fun (x : P) => x) (fun (s : S) => s)")

let () =
  let term = Kernel.Lambda ("x", p, Kernel.Lambda ("x", q, Kernel.Var 0)) in
  let text =
    expect_ok "shadowed binder" (Surface.Printer.format_term ~context:[] term)
  in
  assert (text = "fun x : P => fun x : Q => x");
  let round_trip =
    expect_ok "shadowed binder round trip" (Surface.parse_term ~context:[] text)
  in
  assert (round_trip = term);
  let term = Kernel.Lambda ("x", p, Kernel.Lambda ("y", q, Kernel.Var 1)) in
  let text =
    expect_ok "outer binder" (Surface.Printer.format_term ~context:[] term)
  in
  assert (text = "fun x : P => fun y : Q => x");
  assert (
    expect_ok "outer binder round trip" (Surface.parse_term ~context:[] text)
    = term);
  let context = [ ("x", q); ("x", p) ] in
  let text =
    expect_ok "innermost context variable"
      (Surface.Printer.format_term ~context (Kernel.Var 0))
  in
  assert (text = "x");
  assert (
    expect_ok "context round trip" (Surface.parse_term ~context text)
    = Kernel.Var 0);
  let context = [ ("f", p @-> q); ("g", r @-> p); ("x", r) ] in
  let term =
    Kernel.App (Kernel.Var 0, Kernel.App (Kernel.Var 1, Kernel.Var 2))
  in
  let text =
    expect_ok "format application" (Surface.Printer.format_term ~context term)
  in
  assert (text = "f (g x)");
  assert (
    expect_ok "application round trip" (Surface.parse_term ~context text) = term);
  let term =
    Kernel.App
      ( Kernel.Lambda ("x", p, Kernel.Var 0),
        Kernel.Lambda ("y", q, Kernel.Var 0) )
  in
  let text =
    expect_ok "format abstractions in application"
      (Surface.Printer.format_term ~context:[] term)
  in
  assert (text = "(fun x : P => x) (fun y : Q => y)");
  assert (
    expect_ok "abstractions round trip" (Surface.parse_term ~context:[] text)
    = term);
  let term =
    expect_ok "unparenthesized implication binder"
      (Surface.parse_term ~context:[] "fun f : P -> Q => fun x : P => f x")
  in
  let text =
    expect_ok "format implication binder"
      (Surface.Printer.format_term ~context:[] term)
  in
  assert (text = "fun f : P -> Q => fun x : P => f x");
  assert (
    expect_ok "implication binder round trip"
      (Surface.parse_term ~context:[] text)
    = term);
  expect_error "invalid core variable"
    (function Kernel.Unbound_variable 1 -> true | _ -> false)
    (Surface.Printer.format_term ~context:[] (Kernel.Var 1))
