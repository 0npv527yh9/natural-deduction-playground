type identifier = { text : string; position : Lexing.position }
type located_type = Kernel.ty * Lexing.position

type term =
  | Var of identifier
  | Lambda of identifier * Kernel.ty * term
  | App of term * term

type theorem = {
  atoms : identifier list;
  name : identifier;
  goal : located_type;
}
