# Factory Method — Depth

> Main page: [factory-method](../factory-method.md).

## Basic Recap

Factory Method lets a creator defer construction of one collaborator to an
overridable step. The creator keeps the surrounding workflow stable, while a
subclass or supplied implementation chooses the concrete product. Callers use
the product through a common interface rather than learning each constructor.
The pattern separates a recurring process from the decision about which object
that process needs.

## Complex Scenario

A multi-tenant ingestion service validates and imports uploaded records with the
same job workflow, but each tenant supplies a different storage connector. An
`ImportJob` creator opens the upload, obtains a connector through
`createConnector`, normalizes records, and commits the batch. Connector creation
includes tenant credentials and endpoint selection, yet those details must not
leak into validation or batch accounting. The useful boundary is therefore one
connector per job, not an unconstrained object factory for every record.

**Edge cases**

- **Concurrency:** Two jobs for one tenant may create connectors simultaneously;
  connection-pool initialization must be safe, and job-specific cursors must not
  be shared between products.
- **Retries:** A retry after commit ambiguity must reuse the import idempotency
  key, while a fresh connector attempt must not reset the job's source offset.
- **Partial failure:** If connector creation fails after credentials are opened,
  the creator must close temporary resources before reporting a retryable error.

Keep product selection separate from execution policy so the workflow can decide
whether creation failure is retryable without understanding a vendor API.

**Sketch** (illustrative pseudocode, not runnable):

```text
ImportJob.run(upload):
    connector = this.createConnector(upload.tenant)
    try:
        validated = validate(upload.records)
        result = connector.writeBatch(validated, upload.importKey)
        return reconcile(result, upload.importKey)
    finally:
        connector.close()

TenantAJob.createConnector(tenant):
    return ConnectorA(tenant.credentials, perJobPool())

TenantBJob.createConnector(tenant):
    return ConnectorB(tenant.endpoint, tenant.credentials)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Every simple `new` is hidden behind a creator hierarchy,
  and adding a connector requires edits to job logic as well as a new subclass.
  The factory then adds indirection without protecting a stable workflow.
- **Review signal:** Look for constructors with no meaningful common product
  interface, factory methods selected by long type-switch statements, or tests
  that must instantiate the entire job hierarchy just to obtain one connector.
  Creation metrics that spike per record instead of per job also reveal a
  boundary drawn at the wrong granularity.