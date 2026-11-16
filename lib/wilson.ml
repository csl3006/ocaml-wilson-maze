(*
 * wilson.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     November 16, 2026
 *
 * Purpose:      Generate a uniform random maze with Wilson's algorithm,
 *               using loop-erased random walks with explicit loop erasure.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(* Algorithm state, private to this module.

   [walk.(0 .. len - 1)] is the current walk, used as a stack. [pos.(v)] is
   the index of cell [v] in the walk, or -1 when [v] is not on it, so a
   revisit is detected in O(1). A loop-erased walk never repeats a cell, so
   it holds at most [size] cells and a fixed array of that length is enough
   to act as the growable stack. *)
type state = {
  grid : Grid.t;
  rng : Random.State.t;
  in_maze : bool array;
  pos : int array;
  walk : int array;
  on_step : int -> int -> unit;
  trace : (Grid.t -> event -> unit) option;
}

and event =
  | Root of int
  | Start of int
  | Step of int list
  | Loop of int list * int list
  | Erased of int list
  | Joined of int list

(* Lists are built only when a tracer is installed, so untraced runs stay
   allocation-light. [make] receives the current walk as a list. *)
let emit st len make =
  match st.trace with
  | None -> ()
  | Some f -> f st.grid (make (Array.to_list (Array.sub st.walk 0 len)))

let random_neighbor st cell =
  let ns = Grid.neighbors st.grid cell in
  List.nth ns (Random.State.int st.rng (List.length ns))

(* Fisher-Yates shuffle of all cell indices. *)
let shuffled_cells rng n =
  let a = Array.init n Fun.id in
  for i = n - 1 downto 1 do
    let j = Random.State.int rng (i + 1) in
    let t = a.(i) in
    a.(i) <- a.(j);
    a.(j) <- t
  done;
  a

(* Pop cells off the walk until [nxt], the revisited cell, is on top again.
   Every popped cell leaves the walk, so its [pos] is cleared. *)
let rec erase_loop st nxt len =
  let top = st.walk.(len - 1) in
  if top = nxt then len
  else begin
    st.pos.(top) <- -1;
    erase_loop st nxt (len - 1)
  end

(* A cell already in the maze is the attach point, not part of a loop, so it
   gets no [pos] entry and can never trigger an erasure. *)
let push st cell len =
  st.walk.(len) <- cell;
  if not st.in_maze.(cell) then st.pos.(cell) <- len

(* Extend the walk one random step at a time until its newest cell is in the
   maze. Returns the final walk length. *)
let rec walk_from st len =
  let cur = st.walk.(len - 1) in
  if st.in_maze.(cur) then len
  else begin
    let nxt = random_neighbor st cur in
    st.on_step cur nxt;
    if st.pos.(nxt) >= 0 then begin
      let first = st.pos.(nxt) in
      emit st len (fun p ->
          let loop = List.filteri (fun k _ -> k >= first) p @ [ nxt ] in
          Loop (p @ [ nxt ], loop));
      let len = erase_loop st nxt len in
      emit st len (fun p -> Erased p);
      walk_from st len
    end
    else begin
      push st nxt len;
      emit st (len + 1) (fun p -> Step p);
      walk_from st (len + 1)
    end
  end

(* Open the walls along the finished walk and add its cells to the maze. *)
let carve_path st len =
  for k = 0 to len - 2 do
    Grid.connect st.grid st.walk.(k) st.walk.(k + 1)
  done;
  for k = 0 to len - 1 do
    let v = st.walk.(k) in
    st.in_maze.(v) <- true;
    st.pos.(v) <- -1
  done;
  emit st len (fun p -> Joined p)

(* Skipping maze cells in a shuffled order picks each new start uniformly
   from the cells still outside the maze, and wastes no random draws. *)
let start_walk st start =
  if not st.in_maze.(start) then begin
    st.walk.(0) <- start;
    st.pos.(start) <- 0;
    emit st 1 (fun _ -> Start start);
    carve_path st (walk_from st 1)
  end

let generate ?(on_step = fun _ _ -> ()) ?trace rng ~rows ~cols =
  let grid = Grid.create ~rows ~cols in
  let n = Grid.size grid in
  let st =
    {
      grid;
      rng;
      in_maze = Array.make n false;
      pos = Array.make n (-1);
      walk = Array.make n 0;
      on_step;
      trace;
    }
  in
  let root = Random.State.int rng n in
  st.in_maze.(root) <- true;
  emit st 0 (fun _ -> Root root);
  Array.iter (start_walk st) (shuffled_cells rng n);
  grid
