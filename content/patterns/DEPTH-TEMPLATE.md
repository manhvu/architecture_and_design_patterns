# Depth Page Template

File: `patterns/<category>/depth/<pattern>.md` (GoF) or `architecture/<track>/depth/<pattern>.md`.

Keep prose original. All pseudocode is illustrative, not runnable. Use the exact order below.

> Back-link (first line under the title): `> Main page: [<pattern>](../<pattern>.md).` — depth pages are supplements, not replacements.

## Basic Recap

3-5 sentences restating the pattern's intent and core roles in your own words.

## Complex Scenario

A work-like situation (3-6 sentences). Then:

**Edge cases** — at least TWO of: concurrency, retries, ordering, memory pressure, partial failure.

**Sketch** (illustrative pseudocode, not runnable):

```text
# boundary sketch
```

## Anti-Pattern / Failure Modes

- Misuse: what it looks like when this pattern is over-applied.
- Review signal: what to watch for in code review or ops dashboards.

(For architecture depth pages, replace the anti-pattern focus with failure-mode walkthrough + constraint-based use/avoid guidance.)
