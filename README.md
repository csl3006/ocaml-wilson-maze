# Wilson's Maze Generator in OCaml

**Language study:** [STUDY.md](STUDY.md)  
**PDF of the study:** [docs/study.pdf](docs/study.pdf)

[![ci](https://github.com/csl3006/ocaml-wilson-maze/actions/workflows/ci.yml/badge.svg)](https://github.com/csl3006/ocaml-wilson-maze/actions/workflows/ci.yml)

CSc 372 Project, Part 2 · University of Arizona · Fall 2026 · Claire Lynch

Part 2 is due November 16, 2026, at the beginning of class. Part 3 is due December 7, 2026, at the beginning of class. Part 1 information was already submitted to the TAs.

## What the program does

The program prints its purpose, asks for the number of rows and columns (each 1 to 100),
and prints a random maze drawn with `#` for walls and spaces for paths.
Every maze is a uniform spanning tree of the grid graph, built with Wilson's algorithm
(loop-erased random walks; D. B. Wilson, STOC 1996). Invalid input is rejected and asked for again;
end of input exits with a message.

## Part 3: Mini ML interpreter

Part 3 is Mini ML, an interpreter for a small ML-style language with Hindley-Milner type inference,
in [`lib_mini/`](lib_mini) and [`bin_mini/`](bin_mini). It infers and prints the type and value of each phrase,
and reports syntax, type and run-time errors without crashing. See the
[Part 3 section of the study](STUDY.md#part-3-creative-program).

```sh
dune exec mini -- examples/demo.txt   # replay the demo session
dune exec mini                        # interactive prompt; end each phrase with ;;
make mini && ./mini examples/demo.txt # one ocamlopt call, no dune needed
```

## Build and run

With dune (OCaml 5.x and dune 3.x):

```sh
dune build              # compile
dune test               # invariant tests (spanning tree, symmetry, rendering, determinism)
dune exec maze          # interactive run
```

Without dune, from the flat turnin bundle (one compiler call):

```sh
ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml render_text.mli render_text.ml   render_svg.mli render_svg.ml main.ml
./maze
```

`make native` does the same from the repository root.

Optional flags (a plain `maze` behaves exactly as the assignment specifies):

| Flag | Effect |
|:--|:--|
| `--rows N`, `--cols N` | Give the size on the command line and skip the prompt |
| `--seed N` | Reproducible maze; without it a seed is drawn and printed |
| `--doors` | Open an entrance (top left) and an exit (bottom right) |
| `--svg FILE` | Also draw the maze as SVG |
| `--trace` | Print every walk step, loop and erasure |
| `--trace-svg DIR` | Write one SVG frame per algorithm event |
| `--stats` | Report walk steps and garbage collector activity |

## Sample run

Input typed: `12x`, `0`, `8`, `8` (command: `maze --seed 2026`).

```text
Wilson's Maze Generator
Prints a random maze drawn with '#' for walls and spaces for paths.
Every maze is a uniform spanning tree of the grid, built with Wilson's
algorithm (loop-erased random walks). Enter rows and columns, 1 to 100.
Rows: Please enter a whole number.
Rows: Please enter a number from 1 to 100.
Rows: Columns: 
#################
# #             #
# ### ### ##### #
#     #     #   #
####### ####### #
#     # #     # #
# ### ### ### # #
# #     # #     #
####### ##### # #
#           # # #
# ####### # # ###
# #   #   # #   #
# ### ### ### ###
# #   #     #   #
# # # # # # ### #
#   # # # #     #
#################

Seed 2026 (run with --seed 2026 to get this maze again)
```

## Repository layout

```text
bin/main.ml            banner, prompts, input validation, flags (the only module doing I/O)
lib/grid.mli/.ml       abstract grid: flat cell indices, each wall stored once
lib/wilson.mli/.ml     Wilson's algorithm with explicit loop erasure
lib/render_text.*      (2R+1) x (2C+1) '#' / ' ' output
lib/render_svg.*       SVG output and algorithm trace frames
test/test_maze.ml      invariant tests (dune test)
test/uniformity.ml     chi-squared uniformity experiment on the 2 x 3 grid
test/cost.ml           random-walk step counts for sides 5 to 100
STUDY.md               public language study (sections (a) through (h))
docs/study.pdf         typeset PDF of the study
docs/figures/          uniformity and cost charts
site/                  Quarto sources used to draft the study (optional local render)
scripts/gen-samples.sh regenerates every figure in site/assets with fixed seeds
scripts/make-turnin.sh builds the flat turnin/ bundle and checks that it compiles
```

## Results in brief

- 7,200 mazes (all sizes 1 to 12 by 1 to 12, 50 seeds each) pass the spanning-tree, symmetry and rendering checks.
- Uniformity: 150,000 mazes on the 2 x 3 grid produce all 15 spanning trees with chi-squared 15.06 (14 df, 1% critical value 29.14).
  A randomized depth-first search maze scores 27,606 and never produces one of the trees.
- Cost: a 100 x 100 maze takes about 94,000 random-walk steps (9.4 per cell, mean of 20 seeds).

## Make targets

`make` (build), `make test`, `make run`, `make samples` (figures and data), `make site` (optional Quarto HTML + PDF),
`make turnin` (flat bundle; `DUE_DATE` defaults to November 16, 2026), `make native` (one ocamlopt call).

## Submission

The TAs do not install translators on lectura, and OCaml does not need to be present there.
The program is demonstrated later on a laptop, in a 15 to 20 minute demo scheduled with Part 3.

Hand in the individual source files (not a zip or tar). The submission `README` is a plain text file with no extension; it points to the public study at [STUDY.md](STUDY.md).

```sh
DUE_DATE="November 16, 2026" make turnin
scp turnin/README turnin/*.ml turnin/*.mli <netid>@lectura.cs.arizona.edu:~/csc372/project/
# on lectura:
cd ~/csc372/project
turnin cs372project README grid.mli grid.ml wilson.mli wilson.ml \
  render_text.mli render_text.ml render_svg.mli render_svg.ml main.ml
turnin -ls cs372project
```


## License

MIT, see [LICENSE](LICENSE).
