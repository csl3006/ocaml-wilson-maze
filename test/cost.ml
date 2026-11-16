(*
 * cost.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     <Part 2 due date>
 *
 * Purpose:      Measure the number of random-walk steps Wilson's algorithm
 *               takes for square mazes of side 5 to 100.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        dune build (part of the dune project; not in the turnin
 *                 bundle)
 * Packages:     None
 * Bugs:         None known
 *)

(* Cost experiment (design guide section 4.6). The running time of Wilson's
   algorithm is its number of random-walk steps. This counts them with the
   [on_step] hook for square mazes of side 5 to 100 (20 seeds each) and
   writes the mean per size.

   Usage: cost.exe [OUTPUT_DIR]   (default: site/assets/data) *)

let seeds = 20
let sides = List.init 20 (fun k -> 5 * (k + 1))

let steps ~side seed =
  let n = ref 0 in
  let on_step _ _ = incr n in
  ignore
    (Wilson.generate ~on_step
       (Random.State.make [| seed |])
       ~rows:side ~cols:side);
  !n

let mean_steps side =
  let total =
    List.fold_left (fun t s -> t + steps ~side s) 0 (List.init seeds succ)
  in
  float_of_int total /. float_of_int seeds

let () =
  let dir =
    if Array.length Sys.argv > 1 then Sys.argv.(1) else "site/assets/data"
  in
  let rows =
    List.map (fun side -> (side, side * side, mean_steps side)) sides
  in
  Out_channel.with_open_text (Filename.concat dir "cost.csv") (fun oc ->
      output_string oc "side,cells,steps\n";
      List.iter (fun (s, n, m) -> Printf.fprintf oc "%d,%d,%.1f\n" s n m) rows);
  Out_channel.with_open_text (Filename.concat dir "cost.md") (fun oc ->
      output_string oc
        "| Side | Cells $n$ | Mean steps | Steps per cell | $\\ln n$ | Ratio \
         to $\\ln n$ |\n\
         |---:|---:|---:|---:|---:|---:|\n";
      List.iter
        (fun (s, n, m) ->
          let per = m /. float_of_int n and ln = log (float_of_int n) in
          Printf.fprintf oc "| %d | %d | %.0f | %.2f | %.2f | %.2f |\n" s n m
            per ln (per /. ln))
        rows);
  List.iter
    (fun (s, n, m) ->
      Printf.printf "%3d x %-3d %6d cells %10.1f steps %5.2f per cell\n" s s n m
        (m /. float_of_int n))
    rows
