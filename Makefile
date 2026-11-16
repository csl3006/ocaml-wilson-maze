# Makefile for the CSc 372 Part 2 maze program and language study.
#
#   make            build with dune
#   make test       run the invariant tests
#   make run        run the program interactively
#   make samples    regenerate every figure and data file in site/assets
#   make site       optional: render the Quarto study (HTML and PDF)
#   make turnin     create the flat turnin/ bundle (DUE_DATE defaults to November 16, 2026)
#   make native     build ./maze with one ocamlopt call, no dune needed

SOURCES = lib/grid.mli lib/grid.ml lib/wilson.mli lib/wilson.ml \
          lib/render_text.mli lib/render_text.ml \
          lib/render_svg.mli lib/render_svg.ml bin/main.ml

.PHONY: all build test run samples experiments site turnin native fmt clean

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
	cd _native && ocamlfind ocamlopt -o ../maze $(notdir $(SOURCES)) 2>/dev/null \
	  || (cd _native && ocamlopt -o ../maze $(notdir $(SOURCES)))
	rm -rf _native

fmt:
	dune fmt

clean:
	dune clean
	rm -rf turnin _native maze site/_site site/.quarto
