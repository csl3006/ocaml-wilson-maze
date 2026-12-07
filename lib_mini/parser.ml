(*
 * parser.ml
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Parse a token list into one top-level phrase by recursive
 *               descent, with OCaml's operator precedence.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

open Ast
open Lexer

type tokens = (token * pos) list

let ( let* ) = Result.bind
let peek : tokens -> token = function (t, _) :: _ -> t | [] -> EOF
let advance : tokens -> tokens = function _ :: rest -> rest | [] -> []

let error_at (toks : tokens) msg =
  match toks with
  | (tok, p) :: _ ->
      Error
        (Printf.sprintf "line %d, column %d: %s, but found %s" p.line p.col msg
           (describe tok))
  | [] -> Error (msg ^ ", but found end of input")

let expect tok toks =
  if peek toks = tok then Ok (advance toks)
  else error_at toks ("expected " ^ describe tok)

let ident toks =
  match peek toks with
  | IDENT x -> Ok (x, advance toks)
  | _ -> error_at toks "expected a name"

(* A function parameter: a name, or "_" for an ignored argument. *)
let param toks =
  match peek toks with
  | IDENT x -> Some (x, advance toks)
  | UNDERSCORE -> Some ("_", advance toks)
  | _ -> None

let rec params acc toks =
  match param toks with
  | Some (x, rest) -> params (x :: acc) rest
  | None -> (List.rev acc, toks)

let curry ps body = List.fold_right (fun p e -> Fun (p, e)) ps body

(* Both helpers parse a run of operators from [ops] whose operands are
   parsed by [next]. *)
let left_assoc next ops toks =
  let rec loop lhs toks =
    match List.assoc_opt (peek toks) ops with
    | Some op ->
        let* rhs, rest = next (advance toks) in
        loop (Binop (op, lhs, rhs)) rest
    | None -> Ok (lhs, toks)
  in
  let* lhs, rest = next toks in
  loop lhs rest

let rec right_assoc next ops toks =
  let* lhs, rest = next toks in
  match List.assoc_opt (peek rest) ops with
  | Some op ->
      let* rhs, rest = right_assoc next ops (advance rest) in
      Ok (Binop (op, lhs, rhs), rest)
  | None -> Ok (lhs, rest)

let starts_atom = function
  | INT _ | STRING _ | IDENT _ | TRUE | FALSE | LPAREN | LBRACKET -> true
  | _ -> false

(* A binding after "let": either [Ok (`Plain (x, e))] or
   [Ok (`Rec (f, x, body))]. *)
let rec binding toks =
  let recursive, toks =
    if peek toks = REC then (true, advance toks) else (false, toks)
  in
  let name_pos =
    match toks with (_, p) :: _ -> p | [] -> { line = 0; col = 0 }
  in
  let* name, toks = ident toks in
  let ps, toks = params [] toks in
  let* toks = expect EQ toks in
  let* rhs, toks = expr toks in
  match (recursive, ps, rhs) with
  | false, _, _ -> Ok (`Plain (name, curry ps rhs), toks)
  | true, p :: rest, _ -> Ok (`Rec (name, p, curry rest rhs), toks)
  | true, [], Fun (p, body) -> Ok (`Rec (name, p, body), toks)
  | true, [], _ ->
      Error
        (Printf.sprintf
           "line %d, column %d: let rec %s must define a function, such as let \
            rec %s x = ..."
           name_pos.line name_pos.col name name)

and let_in toks =
  let* b, toks = binding toks in
  let* toks = expect IN toks in
  let* body, toks = expr toks in
  match b with
  | `Plain (x, e) -> Ok (Let (x, e, body), toks)
  | `Rec (f, x, e) -> Ok (Let_rec (f, x, e, body), toks)

and expr toks =
  match peek toks with
  | LET -> let_in (advance toks)
  | FUN -> (
      match params [] (advance toks) with
      | [], rest -> error_at rest "expected a parameter after 'fun'"
      | ps, rest ->
          let* rest = expect ARROW rest in
          let* body, rest = expr rest in
          Ok (curry ps body, rest))
  | IF ->
      let* c, rest = expr (advance toks) in
      let* rest = expect THEN rest in
      let* t, rest = expr rest in
      let* rest = expect ELSE rest in
      let* f, rest = expr rest in
      Ok (If (c, t, f), rest)
  | MATCH ->
      let* scrutinee, rest = expr (advance toks) in
      let* rest = expect WITH rest in
      let rest = if peek rest = BAR then advance rest else rest in
      let* cases, rest = cases [] rest in
      Ok (Match (scrutinee, cases), rest)
  | _ -> tuple toks

and cases acc toks =
  let* p, rest = pattern toks in
  let* rest = expect ARROW rest in
  let* body, rest = expr rest in
  let acc = (p, body) :: acc in
  if peek rest = BAR then cases acc (advance rest) else Ok (List.rev acc, rest)

and tuple toks =
  let* first, rest = or_expr toks in
  if peek rest = COMMA then
    let* second, rest = tuple (advance rest) in
    Ok (Pair (first, second), rest)
  else Ok (first, rest)

and or_expr toks = right_assoc and_expr [ (OR, Or) ] toks
and and_expr toks = right_assoc compare [ (AND, And) ] toks

and compare toks =
  left_assoc concat
    [ (EQ, Eq); (NEQ, Neq); (LT, Lt); (LE, Le); (GT, Gt); (GE, Ge) ]
    toks

and concat toks = right_assoc cons [ (CARET, Concat) ] toks
and cons toks = right_assoc additive [ (CONS, Cons) ] toks
and additive toks = left_assoc multiplicative [ (PLUS, Add); (MINUS, Sub) ] toks

and multiplicative toks =
  left_assoc unary [ (STAR, Mul); (SLASH, Div); (MOD, Mod) ] toks

and unary toks =
  if peek toks = MINUS then
    let* e, rest = unary (advance toks) in
    match e with
    | Int n -> Ok (Int (-n), rest)
    | _ -> Ok (Binop (Sub, Int 0, e), rest)
  else application toks

and application toks =
  let rec loop f toks =
    if starts_atom (peek toks) then
      let* arg, rest = atom toks in
      loop (App (f, arg)) rest
    else Ok (f, toks)
  in
  let* f, rest = atom toks in
  loop f rest

and atom toks =
  let rest = advance toks in
  match peek toks with
  | INT n -> Ok (Int n, rest)
  | STRING s -> Ok (String s, rest)
  | IDENT x -> Ok (Var x, rest)
  | TRUE -> Ok (Bool true, rest)
  | FALSE -> Ok (Bool false, rest)
  | LPAREN when peek rest = RPAREN -> Ok (Unit, advance rest)
  | LPAREN ->
      let* e, rest = expr rest in
      let* rest = expect RPAREN rest in
      Ok (e, rest)
  | LBRACKET when peek rest = RBRACKET -> Ok (Nil, advance rest)
  | LBRACKET ->
      let* items, rest = elements expr [] rest in
      Ok (List.fold_right (fun h t -> Binop (Cons, h, t)) items Nil, rest)
  | _ -> error_at toks "expected an expression"

(* The items of a list literal "[a; b; c]", after the "[". A trailing ";"
   is allowed, as in OCaml. *)
and elements :
    'a.
    (tokens -> ('a * tokens, string) result) ->
    'a list ->
    tokens ->
    ('a list * tokens, string) result =
 fun item acc toks ->
  let* x, rest = item toks in
  let acc = x :: acc in
  match peek rest with
  | SEMI when peek (advance rest) = RBRACKET ->
      Ok (List.rev acc, advance (advance rest))
  | SEMI -> elements item acc (advance rest)
  | RBRACKET -> Ok (List.rev acc, advance rest)
  | _ -> error_at rest "expected ';' or ']' in a list"

and pattern toks =
  let* first, rest = cons_pattern toks in
  if peek rest = COMMA then
    let* second, rest = pattern (advance rest) in
    Ok (PPair (first, second), rest)
  else Ok (first, rest)

and cons_pattern toks =
  let* head, rest = atom_pattern toks in
  if peek rest = CONS then
    let* tail, rest = cons_pattern (advance rest) in
    Ok (PCons (head, tail), rest)
  else Ok (head, rest)

and atom_pattern toks =
  let rest = advance toks in
  match peek toks with
  | UNDERSCORE -> Ok (PWild, rest)
  | IDENT x -> Ok (PVar x, rest)
  | INT n -> Ok (PInt n, rest)
  | MINUS -> (
      match peek rest with
      | INT n -> Ok (PInt (-n), advance rest)
      | _ -> error_at rest "expected an integer after '-' in a pattern")
  | STRING s -> Ok (PString s, rest)
  | TRUE -> Ok (PBool true, rest)
  | FALSE -> Ok (PBool false, rest)
  | LPAREN when peek rest = RPAREN -> Ok (PUnit, advance rest)
  | LPAREN ->
      let* p, rest = pattern rest in
      let* rest = expect RPAREN rest in
      Ok (p, rest)
  | LBRACKET when peek rest = RBRACKET -> Ok (PNil, advance rest)
  | LBRACKET ->
      let* items, rest = elements pattern [] rest in
      Ok (List.fold_right (fun h t -> PCons (h, t)) items PNil, rest)
  | _ -> error_at toks "expected a pattern"

let phrase toks =
  match peek toks with
  | LET -> (
      let* b, rest = binding (advance toks) in
      if peek rest = IN then
        let* body, rest = expr (advance rest) in
        match b with
        | `Plain (x, e) -> Ok (Expr (Let (x, e, body)), rest)
        | `Rec (f, x, e) -> Ok (Expr (Let_rec (f, x, e, body)), rest)
      else
        match b with
        | `Plain (x, e) -> Ok (Def (x, e), rest)
        | `Rec (f, x, e) -> Ok (Def_rec (f, x, e), rest))
  | _ ->
      let* e, rest = expr toks in
      Ok (Expr e, rest)

let parse_phrase toks =
  match peek toks with
  | EOF | SEMISEMI -> Ok None
  | _ -> (
      let* p, rest = phrase toks in
      let rest = if peek rest = SEMISEMI then advance rest else rest in
      match peek rest with
      | EOF -> Ok (Some p)
      | _ -> error_at rest "expected ';;' or the end of the phrase")
