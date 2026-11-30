# Proxy

## Intent

Stand a lightweight stand-in in front of a costly object so loading, access, or bookkeeping happens only when actually needed.

## Motivation

A gallery shows thumbnails for large photos. Loading every full image up front stalls the page, yet skipping the load breaks the display step callers expect. An image proxy offers the same display step, loads the real file on the first view, and serves later views from its cached copy — so scrolling back is instant and the disk is touched exactly once.

## Structure

```mermaid
flowchart LR
  Gallery --> Photo[Photo Contract]
  Photo --> Proxy[Image Proxy]
  Photo --> Real[Real Image]
  Proxy --> Real
```

- Subject (Photo) — the shared display contract.
- Real subject (Real Image) — the costly file load plus display.
- Proxy — holds the same contract, loads the real image lazily on first display, caches afterward.
- Client (Gallery) — displays through the contract, unaware of the lazy load.

## Consequences

- Benefit: expensive work is deferred and done once — startup stays fast and repeats are free.
- Cost / trade-off: first access still pays full price (a visible pause), and caching adds staleness risk if the file changes.

## When to Use / When Not to Use

Use when:

- Construction or loading is costly and often unnecessary (large images, remote resources).
- You need access control, counting, or caching around an object without changing its callers.

Avoid when:

- The object is cheap — the stand-in adds indirection for no gain.
- Freshness matters more than speed and cached copies would silently go stale.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/proxy/`
- `examples/dart/proxy/`
- `examples/go/proxy/`
- `examples/rust/proxy/`

Expected outcome: the first display loads the file from disk; the second display is served from cache.

## Anti-pattern / Failure Mode

- Misuse: A proxy that duplicates the subject's logic instead of delegating.
- Review signal: Proxies stacked so latency and failure modes are opaque.
- See [depth](depth/proxy.md) for edge cases and failure walkthrough.

## Related

- [Decorator](decorator.md) — control access vs add duties.
- [Adapter](adapter.md) — same interface with control vs translated interface.
- [Zero Trust](../../principles/security.md#62-zero-trust-principle) — verify on every access, including through proxies.

## Exercise

Add an access check: displaying a photo named `private.png` must print a denial line and never load the file, while normal photos keep the load-once behavior.

## Self-check

- When does the disk get touched? <details><summary>Answer</summary>Once, on the first display through the proxy — later displays use the cache.</details>
- Proxy vs Decorator: what differs? <details><summary>Answer</summary>Proxy manages access to the real object (lazy load, cache); Decorator adds features around it.</details>
- What is the staleness risk? <details><summary>Answer</summary>If the underlying file changes, the proxy keeps serving its cached copy unless invalidated.</details>
