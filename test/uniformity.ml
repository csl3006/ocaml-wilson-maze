(*
 * uniformity.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     November 16, 2026
 *
 * Purpose:      Test that Wilson's algorithm produces every spanning tree
 *               of the 2 x 3 grid equally often, with a randomized DFS
 *               maze as a contrast.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        dune build (part of the dune project; not in the turnin
 *                 bundle)
 * Packages:     None
 * Bugs:         None known
 *)

(* Uniformity experiment (design guide section 5.2). Wilson's algorithm
   should produce every spanning tree of the grid graph with probability
   1 / tau(G). The 2 x 3 grid has 7 interior walls and tau = 15 spanning
   trees, so N mazes should show each tree about N / 15 times. Pearson's
   chi-squared statistic measures the deviation. A randomized depth-first
   search maze runs through the same test as a contrast.

   Usage: uniformity.exe [OUTPUT_DIR] [N]   (defaults: site/assets/data,
   150000) *)

let rows = 2
let cols = 3

(* The 7 interior walls of the 2 x 3 grid as cell pairs; bit k of a mask is
   set when wall k is open. *)
let walls = [| (0, 1); (1, 2); (3, 4); (4, 5); (0, 3); (1, 4); (2, 5) |]

let mask g =
  let m = ref 0 in
  Array.iteri
    (fun k (a, b) -> if Grid.is_open g a b then m := !m lor (1 lsl k))
    walls;
  !m

let grid_of_mask m =
  let g = Grid.create ~rows ~cols in
  Array.iteri
    (fun k (a, b) -> if m land (1 lsl k) <> 0 then Grid.connect g a b)
    walls;
  g

let is_spanning_tree g =
  let n = Grid.size g in
  let seen = Array.make n false in
  let rec visit v =
    if not seen.(v) then begin
      seen.(v) <- true;
      List.iter
        (fun w -> if Grid.is_open g v w then visit w)
        (Grid.neighbors g v)
    end
  in
  visit 0;
  Grid.passage_count g = n - 1 && Array.for_all Fun.id seen

(* Every spanning tree of the 2 x 3 grid, found by checking all 128 masks. *)
let trees =
  List.filter
    (fun m -> is_spanning_tree (grid_of_mask m))
    (List.init 128 Fun.id)

let shuffle rng l =
  let a = Array.of_list l in
  for i = Array.length a - 1 downto 1 do
    let j = Random.State.int rng (i + 1) in
    let t = a.(i) in
    a.(i) <- a.(j);
    a.(j) <- t
  done;
  Array.to_list a

(* Randomized depth-first search ("recursive backtracker"), the usual
   alternative maze generator. Its trees are not uniform. *)
let dfs_maze rng ~rows ~cols =
  let g = Grid.create ~rows ~cols in
  let visited = Array.make (Grid.size g) false in
  let rec visit v =
    visited.(v) <- true;
    List.iter
      (fun w ->
        if not visited.(w) then begin
          Grid.connect g v w;
          visit w
        end)
      (shuffle rng (Grid.neighbors g v))
  in
  visit (Random.State.int rng (Grid.size g));
  g

(* Count how often each mask appears among [n] mazes with seeds 1 to [n]. *)
let histogram generate n =
  let counts = Hashtbl.create 32 in
  for seed = 1 to n do
    let m = mask (generate (Random.State.make [| seed |]) ~rows ~cols) in
    Hashtbl.replace counts m
      (1 + Option.value ~default:0 (Hashtbl.find_opt counts m))
  done;
  counts

let count counts m = Option.value ~default:0 (Hashtbl.find_opt counts m)

let chi_squared counts n =
  let e = float_of_int n /. float_of_int (List.length trees) in
  List.fold_left
    (fun acc m ->
      let d = float_of_int (count counts m) -. e in
      acc +. (d *. d /. e))
    0.0 trees

let write_csv file counts =
  Out_channel.with_open_text file (fun oc ->
      output_string oc "tree,mask,count\n";
      List.iteri
        (fun k m -> Printf.fprintf oc "%d,%d,%d\n" (k + 1) m (count counts m))
        trees)

let deviation counts n m =
  let e = float_of_int n /. float_of_int (List.length trees) in
  100.0 *. (float_of_int (count counts m) -. e) /. e

let write_markdown file ~n wilson dfs =
  Out_channel.with_open_text file (fun oc ->
      Printf.fprintf oc
        "| Tree | Mask | Wilson count | Wilson deviation | DFS count | DFS \
         deviation |\n\
         |---:|---:|---:|---:|---:|---:|\n";
      List.iteri
        (fun k m ->
          Printf.fprintf oc "| %d | %d | %d | %+.2f%% | %d | %+.2f%% |\n"
            (k + 1) m (count wilson m) (deviation wilson n m) (count dfs m)
            (deviation dfs n m))
        trees)

let () =
  let dir =
    if Array.length Sys.argv > 1 then Sys.argv.(1) else "site/assets/data"
  in
  let n =
    if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 150_000
  in
  let wilson =
    histogram (fun rng ~rows ~cols -> Wilson.generate rng ~rows ~cols) n
  in
  let dfs = histogram dfs_maze n in
  let chi_w = chi_squared wilson n and chi_d = chi_squared dfs n in
  write_csv (Filename.concat dir "uniformity.csv") wilson;
  write_csv (Filename.concat dir "uniformity-dfs.csv") dfs;
  write_markdown (Filename.concat dir "uniformity.md") ~n wilson dfs;
  Out_channel.with_open_text (Filename.concat dir "uniformity-summary.csv")
    (fun oc ->
      Printf.fprintf oc
        "generator,mazes,trees,distinct,chi2\n\
         wilson,%d,%d,%d,%.2f\n\
         dfs,%d,%d,%d,%.2f\n"
        n (List.length trees) (Hashtbl.length wilson) chi_w n
        (List.length trees) (Hashtbl.length dfs) chi_d);
  Printf.printf "spanning trees of the 2 x 3 grid: %d\n" (List.length trees);
  Printf.printf
    "Wilson: %d distinct trees, chi^2 = %.2f (14 df, 1%% critical value 29.14)\n"
    (Hashtbl.length wilson) chi_w;
  Printf.printf "DFS:    %d distinct trees, chi^2 = %.2f\n" (Hashtbl.length dfs)
    chi_d
