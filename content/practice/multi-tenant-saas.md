# Capstone: Isolated Multi-Tenant SaaS with Spiky Load

## Track

Mixed

## Brief

An eight-person platform team is building a SaaS product where tenants submit usage records, configure alerts, and receive monthly invoices. Traffic can jump from a quiet baseline to a large import burst when one tenant closes its books, but that burst must not consume another tenant's capacity or expose its data. Regulated customers also require regional storage and tenant-specific encryption keys. Design the feature organization, service boundaries, execution model, and asynchronous flows so the team can ship quickly without making isolation an afterthought.

## Constraints

- Load varies from 10 to 2,500 requests per second within two minutes, and interactive APIs must remain below 500 ms at p95 during imports.
- Enterprise tenants require dedicated encryption keys; designated tenants also require a dedicated regional database rather than pooled storage.
- The platform must enforce tenant-aware quotas so one import cannot starve unrelated tenants.
- Eight engineers use managed cloud functions, managed PostgreSQL, and an existing event broker, with one small on-call rotation.
- Tenant ID must come from verified identity claims, never from a client-supplied body field or unchecked header.
- Events and stored artifacts must remain in the tenant's approved region and support duplicate-safe consumption.

## Required Patterns

- [Vertical Slice Architecture](../architecture/application/vertical-slice.md) — **WHY:** submit usage, configure alerts, and generate invoices can each own their request, validation, handler, and persistence path without shared feature-wide controller layers.
- [Hexagonal Architecture](../architecture/application/hexagonal.md) — **WHY:** ports for tenant storage, key access, identity, and event publication let each slice stay independent of regional and tenant-specific adapters.
- [Microservices](../architecture/system/microservices.md) — **WHY:** usage ingestion, alerting, and billing have distinct scaling and deployment profiles and can own separate data instead of sharing tenant tables.
- [Serverless](../architecture/system/serverless.md) — **WHY:** managed functions absorb sudden ingestion and alert workloads with concurrency limits and queue-based backpressure instead of permanent peak capacity.
- [Event-Driven Architecture](../architecture/system/event-driven.md) — **WHY:** accepted usage events can feed alerting and billing asynchronously while tenant partitioning, retry, and deduplication keep bursts controlled.

## Workflow and Worked Outcome

Start with two verified directory entries and two requests. Tenant `acme` uses pooled storage in `eu-west-1`, enterprise key `kms-acme-eu`, and a quota of 500 imported records per second. Tenant `globex` uses a dedicated database in `us-east-1`, key `kms-globex-us`, and the same quota. The first request presents a valid token whose verified claims say `tenant=acme` and `region=eu-west-1`, asks for `eu-west-1`, and submits 200 records with batch ID `acme-close-41` and stream `stream-eu-7`. Its body also contains the untrusted field `tenant=globex`, which must never influence routing. A second verified request submits 100 records for `globex` with batch ID `globex-close-8` in `us-east-1`.

**How to read the topology:** each vertical slice owns its endpoint, handler, validation, and ports. `SubmitUsage` is expanded to show Hexagonal Architecture at the identity, directory, quota, storage, key, and publication boundaries. Usage, alerts, and billing are separate Microservices with owned state and independent scaling. Managed functions provide Serverless execution, while the outbox relays and strictly regional broker subscriptions provide Event-Driven delivery. The regional boxes are hard routing boundaries, not merely deployment labels. No arrow replicates an event or artifact across regions.

```mermaid
flowchart LR
  Token["Signed identity token"] --> Verify["Identity adapter<br/>verify signature and claims"]
  Verify -->|verified tenant and region only| Endpoint

  subgraph Usage["Usage microservice - SubmitUsage vertical slice"]
    Endpoint["SubmitUsageEndpoint"]
    Handler["SubmitUsageHandler<br/>validation and tenant quota"]
    Ports["Ports<br/>TenantDirectory UsageStore Key<br/>Quota UsageEventPublisher"]
    Endpoint --> Handler --> Ports
  end

  subgraph EU["eu-west-1 regional boundary"]
    EUAdapter["Regional storage and key adapters<br/>verified acme route"]
    EUPool[("Usage-owned pooled PostgreSQL<br/>tenant predicate plus RLS<br/>acme rows and outbox")]
    EUKey["Key adapter selects<br/>kms-acme-eu"]
    EURelay["Usage outbox relay"]
    EUBroker["EU regional broker<br/>partition tenant plus stream"]
    EUAlerts["Alerts microservice<br/>ConfigureAlert vertical slice<br/>function concurrency 20"]
    EUAlertDB[("Alerts-owned EU state<br/>rules notifications inbox")]
    EUBilling["Billing microservice<br/>GenerateInvoice vertical slice<br/>function concurrency 8"]
    EUBillDB[("Billing-owned EU state<br/>rating invoices inbox")]
    EUAdapter --> EUPool
    EUAdapter --> EUKey
    EUPool -->|committed outbox only| EURelay
    EURelay -->|tenant and region metadata| EUBroker
    EUBroker -->|regional subscription| EUAlerts
    EUBroker -->|regional subscription| EUBilling
    EUAlerts -->|owns only| EUAlertDB
    EUBilling -->|owns only| EUBillDB
  end

  subgraph US["us-east-1 regional boundary"]
    USAdapter["Regional storage and key adapters<br/>verified globex route"]
    USDedicated[("Usage-owned dedicated PostgreSQL<br/>globex rows and outbox")]
    USKey["Key adapter selects<br/>kms-globex-us"]
    USRelay["Usage outbox relay"]
    USBroker["US regional broker<br/>partition tenant plus stream"]
    USConsumers["Regional alert and billing functions<br/>separately owned state and inboxes"]
    USAdapter --> USDedicated
    USAdapter --> USKey
    USDedicated -->|committed outbox only| USRelay
    USRelay -->|tenant and region metadata| USBroker
    USBroker -->|regional subscriptions only| USConsumers
  end

  Ports -->|acme pooled route| EUAdapter
  Ports -->|globex dedicated route| USAdapter
```

**Text equivalent of the topology:** identity verification produces the only tenant context. The handler asks the tenant directory for that verified tenant's approved region and storage class, then resolves regional ports. The `acme` adapter enforces a tenant predicate and PostgreSQL row-level security in the EU pooled database and selects only `kms-acme-eu`. The `globex` adapter connects only to its US dedicated database and selects only `kms-globex-us`. Each usage database owns its outbox. Its relay publishes only to the broker in the same region, partitioned by tenant and stream. Alert and billing consumers own separate regional state and never query the usage database or each other's tables. `ConfigureAlert` and `GenerateInvoice` are independent slices just like `SubmitUsage`, with no shared feature-internal controller or repository.

**Timed routing, event, quota, and scaling behavior:** normal requests complete before asynchronous consumers run. At the burst, managed function scale-out is bounded by service concurrency caps and per-tenant import concurrency, while reserved interactive capacity and queues protect unrelated requests.

```mermaid
sequenceDiagram
  participant Client
  participant Gateway as Regional API Gateway
  participant Identity as Verified Identity
  participant UsageEU as EU SubmitUsage Function
  participant UsageUS as US SubmitUsage Function
  participant Quota as Tenant Quota Port
  participant EUDB as EU Pooled Usage DB
  participant USDB as US Dedicated Usage DB
  participant EURelay as EU Outbox Relay
  participant USRelay as US Outbox Relay
  participant EUBroker as EU Regional Broker
  participant USBroker as US Regional Broker
  participant Alerts as EU Alerts Function
  participant Billing as EU Billing Function

  Note over Client,Billing: t=0 ms at the 10 requests per second baseline
  Client->>Gateway: submit 200 records region=eu-west-1 body tenant=globex
  Gateway->>Identity: verify signed token
  Identity-->>Gateway: verified claims tenant=acme region=eu-west-1
  Gateway->>UsageEU: verified identity plus request with body tenant ignored
  UsageEU->>UsageEU: require acme route and select pooled EU storage plus acme key
  UsageEU->>Quota: acquire(acme, 200 records)
  Quota-->>UsageEU: permit with 300 records remaining in this second
  UsageEU->>EUDB: TX append acme-close-41 encrypted and append outbox evt-acme-41
  UsageEU-->>Gateway: 202 accepted at t=110 ms
  Gateway-->>Client: accepted for acme with no globex data access
  EURelay->>EUDB: read committed evt-acme-41
  EURelay->>EUBroker: publish tenant=acme region=eu-west-1 key=acme+stream-eu-7
  EUBroker->>Alerts: deliver evt-acme-41 on EU subscription
  Alerts->>Alerts: TX inbox evt-acme-41 and update acme alert state
  EUBroker->>Billing: deliver evt-acme-41 on EU subscription
  Billing->>Billing: TX inbox evt-acme-41 and update acme rating state
  opt Broker redelivers evt-acme-41 after a consumer timeout
    EUBroker->>Billing: redeliver evt-acme-41
    Billing->>Billing: unique consumer and eventId already committed so apply nothing
  end

  Client->>Gateway: submit 100 globex records region=us-east-1 at t=40 ms
  Gateway->>Identity: verify signed globex token
  Identity-->>Gateway: verified claims tenant=globex region=us-east-1
  Gateway->>UsageUS: verified identity plus request
  UsageUS->>UsageUS: require globex route and select dedicated US storage plus globex key
  UsageUS->>USDB: TX append globex-close-8 encrypted and append outbox evt-globex-8
  UsageUS-->>Gateway: 202 accepted at t=155 ms
  USRelay->>USDB: read committed evt-globex-8
  USRelay->>USBroker: publish tenant=globex region=us-east-1 only

  Note over Client,Billing: t=120 seconds with load at 2500 requests per second
  Note over UsageEU,Billing: scale on queue depth to service caps with four import workers per tenant
  Client->>Gateway: verified acme import of 600 records in one second
  Gateway->>UsageEU: verified acme identity plus import request
  UsageEU->>Quota: acquire(acme, 600 records)
  Quota-->>UsageEU: deny because 600 exceeds the 500 record quota
  UsageEU-->>Gateway: 429 Retry-After=2s at t=130 ms with no DB write or event
  Gateway-->>Client: tenant-safe quota rejection without usage details

  alt Verified globex token requests eu-west-1
    Client->>Gateway: globex token plus requested region eu-west-1
    Gateway->>Identity: verify signed token
    Identity-->>Gateway: verified claims tenant=globex region=us-east-1
    Gateway->>UsageEU: verified identity plus mismatched request
    UsageEU-->>Gateway: 403 region mismatch before storage key or event selection
    Gateway-->>Client: denied with no cross-region or cross-tenant read
  end
```

**Text equivalent of normal and alternative behavior:**

1. The gateway verifies the token before feature code runs. `SubmitUsage` derives `acme` from verified claims, ignores the body's `globex` value, and confirms the requested region against the directory. Its storage factory chooses pooled EU storage and its key port chooses the acme key. The batch and outbox commit together before the `202` response.
2. The EU relay publishes `evt-acme-41` with tenant, region, event ID, and schema metadata only to the EU broker. Alert and billing functions use separate regional subscriptions. Each records `(consumer, eventId)` in the same transaction as its owned state change, so redelivery cannot send a second notification or apply usage twice to an invoice.
3. The verified globex request independently resolves to the dedicated US database, US key, US outbox, and US broker. There is no EU copy and no shared cross-service query path. Regional subscriptions also reject and quarantine an event whose tenant or region does not match their authorized binding, before applying side effects.
4. At 2,500 requests per second, the acme request for 600 records exceeds its per-second quota and receives a tenant-safe `429` with `Retry-After`. No usage row, key operation beyond request validation, outbox row, or event is created for the rejected batch. Other tenants keep their own quota and import-worker allocation.
5. Managed ingestion functions scale to a regional service cap of 40, alert functions to 20, and billing functions to 8. At most four import workers per tenant drain its queued partitions, while reserved interactive function capacity serves queries and alert configuration. Queue depth provides backpressure instead of unbounded concurrent execution.
6. A verified globex token requesting the EU fails before storage, key, or publisher selection. A direct attempt to query globex rows as acme is also blocked by the repository predicate and RLS. These controls are layered so a handler bug does not turn an unchecked body field into tenant selection.

**Worked outcome:** after the normal flow, EU usage storage contains exactly 200 acme records encrypted with `kms-acme-eu`, and US dedicated storage contains exactly 100 globex records encrypted with `kms-globex-us`. `evt-acme-41` exists only in the EU event path and `evt-globex-8` only in the US event path. The acme body field never changes the tenant context. Redelivery leaves one alert-state transition and one billing rating transition per consumer. The rejected 600-record batch creates no stored rows or events, and the region-mismatch request performs no tenant-data reads or writes. An acme query attempting to access globex returns no cross-tenant records.

A 30-minute regional load rehearsal ramps from 10 to 2,500 requests per second in two minutes and records the following observable evidence:

| Observation | Worked result | Rubric evidence |
| --- | --- | --- |
| Interactive API latency during imports | `280 ms` p95 in EU and `310 ms` p95 in US | Quotas, concurrency caps, backpressure, and reserved capacity support **burst protection** |
| Maximum regional queue age | `8.2 s` EU and `6.9 s` US, visible on regional dashboards | Asynchronous work absorbs bursts without delaying interactive reads, supporting **operational fit** |
| Import concurrency | At most `4` workers per tenant and `40` ingestion functions per region | One tenant cannot consume all function capacity |
| Storage and key route | Acme pooled EU with RLS and acme key, globex dedicated US with globex key | Verified claims, repository enforcement, and adapters demonstrate **tenant identity** and **isolation enforcement** |
| Duplicate consumer test | Three deliveries of `evt-acme-41`, one committed side effect per consumer | Transactional inbox records demonstrate **event safety** |
| Regional event test | No EU broker or consumer receives `evt-globex-8` | Regional publication and subscriptions demonstrate **residency** without cross-tenant or cross-region leakage |
| Feature dependency test | `SubmitUsage` imports neither `ConfigureAlert` nor `GenerateInvoice` internals | Separate handlers and ports demonstrate **slice independence** and **service and data boundaries** |

The operations view exposes request latency, rejected quota count, per-tenant active workers, function concurrency, queue age, oldest outbox record, deduplication count, and region-mismatch rejections. Alerts are regional, and the same small on-call rotation follows service runbooks without adding unmanaged servers or a second operations organization.

## Solution Sketch

> Illustrative pseudocode and configuration — not runnable.

```text
services:
  usage:   owns usage data; functions for ingest/query; regional deployments
  alerts:  owns rules and notification state; scales on regional queue depth
  billing: owns invoices and rating state; independent deployment pipeline

Usage vertical slice: SubmitUsage
  request -> SubmitUsageEndpoint -> SubmitUsageHandler -> UsageStorePort
                                                    -> UsageEventPublisherPort
  no imports from ConfigureAlert or GenerateInvoice internals

SubmitUsageHandler.handle(verifiedIdentity, request):
  tenant = tenantDirectory.require(verifiedIdentity.tenantClaim)
  require request.region == tenant.approvedRegion
  permit = quotaPort.acquire(tenant.id, request.recordCount)
  reject with tenant-safe 429 when permit is denied
  storage = storageFactory.forTenant(tenant)  # pooled regional or dedicated DB
  crypto = keyPort.forTenant(tenant.id)       # tenant-specific enterprise key
  result = storage.appendIdempotently(request.batchId, encrypt(request, crypto))
  publisher.publishAfterCommit(UsageAccepted, tenant.id, region, result)

regional broker:
  partition key = tenant.id + usageStreamId
  event metadata = eventId, tenant.id, region, schemaVersion

alert/billing consumers:
  enforce regional subscription and tenant authorization
  transactionally record consumer + eventId before/with owned state changes
  scale on queue depth with per-tenant concurrency and service maxConcurrency
  interactive reads never wait for import or invoice completion

isolation policy:
  standard = pooled regional DB + tenant predicate enforced by repository + RLS
  regulated = dedicated regional DB + tenant key + separate connection policy
```

## Rubric

- **Tenant identity:** Passes if every slice derives tenant context from verified claims and rejects mismatches in requested region; fails if a body or unchecked header selects storage.
- **Isolation enforcement:** Passes if the design shows both pooled row-level enforcement and dedicated-database routing, with tenant-specific key selection in the adapter boundary.
- **Slice independence:** Passes if each feature owns its endpoint, handler, validation, and ports and does not import another feature's internals.
- **Service and data boundaries:** Passes if usage, alerts, and billing own their state and use events or APIs rather than cross-service database queries.
- **Burst protection:** Passes if tenant quotas, function concurrency caps, queue backpressure, and asynchronous processing together protect the 500 ms interactive target.
- **Event safety and residency:** Passes if consumers deduplicate transactionally, partition by tenant, and keep publication and subscription within the approved region.
- **Operational fit:** Passes if regional dashboards and alerts expose queue age and per-tenant saturation while retaining managed infrastructure and one small on-call rotation.
