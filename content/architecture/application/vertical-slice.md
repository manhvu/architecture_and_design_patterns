# Vertical Slice Architecture

## Intent

Organize code by feature slice — each slice owns its request, handler, and persistence for one capability — instead of spreading every feature across shared technical layers.

## When It Helps

- Features evolve independently and rarely share logic, such as checkout versus reporting versus notifications.
- Teams want small, deletable units: removing a feature means removing one folder, not edits across layers.
- High-churn product where minimizing cross-feature coupling matters more than maximizing code reuse.

## Structure

**How to read these module boundaries:** each slice owns its endpoint, validation, handler, and infrastructure choices. Solid arrows enter a slice or reach resources it owns. Cross-slice communication uses versioned messages, not another slice's handler. The small shared kernel contains only stable value types and receives dependencies from slices rather than deciding feature behavior.

```mermaid
flowchart LR
  subgraph App["Application feature modules"]
    S1["Place Order slice<br/>request handler and order store"]
    S2["Add Review slice<br/>request handler and review store"]
    S3["Send Receipt slice<br/>trigger handler and mailer"]
    K["Tiny shared kernel<br/>IDs clock and money values"]
  end
  R1["Place order request"] -->|feature input| S1
  R2["Add review request"] -->|feature input| S2
  E["OrderPlaced contract"] -->|cross-slice message| S3
  S1 -->|owns order writes| DB1[("Orders table")]
  S2 -->|owns review writes| DB2[("Reviews table")]
  S3 -->|owns mail protocol| MTA["Mail service"]
  S1 -->|uses stable values only| K
  S2 -->|uses stable values only| K
  S3 -->|uses stable values only| K
  S1 -.->|forbidden handler import| S2
```

- **Deployment unit:** a slice is primarily a source and ownership boundary. Many slices can share one deployable, and a slice becomes a separate service only when operational requirements justify it.
- **Communication:** requests enter their own handlers. Other slices subscribe to public events or queries with compatibility contracts; private handlers and storage models are not a reuse API.
- **Data ownership:** each slice controls its feature's writes and may choose a different storage style. A shared database remains possible, but another slice should not reach into private tables or migrations without an explicit contract.

## Rules

1. Each slice contains everything its feature needs — input model, handler, validation, and persistence — and its private implementation is importable by no other slice.
2. Slices never call each other's handlers directly; shared behavior goes through explicit messages, events, public contracts, or a tiny shared kernel.
3. Cross-cutting code such as authentication, logging, and pipelines is composed around slices, not scattered through feature decisions.
4. New features start as new slices; resist adding a shared abstraction until duplication is proven and its policy owner is clear.
5. Slice autonomy does not remove concurrency, security, migration, or compatibility responsibilities. Public events and data changes need owners and tests just as external APIs do.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of one self-contained slice

slice PlaceOrder:                  # everything for this feature, together
  request PlaceOrder(items, address)
  handler execute(request):
    validate(request)              # validation lives in the slice
    total = price(request.items)
    id = database.insert("orders", {request, total})
    publish_event("order_placed", id)

slice AddReview:                   # a second slice, independent
  request AddReview(order_id, stars, note)
  handler execute(request):
    validate(request)
    database.insert("reviews", request)
# note: neither slice imports the other
```

## Basic Recap

A vertical slice makes one capability the unit of change: its input, decisions, side effects, and operational limits can be understood and retired together. The architecture deliberately accepts small local differences to avoid premature shared layers. It works only while slice-private code stays private and shared concepts earn a contract and owner. Otherwise `common` becomes the old layered system under a different name, or duplicated regulated rules drift independently.

## Complex Scenario

A media platform has slices for uploading footage, requesting transcription, publishing an episode, and generating audiograms. Upload uses direct object storage, publishing uses relational transactions, and audiograms invoke a rendering worker. A developer notices that publishing and billing both format account entitlements, so publishing imports the billing handler instead of extracting a neutral contract. The shortcut creates a cross-slice dependency just as rendering load rises.

### Topology and slice ownership

**How to read this topology:** solid arrows show feature-local calls and asynchronous contract delivery. Publishing owns its tables and outbox, Audiogram owns rendering work, and Billing consumes `EpisodePublished` rather than exposing its handler. The dashed imports are the rejected shortcuts that would make Publish and Billing depend on each other. IDs and the clock are stable shared values, not a home for entitlement policy.

```mermaid
flowchart LR
  UploadAPI["Upload request"] -->|feature input| Upload["Upload slice"]
  Upload -->|owns media objects| Objects[("Object storage")]
  Upload -->|publishes media contract| Events[("Media event queue")]
  Events -->|TranscriptionRequested| Transcribe["Transcribe slice"]
  Events -->|AudiogramRequested| Audiogram["Audiogram slice"]
  Audiogram -->|bounded rendering work| Workers["Rendering workers"]
  PublishAPI["Publish request"] -->|feature input| Publish["PublishEpisode slice"]
  Publish -->|owns publication and outbox writes| PublishDB[("Publishing tables and outbox")]
  Relay["Publication outbox relay"] -->|reads unpublished events| PublishDB
  Relay -->|EpisodePublished versioned contract| Events
  Events -->|billing subscription| Billing["Billing slice"]
  Publish -.->|forbidden billing handler import| Billing
  Billing -.->|forbidden publication status import| Publish
  Publish -->|uses IDs and clock| Kernel["Small shared kernel"]
  Billing -->|uses IDs and clock| Kernel
```

### Timed publication request and version conflict

Start with episode `E-12` at publication version `5`. Producer `producer-7` submits `POST /episodes/E-12/publish` with `expected_version: 5`. Publishing must commit the episode and its event intent together, and Billing must learn about the result without either slice importing the other.

**How to read this sequence:** labels `1` through `7` match the walkthrough. Publishing uses its own authorization and persistence code, then an outbox relay carries the public contract. The success branch returns version `6` before asynchronous billing projection. The conflict branch returns `409` and emits no event.

```mermaid
sequenceDiagram
  participant C as Producer Client
  participant P as PublishEpisode Slice
  participant D as Publishing DB and Outbox
  participant R as Publication Outbox Relay
  participant Q as Media Event Queue
  participant B as Billing Slice

  C->>P: 1. POST publish E-12 with expected version 5 and actor producer-7
  P->>P: 2. Authorize actor and validate feature-local command
  P->>D: 3. Commit version 6 and EpisodePublished outbox if current version is 5
  alt Current publication version is 5
    D-->>P: 4. Committed version 6 and event evt-E12-v6
    P-->>C: 5. 200 OK with published version 6
    R->>D: 6. Read unpublished evt-E12-v6
    D-->>R: EpisodePublished E-12 publication version 6
    R->>Q: Publish evt-E12-v6 after database commit
    Q->>B: 7. Deliver EpisodePublished contract to billing subscription
    B->>B: Apply entitlement projection once for evt-E12-v6
  else Current publication version is already 6
    D-->>P: 4. Version conflict and no outbox row inserted
    P-->>C: 5. 409 Conflict with current version 6
  end
```

1. **Enter one feature boundary.** The PublishEpisode slice receives episode `E-12`, actor `producer-7`, and expected version `5`; it does not invoke a Billing handler to decide how publication works.
2. **Keep feature decisions local.** Publishing authorizes the actor and validates its command. Shared IDs and clock values are allowed, but entitlement formatting is either local presentation detail or a versioned Billing contract.
3. **Commit state and intent atomically.** One publishing transaction conditionally advances version `5` to `6` and inserts `EpisodePublished` with event ID `evt-E12-v6`. A failed conditional write inserts neither.
4. **Expose the concurrency result.** Success proves publication version `6` and a durable event intent. A conflict reports current version `6` with no new event, so the client can reload rather than assume success.
5. **Return before independent reactions.** The successful client receives `200 OK` without waiting for Billing, Transcribe, or Audiogram. The conflict client receives `409 Conflict` and no side effects from this attempt.
6. **Publish only committed facts.** The relay reads the outbox and publishes after commit. A relay crash can republish `evt-E12-v6`, so consumers need idempotency.
7. **Cross slices by contract.** Billing applies its entitlement projection once for the event ID. Its storage and handler remain private, and adding another subscriber does not change PublishEpisode.

**Worked outcome:** the accepted request returns publication version `6`, persists exactly one `evt-E12-v6` intent, and lets Billing project the change asynchronously. A competing request receives `409` without a duplicate event. Replacing the two handler imports with the `EpisodePublished` contract removes the source cycle and makes either feature deletable without editing the other's internals.

**Scaling failure and isolation:** a tenfold audiogram burst saturates a shared worker client and delays publishing when both use the same unbounded connection pool. Give Audiogram a queue, concurrency `12`, and idempotency key `episode_id + render_revision`; give Publishing its own bounded database and client resources. Queue depth and oldest render age then expose rendering pressure without consuming publication capacity.

**Edge cases:** concurrent publication attempts need version checks, queue retries need idempotent render keys, and partial failure needs a durable `render_pending` state. Ordering matters when an episode is unpublished while an older render completion arrives; compare publication or render revisions before applying completion. Event schemas and database migrations remain owned compatibility surfaces even when all slices deploy together.

**Sketch** (illustrative pseudocode, not runnable):

```text
slice PublishEpisode:
  input: {episode_id, expected_version, actor}
  handler:
    authorize(actor)
    transaction:
      publish_with_version(input)
      outbox.insert EpisodePublished{episode_id, publication_version, event_id}
  resources: {db_pool: 8, timeout: 1s}

slice Audiogram:
  trigger: AudiogramRequested
  concurrency: 12
  idempotency_key: episode_id + render_revision

boundary_test:
  forbid: slice_a imports slice_b.handler
  allow: versioned contracts and tiny shared value types
```

## Trade-offs

- **Benefit — feature cohesion:** changes land in one place, implementation choices stay local, and dead features can delete cleanly when their events and data are also owned.
- **Cost — selective duplication:** similar code may appear across slices, and without ownership the shared kernel either starves or swells.
- **Cost — governance effort:** local idioms and resource choices require explicit import, security, schema, and observability conventions so independence does not become inconsistency.

## When to Use / When Not to Use

Use when:
- Cross-layer edits dominate delivery and most features have independent reasons to change within a shared deployable.
- Feature teams need local storage or workflow choices, and import checks can prevent private handlers from becoming public APIs.
- A new capability has uncertain policy; a simple slice is cheaper to evolve or delete than a reusable enterprise layer.

Avoid when:
- One regulated domain rule must be identical across every capability and no owner can enforce shared contracts; a layered policy service or explicitly owned shared kernel is safer.
- The application is a few stable CRUD screens whose shared conventions already make changes cheap; per-slice customization adds unnecessary variation.
- The actual goal is independent deployment, autoscaling, or data isolation; those require a modular monolith or service boundary in addition to feature folders.

## Anti-pattern / Failure Mode

- **Misuse:** treating feature autonomy as permission to bypass shared security, migration, or observability governance.
- **Review signal:** slices invent incompatible authorization checks, unmanaged schemas, or untraceable side effects in the name of staying independent.

## Failure Modes / Trade-offs

- **Shared-kernel gravity:** entitlement rules, UI formatting, persistence, and transport types accumulate in `common`. Every slice then ships in lockstep and deletion becomes risky. Require a named policy owner and dependency evidence before promoting code.
- **Copy-paste divergence:** duplicated authorization or money logic drifts across slices. Promote the third proven repetition to a contract with one policy owner, not a helper full of options.
- **Accidental distributed monolith:** handlers directly invoke other handlers until a feature change triggers a broad build. Import checks and consumer-driven contract tests expose the coupling.
- **Change trade-off:** local choices and clean feature deletion speed delivery, but inconsistent slice idioms can make cross-feature maintenance and platform governance harder.

**Ownership review.** A slice should have a named feature owner and a reason to change; utility folders with callers from every slice belong to a platform contract or need splitting.

**Contract review.** Events and public queries crossing slices need compatibility tests just as network APIs do, even when current calls remain in-process. Record the version and idempotency expectations beside each contract.

**Resource review.** Measure each slice's database, queue, and downstream usage separately so a convenient shared client does not erase backpressure boundaries.

- **Duplication trade-off:** copying a tiny formatting rule can be safer than sharing a volatile helper, but copying regulated decisions creates unacceptable drift.
- **Discovery trade-off:** feature folders make behavior easy to locate, while global policies become harder to inventory without a registry of cross-cutting composition.
- **Deletion trade-off:** clean deletion works only when database migrations, events, schedules, and dashboards are also owned and retired with the slice.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Several feature teams with mostly independent requirements | **Use** slices and automated import boundaries to reduce cross-team edits. |
| Tight delivery budget and high feature churn | **Use** simple per-slice implementations instead of building reusable layers up front. |
| Strong enterprise mandate for identical persistence and workflow style | **Avoid** unrestricted slice-by-slice technology choices; standardize a thin composition root. |
| Compliance-sensitive authorization or money rules | **Use cautiously:** centralize those policies under explicit owners rather than accepting independent duplicates. |

## Related Patterns

- [Layered](layered.md) — the technical-layer organization that slices replace; compare before choosing.
- [Clean](clean.md) — can be combined per-slice with its own mini use case when rules need rigor.
- [Hexagonal](hexagonal.md) — slices can each expose their own ports if swappable infrastructure matters.
- [Small Batch](../../principles/development.md#87-small-batch-principle) — slices ship independently.
- [Multi-Tenant SaaS](../../practice/multi-tenant-saas.md) — slices isolate tenants.
