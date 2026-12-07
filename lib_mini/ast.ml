(*
 * ast.ml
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

type pos = { line : int; col : int }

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

type pattern =
  | PWild
  | PVar of string
  | PInt of int
  | PBool of bool
  | PString of string
  | PUnit
  | PNil
  | PCons of pattern * pattern
  | PPair of pattern * pattern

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
  | Fun of string * expr
  | App of expr * expr
  | Let of string * expr * expr
  | Let_rec of string * string * expr * expr
  | Match of expr * (pattern * expr) list

type phrase =
  | Def of string * expr
  | Def_rec of string * string * expr
  | Expr of expr

let string_of_binop = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Div -> "/"
  | Mod -> "mod"
  | Eq -> "="
  | Neq -> "<>"
  | Lt -> "<"
  | Le -> "<="
  | Gt -> ">"
  | Ge -> ">="
  | And -> "&&"
  | Or -> "||"
  | Concat -> "^"
  | Cons -> "::"
