# Run an example: make run LANG=elixir PATTERN=strategy
# Or: make run-elixir PATTERN=strategy
# Run everything: make run-all
LANG ?= elixir
PATTERN ?= strategy

.PHONY: run run-all run-elixir run-dart run-go run-rust list docs-build docs-serve docs-check gallery gallery-check

run:
	@$(MAKE) run-$(LANG) PATTERN=$(PATTERN)

run-elixir:
	@cd examples/elixir/$(PATTERN) && elixir main.exs

run-dart:
	@cd examples/dart/$(PATTERN) && dart main.dart

run-go:
	@cd examples/go/$(PATTERN) && go run main.go

run-rust:
	@cd examples/rust/$(PATTERN) && cargo run --quiet

run-all:
	@set -e; \
	for p in $$(ls examples/elixir); do \
	  echo "=== elixir/$$p ==="; (cd examples/elixir/$$p && elixir main.exs) >/dev/null && echo OK || echo "FAIL elixir/$$p"; \
	done; \
	for p in $$(ls examples/dart); do \
	  echo "=== dart/$$p ==="; (cd examples/dart/$$p && dart main.dart) >/dev/null && echo OK || echo "FAIL dart/$$p"; \
	done; \
	for p in $$(ls examples/go); do \
	  echo "=== go/$$p ==="; (cd examples/go/$$p && go run main.go) >/dev/null && echo OK || echo "FAIL go/$$p"; \
	done; \
	for p in $$(ls examples/rust); do \
	  echo "=== rust/$$p ==="; (cd examples/rust/$$p && cargo run --quiet) >/dev/null && echo OK || echo "FAIL rust/$$p"; \
	done

list:
	@ls examples/elixir

docs-build:
	@mdbook build

docs-serve:
	@mdbook serve

docs-check:
	@python3 scripts/check_docs.py

gallery:
	@python3 scripts/generate_gallery.py

gallery-check:
	@python3 scripts/generate_gallery.py
	@git diff --exit-code docs/examples/gallery.md
