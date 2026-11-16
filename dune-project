(lang dune 3.0)

(name ocaml-wilson-maze)

(generate_opam_files true)

(authors "Claire Lynch")

(maintainers "Claire Lynch <clairelynch@arizona.edu>")

(license MIT)

(package
 (name ocaml-wilson-maze)
 (allow_empty)
 (synopsis "Uniform random mazes with Wilson's algorithm")
 (description
  "CSc 372 Project Part 2: prints a random '#' maze built with loop-erased random walks.")
 (depends
  (ocaml
   (>= 5.0))
  dune))
