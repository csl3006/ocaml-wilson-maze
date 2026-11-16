(*
 * wilson.mli
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     <Part 2 due date>
 *
 * Purpose:      Declare the maze generator: a uniform spanning tree of the
 *               grid graph built with Wilson's algorithm.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Uniform random mazes with Wilson's algorithm.

    Wilson's algorithm builds a uniform spanning tree of a graph out of
    loop-erased random walks (D. B. Wilson, STOC 1996). One random cell starts
    the maze. Each later walk starts at a cell outside the maze and wanders
    until it reaches the maze. Whenever the walk revisits one of its own cells,
    the loop it just closed is erased. The surviving loop-free path is then
    carved into the maze. *)

(** One observable moment of the algorithm, for tracing and figures. Every path
    lists cells from the start of the current walk to its newest cell. *)
type event =
  | Root of int  (** The first cell is placed in the maze. *)
  | Start of int  (** A new walk begins at this cell, outside the maze. *)
  | Step of int list  (** The walk took one step; the path after it. *)
  | Loop of int list * int list
      (** [Loop (path, loop)]: the newest step closed a loop. [path] includes
          the repeated cell twice; [loop] is the part about to be erased, from
          the first visit of the repeated cell to its second visit. *)
  | Erased of int list  (** The loop is gone; the path after the erasure. *)
  | Joined of int list
      (** The walk reached the maze; this loop-free path was carved in. Its last
          cell is the attach point, which was already in the maze. *)

val generate :
  ?on_step:(int -> int -> unit) ->
  ?trace:(Grid.t -> event -> unit) ->
  Random.State.t ->
  rows:int ->
  cols:int ->
  Grid.t
(** [generate rng ~rows ~cols] returns a maze drawn uniformly at random from all
    spanning trees of the [rows] x [cols] grid graph. It uses only [rng] for
    randomness, so equal generator states give equal mazes.

    [on_step from to_] is called once per random-walk step; counting the calls
    measures the cost of the run. [trace g e] is called at every {!event} with
    the partially built maze [g]; it must not modify [g]. Building the path
    lists for [trace] costs time, so pass it only when the events are needed.

    @raise Invalid_argument if [rows < 1] or [cols < 1]. *)
