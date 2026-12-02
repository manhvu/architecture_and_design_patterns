# Adapter

## Intent

Let a client written against one interface reuse a component built for a different interface by placing a translator between them. The adapter owns conversion of calls, data, and results so neither the client nor the existing component needs rewriting.

## Motivation

A report sender knows a single step: `print(doc)`. The office printer, however, is an older model that only understands `old_print(text)` with its own setup quirks. Rewriting the sender for one machine would spread vendor details through new code, while replacing a working printer is expensive. A `PrinterAdapter` accepts `print(doc)`, extracts the text and settings the legacy device needs, and translates its status back into the sender's result type. The sender can now use the old device without learning its protocol, and the printer remains unchanged.

## Structure

**How to read this diagram:** the client depends on the target contract, not on the legacy type. The adapter implements that target and wraps the adaptee, translating in both directions across the boundary.

```mermaid
flowchart LR
  Root["Composition root<br/>supplies compatible printer"] -->|injects target| Client["ReportSender<br/>client"]
  Client -->|calls print doc| Target["Printer<br/>target abstraction"]
  Adapter["PrinterAdapter<br/>wrapper and translator"] -->|implements| Target
  Adapter -->|old_print translated text| Legacy["LegacyPrinter<br/>adaptee component"]
```

- **Client (`ReportSender`)** — owns the report workflow and knows only the `print(doc)` shape and its documented results.
- **Target (`Printer`)** — is the client-facing abstraction; it defines the compatible call and result contract.
- **Adapter (`PrinterAdapter`)** — is the wrapper that implements the target, converts inputs, invokes the adaptee, and maps outputs and failures back.
- **Adaptee (`LegacyPrinter`)** — is the existing component whose useful behavior and mismatched `old_print(text)` interface are preserved.
- **Composition root** — connects an adapter to the client so legacy construction details do not leak into the workflow.

## Consequences

- **Benefit:** existing, tested behavior becomes reusable through a new contract without editing either side; vendor exceptions and data shapes have one containment point.
- **Cost:** debugging crosses an extra layer, and conversion can add allocation, serialization, or protocol overhead.
- **Boundary:** translation can reconcile representation and error categories, but it cannot honestly turn a weak or ambiguous legacy operation into an atomic, exactly-once one.

## Basic Recap

Adapter moves compatibility work out of both collaborators and into a replaceable boundary. The client keeps its model, the adaptee keeps its implementation, and the adapter proves that their inputs, outputs, and failure meanings can correspond. Use Facade instead when the main burden is coordinating many subsystem calls behind a simpler task, and Proxy when the interface already matches but access must be controlled. If allocation or pricing rules begin appearing in translation code, the adapter has become an application service rather than a compatibility seam.

## Complex Scenario

A warehouse fulfillment service reserves stock through a small `InventoryPort`, but an acquired warehouse only offers a legacy SOAP client with compound keys and numeric status codes. An `InventoryAdapter` converts the reservation command, adds correlation metadata, invokes the client, and maps its reply into a domain result. The fulfillment service continues to speak in stock units and reservation identifiers, while vendor-specific throttling and XML remain confined to the boundary.

**Scenario handoff:** `ReportSender` corresponds to `FulfillmentService` (the client), `Printer` to `InventoryPort` (the target abstraction), `PrinterAdapter` to `InventoryAdapter` (the translating wrapper), and `LegacyPrinter` to `LegacySoapClient` (the adaptee). The constraint changes from local method-shape conversion to distributed uncertainty: a missing reply no longer proves that no reservation happened.

### Worked reservation and ambiguity trace

Start with reservation `res-42`, requested lines `line-1` and `line-2`, and a legacy reply that reports `line-2` rejected before `line-1` accepted. The main trace therefore produces a partial result rather than one success boolean.

**How to read this diagram:** requests cross from the domain into the legacy protocol through the adapter, and replies cross back as domain results. The lower alternative preserves the same correlation key when the outcome is unknown instead of claiming success or blindly creating another reservation.

```mermaid
sequenceDiagram
  autonumber
  participant F as FulfillmentService<br/>client
  participant A as InventoryAdapter<br/>adapter
  participant L as LegacySoapClient<br/>adaptee

  F->>A: reserve(key=res-42, lines=[line-1, line-2])
  A->>L: reserveOrQuery(correlation=res-42, compoundLines)
  alt Known out-of-order reply
    L-->>A: rejected=[line-2], accepted=[line-1]
    A-->>F: ReservationResult(PARTIAL, accepted=line-1, rejected=line-2)
  else Ambiguous timeout
    L--xA: UNKNOWN for res-42
    A->>L: query(correlation=res-42)
    alt Query remains unknown
      L-->>A: UNKNOWN
      A-->>F: ReservationPending(res-42)
    else Query resolves original request
      L-->>A: known reply for res-42
      A-->>F: mapped ReservationResult
    end
  end
```

1. `FulfillmentService` sends one domain command and never constructs XML or numeric status codes.
2. `InventoryAdapter` builds the compound legacy request and attaches `res-42` as its correlation identity.
3. In the known path, the adapter matches statuses by stable line identifier, not response position, and returns `PARTIAL` with `line-1` accepted and `line-2` rejected. Both facts remain observable to fulfillment.
4. In the ambiguous path, the adapter queries with the same key. An unresolved answer becomes `ReservationPending`; only a resolved original request becomes a mapped reservation result.

### Edge cases

- **Retries:** A timeout may occur after the legacy system reserved stock. Retry logic must send the same correlation key and query ambiguous outcomes before issuing another reservation.
- **Partial failure:** A reply containing accepted and rejected lines must not be flattened into one success boolean; the port needs an explicit partial result.
- **Ordering:** Status codes and line numbers may arrive out of request order, so results should be matched by stable line identifiers rather than list position.
- **Semantic limits:** The adapter may translate failure semantics, but it should not silently invent strong guarantees the legacy API cannot provide.

**Sketch** (illustrative pseudocode, not runnable):

```text
InventoryAdapter.reserve(command):
    legacyRequest = toLegacyLines(command)
    legacyRequest.correlation = command.reservationKey

    reply = legacyClient.reserveOrQuery(legacyRequest)
    if reply.outcome == UNKNOWN:
        reply = legacyClient.query(command.reservationKey)
    if reply.outcome == UNKNOWN:
        return ReservationPending(command.reservationKey)

    return ReservationResult(
        status = reduceStatuses(reply),
        accepted = mapByLineId(reply.accepted),
        rejected = mapByLineId(reply.rejected),
        reservationKey = command.reservationKey
    )
```

## When to Use / When Not to Use

Use when:

- A working legacy or vendor component has the behavior you need but speaks a different interface than your client expects.
- You want one tested boundary for third-party data shapes, exceptions, and protocol quirks while the domain keeps its own model.
- Contract tests can cover both field conversion and meaningful failure mapping.

Avoid when:

- Both sides are new and yours to design; agree on one direct interface instead of planning a permanent translation layer.
- The mismatch is behavioral rather than representational; redefine the port or workflow instead of pretending a translator supplies missing semantics.
- One call must coordinate several subsystems into a simpler task; use Facade. If the interface already matches and the goal is lazy loading, caching, or authorization, use Proxy.

## Examples

Links to runnable code (same inventory-reservation scenario, four languages):

- `examples/elixir/adapter/`
- `examples/dart/adapter/`
- `examples/go/adapter/`
- `examples/rust/adapter/`

Expected outcome: every implementation prints accepted and rejected reservation information, preserves an ambiguous outcome through a correlation key or pending result, and reports identifier-based handling of out-of-order replies. Dart additionally performs an immediate same-key retry, while the other implementations expose pending or query-oriented outcomes. Wording, accepted line values, and line counts vary by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#adapter).

## Anti-pattern / Failure Mode

- **Misuse:** wrapping every collaborator in adapters instead of establishing one clear contract.
- **Review signal:** chains of adapters translating other adapters while domain code still catches vendor exceptions.

The deeper risk is **semantic leakage hidden by syntactic success**. Field mapping tests can pass while `UNKNOWN` is treated as rejection, partial shipments become success, or duplicate retries create second reservations. Keep SOAP types and sentinel values out of domain services, test ambiguous and out-of-order replies at the port boundary, and make pending or partial outcomes visible to callers. If the adapter grows allocation rules, pricing decisions, or orchestration for several systems, move those policies to an application service and leave this seam focused on translation.

## Related

- [Facade](facade.md) — Adapter translates one incompatible contract; Facade simplifies coordination across several subsystem components.
- [Proxy](proxy.md) — Adapter presents a different target interface; Proxy preserves the subject interface while controlling access or cost.
- [Postel's Law](../../principles/api.md#78-postels-law-robustness-principle) — tolerant readers pair well with adapters, but tolerance must not erase meaningful failures.

## Exercise

1. Add a second legacy device whose step is `fax(number, text)`. Wrap it in a new adapter behind the same `print(doc)` contract using a fixed destination number, without touching the client. Both printer and fax adapters must print their two expected lines.
2. Extend one runnable inventory example with an unknown first reply followed by an out-of-order partial reply. Verify that the same reservation key is used for resolution, accepted and rejected lines remain distinct, and a still-unknown query produces pending rather than success. Explain why a blind second reservation would be unsafe.

## Self-check

- A vendor returns `UNKNOWN`, and the adapter converts it to an empty accepted list so the caller can treat it as rejection. What is wrong? <details><summary>Answer</summary>The original request may have reserved stock. Preserve an explicit pending or ambiguous outcome and resolve it with the same correlation key instead of inventing a definitive failure.</details>
- Why is a facade not the right solution when only the legacy method names and reply shapes differ? <details><summary>Answer</summary>The problem is interface compatibility, not coordination of a multi-subsystem routine. An adapter isolates that translation without taking ownership of a larger workflow.</details>
- Two adapter implementations pass field-mapping tests, but one retries immediately after every timeout. Which additional tests matter most? <details><summary>Answer</summary>Exercise post-commit timeouts, same-key resolution, duplicate prevention, partial replies, and out-of-order identifiers. Those tests verify semantics across the boundary rather than just data conversion.</details>
