# Proposal

## Why

The repo teaches design patterns and architecture as a study resource, but it has no consolidated reference for the broader software engineering principles that guide how those patterns are applied (SOLID, DRY/KISS/YAGNI, distributed systems rules, security, testing, API design, BEAM/OTP, etc.). Learners and contributors currently must leave the site to find this vocabulary, and the pattern pages reference principles without a single authoritative, navigable place to look them up.

## What Changes

- Add a new guide `guides/principles.md` cataloging the 110 engineering principles across 11 categories (SOLID; general design; architecture; distributed systems; performance/resources; security; testing/quality; API/protocol; development/project management; functional programming; BEAM/OTP), each with a concise one-line statement and a short elaboration.
- Register the guide in `docs/SUMMARY.md` under Guides (and surface it from the root README guide list) so it is reachable in the mdBook site.
- Keep the guide consistent with the repo's originality and contribution rules (original wording, no pasted source text).
- Add a spec capability `engineering-principles` describing the guide's required structure and coverage.

## Capabilities

### New Capabilities
- `engineering-principles`: provides a categorized, navigable reference of software engineering, architecture, design, and development principles that complements the pattern and architecture catalogs.

### Modified Capabilities
None.

## Impact

- New file: `guides/principles.md`
- `docs/SUMMARY.md` (add Principles entry under Guides)
- `README.md` (add Principles guide link, optional)
- New spec: `openspec/specs/engineering-principles/spec.md` (created at archive time)
- No runtime, build, or example code changes