#!/bin/sh
# Regenerate every figure and data file used by the study site. All figures
# come from the program with fixed seeds, so the site always matches the code.
set -eu
cd "$(dirname "$0")/.."

dune build
MAZE=_build/default/bin/main.exe
ASSETS=site/assets
mkdir -p "$ASSETS/data" "$ASSETS/trace"

# F1: hero maze, 20 x 30, seed 372.
$MAZE --rows 20 --cols 30 --seed 372 --svg "$ASSETS/hero.svg" > "$ASSETS/hero.txt"

# F3: the 5 x 5 text output, seed 372, and the same maze as SVG.
$MAZE --rows 5 --cols 5 --seed 372 --svg "$ASSETS/maze-5x5.svg" > "$ASSETS/maze-5x5.txt"

# F2: walk-and-prune panels on a 5 x 5 grid, seed 372. The program writes one
# SVG per event into a scratch directory; six of them become the panels:
# the first walk start, the step before the longest loop, that loop, the walk
# after its erasure, the first carved path, and the finished maze.
TRACE=$(mktemp -d)
$MAZE --rows 5 --cols 5 --seed 372 --trace --trace-svg "$TRACE" > "$ASSETS/trace/trace.txt"
LOOP=$(awk '$1 == "loop" && NF > best { best = NF; at = NR - 1 } END { print at }' "$ASSETS/trace/trace.txt")
JOIN=$(awk '$1 == "joined" { print NR - 1; exit }' "$ASSETS/trace/trace.txt")
LAST=$(awk '$1 == "joined" { at = NR - 1 } END { print at }' "$ASSETS/trace/trace.txt")
rm -f "$ASSETS"/trace/*.svg
: > "$ASSETS/trace/panels.txt"
n=1
for e in 1 $((LOOP - 1)) "$LOOP" $((LOOP + 1)) "$JOIN" "$LAST"; do
  src=$(ls "$TRACE"/$(printf '%03d' "$e")-*.svg)
  cp "$src" "$ASSETS/trace/panel-$n.svg"
  echo "panel-$n.svg $(basename "$src" .svg)" >> "$ASSETS/trace/panels.txt"
  n=$((n + 1))
done
rm -rf "$TRACE"

# A sample interactive run for the README and the program page.
printf '12x\n0\n8\n8\n' | $MAZE --seed 2026 > "$ASSETS/sample-run.txt"

# Doors and edge cases.
$MAZE --rows 8 --cols 16 --seed 7 --doors > "$ASSETS/doors-8x16.txt"
$MAZE --rows 1 --cols 12 --seed 1 > "$ASSETS/corridor-1x12.txt"

# Section (e): GC activity for one 100 x 100 maze, seed 3.
$MAZE --rows 100 --cols 100 --seed 3 --stats 2>&1 > /dev/null | grep -v '^Note' > "$ASSETS/data/gc-100x100.txt"

# F4 and F5: uniformity and cost experiments.
dune exec test/uniformity.exe -- "$ASSETS/data" > "$ASSETS/data/uniformity.txt"
dune exec test/cost.exe -- "$ASSETS/data" > "$ASSETS/data/cost.txt"

# Section (c): the interface the compiler infers for wilson.ml, with no .mli.
TMP=$(mktemp -d)
cp lib/grid.mli lib/grid.ml lib/wilson.ml "$TMP"
(cd "$TMP" && ocamlfind ocamlopt -c grid.mli grid.ml >/dev/null 2>&1 || ocamlopt -c grid.mli grid.ml)
(cd "$TMP" && ocamlopt -i wilson.ml) > "$ASSETS/data/wilson-inferred.txt"

# Sections (c) and (g): what the compiler says about a mixed int and float
# sum and about reaching inside the abstract Grid.t from another module.
printf 'let x = 1 + 2.0\n' > "$TMP/mixed.ml"
printf 'let peek (g : Grid.t) = g.east\n' > "$TMP/peek.ml"
(cd "$TMP" && ocamlopt -c mixed.ml 2>&1 || true) > "$ASSETS/data/error-mixed.txt"
(cd "$TMP" && ocamlopt -c peek.ml 2>&1 || true) > "$ASSETS/data/error-abstract.txt"
rm -rf "$TMP"

echo "samples written to $ASSETS"
