# Design

## Context

See proposal.md - Why. The repo uses mdBook with `src = docs` and symlinks in `docs/` to top-level content dirs. Content dirs are currently at the top level.

## Goals / Non-Goals

**Goals:**
- Group study content under `content/`.
- Preserve all existing relative paths via compatibility symlinks so historical docs and links keep working.
- Keep mdBook build green.

**Non-Goals:**
- Renaming content subdirectories or files.
- Changing mdBook navigation entries.
- Updating historical OpenSpec artifacts.

## Decisions

- **Move, then symlink.** Move the four dirs into `content/`, then create top-level symlinks for backward compatibility and `docs/` symlinks pointing into `content/`. This keeps `SUMMARY.md` paths (`patterns/...`) valid.
- **Compatibility symlinks at top level** so any absolute/relative reference to `patterns/...` still resolves.
- **No changes to openspec specs** beyond recording skip_specs; specs describe behavior, which is unchanged.

## Risks / Trade-offs

- [Risk] Symlink chains could confuse tooling → Mitigation: docs symlinks point directly to `content/...`, not through top-level symlinks.
- [Risk] Git tracking of symlinks on different OS → Mitigation: repo already uses symlinks in docs/, so supported.

## Migration Plan

1. Create `content/`.
2. Move `patterns`, `architecture`, `principles`, `practice` into `content/`.
3. Create top-level symlinks and update `docs/` symlinks.
4. Update `README.md` links.
5. Run `mdbook build` and verify.