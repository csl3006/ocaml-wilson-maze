(*
 * test_maze.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     November 16, 2026
 *
 * Purpose:      Check that generated mazes are spanning trees, render
 *               correctly and are reproducible from a seed.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        dune build (part of the dune project; not in the turnin
 *                 bundle)
 * Packages:     None
 * Bugs:         None known
 *)

(* Invariant tests for the maze library. A maze is correct exactly when its
   open passages form a spanning tree of the grid: n - 1 passages for n
   cells and every cell reachable. Uses only the standard library's
   [assert], so nothing extra has to be installed. *)

let maze ?trace seed ~rows ~cols =
  Wilson.generate ?trace (Random.State.make [| seed |]) ~rows ~cols

(* Breadth-first search over open passages from cell 0. *)
let reachable g =
  let seen = Array.make (Grid.size g) false in
  let queue = Queue.create () in
  seen.(0) <- true;
  Queue.add 0 queue;
  while not (Queue.is_empty queue) do
    let v = Queue.pop queue in
    List.iter
      (fun w ->
        if Grid.is_open g v w && not seen.(w) then begin
          seen.(w) <- true;
          Queue.add w queue
        end)
      (Grid.neighbors g v)
  done;
  Array.fold_left (fun n b -> if b then n + 1 else n) 0 seen

(* n - 1 edges plus connectivity implies no cycles. *)
let check_spanning_tree g =
  let n = Grid.size g in
  assert (Grid.passage_count g = n - 1);
  assert (reachable g = n)

let check_symmetry g =
  for a = 0 to Grid.size g - 1 do
    List.iter
      (fun b -> assert (Grid.is_open g a b = Grid.is_open g b a))
      (Grid.neighbors g a)
  done

let count_char ch s =
  String.fold_left (fun n c -> if c = ch then n + 1 else n) 0 s

let check_render g =
  let rows = Grid.rows g and cols = Grid.cols g in
  let lines = Render_text.lines g in
  let width = (2 * cols) + 1 in
  assert (List.length lines = (2 * rows) + 1);
  List.iter (fun l -> assert (String.length l = width)) lines;
  let all_walls l = count_char '#' l = width in
  assert (all_walls (List.hd lines));
  assert (all_walls (List.nth lines (2 * rows)));
  List.iter (fun l -> assert (l.[0] = '#' && l.[width - 1] = '#')) lines;
  (* Spaces are exactly the cells plus one per passage. *)
  let n = Grid.size g in
  let spaces = List.fold_left (fun t l -> t + count_char ' ' l) 0 lines in
  assert (spaces = n + (n - 1))

(* Every passage shows up at the character position section 4.3 gives. *)
let check_render_positions g =
  let lines = Array.of_list (Render_text.lines g) in
  let at y x = lines.(y).[x] in
  for r = 0 to Grid.rows g - 1 do
    for c = 0 to Grid.cols g - 1 do
      let i = Grid.index g r c in
      assert (at ((2 * r) + 1) ((2 * c) + 1) = ' ');
      if c + 1 < Grid.cols g then
        assert (
          at ((2 * r) + 1) ((2 * c) + 2)
          = if Grid.is_open g i (i + 1) then ' ' else '#');
      if r + 1 < Grid.rows g then
        assert (
          at ((2 * r) + 2) ((2 * c) + 1)
          = if Grid.is_open g i (i + Grid.cols g) then ' ' else '#')
    done
  done

let test_invariants () =
  let count = ref 0 in
  for rows = 1 to 12 do
    for cols = 1 to 12 do
      for seed = 1 to 50 do
        let g = maze seed ~rows ~cols in
        assert (Grid.rows g = rows && Grid.cols g = cols);
        check_spanning_tree g;
        check_symmetry g;
        check_render g;
        check_render_positions g;
        incr count
      done
    done
  done;
  !count

let test_determinism () =
  for seed = 1 to 20 do
    let a = Render_text.to_string (maze seed ~rows:15 ~cols:25) in
    let b = Render_text.to_string (maze seed ~rows:15 ~cols:25) in
    assert (String.equal a b)
  done;
  (* Different seeds should not all collide. *)
  let distinct =
    List.sort_uniq compare
      (List.init 20 (fun s -> Render_text.to_string (maze s ~rows:8 ~cols:8)))
  in
  assert (List.length distinct = 20)

let test_edge_cases () =
  for n = 1 to 20 do
    List.iter
      (fun (rows, cols) ->
        let g = maze n ~rows ~cols in
        check_spanning_tree g;
        check_render g)
      [ (1, 1); (1, n); (n, 1) ]
  done;
  (* A corridor has only one spanning tree: every inner wall open. *)
  assert (
    Render_text.lines (maze 7 ~rows:1 ~cols:4)
    = [ "#########"; "#       #"; "#########" ]);
  assert (
    Render_text.lines ~doors:true (maze 7 ~rows:1 ~cols:1)
    = [ "# #"; "# #"; "# #" ])

let raises f =
  match f () with _ -> false | exception Invalid_argument _ -> true

let test_grid () =
  let g = Grid.create ~rows:3 ~cols:4 in
  assert (Grid.size g = 12);
  assert (Grid.neighbors g 0 = [ 1; 4 ]);
  assert (Grid.neighbors g 3 = [ 7; 2 ]);
  assert (Grid.neighbors g 5 = [ 1; 6; 9; 4 ]);
  assert (Grid.neighbors g 11 = [ 7; 10 ]);
  assert (Grid.neighbors (Grid.create ~rows:1 ~cols:1) 0 = []);
  for i = 0 to 11 do
    let r, c = Grid.coords g i in
    assert (Grid.index g r c = i)
  done;
  (* Cells 3 and 4 are consecutive indices but sit on different rows. *)
  assert (not (Grid.adjacent g 3 4));
  assert (raises (fun () -> Grid.connect g 3 4));
  assert (raises (fun () -> Grid.connect g 0 5));
  assert (raises (fun () -> Grid.create ~rows:0 ~cols:3));
  assert (raises (fun () -> Grid.index g 3 0));
  Grid.connect g 5 6;
  assert (Grid.is_open g 6 5 && Grid.passage_count g = 1);
  Grid.connect g 6 5;
  assert (Grid.passage_count g = 1)

(* Tracing must observe the algorithm without changing it, and every path
   carved into the maze must be loop-free. *)
let test_trace () =
  let joined = ref [] in
  let trace _ = function
    | Wilson.Joined p -> joined := p :: !joined
    | Wilson.Loop (p, loop) ->
        assert (List.hd loop = List.nth p (List.length p - 1));
        assert (List.hd loop = List.nth loop (List.length loop - 1))
    | _ -> ()
  in
  let traced = maze ~trace 99 ~rows:9 ~cols:11 in
  let plain = maze 99 ~rows:9 ~cols:11 in
  assert (Render_text.to_string traced = Render_text.to_string plain);
  List.iter
    (fun p -> assert (List.length (List.sort_uniq compare p) = List.length p))
    !joined;
  (* Each walk adds all its cells but the attach point: n - 1 in total. *)
  let added = List.fold_left (fun t p -> t + List.length p - 1) 0 !joined in
  assert (added = (9 * 11) - 1)

let () =
  test_grid ();
  let n = test_invariants () in
  test_determinism ();
  test_edge_cases ();
  test_trace ();
  Printf.printf
    "test_maze: all checks passed (%d mazes in the invariant sweep)\n" n
