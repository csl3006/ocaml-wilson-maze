(*
 * render_svg.ml
 *
 * Assignment:   Project Part 2, Common Program (Wilson's Maze Generator)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     <Part 2 due date>
 *
 * Purpose:      Draw a maze, or one step of Wilson's algorithm, as an SVG
 *               document built with Printf.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml
 *                 render_text.mli render_text.ml render_svg.mli
 *                 render_svg.ml main.ml
 * Packages:     None
 * Bugs:         None known
 *)

let cell = 20
let margin = 10
let accent = "#1f6feb"
let loop_color = "#d1242f"

let center g i =
  let r, c = Grid.coords g i in
  (margin + (c * cell) + (cell / 2), margin + (r * cell) + (cell / 2))

let line (x1, y1) (x2, y2) =
  Printf.sprintf "<line x1=\"%d\" y1=\"%d\" x2=\"%d\" y2=\"%d\"/>" x1 y1 x2 y2

(* Corner [(r, c)] is the top-left corner of cell [(r, c)] in SVG units. *)
let corner r c = (margin + (c * cell), margin + (r * cell))

(* One segment per closed wall. Each cell owns its north and west walls; the
   last row and column add the south and east border. The doors are the
   north wall of cell (0, 0) and the south wall of the last cell. *)
let walls ~doors g =
  let rows = Grid.rows g and cols = Grid.cols g in
  let acc = Buffer.create 4096 in
  let add a b = Buffer.add_string acc (line a b) in
  for r = 0 to rows - 1 do
    for c = 0 to cols - 1 do
      let i = Grid.index g r c in
      let north_closed = r = 0 || not (Grid.is_open g i (i - cols)) in
      let west_closed = c = 0 || not (Grid.is_open g i (i - 1)) in
      if north_closed && not (doors && i = 0) then
        add (corner r c) (corner r (c + 1));
      if west_closed then add (corner r c) (corner (r + 1) c);
      if r = rows - 1 && not (doors && c = cols - 1) then
        add (corner (r + 1) c) (corner (r + 1) (c + 1));
      if c = cols - 1 then add (corner r (c + 1)) (corner (r + 1) (c + 1))
    done
  done;
  Buffer.contents acc

let polyline g color cells =
  match cells with
  | [] -> ""
  | _ ->
      let pts =
        List.map
          (fun i ->
            let x, y = center g i in
            Printf.sprintf "%d,%d" x y)
          cells
      in
      Printf.sprintf
        "<polyline points=\"%s\" fill=\"none\" stroke=\"%s\" \
         stroke-width=\"5\" stroke-linejoin=\"round\" stroke-linecap=\"round\" \
         opacity=\"0.85\"/>"
        (String.concat " " pts) color

(* A dot marks where the walk starts, so a one-cell walk is still visible. *)
let start_dot g = function
  | [] -> ""
  | first :: _ ->
      let x, y = center g first in
      Printf.sprintf "<circle cx=\"%d\" cy=\"%d\" r=\"5\" fill=\"%s\"/>" x y
        accent

let shade g cells =
  String.concat ""
    (List.map
       (fun i ->
         let r, c = Grid.coords g i in
         let x, y = corner r c in
         Printf.sprintf
           "<rect x=\"%d\" y=\"%d\" width=\"%d\" height=\"%d\" \
            fill=\"#e6e6e6\"/>"
           x y cell cell)
       cells)

(* [extra] is the height reserved under the grid for a caption. *)
let document g ~extra body =
  let w = (2 * margin) + (Grid.cols g * cell)
  and h = (2 * margin) + (Grid.rows g * cell) + extra in
  Printf.sprintf
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 %d %d\" \
     width=\"%d\" height=\"%d\">\n\
     <rect width=\"100%%\" height=\"100%%\" fill=\"white\"/>\n\
     %s\n\
     </svg>\n"
    w h w h body

let wall_group ~doors g =
  Printf.sprintf
    "<g stroke=\"black\" stroke-width=\"2\" stroke-linecap=\"square\">%s</g>"
    (walls ~doors g)

let maze ?(doors = false) g = document g ~extra:0 (wall_group ~doors g)

let frame ?(filled = []) ?(path = []) ?(loop = []) ?caption g =
  let text =
    match caption with
    | None -> ""
    | Some s ->
        let y = (2 * margin) + (Grid.rows g * cell) + 4 in
        Printf.sprintf
          "<text x=\"%d\" y=\"%d\" font-family=\"sans-serif\" \
           font-size=\"12\">%s</text>"
          margin y s
  in
  let extra = if caption = None then 0 else 16 in
  document g ~extra
    (String.concat "\n"
       [
         shade g filled;
         wall_group ~doors:false g;
         polyline g accent path;
         start_dot g path;
         polyline g loop_color loop;
         text;
       ])
