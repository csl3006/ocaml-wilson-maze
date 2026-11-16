(*
 * main.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     November 16, 2026
 *
 * Purpose:      Print the program's purpose, read and validate the maze
 *               size, generate the maze and print it. Optional flags add a
 *               seed, doors, SVG output, tracing and statistics.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(* Command-line front end. This is the only module that reads input or
   prints; the library modules are pure apart from the generator state. *)

let max_dimension = 100

(* A maze C columns wide prints lines of 2C + 1 characters. Above 38 columns
   (77 characters) the lines reach the edge of an 80-column terminal, so the
   program warns that they may wrap. *)
let max_unwrapped_cols = 38

type config = {
  rows : int option;
  cols : int option;
  seed : int option;
  svg : string option;
  trace : bool;
  trace_svg : string option;
  doors : bool;
  stats : bool;
}

let usage =
  "Usage: maze [--rows N] [--cols N] [--seed N] [--doors] [--svg FILE]\n\
  \            [--trace] [--trace-svg DIR] [--stats]\n\n\
   With no options the program asks for the rows and columns.\n"

let parse_args () =
  let rows = ref None and cols = ref None and seed = ref None in
  let svg = ref None and trace_svg = ref None in
  let trace = ref false and doors = ref false and stats = ref false in
  let some r v = r := Some v in
  let specs =
    Arg.align
      [
        ("--rows", Arg.Int (some rows), "N Rows, 1 to 100 (skips the prompt)");
        ("--cols", Arg.Int (some cols), "N Columns, 1 to 100 (skips the prompt)");
        ("--seed", Arg.Int (some seed), "N Seed for a reproducible maze");
        ("--doors", Arg.Set doors, " Open an entrance and an exit");
        ("--svg", Arg.String (some svg), "FILE Also draw the maze as SVG");
        ("--trace", Arg.Set trace, " Print every walk step and loop erasure");
        ( "--trace-svg",
          Arg.String (some trace_svg),
          "DIR Write one SVG per algorithm event into DIR" );
        ("--stats", Arg.Set stats, " Report walk steps and GC activity");
      ]
  in
  Arg.parse specs (fun a -> raise (Arg.Bad ("unexpected argument " ^ a))) usage;
  {
    rows = !rows;
    cols = !cols;
    seed = !seed;
    svg = !svg;
    trace = !trace;
    trace_svg = !trace_svg;
    doors = !doors;
    stats = !stats;
  }

let print_banner () =
  print_endline "Wilson's Maze Generator";
  print_endline
    "Prints a random maze drawn with '#' for walls and spaces for paths.";
  print_endline
    "Every maze is a uniform spanning tree of the grid, built with Wilson's";
  Printf.printf
    "algorithm (loop-erased random walks). Enter rows and columns, 1 to %d.\n"
    max_dimension

let check_dimension n =
  if n < 1 || n > max_dimension then
    Error (Printf.sprintf "Please enter a number from 1 to %d." max_dimension)
  else Ok n

let parse_dimension text =
  match int_of_string_opt (String.trim text) with
  | None -> Error "Please enter a whole number."
  | Some n -> check_dimension n

(* Re-prompt until the answer is valid. [read_line] raises End_of_file when
   input runs out; the caller handles it. *)
let rec prompt label =
  Printf.printf "%s: %!" label;
  match parse_dimension (read_line ()) with
  | Ok n -> n
  | Error msg ->
      print_endline msg;
      prompt label

let fail ?(code = 1) msg =
  prerr_endline ("maze: " ^ msg);
  exit code

(* A size given as a flag is checked against the same bound as a typed one;
   a missing size is asked for. *)
let dimension ~label ~flag = function
  | Some n -> (
      match check_dimension n with
      | Ok n -> n
      | Error _ ->
          fail ~code:2
            (Printf.sprintf "%s must be from 1 to %d, not %d." flag
               max_dimension n))
  | None -> (
      try prompt label
      with End_of_file ->
        print_newline ();
        fail "input ended before a size was entered.")

let cell_name g i =
  let r, c = Grid.coords g i in
  Printf.sprintf "(%d,%d)" r c

let print_event g event =
  let path p = String.concat " " (List.map (cell_name g) p) in
  match (event : Wilson.event) with
  | Root i -> Printf.printf "root    %s\n" (cell_name g i)
  | Start i -> Printf.printf "start   %s\n" (cell_name g i)
  | Step p -> Printf.printf "step    %s\n" (path p)
  | Loop (_, loop) -> Printf.printf "loop    %s\n" (path loop)
  | Erased p -> Printf.printf "erased  %s\n" (path p)
  | Joined p -> Printf.printf "joined  %s\n" (path p)

let write_file file contents =
  try Out_channel.with_open_text file (fun oc -> output_string oc contents)
  with Sys_error msg -> fail msg

(* Returns a tracer that writes frame NNN-kind.svg into [dir] per event. The
   cells already in the maze are remembered so each frame can shade them. *)
let svg_tracer dir =
  if not (Sys.file_exists dir) then Sys.mkdir dir 0o755;
  let count = ref 0 and filled = ref [] in
  fun g event ->
    let kind, path, loop =
      match (event : Wilson.event) with
      | Root i ->
          filled := [ i ];
          ("root", [], [])
      | Start i -> ("start", [ i ], [])
      | Step p -> ("step", p, [])
      | Loop (p, l) -> ("loop", p, l)
      | Erased p -> ("erased", p, [])
      | Joined p ->
          filled := p @ !filled;
          ("joined", p, [])
    in
    let caption = Printf.sprintf "event %d: %s" !count kind in
    let svg = Render_svg.frame ~filled:!filled ~path ~loop ~caption g in
    write_file
      (Filename.concat dir (Printf.sprintf "%03d-%s.svg" !count kind))
      svg;
    incr count

let combine_tracers cfg =
  let tracers =
    (if cfg.trace then [ print_event ] else [])
    @ match cfg.trace_svg with Some dir -> [ svg_tracer dir ] | None -> []
  in
  match tracers with
  | [] -> None
  | fs -> Some (fun g e -> List.iter (fun f -> f g e) fs)

let report_stats ~steps ~cells (before : Gc.stat) (after : Gc.stat) =
  Printf.eprintf "walk steps:        %d (%.2f per cell)\n" steps
    (float_of_int steps /. float_of_int cells);
  Printf.eprintf "minor collections: %d\n"
    (after.minor_collections - before.minor_collections);
  Printf.eprintf "major collections: %d\n"
    (after.major_collections - before.major_collections);
  Printf.eprintf "minor heap words:  %.0f allocated\n"
    (after.minor_words -. before.minor_words)

let generate cfg ~seed ~rows ~cols =
  let rng = Random.State.make [| seed |] in
  let steps = ref 0 in
  let on_step _ _ = incr steps in
  let before = Gc.quick_stat () in
  let g =
    Wilson.generate ~on_step ?trace:(combine_tracers cfg) rng ~rows ~cols
  in
  if cfg.stats then
    report_stats ~steps:!steps ~cells:(rows * cols) before (Gc.quick_stat ());
  g

let warn_if_wide cols =
  if cols > max_unwrapped_cols then
    Printf.eprintf
      "Note: %d columns print %d characters per line and may wrap on an \
       80-column terminal.\n\
       %!"
      cols
      ((2 * cols) + 1)

(* Without --seed, draw a seed from the system so the run can be repeated. *)
let choose_seed = function
  | Some s -> s
  | None -> Random.State.bits (Random.State.make_self_init ())

let () =
  let cfg = parse_args () in
  let interactive = cfg.rows = None || cfg.cols = None in
  if interactive then print_banner ();
  let rows = dimension ~label:"Rows" ~flag:"--rows" cfg.rows in
  let cols = dimension ~label:"Columns" ~flag:"--cols" cfg.cols in
  warn_if_wide cols;
  let seed = choose_seed cfg.seed in
  let g = generate cfg ~seed ~rows ~cols in
  if interactive then print_newline ();
  Render_text.to_string ~doors:cfg.doors g |> print_string;
  Option.iter
    (fun f -> write_file f (Render_svg.maze ~doors:cfg.doors g))
    cfg.svg;
  if interactive then
    Printf.printf "\nSeed %d (run with --seed %d to get this maze again)\n" seed
      seed
