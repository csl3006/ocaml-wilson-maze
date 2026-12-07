# OCaml: History, Design, and Semantics

**CSc 372 Project, Part 2: Language Study**  
Claire Lynch · University of Arizona · Fall 2026  
November 16, 2026

A study of OCaml 5.5 against the eight topics of the CSc 372 project: history, paradigm, typing, control, semantics, desirable characteristics, data abstractions, and syntax. Each claim is grounded in an implementation of Wilson's maze algorithm (Wilson, 1996) and in the figures and measurements that program produces.

A typeset PDF of the eight language-study sections is also available: [docs/study.pdf](docs/study.pdf).

This document answers the eight questions of the CSc 372 project, numbered 1 to 8 to match items (a) to (h) of the specification. Code locations are file and line links into this repository. The [Maze Program](#the-maze-program) section describes the Common Program itself.

![A 20 × 30 maze produced by the program with seed 372 (`maze --rows 20 --cols 30 --seed 372 --svg site/assets/hero.svg`).](site/assets/hero.svg)

## Contents

- [The Maze Program](#the-maze-program)
  - [Problem](#problem)
  - [Data model](#data-model)
  - [Algorithm](#algorithm)
  - [Output](#output)
  - [Correctness](#correctness)
  - [Uniformity experiment](#uniformity-experiment)
  - [Cost](#cost)
  - [Build and run](#build-and-run)
- [1. (a) History and current status](#1-a-history-and-current-status)
- [2. (b) Paradigm](#2-b-paradigm)
- [3. (c) Typing](#3-c-typing)
- [4. (d) Control](#4-d-control)
- [5. (e) Semantics](#5-e-semantics)
- [6. (f) Desirable characteristics](#6-f-desirable-characteristics)
- [7. (g) Data abstractions](#7-g-data-abstractions)
- [8. (h) Syntax](#8-h-syntax)
- [Part 3: Creative Program](#part-3-creative-program)
  - [Modules](#modules)
  - [Build and run](#build-and-run-1)
- [References](#references)

## The Maze Program

### Problem

The program prints its purpose, asks for a number of rows $R$ and columns $C$ (each 1 to 100), and prints a random maze of `#` walls and spaces.
A maze here is a *spanning tree* of the $R \times C$ grid graph: cells are vertices, open walls are edges, and every pair of cells is joined by exactly one path.
Wilson's algorithm picks which $RC - 1$ walls to open so that every spanning tree is equally likely (Wilson, 1996).

### Data model

Cell $(r, c)$ with $0 \le r < R$ and $0 \le c < C$ is the integer $i = rC + c$.
Passages are two `bool array`s of length $RC$: `east.(i)` is the wall between $i$ and $i+1$, and `south.(i)` is the wall between $i$ and $i+C$.
Each wall is stored once, so the passage from $a$ to $b$ cannot disagree with the passage from $b$ to $a$.
The record holding these arrays is the abstract type `Grid.t`; only [`lib/grid.ml`](lib/grid.ml) can see its fields.

```ocaml
(* lib/grid.ml, line 33 *)
type t = { rows : int; cols : int; east : bool array; south : bool array }
```

The module diagram below shows how the modules depend on each other.
[`bin/main.ml`](bin/main.ml) is the only module that reads input or prints.

```mermaid
flowchart LR
  main["bin/main.ml"] --> Wilson
  main --> Render_text
  main --> Render_svg
  Wilson --> Grid
  Render_text --> Grid
  Render_svg --> Grid
```

*Module architecture. Arrows point from a module to the modules it uses.*

### Algorithm

One random cell starts the maze.
The cells are then visited in a shuffled order, and every cell not yet in the maze starts a random walk.
The walk moves to a uniformly random neighbor at each step.
When it steps onto a cell it already visited, the loop it just closed is erased.
When it reaches a cell in the maze, the remaining loop-free path is carved in.

```text
in_maze[random cell] := true
for start in shuffle(all cells):
    if in_maze[start]: continue
    walk := [start]; pos[start] := 0; cur := start
    while not in_maze[cur]:
        nxt := uniform random neighbor of cur
        if pos[nxt] >= 0:                      -- the walk hit itself: erase the loop
            while top(walk) != nxt: pos[pop(walk)] := -1
        else:
            pos[nxt] := length(walk); push(walk, nxt)
        cur := nxt
    connect consecutive cells of walk; mark them in_maze; reset pos
```

The array `pos` stores each cell's index in the current walk, or $-1$.
It finds a revisit in $O(1)$, and each erased cell was pushed once, so erasure costs amortized $O(1)$ per step.
The OCaml version writes both inner loops as tail-recursive functions:

```ocaml
(* lib/wilson.ml, lines 76 to 113 (comments trimmed) *)
let rec erase_loop st nxt len =
  let top = st.walk.(len - 1) in
  if top = nxt then len
  else begin
    st.pos.(top) <- -1;
    erase_loop st nxt (len - 1)
  end

let rec walk_from st len =
  let cur = st.walk.(len - 1) in
  if st.in_maze.(cur) then len
  else begin
    let nxt = random_neighbor st cur in
    st.on_step cur nxt;
    if st.pos.(nxt) >= 0 then begin
      ... (* report the loop to the tracer *)
      let len = erase_loop st nxt len in
      walk_from st len
    end
    else begin
      push st nxt len;
      walk_from st (len + 1)
    end
  end
```

The six panels below replay one run on a $5 \times 5$ grid.
The root is cell $(4, 0)$ and the first walk starts at $(1, 2)$.
At event 119 the walk returns to its own start after 12 steps, so the whole loop is erased and the walk restarts from $(1, 2)$.
Figures produced by `maze --rows 5 --cols 5 --seed 372 --trace-svg DIR`. Blue is the current walk, red is a loop about to be erased, and gray cells are already in the maze.

| Event 1: the first walk starts at (1, 2); the root (4, 0) is shaded. | Event 118: a 12-step walk, drawn in blue. | Event 119: the next step reaches (1, 2) again, closing the red loop. |
|:--:|:--:|:--:|
| ![Event 1](site/assets/trace/panel-1.svg) | ![Event 118](site/assets/trace/panel-2.svg) | ![Event 119](site/assets/trace/panel-3.svg) |

| Event 120: the loop is erased and only the start remains. | Event 195: the first loop-free path joins the maze. | Event 269: the last path joins and the maze is complete. |
|:--:|:--:|:--:|
| ![Event 120](site/assets/trace/panel-4.svg) | ![Event 195](site/assets/trace/panel-5.svg) | ![Event 269](site/assets/trace/panel-6.svg) |

Wilson's paper uses a shorter variant: each cell remembers only the direction in which the walk last left it, and following those pointers from the start traces the loop-erased path (Wilson, 1996).
Overwriting a pointer erases a loop implicitly.
That version produces the same distribution with less code.
This program keeps the explicit stack because each `Loop` and `Erased` event then corresponds to one panel of the figure above.

### Output

The text renderer draws a $(2R+1) \times (2C+1)$ character grid.
Cell $(r, c)$ is the space at character position $(2r+1, 2c+1)$, an open east wall is the space at $(2r+1, 2c+2)$, and an open south wall is the space at $(2r+2, 2c+1)$.
The $5 \times 5$ maze from the same seed as the walk panels (`maze --rows 5 --cols 5 --seed 372`):

```text
###########
#       # #
# ##### # #
# # # #   #
# # # # ###
# #       #
####### ###
#         #
##### ### #
#       # #
###########
```

A sample interactive run, with the invalid inputs `12x` and `0` rejected before the size 8 by 8 is accepted (command: `maze --seed 2026`):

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

### Correctness

A maze is correct exactly when its passages form a spanning tree: $RC - 1$ open walls and every cell reachable from cell 0.
A connected graph with $n$ vertices and $n - 1$ edges has no cycles, so the two checks together prove the tree property.
`dune test` runs [`test/test_maze.ml`](test/test_maze.ml), which uses only the standard library's `assert`:

| Test | Check | Sizes and seeds |
|:--|:--|:--|
| Edge count | `Grid.passage_count g = R*C - 1` | all $R, C$ in 1 to 12, seeds 1 to 50 (7,200 mazes) |
| Connectivity | breadth-first search from cell 0 reaches all $RC$ cells | same |
| Symmetry | `is_open g a b = is_open g b a` for all adjacent pairs | same |
| Render shape | $2R+1$ lines of $2C+1$ characters, border all `#` | same |
| Render count | spaces $= RC$ cells $+ (RC - 1)$ passages | same |
| Render positions | every passage appears at its character position | same |
| Determinism | equal seeds give byte-identical output | 20 seeds, plus two runs of the real executable |
| Edge cases | $1 \times 1$, $1 \times N$ and $N \times 1$ run and render | $N$ in 1 to 20 |
| Tracing | the tracer does not change the maze; carved paths are loop-free | $9 \times 11$, seed 99 |
| Interactive flow | prompts, rejections and output match a recorded transcript | seed 372 |

### Uniformity experiment

Wilson's theorem says every spanning tree $T$ of the grid graph $G$ appears with the same probability:

$$
\Pr[\text{output} = T] = \frac{1}{\tau(G)}, \qquad \tau(G) = \text{number of spanning trees of } G.
$$

The $2 \times 3$ grid has 7 interior walls and $\tau = 15$ spanning trees; [`test/uniformity.ml`](test/uniformity.ml) confirms the count by checking all $2^7 = 128$ wall subsets.
It then generates $N = 150{,}000$ mazes with seeds 1 to 150,000, encodes each as a 7-bit mask of open walls, and counts each mask.
With expected count $E = N/15 = 10{,}000$, Pearson's statistic is

$$
\chi^2 = \sum_{k=1}^{15} \frac{(O_k - E)^2}{E}.
$$

Wilson's algorithm produced all 15 trees and $\chi^2 = 15.06$.
With 14 degrees of freedom the 1% critical value is 29.14 and the p-value is 0.37, so the test finds no departure from uniformity.
Every count is within 2.3% of 10,000; 13 of the 15 lie inside $\pm 2$ standard errors ($\pm 1.93\%$), close to the 95% expected by chance.

A randomized depth-first search maze, the usual alternative, fails the same test with $\chi^2 = 27{,}606$.
It never produces tree 2 (mask 47), the "H" shape whose two unused walls each join cells in different branches.
A depth-first search tree cannot leave such a cross edge unused, because in an undirected graph every non-tree edge of a depth-first search tree joins a vertex to one of its ancestors (Cormen, Leiserson, Rivest, and Stein, 2022).

![Deviation of each tree's count from the expected 10,000 among 150,000 mazes (seeds 1 to 150,000). Wilson: chi-squared 15.06, uniform. Randomized DFS: chi-squared 27,606, never produces tree 2. The gray band is plus or minus 2 standard errors (1.93%). Source data: `test/uniformity.ml`.](docs/figures/uniformity.svg)

| Tree | Mask | Wilson count | Wilson deviation | DFS count | DFS deviation |
|---:|---:|---:|---:|---:|---:|
| 1 | 31 | 10003 | +0.03% | 12672 | +26.72% |
| 2 | 47 | 10209 | +2.09% | 0 | −100.00% |
| 3 | 59 | 10032 | +0.32% | 6084 | −39.16% |
| 4 | 62 | 10015 | +0.15% | 6200 | −38.00% |
| 5 | 79 | 10082 | +0.82% | 12437 | +24.37% |
| 6 | 87 | 9919 | −0.81% | 14679 | +46.79% |
| 7 | 91 | 9910 | −0.90% | 14586 | +45.86% |
| 8 | 93 | 9777 | −2.23% | 14458 | +44.58% |
| 9 | 94 | 9904 | −0.96% | 14682 | +46.82% |
| 10 | 103 | 10060 | +0.60% | 6172 | −38.28% |
| 11 | 109 | 9961 | −0.39% | 6155 | −38.45% |
| 12 | 115 | 10070 | +0.70% | 8277 | −17.23% |
| 13 | 118 | 10055 | +0.55% | 12553 | +25.53% |
| 14 | 121 | 10080 | +0.80% | 12646 | +26.46% |
| 15 | 124 | 9923 | −0.77% | 8399 | −16.01% |

*Observed counts for every spanning tree of the $2 \times 3$ grid, 150,000 mazes per generator.*

### Cost

The cost of Wilson's algorithm is its number of random-walk steps.
Wilson proved that the expected number of steps equals the mean commute time of the random walk between the root and a vertex drawn from the walk's stationary distribution (Wilson, 1996).
Commute time equals $2m$ times the effective resistance between the two vertices, and a two-dimensional mesh has resistance $\Theta(\log n)$ (Chandra, Raghavan, Ruzzo, Smolensky, and Tiwari, 1996).
With $m \approx 2n$ edges, steps per cell should therefore grow like $\ln n$.

[`test/cost.ml`](test/cost.ml) counts steps through the `on_step` hook for square mazes of side 5 to 100, 20 seeds each.
The figure below plots the mean.
A $100 \times 100$ maze took 94,195 steps on average, or 9.42 steps per cell.
From 400 cells up, steps per cell stay between 0.77 and 1.02 times $\ln n$.
The curve is noisy because single runs vary widely: 20 seeds per size leave a large spread in each mean.

![Random-walk steps per cell grow like ln n (dashed). Mean of 20 seeds per size, sides 5 to 100; 9.42 steps per cell at 10,000 cells. Source data: `test/cost.ml`.](docs/figures/cost.svg)

| Side | Cells $n$ | Mean steps | Steps per cell | $\ln n$ | Ratio to $\ln n$ |
|---:|---:|---:|---:|---:|---:|
| 5 | 25 | 104 | 4.16 | 3.22 | 1.29 |
| 10 | 100 | 420 | 4.20 | 4.61 | 0.91 |
| 15 | 225 | 1212 | 5.39 | 5.42 | 0.99 |
| 20 | 400 | 2139 | 5.35 | 5.99 | 0.89 |
| 25 | 625 | 3850 | 6.16 | 6.44 | 0.96 |
| 30 | 900 | 4710 | 5.23 | 6.80 | 0.77 |
| 35 | 1225 | 7658 | 6.25 | 7.11 | 0.88 |
| 40 | 1600 | 9960 | 6.22 | 7.38 | 0.84 |
| 45 | 2025 | 12418 | 6.13 | 7.61 | 0.81 |
| 50 | 2500 | 19975 | 7.99 | 7.82 | 1.02 |
| 55 | 3025 | 19569 | 6.47 | 8.01 | 0.81 |
| 60 | 3600 | 25565 | 7.10 | 8.19 | 0.87 |
| 65 | 4225 | 32782 | 7.76 | 8.35 | 0.93 |
| 70 | 4900 | 34182 | 6.98 | 8.50 | 0.82 |
| 75 | 5625 | 40286 | 7.16 | 8.63 | 0.83 |
| 80 | 6400 | 55070 | 8.60 | 8.76 | 0.98 |
| 85 | 7225 | 55529 | 7.69 | 8.89 | 0.86 |
| 90 | 8100 | 71857 | 8.87 | 9.00 | 0.99 |
| 95 | 9025 | 74848 | 8.29 | 9.11 | 0.91 |
| 100 | 10000 | 94194 | 9.42 | 9.21 | 1.02 |

*Mean random-walk steps per maze size, 20 seeds each.*

Memory is $O(RC)$: the two wall arrays plus `in_maze`, `pos` and `walk`, each of length $RC$.

### Build and run

```sh
dune build                       # compile lib/, bin/ and test/
dune test                        # run the invariant tests
dune exec maze                   # interactive run
dune exec maze -- --rows 20 --cols 30 --seed 372 --svg maze.svg
dune exec maze -- --rows 5 --cols 5 --seed 372 --trace
```

Every option is optional, so a plain `maze` behaves exactly as the assignment specifies.

| Flag | Effect |
|:--|:--|
| `--rows N`, `--cols N` | Give the size on the command line (1 to 100) and skip the prompt |
| `--seed N` | Reproducible maze; without it the program draws a seed and prints it |
| `--doors` | Open an entrance at the top left and an exit at the bottom right |
| `--svg FILE` | Also draw the maze as SVG |
| `--trace` | Print every walk step, loop and erasure |
| `--trace-svg DIR` | Write one SVG frame per algorithm event |
| `--stats` | Report walk steps and garbage collector activity |

The flat bundle in `turnin/` builds with one compiler call and no build tool. The TAs do not install translators on lectura; OCaml does not need to be present there. The program is demonstrated later on a laptop, in a 15 to 20 minute demo scheduled with Part 3.

```sh
ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml render_text.mli render_text.ml \
  render_svg.mli render_svg.ml main.ml
```


## 1. (a) History and current status

OCaml descends from ML, the "meta language" of the LCF theorem prover built by Robin Milner's group at Edinburgh in the 1970s (Gordon, Milner, and Wadsworth, 1979).
ML let users write proof tactics as programs, and its type system guaranteed that only valid theorems could be constructed.
Milner's 1978 paper gave ML its polymorphic type inference (Milner, 1978).

The French line began at INRIA.
Caml, short for Categorical Abstract Machine Language, was implemented between 1984 and 1987 by Guy Cousineau, Pierre-Louis Curien and Ascánder Suárez and distributed from 1987 (OCaml.org, n.d.-a).
In 1990 and 1991 Xavier Leroy wrote Caml Light, a bytecode interpreter in C, with a garbage collector by Damien Doligez.
In 1995 Leroy released Caml Special Light, which added an optimizing native-code compiler and a module system in the spirit of Standard ML (OCaml.org, n.d.-a; Leroy, 1994).
In 1996 Didier Rémy and Jérôme Vouillon added a statically typed object system, and the language became Objective Caml (Rémy and Vouillon, 1998).
In 2000 Jacques Garrigue added labeled and optional arguments and polymorphic variants (OCaml.org, n.d.-a).
The official name became OCaml in 2011 (OCaml.org, n.d.-a), and release 4.00 in 2012 used it throughout (OCaml.org, n.d.-c).

| Year | Release or event | Main change |
|:--|:--|:--|
| 1970s | Edinburgh LCF | ML created as the LCF meta language (Gordon, Milner, and Wadsworth, 1979) |
| 1987 | Caml | First public Caml implementation (OCaml.org, n.d.-a) |
| 1990 | Caml Light | Bytecode interpreter in C, Doligez's GC |
| 1995 | Caml Special Light | Native-code compiler, module system |
| 1996 | Objective Caml | Objects and classes (Rémy and Vouillon, 1998) |
| 2000 | Objective Caml 3.x | Labels, optional arguments, polymorphic variants |
| 2010 | 3.12 | First-class modules (OCaml.org, n.d.-c) |
| 2012 | 4.00 | GADTs; the name OCaml used everywhere |
| 2014 | 4.02 | Attributes and extension points for ppx rewriters |
| 2017 | 4.06 | Strings immutable by default |
| 2022 | 4.14 | Last 4.x line, still receiving security fixes in 2026 |
| 2022 | 5.0 | Multicore domains and effect handlers (Sivaramakrishnan et al., 2020, 2021) |
| 2024 | 5.2 | GC compaction restored |
| 2026 | 5.5 | Module-dependent functions, polymorphic parameters (OCaml Development Team, 2026a) |

*OCaml timeline. Release years from the official release notes (OCaml.org, n.d.-c) unless cited otherwise.*

**Current status.** OCaml 5.5.0 was released on June 19, 2026 (OCaml Development Team, 2026a).
Its headline features are module-dependent functions, polymorphic functions as function arguments, a relocatable compiler, generalized local definitions, external types and garbage collector improvements (OCaml.org, n.d.-c).
The newest patch is 5.5.2, released October 23, 2026, with bug and security fixes (OCaml.org, n.d.-c).
This study and the maze program use 5.5.2.

**Where to get it.** The official install page directs users to opam, OCaml's package manager, which installs the compiler and libraries into isolated "switches" (OCaml.org, n.d.-d).
The commands used for this project on Linux were:

```sh
opam init -y                                # create ~/.opam
opam switch create 5.5.2                    # build the 5.5.2 compiler
eval $(opam env --switch=5.5.2)
opam install dune ocamlformat               # build tool and formatter
```

**Interesting facts.** The Rocq Prover, called Coq until its 9.0 release in March 2025, is written in OCaml (The Rocq Team, n.d., 2025).
The first Rust compiler was written in OCaml before Rust became self-hosting (The Rust Project, n.d.).
Jane Street runs its trading systems on OCaml (Minsky, 2011).
Meta's Infer static analyzer is written in OCaml (Meta Platforms, n.d.).
Meta's Flow type checker was also written in OCaml until June 2026, when it shipped a line-by-line port to Rust (Zhou, 2026).
That port is a reminder that a language's status includes the projects that leave it.

> **Evidence from the maze program.**
> The project pins its compiler in [`.ocaml-version`](.ocaml-version) (5.5.2), and every source header names "OCaml 5.5 (tested with 5.5.2)".
> The generator relies on two pieces of the history above.
> It uses the module system from Caml Special Light to hide `Grid.t` ([`lib/grid.mli`, line 34](lib/grid.mli#L34)).
> It uses OCaml 5's domain-local random number generator design by passing an explicit `Random.State.t` ([`lib/wilson.mli`, lines 51–54](lib/wilson.mli#L51-L54)) (OCaml Development Team, 2026b).

## 2. (b) Paradigm

OCaml is multi-paradigm and functional first.
Functions are values, bindings are immutable by default, every construct is an expression, and recursion is the primary way to repeat (Leroy et al., 2026).
Imperative features are first-class too: `ref` cells, mutable arrays and record fields, `for` and `while` loops, and sequencing with `;`.
An object system with classes and structurally typed objects is the "O" in OCaml (Rémy and Vouillon, 1998).
The standard library is organized as modules and functors rather than classes, and the maze program follows that style.

**Functional evidence.** Higher-order functions do the iteration.
`Wilson.generate` starts every walk with `Array.iter (start_walk st) (shuffled_cells rng n)` ([`lib/wilson.ml`, line 153](lib/wilson.ml#L153)), a partial application passed to a library iterator.
`Grid.passage_count` counts open walls with `Array.fold_left` ([`lib/grid.ml`, line 90](lib/grid.ml#L90)).
The renderers are pure from the caller's view: `Render_text.lines` takes a grid and returns a fresh `string list`.

**Imperative evidence.** The core of Wilson's algorithm mutates arrays in place.
`walk`, `pos` and `in_maze` are `int array` and `bool array` values updated with `<-` ([`lib/wilson.ml`, lines 76 to 124](lib/wilson.ml#L76-L124)).
`Render_text.lines` writes characters into `Bytes` buffers with `Bytes.set` ([`lib/render_text.ml`, line 31](lib/render_text.ml#L31)).
The command-line parser in [`bin/main.ml`](bin/main.ml) uses `ref` cells because the standard `Arg` module is designed around them ([lines 55 to 57](bin/main.ml#L55-L57)).

**Object-oriented evidence.** OCaml supports classes with inheritance and objects whose types are inferred from the methods they have (Rémy and Vouillon, 1998).
The maze program defines no classes.
An abstract type behind a module signature gives the same encapsulation for `Grid.t`, with less syntax and no dynamic dispatch.

**Why each style where it is.** Wilson's algorithm performs tens of thousands of random steps for a large maze, and each step reads and writes `pos` and `walk`.
Mutable arrays give $O(1)$ updates with no allocation, so the imperative core is the efficient choice.
The loops around those updates are still written as tail-recursive functions, so no loop variable is ever reassigned.
Rendering and testing have no such pressure, so they stay functional, which makes them easy to test: [`test/test_maze.ml`](test/test_maze.ml) checks the renderer's output with plain equality.

> **Evidence from the maze program.**
> [`lib/wilson.ml`](lib/wilson.ml#L92-L113) lines 92 to 113 combine both paradigms in one function: `walk_from` is tail-recursive and immutable in its own variables (`cur`, `nxt`, `len`) while it mutates the shared arrays in `st`.
> [`bin/main.ml`](bin/main.ml#L187) line 187 builds a closure that runs a list of tracers: `Some (fun g e -> List.iter (fun f -> f g e) fs)`.

## 3. (c) Typing

OCaml is statically and strongly typed.
Every expression has one type, checked at compile time, and the language performs no implicit conversions (Leroy et al., 2026).
Integer and floating-point arithmetic use different operators, so `1 + 2.0` is rejected.
This is the compiler's response, captured by the project's sample script:

```text
File "mixed.ml", line 1, characters 12-15:
1 | let x = 1 + 2.0
                ^^^
Error: The constant 2.0 has type float but an expression was expected of type
         int
```

**Declarations are optional.** OCaml uses Hindley-Milner type inference: the compiler computes the most general type of every expression from how it is used (Hindley, 1969; Milner, 1978; Damas and Milner, 1982).
"Most general" means the type cannot be made more polymorphic without becoming wrong.
Let-bound definitions are generalized, so a function such as `List.length` works on lists of any element type.
Compiling `lib/wilson.ml` with no interface file (`ocamlopt -i`) prints the types the compiler inferred, with no annotation in the source:

```ocaml
val erase_loop : state -> int -> int -> int
val walk_from : state -> int -> int
val generate :
  ?on_step:(int -> int -> unit) ->
  ?trace:(Grid.t -> event -> unit) ->
  Random.State.t -> rows:int -> cols:int -> Grid.t
```

The interface file [`lib/wilson.mli`](lib/wilson.mli) then declares only `event` and `generate`.
Declarations are a choice made for documentation and information hiding, not a requirement of the compiler.

**New types.** Programmers can define records, variants (algebraic data types), polymorphic variants, generalized algebraic data types (GADTs), abstract types through signatures, object types and type abbreviations (Leroy et al., 2026).
The maze program uses four of these.
`Grid.t` is a record ([`lib/grid.ml`, line 33](lib/grid.ml#L33)) exported as an abstract type.
`Wilson.event` is a variant with six constructors ([`lib/wilson.mli`, line 38](lib/wilson.mli#L38)).
`Grid.wall` returns the polymorphic variants `` `East `` and `` `South `` without declaring a type for them ([`lib/grid.ml`, lines 68 to 73](lib/grid.ml#L68-L73)).
[`bin/main.ml`](bin/main.ml#L38) defines a record `config` for the command-line options (line 38).

**First-class functions.** Functions are values, curried by default, and partially applicable.
`Array.iter (start_walk st)` passes a partial application of a two-argument function.
`Wilson.generate` takes the optional function arguments `?on_step` and `?trace`; the cost experiment passes a closure that increments a counter ([`test/cost.ml`, line 38](test/cost.ml#L38)).

**Labels and options.** Labeled arguments such as `~rows ~cols` are part of a function's type, so swapping rows and columns at a call site is a type error rather than a silent bug.

**Caveat.** `Obj.magic : 'a -> 'b` can convert any value to any type.
The standard library documents the `Obj` module as operations on internal representations, not for normal use (Leroy et al., 2026).
The maze program never uses it, so its type safety holds.

> **Evidence from the maze program.**
> [`bin/main.ml`](bin/main.ml#L191) line 191 converts with `float_of_int steps /. float_of_int cells` because `/` works only on `int`.
> `parse_dimension` ([line 101](bin/main.ml#L101)) returns `(int, string) result`, so the type forces every caller to handle the error case.

## 4. (d) Control

OCaml's control structures are expressions.
Selection uses `if … then … else`, whose two branches must have the same type, and `match`, which tests a value against patterns.
Patterns can carry `when` guards, and the compiler warns when a `match` misses a case.
Repetition uses recursion, `for` loops counting `to` or `downto`, `while` loops, and higher-order iterators such as `Array.iter` (Leroy et al., 2026).

**Selection.** `Grid.connect` dispatches on the wall between two cells:

```ocaml
(* lib/grid.ml, lines 77 to 81 *)
let connect g a b =
  match wall g a b with
  | Some (`East, i) -> g.east.(i) <- true
  | Some (`South, i) -> g.south.(i) <- true
  | None -> invalid_arg "Grid.connect: cells are not adjacent"
```

Removing the `None` case makes the compiler print warning 8, "this pattern-matching is not exhaustive", and name the missing case.

**Repetition.** OCaml guarantees that a call in tail position reuses the caller's stack frame.
Since 4.14 this holds for calls with up to 64 arguments on every architecture (OCaml.org, n.d.-c).
A tail-recursive function therefore runs in constant stack space, like a loop.

**Tail recursion against `while`.** The walk could be written with a `while` loop and two `ref` cells:

```ocaml
(* Rejected alternative *)
let walk_from st len0 =
  let len = ref len0 in
  while not st.in_maze.(st.walk.(!len - 1)) do
    let nxt = random_neighbor st st.walk.(!len - 1) in
    if st.pos.(nxt) >= 0 then len := erase_loop st nxt !len
    else begin push st nxt !len; incr len end
  done;
  !len
```

The program keeps the tail-recursive version ([`lib/wilson.ml`, lines 92 to 113](lib/wilson.ml#L92-L113)).
It has no mutable loop variables, the exit test is the first line, and the result is the function's value.
The `while` version must dereference `len` six times, and its result is a separate statement after the loop.

**Missing on purpose.** OCaml has no `break`, `continue` or early `return`.
A recursive function stops by not calling itself, as `erase_loop` does when the walk's top is the revisited cell ([line 78](lib/wilson.ml#L78)).
Exceptions cover non-local exits: `read_line` raises `End_of_file` when input ends, and `dimension` in [`bin/main.ml`](bin/main.ml) catches it to exit with a message ([lines 130 to 134](bin/main.ml#L130-L134)).

**Advanced control.** OCaml 5.0 added effect handlers, which let a computation suspend and later resume, and support generators, coroutines and lightweight threads (Sivaramakrishnan et al., 2021).
The maze program does not need them.

> **Evidence from the maze program.**
> The program uses every repetition form.
> Tail recursion: `walk_from`, `erase_loop` and the re-prompting `prompt` ([`bin/main.ml`, line 108](bin/main.ml#L108)).
> `for … downto`: the Fisher-Yates shuffle ([`lib/wilson.ml`, line 66](lib/wilson.ml#L66)).
> `while`: the breadth-first search in [`test/test_maze.ml`](test/test_maze.ml#L40) (line 40).
> Iterators: `Array.iter (start_walk st)`.


## 5. (e) Semantics

**Scope.** OCaml uses static (lexical) scope: the declaration a name refers to can be found by reading the program text (McCann, 2026b).
A `let` binding is visible in the expression after `in`, and a top-level binding is visible in the rest of the module.
Names are never reassigned.
A second `let` with the same name *shadows* the first.
`walk_from` relies on this at [line 103](lib/wilson.ml#L103): `let len = erase_loop st nxt len in` creates a new `len` for the rest of the branch.

**Closures.** A function value captures the environment where it was defined.
`svg_tracer` in [`bin/main.ml`](bin/main.ml#L156) (line 156) creates two `ref` cells, `count` and `filled`, and returns a function that keeps updating them on every call.
The cells live as long as the closure does, long after `svg_tracer` has returned.

**Constants.** Literals exist for every base type: `42`, `3.14`, `'#'`, `"maze"`, `true`, `()`.
Every `let`-bound name is a constant unless its value is a `ref`, an array or a record with mutable fields.
OCaml has no `const` keyword because none is needed.
`let max_dimension = 100` in [`bin/main.ml`](bin/main.ml#L31) (line 31) can never change.
Strings have been immutable by default since 4.06 (OCaml.org, n.d.-c), so `Render_text` draws into mutable `Bytes` and converts each row with `Bytes.to_string` ([`lib/render_text.ml`, line 47](lib/render_text.ml#L47)).

**Storage.** In the course's terms, local variables are stack-dynamic: their storage is bound when a function is called and released when it returns (McCann, 2026b).
Integers are unboxed: on a 64-bit machine an `int` is a 63-bit value tagged in one machine word, so it needs no heap allocation (Leroy et al., 2026).
Every boxed value, meaning tuples, records, lists, closures, arrays and strings, is heap-dynamic.
Unlike C, allocation is implicit: `Grid.neighbors` builds a fresh list with `::` on every call and never calls an allocator by name.
Constant string literals, such as the banner text, are compiled into the executable as static data.

**Garbage collection.** OCaml reclaims memory automatically with a generational collector (Leroy et al., 2026).
New values go to a small minor heap by bump allocation, and a copying minor collection moves the survivors to the major heap.
The major heap is collected by mark-and-sweep.
In OCaml 5 each domain has its own minor heap, and the major heap is collected by a mostly concurrent collector shared by all domains (Sivaramakrishnan et al., 2020).
Compaction of the major heap returned in 5.2 (OCaml.org, n.d.-c).
`Gc.finalise` attaches a finalizer to a value; there is no manual `free`.

> **Evidence from the maze program.**
> `maze --rows 100 --cols 100 --seed 3 --stats` measures one large maze with `Gc.quick_stat` before and after generation ([`bin/main.ml`, lines 189 to 209](bin/main.ml#L189-L209)):
>
> ```text
> walk steps:        73853 (7.39 per cell)
> minor collections: 4
> major collections: 0
> minor heap words:  1048568 allocated
> ```
>
> The 73,853 random steps allocated about 1.05 million words, mostly the short neighbor lists from `Grid.neighbors`.
> The default minor heap holds 256k words per domain, so four minor collections are expected, and four occurred.
> No value lived long enough to need a major collection.
> This is the workload generational collection is designed for.

## 6. (f) Desirable characteristics

The course defines four desirable characteristics: efficiency, regularity, security or reliability, and extensibility (McCann, 2026a).
OCaml supports each one, with specific weaknesses.

| Characteristic | Supports it | Hinders it | Maze example |
|:--|:--|:--|:--|
| Efficiency | Native-code compiler, unboxed `int`s, guaranteed tail calls, inlining with Flambda, fast bump allocation | Boxed floats in some positions, GC work, cost of polymorphic `compare`, array bounds checks | 300,000 mazes for the uniformity test, half of them with depth-first search, ran in 0.41 s |
| Regularity | Everything is an expression; one pattern language in `let`, `match`, `function` and `try` | Separate float operators; `;` vs `;;` vs `in`; record field names clash between types | One `match` style serves `Grid.wall`, `parse_dimension` and `print_event` |
| Security / reliability | Type safety, no null (`option`), exhaustiveness warnings, immutability by default, bounds-checked arrays, abstract types | Exceptions are not tracked in types; partial functions such as `List.hd`; `Obj.magic` | No caller can make the passages of `Grid.t` asymmetric |
| Extensibility | Modules and functors, first-class modules, 5.5 module-dependent functions, ppx metaprogramming, user-defined operators, a C interface, opam packages | No type-directed overloading (no type classes), so generic printing or comparison needs functors or ppx | `Wilson.generate` accepts new behavior through `?on_step` and `?trace` without changing its code |

*OCaml against the course's desirable characteristics.*

**Efficiency.** Topic 2 splits efficiency into the cost of execution, translation, creation and maintenance (McCann, 2026a).
Execution is the strongest: `ocamlopt` produces native code, and the uniformity experiment generated 150,000 Wilson mazes and 150,000 depth-first search mazes in 0.41 seconds on the build machine.
Translation is fast too: a clean `dune build` of the whole project took under one second on the same machine.
Creation benefits from inference: [`lib/wilson.ml`](lib/wilson.ml) contains no type annotations on its functions.
Maintenance benefits from interfaces and exhaustiveness checks, which point to every place a change affects.

**Regularity.** Topic 2 divides regularity into generality, orthogonality and uniformity (McCann, 2026a).
OCaml is orthogonal in that every construct is an expression: `if`, `match` and `begin … end` all produce values and can appear wherever a value can.
Uniformity suffers from the separate operator sets for `int` and `float`, visible in `report_stats` ([`bin/main.ml`, line 189](bin/main.ml#L189)).
Generality suffers in small ways, for example `;` as a sequence operator, `;;` as a top-level terminator and `in` closing a `let`.

**Security and reliability.** The language resists programmer error.
There is no null pointer; a possibly missing value has type `'a option` and must be matched.
`Grid.create` rejects an empty grid and every other `Grid` function checks its cell arguments ([`lib/grid.ml`, lines 35 to 51](lib/grid.ml#L35-L51)), and the type system guarantees no other code can bypass those checks.
The weakness is that exceptions are invisible in types: nothing in `val connect : t -> int -> int -> unit` says it can raise `Invalid_argument`, so the `.mli` comment must.

**Extensibility.** Programmers add data types with variants and modules, operators with definitions such as `let ( |> ) x f = f x`, and syntax with ppx rewriters.
Functors generate whole modules from modules, as `Map.Make` does.
OCaml has no overloading, so `print_event` needs a separate printer for each type it shows.

> **Evidence from the maze program.**
> Reliability in practice: [`test/test_maze.ml`](test/test_maze.ml) checks 7,200 mazes for the spanning-tree property, symmetry and rendering, and none of these checks has failed.
> The `?trace` hook added SVG frames, text tracing and the test of loop-free paths without any edit to the algorithm ([`lib/wilson.ml`, lines 54 to 57](lib/wilson.ml#L54-L57)).

## 7. (g) Data abstractions

OCaml provides a rich set of built-in data structures and supports true abstract data types.
Built in are tuples, lists, arrays, strings, records, variants, `option` and `result`.
The standard library adds `Hashtbl`, `Map`, `Set`, `Queue`, `Stack`, `Buffer`, `Seq` and more (Leroy et al., 2026).

**Provided abstractions in the program.** The maze code uses most of them.
Arrays hold the walls and the walk; lists hold neighbors and paths; `Bytes` and `Buffer` build text and SVG; `option` and `result` report absent values and input errors.
The tests add `Queue` for breadth-first search ([`test/test_maze.ml`, line 37](test/test_maze.ml#L37)) and `Hashtbl` to count spanning trees ([`test/uniformity.ml`, line 108](test/uniformity.ml#L108)).

**Programmer-defined abstractions.** A module whose signature declares a type without its definition is an abstract data type with information hiding (Leroy, 1994).
Callers can use the type only through the operations the signature lists.
Functors such as `Map.Make` make an abstraction parametric over another module.
Classes are a second route to encapsulation.

**Grid.t as an abstract type.** [`lib/grid.mli`](lib/grid.mli#L34) declares only `type t` (line 34).
Inside [`lib/grid.ml`](lib/grid.ml), `t` is a record with two `bool array` fields, `east` and `south`.
Outside, the fields do not exist.
This is what the compiler says when another module tries `let peek (g : Grid.t) = g.east`:

```text
File "peek.ml", line 1, characters 26-30:
1 | let peek (g : Grid.t) = g.east
                              ^^^^
Error: Unbound record field east
```

The invariant this protects is symmetry: the passage from cell $a$ to cell $b$ must equal the passage from $b$ to $a$.
The representation stores each wall once, so the invariant holds by construction, and the abstract type ensures no outside code can store a second, inconsistent copy.

**Changing the representation.** The two `bool array`s could become one bitset, packing 63 walls into each `int`.
Only `create`, `connect`, `is_open` and `passage_count` in [`lib/grid.ml`](lib/grid.ml) would change.
`Wilson`, both renderers, [`bin/main.ml`](bin/main.ml) and all tests use `Grid.t` only through the interface, so none of them would need an edit or even notice.

**Abstraction in Wilson.** [`lib/wilson.mli`](lib/wilson.mli) exports `generate` and the `event` type but hides `state`, `erase_loop`, `walk_from` and every other helper.
The inferred interface in [section 3](#3-c-typing) lists eight more values than the declared one.

> **Evidence from the maze program.**
> [`lib/grid.mli`](lib/grid.mli#L34-L80) (lines 34 to 80) is the whole contract for the maze data structure: one abstract type and eleven documented operations.
> The figure below shows a maze built entirely through that interface.

![A 5 × 5 maze, seed 372, built only through the `Grid` interface (`maze --rows 5 --cols 5 --seed 372 --svg site/assets/maze-5x5.svg`).](site/assets/maze-5x5.svg)

## 8. (h) Syntax

OCaml's syntax is concise and expression-based, with a few traps for newcomers.
Three features make the maze code read well, and three would be worth changing.

**Appealing 1: pattern matching on variants.** A `match` names each case and binds its contents in one line, and the compiler checks that no case is missing.
`print_event` ([`bin/main.ml`, lines 140 to 148](bin/main.ml#L140-L148)) handles all six `Wilson.event` constructors in six lines.

**Appealing 2: labeled arguments.** A call such as `Wilson.generate rng ~rows ~cols` documents itself, and the labels let arguments appear in any order.
`~rows` alone is shorthand for `~rows:rows`, so labels cost nothing when the variable already has the right name.

**Appealing 3: the pipeline operator.** `x |> f` applies `f` to $x$, so a chain of transformations reads left to right.
[`bin/main.ml`](bin/main.ml#L235) line 235 prints the maze with `Render_text.to_string ~doors:cfg.doors g |> print_string`.

**Would change 1: nested `match` needs delimiters.** A `match` inside a `match` arm swallows all following arms unless it is wrapped in parentheses or `begin … end`.
The formatter added such parentheses to `dimension` ([`bin/main.ml`, lines 123 and 130](bin/main.ml#L123-L130)).
Forgetting them produces a type error far from the real mistake.

**Would change 2: separate float operators.** `+.`, `-.`, `*.` and `/.` exist because there is no overloading.
[`test/uniformity.ml`](test/uniformity.ml#L123) line 123 reads `acc +. (d *. d /. e)`, and every mixed expression needs `float_of_int`.

**Would change 3: postfix type application.** Types read backwards from most languages: `int list`, `bool array`, `(Grid.t -> event -> unit) option`.
Long types such as the `trace` field in [`lib/wilson.ml`](lib/wilson.ml#L41) (line 41) must be read right to left.

A semicolon trap belongs on the same list: in `if c then a; b`, the `b` always runs, because `;` binds more loosely than `if` without `else`.

The community has responded to these complaints with Reason, an alternative syntax for the same compiler and type system, designed to be comfortable for developers who know JavaScript or C-family languages (Reason Team, n.d.).
The existence of a full second syntax shows that the concerns above are widespread.

> **Evidence from the maze program.**
> The same `match` syntax appears in `Grid.connect`, `parse_dimension`, `print_event` and `svg_tracer`, so learning it once covers selection throughout the program.
> The labels `~rows ~cols` appear in every call to `Grid.create` and `Wilson.generate`.

## Part 3: Creative Program

My Part 3 program is Mini ML, an interpreter for a small ML-style language, written from scratch in OCaml with only the standard library.
It reads phrases such as `let rec map f l = ...;;`, infers the most general type of each one without any type annotations, evaluates it, and prints the name, type and value the way the OCaml toplevel does.
The language has integers, booleans, strings, unit, pairs, lists, first-class functions with currying and closures, `let`, `let rec`, `if`, and `match` with nested patterns.
For example, given the definition below, the interpreter answers with a fully polymorphic type that it worked out on its own:

```text
# let rec map f l =
    match l with
    | [] -> []
    | x :: rest -> f x :: map f rest;;
val map : ('a -> 'b) -> 'a list -> 'b list = <fun>

# map (fun x -> x * x) [1; 2; 3];;
- : int list = [1; 4; 9]
```

Every error is reported as a value and the session keeps going.
A type error such as `1 + true` prints `Type error: this expression has type bool but an expression was expected of type int`, a syntax error gives the exact line and column, and a run-time failure such as `10 / 0` prints `Runtime error: division by zero`.
The program never crashes on bad input.

The hardest part was type inference.
The interpreter uses the Hindley-Milner algorithm W (Hindley, 1969; Damas and Milner, 1982), the same idea that OCaml itself uses.
Unification solves equations between types, and it needs an occurs check: without it, `fun x -> x x` would ask for a type `'a` equal to `'a -> 'b` and loop forever, while Mini ML reports `cannot build the infinite type 'a = 'a -> 'b`.
Let-polymorphism was the second challenge.
A name bound by `let` is generalized over the type variables that no enclosing binding can still change, so `let id x = x` can be used at `int` and at `string` in the same expression.
The bug I learned the most from was in instantiation: reusing the substitution function to rename quantified variables made it follow a variable back to itself and loop, so renaming became its own small function that does not follow chains.

The design decision I am proudest of is that the whole pipeline is pure and every stage returns a `result` instead of raising an exception.
The substitution and the fresh-variable counter are threaded through inference as an immutable state record, and the evaluator represents a recursive function as a closure that rebinds its own name each time it is called, so no mutable back-pointer is needed.
The abstract syntax tree is also shaped so that bad programs cannot be represented: a `let rec` node stores its parameter separately, so a recursive binding that is not a function is rejected by the parser and never reaches the type checker.
OCaml made this natural.
Variant types describe tokens, patterns, expressions, types and values, and the compiler checks that every `match` covers every case, which caught several missing cases while I was adding pairs and strings.
Modules with `.mli` interfaces keep the typing environment, the run-time environment, the session and run-time values abstract, and the `let*` binding operator over `Result` keeps error handling short.
The core of type inference, `unify` in [`lib_mini/infer.ml`](lib_mini/infer.ml#L68), is eleven lines of pattern matching on pairs of types.

### Modules

| Module | Role |
|---|---|
| [`Ast`](lib_mini/ast.mli) | Variant types for operators, patterns, expressions and top-level phrases |
| [`Lexer`](lib_mini/lexer.mli) | Hand-written lexer with nested comments, string escapes and line and column positions |
| [`Parser`](lib_mini/parser.mli) | Recursive-descent parser with OCaml's operator precedence |
| [`Types`](lib_mini/types.mli) | The type representation and printing with `'a`, `'b` names |
| [`Infer`](lib_mini/infer.mli) | Hindley-Milner inference: unification, occurs check, generalization and instantiation |
| [`Eval`](lib_mini/eval.mli) | Environment-based evaluator with closures, recursive closures and pattern matching |
| [`Toplevel`](lib_mini/toplevel.mli) | Runs one phrase through every stage and labels any error with the stage that failed |
| [`mini.ml`](bin_mini/mini.ml) | Command-line driver: a file of phrases, or an interactive prompt |

The test suite in [`test/test_mini.ml`](test/test_mini.ml) checks 20 phrases, including every kind of error, and the full demo session in [`examples/demo.txt`](examples/demo.txt) must reproduce [`examples/demo.expected`](examples/demo.expected) exactly.
The video demonstration is submitted with the Part 3 turnin.

### Build and run

The flat turnin bundle builds with one compiler call:

```sh
ocamlopt -o mini ast.mli ast.ml lexer.mli lexer.ml parser.mli parser.ml types.mli types.ml infer.mli infer.ml eval.mli eval.ml toplevel.mli toplevel.ml mini.ml
./mini demo.txt     # replay the demo session
./mini              # interactive prompt; end each phrase with ;;
```

In this repository, `make mini` runs the same command, `dune exec mini -- examples/demo.txt` replays the demo, and `dune test` runs the Part 2 and Part 3 tests together.

## References

Chandra, Ashok K., Prabhakar Raghavan, Walter L. Ruzzo, Roman Smolensky, and Prasoon Tiwari. 1996. "The Electrical Resistance of a Graph Captures Its Commute and Cover Times." *Computational Complexity* 6 (4): 312–340. https://doi.org/10.1007/BF01270385

Cormen, Thomas H., Charles E. Leiserson, Ronald L. Rivest, and Clifford Stein. 2022. *Introduction to Algorithms*. 4th ed. MIT Press.

Damas, Luis, and Robin Milner. 1982. "Principal Type-Schemes for Functional Programs." In *Proceedings of the 9th ACM SIGPLAN-SIGACT Symposium on Principles of Programming Languages (POPL '82)*, 207–212. ACM. https://doi.org/10.1145/582153.582176

Gordon, Michael J. C., Robin Milner, and Christopher P. Wadsworth. 1979. *Edinburgh LCF: A Mechanised Logic of Computation*. Lecture Notes in Computer Science 78. Springer. https://doi.org/10.1007/3-540-09724-4

Hindley, Roger. 1969. "The Principal Type-Scheme of an Object in Combinatory Logic." *Transactions of the American Mathematical Society* 146: 29–60. https://doi.org/10.2307/1995158

Leroy, Xavier. 1994. "Manifest Types, Modules, and Separate Compilation." In *Proceedings of the 21st ACM SIGPLAN-SIGACT Symposium on Principles of Programming Languages (POPL '94)*, 109–122. ACM. https://doi.org/10.1145/174675.176926

Leroy, Xavier, Damien Doligez, Alain Frisch, Jacques Garrigue, Didier Rémy, K. C. Sivaramakrishnan, and Jérôme Vouillon. 2026. *The OCaml System, Release 5.5: Documentation and User's Manual*. Inria. https://ocaml.org/manual/5.5/

McCann, Lester I. 2026a. "Topic 2: Concepts of Programming Language Design." CSc 372 lecture notes, University of Arizona.

McCann, Lester I. 2026b. "Topic 6: Semantics." CSc 372 lecture notes, University of Arizona.

Meta Platforms. n.d. "Infer: A Static Analyzer for Java, C, C++, and Objective-C." Accessed November 16, 2026. https://github.com/facebook/infer

Milner, Robin. 1978. "A Theory of Type Polymorphism in Programming." *Journal of Computer and System Sciences* 17 (3): 348–375. https://doi.org/10.1016/0022-0000(78)90014-4

Minsky, Yaron. 2011. "OCaml for the Masses." *Communications of the ACM* 54 (11): 53–58. https://doi.org/10.1145/2018396.2018413

Minsky, Yaron, and Anil Madhavapeddy. 2022. *Real World OCaml: Functional Programming for the Masses*. 2nd ed. Cambridge University Press. https://doi.org/10.1017/9781009129220. https://dev.realworldocaml.org/

OCaml Development Team. 2026a. "Release of OCaml 5.5.0." June 19, 2026. https://ocaml.org/changelog/2026-06-19-ocaml-550

OCaml Development Team. 2026b. "Module Random: Pseudo-Random Number Generators." OCaml 5.5 standard library documentation. https://ocaml.org/manual/5.5/api/Random.html

OCaml.org. n.d.-a. "A History of OCaml." Accessed November 16, 2026. https://ocaml.org/history

OCaml.org. n.d.-b. "Why OCaml?" Accessed November 16, 2026. https://ocaml.org/about

OCaml.org. n.d.-c. "OCaml Releases." Accessed November 16, 2026. https://ocaml.org/releases

OCaml.org. n.d.-d. "Install OCaml." Accessed November 16, 2026. https://ocaml.org/install

Reason Team. n.d. "What and Why." Reason documentation. Accessed November 16, 2026. https://reasonml.github.io/docs/en/what-and-why

Rémy, Didier, and Jérôme Vouillon. 1998. "Objective ML: An Effective Object-Oriented Extension to ML." *Theory and Practice of Object Systems* 4 (1): 27–50.

Sivaramakrishnan, K. C., Stephen Dolan, Leo White, Sadiq Jaffer, Tom Kelly, Anmol Sahoo, Sudha Parimala, Atul Dhiman, and Anil Madhavapeddy. 2020. "Retrofitting Parallelism onto OCaml." *Proceedings of the ACM on Programming Languages* 4 (ICFP): 113:1–113:30. https://doi.org/10.1145/3408995

Sivaramakrishnan, K. C., Stephen Dolan, Leo White, Tom Kelly, Sadiq Jaffer, and Anil Madhavapeddy. 2021. "Retrofitting Effect Handlers onto OCaml." In *Proceedings of the 42nd ACM SIGPLAN International Conference on Programming Language Design and Implementation (PLDI '21)*, 206–221. ACM. https://doi.org/10.1145/3453483.3454039

The Rocq Team. 2025. "Release of Rocq 9.0." https://rocq-prover.org/changelog/2025-03-12-rocq-9.0

The Rocq Team. n.d. "About The Rocq Prover." Accessed November 16, 2026. https://rocq-prover.org/about

The Rust Project. n.d. "Bootstrapping the Compiler." Rust Compiler Development Guide. Accessed November 16, 2026. https://rustc-dev-guide.rust-lang.org/building/bootstrapping/intro.html

Wilson, David Bruce. 1996. "Generating Random Spanning Trees More Quickly than the Cover Time." In *Proceedings of the Twenty-Eighth Annual ACM Symposium on Theory of Computing (STOC '96)*, 296–303. ACM. https://doi.org/10.1145/237814.237880

Zhou, Sam. 2026. "Flow's OCaml to Rust Port." Flow blog. June 24, 2026. https://medium.com/flow-type/flows-ocaml-to-rust-port-78b95bcf49e9
