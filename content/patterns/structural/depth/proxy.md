# Proxy — Depth

> Main page: [proxy](../proxy.md).

## Basic Recap

Proxy stands in for another object while preserving its interface, adding a
reason for indirection such as lazy loading, access control, remote access, or
resource management. Clients can use the proxy as they would the real subject,
subject to the proxy's documented failure and lifecycle behavior. The real
subject may be created or contacted only when needed. Transparency has limits:
network errors and initialization cost cannot always be hidden honestly.

## Complex Scenario

An ORM session returns a proxy for a customer's large preference document rather
than fetching it with every customer row. The proxy exposes the same document
methods and loads the real value on first property access. Authorization is
checked before the fetch, and successful initialization is reused within the
session. This delays expensive work, but the boundary between an in-memory
property and a database operation must remain visible to performance tooling.

**Edge cases**

- **Concurrency:** Two threads accessing an uninitialized proxy should trigger at
  most one load, or use an explicit single-flight policy, without publishing a
  partially filled document.
- **Partial failure:** Access after the session closes cannot lazy-load; the
  proxy should report that lifecycle error rather than opening a hidden session.
- **Retries:** Retrying a timed-out query must be bounded and must not discard an
  already committed initialization while another caller is consuming it.

Initialization failure should leave a coherent state that either permits a
controlled retry or consistently reports the same terminal failure.

**Sketch** (illustrative pseudocode, not runnable):

```text
DocumentProxy.read(field):
    assertSessionOpen()
    assertReadAllowed(currentPrincipal)

    document = loader.loadOnce(documentKey)
    return document.read(field)

Loader.loadOnce(key):
    if initialized:
        return realDocument
    return singleFlight(key, function:
        loaded = repository.fetchDocument(key)  # bounded policy
        publishAtomically(loaded)
        return loaded
    )
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Proxies surround every property and repository call, making
  routine object access perform hidden queries, authorization changes, or remote
  retries. Lazy proxies returned beyond their session lifetime turn ordinary
  reads into unpredictable runtime failures.
- **Review signal:** Watch for interfaces whose proxy adds surprising checked
  failures, double-checked initialization without safe publication, and loops
  that touch one lazy property per entity. Query counts growing with row count,
  repeated load exceptions, and closed-session errors are strong operational
  evidence that the proxy boundary is being ignored.