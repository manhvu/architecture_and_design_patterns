# Layered Architecture

## Intent

Organize code into stacked horizontal layers so that each layer only uses the layer directly beneath it, keeping UI, business logic, and data access cleanly separated.

## When It Helps

- Small to medium team building a conventional business application, such as an internal tool or CRUD system.
- Requirements are fairly stable and the domain logic is simple enough to live in one middle layer.
- You want a structure every developer recognizes on day one, without extra abstractions.

## Structure

**How to read this dependency view:** solid arrows are allowed downward calls. Presentation cannot skip Business Logic, Business Logic cannot call upward, and only Data Access owns persistence commands and connections. The stack organizes source code inside an application; it does not imply four separate deployments.

```mermaid
flowchart TB
  P["Presentation layer<br/>UI and controllers"] -->|allowed request<br/>plain input and output| B["Business Logic layer<br/>services and policy"]
  B -->|allowed persistence request<br/>repository contract| DA["Data Access layer<br/>repositories and queries"]
  DA -->|owns SQL and connections| DB[("Claims database")]
  P -.->|forbidden skip-level call| DA
  DA -.->|forbidden upward callback| B
```

- **Deployment unit:** the layers normally ship together in one application, so a layer boundary is a code dependency boundary rather than a network hop.
- **Communication:** an entry point passes plain requests downward and receives results upward. Lower layers do not need to know which screen, job, or controller initiated the work.
- **Data ownership:** Data Access translates between business inputs and stored records. Business Logic owns policy decisions, while Presentation owns rendering and input translation rather than query construction.

## Rules

1. Presentation may call Business Logic, but never Data Access or the database directly.
2. Business Logic may call Data Access, but never Presentation.
3. Data Access owns all persistence details; upper layers never write SQL or touch connection objects.
4. Dependencies point strictly downward — no layer calls upward and no layer skips a level.
5. The layer that starts a multi-step business operation also defines its transaction and retry expectations; a repository must not silently commit a larger workflow.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the layer boundary

layer Presentation:
  on submit_order(request):
    # may only talk to the layer below
    result = Business.OrderService.place(request.items)
    render(result)

layer Business:
  function place(items):
    validate(items)
    total = price(items) + tax(items)
    return DataAccess.OrderStore.save(items, total)

layer DataAccess:
  function save(items, total):
    # only layer allowed to touch persistence
    return database.insert("orders", {items, total})
```

## Basic Recap

Treat the stack as a dependency budget: each lower layer offers a narrower, more technical service without learning about its callers. That makes policy reusable across screens and jobs and makes persistence replaceable behind repositories. The purchase price is extra propagation of simple changes and the need for explicit transaction, concurrency, and resource limits, which layer placement alone does not provide.

## Complex Scenario

A claims operations team runs one application for adjusters, nightly renewals, and customer document uploads. A new regulatory report must combine claim rules with several database queries without duplicating policy calculations. The team adds a reporting facade between Presentation and Business Logic, but lets that facade import presentation formatting. The resulting upward dependency creates a cycle. At the same time, a tenfold renewal batch competes with interactive requests for the same database pool.

### Topology and layer ownership

**How to read this topology:** every solid request moves to the next layer down. The report facade is an allowed Presentation-to-Business route, while its dashed formatting import is the forbidden upward edge that closes a cycle. Data Access owns both stores; the separate reporting read pool limits resource contention without granting Presentation direct database access.

```mermaid
flowchart TB
  Adjuster["Adjuster UI"] -->|submit claim intent| Presentation["Presentation layer<br/>controllers and formatters"]
  Renewal["Nightly renewal job"] -->|invoke entry controller| Presentation
  Upload["Document upload client"] -->|upload intent| Presentation
  Presentation -->|claim commands| Business["Business Logic layer<br/>claim and policy rules"]
  Presentation -->|report request| Report["Regulatory report facade"]
  Report -->|reuse policy decisions| Business
  Report -.->|forbidden formatting import<br/>creates upward cycle| Presentation
  Business -->|repository calls only| Access["Data Access layer<br/>claim repositories"]
  Report -->|report queries through next layer| Access
  Access -->|interactive and renewal pool| DB[("Claims database")]
  Access -->|policy reads| Cache[("Policy cache")]
  Access -->|separate bounded read pool| ReportDB[("Reporting read replica")]
```

### Timed renewal request and repository failure

Start with claim `C-17` at version `7`. An adjuster submits `POST /claims/C-17/renew` with idempotency key `renew-C-17-v4`. The repository pool is saturated by the renewal batch, so one attempt cannot acquire a connection before its 800 ms budget expires.

**How to read this sequence:** labels `1` through `7` match the walkthrough. Presentation never speaks to Data Access, and the policy decision remains in Business Logic. The failure branch times out before SQL is issued, so no commit is claimed and the caller may retry with the same key.

```mermaid
sequenceDiagram
  participant A as Adjuster
  participant P as Presentation Controller
  participant B as Renewal Business Service
  participant D as Claim Data Access
  participant DB as Claims Database

  A->>P: 1. POST renew C-17 with key renew-C-17-v4
  P->>B: 2. renewClaim with validated plain command
  B->>D: 3. load C-17 through claim repository
  D->>DB: 4. Read claim and policy version
  DB-->>D: Claim C-17 at version 7
  D-->>B: Claim C-17 at version 7
  B->>B: 5. Apply renewal policy and calculate version 8
  B->>D: 6. Save version 8 with expected version 7 and key
  alt Connection acquired and conditional update commits
    D->>DB: Update version 7 to 8 unless renewal key exists
    DB-->>D: Committed renewal R-91 at version 8
    D-->>B: Renewed R-91
    B-->>P: Renewal result R-91 at version 8
    P-->>A: 7. 200 OK with renewal R-91
  else Pool acquisition exceeds 800 ms
    D--xB: 7. Timeout before SQL so no renewal commit attempted
    B-->>P: Retryable repository unavailable result
    P-->>A: 503 with Retry-After and original key retained
  end
```

1. **Translate the request once.** Presentation validates the HTTP shape and retains `renew-C-17-v4`; it does not build a query or calculate a renewal.
2. **Cross only the next boundary.** The controller calls the Renewal Business Service with a plain command, keeping web types out of policy code.
3. **Request persistence through Data Access.** Business Logic asks for `C-17` rather than opening a connection or naming a table.
4. **Read the current aggregate.** Data Access executes the query and returns the claim at version `7`, including the policy version needed for a repeatable decision.
5. **Make the business decision in its owning layer.** The service validates eligibility, computes the renewal, and proposes version `8`. A presentation formatter neither supplies nor overrides this policy.
6. **Make the write conditional.** The repository combines the expected version and idempotency key so concurrent renewals cannot both succeed and a replay cannot insert a second result.
7. **Return an outcome the caller can act on.** Success produces `200 OK` and renewal `R-91`. Pool exhaustion produces `503` only because acquisition failed before SQL; a post-statement timeout would instead have an unknown commit outcome and require lookup by the idempotency key before retry.

**Worked outcome:** the successful adjuster sees renewal `R-91` at claim version `8`, while the pool-limited attempt receives a retryable `503` without a false success. Four bounded renewal workers, an 800 ms repository budget, and a separate reporting read pool keep batch work from consuming every interactive connection. Moving neutral report formatting out of Presentation, or passing formatted values outward as data, removes the reporting cycle without changing claim policy.

**Edge cases:** concurrent renewals can reserve the same claim, retries can duplicate a submission, and partial failure can leave a report mixing policy versions. Use database-backed claim versions, idempotency keys, and a report snapshot token rather than relying on layer placement to solve these problems. A timeout after SQL submission is ambiguous and must be reconciled before replay.

**Sketch** (illustrative pseudocode, not runnable):

```text
dependency_rules:
  presentation -> business
  business -> data_access
  forbidden: business -> presentation
  forbidden: presentation -> data_access

renewal_job:
  workers: 4
  claim_lock: optimistic_version
  repository_timeout: 800ms
  retry: only_if idempotency_key_present
  after_statement_timeout: lookup_by_key_before_retry
```

## Trade-offs

- **Benefit — familiar separation:** UI, policy, and SQL have predictable owners, so conventional changes are easy to locate and test within one deployable.
- **Cost — propagation and concentration:** rigid layering can force trivial logic through every level, and the business layer tends to become a catch-all as the system grows.
- **Cost — shared runtime fate:** source separation does not isolate workloads. Lower-layer saturation can stall every entry point unless pools, deadlines, and concurrency are budgeted separately.

## When to Use / When Not to Use

Use when:
- A small team shares one deployable and benefits more from enforced downward dependencies than from the adapter substitution offered by Hexagonal Architecture.
- Policy must be reused by several conventional entry points, but feature teams do not need independent release boundaries.
- A simple CRUD capability has enough real policy to justify a business service rather than a direct controller-to-repository transaction script.

Avoid when:
- Features routinely change and ship independently across all layers; Vertical Slice keeps those changes feature-local instead.
- Several external providers must be replaceable behind core-owned contracts; Hexagonal makes that substitution explicit rather than hiding it in a generic Data Access layer.
- A static form or single query has no meaningful business decision; direct controller-to-repository code is simpler than three pass-through types.

## Anti-pattern / Failure Mode

- **Misuse:** treating the stack as a visual layout while allowing upward callbacks and undocumented skip-level dependencies.
- **Review signal:** an import report shows a Presentation–Business cycle or a controller owning SQL, connection, or transaction objects.

## Failure Modes / Trade-offs

- **Pass-through stack:** controllers, services, and repositories repeat the same method names without adding decisions. Collapse empty layers for simple features instead of preserving symmetry.
- **Business-layer sink:** validation, orchestration, caching, and UI formatting all migrate into one service package. Review signals are thousand-line services and imports from every other package.
- **Layer skipping:** a controller issues SQL for a quick report, then production behavior diverges from tested business rules. Make a measured read-only exception an explicit query path with its own owner and tests rather than an undocumented shortcut.
- **Operational trade-off:** a shared stack keeps transactions and debugging straightforward, but one slow lower layer can stall every entry point unless resource budgets are applied per workload. Track pool wait time by workload, not just query duration.

**Boundary review.** A change to presentation markup should not alter repository tests, and a schema change should not require controller edits except at an explicit mapping boundary.

**Transaction review.** Document which layer begins and ends a transaction; hidden commits inside repositories make retries and batch recovery unpredictable. Classify pool-acquisition, statement, and commit timeouts separately because their replay safety differs.

**Test review.** Test policy beneath the UI with repository fakes, then retain a few full-stack tests to prove that the real downward wiring, constraints, and error translation still work.

**Release review.** Track changes that cross all three layers; frequent vertical changes are normal for a feature, but widespread edits for one rule suggest misplaced responsibility.

- **Reuse trade-off:** generic services shared by unrelated features become coordination points, so reuse should follow stable policy rather than similar method signatures.
- **Security trade-off:** authorization only in presentation leaves jobs exposed, while authorization only in repositories loses caller intent; place each check at its appropriate boundary.
- **Data trade-off:** one shared persistence model is simple, but reporting-specific queries may need separate projections without becoming a new business layer.
- **Change trade-off:** strict downward dependencies aid navigation, yet they do not replace feature ownership or prevent a large business layer from becoming coupled.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Team of 2–8 developers with conventional CRUD work | **Use** a small three-layer stack; it is easy to navigate and needs little architectural staffing. |
| Strict latency budget for simple queries | **Use cautiously:** permit measured read-only shortcuts, but avoid forcing every query through ceremonial mappings. |
| Many autonomous teams changing unrelated domains | **Avoid** one shared layered codebase; feature or domain boundaries will usually serve ownership better. |
| Regulatory requirement for repeatable calculations | **Use** an enforced business layer with versioned rules, and keep reporting on a consistent snapshot. |

## Related Patterns

- [Hexagonal](hexagonal.md) — keeps the same idea of isolating business logic but replaces stacked layers with ports and adapters.
- [Vertical Slice](vertical-slice.md) — organizes the same code by feature instead of by technical layer.
- [MVC / MVVM / MVP](mvc-mvvm-mvp.md) — a finer-grained split for structuring just the presentation layer above.
- [Modular Monolith](../system/modular-monolith.md) — layering inside enforced module boundaries.
- [Separation of Concerns](../../principles/general-design.md#9-separation-of-concerns-soc) — the principle behind the layers.
