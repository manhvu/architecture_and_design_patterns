# Design

## Context

See proposal.md - Why. The repo already uses mdBook with `src = "docs"` and the `mdbook-mermaid` preprocessor. The preprocessor rewrites ` ```mermaid ` fences into `<pre class="mermaid">` blocks but the Mermaid runtime (`mermaid.min.js`) and its initializer (`mermaid-init.js`) are never shipped, so the blocks never render. `mdbook-mermaid` provides an `install` subcommand that adds `additional-js` to `book.toml` and writes both assets into the project root.

## Goals / Non-Goals

**Goals:**
- Make Mermaid diagrams render in `mdbook build` output (local and deployed).
- Keep the change minimal and aligned with `mdbook-mermaid`'s documented workflow.

**Non-Goals:**
- Changing diagram syntax or content.
- Switching to a CDN or a different diagram renderer.
- Modifying the deploy workflow beyond what the asset commit requires.

## Decisions

- **Use `mdbook-mermaid install` (committed assets).** This is the tool's supported workflow and keeps local preview and CI identical. Alternative (reference a CDN) was considered to avoid committing a ~2.6 MB file, but it would split local/CI behavior and add network dependency; rejected for simplicity and reproducibility.
- **Keep assets at the project root** as `mdbook-mermaid install` places them, rather than moving them into `docs/`. mdBook resolves `additional-js` from the build root and copies them with content hashing; moving them risks breaking resolution. Verified by a local build producing `site/mermaid-*.js`.
- **Keep CI install step** for `mdbook-mermaid` (already present) so the preprocessor runs; assets are committed so no extra CI step is needed.

## Risks / Trade-offs

- [Risk] Large committed asset (~2.6 MB) increases repo size → Mitigation: vendored once; updates only when upgrading mermaid.
- [Risk] Asset/version drift between `mermaid.min.js` and pinned `mdbook-mermaid 0.17.1` → Mitigation: document regeneration via `mdbook-mermaid install` in the guide.
- [Risk] `additional-js` paths not resolved if build runs from a different working directory → Mitigation: document and use root-level `mdbook build` (already the documented command).

## Migration Plan

1. Run `mdbook-mermaid install` in the repo root.
2. Verify `mdbook build` produces `site/mermaid-*.js` and a page contains a rendered diagram container.
3. Commit `book.toml`, `mermaid.min.js`, `mermaid-init.js`.
4. Update `guides/github-pages.md` to note the mermaid assets and regeneration command.
5. Rollback: revert the commit; diagrams fall back to plain text (current behavior).
