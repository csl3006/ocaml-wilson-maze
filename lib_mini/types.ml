(*
 * types.ml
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

type t =
  | TInt
  | TBool
  | TString
  | TUnit
  | TVar of int
  | TArrow of t * t
  | TPair of t * t
  | TList of t

let free_vars t =
  let rec go acc = function
    | TInt | TBool | TString | TUnit -> acc
    | TVar a -> if List.mem a acc then acc else a :: acc
    | TArrow (x, y) | TPair (x, y) -> go (go acc x) y
    | TList x -> go acc x
  in
  List.rev (go [] t)

let var_name i =
  if i < 26 then Printf.sprintf "'%c" (Char.chr (Char.code 'a' + i))
  else Printf.sprintf "'t%d" i

(* [prec] is the binding strength the context needs: 0 accepts an arrow,
   1 accepts a pair, 2 needs an atom or a list type. *)
let rec show names prec t =
  let paren needed s = if needed then "(" ^ s ^ ")" else s in
  match t with
  | TInt -> "int"
  | TBool -> "bool"
  | TString -> "string"
  | TUnit -> "unit"
  | TVar a -> var_name (List.assoc a names)
  | TArrow (x, y) -> paren (prec > 0) (show names 1 x ^ " -> " ^ show names 0 y)
  | TPair (x, y) -> paren (prec > 1) (show names 2 x ^ " * " ^ show names 2 y)
  | TList x -> show names 2 x ^ " list"

let to_strings ts =
  let vars =
    List.fold_left
      (fun acc t ->
        List.fold_left
          (fun acc a -> if List.mem a acc then acc else acc @ [ a ])
          acc (free_vars t))
      [] ts
  in
  let names = List.mapi (fun i a -> (a, i)) vars in
  List.map (show names 0) ts

let to_string t = String.concat "" (to_strings [ t ])
