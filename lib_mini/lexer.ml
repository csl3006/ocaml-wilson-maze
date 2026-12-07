(*
 * lexer.ml
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Turn Mini ML source text into a list of tokens with their
 *               line and column, reporting bad input as an error value.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

type token =
  | INT of int
  | STRING of string
  | IDENT of string
  | LET
  | REC
  | IN
  | FUN
  | IF
  | THEN
  | ELSE
  | MATCH
  | WITH
  | TRUE
  | FALSE
  | MOD
  | LPAREN
  | RPAREN
  | LBRACKET
  | RBRACKET
  | SEMI
  | SEMISEMI
  | COMMA
  | ARROW
  | BAR
  | UNDERSCORE
  | EQ
  | NEQ
  | LT
  | LE
  | GT
  | GE
  | PLUS
  | MINUS
  | STAR
  | SLASH
  | AND
  | OR
  | CONS
  | CARET
  | EOF

let keywords =
  [
    ("let", LET);
    ("rec", REC);
    ("in", IN);
    ("fun", FUN);
    ("if", IF);
    ("then", THEN);
    ("else", ELSE);
    ("match", MATCH);
    ("with", WITH);
    ("true", TRUE);
    ("false", FALSE);
    ("mod", MOD);
  ]

(* Symbols, longest first, so that "::" is tried before ":" would be and
   "<=" before "<". *)
let symbols =
  [
    (";;", SEMISEMI);
    ("->", ARROW);
    ("<>", NEQ);
    ("<=", LE);
    (">=", GE);
    ("&&", AND);
    ("||", OR);
    ("::", CONS);
    ("(", LPAREN);
    (")", RPAREN);
    ("[", LBRACKET);
    ("]", RBRACKET);
    (";", SEMI);
    (",", COMMA);
    ("|", BAR);
    ("=", EQ);
    ("<", LT);
    (">", GT);
    ("+", PLUS);
    ("-", MINUS);
    ("*", STAR);
    ("/", SLASH);
    ("^", CARET);
  ]

let describe = function
  | INT n -> Printf.sprintf "integer %d" n
  | STRING s -> Printf.sprintf "string %S" s
  | IDENT x -> Printf.sprintf "identifier '%s'" x
  | EOF -> "end of input"
  | UNDERSCORE -> "'_'"
  | tok -> (
      let find table =
        List.find_map (fun (s, t) -> if t = tok then Some s else None) table
      in
      match find keywords with
      | Some s -> "keyword '" ^ s ^ "'"
      | None -> (
          match find symbols with Some s -> "'" ^ s ^ "'" | None -> "token"))

let is_digit c = c >= '0' && c <= '9'

let is_ident_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || is_digit c || c = '_' || c = '\''

let starts_with src i s =
  let n = String.length s in
  i + n <= String.length src && String.sub src i n = s

let tokenize ?(line = 1) src =
  let n = String.length src in
  let error (p : Ast.pos) msg =
    Error (Printf.sprintf "line %d, column %d: %s" p.line p.col msg)
  in
  (* Every helper returns to [go], so the whole scan is a loop of tail
     calls and long inputs use constant stack. [bol] is the index where the
     current line begins, which gives the column. *)
  let rec go i line bol acc =
    let pos = { Ast.line; col = i - bol + 1 } in
    if i >= n then Ok (List.rev ((EOF, pos) :: acc))
    else
      let c = src.[i] in
      if c = '\n' then go (i + 1) (line + 1) (i + 1) acc
      else if c = ' ' || c = '\t' || c = '\r' then go (i + 1) line bol acc
      else if starts_with src i "(*" then comment (i + 2) line bol 1 pos acc
      else if is_digit c then number i i line bol pos acc
      else if is_ident_char c && c <> '\'' then word i i line bol pos acc
      else if c = '"' then
        string_lit (i + 1) line bol (Buffer.create 16) pos acc
      else
        match List.find_opt (fun (s, _) -> starts_with src i s) symbols with
        | Some (s, tok) -> go (i + String.length s) line bol ((tok, pos) :: acc)
        | None -> error pos (Printf.sprintf "unexpected character '%c'" c)
  and comment i line bol depth start acc =
    if i >= n then error start "this comment is never closed"
    else if starts_with src i "*)" then
      if depth = 1 then go (i + 2) line bol acc
      else comment (i + 2) line bol (depth - 1) start acc
    else if starts_with src i "(*" then
      comment (i + 2) line bol (depth + 1) start acc
    else if src.[i] = '\n' then
      comment (i + 1) (line + 1) (i + 1) depth start acc
    else comment (i + 1) line bol depth start acc
  and number start i line bol pos acc =
    if i < n && is_digit src.[i] then number start (i + 1) line bol pos acc
    else
      let text = String.sub src start (i - start) in
      match int_of_string_opt text with
      | Some v -> go i line bol ((INT v, pos) :: acc)
      | None -> error pos ("integer literal " ^ text ^ " is too large")
  and word start i line bol pos acc =
    if i < n && is_ident_char src.[i] then word start (i + 1) line bol pos acc
    else
      let text = String.sub src start (i - start) in
      let tok =
        if text = "_" then UNDERSCORE
        else
          match List.assoc_opt text keywords with
          | Some k -> k
          | None -> IDENT text
      in
      go i line bol ((tok, pos) :: acc)
  and string_lit i line bol buf pos acc =
    if i >= n || src.[i] = '\n' then error pos "this string is never closed"
    else
      match src.[i] with
      | '"' -> go (i + 1) line bol ((STRING (Buffer.contents buf), pos) :: acc)
      | '\\' when i + 1 < n -> (
          let escaped =
            match src.[i + 1] with
            | 'n' -> Some '\n'
            | 't' -> Some '\t'
            | '\\' -> Some '\\'
            | '"' -> Some '"'
            | _ -> None
          in
          match escaped with
          | Some e ->
              Buffer.add_char buf e;
              string_lit (i + 2) line bol buf pos acc
          | None ->
              error
                { Ast.line; col = i - bol + 1 }
                (Printf.sprintf "unknown escape sequence '\\%c'" src.[i + 1]))
      | ch ->
          Buffer.add_char buf ch;
          string_lit (i + 1) line bol buf pos acc
  in
  go 0 line 0 []
