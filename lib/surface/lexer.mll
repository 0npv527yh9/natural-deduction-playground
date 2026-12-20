{
open Parser

exception Invalid_character of char * Lexing.position
}

let identifier_start = ['a'-'z' 'A'-'Z' '_']
let identifier_char = identifier_start | ['0'-'9' '\'']
let identifier = identifier_start identifier_char*

rule token = parse
  | [' ' '\t' '\r']+ { token lexbuf }
  | '\n' { Lexing.new_line lexbuf; token lexbuf }
  | "atom" { ATOM }
  | "theorem" { THEOREM }
  | "fun" { FUN }
  | "->" { ARROW }
  | "=>" { FAT_ARROW }
  | ':' { COLON }
  | '(' { LPAREN }
  | ')' { RPAREN }
  | identifier as name { IDENT name }
  | eof { EOF }
  | _ as c { raise (Invalid_character (c, Lexing.lexeme_start_p lexbuf)) }
