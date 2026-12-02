# Architecture Page Template (Shared Explanation Shape)

Follow this order on every page under `architecture/`. Keep prose original and scannable. See `content/MAPPING.md` for single-source rules and `guides/selection.md` for the canonical chooser.

## Intent

One or two sentences naming the architectural constraint and the boundary, deployment, or communication mechanism that addresses it.

## When It Helps

Give 2–4 entry signals based on team size, change contention, scale, compliance, or workload. Keep this section as early indicators; reserve detailed alternatives and scaling limits for When to Use / When Not to Use.

## Structure

Provide an original topology or dependency diagram with a learning caption. Show deployable, layer, module, service, or data boundaries and label allowed calls, writes, or dependency direction.

Example:

**How to read:** dependencies point toward the application port; the database adapter implements that port, and no domain rule imports the adapter.

```mermaid
flowchart LR
  API["HTTP adapter"] -->|calls command contract| UseCase["PlaceOrder<br/>use case"]
  UseCase -->|depends on port| OrdersPort["OrdersPort"]
  DBAdapter["PostgreSQL adapter"] -->|implements| OrdersPort
  DBAdapter -->|owns persistence calls| DB[("Orders DB")]
```

Explain deployment units, communication, and data ownership in adjacent text. The text must remain sufficient if Mermaid does not render.

## Rules

Number dependency or topology rules: what may call what, what each side owns, and what is forbidden. Include failure, consistency, or retry semantics when they are part of the architecture's contract.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the key boundary with concrete input, outcome, and failure semantics
```

## Basic Recap

Synthesize which constraint the architecture moves into which boundary and what operational or consistency cost purchases that benefit. Do not repeat Intent and the topology node list verbatim.

## Complex Scenario

Use a work-like situation with:

- Starting conditions and one concrete request, event, or scaling incident.
- A labeled topology diagram retaining deployment and data-ownership information.
- A separate timed or decision-oriented diagram showing the initiating event, ordered interactions, decision point, result, and failure/scaling response.
- A numbered narrative corresponding to the visual and ending with an observable outcome.
- Edge cases and mitigation ownership.

Example behavioral view:

```mermaid
sequenceDiagram
  participant Client
  participant API as HTTP Adapter
  participant UseCase as PlaceOrder Use Case
  participant Port as OrdersPort
  participant DB as PostgreSQL Adapter
  Client->>API: POST /orders {idempotencyKey: K-7}
  API->>UseCase: placeOrder(K-7, lines)
  UseCase->>Port: savePending(K-7, order)
  Port->>DB: insert unless key exists
  alt Commit succeeds
    DB-->>UseCase: saved(orderId)
    UseCase-->>API: accepted(orderId)
    API-->>Client: 201 Created
  else Store unavailable
    DB--xUseCase: unavailable
    UseCase-->>API: retryable failure — no success claimed
    API-->>Client: 503 + retry metadata
  end
```

Explain what the client can conclude in each branch and who owns retry or recovery.

## Trade-offs

Include at least one benefit and one cost tied to the mechanism: deployment independence, consistency, latency, team coordination, observability, or operational effort.

## When to Use / When Not to Use

Use when:
- Name measurable conditions under which the benefits outweigh the operational cost.

Avoid when:
- Name the simpler architecture that satisfies the current constraints.
- State the team, latency, compliance, or scale boundary where this choice stops helping.

Do not repeat When It Helps: that section identifies early signals; this section compares alternatives and gives explicit avoid conditions.

## Anti-pattern / Failure Mode

Begin with one short misuse and review-signal pair. Expanded failure guidance must add operational detail, unsafe assumptions, and review evidence rather than repeating that pair.

Optional extensions used consistently across pages (keep order when present):

- `## Comparison` — only for multi-variant pages (for example MVC / MVVM / MVP), after Trade-offs.
- `## Failure Modes / Trade-offs` — expanded failure catalog after Anti-pattern, ending with an optional `### Constraint-based use / avoid` table.

## Related Patterns

Link 1–3 neighboring architectures plus at least one cross-pillar page. Explain the difference or combination and avoid duplicate links to the same canonical target.
