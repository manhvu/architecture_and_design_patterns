# Iterator — Depth

> Main page: [iterator](../iterator.md).

## Basic Recap

Iterator provides sequential access to elements without exposing the underlying
collection's representation. It encapsulates traversal state and offers a common
way to advance and detect completion. Collections can therefore support arrays,
trees, streams, or remote pages behind a consistent consumption model. An
iterator is not automatically a snapshot or a transaction; its consistency and
resource lifetime must be stated separately.

## Complex Scenario

An audit service streams security events from a database cursor to an export
worker. The iterator requests pages as needed and exposes each event in a stable
format, so the exporter neither loads the full table nor constructs SQL. A cursor
token records the last event key, and the iterator owns the cursor's closure.
Consumers can process days of history with bounded memory while the storage
engine continues to optimize page access.

**Edge cases**

- **Ordering:** New inserts and updates during traversal can duplicate or skip
  events unless the query uses a keyset cursor and a defined high-water mark or
  snapshot.
- **Partial failure:** A failed page request should preserve the last committed
  cursor; after bounded retries, the iterator must close resources and surface
  the failure rather than silently ending the export.
- **Memory pressure:** Fetching the next page must be bounded and backpressured,
  because prefetching aggressively can recreate the full-table memory problem.

Completion should mean the defined range is exhausted, not that one transient
page request happened to fail.

**Sketch** (illustrative pseudocode, not runnable):

```text
AuditIterator.next():
    if buffer.empty:
        if finished:
            return End
        page = fetchPageAfter(cursor, highWaterMark, pageLimit)
        buffer = page.events
        cursor = page.nextCursor
        finished = page.exhausted
    return buffer.removeFirst()

Export.run(iterator):
    try:
        while iterator.hasNext:
            event = iterator.next()
            sink.append(event)
    finally:
        iterator.close()
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Iterator becomes an excuse to expose mutable internals or
  to hide unbounded network work behind a seemingly cheap `next` call. Methods
  such as `hasNext` that advance the cursor create duplicates and make ordinary
  loops unreliable.
- **Review signal:** Look for offset pagination over changing data, page failures
  mapped to end-of-stream, iterators without close operations, and traversal
  state shared between consumers. Export metrics should include pages fetched,
  retry counts, and the final cursor so a truncated file cannot be mistaken for
  a successful complete traversal.