# Factory Method

## Intent

Keep a creator's workflow stable while an overridable creation step chooses the one concrete product that workflow uses, hiding product-specific construction behind a common contract.

## Motivation

A notifier validates and sends alerts, but the channel varies: email needs an SMTP client and SMS needs a carrier gateway. If the alert workflow directly constructs concrete senders, adding a channel changes code that also owns validation, error handling, and delivery accounting, so unrelated channels must be retested. Factory Method moves only the `createSender()` decision into channel-specific creators while `Notifier.sendAlert()` retains the common flow. Consequently, a new channel adds a creator/product pair, and the alert workflow still sees only the shared `Sender` contract.

## Structure

**How to read this diagram:** `AlertApp` calls the creator abstraction, concrete creators override one factory step, and their products implement the sender abstraction used by the stable alert workflow.

```mermaid
flowchart LR
  App["AlertApp<br/>client"] -->|runs alert workflow| Creator["Notifier<br/>creator abstraction"]
  Creator -->|createSender| Sender["Sender<br/>product abstraction"]
  EmailCreator["EmailNotifier<br/>concrete creator"] -->|extends and overrides creation| Creator
  SmsCreator["SmsNotifier<br/>concrete creator"] -->|extends and overrides creation| Creator
  EmailCreator -->|creates| EmailSender["EmailSender<br/>concrete product"]
  SmsCreator -->|creates| SmsSender["SmsSender<br/>concrete product"]
  EmailSender -->|implements| Sender
  SmsSender -->|implements| Sender
```

- **Client (`AlertApp`)** — starts notification through a creator without constructing a channel-specific sender.
- **Creator (`Notifier`)** — owns validation and alert orchestration and declares the overridable creation step.
- **Concrete creators** — choose and configure one product kind while inheriting or reusing the stable workflow.
- **Product abstraction (`Sender`)** — defines the operations and failure results the workflow can rely on.
- **Concrete products** — encapsulate SMTP, carrier, or other channel-specific delivery details.

## Consequences

- **Benefit:** a new channel extends the creation point rather than modifying the surrounding alert workflow, making workflow and connector tests independently focused.
- **Benefit:** construction can use creator-specific credentials, pools, or defaults without leaking them into product-agnostic orchestration.
- **Cost:** a creator type per product can be excessive when a direct constructor or small injected creation function expresses the same variation.
- **Boundary:** the products must share meaningful workflow semantics; unrelated return types or cleanup rules will force concrete-type checks back into the creator.

## Basic Recap

Factory Method isolates a single construction decision inside a recurring process. The creator decides when the product is needed and what happens afterward; the concrete creator decides which implementation satisfies that need. The pattern is therefore about more than hiding `new`: it protects a workflow from product construction drift. Abstract Factory coordinates several matching products, and Builder validates a sequence of assembly steps, while Factory Method supplies one collaborator at a named extension point.

## Complex Scenario

A multi-tenant ingestion service validates and imports uploaded records with the same job workflow, but each tenant supplies a different storage connector. An `ImportJob` creator opens the upload, obtains a connector through `createConnector`, normalizes records, and commits the batch. Connector creation includes tenant credentials and endpoint selection, yet those details must not leak into validation or batch accounting. The useful boundary is therefore one connector per job, not an unconstrained object factory for every record.

**Scenario handoff:** `Notifier` corresponds to `ImportJob`, `EmailNotifier` and `SmsNotifier` to `TenantAJob` and `TenantBJob`, and `Sender` to `StorageConnector`. `sendAlert()` corresponds to `ImportJob.run()`, and the concrete sender products become tenant connectors. The runnable examples use this same import scenario. The constraint that changes is resource lifetime: a connector may hold credentials, a pool, and a cursor that must survive exactly one job and close on every outcome.

### Worked import and creation-failure trace

Start with an upload for `tenant-a`, records `[1, 2, 3]`, `importKey=import-1`, and source cursor `42`. `TenantAJob` supplies connector A. The normal result commits three records and closes the connector without moving the cursor; the alternative fails during creation before a batch can be written.

**How to read this diagram:** the self-call to `createConnector` is the factory-method extension point. Everything after it belongs to the common import workflow, including cleanup and the result returned to the scheduler.

```mermaid
sequenceDiagram
  autonumber
  participant Scheduler as JobScheduler
  participant Job as TenantAJob<br/>ImportJob workflow
  participant Connector as ConnectorA

  Scheduler->>Job: run(tenant-a, records=[1,2,3], importKey=import-1, cursor=42)
  Job->>Job: createConnector(tenant-a, cursor=42)
  alt Connector creation fails after credentials are opened
    Job->>Job: close temporary resources
    Job-->>Scheduler: retryable creation error, cursor remains 42
  else Connector A is created
    Job->>Job: validate records
    Job->>Connector: writeBatch([1,2,3], importKey=import-1)
    Connector-->>Job: committed(count=3, importKey=import-1)
    Job->>Connector: close()
    Job-->>Scheduler: imported=3, cursor remains 42
  end
```

1. The scheduler invokes the job workflow with a concrete batch and idempotency key; it does not select a vendor connector.
2. `TenantAJob.createConnector()` supplies connector A with tenant credentials and job-scoped state.
3. If creation fails after credentials are opened, temporary resources are closed and the scheduler receives a retryable error. No validation or batch write occurs, and cursor `42` is preserved.
4. On success, the stable workflow validates the three records and writes them with `import-1`, receiving a committed count of three.
5. The connector closes before the job reports success. A retry creates a fresh connector but reuses `import-1` and resumes from cursor `42` rather than resetting progress.

### Edge cases

- **Concurrency:** two jobs for one tenant may create connectors simultaneously; connection-pool initialization must be safe, and job-specific cursors must not be shared between products.
- **Retries:** a retry after commit ambiguity must reuse the import idempotency key, while a fresh connector attempt must not reset the job's source offset.
- **Partial failure:** if connector creation fails after credentials are opened, the creator must close temporary resources before reporting a retryable error.
- **Commit ambiguity:** a connector timeout does not prove that a batch was absent; reconciliation by import key must precede any blindly repeated write.

Keep product selection separate from execution policy so the workflow can decide whether creation failure is retryable without understanding a vendor API.

**Sketch** (illustrative pseudocode, not runnable):

```text
ImportJob.run(upload):
    try:
        connector = this.createConnector(upload.tenant, upload.cursor)
    except ConnectorCreationFailure as failure:
        failure.closeTemporaryResources()
        return RetryableCreationError(cursor = upload.cursor)

    try:
        validated = validate(upload.records)
        result = connector.writeBatch(validated, upload.importKey)
        return reconcile(result, upload.importKey, upload.cursor)
    finally:
        connector.close()

TenantAJob.createConnector(tenant, cursor):
    return ConnectorA(tenant.credentials, perJobPool(cursor))

TenantBJob.createConnector(tenant, cursor):
    return ConnectorB(tenant.endpoint, tenant.credentials, cursor)
```

## When to Use / When Not to Use

Use when:
- One recurring workflow works with several product kinds selected by subclass, tenant, runtime policy, or configuration.
- Product construction requires context-specific setup that should not leak into validation, orchestration, or accounting.
- Products can honor one operation, result, cleanup, and retry contract at the chosen granularity.

Avoid when:
- The product kind never varies or construction is a single `new` with no surrounding workflow; call the constructor directly.
- A small injected factory function is sufficient and a creator hierarchy would add types without a reusable workflow or override point.
- Several products must be compatible as a family; use Abstract Factory, or use Builder when the real challenge is ordered assembly and validation.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/factory-method/`
- `examples/dart/factory-method/`
- `examples/go/factory-method/`
- `examples/rust/factory-method/`

Expected outcome: each trace shows creator-selected connector products, successful batch results followed by connector closure, and a surfaced creation or validation failure with resource cleanup where applicable. Repeated work preserves import identity where retries are traced: Elixir and Go print cursor/key checkpoints, Dart obtains a fresh pool with the same key, and Rust repeats a key while exercising empty-batch rejection. Concurrency and tenant-specific output detail vary by implementation, as do wording and line counts; the workflow, creation, cleanup, and failure checkpoints are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#factory-method).

## Anti-pattern / Failure Mode

- **Misuse:** hiding every simple `new` behind a creator hierarchy when no stable workflow benefits from the extension point.
- **Review signal:** adding a product still requires editing job logic, or callers switch on concrete product types after creation.

A subtler failure is drawing the creation boundary at the wrong lifetime. Creating a connector per record can reinitialize credentials and pools repeatedly, while sharing job cursors across products corrupts concurrent imports. Review creation metrics, per-job identity, and cleanup on validation, write, and commit-ambiguous paths. Contract tests should run every connector through the same job expectations; if each needs different accounting or exception handling in `ImportJob`, the abstraction is no longer protecting the workflow.

## Related

- [Abstract Factory](abstract-factory.md) — coordinates a matching product family rather than one connector per creator.
- [Builder](builder.md) — separates ordered, validated assembly from the finished product.
- [Open/Closed](../../principles/solid.md#2-openclosed-principle-ocp) — explains the benefit of adding creators rather than editing a stable workflow.

## Exercise

1. Add a push-notification creator without touching the alert flow. Give its product the same send result and cleanup contract as email and SMS, then test both an accepted alert and a gateway rejection without adding channel checks to `Notifier`.
2. In one import example, make connector creation fail after acquiring a temporary credential. Verify that the credential is closed, the scheduler receives a retryable result, and retrying reuses the import key and original cursor without writing a duplicate batch.

## Self-check

- Why is moving a long type switch into `createConnector()` not necessarily enough? <details><summary>Answer</summary>If every new connector still changes that switch or the surrounding job, selection remains centralized in unstable code. Concrete creators or validated registration should own the choice, and the workflow should depend only on the connector contract.</details>
- A retry receives a new connector after a write timeout. Which state must survive, and why? <details><summary>Answer</summary>The import key and source position must survive so reconciliation and retry refer to the same logical batch. A fresh connection is safe only when it does not erase idempotency or cursor state.</details>
- Two storage products require incompatible cleanup and result handling in `ImportJob`. Should they remain behind one factory method? <details><summary>Answer</summary>Not with that contract. Either redesign the connector boundary to unify lifecycle and results or model separate workflows, otherwise the creator will accumulate the concrete-type branching the pattern was meant to remove.</details>
