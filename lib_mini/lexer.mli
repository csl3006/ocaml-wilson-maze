(*
 * lexer.mli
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

(** Hand-written lexer for Mini ML. It turns source text into a list of tokens,
    each paired with the position where it starts. *)

(** The tokens of Mini ML. *)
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

val tokenize : ?line:int -> string -> ((token * Ast.pos) list, string) result
(** [tokenize ~line src] is the token list of [src], ending with [EOF]. Line
    numbers start at [line] (default 1), so a phrase cut from the middle of a
    file reports positions in that file. Comments [(* *)] nest. An unknown
    character, an unterminated string or comment, or an integer that does not
    fit in an [int] gives [Error] with the position. *)

val describe : token -> string
(** [describe tok] is a short readable name for [tok], for error messages. *)
