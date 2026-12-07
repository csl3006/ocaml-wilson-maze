(*
 * eval.ml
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

open Ast
module String_map = Map.Make (String)

let ( let* ) = Result.bind

type value =
  | VInt of int
  | VBool of bool
  | VString of string
  | VUnit
  | VList of value list
  | VPair of value * value
  | VClosure of { env : env; param : string; body : expr }
  | VRec of { env : env; name : string; param : string; body : expr }
      (** A recursive closure. Applying it binds [name] to itself again, so no
          mutable back-pointer is needed. *)
  | VBuiltin of (value -> (value, string) result)

and env = value String_map.t

let builtin_not = function
  | VBool b -> Ok (VBool (not b))
  | _ -> Error "not expects a boolean"

let builtin_string_of_int = function
  | VInt n -> Ok (VString (string_of_int n))
  | _ -> Error "string_of_int expects an integer"

let initial =
  String_map.empty
  |> String_map.add "not" (VBuiltin builtin_not)
  |> String_map.add "string_of_int" (VBuiltin builtin_string_of_int)

let rec to_string = function
  | VInt n -> string_of_int n
  | VBool b -> string_of_bool b
  | VString s -> Printf.sprintf "%S" s
  | VUnit -> "()"
  | VList vs -> "[" ^ String.concat "; " (List.map to_string vs) ^ "]"
  | VPair (a, b) -> "(" ^ to_string a ^ ", " ^ to_string b ^ ")"
  | VClosure _ | VRec _ | VBuiltin _ -> "<fun>"

(* Structural comparison, as in OCaml: negative, zero or positive. *)
let rec compare_values a b =
  match (a, b) with
  | VInt x, VInt y -> Ok (compare x y)
  | VBool x, VBool y -> Ok (compare x y)
  | VString x, VString y -> Ok (compare x y)
  | VUnit, VUnit -> Ok 0
  | VPair (a1, b1), VPair (a2, b2) ->
      let* c = compare_values a1 a2 in
      if c <> 0 then Ok c else compare_values b1 b2
  | VList xs, VList ys -> compare_lists xs ys
  | (VClosure _ | VRec _ | VBuiltin _), _ | _, (VClosure _ | VRec _ | VBuiltin _)
    ->
      Error "functions cannot be compared"
  | _ -> Error "values of different types cannot be compared"

and compare_lists xs ys =
  match (xs, ys) with
  | [], [] -> Ok 0
  | [], _ :: _ -> Ok (-1)
  | _ :: _, [] -> Ok 1
  | x :: xs, y :: ys ->
      let* c = compare_values x y in
      if c <> 0 then Ok c else compare_lists xs ys

(* [match_pattern p v binds] adds the bindings of [p] to [binds], or is
   [None] when [v] does not have the shape of [p]. *)
let rec match_pattern p v binds =
  match (p, v) with
  | PWild, _ -> Some binds
  | PVar x, _ -> Some (String_map.add x v binds)
  | PInt a, VInt b when a = b -> Some binds
  | PBool a, VBool b when a = b -> Some binds
  | PString a, VString b when a = b -> Some binds
  | PUnit, VUnit -> Some binds
  | PNil, VList [] -> Some binds
  | PCons (ph, pt), VList (h :: t) ->
      Option.bind (match_pattern ph h binds) (match_pattern pt (VList t))
  | PPair (pa, pb), VPair (a, b) ->
      Option.bind (match_pattern pa a binds) (match_pattern pb b)
  | _ -> None

let int_op op a b =
  match (op, a, b) with
  | Add, VInt x, VInt y -> Ok (VInt (x + y))
  | Sub, VInt x, VInt y -> Ok (VInt (x - y))
  | Mul, VInt x, VInt y -> Ok (VInt (x * y))
  | (Div | Mod), VInt _, VInt 0 -> Error "division by zero"
  | Div, VInt x, VInt y -> Ok (VInt (x / y))
  | Mod, VInt x, VInt y -> Ok (VInt (x mod y))
  | _ -> Error ("operator " ^ string_of_binop op ^ " expects integers")

let rec eval env e =
  match e with
  | Int n -> Ok (VInt n)
  | Bool b -> Ok (VBool b)
  | String s -> Ok (VString s)
  | Unit -> Ok VUnit
  | Nil -> Ok (VList [])
  | Var x -> (
      match String_map.find_opt x env with
      | Some v -> Ok v
      | None -> Error ("unbound variable " ^ x))
  | Pair (a, b) ->
      let* va = eval env a in
      let* vb = eval env b in
      Ok (VPair (va, vb))
  | Binop (And, a, b) -> (
      match eval env a with
      | Ok (VBool false) -> Ok (VBool false)
      | Ok _ -> eval env b
      | Error _ as err -> err)
  | Binop (Or, a, b) -> (
      match eval env a with
      | Ok (VBool true) -> Ok (VBool true)
      | Ok _ -> eval env b
      | Error _ as err -> err)
  | Binop (op, a, b) -> (
      let* va = eval env a in
      let* vb = eval env b in
      match (op, va, vb) with
      | Cons, _, VList vs -> Ok (VList (va :: vs))
      | Concat, VString x, VString y -> Ok (VString (x ^ y))
      | (Eq | Neq | Lt | Le | Gt | Ge), _, _ ->
          let* c = compare_values va vb in
          Ok (VBool (compare_result op c))
      | _ -> int_op op va vb)
  | If (c, t, f) -> (
      let* vc = eval env c in
      match vc with
      | VBool true -> eval env t
      | VBool false -> eval env f
      | _ -> Error "if expects a boolean condition")
  | Fun (param, body) -> Ok (VClosure { env; param; body })
  | App (f, arg) ->
      let* vf = eval env f in
      let* va = eval env arg in
      apply vf va
  | Let (x, e1, e2) ->
      let* v = eval env e1 in
      eval (String_map.add x v env) e2
  | Let_rec (name, param, body, e2) ->
      eval (String_map.add name (VRec { env; name; param; body }) env) e2
  | Match (scrutinee, cases) ->
      let* v = eval env scrutinee in
      let rec first = function
        | [] -> Error ("no match case for the value " ^ to_string v)
        | (p, body) :: rest -> (
            match match_pattern p v env with
            | Some env -> eval env body
            | None -> first rest)
      in
      first cases

and compare_result op c =
  match op with
  | Eq -> c = 0
  | Neq -> c <> 0
  | Lt -> c < 0
  | Le -> c <= 0
  | Gt -> c > 0
  | Ge -> c >= 0
  | Add | Sub | Mul | Div | Mod | And | Or | Concat | Cons -> false

and apply f arg =
  match f with
  | VClosure c -> eval (String_map.add c.param arg c.env) c.body
  | VRec r ->
      eval (String_map.add r.param arg (String_map.add r.name f r.env)) r.body
  | VBuiltin fn -> fn arg
  | VInt _ | VBool _ | VString _ | VUnit | VList _ | VPair _ ->
      Error "this value is not a function"

let phrase env p =
  match p with
  | Expr e ->
      let* v = eval env e in
      Ok (v, env)
  | Def (x, e) ->
      let* v = eval env e in
      Ok (v, String_map.add x v env)
  | Def_rec (name, param, body) ->
      let v = VRec { env; name; param; body } in
      Ok (v, String_map.add name v env)
