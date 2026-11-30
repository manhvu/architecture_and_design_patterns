# Bridge — Depth

> Main page: [bridge](../bridge.md).

## Basic Recap

Bridge separates an abstraction's user-facing behavior from the implementation
mechanism it delegates to. The two sides can vary independently, avoiding a
subclass for every combination of feature and platform. An abstraction defines
the workflow, while an implementor supplies the primitive operations. Unlike an
adapter, a bridge is usually designed up front around two dimensions that are
expected to evolve.

## Complex Scenario

A signing platform supports single-document and batch-signing workflows, and it
can use either a local hardware security module or a cloud signing provider. A
`SigningFlow` abstraction handles documents, user consent, and completion rules;
a `Signer` implementor performs provider-specific signing primitives. Adding a
new workflow should not require provider subclasses, and adding a provider
should not duplicate consent policy. The bridge boundary uses portable signing
requests and results rather than vendor response objects.

**Edge cases**

- **Retries:** Repeating a batch after a timeout must carry stable request keys;
  the flow can resume completed items without assuming every provider call was
  rolled back.
- **Partial failure:** Some documents may be signed before another fails, so the
  abstraction needs item-level status and a policy for acceptable partial
  completion.
- **Concurrency:** A flow object should not switch its signer mid-operation;
  concurrent jobs may use separate bridge instances with isolated credentials.

Keep orchestration above the bridge and primitive capabilities below it. Moving
vendor-specific batch workflow into both sides erodes the independence.

**Sketch** (illustrative pseudocode, not runnable):

```text
BatchSigningFlow.execute(documents, consent):
    verifyConsent(consent)
    results = ResultSet()
    for document in documents:
        request = portableRequest(document, consent.batchKey)
        prior = results.completed(request.key)
        if prior exists:
            continue
        outcome = signer.signOrResume(request)
        results.record(document.id, outcome)
    return summarize(results)

SingleSigningFlow.execute(document, consent):
    verifyConsent(consent)
    return signer.signOrResume(portableRequest(document, consent.key))
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Every abstraction method is a one-line pass-through to an
  identical implementor method, and the two hierarchies always change together.
  The bridge then doubles types without separating genuine axes of variation.
- **Review signal:** Watch for parallel class names added in lockstep, vendor
  types crossing the implementor interface, and conditionals in the abstraction
  that select provider behavior. Tests should combine each flow with each signer
  through contracts rather than requiring a bespoke test class for every pair.