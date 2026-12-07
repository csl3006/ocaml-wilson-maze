(*
 * parser.mli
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

(** Recursive-descent parser for Mini ML. Operator precedence, from loosest to
    tightest: [let], [fun], [if] and [match]; [,]; [||]; [&&]; comparisons; [^];
    [::]; [+] and [-]; [*], [/] and [mod]; unary minus; function application. *)

val parse_phrase :
  (Lexer.token * Ast.pos) list -> (Ast.phrase option, string) result
(** [parse_phrase tokens] parses one top-level phrase, optionally followed by
    [;;], from a token list produced by {!Lexer.tokenize}. It is [Ok None] when
    the tokens hold no phrase at all, for example a chunk that is only a
    comment. A syntax error gives [Error] with the line and column of the
    offending token. *)
