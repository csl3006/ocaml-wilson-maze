# Makefile for the CSc 372 Part 2 maze program and language study.
#
#   make            build with dune
#   make test       run the invariant tests
#   make run        run the program interactively
#   make samples    regenerate every figure and data file in site/assets
#   make site       optional: render the Quarto study (HTML and PDF)
#   make turnin     create the flat turnin/ bundle (DUE_DATE defaults to November 16, 2026)
#   make native     build ./maze with one ocamlopt call, no dune needed
#   make mini       build the Part 3 interpreter ./mini with one ocamlopt call
#   make demo       run the Part 3 demo session in examples/demo.txt

SOURCES = lib/grid.mli lib/grid.ml lib/wilson.mli lib/wilson.ml \
          lib/render_text.mli lib/render_text.ml \
          lib/render_svg.mli lib/render_svg.ml bin/main.ml

.PHONY: all build test run samples experiments site turnin native mini demo fmt clean

all: build

build:
	dune build

test:
	dune test --force

run:
	dune exec maze

samples: build
	scripts/gen-samples.sh

site: samples
	cd site && quarto render

turnin:
	scripts/make-turnin.sh

# Fallback for machines without dune: one compiler call, sources in
# dependency order. Objects go to a scratch directory to keep the tree clean.
native:
	mkdir -p _native && cp $(SOURCES) _native/
	cd _native && ocamlopt -o ../maze $(notdir $(SOURCES))
	rm -rf _native

# Part 3: the flat interpreter sources, in dependency order.
MINI_SOURCES = lib_mini/ast.mli lib_mini/ast.ml lib_mini/lexer.mli \
               lib_mini/lexer.ml lib_mini/parser.mli lib_mini/parser.ml \
               lib_mini/types.mli lib_mini/types.ml lib_mini/infer.mli \
               lib_mini/infer.ml lib_mini/eval.mli lib_mini/eval.ml \
               lib_mini/toplevel.mli lib_mini/toplevel.ml bin_mini/mini.ml

mini:
	mkdir -p _native_mini && cp $(MINI_SOURCES) _native_mini/
	cd _native_mini && ocamlopt -o ../mini $(notdir $(MINI_SOURCES))
	rm -rf _native_mini

demo: build
	dune exec mini -- examples/demo.txt

fmt:
	dune fmt

clean:
	dune clean
	rm -rf turnin _native _native_mini maze mini site/_site site/.quarto
