(*
 * toplevel.mli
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

(** One Mini ML session: the pipeline lexer, parser, type inference and
    evaluation, applied to one phrase at a time. *)

type session
(** The names defined so far, with their types and values. A failed phrase
    leaves the session unchanged. *)

val initial : session
(** [initial] is a session holding only the built-in functions. *)

val run : session -> line:int -> string -> session * string option
(** [run s ~line text] checks and evaluates the phrase in [text], whose first
    line is line [line] of the input. The reply is [Some "val x : int = 42"] for
    a definition, [Some "- : int = 42"] for an expression, [Some "Error ..."]
    naming the failed stage, or [None] when [text] holds only blanks and
    comments. *)
