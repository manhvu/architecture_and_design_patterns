# Abstract Factory — Depth

> Main page: [abstract-factory](../abstract-factory.md).

## Basic Recap

Abstract Factory creates a compatible family of products without exposing their
concrete classes to the client. One factory supplies related objects, such as a
queue, storage bucket, and network policy for the same platform. The client
depends on the family interfaces and avoids mixing implementations that cannot
work together. This is broader than Factory Method: the central guarantee is
consistency across several created products.

## Complex Scenario

A deployment service provisions an isolated environment for each customer. A
cloud-specific factory creates the network, message queue, and artifact store,
and an environment planner wires them into one topology. Selecting each resource
independently could pair a private network from one provider with credentials or
endpoints from another. The factory should return a validated bundle whose
region, encryption policy, and identity model agree.

**Edge cases**

- **Partial failure:** The network may exist when queue creation fails; the
  planner needs a provisioning journal and cleanup policy rather than treating
  factory return as an atomic transaction.
- **Retries:** Re-running creation must reuse environment-scoped names and
  idempotency tokens so it adopts existing resources instead of duplicating
  them.
- **Concurrency:** Two planners must not independently initialize a shared
  factory cache and publish half-initialized client bundles to other threads.

Family validation belongs before any remote calls where possible, because an
abstract factory cannot make distributed provisioning atomic.

**Sketch** (illustrative pseudocode, not runnable):

```text
EnvironmentPlanner.provision(request):
    factory = factories.for(request.platform, request.region)
    plan = factory.describeFamily(request.environmentKey)
    validateCompatibility(plan)

    journal = ProvisioningJournal.open(request.environmentKey)
    network = factory.createNetwork(plan, journal)
    queue = factory.createQueue(plan, journal)
    store = factory.createArtifactStore(plan, journal)

    bind(network, queue, store, journal)
    return Environment(network, queue, store, journal)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** A factory returns unrelated utilities, or callers routinely
  combine products from different factories and patch incompatibilities with
  conditionals. Another symptom is one implementation and one product, where a
  whole family abstraction merely mirrors constructors.
- **Review signal:** Watch for provider names appearing in client branches,
  cross-family casts, and configuration tests that only check individual
  objects rather than their compatibility. Provisioning logs containing repeated
  resource names after retries indicate that the factory is hiding construction
  but not preserving environment identity.