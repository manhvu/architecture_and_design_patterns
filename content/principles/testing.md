# Testing and Quality Principles

## 70. Test Pyramid

**Definition.** Maintain a balanced portfolio of unit, integration, and end-to-end tests, favoring many fast unit tests and reserving broader, slower tests for behavior that needs their scope.

**Rationale.** A broad base of focused tests localizes logic failures in milliseconds, integration tests verify real adapter boundaries, and a small end-to-end layer checks critical assembled flows. Relying on the slowest layer for every branch delays feedback and makes failures harder to isolate.

**Example.** A pricing service has 300 unit tests, 20 adapter integration tests, and 3 end-to-end checkout journeys. A rounding regression is reported by one unit test in 40 ms with expected and actual totals, while the integration and checkout tests still catch wiring and deployment mistakes. Each layer supplies distinct feedback rather than repeating every rule in a browser.

**Anti-pattern / failure mode.** An “ice-cream cone” of many slow end-to-end tests and few unit tests, or a unit-only suite that never exercises real boundaries. Review signal: long CI times, environment-dependent flakes, broad failure stacks that do not identify the broken rule, or adapters whose contracts are never tested.

**Related.** [FIRST](#72-first-principles), [Continuous Integration](#76-continuous-integration-principle), capstone review rubrics in [Practice](../practice/README.md).

## 71. Arrange-Act-Assert (AAA)

**Definition.** Structure a test into setup, one behavior-triggering action, and verification of that behavior's observable result.

**Rationale.** Separating arrange, act, and assert makes preconditions and expectations visible. One focused behavior per test means a failure identifies the broken contract instead of leaving the reader to reconstruct several actions and unrelated assertions.

**Example.** Arrange a fresh cart containing items priced at `$10` and `$5`, act once by calculating its total, and assert `$15` with no shipping charge. If the result is `$20`, the failure output directly implicates total calculation; the next test starts with its own cart, so its outcome cannot depend on this test's items or action.

**Anti-pattern / failure mode.** Mixing setup, multiple user journeys, and unrelated assertions in one test. Review signal: a failure name does not identify what broke, early assertions hide later defects, or changing one fixture causes several unrelated expectations to fail.

**Related.** [Test Isolation](#74-test-isolation-principle), [FIRST](#72-first-principles), testable requests with [Command](../patterns/behavioral/command.md).

## 72. FIRST Principles

**Definition.** Tests should be Fast, Independent, Repeatable, Self-validating, and Timely so developers can trust and act on their results during development.

**Rationale.** Fast tests run often; independence prevents order coupling; repeatability removes environmental noise; coded assertions remove manual judgment; and writing tests close to the change preserves design feedback. These properties work together—a quick but flaky suite is still untrustworthy.

**Example.** A 30 ms parser test uses an in-memory input, a fixed clock, its own temporary directory, and an exact output assertion. It is written with the parser change and runs in shuffled order 100 times with the same pass or failure and an automatic nonzero exit on failure; no screenshot review, network service, or prior test is needed.

**Anti-pattern / failure mode.** Slow, order-dependent, intermittently failing tests that require manual inspection or appear only after release. Review signal: developers stop running tests locally, rerun CI until it turns green, or cannot tell whether a result reflects the code, the environment, or another test.

**Related.** [Deterministic Testing](#75-deterministic-testing), [Test Isolation](#74-test-isolation-principle), swappable test doubles with [Strategy](../patterns/behavioral/strategy.md).

## 73. Shift Left Testing

**Definition.** Detect defects as close as practical to design and implementation, rather than postponing all validation to a late QA or release phase.

**Rationale.** Early tests run while requirements and code context are fresh, so the responsible change is small and the correction path is clear. Fast local and pre-integration feedback also prevents a defect from being compounded by later work.

**Example.** While implementing empty-cart discounts, a developer adds a boundary unit test and runs it on save. Two seconds later it shows an incorrect `$5` credit, so the condition is fixed before commit and CI receives the passing regression test. The same defect discovered only in release testing would require reconstructing several merged changes and repeat broader validation.

**Anti-pattern / failure mode.** Saving all testing for a late QA phase, or treating “shift left” as moving every slow end-to-end test onto every save. Review signal: integration defects first appear at release, fixes span many merged changes, or local feedback is so slow that developers bypass it.

**Related.** [Continuous Integration](#76-continuous-integration-principle), [Regression Testing](#77-regression-testing), small testable slices with [Vertical Slice](../architecture/application/vertical-slice.md).

## 74. Test Isolation Principle

**Definition.** Tests should control their own state and dependencies so execution order, parallelism, and unrelated tests cannot change their results.

**Rationale.** Shared mutable state hides dependencies between tests and turns one failure into unrelated failures. Isolated fixtures and explicit cleanup make failures reproducible, allow safe parallel execution, and ensure doubles replace only boundaries that the test intentionally controls.

**Example.** Fifty repository tests each create a uniquely named schema and fake clock rather than sharing one database and global time. A shuffled parallel run produces the same results as each test alone, and a failed insert names only its own schema; cleanup removes that schema without deleting another test's data. The observable isolation outcome is no cross-test residue or ordering requirement.

**Anti-pattern / failure mode.** Mutating globals, sharing database rows or ports, relying on execution order, or mocking so much that the unit no longer exercises its own behavior. Review signal: tests pass alone but fail in a suite, parallel runs collide, or one test's cleanup makes another test pass or fail.

**Related.** [Deterministic Testing](#75-deterministic-testing), [FIRST](#72-first-principles), snapshot and restore with [Memento](../patterns/behavioral/memento.md).

## 75. Deterministic Testing

**Definition.** Given the same code and declared inputs, a test should produce the same observable result; control time, randomness, scheduling, and external I/O that would otherwise introduce noise.

**Rationale.** Flaky outcomes obscure whether a change introduced a defect and train teams to ignore red results. Fixed inputs and controlled boundaries make a failure repeatable, allowing diagnosis from the assertion and trace instead of hoping another run changes the answer.

**Example.** An expiration test fixes the clock at `2026-01-01T00:00:00Z`, seeds generated IDs, and replaces network responses with recorded adapter results. Across 100 shuffled runs, valid and expired cases produce identical pass/fail outcomes. When an assertion fails, rerunning the same seed reproduces it immediately rather than hiding it behind timing or network variance.

**Anti-pattern / failure mode.** Depending on wall-clock time, unseeded randomness, real network calls, or arbitrary sleeps. Review signal: intermittent failures without code changes, CI healed by rerun, or “determinism” achieved by deleting the timing-sensitive assertion instead of controlling its inputs.

**Related.** [Test Isolation](#74-test-isolation-principle), [FIRST](#72-first-principles), replaceable adapters with [Hexagonal Architecture](../architecture/application/hexagonal.md).

## 76. Continuous Integration Principle

**Definition.** Integrate small changes frequently and validate each integration automatically so conflicts and regressions produce prompt, attributable feedback.

**Rationale.** Long-lived branches accumulate incompatible assumptions and make failures difficult to assign. Frequent integration keeps the delta small, while required checks prevent a known-red result from silently becoming the new mainline baseline.

**Example.** A 20-line pricing pull request triggers unit and adapter tests on every push and finishes in under five minutes. CI reports the exact failing assertion and blocks merge; the author fixes that change, pushes again, and only the green run permits integration. The next small branch starts from that validated state instead of discovering a month of conflicts at release.

**Anti-pattern / failure mode.** Rarely merged feature branches, optional red checks, or a mainline that remains broken while new changes accumulate. Review signal: large risky merges, failures with several possible owners, long feedback queues, or developers merging by rerunning flaky jobs until one passes.

**How to read the feedback loop:** each small change receives automated red/green feedback. Red returns to the author for a focused correction; green permits integration and becomes the baseline for the next slice. The example above gives the same lifecycle in prose.

```mermaid
flowchart LR
  Change["Small change"] --> Checks["Automated build and tests"]
  Checks -->|red: attributed failure| Fix["Author fixes the small delta"]
  Fix --> Checks
  Checks -->|green: required checks pass| Integrate["Integrate validated change"]
  Integrate --> Next["Next small change"]
```

**Related.** [Small Batch](development.md#87-small-batch-principle), [Feedback Loop](development.md#88-feedback-loop-principle), enforced module boundaries with [Modular Monolith](../architecture/system/modular-monolith.md).

## 77. Regression Testing

**Definition.** Protect previously correct behavior and repaired defects with automated tests that fail when a later change reintroduces the fault.

**Rationale.** A fix without a repeatable reproduction can be undone by unrelated refactoring. Keeping the failing case in the normal suite turns historical knowledge into executable feedback and shows whether the correction preserved the intended contract.

**Example.** Three items priced at `$19.99` once produced `$59.96` because rounding occurred per item. A new regression test asserts `$59.97` and fails on the old implementation; after the rounding fix it passes. On every later CI run, the same assertion would immediately expose a recurrence instead of waiting for another customer report.

**Anti-pattern / failure mode.** Fixing bugs without preserving their reproduction, relying only on manual regression passes, or updating an assertion to bless a recurrence without reviewing the contract. Review signal: the same bug returns, old bug reports have no executable counterpart, or regression tests depend on state left by earlier cases.

**Related.** [Continuous Integration](#76-continuous-integration-principle), [Test Pyramid](#70-test-pyramid), [Shift Left Testing](#73-shift-left-testing).
