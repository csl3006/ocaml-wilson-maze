(*
 * ast.mli
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Define the abstract syntax tree of Mini ML: operators,
 *               patterns, expressions and top-level phrases.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Abstract syntax of Mini ML: positions, operators, patterns, expressions and
    top-level phrases. Every later stage is a function over these variant types,
    so the compiler checks that each stage handles every form. *)

type pos = { line : int; col : int }
(** A source position, counted from 1, used in syntax error messages. *)

(** Binary operators. [Cons] builds a list; [And] and [Or] short-circuit. *)
type binop =
  | Add
  | Sub
  | Mul
  | Div
  | Mod
  | Eq
  | Neq
  | Lt
  | Le
  | Gt
  | Ge
  | And
  | Or
  | Concat
  | Cons

(** Patterns used in [match] cases. *)
type pattern =
  | PWild  (** [_] matches anything and binds nothing. *)
  | PVar of string  (** [x] matches anything and binds it to [x]. *)
  | PInt of int
  | PBool of bool
  | PString of string
  | PUnit
  | PNil  (** [[]], the empty list. *)
  | PCons of pattern * pattern  (** [p1 :: p2]. *)
  | PPair of pattern * pattern  (** [(p1, p2)]. *)

(** Expressions. A recursive binding stores its parameter separately, so a
    [let rec] whose right side is not a function cannot be represented. *)
type expr =
  | Int of int
  | Bool of bool
  | String of string
  | Unit
  | Nil
  | Var of string
  | Pair of expr * expr
  | Binop of binop * expr * expr
  | If of expr * expr * expr
  | Fun of string * expr  (** [fun x -> body]. *)
  | App of expr * expr
  | Let of string * expr * expr  (** [let x = e1 in e2]. *)
  | Let_rec of string * string * expr * expr  (** [let rec f x = body in e2]. *)
  | Match of expr * (pattern * expr) list

(** A top-level phrase, terminated by [;;] in the source. *)
type phrase =
  | Def of string * expr  (** [let x = e]. *)
  | Def_rec of string * string * expr  (** [let rec f x = body]. *)
  | Expr of expr  (** A bare expression to evaluate. *)

val string_of_binop : binop -> string
(** [string_of_binop op] is the source spelling of [op], such as ["+"]. *)
