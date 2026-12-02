# Abstract Factory

## Intent

Provide one creation boundary for a whole family of related products so a client can switch families without mixing incompatible implementations or learning concrete constructors.

## Motivation

A UI kit renders a screen from a requested theme, and its buttons and checkboxes must match: light-theme parts go together, dark-theme parts go together. If `RenderingApp` branches on `theme == dark` wherever it creates a control, one missed branch can put a light button beside a dark checkbox, and every new theme requires another sweep through client code. An abstract factory moves those coordinated choices into one `ThemeFactory`; the app requests both products through that factory and receives a matching pair. Consequently, changing the selected family changes one injected factory rather than the rendering workflow.

## Structure

**How to read this diagram:** `RenderingApp` is the caller, `ThemeFactory` is the family-creation abstraction, and each concrete factory creates its own implementations of the abstract `Button` and `Checkbox` products.

```mermaid
flowchart LR
  App["RenderingApp<br/>client"] -->|requests matching controls| Factory["ThemeFactory<br/>abstract factory"]
  LightFactory["LightThemeFactory<br/>concrete factory"] -->|implements| Factory
  DarkFactory["DarkThemeFactory<br/>concrete factory"] -->|implements| Factory
  Factory -->|creates| Button["Button<br/>abstract product"]
  Factory -->|creates| Checkbox["Checkbox<br/>abstract product"]
  LightFactory -->|creates| LightButton["LightButton"]
  LightFactory -->|creates| LightCheckbox["LightCheckbox"]
  DarkFactory -->|creates| DarkButton["DarkButton"]
  DarkFactory -->|creates| DarkCheckbox["DarkCheckbox"]
  LightButton -->|implements| Button
  DarkButton -->|implements| Button
  LightCheckbox -->|implements| Checkbox
  DarkCheckbox -->|implements| Checkbox
```

- **Client (`RenderingApp`)** — renders through product contracts and never selects concrete control classes.
- **Abstract factory (`ThemeFactory`)** — defines the complete set of products that must vary together.
- **Concrete factories** — make family selection coherent by returning only light or only dark products.
- **Abstract and concrete products** — provide stable client operations while encapsulating theme-specific behavior.

## Consequences

- **Benefit:** family consistency is established at one creation boundary, so swapping themes swaps one factory instead of auditing conditional construction throughout the client.
- **Benefit:** family-level tests can check compatibility, not just whether each product works in isolation.
- **Cost:** adding a product kind such as `Slider` changes the abstract factory and every concrete family, even if only one client needs it.
- **Boundary:** the pattern coordinates creation, not distributed atomicity or product lifecycle; callers still need explicit failure, cleanup, and retry policies.

## Basic Recap

The stable workflow is the client's use of related products; the varying decision is which compatible family supplies all of them. A factory is therefore most valuable when a cross-product invariant matters, not merely when several constructors happen to sit near one another. Factory Method defers the creation of one collaborator, whereas Abstract Factory makes several creation decisions as a set. Builder addresses a different problem: it assembles one product through ordered steps rather than selecting a matching family.

## Complex Scenario

A deployment service provisions an isolated environment for each customer. A cloud-specific factory creates the network, message queue, and artifact store, and an environment planner wires them into one topology. Selecting each resource independently could pair a private network from one provider with credentials or endpoints from another. The factory should return a validated bundle whose region, encryption policy, and identity model agree.

**Scenario handoff:** `RenderingApp` corresponds to `EnvironmentPlanner` (the client), `ThemeFactory` to `CloudFactory`, and the light/dark factories to provider-specific factories. `Button` and `Checkbox` correspond to `Network`, `Queue`, and `ArtifactStore`. The runnable examples use this same provisioning scenario. The constraint that grows is failure handling: a UI family is locally constructed, while cloud resources may be created remotely and only partially completed.

### Worked provisioning and failure trace

Start with `environmentKey=env-42`, `platform=aws`, `region=us-east-1`, and encryption required. The normal path returns an environment whose three names share the `env-42` scope. The alternative shows a queue outage after the network already exists.

**How to read this diagram:** selection and compatibility checks precede resource calls. The upper alternative reports a partial journal instead of pretending that factory creation was atomic; the lower alternative returns the complete environment.

```mermaid
sequenceDiagram
  autonumber
  participant Client as ProvisioningClient
  participant Planner as EnvironmentPlanner
  participant Registry as FactoryRegistry
  participant Factory as AwsFactory
  participant Journal as ProvisioningJournal

  Client->>Planner: provision(env-42, aws, us-east-1)
  Planner->>Registry: factoryFor(aws, us-east-1)
  Registry-->>Planner: AwsFactory
  Planner->>Factory: describeFamily(env-42)
  Factory-->>Planner: plan(region, encryption, identity)
  Planner->>Planner: validateCompatibility(plan)
  Planner->>Journal: open(env-42)
  Planner->>Factory: createNetwork(plan, journal)
  Factory-->>Planner: net-env-42
  Planner->>Factory: createQueue(plan, journal)
  alt Queue service unavailable
    Factory--xPlanner: queue creation failed
    Planner-->>Client: error with journal(network created) and cleanup required
  else Queue available
    Factory-->>Planner: queue-env-42
    Planner->>Factory: createArtifactStore(plan, journal)
    Factory-->>Planner: store-env-42
    Planner-->>Client: Environment(net-env-42, queue-env-42, store-env-42)
  end
```

1. The planner selects one provider factory for the concrete request and validates its family plan before making remote calls.
2. It opens an environment-scoped journal and creates `net-env-42`, recording that externally visible effect.
3. If queue creation fails, the caller receives an error plus the journal entry needed for cleanup; no complete `Environment` is claimed.
4. If the queue succeeds, the same factory creates `store-env-42`, preserving provider, region, encryption, and identity choices across the bundle.
5. The successful result contains all three matching resources. A retry with `env-42` must adopt those environment-scoped names rather than allocate duplicates.

### Edge cases

- **Partial failure:** the network may exist when queue creation fails; the planner needs a provisioning journal and cleanup policy rather than treating factory return as an atomic transaction.
- **Retries:** re-running creation must reuse environment-scoped names and idempotency tokens so it adopts existing resources instead of duplicating them.
- **Concurrency:** two planners must not independently initialize a shared factory cache and publish half-initialized client bundles to other threads.

Family validation belongs before any remote calls where possible, because an abstract factory cannot make distributed provisioning atomic.

**Sketch** (illustrative pseudocode, not runnable):

```text
EnvironmentPlanner.provision(request):
    factory = factories.for(request.platform, request.region)
    plan = factory.describeFamily(request.environmentKey)
    validateCompatibility(plan)

    journal = ProvisioningJournal.open(request.environmentKey)
    network = factory.createNetwork(plan, journal)
    try:
        queue = factory.createQueue(plan, journal)
        store = factory.createArtifactStore(plan, journal)
        bind(network, queue, store, journal)
        return Environment(network, queue, store, journal)
    except ProvisioningFailure as failure:
        return ProvisioningError(failure, journal, cleanupRequired = true)
```

## When to Use / When Not to Use

Use when:
- Several related products must vary together, and mixing variants would violate a real compatibility invariant.
- Family selection can happen once at a composition root while clients remain expressed through product contracts.
- Family-level compatibility tests are more valuable than independently constructed utilities.

Avoid when:
- Only one product kind varies; use a constructor, a small creation function, or Factory Method instead of a family hierarchy.
- A single family has no expected alternatives, or products have no consistency constraint; direct construction is simpler until that constraint appears.
- The actual problem is configuring one object through ordered optional steps; Builder fits that assembly problem better.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/abstract-factory/`
- `examples/dart/abstract-factory/`
- `examples/go/abstract-factory/`
- `examples/rust/abstract-factory/`

Expected outcome: every implementation exercises a coherent network/queue/store family, at least one successfully provisioned trio, environment-scoped retry reuse, and a queue failure that leaves an explicit cleanup journal. Each also reports its cache or isolation behavior, but those demonstrations differ: for example, Dart shows that distinct factories remain isolated while Rust uses a shared cache. Output wording, successful provider choices, and line counts vary by language; these behavioral checkpoints are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#abstract-factory).

## Anti-pattern / Failure Mode

- **Misuse:** forcing a family abstraction over products that never need to match.
- **Review signal:** provider names still appear in client branches, or callers cast and mix products from different factories.

The deeper operational failure is treating a returned bundle as proof of an atomic, retry-safe provisioning transaction. A factory can validate compatibility and centralize naming, but it cannot roll back a remote network by itself. Review tests should inject failure after each creation step, inspect cleanup journals, repeat the same environment key, and race cache initialization. Also watch for a factory that accumulates unrelated utilities: that hides the family invariant and makes the cost of adding a new product contractual without delivering consistency in return.

## Related

- [Factory Method](factory-method.md) — defers one product choice rather than coordinating a family.
- [Builder](builder.md) — assembles one validated product step by step rather than selecting matching products.
- [Dependency Inversion](../../principles/solid.md#5-dependency-inversion-principle-dip) — explains why clients depend on family and product abstractions rather than provider implementations.

## Exercise

1. Add a high-contrast factory producing its own button and checkbox without editing `RenderingApp`. Then deliberately inject a dark checkbox into the light family and write a family-level test that rejects the mismatch before rendering.
2. In one provisioning example, fail store creation after network and queue creation. Verify that the journal names both completed resources, no complete environment is returned, and a retry with the same environment key reuses their names.

## Self-check

- Why is a provider-specific `if` inside the client a warning even when every current combination works? <details><summary>Answer</summary>Each new product or family adds more coordinated branches, making it easy to construct a cross-family combination. Moving all product choices behind one factory gives the invariant one enforcement point.</details>
- A queue fails after the network was created. Has Abstract Factory failed to guarantee consistency? <details><summary>Answer</summary>Not necessarily. Its guarantee concerns compatible product selection, not atomic remote provisioning. The planner must expose the partial result through a journal and apply cleanup or idempotent retry policy.</details>
- Only an artifact store varies by provider, while network and queue implementations stay fixed. Why prefer a simpler creation boundary? <details><summary>Answer</summary>There is one varying product rather than a coordinated family, so a creation function or Factory Method captures the variation without forcing every factory to implement unrelated products.</details>
