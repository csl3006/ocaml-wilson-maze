(*
 * toplevel.ml
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Run one phrase through the whole pipeline (lex, parse,
 *               infer, evaluate) and format the reply or the error.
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

let ( let* ) = Result.bind

type session = { types : Infer.env; values : Eval.env }

let initial = { types = Infer.initial; values = Eval.initial }

(* The stage that failed, so the message says what kind of error it was. *)
type failure = Syntax of string | Type of string | Runtime of string

let tag stage = Result.map_error stage

let describe = function
  | Syntax msg -> "Syntax error at " ^ msg
  | Type msg -> "Type error: " ^ msg
  | Runtime msg -> "Runtime error: " ^ msg

let name_of = function
  | Def (x, _) | Def_rec (x, _, _) -> "val " ^ x
  | Expr _ -> "-"

let evaluate values p =
  match Eval.phrase values p with
  | result -> tag (fun m -> Runtime m) result
  | exception Stack_overflow ->
      Error (Runtime "stack overflow (the recursion is too deep)")

let run s ~line text =
  let outcome =
    let* tokens = tag (fun m -> Syntax m) (Lexer.tokenize ~line text) in
    let* parsed = tag (fun m -> Syntax m) (Parser.parse_phrase tokens) in
    match parsed with
    | None -> Ok None
    | Some p ->
        let* ty, types = tag (fun m -> Type m) (Infer.phrase s.types p) in
        let* v, values = evaluate s.values p in
        Ok (Some (p, ty, v, { types; values }))
  in
  match outcome with
  | Ok None -> (s, None)
  | Ok (Some (p, ty, v, s')) ->
      ( s',
        Some
          (Printf.sprintf "%s : %s = %s" (name_of p) (Types.to_string ty)
             (Eval.to_string v)) )
  | Error f -> (s, Some (describe f))
