# Onion Architecture — Depth

> Main page: [onion](../onion.md).

## Basic Recap

Onion architecture wraps a dependency-free domain model in domain services, application services, and infrastructure. Inner rings define policies and required abstractions; outer rings supply technical implementations. This keeps entities and value objects meaningful even when delivery or persistence technology changes. The rings are a dependency rule, not a requirement to create arbitrary projects for every concept.

## Complex Scenario

A hospital medication service checks allergies, dosage ranges, and formulary eligibility before a pharmacist approves an order. The domain model must run in bedside devices during network outages, while the hosted application also calls insurance and identity providers. Application services coordinate transactions, but clinical rules remain in the model and domain services. Infrastructure supplies repository and benefits implementations without leaking their types inward.

```mermaid
flowchart TB
  UI["Pharmacist UI"] --> Infra["Infrastructure ring"]
  Bedside["Offline bedside adapter"] --> App
  Infra --> App["Application services ring"]
  App --> DomainServices["Domain services ring"]
  DomainServices --> Model[("Medication domain model")]
  Infra --> DB[("Clinical database")]
  Infra --> Benefits["Insurance benefits API"]
  Infra -. "implements inner interfaces" .-> App
```

**Failure walkthrough.** The benefits API stalls during a regional outage, and application workers wait while holding database transactions open. Bedside checks are unaffected only if the domain was kept free of network clients, but hosted approvals soon exhaust their connection pool. Mitigate with benefits calls outside the write transaction, short deadlines, bounded concurrency, and a cached eligibility snapshot whose age is visible to the pharmacist; never turn an unavailable benefit answer into an automatic clinical approval.

**Edge cases** — concurrent prescription edits need aggregate versions, retries need stable request identity, and partial failure must distinguish a saved clinical order from an unconfirmed insurance claim. Offline synchronization also needs conflict rules based on clinical timestamps and reviewer decisions.

**Sketch** (illustrative pseudocode, not runnable):

```text
center Model:
  MedicationOrder.check(allergies, dose_limits)  # no imports outside domain

inner DomainServices:
  MedicationReview.evaluate(order, patient, formulary_snapshot)

ring Application:
  approve(command, orders: OrderRepository, benefits: BenefitsGateway):
    order = orders.load(command.id, expected_version=command.version)
    review = MedicationReview.evaluate(order, command.patient, command.snapshot)
    orders.save(order.approve(review))

outer Infrastructure:
  HttpBenefits implements BenefitsGateway:
    deadline: 700ms
    fallback: cached_snapshot_with_age
```

## Failure Modes / Trade-offs

- **Decorative rings:** every ring contains interfaces and mappers but the center has no meaningful rules. This creates navigation cost without protecting a domain.
- **ORM-centered model:** persistence annotations, lazy loading, and framework sessions leak into entities, making offline or unit execution depend on infrastructure.
- **Outer-ring policy:** insurance or dosage decisions migrate into controllers and SQL stored procedures. Divergent behavior between bedside and hosted clients is the review signal.
- **Evolution trade-off:** inward dependencies support durable policy and replaceable technology, but cross-ring mapping can obscure simple workflows and inflate small changes.

**Ring review.** A dependency report should prove that model and domain-service code compile without application or infrastructure packages, not merely avoid importing a web controller.

**State review.** Aggregate boundaries determine what can change atomically; expecting one transaction to cover every clinical system would push infrastructure concerns into the model.

**Safety review.** Record whether a decision used live, cached, or offline formulary data so later reviewers can interpret the same outcome correctly.

- **Modeling trade-off:** rich entities protect invariants but require domain expertise and ongoing collaboration with the people who own clinical policy.
- **Persistence trade-off:** translating between aggregates and database rows adds code, yet reusing ORM objects as the center makes lazy loading part of domain behavior.
- **Consistency trade-off:** cached eligibility improves availability, but its freshness and clinical authority must be explicit rather than hidden in infrastructure fallback logic.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Complex clinical, financial, or engineering invariants | **Use** a rich center so rules can be exercised without infrastructure. |
| Offline clients must reuse the same policy | **Use** a portable domain core and keep synchronization in outer rings. |
| Small team delivering mostly forms and reports | **Avoid** deep rings until domain behavior justifies their maintenance. |
| Compliance requires explainable decisions, not just stored outcomes | **Use** explicit domain review outputs with rule and snapshot versions recorded by the application ring. |