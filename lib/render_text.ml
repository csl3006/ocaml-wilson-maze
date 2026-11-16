(*
 * render_text.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     November 16, 2026
 *
 * Purpose:      Draw a maze as a (2R+1) x (2C+1) grid of '#' and ' '
 *               characters.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

let lines ?(doors = false) g =
  let rows = Grid.rows g and cols = Grid.cols g in
  let height = (2 * rows) + 1 and width = (2 * cols) + 1 in
  let canvas = Array.init height (fun _ -> Bytes.make width '#') in
  let clear (y, x) = Bytes.set canvas.(y) x ' ' in
  for r = 0 to rows - 1 do
    for c = 0 to cols - 1 do
      let i = Grid.index g r c in
      (* Cell (r, c) sits at odd coordinates; its walls sit between them. *)
      clear ((2 * r) + 1, (2 * c) + 1);
      if c + 1 < cols && Grid.is_open g i (i + 1) then
        clear ((2 * r) + 1, (2 * c) + 2);
      if r + 1 < rows && Grid.is_open g i (i + cols) then
        clear ((2 * r) + 2, (2 * c) + 1)
    done
  done;
  if doors then begin
    clear (0, 1);
    clear (height - 1, width - 2)
  end;
  Array.to_list (Array.map Bytes.to_string canvas)

let to_string ?doors g =
  String.concat "" (List.map (fun l -> l ^ "\n") (lines ?doors g))
