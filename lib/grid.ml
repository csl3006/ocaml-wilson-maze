(*
 * grid.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     <Part 2 due date>
 *
 * Purpose:      Implement the maze grid with flat cell indices and two
 *               wall arrays, so that every passage is symmetric by
 *               construction.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(* Each interior wall is stored exactly once: [east.(i)] is the wall between
   cell [i] and its east neighbor [i + 1], and [south.(i)] is the wall
   between [i] and its south neighbor [i + cols]. Asking about a wall from
   either side reads the same array slot, so symmetry holds by
   construction. *)
type t = { rows : int; cols : int; east : bool array; south : bool array }

let create ~rows ~cols =
  if rows < 1 || cols < 1 then invalid_arg "Grid.create: empty grid";
  let n = rows * cols in
  { rows; cols; east = Array.make n false; south = Array.make n false }

let rows g = g.rows
let cols g = g.cols
let size g = g.rows * g.cols
let in_bounds g i = 0 <= i && i < size g

let check_cell fn g i =
  if not (in_bounds g i) then invalid_arg (fn ^ ": cell out of range")

let index g r c =
  if r < 0 || r >= g.rows || c < 0 || c >= g.cols then
    invalid_arg "Grid.index: position out of range";
  (r * g.cols) + c

let coords g i =
  check_cell "Grid.coords" g i;
  (i / g.cols, i mod g.cols)

let neighbors g i =
  check_cell "Grid.neighbors" g i;
  let r, c = coords g i in
  (* Build the list back to front so it reads N, E, S, W without a reverse. *)
  let west = if c > 0 then [ i - 1 ] else [] in
  let south = if r < g.rows - 1 then (i + g.cols) :: west else west in
  let east = if c < g.cols - 1 then (i + 1) :: south else south in
  if r > 0 then (i - g.cols) :: east else east

(* The wall between two adjacent cells, named by the smaller index and the
   direction from it: [`East] when they share a row, [`South] otherwise. *)
let wall g a b =
  let lo = min a b and hi = max a b in
  if not (in_bounds g lo && in_bounds g hi) then None
  else if hi = lo + 1 && hi mod g.cols <> 0 then Some (`East, lo)
  else if hi = lo + g.cols then Some (`South, lo)
  else None

let adjacent g a b = Option.is_some (wall g a b)

let connect g a b =
  match wall g a b with
  | Some (`East, i) -> g.east.(i) <- true
  | Some (`South, i) -> g.south.(i) <- true
  | None -> invalid_arg "Grid.connect: cells are not adjacent"

let is_open g a b =
  match wall g a b with
  | Some (`East, i) -> g.east.(i)
  | Some (`South, i) -> g.south.(i)
  | None -> false

let passage_count g =
  let count arr = Array.fold_left (fun n b -> if b then n + 1 else n) 0 arr in
  count g.east + count g.south
