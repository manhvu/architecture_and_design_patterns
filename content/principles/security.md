# Security Principles

## 62. Zero Trust Principle

**Definition.** Never automatically trust a user, device, service, or network; authenticate and authorize every request according to its identity, context, and required access.

**Rationale.** Perimeter trust disappears once an attacker controls an internal host or credential. Request-level verification limits lateral movement, while explicit identity and policy checks make access decisions auditable instead of implicit in network location.

**Example.** An attacker on a compromised internal host uses a stolen service credential to request another tenant's orders. The orders service verifies the workload identity and tenant scope even though the call is internal, denies the mismatch with `403`, and records the decision. If identity cannot be verified, the safe fallback is denial, not an internal-network bypass.

**Anti-pattern / failure mode.** “Trusted internal network” assumptions or service endpoints that skip authentication and authorization. Review signal: one compromised host can enumerate every service, shared credentials have unlimited scope, or identity-provider failure silently switches authorization off.

**Related.** [Defense in Depth](#63-defense-in-depth), [Complete Mediation](#65-complete-mediation), [Least Privilege](general-design.md#18-principle-of-least-privilege-polp), guarded access with [Proxy](../patterns/structural/proxy.md).

## 63. Defense in Depth

**Definition.** Apply multiple independent security layers so no single control is the only barrier between a threat and a protected asset.

**Rationale.** Validation rules, filters, libraries, and configurations can each fail or be bypassed. Independent controls at the request, application, and data layers contain different failure modes and provide opportunities to detect an attack before it becomes full compromise.

**Example.** A crafted search string bypasses the WAF and reaches a reporting endpoint. Input validation rejects its malformed syntax, a parameterized query would treat any remaining payload as data rather than SQL, and the database role cannot alter tables. The request returns a generic `400` with no rows; if safe query construction fails, the endpoint denies the request rather than concatenating a fallback query.

**Anti-pattern / failure mode.** Treating a WAF, validator, or ORM as sufficient on its own, or stacking controls that all share the same bypass. Review signal: one filter bypass exposes unrestricted queries or administrative database rights, and tests cover only the outermost layer.

**Related.** [Zero Trust](#62-zero-trust-principle), [Fail Securely](#66-fail-securely), [Bulkhead](distributed-systems.md#39-bulkhead-principle) for isolation.

## 64. Secure by Default

**Definition.** Default configurations should favor security; weakening a protection requires an explicit, scoped, and reviewable choice.

**Rationale.** Most deployments retain defaults, especially under delivery pressure. Safe initial settings reduce accidental exposure, and startup validation can reject an unsafe production configuration before it serves traffic or reveals sensitive diagnostics.

**Example.** A fresh service deployment is probed by an internet scanner. Its defaults bind the debug console to loopback, require TLS, disable directory listings, and generate no well-known password. A production launch without TLS configuration fails startup with a remediation message; a debug override is accepted only for the local-development profile and cannot silently relax production.

**Anti-pattern / failure mode.** Open ports, default credentials, verbose errors, or debug endpoints that operators must remember to disable. Review signal: production starts with sample secrets or an override such as `allow_insecure=true`, and no deployment check distinguishes a deliberate local exception from public exposure.

**Related.** [Economy of Mechanism](#67-economy-of-mechanism), [Least Privilege](general-design.md#18-principle-of-least-privilege-polp), minimal exposed operations with [Facade](../patterns/structural/facade.md).

## 65. Complete Mediation

**Definition.** Check authentication and authorization on every access to a protected resource, and never reuse an earlier decision beyond its explicit validity and revocation boundary.

**Rationale.** Login-time checks describe an earlier state, not necessarily current permission. Evaluating the resource, action, subject, and tenant at the point of access prevents confused-deputy paths and limits the window in which stale privileges remain usable.

**Example.** A user's order-export role is revoked at 10:00, but their session remains active. At 10:01, a direct request to `/orders/42/export` rechecks current policy and resource scope, returns `403`, and emits an audit event instead of trusting an `is_admin` session flag. If policy cannot be evaluated, export is denied; any caching must have a stated revocation bound rather than an unlimited fallback.

**Anti-pattern / failure mode.** Checking authorization once, hiding privileged operations behind unprotected internal routes, or caching allow decisions indefinitely. Review signal: revoked users retain access, object URLs bypass controller checks, or an “admin mode” flag authorizes unrelated resources.

**Related.** [Fail Securely](#66-fail-securely), [Zero Trust](#62-zero-trust-principle), request interception with [Chain of Responsibility](../patterns/behavioral/chain-of-responsibility.md).

## 66. Fail Securely

**Definition.** Failure must not expose protected information or privileges; deny the sensitive operation and return a safe, diagnosable outcome when its security preconditions cannot be established.

**Rationale.** Error paths often skip normal validation and may expose stack traces or default to permissive behavior. Failing closed preserves the authorization boundary during dependency and configuration faults, although it deliberately sacrifices availability for the protected operation.

**Example.** During a $10,000 refund, the authorization service times out. The refund API returns `503` with a generic correlation ID, creates no refund, and records the denied attempt for operators; internal exception details and customer data stay out of the response. Once policy verification recovers, the caller can retry through the normal authorized path—never through an “allow on timeout” branch.

**Anti-pattern / failure mode.** Fail-open exception handlers, missing configuration interpreted as allow, or error responses containing secrets and personal data. Review signal: dependency faults grant access, partially complete sensitive effects, or produce different behavior from the explicitly tested denial path.

**Related.** [Fail Fast](general-design.md#16-fail-fast-principle), [Complete Mediation](#65-complete-mediation), [Secure by Default](#64-secure-by-default).

## 67. Economy of Mechanism

**Definition.** Keep security mechanisms as small and simple as possible, preferring standard, vetted building blocks with explicit configuration over bespoke protocols.

**Rationale.** Complex security code creates more states to audit and more opportunities for ambiguous parsing, algorithm confusion, and key-management mistakes. A smaller mechanism with well-understood defaults is easier to test, review, rotate, and recover safely.

**Example.** Instead of inventing a token format, a team configures a maintained authentication library with one allowed signature algorithm, required expiration, and a defined key-rotation process. A forged unsigned token and an expired token both receive `401` without detailed cryptographic errors. Missing verification keys stop startup rather than activating a custom “temporary” acceptance path.

**Anti-pattern / failure mode.** Custom cryptography, bespoke authentication protocols, or wrappers whose options nobody can explain. Review signal: security behavior depends on one expert, algorithm negotiation accepts unexpected values, or exceptional paths bypass the vetted library instead of failing closed.

**Related.** [KISS](general-design.md#7-kiss-keep-it-simple-stupid), [Defense in Depth](#63-defense-in-depth), vetted shared building blocks with [Flyweight](../patterns/structural/flyweight.md).

## 68. Least Common Mechanism

> Shared-infrastructure scope (minimize shared paths) — for per-identity permissions see [Least Privilege](general-design.md#18-principle-of-least-privilege-polp).

**Definition.** Minimize mechanisms and resources shared between users or tenants when sharing can leak information, create covert channels, or amplify one compromise.

**Rationale.** A shared cache, queue, key space, or worker can accidentally combine otherwise separate security domains. Partitioning the mechanism by tenant or sensitivity level limits cross-user impact and makes the isolation key part of the design rather than an optional convention.

**Example.** Two tenants both have invoice `42`; a global cache keyed only by that ID returns tenant A's invoice to tenant B. The service partitions cache entries and queues by authenticated tenant, so tenant B receives its own result or a cache miss, never A's fallback entry. If tenant context is absent or ambiguous, the request is denied instead of using a global cache.

**Anti-pattern / failure mode.** Global caches keyed only by resource ID, shared worker state, or queues whose jobs lose tenant context. Review signal: cross-tenant data exposure, one tenant reading another's timing or cached results, or failure handling that removes the tenant partition to keep traffic flowing.

**Related.** [Least Privilege](general-design.md#18-principle-of-least-privilege-polp), [Separation of Privilege](#69-separation-of-privilege), per-tenant isolation in [Multi-Tenant SaaS](../practice/multi-tenant-saas.md).

## 69. Separation of Privilege

**Definition.** Require multiple independent conditions or actors for sensitive operations so no single credential, person, or control can complete a high-impact action alone.

**Rationale.** A single compromised administrator or stolen token should not authorize irreversible damage. Independent approvals and scoped credentials create a checkpoint for review, while separation is effective only when one actor cannot satisfy every condition themselves.

**Example.** An attacker with one admin credential requests a $100,000 refund. The system records a pending operation but releases no funds until a second, independently authenticated reviewer with a different role approves the same amount and destination. The attacker cannot self-approve; if the approval service is unavailable, the refund remains pending rather than falling back to single-admin execution.

**Anti-pattern / failure mode.** One all-powerful admin account, shared approver credentials, or two checks controlled by the same person or automation key. Review signal: a single account compromise is catastrophic, approvals can be forged by editing one session flag, or destructive operations proceed when independent verification fails.

**Related.** [Least Privilege](general-design.md#18-principle-of-least-privilege-polp), [Defense in Depth](#63-defense-in-depth), [Fail Securely](#66-fail-securely).
