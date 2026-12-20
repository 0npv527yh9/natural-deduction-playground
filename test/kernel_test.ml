open Kernel

let atoms = [ "P"; "Q"; "R" ]
let p = Atom "P"
let q = Atom "Q"
let r = Atom "R"
let undeclared_atom = Atom "S"
let ( @-> ) antecedent consequent = Implication (antecedent, consequent)

let expect_ok test_name = function
  | Ok value -> value
  | Error _ -> failwith (test_name ^ ": expected success")

let expect_error test_name expected_error = function
  | Error actual_error when actual_error = expected_error -> ()
  | _ -> failwith (test_name ^ ": expected matching error")

let verify test_name term expected =
  ignore (expect_ok test_name (check ~atoms ~context:[] ~expected term))

let () =
  verify "identity" (Lambda ("x", p, Var 0)) (p @-> p);
  verify "constant function"
    (Lambda ("x", p, Lambda ("y", q, Var 1)))
    (p @-> q @-> p);
  verify "composition"
    (Lambda
       ( "f",
         p @-> q,
         Lambda ("g", q @-> r, Lambda ("x", p, App (Var 1, App (Var 2, Var 0))))
       ))
    ((p @-> q) @-> (q @-> r) @-> p @-> r);
  verify "distribution"
    (Lambda
       ( "f",
         p @-> q @-> r,
         Lambda
           ( "g",
             p @-> q,
             Lambda ("x", p, App (App (Var 2, Var 0), App (Var 1, Var 0))) ) ))
    ((p @-> q @-> r) @-> (p @-> q) @-> p @-> r);
  let higher_order_type = ((p @-> q) @-> q) @-> q in
  verify "higher-order example"
    (Lambda
       ( "f",
         higher_order_type,
         Lambda ("x", p, App (Var 1, Lambda ("g", p @-> q, App (Var 0, Var 1))))
       ))
    (higher_order_type @-> p @-> q);
  verify "shadowing" (Lambda ("x", p, Lambda ("x", q, Var 0))) (p @-> q @-> q);
  verify "outer index with shadowing"
    (Lambda ("x", p, Lambda ("x", q, Var 1)))
    (p @-> q @-> p)

let () =
  let context = [ ("f", p @-> q); ("x", p) ] in
  let term = App (Var 0, Var 1) in
  let derivation = expect_ok "application" (infer ~atoms ~context term) in
  assert (derivation.context = context);
  assert (derivation.term = term);
  assert (derivation.ty = q);
  assert (derivation.rule = Imp_elim);
  (match derivation.premises with
  | [ fn_premise; arg_premise ] ->
      assert (fn_premise.context = context && arg_premise.context = context);
      assert (fn_premise.term = Var 0 && arg_premise.term = Var 1);
      assert (fn_premise.ty = p @-> q && arg_premise.ty = p);
      assert (fn_premise.rule = Assumption && arg_premise.rule = Assumption);
      assert (fn_premise.premises = [] && arg_premise.premises = [])
  | _ -> failwith "application: expected two premises");
  let term = Lambda ("x", p, Var 0) in
  let derivation = expect_ok "abstraction" (infer ~atoms ~context:[] term) in
  assert (derivation.context = []);
  assert (derivation.term = term);
  assert (derivation.ty = p @-> p);
  assert (derivation.rule = Imp_intro);
  match derivation.premises with
  | [ body_premise ] ->
      assert (body_premise.context = [ ("x", p) ]);
      assert (body_premise.term = Var 0 && body_premise.ty = p);
      assert (body_premise.rule = Assumption && body_premise.premises = [])
  | _ -> failwith "abstraction: expected one premise"

let () =
  expect_error "unrelated assumption"
    (Type_mismatch { expected = q; actual = p })
    (check ~atoms ~context:[ ("x", p) ] ~expected:q (Var 0));
  expect_error "unbound variable" (Unbound_variable 0)
    (infer ~atoms ~context:[] (Var 0));
  expect_error "negative index" (Unbound_variable (-1))
    (infer ~atoms ~context:[ ("x", p) ] (Var (-1)));
  expect_error "out of scope" (Unbound_variable 1)
    (infer ~atoms ~context:[] (Lambda ("x", p, Var 1)));
  expect_error "sibling scope" (Unbound_variable 0)
    (infer ~atoms ~context:[] (App (Lambda ("x", p, Var 0), Var 0)));
  expect_error "non-function" (Expected_function p)
    (infer ~atoms ~context:[ ("x", p) ] (App (Var 0, Var 0)));
  expect_error "argument type mismatch"
    (Type_mismatch { expected = p; actual = q })
    (infer ~atoms ~context:[ ("f", p @-> q); ("x", q) ] (App (Var 0, Var 1)));
  expect_error "undeclared atom in annotation" (Unknown_atom "S")
    (infer ~atoms ~context:[] (Lambda ("x", undeclared_atom, Var 0)));
  expect_error "undeclared atom in unused context" (Unknown_atom "S")
    (infer ~atoms ~context:[ ("x", p); ("y", p @-> undeclared_atom) ] (Var 0));
  expect_error "undeclared atom in expected type" (Unknown_atom "S")
    (check ~atoms ~context:[] ~expected:(p @-> undeclared_atom)
       (Lambda ("x", p, Var 0)))
