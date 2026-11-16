(*
 * render_svg.mli
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     <Part 2 due date>
 *
 * Purpose:      Declare the SVG renderer used for the study's figures.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** SVG rendering of mazes and of single steps of Wilson's algorithm.

    Drawings use 20 units per cell, a 2-unit stroke and square line caps. Walls
    are black; the current walk is drawn in an accent color and a loop about to
    be erased in a second color. *)

val maze : ?doors:bool -> Grid.t -> string
(** [maze g] is a complete SVG document drawing one line per closed wall of [g],
    including the outer border. [doors] opens the same entrance and exit as
    {!Render_text.lines}; it defaults to [false]. *)

val frame :
  ?filled:int list ->
  ?path:int list ->
  ?loop:int list ->
  ?caption:string ->
  Grid.t ->
  string
(** [frame g] draws [g] like {!maze} and overlays the state of one step of the
    algorithm: cells in [filled] (the cells already in the maze) are shaded,
    [path] (the current walk) is a polyline through cell centers with a dot on
    its first cell, and [loop] is a second polyline on top of it. [caption] is
    written under the grid. All overlays default to empty. *)
