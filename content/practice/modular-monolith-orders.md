# Capstone: Extraction-Ready Modular Monolith for Orders

## Track

Architecture-only

## Brief

A four-person team is rebuilding an order system that must ship as one deployable application this year, although order processing may become an independent service after the domain stabilizes. The existing codebase shares repositories and domain objects among checkout, inventory, billing, and shipping, making every change cross-cutting. Leadership wants strict boundaries without paying for a broker, service discovery, or multiple deployment pipelines yet. Design a modular monolith that keeps today's operations simple and leaves a credible extraction path.

## Constraints

- One team of four owns the entire system, with one deployment pipeline and one on-call rotation.
- The existing stack is a JVM web framework and PostgreSQL; adding a message broker is out of scope.
- Checkout writes must complete within 500 ms at p95 under normal load and cannot depend on remote calls.
- Checkout, inventory, billing, and shipping need explicit public APIs and separately owned persistence.
- Architecture checks must reject cross-module repository imports and domain dependencies on web or database frameworks.

## Required Patterns

- [Modular Monolith](../architecture/system/modular-monolith.md) — **WHY:** one deployment preserves the small team's operational simplicity while enforced module APIs and data ownership create future service boundaries.
- [Hexagonal Architecture](../architecture/application/hexagonal.md) — **WHY:** ports keep order use cases independent of payment, inventory, HTTP, and PostgreSQL adapters that may change during extraction.
- [Layered Architecture](../architecture/application/layered.md) — **WHY:** interface, application, domain, and infrastructure responsibilities remain visible inside each module without creating horizontal layers shared by every module.

## Workflow and Worked Outcome

Start with order `O-104`, idempotency key `checkout-17`, two units of `SKU-A`, one unit of `SKU-B`, and a pre-authorized payment instruction for `$74`. Inventory has five units of `SKU-A` and eight of `SKU-B`. The normal request uses only in-process module calls. The current system remains one artifact even though each module owns its schema.

**How to read the topology:** the outer boundary is the single Modular Monolith deployment. Checkout shows the Layered Architecture path from interface to application and domain, with infrastructure depending inward on ports. The other modules hide the same four internal layers behind public APIs. Hexagonal Architecture places local module adapters and PostgreSQL repositories outside the use case, so later remote adapters do not change order domain code. Solid arrows are allowed calls or ownership. The dashed architecture-check arrow represents automated rejection of repository imports, domain-to-framework dependencies, and cross-schema SQL.

```mermaid
flowchart LR
  Client["Web client"] -->|HTTP| CInterface

  subgraph Deployment["One orders-monolith artifact and deployment pipeline"]
    direction TB
    subgraph Checkout["Checkout module"]
      CInterface["Interface<br/>CheckoutController"]
      CApp["Application<br/>PlaceOrderHandler"]
      CDomain["Domain<br/>Order and Money"]
      CPorts["Application ports<br/>InventoryPort PaymentPort<br/>OrderRepositoryPort"]
      CInfra["Infrastructure<br/>PostgresOrderRepository"]
      CAdapters["Infrastructure<br/>local Inventory and Billing adapters"]
      Dispatch["Infrastructure<br/>internal outbox dispatcher"]
      CInterface -->|calls| CApp
      CApp -->|uses| CDomain
      CApp -->|depends on| CPorts
      CInfra -->|implements| CPorts
      CAdapters -->|implement| CPorts
    end

    subgraph Inventory["Inventory module"]
      IAPI["Public InventoryApi<br/>reserve and release"]
      IInside["Hidden internal layers<br/>interface application domain infrastructure"]
      IAPI --> IInside
    end

    subgraph Billing["Billing module"]
      BAPI["Public BillingApi<br/>authorize"]
      BInside["Hidden internal layers<br/>interface application domain infrastructure"]
      BAPI --> BInside
    end

    subgraph Shipping["Shipping module"]
      SAPI["Public ShippingApi<br/>createShipment"]
      SInside["Hidden internal layers<br/>interface application domain infrastructure"]
      SAPI --> SInside
    end

    CAdapters -->|in-process public API| IAPI
    CAdapters -->|in-process public API| BAPI
    Dispatch -->|in-process public API| SAPI
  end

  subgraph Database["One PostgreSQL cluster with separately owned schemas"]
    CDB[("checkout_schema<br/>orders and outbox")]
    IDB[("inventory_schema<br/>reservations")]
    BDB[("billing_schema<br/>charges")]
    SDB[("shipping_schema<br/>shipments and inbox")]
  end

  CInfra -->|owns only| CDB
  IInside -->|owns only| IDB
  BInside -->|owns only| BDB
  SInside -->|owns only| SDB
  CDB -->|checkout-owned outbox poll| Dispatch
  ArchTests["Architecture checks"] -.->|enforce boundaries in| Deployment
```

**Text equivalent of the topology:** the controller enters checkout's application layer, which manipulates only checkout domain types and ports. Local infrastructure adapters call `InventoryApi` and `BillingApi`, while `PostgresOrderRepository` accesses only `checkout_schema`. Inventory, billing, and shipping each reach only their own schema through their hidden infrastructure. The internal dispatcher reads checkout's outbox after commit and calls `ShippingApi`; it is not a broker and does not create another deployable. No module imports another module's repository, domain internals, or schema.

**Timed behavior and failure paths:** each module API commits its own local transaction. Checkout coordinates reservation, authorization, confirmation, and compensation, but never claims that those commits form one atomic transaction across schemas.

```mermaid
sequenceDiagram
  participant Client
  participant Web as CheckoutController
  participant App as PlaceOrderHandler
  participant OrderDB as checkout_schema
  participant Inv as InventoryApi
  participant InvDB as inventory_schema
  participant Bill as BillingApi
  participant BillDB as billing_schema
  participant Dispatch as Internal Dispatcher
  participant Ship as ShippingApi
  participant ShipDB as shipping_schema

  Note over Client,ShipDB: t=0 ms with inventory available and no remote calls
  Client->>Web: POST O-104 key=checkout-17 lines=SKU-Ax2,SKU-Bx1 amount=$74
  Web->>App: placeOrder(validated command)
  App->>OrderDB: TX insert PENDING order with unique idempotency key
  App->>Inv: reserve(O-104, lines)
  Inv->>InvDB: TX decrement stock and create reservation R-91
  alt SKU-A has fewer than two units
    InvDB-->>Inv: insufficient stock with no reservation
    Inv-->>App: reservation rejected
    App->>OrderDB: TX mark O-104 REJECTED with no OrderPlaced outbox row
    App-->>Web: 409 insufficient inventory at t=150 ms
    Web-->>Client: rejection with no charge or shipment
  else Billing declines the pre-authorized instruction
    App->>Bill: authorize(O-104, $74, paymentInstruction)
    Bill->>BillDB: TX record declined authorization A-63
    Bill-->>App: declined
    App->>Inv: release(R-91, reason=billing-declined)
    Inv->>InvDB: TX release R-91 and restore stock
    App->>OrderDB: TX mark O-104 REJECTED with no OrderPlaced outbox row
    App-->>Web: 422 payment declined at t=210 ms
    Web-->>Client: rejection after compensating reservation
  else Inventory and billing accept
    App->>Bill: authorize(O-104, $74, paymentInstruction)
    Bill->>BillDB: TX record authorization A-63
    Bill-->>App: authorized
    App->>OrderDB: TX mark CONFIRMED and append OrderPlaced evt-104
    App-->>Web: 201 confirmed at t=240 ms
    Web-->>Client: O-104 confirmed without waiting for shipping
    Dispatch->>OrderDB: read committed unpublished evt-104
    Dispatch->>Ship: createShipment(O-104, eventId=evt-104)
    Ship->>ShipDB: TX insert shipment with unique orderId and inbox evt-104
    Dispatch->>OrderDB: mark evt-104 dispatched
    opt Dispatcher crashes before marking evt-104 dispatched
      Dispatch->>Ship: retry createShipment(O-104, eventId=evt-104)
      Ship->>ShipDB: existing unique orderId returns shipment with no duplicate
    end
  end
```

**Text equivalent of normal and alternative behavior:**

1. Checkout atomically creates its own pending order and idempotency record. A repeated `checkout-17` returns the existing outcome instead of reserving stock or authorizing again.
2. Inventory reserves through its public API and owns the reservation transaction. Billing then authorizes through its public API and owns the charge transaction. Both calls are local to the same process.
3. On success, checkout's own transaction changes `O-104` to `CONFIRMED` and appends `OrderPlaced evt-104`. Only after that commit does the in-process dispatcher notify shipping. Shipping's unique order ID and inbox make dispatcher retries safe.
4. If inventory is short, checkout records a rejection without calling billing. If billing declines, checkout compensates by calling `InventoryApi.release` before recording the rejection. If that compensation temporarily fails, the order remains visibly `REJECTION_PENDING` and a retry reconciles the reservation; it is never exposed as confirmed.
5. A crash between module commits is likewise reconciled from checkout's operation state and idempotency keys. This explicit coordination is the cost of separate ownership, not evidence for a distributed transaction or an immediate service split.

**Worked outcome:** the accepted request returns `201` at `240 ms`, `SKU-A` stock becomes `3`, `SKU-B` stock becomes `7`, billing contains one `$74` authorization, and checkout contains one confirmed order plus one outbox event. A dispatcher retry still produces one shipment. The inventory-short branch produces no charge or outbox event, while the billing-declined branch restores both stock counts and produces no `OrderPlaced`. Architecture-test fixtures that import `inventory.infrastructure` from checkout or join `checkout_schema.orders` to `shipping_schema.shipments` fail the build.

**Measured extraction decision, not a premature split:** the team first runs a 30-minute staging test at 200 checkout requests per second. A later extraction rehearsal is justified only by a measured independent-release need, such as checkout requiring twice-weekly releases while the other modules release monthly. The rehearsal moves checkout code and `checkout_schema` together and swaps only the local port adapters for authenticated remote adapters. Because that future state changes the year-one no-remote-call constraint, it requires an explicit new architecture decision. If the added dependency or latency is unacceptable, the team keeps the modular monolith.

| Measurement from the same load test | Before extraction: current modular monolith | After extraction rehearsal: Order Service |
| --- | --- | --- |
| Checkout latency | `310 ms` p95, `420 ms` p99 | `365 ms` p95, `470 ms` p99 |
| Remote calls per checkout | `0` | `2`, inventory and billing through the same ports |
| Deployables and pipelines | `1` and `1` | `2` and `2` |
| Order domain changes for adapter swap | Not applicable | `0` files |
| Data ownership | Four module-owned schemas | `checkout_schema` moves with checkout, with no cross-service SQL |

The measured `55 ms` p95 increase remains below the original `500 ms` budget in this rehearsal, but does not by itself justify extraction. The current year-one system stays one artifact with one on-call rotation and no broker, service discovery, or independent deployment obligations.

**Rubric evidence:** the public APIs, denied dependencies, and failing architecture fixtures demonstrate **module boundaries** and **dependency direction**. One owning schema per API demonstrates **data ownership**, while the per-module internal layers demonstrate **layer placement**. Separate commits, explicit rejection states, and compensation demonstrate **transactional scope**. The measured code/data move and unchanged domain demonstrate the **extraction path**. Finally, zero current network hops, one deployable, and one pipeline demonstrate **team fit** without premature microservices.

## Solution Sketch

> Illustrative pseudocode and configuration — not runnable.

```text
deployment: orders-monolith (one artifact, one PostgreSQL cluster)

module checkout:
  interface:    CheckoutController -> PlaceOrderHandler
  application:  PlaceOrderHandler -> InventoryPort, PaymentPort, OrderRepositoryPort
  domain:       Order, OrderLine, Money; imports no framework or other module
  infrastructure: PostgresOrderRepository implements OrderRepositoryPort
  owns:         checkout_schema.orders, checkout_schema.outbox
  exposes:      CheckoutApi.placeOrder(), CheckoutApi.orderStatus()

module inventory:
  exposes:      InventoryApi.reserve(lines)     # in-process public API today
  owns:         inventory_schema.reservations
  forbidden:    import checkout.infrastructure.* or checkout_schema.*

module billing:
  exposes:      BillingApi.authorize(paymentInstruction)
  owns:         billing_schema.charges

module shipping:
  depends on:   CheckoutApi events/contracts only, never checkout tables

allowed dependencies:
  interface -> application -> domain
  infrastructure -> application/domain ports
  checkout.application -> inventory.api + billing.api

denied by architecture tests:
  *.infrastructure -> anotherModule.infrastructure
  anyModule.domain -> webFramework | jdbc | anotherModule.domain
  any cross-schema SQL join or repository import

future extraction seam:
  move checkout artifact + checkout_schema to Order Service
  replace InventoryApi/BillingApi local adapters with remote adapters
  keep application handlers and domain unchanged behind the same ports
```

## Rubric

- **Module boundaries:** Passes if each module names its public API and forbidden dependencies, and architecture checks reject repository imports and cross-schema SQL.
- **Data ownership:** Passes if every table or schema has exactly one owning module and other modules request data through that owner's API.
- **Dependency direction:** Passes if application use cases depend on ports and domain types, while web and database adapters depend inward rather than the reverse.
- **Layer placement:** Passes if interface, application, domain, and infrastructure responsibilities are shown within modules instead of four global packages shared across the system.
- **Transactional scope:** Passes if the checkout design identifies its local transaction and does not claim an atomic database transaction across independently owned module schemas without an explicit coordinator.
- **Extraction path:** Passes if the future order service lists the code and data to move plus the API adapters to replace, with no broker required for the current deployment.
- **Team fit:** Passes if the design retains one artifact, pipeline, and on-call rotation and does not introduce service discovery or independent deployment obligations.
