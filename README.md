# Wilson's Maze Generator in OCaml

**Language study (public site):** TODO(Claire): paste the Vercel URL here, for example `https://ocaml-study.vercel.app`
**PDF of the study:** TODO(Claire): `<study URL>/study.pdf`

[![ci](https://github.com/GITHUB-USER-TODO/ocaml-wilson-maze/actions/workflows/ci.yml/badge.svg)](https://github.com/GITHUB-USER-TODO/ocaml-wilson-maze/actions/workflows/ci.yml)

CSc 372 Project, Part 2 · University of Arizona · Fall 2026 · Claire Lynch

## Part 1 information

| Item | Value |
|:--|:--|
| Name | Claire Lynch |
| Language | OCaml 5.5 (developed and tested with 5.5.2) |
| Translator | TODO(Claire): the translator URL from Part 1 (for example https://ocaml.org/install or the compiler you named) |
| Why I chose OCaml | TODO(Claire): your reasons from Part 1 |

## What the program does

The program prints its purpose, asks for the number of rows and columns (each 1 to 100),
and prints a random maze drawn with `#` for walls and spaces for paths.
Every maze is a uniform spanning tree of the grid graph, built with Wilson's algorithm
(loop-erased random walks; D. B. Wilson, STOC 1996). Invalid input is rejected and asked for again;
end of input exits with a message.

## Build and run

With dune (OCaml 5.x and dune 3.x):

```sh
dune build              # compile
dune test               # invariant tests (spanning tree, symmetry, rendering, determinism)
dune exec maze          # interactive run
```

Without dune, from the flat turnin bundle (this is how it builds on lectura):

```sh
ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml render_text.mli render_text.ml \
  render_svg.mli render_svg.ml main.ml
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
site/                  Quarto language study (HTML + PDF)
scripts/gen-samples.sh regenerates every figure in site/assets with fixed seeds
scripts/make-turnin.sh builds the flat turnin/ bundle and checks that it compiles
```

## Results in brief

- 7,200 mazes (all sizes 1 to 12 by 1 to 12, 50 seeds each) pass the spanning-tree, symmetry and rendering checks.
- Uniformity: 150,000 mazes on the 2 x 3 grid produce all 15 spanning trees with chi-squared 15.06 (14 df, 1% critical value 29.14).
  A randomized depth-first search maze scores 27,606 and never produces one of the trees.
- Cost: a 100 x 100 maze takes about 94,000 random-walk steps (9.4 per cell, mean of 20 seeds).

## Make targets

`make` (build), `make test`, `make run`, `make samples` (figures and data), `make site` (Quarto HTML + PDF),
`make turnin` (flat bundle; set `DUE_DATE="..."` to fill the header field), `make native` (one ocamlopt call).

## Submission

```sh
DUE_DATE="<Part 2 due date>" make turnin    # creates turnin/ and test-compiles it
scp -r turnin <netid>@lectura.cs.arizona.edu:~/cs372-part2
# on lectura:
cd ~/cs372-part2 && ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml \
  render_text.mli render_text.ml render_svg.mli render_svg.ml main.ml && ./maze
turnin cs372project README.md grid.mli grid.ml wilson.mli wilson.ml render_text.mli \
  render_text.ml render_svg.mli render_svg.ml main.ml Makefile
```


## License

MIT, see [LICENSE](LICENSE).
