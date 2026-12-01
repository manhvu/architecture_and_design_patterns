#!/usr/bin/env bash
# Run an example from the repo root.
# Usage:
#   ./run.sh elixir strategy
#   ./run.sh dart strategy
#   ./run.sh go strategy
#   ./run.sh rust strategy
#   ./run.sh all
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LANG="${1:-}"
PATTERN="${2:-}"
case "$LANG" in
  elixir) cd "$ROOT/examples/elixir/$PATTERN" && elixir main.exs ;;
  dart)   cd "$ROOT/examples/dart/$PATTERN" && dart main.dart ;;
  go)     cd "$ROOT/examples/go/$PATTERN" && go run main.go ;;
  rust)   cd "$ROOT/examples/rust/$PATTERN" && cargo run --quiet ;;
  all)
    for p in "$ROOT"/examples/elixir/*; do [ -d "$p" ] || continue; echo "=== elixir/$(basename "$p") ==="; (cd "$p" && elixir main.exs) >/dev/null && echo OK || echo "FAIL"; done
    for p in "$ROOT"/examples/dart/*; do [ -d "$p" ] || continue; echo "=== dart/$(basename "$p") ==="; (cd "$p" && dart main.dart) >/dev/null && echo OK || echo "FAIL"; done
    for p in "$ROOT"/examples/go/*; do [ -d "$p" ] || continue; echo "=== go/$(basename "$p") ==="; (cd "$p" && go run main.go) >/dev/null && echo OK || echo "FAIL"; done
    for p in "$ROOT"/examples/rust/*; do [ -d "$p" ] || continue; echo "=== rust/$(basename "$p") ==="; (cd "$p" && cargo run --quiet) >/dev/null && echo OK || echo "FAIL"; done
    ;;
  *) echo "Usage: $0 {elixir|dart|go|rust|all} <pattern>"; exit 1 ;;
esac
