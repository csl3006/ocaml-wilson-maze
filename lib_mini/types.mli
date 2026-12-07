(*
 * types.mli
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Represent Mini ML types and print them with 'a, 'b names.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Mini ML types and their printing. Type variables are numbered internally and
    printed as ['a], ['b], ... in order of appearance. *)

(** A Mini ML type. *)
type t =
  | TInt
  | TBool
  | TString
  | TUnit
  | TVar of int  (** A type variable, identified by its number. *)
  | TArrow of t * t  (** [a -> b], the type of functions. *)
  | TPair of t * t  (** [a * b]. *)
  | TList of t  (** [a list]. *)

val free_vars : t -> int list
(** [free_vars t] lists the variables of [t] in order of first appearance,
    without duplicates. *)

val to_string : t -> string
(** [to_string t] prints [t] in OCaml syntax, such as
    ["('a -> 'b) -> 'a list -> 'b list"]. *)

val to_strings : t list -> string list
(** [to_strings ts] prints every type in [ts] with one shared naming of the
    variables, so two types in one error message agree on what ['a] means. *)
