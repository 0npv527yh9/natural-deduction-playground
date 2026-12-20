%{
open Syntax
%}

%token <string> IDENT
%token ATOM THEOREM FUN
%token ARROW FAT_ARROW COLON LPAREN RPAREN EOF

%start <Syntax.theorem> theorem_input
%start <Syntax.term> term_input

%%

theorem_input:
  | ATOM atoms = list(identifier) THEOREM name = identifier COLON goal = located_type EOF
      { { atoms; name; goal } }

identifier:
  | text = IDENT { { text; position = $startpos } }

located_type:
  | ty = type_expression { (ty, $startpos) }

type_expression:
  | ty = type_atom { ty }
  | antecedent = type_atom ARROW consequent = type_expression
      { Kernel.Implication (antecedent, consequent) }

type_atom:
  | name = IDENT { Kernel.Atom name }
  | ty = delimited(LPAREN, type_expression, RPAREN) { ty }

term_input:
  | term = term_expression EOF { term }

term_expression:
  | FUN parameter = binder FAT_ARROW body = term_expression
      { let name, ty = parameter in Lambda (name, ty, body) }
  | term = application { term }

binder:
  | name = identifier COLON ty = type_expression { (name, ty) }
  | b = delimited(LPAREN, binder, RPAREN) { b }

application:
  | term = term_atom { term }
  | fn = application arg = term_atom { App (fn, arg) }

term_atom:
  | name = identifier { Var name }
  | term = delimited(LPAREN, term_expression, RPAREN) { term }
