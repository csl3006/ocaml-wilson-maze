#!/bin/sh
# Flatten the sources into turnin/ for lectura. The bundle builds with one
# plain compiler call, so no build tool is needed there:
#   ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml \
#     render_text.mli render_text.ml render_svg.mli render_svg.ml main.ml
#
# Set DUE_DATE to fill in the header field, for example:
#   DUE_DATE="December 2, 2026" scripts/make-turnin.sh
set -eu
cd "$(dirname "$0")/.."

OUT=turnin
FILES="grid.mli grid.ml wilson.mli wilson.ml render_text.mli render_text.ml render_svg.mli render_svg.ml"
rm -rf "$OUT"
mkdir -p "$OUT"
for f in $FILES; do cp "lib/$f" "$OUT/"; done
cp bin/main.ml README.md "$OUT/"

if [ -n "${DUE_DATE:-}" ]; then
  for f in "$OUT"/*.ml "$OUT"/*.mli; do
    sed -i.bak "s/<Part 2 due date>/$DUE_DATE/" "$f" && rm -f "$f.bak"
  done
fi

cat > "$OUT/Makefile" <<'MAKE'
# Build the maze program with one ocamlopt call (no dune needed).
SOURCES = grid.mli grid.ml wilson.mli wilson.ml render_text.mli render_text.ml \
          render_svg.mli render_svg.ml main.ml

maze: $(SOURCES)
	ocamlopt -o maze $(SOURCES)

clean:
	rm -f maze *.cm[iox] *.o
MAKE

# Check that the bundle compiles on its own, then clean up the objects.
(cd "$OUT" && ocamlopt -o maze grid.mli grid.ml wilson.mli wilson.ml \
   render_text.mli render_text.ml render_svg.mli render_svg.ml main.ml \
   && rm -f ./*.cm[iox] ./*.o maze)

if grep -q "<Part 2 due date>" "$OUT"/*.ml; then
  echo "warning: the Due Date field is still a placeholder; set DUE_DATE" >&2
fi
echo "turnin bundle ready in $OUT/:"
ls "$OUT"
