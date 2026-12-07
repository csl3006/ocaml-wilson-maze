(* Unit tests for the Part 3 Mini ML interpreter. Each case runs a list of
   phrases in one session and checks the reply to the last one. *)

let reply phrases =
  let _, last =
    List.fold_left
      (fun (s, _) text -> Toplevel.run s ~line:1 text)
      (Toplevel.initial, None) phrases
  in
  Option.value last ~default:"(no reply)"

let cases =
  [
    ([ "1 + 2 * 3;;" ], "- : int = 7");
    ([ "(1 - 2) - 3;;" ], "- : int = -4");
    ([ "let x = 5;;"; "x * x;;" ], "- : int = 25");
    ([ "fun x -> x;;" ], "- : 'a -> 'a = <fun>");
    ([ "let id x = x;;"; "(id 1, id true);;" ], "- : int * bool = (1, true)");
    ( [ "let rec map f l = match l with [] -> [] | x :: r -> f x :: map f r;;" ],
      "val map : ('a -> 'b) -> 'a list -> 'b list = <fun>" );
    ( [
        "let rec len l = match l with [] -> 0 | _ :: r -> 1 + len r;;";
        "len [1; 2; 3];;";
      ],
      "- : int = 3" );
    ([ "[1; 2] = [1; 2] && \"a\" < \"b\";;" ], "- : bool = true");
    ([ "match (1, [2]) with (a, [b]) -> a + b | _ -> 0;;" ], "- : int = 3");
    ( [ "let f x = let g y = (x, y) in g;;" ],
      "val f : 'a -> 'b -> 'a * 'b = <fun>" );
    ([ "(* only a comment *)" ], "(no reply)");
    ( [ "1 + true;;" ],
      "Type error: this expression has type bool but an expression was \
       expected of type int" );
    ( [ "fun x -> x x;;" ],
      "Type error: cannot build the infinite type 'a = 'a -> 'b" );
    ([ "y;;" ], "Type error: unbound variable y");
    ( [ "let x = ;;" ],
      "Syntax error at line 1, column 9: expected an expression, but found ';;'"
    );
    ( [ "\"abc;;" ],
      "Syntax error at line 1, column 1: this string is never closed" );
    ( [ "let rec x = 1;;" ],
      "Syntax error at line 1, column 9: let rec x must define a function, \
       such as let rec x x = ..." );
    ([ "1 / 0;;" ], "Runtime error: division by zero");
    ([ "match 1 with 2 -> 0;;" ], "Runtime error: no match case for the value 1");
    ([ "let x = 1 / 0;;"; "x;;" ], "Type error: unbound variable x");
  ]

let () =
  let failures =
    List.filter
      (fun (phrases, expected) ->
        let got = reply phrases in
        if got <> expected then (
          Printf.printf "FAIL %s\n  expected: %s\n  got:      %s\n"
            (String.concat " " phrases)
            expected got;
          true)
        else false)
      cases
  in
  Printf.printf "%d of %d Mini ML tests passed\n"
    (List.length cases - List.length failures)
    (List.length cases);
  if failures <> [] then exit 1
