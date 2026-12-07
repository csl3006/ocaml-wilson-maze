(*
 * infer.mli
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Infer the most general type of each phrase with the
 *               Hindley-Milner algorithm W: unification with an occurs
 *               check and let-polymorphism.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Hindley-Milner type inference (algorithm W) for Mini ML, with
    let-polymorphism and an occurs check. The implementation is purely
    functional: the substitution and the fresh-variable counter are threaded
    through every step instead of being updated in place. *)

type env
(** A typing environment: the type scheme of every name in scope. It is
    abstract, so callers can only extend it by checking a phrase. *)

val initial : env
(** [initial] holds the built-in functions [not : bool -> bool] and
    [string_of_int : int -> string]. *)

val phrase : env -> Ast.phrase -> (Types.t * env, string) result
(** [phrase env p] infers the most general type of [p] in [env]. For a
    definition it also returns [env] extended with the new name, whose type is
    generalized so it can be used at many types. A type error, such as
    [1 + true], gives [Error] with a readable message. *)
