# Decorator — Depth

> Main page: [decorator](../decorator.md).

## Basic Recap

Decorator adds behavior around an object while preserving the interface callers
already use. Decorators can be layered, so independent capabilities such as
metrics, authentication, or caching compose without a subclass for every stack.
Each wrapper normally delegates to an inner component and contributes work
before or after that call. Composition order becomes part of the behavior and
must be designed rather than treated as incidental wiring.

## Complex Scenario

An internal HTTP client starts with a minimal transport and is decorated with
authentication, retries, caching, and metrics. Application services see only the
standard client interface regardless of the stack selected for an endpoint. The
team must decide whether retries sit outside authentication so refreshed headers
are generated per attempt, and whether metrics measure each attempt or the whole
logical request. Those semantics come from wrapper placement, not from the base
transport.

**Edge cases**

- **Retries:** A retry decorator inside a cache may bypass caching on later
  attempts, while one outside it may repeat cache failures; the desired behavior
  needs an explicit sequence.
- **Concurrency:** Reusing one decorator with per-request mutable fields can mix
  headers and timing data, so request state belongs in invocation context.
- **Partial failure:** A response received before a metrics backend fails should
  not turn into a failed business request unless observability is deliberately
  made mandatory.

A composition root should name the full stack and document its order instead of
letting each module add another invisible wrapper.

**Sketch** (illustrative pseudocode, not runnable):

```text
transport = HttpTransport()
attempts = MetricsDecorator(
    AuthDecorator(transport, tokenSource),
    scope = PER_ATTEMPT
)
logical = MetricsDecorator(
    RetryDecorator(attempts, retryPolicy),
    scope = PER_REQUEST
)
client = CacheDecorator(logical, cachePolicy)

response = client.send(request)
# Authentication is refreshed per attempt; request metrics surround retries.
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Critical business rules hide in long wrapper stacks, and
  changing one decorator's position silently changes security or consistency.
  Decorators that expose new required methods also force callers to downcast,
  defeating transparent substitution.
- **Review signal:** Look for anonymous chains assembled in several places,
  decorators with different interface behavior, and tests that exercise only
  one wrapper at a time. Duplicate metric counts, surprising cache hits, and
  authentication traces with stale tokens are operational clues that ordering
  assumptions were never made explicit.