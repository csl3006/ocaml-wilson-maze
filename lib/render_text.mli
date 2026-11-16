(*
 * render_text.mli
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     <Part 2 due date>
 *
 * Purpose:      Declare the text renderer that draws a maze with '#' walls
 *               and ' ' floors.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Text rendering of mazes with ['#'] walls and [' '] floors. *)

val lines : ?doors:bool -> Grid.t -> string list
(** [lines g] draws [g] as [2 * rows g + 1] strings of length [2 * cols g + 1].
    Cell [(r, c)] is the space at character position [(2r + 1, 2c + 1)]; an open
    wall east or south of it is the space at [(2r + 1, 2c + 2)] or
    [(2r + 2, 2c + 1)]. Every other position is ['#']. With [~doors:true] the
    border also gets an entrance at [(0, 1)] and an exit at
    [(2 * rows g, 2 * cols g - 1)]. [doors] defaults to [false]. *)

val to_string : ?doors:bool -> Grid.t -> string
(** [to_string g] is [lines g] joined, each line ending in a newline. *)
