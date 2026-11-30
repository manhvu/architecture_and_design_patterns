# SOA (Service-Oriented Architecture)

## Intent

Expose stable business capabilities as larger, reusable enterprise services shared across many applications, often mediated by a central integration layer.

## When It Helps

- A large enterprise must reuse the same capabilities (identity, payments, customer records) across many applications.
- Central governance, auditing, or protocol translation is required between systems.
- Integrations outnumber greenfield builds: connecting existing systems matters more than shipping new ones.

## Structure

```mermaid
flowchart LR
  AppA[App: Web Store] --> ESB[Enterprise Service Bus]
  AppB[App: Call Center] --> ESB
  AppC[App: Partner Portal] --> ESB
  ESB --> S1[Service: Customer]
  ESB --> S2[Service: Payments]
  ESB --> S3[Service: Inventory]
  S1 --> DB1[(Customer DB)]
  S2 --> DB2[(Payments DB)]
  S3 --> DB3[(Inventory DB)]
```

**Deployment unit:** coarse-grained services plus the central bus/gateway, each operated by a platform or service team.
**Communication:** through the central bus or managed gateway — routing, transformation, and policy enforcement happen in the middle rather than point-to-point.
**Data ownership:** each enterprise service owns its canonical data (one customer record, one payments ledger) shared by all consuming apps.

## Rules

1. Consumers integrate through published service contracts via the bus, never by direct database access to a service's store.
2. Canonical data models are owned by their service; the bus translates formats but does not own business truth.
3. Service contracts change slowly and with central versioning — reuse stability beats per-team velocity.
4. Cross-cutting concerns (auth, auditing, rate limits) live in the bus/gateway layer, applied uniformly.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: central bus routing + contract
service customer (v3, canonical):
  contract: get_customer(id) -> {id, name, tier}
  db: customer_master (owned)

bus route:
  from: call-center-app.getCustomer
  translate: legacy-xml -> customer-v3-json
  policy: require(authenticated) + audit(log)
  to: service customer.get_customer
```

## Basic Recap

Service-oriented architecture exposes coarse business capabilities for reuse across applications and organizational units. Services own canonical data and publish governed contracts, often through a central bus or gateway. The mediation layer supplies routing, protocol translation, security, and auditing. This favors enterprise consistency and legacy interoperability over maximum team autonomy.

## Complex Scenario

A manufacturing group runs a dealer portal, call center, and warranty application after several acquisitions. Customer, entitlement, and payment services provide canonical capabilities to each channel. The enterprise service bus translates legacy XML, applies access policy, and records audit events. A new partner program adds high-volume entitlement checks that need only a small subset of customer data.

```mermaid
flowchart LR
  Dealer["Dealer portal"] --> Bus["Clustered enterprise service bus"]
  CallCenter["Call center"] --> Bus
  Warranty["Warranty application"] --> Bus
  Partner["Partner batch gateway"] --> Bus
  Bus --> Customer["Customer service v4"]
  Bus --> Entitlement["Entitlement service"]
  Bus --> Payments["Payment service"]
  Customer --> CustomerDB[("Canonical customer DB")]
  Entitlement --> EntDB[("Entitlement DB")]
  Payments --> PayDB[("Payment ledger")]
  Bus --> Audit[("Central audit archive")]
  Bus --> Transform["XML and canonical-model transformation"]
```

**Failure walkthrough.** Partner volume grows tenfold and every request performs an expensive XML-to-canonical transformation on the bus. CPU saturation delays unrelated payment calls, while a central audit queue applies further backpressure to all routes. Mitigate by autoscaling stateless bus nodes, separating partner and payment route pools, moving bulky translation into versioned edge adapters, applying per-consumer quotas, and sending audit records asynchronously with monitored durable storage.

**Edge cases** — concurrent customer updates need canonical versions, retries need correlation and idempotency identifiers, and partial failure needs an explicit response when a service succeeds but audit delivery lags. Contract ordering matters when legacy batch requests are replayed after newer updates.

**Sketch** (illustrative pseudocode, not runnable):

```text
route partner_entitlement_check:
  consumer: partner-program
  adapter: partner-xml-v2 -> entitlement-query-v3
  target: entitlement-service
  quota: 150_requests_per_second
  timeout: 800ms
  resource_pool: partner_only
  audit: durable_async(correlation_id, actor, decision)

route payment_authorize:
  resource_pool: payments_only
  retry: none_without_idempotency_key
  contract_change: central_review_required

bus_cluster:
  nodes: autoscaled
  forbidden: business_rules_inside_route_scripts
```

## Trade-offs

- Benefit: reuse and consistency — one governed customer or payments service serves every channel with uniform rules and audit trails.
- Benefit: integration leverage — the bus absorbs protocol and format differences so legacy and modern apps can interoperate.
- Cost: the bus becomes a bottleneck and single point of governance friction — changes queue behind central teams and routing logic.
- Cost: coarse services plus central mediation add latency and upgrade risk; scaling means scaling shared infrastructure everyone depends on.

## When to Use / When Not to Use

Use when:
- Enterprise reuse across business units with governed shared services.

Avoid when:
- Small org or fast-moving product where ESB governance slows delivery.

## Anti-pattern / Failure Mode

- Misuse: Central ESB becoming a bottleneck and single point of failure.
- Review signal: Coarse services versioned without compatibility guarantees.

## Failure Modes / Trade-offs

- **Bus as business logic:** route scripts accumulate entitlement and pricing decisions that service owners cannot test or version. Keep mediation technical and policy in named services.
- **Governance deadlock:** every contract change waits for one central committee, so teams bypass the bus with undocumented point-to-point links.
- **Canonical-model overreach:** one enormous customer schema tries to satisfy every department and changes constantly. Use bounded contracts and translate only necessary fields.
- **Reuse trade-off:** common capabilities and uniform controls reduce enterprise duplication, but mediation adds hops and concentrates scaling and release risk.

**Contract review.** Version canonical capabilities around consumer use cases and maintain compatibility windows; translating an old payload does not make an incompatible decision semantics safe.

**Capacity review.** Load-test shared routes together and independently, then reserve resources for payments and other critical traffic rather than trusting cluster-wide autoscaling alone.

**Governance review.** Central teams should publish service levels for contract review and bus changes so consumers can plan instead of creating shadow integrations.

- **Audit trade-off:** centralized evidence is consistent, but asynchronous auditing needs durability and reconciliation to avoid presenting buffered intent as completed history.
- **Mediation trade-off:** translation protects legacy consumers, while too many format versions increase CPU cost and make the effective contract difficult to understand.
- **Availability trade-off:** clustered bus nodes remove a single machine failure but cannot protect against a bad route deployment applied everywhere.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Many applications must reuse regulated customer or payment capabilities | **Use** governed service contracts with clear data ownership and audit controls. |
| Heterogeneous legacy protocols require interoperability | **Use** mediation for translation, preferably at isolated adapters or well-bounded routes. |
| Small product organization optimizing weekly independent releases | **Avoid** central bus governance; team-owned services or modules impose less coordination. |
| Strict low-latency path for a single application | **Avoid** unnecessary bus hops and test whether direct governed service access meets control requirements. |
| Central platform budget cannot support clustered, audited mediation | **Avoid** an ESB-centered design; a lightweight gateway plus explicit service contracts is safer. |

## Related Patterns

- [Microservices](microservices.md) — finer-grained, team-owned services with decentralized governance instead of a central bus.
- [Modular Monolith](modular-monolith.md) — a cheaper alternative when reuse is needed inside one organization without enterprise-wide integration.
- [Event-Driven](event-driven.md) — can replace request/reply bus flows with async events where consumers do not need an immediate answer.
- [Backward Compatibility](../../principles/api.md#80-backward-compatibility) — version shared contracts.
- [API Consistency](../../principles/api.md#82-api-consistency-principle) — uniform service surface.