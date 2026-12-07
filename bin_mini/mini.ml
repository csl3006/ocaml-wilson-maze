(*
 * mini.ml
 *
 * Assignment:   Project Part 3, Creative Program (Mini ML Interpreter)
 * Author:       Claire Lynch (clairelynch@arizona.edu)
 * Course:       CSc 372 (Comparative Programming Languages), Fall 2026
 * Instructor:   Lester I. McCann
 * TAs:          Muhammad Bilal, Hansen Pranata, Claire Srodawa
 * Due Date:     December 7, 2026
 *
 * Purpose:      Command-line driver: read phrases from a file or from the
 *               keyboard and print each name, type and value.
 *
 * Language:     OCaml 5.5 (tested with 5.5.2), standard library only
 * Build:        ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml
 *                 parser.mli parser.ml types.mli types.ml infer.mli
 *                 infer.ml eval.mli eval.ml toplevel.mli toplevel.ml
 *                 mini.ml
 * Packages:     None
 * Bugs:         None known
 *)

(* Command-line driver. With a file argument it echoes each phrase and
   prints its result, like a recorded toplevel session. With no argument
   it reads phrases from standard input with "# " prompts. A phrase ends
   at a line whose last non-blank characters are ";;". *)

let ends_phrase line =
  let t = String.trim line in
  let n = String.length t in
  n >= 2 && String.sub t (n - 2) 2 = ";;"

let is_blank text = String.trim text = ""

(* In file mode, comment lines before a phrase are printed as plain
   headings instead of being echoed as part of the phrase. *)
let rec drop_comments = function
  | l :: rest
    when is_blank l
         || String.starts_with ~prefix:"(*" (String.trim l)
            && String.ends_with ~suffix:"*)" (String.trim l) ->
      if not (is_blank l) then print_endline (String.trim l);
      drop_comments rest
  | lines -> lines

(* Run one phrase and print its echo (file mode) and its reply. *)
let flush session ~echo ~start lines =
  let text = String.concat "\n" (List.rev lines) in
  if is_blank text then session
  else (
    if echo then
      List.iteri
        (fun i l -> print_endline ((if i = 0 then "# " else "  ") ^ l))
        (drop_comments (List.rev lines));
    let session, reply = Toplevel.run session ~line:start text in
    Option.iter print_endline reply;
    if echo && Option.is_some reply then print_newline ();
    session)

(* Read [ic] line by line. [lines] holds the current phrase in reverse
   order and [start] is the number of its first line. *)
let rec loop ic ~echo ~prompt session lines start lineno =
  if prompt then (
    print_string (if lines = [] then "# " else "  ");
    flush_all ());
  match In_channel.input_line ic with
  | None ->
      ignore (flush session ~echo ~start lines);
      if prompt then print_newline ()
  | Some line ->
      let start = if lines = [] then lineno else start in
      let lines = if lines = [] && is_blank line then [] else line :: lines in
      if ends_phrase line then
        let session = flush session ~echo ~start lines in
        loop ic ~echo ~prompt session [] (lineno + 1) (lineno + 1)
      else loop ic ~echo ~prompt session lines start (lineno + 1)

let () =
  match Sys.argv with
  | [| _ |] ->
      print_endline "Mini ML: a small ML with type inference. End input with ;;";
      loop stdin ~echo:false ~prompt:true Toplevel.initial [] 1 1
  | [| _; path |] -> (
      match
        In_channel.with_open_text path (fun ic ->
            loop ic ~echo:true ~prompt:false Toplevel.initial [] 1 1)
      with
      | () -> ()
      | exception Sys_error msg ->
          prerr_endline ("mini: cannot read " ^ msg);
          exit 1)
  | _ ->
      prerr_endline "usage: mini [file]";
      exit 2
