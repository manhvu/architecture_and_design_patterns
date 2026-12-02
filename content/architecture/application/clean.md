# Clean Architecture

## Intent

Arrange the system as concentric rings around entities and use cases with one strict rule: source-code dependencies may only point inward.

## When It Helps

- Long-lived product where frameworks, UI toolkits, and databases will be replaced during its lifetime.
- Teams need a shared vocabulary: entities for what the business is, use cases for what it does, and adapters for how it connects.
- Testability matters — use cases should run with in-memory gateways and no framework boot.

## Structure

**How to read these rings:** solid arrows between rings are allowed source dependencies pointing inward. A use case also points inward to entities and to gateway contracts that it owns. An outer gateway implementation points inward to implement that contract. Runtime results may travel back outward, but no inner source file imports an outer ring.

```mermaid
flowchart TB
  subgraph Rings["Clean rings from outer to inner"]
    FW["Frameworks and drivers<br/>web server and database driver"]
    ADAPT["Interface adapters<br/>controllers presenters and gateways"]
    GW[["Gateway contract<br/>owned by use case"]]
    UC(["Use cases<br/>application rules"])
    ENT(["Entities<br/>enterprise business rules"])
  end
  DB[("External database")]
  FW -->|delivers transport input| ADAPT
  ADAPT -->|maps to plain boundary data| UC
  ADAPT -->|implements inner contract| GW
  UC -->|depends on abstraction| GW
  UC -->|orchestrates inward policy| ENT
  FW -->|owns driver protocol| DB
```

- **Deployment unit:** the rings may compile into one application or separate packages. Their essential boundary is source dependency, not mandatory process separation.
- **Communication:** controllers and gateways convert external formats into plain inputs and outputs. Use cases orchestrate entities and gateway contracts without seeing transport sessions, ORM contexts, or driver exceptions.
- **Data ownership:** entities own enterprise invariants, use cases own operation-specific orchestration, and outer adapters own storage or transport representations. Boundary data must carry operation identity, expected versions, and freshness explicitly.

## Rules

1. Dependency rule: inner rings know nothing about outer rings; all source dependencies point inward.
2. Use cases orchestrate entities and declare the gateway interfaces they need; outer rings implement them.
3. Interface adapters convert between external formats such as HTTP and SQL rows and the plain data that use cases accept.
4. Frameworks and drivers are details in the outermost ring and are never referenced by name from use cases or entities.
5. Crossing a boundary does not erase failure semantics. Adapters translate conflicts, timeouts, and partial external success into explicit results that the use case can record or return.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the dependency-rule boundary

inner Entities:
  entity Order { items, total }
  rule place_valid(cart): cart is non-empty

inner UseCases:
  function checkout(cart, orders: OrderGateway, notify: Notifier):
    check place_valid(cart)        # pure business orchestration
    id = orders.save(build(cart))
    notify.sent(id)
    return id

outer InterfaceAdapters:
  controller CheckoutController:
    on POST(cart_json): return checkout(parse(cart_json), SqlOrders, EmailNotify)
  gateway SqlOrders implements OrderGateway:
    function save(order): database.insert("orders", order)
```

## Basic Recap

Clean Architecture separates decisions that change for business reasons from mechanisms that change for technology reasons. Its rings make that distinction enforceable: enterprise rules do not depend on application workflows, and workflows do not depend on delivery or storage frameworks. The benefit is durable, testable policy across migrations. The cost is repeated representation and wiring, so boundaries should follow real change reasons rather than a fixed quota of objects per request.

## Complex Scenario

A travel company runs reservation changes through web, mobile, and call-center clients. The `ChangeItinerary` use case validates fare and ticketing rules, then coordinates booking and notification gateways. Search traffic is much heavier than change traffic, so developers initially reuse that use case to answer availability queries. This couples high-volume reads to transactional write dependencies and framework-specific response mapping.

### Topology and ring boundaries

**How to read this topology:** solid write-path arrows cross controllers into `ChangeItinerary`, then inward to entities or inner-owned gateway contracts. Outer booking, notification, and result-store adapters implement those contracts. Availability has its own narrow query adapter and read store. The dashed arrow is the rejected shortcut that would route search through the write use case.

```mermaid
flowchart TB
  Web["Web and mobile drivers"] -->|change requests| Controllers["Interface adapters<br/>controllers and presenters"]
  Agents["Call-center desktop"] -->|agent change requests| Controllers
  Controllers -->|plain command and result| Change[["ChangeItinerary use case"]]
  Change -->|orchestrates| Entities[("Fare and ticket entities")]
  Change -->|requires booking operation| Booking[["Booking gateway contract"]]
  Change -->|requires notification operation| Notices[["Notification gateway contract"]]
  Change -->|requires recoverable outcome record| Results[["Change result gateway contract"]]
  BookingAdapter["Booking adapter"] -->|implements| Booking
  BookingAdapter -->|provider protocol and versions| GDS["External reservation system"]
  NoticeAdapter["Notification adapter"] -->|implements| Notices
  NoticeAdapter -->|delivery request| Mail["Notification driver"]
  ResultAdapter["Change result adapter"] -->|implements| Results
  ResultAdapter -->|owns operation journal| ChangeDB[("Change result store")]
  Search["Availability query adapter"] -->|plain read criteria| ReadGateway[["Availability read gateway"]]
  Search -.->|rejected reuse of write use case| Change
  ReadAdapter["Availability read adapter"] -->|implements| ReadGateway
  ReadAdapter -->|denormalized reads only| SearchDB[("Availability read store")]
```

### Timed itinerary change and notification failure

Start with booking `B-42` at version `3`. A call-center agent submits operation `chg-B42-3` to replace the outbound segment with `SFO-JFK on 14 May`, expecting version `3`. The fare rule calculates an `80 USD` increase. The external booking can confirm before notification becomes unavailable.

**How to read this sequence:** labels `1` through `7` match the walkthrough. The controller maps external input, entities make the fare decision, and adapters own provider details. The three outcomes distinguish a fully coordinated change, a confirmed change needing notification recovery, and a version conflict with no external change.

```mermaid
sequenceDiagram
  participant A as Call Center Agent
  participant C as Change Controller
  participant U as ChangeItinerary Use Case
  participant E as Fare and Ticket Entities
  participant B as Booking Adapter
  participant G as External Reservation System
  participant N as Notification Adapter
  participant R as Change Result Store

  A->>C: 1. Change B-42 at version 3 with operation chg-B42-3
  C->>U: 2. execute plain input with new SFO-JFK segment
  U->>E: 3. validate fare and ticket rules for B-42
  E-->>U: 4. Valid change with fare delta 80 USD
  U->>B: 5. change through BookingGateway with expected version 3
  B->>G: Replace segment using operation key chg-B42-3
  alt Booking confirms version 4
    G-->>B: Confirmed B-42 version 4
    B-->>U: Confirmed version 4 translated to plain result
    U->>N: 6. notify through NotificationGateway for B-42
    alt Notification durably accepted
      N-->>U: Notification N-77 accepted
      U->>R: 7. Record changed version 4 and notification N-77
      R-->>U: Operation journal committed
      U-->>C: Changed B-42 with notification N-77
      C-->>A: 200 OK with version 4 and fare delta 80 USD
    else Notification unavailable before acceptance
      N--xU: Notification failure after booking confirmation
      U->>R: 7. Record confirmed version 4 and notification_pending
      R-->>U: Recovery state committed
      U-->>C: Changed B-42 with notification_pending
      C-->>A: 202 Accepted with confirmed change and recovery status
    end
  else Expected version is stale
    G-->>B: Conflict because current booking version is 4
    B-->>U: Version conflict translated to plain result
    U-->>C: 6. Conflict with no notification attempted
    C-->>A: 7. 409 Conflict with current version 4
  end
```

1. **Start with explicit operation identity.** The controller receives `chg-B42-3`, booking `B-42`, expected version `3`, and the concrete new segment. These values remain in boundary data rather than being hidden in a web session.
2. **Translate at the adapter ring.** The controller calls `ChangeItinerary` with plain input. It does not make a fare decision or invoke the reservation system itself.
3. **Orchestrate inward policy.** The use case asks the fare and ticket entities whether the new itinerary is valid.
4. **Return a business decision.** Entities approve the change and calculate an `80 USD` delta without knowing which client or booking provider is involved.
5. **Cross the gateway with concurrency evidence.** The booking adapter maps expected version `3` and the operation key to the external protocol. A replay of `chg-B42-3` must return the recorded outcome rather than issue an unrelated change.
6. **Handle post-commit coordination separately.** After confirmation at version `4`, the use case requests notification. A stale-version branch stops here with conflict and never attempts notification.
7. **Record what the client can conclude.** A confirmed booking plus accepted notification yields `200 OK`. If notification fails after booking confirmation, the operation journal records `notification_pending` and the client receives `202 Accepted`, not a rollback claim. A stale request yields `409 Conflict` and no external mutation.

**Worked outcome:** booking `B-42` reaches version `4` with an `80 USD` fare delta. Notification `N-77` is reported when accepted; otherwise the confirmed change remains visible with a recovery owner and pending notification. The client can distinguish those outcomes from a `409` that changed nothing. Correlation ID `chg-B42-3` connects controller, gateway, and recovery records without exposing adapter types to the use case.

**Alternative scaling path:** a marketing launch raises availability traffic tenfold. Reusing `ChangeItinerary` would construct write-side gateways, open reservation transactions, and wait on the external booking system even though no ticket changes. The narrow availability adapter instead reads a denormalized store and returns `{options[], snapshot_time}`. Independent connection pools and autoscaling limits let search scale without exhausting reservation-change workers.

**Edge cases:** concurrent itinerary changes need expected booking versions, retries need a client operation key, and partial failure needs a recoverable state when the booking succeeds before notification. Search results may be stale, so their timestamp must survive adapter mapping. A provider timeout after submitting a change is ambiguous and requires status lookup by `chg-B42-3` before replay.

**Sketch** (illustrative pseudocode, not runnable):

```text
use_case ChangeItinerary:
  input: {operation_key, booking_id, expected_version, new_segments}
  output: {booking_id, status, fare_delta}
  dependencies: BookingGateway, NotificationGateway  # inner-owned interfaces

query_adapter Availability:
  input: {route, date, passengers}
  reads: AvailabilityReadGateway
  returns: {options[], snapshot_time}

wiring:
  change_controller -> ChangeItinerary -> booking_adapter
  search_controller -> Availability -> read_store
  forbidden: entities -> any controller or database package

recovery:
  booking_confirmed_and_notification_failed:
    record: notification_pending
    retry_notification_from_operation_journal: true
```

## Trade-offs

- **Benefit — durable policy:** business rules are decoupled from delivery and persistence, so frameworks become replaceable details and use cases remain testable without framework startup.
- **Cost — representation and wiring:** the ring family can require four layers of mapping and dependency composition even for small features.
- **Cost — explicit recovery:** once external booking and notification are separate effects, the use case must expose partial-success states rather than pretend one framework transaction covers both.

## When to Use / When Not to Use

Use when:
- A product is expected to survive UI and database migrations and those migrations would otherwise rewrite core policy.
- Several teams need a common entities-and-use-cases vocabulary with fast in-memory policy tests and independently tested adapters.
- Read and write workloads have materially different transaction and latency needs, so explicit gateways and query adapters prevent accidental coupling.

Avoid when:
- A small CRUD app has no substantial entity invariants; Layered Architecture or direct application services provide enough separation with less ceremony.
- Hexagonal Architecture already supplies the needed port isolation and separate enterprise-versus-application rings would only rename boundaries.
- Feature locality is the dominant delivery constraint; Vertical Slice may reduce cross-ring edits, optionally using a small clean core only inside policy-heavy slices.

## Anti-pattern / Failure Mode

- **Misuse:** treating the dependency rule as a naming convention while use cases reference framework sessions, serializers, or driver errors.
- **Review signal:** business tests cannot run without booting a web or persistence framework, or an inner-ring build includes outer adapter packages.

## Failure Modes / Trade-offs

- **Mapping ceremony:** near-identical request, entity, gateway, and response objects multiply without protecting behavior. Consolidate representations where their change reasons are actually the same.
- **Framework gravity:** controllers acquire policy, while use cases import sessions or serialization decorators. Inner-ring imports and framework-free tests reveal the drift.
- **Use-case mega-service:** unrelated commands share one orchestrator and all gateways, making every client depend on every infrastructure concern. Split by application operation and transaction boundary.
- **Delivery trade-off:** clear roles and isolated policy ease long-term migration, but small features cross many boundaries and require disciplined dependency wiring.

**Dependency review.** Build inner rings separately from drivers so an accidental framework import fails quickly; package names alone do not prove the dependency rule.

**Boundary-data review.** Include operation identity, expected versions, and freshness in plain boundary models rather than retrieving them implicitly from web sessions or ORM contexts.

**Query review.** Separating availability search from reservation changes is still clean architecture: both have explicit adapters, but only the write operation needs transactional use-case orchestration. Verify that query construction does not instantiate write gateways as a side effect.

- **Test trade-off:** use-case tests avoid slow framework startup, while adapter tests must still cover the external errors that plain inner models cannot represent directly.
- **Performance trade-off:** repeated data conversion costs CPU and allocations, so hot paths need measurement rather than automatic acceptance of every mapping layer.
- **Ownership trade-off:** shared entities can unify enterprise policy, but forcing every bounded context into one entity model creates coupling that rings cannot fix.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Product expected to survive UI and database migrations | **Use** inward dependencies and adapters to contain those migrations. |
| Very different read and write latency targets | **Use** narrow query adapters rather than routing searches through transactional use cases. |
| Four-person team building a prototype with uncertain rules | **Avoid** full ring ceremony; start with direct application services and add boundaries as policy stabilizes. |
| Compliance demands repeatable business decisions across channels | **Use** framework-independent use cases with recorded inputs, policy versions, and adapter outcomes. |

## Related Patterns

- [Onion](onion.md) — same inward-pointing rings, centered on the domain model rather than entities plus use cases.
- [Hexagonal](hexagonal.md) — same isolation through interfaces, framed as ports and adapters instead of rings.
- [Vertical Slice](vertical-slice.md) — alternative that cuts across rings to keep one feature's code together.
- [Dependency Rule](../../principles/architecture.md#22-dependency-rule) — the strict form of the rule.
- [Modular Monolith Orders](../../practice/modular-monolith-orders.md) — clean inside module boundaries.
