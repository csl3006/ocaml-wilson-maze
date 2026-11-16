(*
 * grid.mli
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     November 16, 2026
 *
 * Purpose:      Declare the abstract maze grid: a rectangle of cells and
 *               the open passages between neighboring cells.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

(** Rectangular maze grids.

    A grid has [rows * cols] cells. Cell [(r, c)] is identified by the flat
    index [r * cols + c]. Every wall between two neighboring cells is either
    closed (the initial state) or open (a passage). A maze is a grid whose open
    passages form a spanning tree of the cells. *)

type t
(** A mutable grid of cells and passages. The representation is hidden, so no
    caller can make the passage between [a] and [b] disagree with the passage
    between [b] and [a]. *)

val create : rows:int -> cols:int -> t
(** [create ~rows ~cols] returns a grid with every wall closed.
    @raise Invalid_argument if [rows < 1] or [cols < 1]. *)

val rows : t -> int
(** [rows g] is the number of rows of [g]. *)

val cols : t -> int
(** [cols g] is the number of columns of [g]. *)

val size : t -> int
(** [size g] is the number of cells of [g], [rows g * cols g]. *)

val index : t -> int -> int -> int
(** [index g r c] is the flat index [r * cols g + c] of cell [(r, c)].
    @raise Invalid_argument if [(r, c)] lies outside [g]. *)

val coords : t -> int -> int * int
(** [coords g i] is the [(row, col)] pair of cell [i]; the inverse of {!index}.
    @raise Invalid_argument if [i] is not a cell of [g]. *)

val neighbors : t -> int -> int list
(** [neighbors g i] lists the in-bounds cells north, east, south and west of
    cell [i], in that order. It is empty only for a 1 x 1 grid.
    @raise Invalid_argument if [i] is not a cell of [g]. *)

val adjacent : t -> int -> int -> bool
(** [adjacent g a b] is [true] when cells [a] and [b] share a wall. *)

val connect : t -> int -> int -> unit
(** [connect g a b] opens the wall between adjacent cells [a] and [b]. Opening
    an open wall has no effect.
    @raise Invalid_argument if [a] and [b] are not adjacent cells of [g]. *)

val is_open : t -> int -> int -> bool
(** [is_open g a b] is [true] when [a] and [b] are adjacent and the wall between
    them is open. It is [false] for any pair that is not adjacent, so the
    relation is symmetric for every pair of cells. *)

val passage_count : t -> int
(** [passage_count g] is the number of open walls in [g]. A maze on [n] cells
    has exactly [n - 1]. *)
