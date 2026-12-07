(*
 * eval.mli
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Evaluate type-checked phrases with environments and
 *               closures, returning run-time errors as values.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Environment-based evaluator for Mini ML. Functions are closures that capture
    their defining environment; recursive functions are closures that also know
    their own name. Evaluation never raises: run-time failures come back as
    [Error]. *)

type value
(** A run-time value. It is abstract; use {!to_string} to show it. *)

type env
(** A run-time environment mapping names to values. *)

val initial : env
(** [initial] holds the built-in functions [not] and [string_of_int], matching
    {!Infer.initial}. *)

val phrase : env -> Ast.phrase -> (value * env, string) result
(** [phrase env p] evaluates [p] in [env]. A definition also returns [env]
    extended with the new name. Division by zero, a [match] with no case for the
    value, and comparing functions give [Error]. *)

val to_string : value -> string
(** [to_string v] prints [v] as the OCaml toplevel would, such as ["[1; 2; 3]"],
    ["(true, \"hi\")"] or ["<fun>"]. *)
