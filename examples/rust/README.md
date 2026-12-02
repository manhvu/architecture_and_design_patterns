# Rust examples

Original Rust examples for the 23 GoF patterns. Each pattern is a tiny Cargo package with no external crates, role-mapping comments in `src/main.rs`, and an `EXPECTED:` output block.

**Prerequisite:** Rust stable (`cargo --version`, `rustc --version`).

## Run any pattern

```sh
cd examples/rust/strategy
cargo run --quiet
```

From the repository root, `./run.sh rust strategy` runs the same example; `./run.sh all` runs every language. Compare actual output with `EXPECTED:`, read the role mapping before changing the scenario, and use the [canonical Strategy lesson](../../patterns/behavioral/strategy.md) for intent and trade-offs. `target/` is generated build output, not source.

## Navigation

- [Generated example gallery](../gallery.md) — source and verified output for every pattern.
- [Canonical pattern catalog](../../index.md#1-design-patterns) — all 23 lessons and their behavioral diagrams.
