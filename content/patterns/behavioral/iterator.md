# Iterator

## Intent

Provide sequential access to collection elements through a separate traversal object without exposing the collection's storage or indexing scheme. The iterator owns position, advancement, completion, and any resource lifetime required by that traversal.

## Motivation

A music player displays songs from a playlist currently backed by a list. If the screen indexes that list directly, changing storage to a remote stream or paged cache forces UI changes and exposes mutation details the playlist wanted to hide. The player also has no consistent way to represent end-of-stream or release a remote cursor.

Iterator gives the player a small traversal contract: request the next song, observe completion, and close when finished. A playlist iterator tracks position and translates storage-specific access into that contract. The screen therefore stays unchanged as storage evolves, and two independent iterators can traverse the same playlist without sharing a cursor.

## Structure

**How to read this diagram:** the playlist creates a traversal object but does not reveal its song list. The player depends on the iterator contract, and the concrete playlist iterator alone translates `next` into access to collection storage.

```mermaid
flowchart LR
  Player["Player screen<br/>client"] -->|requests next item| Iterator["Iterator<br/>next and completion contract"]
  PlaylistIt["PlaylistIterator<br/>concrete iterator"] -->|implements| Iterator
  Playlist["Playlist<br/>collection"] -->|creates independent traversal| PlaylistIt
  PlaylistIt -->|reads hidden position and storage| Playlist
  Playlist -->|contains privately| Songs["Songs A, B, C<br/>elements"]
  Player -->|closes traversal| Iterator
```

- **Player screen (client)** — consumes elements and completion without knowing list indexes, remote pages, or cursor tokens.
- **Iterator** — defines advancement, end-of-stream behavior, failure semantics, and closure.
- **PlaylistIterator** — owns one traversal position and converts storage access into the common contract.
- **Playlist (collection)** — owns its elements and creates independent iterators without exposing mutable storage.
- **Songs** — remain collection elements rather than navigation responsibilities leaked into the player.

## Consequences

- **Benefit:** traversal policy and collection representation can change independently, and multiple consumers can hold separate positions over one collection.
- **Benefit:** remote or lazy sources can expose bounded, on-demand work through the same consumption model as in-memory collections.
- **Cost:** an extra object and lifecycle are introduced for every traversal; `next` may now perform I/O and fail even though the loop looks synchronous and cheap.
- **Boundary condition:** iteration is not automatically a snapshot or transaction. Ordering under mutation, retry behavior, page size, and guaranteed closure must be explicit, especially for database and network cursors.

## Basic Recap

The collection owns storage, while each iterator owns one walk through that storage. This separation hides representation and makes completion part of a uniform client protocol. It does not by itself define consistency, ordering, or cleanup for a changing or remote source. Observer pushes subsequent values to subscribers, whereas Iterator lets the consumer pull and control the pace.

## Complex Scenario

An audit export streams security events from a database cursor. `AuditIterator` requests keyset pages only when its buffer is empty and exposes events in a stable format, so the exporter neither loads the table nor constructs SQL. A cursor records the last committed event key, a high-water mark fixes the range being exported, and the iterator owns cursor closure. The consumer processes days of history with bounded memory while storage continues to optimize page access.

**Scenario handoff:** the player becomes `Export`, the playlist becomes `EventSource`, and `PlaylistIterator` becomes `AuditIterator`. Songs become audit events, while the hidden list position becomes a keyset cursor plus a bounded page buffer. The constraint that changes is reliability: end-of-playlist is simple, but end-of-export must be distinguished from a failed page, and every exit must close database resources.

### Worked paging, completion, failure, and close trace

Start with events `1..5`, `highWaterMark=5`, `pageLimit=2`, and cursor `0`. The first page supplies events 1 and 2. One alternative fails the next page after two attempts; the other completes pages `[3,4]` and `[5]` before closing normally.

**How to read this diagram:** calls above the alternatives show one page being fetched and consumed. The failure branch preserves the last committed cursor and closes without claiming completion; the success branch reaches `End` only after the defined range is exhausted and then closes.

```mermaid
sequenceDiagram
  autonumber
  participant Export
  participant Iterator as AuditIterator
  participant Source as EventSource
  participant Sink

  Export->>Iterator: next(cursor=0, highWater=5, limit=2)
  Iterator->>Source: fetchPageAfter(0, 5, 2)
  Source-->>Iterator: events=[1,2], nextCursor=2, exhausted=false
  Iterator-->>Export: event-1
  Export->>Sink: append(event-1)
  Export->>Iterator: next()
  Iterator-->>Export: event-2 from buffer
  Export->>Sink: append(event-2)

  alt Page after cursor 2 fails twice
    Export->>Iterator: next()
    Iterator->>Source: fetchPageAfter(2, 5, 2)
    Source--xIterator: PageUnavailable
    Iterator->>Source: bounded retry fetchPageAfter(2, 5, 2)
    Source--xIterator: PageUnavailable
    Iterator--xExport: PageFailed(lastCommittedCursor=2)
    Export->>Iterator: close()
    Iterator-->>Export: closed with partial export and no completion claimed
  else Remaining pages available
    Export->>Iterator: next()
    Iterator->>Source: fetchPageAfter(2, 5, 2)
    Source-->>Iterator: events=[3,4], nextCursor=4
    Iterator-->>Export: event-3 then buffered event-4 on later calls
    Export->>Sink: append events 3 and 4 in order
    Export->>Iterator: next()
    Iterator->>Source: fetchPageAfter(4, 5, 2)
    Source-->>Iterator: events=[5], nextCursor=5, exhausted=true
    Iterator-->>Export: event-5 then End on later call
    Export->>Iterator: close()
    Iterator-->>Export: closed after complete range 1 through 5
  end
```

### Walkthrough and observable outcome

1. The first `next` has an empty buffer, so `AuditIterator` fetches two events and commits cursor 2. It returns event 1, then serves event 2 from the buffer without another fetch.
2. The exporter appends events in encounter order; its memory contains at most one two-event page plus sink-specific state, not the whole table.
3. If the page after cursor 2 fails twice, the iterator never advances past 2. It surfaces `PageFailed`, and `close` releases the cursor. The sink may contain events 1 and 2, but the export is explicitly partial.
4. If pages remain available, events 3 and 4 arrive from the next page and event 5 from the final page. Only after that range is consumed does a later call return `End`.
5. Normal completion and failure both close the iterator, but only the normal path reports `closed after complete range 1 through 5`. Closure alone is not proof of a complete export.

### Edge cases

- **Concurrent changes:** offset pagination can skip or duplicate rows when inserts shift offsets. Keyset cursors plus a high-water mark or snapshot define a stable range.
- **Partial failure:** preserve the last committed cursor across page errors. After bounded retries, close resources and surface failure rather than returning `End`.
- **Backpressure:** eager prefetch can recreate full-table memory usage. Bound page size and outstanding fetches, and let consumption control demand.
- **Empty and final pages:** an empty first page may validly mean an empty range; an empty page before the declared high-water mark needs a consistent exhausted flag or completion rule to avoid an infinite fetch loop.
- **Early exit and repeated reads:** breaking a loop still requires `finally`-style closure, and reads after close should fail explicitly rather than restart traversal.

**Sketch** (illustrative pseudocode, not runnable):

```text
AuditIterator.next():
    requireNotClosed()
    if buffer.empty:
        if finished:
            return End
        page = fetchWithBoundedRetries(cursor, highWaterMark, pageLimit)
        if page failed:
            raise PageFailed(lastCommittedCursor = cursor)
        buffer = page.events
        cursor = page.nextCursor
        finished = page.exhausted
        if buffer.empty and finished:
            return End
    return buffer.removeFirst()

Export.run(iterator):
    try:
        loop:
            item = iterator.next()
            if item == End:
                markComplete(iterator.lastCommittedCursor)
                break
            sink.append(item)
    finally:
        iterator.close()
```

## When to Use / When Not to Use

Use when:
- Callers need sequential access without depending on representation, index math, cursor tokens, or multiple traversal algorithms.
- Several consumers need independent positions, or lazy and remote collections need a common pull-based contract.
- Page bounds, completion, errors, and closure can be defined as part of the iterator rather than hidden as surprises.

Avoid when:
- Direct language iteration over a stable local list already expresses the need and no storage hiding or lifecycle is involved.
- Consumers need arbitrary indexed access or a relational query; forcing those operations through `next` removes useful capabilities.
- A push-based subscription is the actual requirement; Observer models publication, while Iterator models consumer-driven traversal.

## Examples

Links to runnable code (same audit-export scenario, four languages):

- `examples/elixir/iterator/`
- `examples/dart/iterator/`
- `examples/go/iterator/`
- `examples/rust/iterator/`

Expected outcome: all four programs demonstrate or report bounded page access, cursor preservation on page failure, and the distinction between completion and failure. Elixir consumes from `event-1` through its high-water range and prints `closed=closed`; Go consumes `[e1 e2 e3]` and exercises a failed page; Dart exports two events before failure, closes, and verifies high-water completion; Rust shows pages `[1,2]` and `[3,4]`, a retry, and an explicit closed-read error. Exact line counts and event formatting differ by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#iterator).

## Anti-pattern / Failure Mode

- **Misuse:** an iterator exposes mutable storage or conceals unbounded network work behind an apparently cheap traversal API.
- **Review signal:** callers depend on undocumented ordering or cannot tell whether the loop ended, failed, or leaked its cursor.

Review also for `hasNext` implementations that advance state, shared cursor positions between consumers, offset pagination over changing data, and missing close operations. A remote iterator should document latency and failure at page boundaries instead of pretending every `next` is in-memory. Test empty ranges, exact page multiples, early exit, retry exhaustion, and reads after close. Export metrics should include fetched pages, retries, final cursor, closed status, and a separate completion marker; a closed or partially written file is not evidence of success.

## Related

- [Composite](../structural/composite.md) — Iterator can traverse a uniform tree without exposing nodes or child storage to the client.
- [Observer](observer.md) — Iterator pulls at the consumer's pace; Observer pushes notifications when the subject publishes them.
- [Information Hiding](../../principles/general-design.md#14-information-hiding-principle) — explains why storage and cursor representation remain behind the traversal contract.

## Exercise

1. Extend one runnable export to events `1..5` with page size 2 and a failing page after cursor 2. Verify that two events are exported, the cursor remains 2 after bounded retries, resources close, and no completion marker is written.
2. Retry successfully and verify ordered completion through event 5, including one final page of size 1 and a read-after-close error. For the introductory playlist, add a fixed-seed shuffle iterator and prove the unchanged player visits each song once while two simultaneous walks retain independent positions.

## Self-check

- Why must a failed page not be treated as end-of-stream? <details><summary>Answer</summary>Failure means the remaining range is unknown, not exhausted. Returning completion would silently truncate the export and could acknowledge work that never arrived.</details>
- Why are closure and completion separate outcomes? <details><summary>Answer</summary>Closure releases resources on success, failure, or early exit. Completion additionally proves that the defined range was consumed.</details>
- When is Observer a better fit than Iterator? <details><summary>Answer</summary>When the source determines when new values are published and subscribers react, rather than each consumer pulling through a finite range at its own pace.</details>
