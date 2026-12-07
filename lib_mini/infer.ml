(*
 * infer.ml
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

open Ast
open Types
module Int_map = Map.Make (Int)
module String_map = Map.Make (String)

let ( let* ) = Result.bind

(* A type scheme "forall vars. body". Variables listed in [vars] are
   replaced by fresh ones at every use, which is let-polymorphism. *)
type scheme = { vars : int list; body : Types.t }
type env = scheme String_map.t

(* The substitution maps solved variables to types. It is kept in
   triangular form: a binding may mention other solved variables, and
   [apply] follows the chain. [next] is the next unused variable. *)
type state = { subst : Types.t Int_map.t; next : int }

let mono t = { vars = []; body = t }

let initial =
  String_map.empty
  |> String_map.add "not" (mono (TArrow (TBool, TBool)))
  |> String_map.add "string_of_int" (mono (TArrow (TInt, TString)))

let rec apply s t =
  match t with
  | TInt | TBool | TString | TUnit -> t
  | TVar a -> (
      match Int_map.find_opt a s with Some t' -> apply s t' | None -> t)
  | TArrow (x, y) -> TArrow (apply s x, apply s y)
  | TPair (x, y) -> TPair (apply s x, apply s y)
  | TList x -> TList (apply s x)

let rec occurs a = function
  | TInt | TBool | TString | TUnit -> false
  | TVar b -> a = b
  | TArrow (x, y) | TPair (x, y) -> occurs a x || occurs a y
  | TList x -> occurs a x

type unify_error = Mismatch | Infinite of int * Types.t

(* Make [t1] and [t2] equal by extending [s], or explain why they cannot
   be. Both sides are resolved first, so each case sees the outermost
   known constructor. *)
let rec unify s t1 t2 =
  match (apply s t1, apply s t2) with
  | TInt, TInt | TBool, TBool | TString, TString | TUnit, TUnit -> Ok s
  | TVar a, TVar b when a = b -> Ok s
  | TVar a, t | t, TVar a ->
      if occurs a t then Error (Infinite (a, t)) else Ok (Int_map.add a t s)
  | TArrow (x1, y1), TArrow (x2, y2) | TPair (x1, y1), TPair (x2, y2) ->
      let* s = unify s x1 x2 in
      unify s y1 y2
  | TList x1, TList x2 -> unify s x1 x2
  | _ -> Error Mismatch

(* [expect st ~expected actual] unifies and turns a failure into the
   message the user sees, printed with the substitution applied. *)
let expect st ~expected actual =
  match unify st.subst expected actual with
  | Ok subst -> Ok { st with subst }
  | Error Mismatch -> (
      match to_strings [ apply st.subst actual; apply st.subst expected ] with
      | [ a; e ] ->
          Error
            (Printf.sprintf
               "this expression has type %s but an expression was expected of \
                type %s"
               a e)
      | _ -> Error "type mismatch")
  | Error (Infinite (a, t)) -> (
      match to_strings [ TVar a; t ] with
      | [ v; t ] ->
          Error (Printf.sprintf "cannot build the infinite type %s = %s" v t)
      | _ -> Error "infinite type")

let fresh st = (TVar st.next, { st with next = st.next + 1 })

(* Replace quantified variables by fresh ones. Unlike [apply] this does not
   follow chains: a fresh variable may reuse a number of a quantified one,
   and following it would loop. *)
let rec rename m t =
  match t with
  | TInt | TBool | TString | TUnit -> t
  | TVar a -> Option.value (Int_map.find_opt a m) ~default:t
  | TArrow (x, y) -> TArrow (rename m x, rename m y)
  | TPair (x, y) -> TPair (rename m x, rename m y)
  | TList x -> TList (rename m x)

let instantiate sch st =
  let renaming, st =
    List.fold_left
      (fun (m, st) a ->
        let v, st = fresh st in
        (Int_map.add a v m, st))
      (Int_map.empty, st) sch.vars
  in
  (rename renaming sch.body, st)

(* Quantify the variables of [t] that are not free in [env]; those are the
   ones no enclosing binding can still constrain. *)
let generalize env st t =
  let t = apply st.subst t in
  let env_vars =
    String_map.fold
      (fun _ sch acc ->
        List.filter
          (fun a -> not (List.mem a sch.vars))
          (free_vars (apply st.subst sch.body))
        @ acc)
      env []
  in
  {
    vars = List.filter (fun a -> not (List.mem a env_vars)) (free_vars t);
    body = t;
  }

(* The operand type, if fixed, and the result type of each operator.
   [None] means both operands share one fresh type, as for "=". [Cons] is
   handled separately because its operands have different types. *)
let operator_types = function
  | Add | Sub | Mul | Div | Mod -> (Some TInt, TInt)
  | And | Or -> (Some TBool, TBool)
  | Concat -> (Some TString, TString)
  | Eq | Neq | Lt | Le | Gt | Ge | Cons -> (None, TBool)

let rec infer env e st =
  match e with
  | Int _ -> Ok (TInt, st)
  | Bool _ -> Ok (TBool, st)
  | String _ -> Ok (TString, st)
  | Unit -> Ok (TUnit, st)
  | Nil ->
      let a, st = fresh st in
      Ok (TList a, st)
  | Var x -> (
      match String_map.find_opt x env with
      | Some sch -> Ok (instantiate sch st)
      | None -> Error ("unbound variable " ^ x))
  | Pair (a, b) ->
      let* ta, st = infer env a st in
      let* tb, st = infer env b st in
      Ok (TPair (ta, tb), st)
  | Binop (Cons, h, t) ->
      let* th, st = infer env h st in
      let* tt, st = infer env t st in
      let* st = expect st ~expected:(TList th) tt in
      Ok (TList th, st)
  | Binop (op, a, b) ->
      let operand, result = operator_types op in
      let* ta, st = infer env a st in
      let* st =
        match operand with Some t -> expect st ~expected:t ta | None -> Ok st
      in
      let* tb, st = infer env b st in
      let* st = expect st ~expected:ta tb in
      Ok (result, st)
  | If (c, t, f) ->
      let* tc, st = infer env c st in
      let* st = expect st ~expected:TBool tc in
      let* tt, st = infer env t st in
      let* tf, st = infer env f st in
      let* st = expect st ~expected:tt tf in
      Ok (tt, st)
  | Fun (x, body) ->
      let a, st = fresh st in
      let* tb, st = infer (String_map.add x (mono a) env) body st in
      Ok (TArrow (a, tb), st)
  | App (f, arg) ->
      let* tf, st = infer env f st in
      let* ta, st = infer env arg st in
      let r, st = fresh st in
      let* st = expect st ~expected:(TArrow (ta, r)) tf in
      Ok (r, st)
  | Let (x, e1, e2) ->
      let* t1, st = infer env e1 st in
      infer (String_map.add x (generalize env st t1) env) e2 st
  | Let_rec (f, x, body, e2) ->
      let* tf, st = infer_rec env f x body st in
      infer (String_map.add f (generalize env st tf) env) e2 st
  | Match (scrutinee, cases) ->
      let* ts, st = infer env scrutinee st in
      let r, st = fresh st in
      let* st =
        List.fold_left
          (fun acc (p, body) ->
            let* st = acc in
            let* tp, binds, st = infer_pattern p [] st in
            let* st = expect st ~expected:ts tp in
            let env =
              List.fold_left
                (fun env (x, t) -> String_map.add x (mono t) env)
                env binds
            in
            let* tb, st = infer env body st in
            expect st ~expected:r tb)
          (Ok st) cases
      in
      Ok (r, st)

(* Inside its own body a recursive function is monomorphic; it is
   generalized only after the body has been checked. *)
and infer_rec env f x body st =
  let tf, st = fresh st in
  let ta, st = fresh st in
  let env = String_map.add x (mono ta) (String_map.add f (mono tf) env) in
  let* tb, st = infer env body st in
  let* st = expect st ~expected:(TArrow (ta, tb)) tf in
  Ok (tf, st)

and infer_pattern p binds st =
  match p with
  | PWild ->
      let a, st = fresh st in
      Ok (a, binds, st)
  | PVar x ->
      if List.mem_assoc x binds then
        Error ("variable " ^ x ^ " is bound twice in one pattern")
      else
        let a, st = fresh st in
        Ok (a, (x, a) :: binds, st)
  | PInt _ -> Ok (TInt, binds, st)
  | PBool _ -> Ok (TBool, binds, st)
  | PString _ -> Ok (TString, binds, st)
  | PUnit -> Ok (TUnit, binds, st)
  | PNil ->
      let a, st = fresh st in
      Ok (TList a, binds, st)
  | PCons (h, t) ->
      let* th, binds, st = infer_pattern h binds st in
      let* tt, binds, st = infer_pattern t binds st in
      let* st = expect st ~expected:(TList th) tt in
      Ok (TList th, binds, st)
  | PPair (a, b) ->
      let* ta, binds, st = infer_pattern a binds st in
      let* tb, binds, st = infer_pattern b binds st in
      Ok (TPair (ta, tb), binds, st)

let phrase env p =
  let st = { subst = Int_map.empty; next = 0 } in
  match p with
  | Expr e ->
      let* t, st = infer env e st in
      Ok (apply st.subst t, env)
  | Def (x, e) ->
      let* t, st = infer env e st in
      Ok (apply st.subst t, String_map.add x (generalize env st t) env)
  | Def_rec (f, x, body) ->
      let* t, st = infer_rec env f x body st in
      Ok (apply st.subst t, String_map.add f (generalize env st t) env)
