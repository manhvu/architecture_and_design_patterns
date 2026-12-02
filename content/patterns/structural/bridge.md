# Bridge

## Intent

Split a user-facing abstraction from the implementation primitives it delegates to, allowing the two dimensions to evolve independently. Composition replaces a subclass for every combination of abstraction and implementation.

## Motivation

A shop sells two device brands—a Sony TV and an LG speaker—and two remotes—a basic remote and a mute remote. Encoding every pair as its own class, such as `BasicSonyRemote` and `MuteLgRemote`, means each new brand multiplies the remote code and each new remote feature repeats brand handling. A remote instead keeps a reference to the `Device` implementor contract and delegates power or mute primitives to it. Adding a brand now requires one device implementation, and adding a remote feature requires one abstraction, while existing opposite-side code remains usable.

## Structure

**How to read this diagram:** the composition root pairs any remote abstraction with any device implementor. Remotes own user-facing control flow; devices own brand-specific primitives, and the contract between them prevents the two hierarchies from merging.

```mermaid
flowchart LR
  Root["Composition root<br/>pairs remote with device"] -->|injects implementor| Basic["BasicRemote<br/>abstraction"]
  Root -->|injects implementor| Mute["MuteRemote<br/>refined abstraction"]
  Basic -->|delegates power flow| Device["Device<br/>implementor contract"]
  Mute -->|delegates mute primitive| Device
  Sony["SonyTV<br/>concrete implementor"] -->|implements| Device
  LG["LGSpeaker<br/>concrete implementor"] -->|implements| Device
```

- **Abstraction (`BasicRemote`)** — owns the user-facing power workflow and delegates device operations through `Device`.
- **Refined abstraction (`MuteRemote`)** — adds a mute control without depending on a concrete brand.
- **Implementor (`Device`)** — defines portable implementation primitives such as `turn_on` and `mute`, including their result and failure semantics.
- **Concrete implementors (`SonyTV`, `LGSpeaker`)** — fulfill those primitives with brand-specific mechanisms.
- **Composition root** — chooses the remote/device pairing; neither hierarchy contains selection conditionals for the other.

## Consequences

- **Benefit:** abstractions and implementations gain new variants independently, so growth is additive rather than a cross-product of combined subclasses.
- **Cost:** an extra delegation boundary introduces more types and makes a simple call less direct to trace.
- **Boundary:** the split pays off only when the axes genuinely vary independently; a shared portable contract must also avoid leaking vendor-specific requests and responses.

## Basic Recap

Bridge places workflow above a deliberate primitive boundary and platform mechanisms below it. The abstraction decides what a user-level operation means, while the implementor decides how a particular provider executes each primitive. Unlike Adapter, which retrofits an existing mismatch, Bridge is normally designed before the combinations multiply. Strategy can replace one algorithm behind a stable context, but Bridge is the better model when both the high-level workflow family and the low-level provider family need their own variants.

## Complex Scenario

A signing platform supports single-document and batch-signing workflows, and it can use either a local hardware security module or a cloud signing provider. A `SigningFlow` abstraction handles documents, user consent, and completion rules; a `Signer` implementor performs provider-specific signing primitives. Adding a workflow should not require provider subclasses, and adding a provider should not duplicate consent policy. Portable signing requests and item-level results keep vendor response objects below the bridge.

**Scenario handoff:** `BasicRemote` and `MuteRemote` correspond to `SingleSigningFlow` and `BatchSigningFlow` (the abstraction variants), `Device` corresponds to `Signer` (the implementor), and `SonyTV` and `LGSpeaker` correspond to `HsmSigner` and `CloudSigner`. The constraint changes from device control to non-transactional provider work: one document can be signed before another fails, so the abstraction must preserve progress rather than assume rollback.

### Worked batch and recovery trace

Start with consent for batch `batch-7`, documents `doc-a` and `doc-b`, and a `BatchSigningFlow` paired with `CloudSigner`. The main result signs `doc-a` and records a rejection for `doc-b`, producing an item-level partial outcome.

**How to read this diagram:** consent and batch policy stay in the abstraction, while each signing primitive crosses to the selected implementor. The alternative uses the same stable request key to resume an uncertain item instead of treating a timeout as proof that no signature exists.

```mermaid
sequenceDiagram
  autonumber
  participant C as Client
  participant B as BatchSigningFlow<br/>refined abstraction
  participant S as CloudSigner<br/>concrete implementor

  C->>B: execute(docs=[doc-a, doc-b], consent=batch-7)
  B->>B: verifyConsent(batch-7)
  B->>S: signOrResume(key=batch-7:doc-a)
  S-->>B: signed(doc-a)
  B->>S: signOrResume(key=batch-7:doc-b)
  alt Provider rejects doc-b
    S-->>B: failed(doc-b, reason)
    B-->>C: ResultSet(signed=[doc-a], failed=[doc-b])
  else Provider outcome is unknown
    S--xB: timeout for batch-7:doc-b
    B->>S: signOrResume(same key=batch-7:doc-b)
    S-->>B: original result or resumed result
    B-->>C: ResultSet with item-level status for both documents
  end
```

1. The client selects a batch workflow but supplies no cloud-specific batch logic; the composition root has already paired the flow with `CloudSigner`.
2. `BatchSigningFlow` verifies consent and derives a stable key for each document. It delegates only the portable signing primitive to the implementor.
3. `doc-a` returns signed. When `doc-b` is rejected, the abstraction records that item without discarding the earlier signature, then returns `signed=[doc-a]` and `failed=[doc-b]`.
4. If `doc-b` instead times out, `signOrResume` uses `batch-7:doc-b` again. The provider can recognize or resolve the original operation, and the caller still receives explicit per-document status rather than an assumed atomic batch result.

### Edge cases

- **Retries:** Repeating a batch after a timeout must carry stable request keys; the flow can resume completed items without assuming every provider call was rolled back.
- **Partial failure:** Some documents may be signed before another fails, so the abstraction needs item-level status and a policy for acceptable partial completion.
- **Concurrency:** A flow object should not switch its signer mid-operation; concurrent jobs may use separate bridge instances with isolated credentials.
- **Boundary drift:** Keep orchestration above the bridge and primitive capabilities below it. Moving vendor-specific batch workflow into both sides erodes their independence.

**Sketch** (illustrative pseudocode, not runnable):

```text
BatchSigningFlow.execute(documents, consent):
    verifyConsent(consent)
    results = resultStore.forBatch(consent.batchKey)
    for document in documents:
        request = portableRequest(document, consent.batchKey)
        prior = results.completed(request.key)
        if prior exists:
            continue
        outcome = signer.signOrResume(request)
        results.record(document.id, outcome)
    return results.summarize()

SingleSigningFlow.execute(document, consent):
    verifyConsent(consent)
    request = portableRequest(document, consent.key)
    return signer.signOrResume(request)
```

## When to Use / When Not to Use

Use when:

- Two dimensions, such as controls × devices or workflows × providers, would otherwise multiply into combined classes.
- Either side is expected to grow on its own release cycle and can honor a stable primitive contract.
- Contract tests can pair every abstraction with every implementor without bespoke combined subclasses.

Avoid when:

- Only one remote and one device exist with no credible independent variation; a direct call is simpler.
- The two sides always change in lockstep or share one workflow, making the second hierarchy ceremonial.
- The real need is to retrofit an incompatible legacy interface; use Adapter. If callers only select one peer algorithm for one stable step, Strategy introduces less structure.

## Examples

Links to runnable code (same signing-flow scenario, four languages):

- `examples/elixir/bridge/`
- `examples/dart/bridge/`
- `examples/go/bridge/`
- `examples/rust/bridge/`

Expected outcome: each implementation prints provider-specific signing results, an item-level partial-failure representation, and stable-key retry or completed-item guidance. Elixir, Dart, and Go also print bridge-isolation guidance, while single-flow and batch details vary by language. These are compact teaching simulations, not proofs of distributed exactly-once signing; wording and line counts differ.

Rendered output and source: [Example Gallery](../../examples/gallery.md#bridge).

## Anti-pattern / Failure Mode

- **Misuse:** splitting one stable dimension into parallel abstraction and implementation hierarchies.
- **Review signal:** both sides change in lockstep and every abstraction method merely duplicates an implementor method.

A second failure is **putting policy on the wrong side**. Provider conditionals in `SigningFlow` make adding a signer edit every workflow, while consent or batch policy inside `CloudSigner` duplicates domain rules across providers. Portable contracts should expose item identity and uncertainty without leaking vendor response objects. Review cross-product contract tests, stable-key recovery, and credential isolation; a green single-provider test does not establish independence or safe partial completion.

## Related

- [Adapter](adapter.md) — Bridge separates two planned dimensions; Adapter retrofits one existing component to a different contract.
- [Strategy](../behavioral/strategy.md) — Strategy varies one selected step behind a stable context; Bridge gives both workflow and provider families their own hierarchies.
- [Composition over Inheritance](../../principles/general-design.md#12-composition-over-inheritance) — the bridge reference replaces combined subclasses with composed variation.

## Exercise

1. Add a Philips TV implementor with no remote edits and a sleep-timer abstraction that works with any device. Demonstrate both new units with the existing opposite side untouched, then explain which independent variation each proves.
2. In one runnable signing example, force the middle document to time out after the provider records it. Resume the batch with the same stable keys and verify that completed documents are not signed twice and that one failed item does not erase successful item results. Also test two concurrent flows with separate signer credentials.

## Self-check

- Why would putting `if provider == cloud` in each signing flow defeat the pattern? <details><summary>Answer</summary>Provider variation has leaked into every abstraction, so a new provider edits all workflows. Move that mechanism behind the `Signer` implementor and keep requests portable.</details>
- A team adds matching flow and signer classes for every provider release. What evidence would justify keeping or removing the bridge? <details><summary>Answer</summary>Keep it only if workflows and providers can change independently through a stable primitive contract. If every change requires paired edits and pass-through methods, collapse to direct composition or a simpler single interface.</details>
- Why is a successful batch retry test insufficient if it checks only the final document count? <details><summary>Answer</summary>A count can hide duplicate signatures or lost item failures. Assert stable request identities, provider call counts, resumed completed items, and explicit status for every document.</details>
