# Adapter — Depth

> Main page: [adapter](../adapter.md).

## Basic Recap

Adapter exposes the interface a client expects while translating calls and data
to an incompatible collaborator. It allows existing code and a legacy or vendor
component to cooperate without changing either one's core model. Translation
can include parameter shapes, error categories, and protocol details, but the
client-facing contract must remain meaningful. An adapter is a boundary, not a
new home for unrelated business workflow.

## Complex Scenario

A warehouse fulfillment service reserves stock through a small `InventoryPort`,
but an acquired warehouse only offers a legacy SOAP client with compound keys
and numeric status codes. An `InventoryAdapter` converts the reservation command,
adds correlation metadata, invokes the client, and maps its reply into a domain
result. The fulfillment service continues to speak in stock units and reservation
identifiers. Vendor-specific throttling and XML remain confined to the boundary.

**Edge cases**

- **Retries:** A timeout may occur after the legacy system reserved stock; retry
  logic must send the same correlation key and query ambiguous outcomes before
  issuing another reservation.
- **Partial failure:** A reply containing accepted and rejected lines must not be
  flattened into one success boolean; the port needs an explicit partial result.
- **Ordering:** Status codes and line numbers may arrive out of request order, so
  results should be matched by stable line identifiers rather than list position.

The adapter may translate failure semantics, but it should not silently invent
strong guarantees the legacy API cannot provide.

**Sketch** (illustrative pseudocode, not runnable):

```text
InventoryAdapter.reserve(command):
    legacyRequest = toLegacyLines(command)
    legacyRequest.correlation = command.reservationKey

    reply = legacyClient.reserveOrQuery(legacyRequest)
    if reply.outcome == UNKNOWN:
        return ReservationPending(command.reservationKey)

    return ReservationResult(
        accepted = mapByLineId(reply.accepted),
        rejected = mapByLineId(reply.rejected),
        reservationKey = command.reservationKey
    )
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** The adapter grows allocation rules, pricing decisions, and
  orchestration for several systems until fulfillment behavior can only be
  understood by reading vendor translation code. Another misuse is adapting an
  interface mechanically while leaking its exceptions and sentinel values.
- **Review signal:** Look for domain services importing legacy types, adapter
  methods with many unrelated responsibilities, or callers catching SOAP faults
  directly. Tests should include ambiguous replies and partial results; a suite
  that only verifies one-to-one field mapping misses the risky part of the seam.