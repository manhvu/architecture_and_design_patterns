# API and Protocol Design Principles

## 78. Postel's Law (Robustness Principle)

**Definition.** Send well-formed, unambiguous messages and accept compatible variation at a deliberate input boundary; tolerance never overrides validation, security, or protocol semantics.

**Rationale.** Strict writers prevent ambiguity from spreading, while tolerant readers allow independent rollout of additive changes. The boundary matters: ignoring an unknown optional field supports evolution, but accepting malformed encodings or conflicting values hides defects and can create parser differentials.

**Example.** Before, a server rejected an otherwise valid order whenever a newer client added optional `marketing_opt_in`, blocking mixed-version deployments. After choosing tolerant reading, it validates every known field and ignores that unknown field, so the order still returns `201`; a request with an invalid `quantity` or duplicate conflicting JSON keys is rejected with `400`, not liberally accepted.

**Anti-pattern / failure mode.** Treating “liberal” as skipping authentication, type checks, canonicalization, or strict output generation. Review signal: malformed requests reach business logic, different parsers disagree on one message, or emitted responses require clients to guess their meaning.

**Related.** [Principle of Least Surprise](#79-principle-of-least-surprise), [API Consistency](#82-api-consistency-principle), [Adapter](../patterns/structural/adapter.md) for a controlled translation boundary.

## 79. Principle of Least Surprise

> API-surface scope — the API counterpart of [Least Astonishment (#10)](general-design.md#10-principle-of-least-astonishment-pola).

**Definition.** Make names, status codes, return values, and side effects match the contract a reasonable caller infers from the API's established conventions.

**Rationale.** Callers compose operations based on those expectations. A familiar name with different semantics turns valid-looking client code into a protocol violation, whereas consistent outcomes let callers handle success and failure without defensive probes.

**Example.** Before, `DELETE /sessions/42` returned `204` but left the token usable, so callers observed apparent success followed by working credentials. After aligning the operation with its name, deletion revokes the session and subsequent authenticated use returns `401`; an operation that merely archives a record is exposed as `POST /sessions/42/archive` instead of disguised as deletion.

**Anti-pattern / failure mode.** Returning success before the named effect is durable, silently changing resource state beyond the request, or using different success shapes for equivalent operations. Review signal: clients issue extra reads to discover what a method actually did.

**Related.** [Postel's Law](#78-postels-law-robustness-principle), [API Consistency](#82-api-consistency-principle), [Least Astonishment](general-design.md#10-principle-of-least-astonishment-pola), [Facade](../patterns/structural/facade.md) for a predictable entry point.

## 80. Backward Compatibility

**Definition.** Preserve the behavior and wire contracts that existing clients rely on, or introduce an explicitly versioned migration path when that contract must change.

**Rationale.** Deployments are not atomic across providers and consumers. Additive, optional changes let old and new clients coexist during rollout; removing a field, tightening its meaning, or changing an error into success can break clients even when the transport still connects.

**Example.** Before, release 1.4 replaced response field `total` with `total_minor`, causing deployed clients to show missing totals. After choosing an additive change, the server retains `total` and adds optional `total_minor`; old clients continue parsing successfully while new clients adopt the precise value. Removing `total` is deferred to a new major API version with migration notice, not slipped into 1.4.

**Anti-pattern / failure mode.** Renaming fields, reusing enum values, changing defaults, or relaxing response guarantees without checking supported consumers. Review signal: contract tests run only the newest client, or a provider rollout forces every consumer to deploy simultaneously.

**Related.** [Semantic Versioning](#81-semantic-versioning-semver), [API Consistency](#82-api-consistency-principle), [Abstract Factory](../patterns/creational/abstract-factory.md) for constructing compatible implementation families.

## 81. Semantic Versioning (SemVer)

**Definition.** Use `MAJOR.MINOR.PATCH` to communicate contract impact: major for incompatible changes, minor for backward-compatible additions, and patch for backward-compatible fixes.

**Rationale.** A version is a compatibility signal, not proof of compatibility by itself. Accurate increments let dependency tools and maintainers select upgrade risk; inaccurate numbers make automated updates either dangerous or useless.

**Example.** Before, removing `GET /report` in 2.3.1 broke clients on a routine patch upgrade. After classifying changes by protocol outcome, that removal ships in 3.0.0 with migration guidance, an optional report filter ships in 2.4.0, and a correction that preserves the documented response ships in 2.3.2; consumers can now predict which upgrades need code changes.

**Anti-pattern / failure mode.** Hiding breaking changes in patch releases, incrementing major for cosmetic work, or publishing a number without contract tests and release notes. Review signal: consumers pin every version because version increments no longer predict upgrade effort.

**Related.** [Backward Compatibility](#80-backward-compatibility), [API Consistency](#82-api-consistency-principle), [Stable Abstractions](architecture.md#31-stable-abstractions-principle-sap) for stable contracts.

## 82. API Consistency Principle

**Definition.** Apply uniform naming, pagination, error representations, authentication behavior, and protocol conventions across operations unless a documented domain difference requires otherwise.

**Rationale.** Shared conventions let one client mechanism handle many endpoints. Inconsistent contracts force special-case adapters and make an error-handling approach that works on one resource silently wrong on another.

**Example.** Before, users paginated with `offset`, orders with `page`, and failures alternated between plain text and `{error}`. After adopting cursor pagination and one problem-response schema, the same client helper handles both collections; an invalid `limit` on either endpoint returns `400` with the same machine-readable `code`, while the resource-specific message remains different.

**Anti-pattern / failure mode.** Copying a surface convention where it changes protocol meaning, such as returning HTTP `200` for every failure merely to look uniform. Review signal: endpoint-specific pagination and error parsers proliferate, or equivalent failures produce different retry decisions.

**Related.** [Principle of Least Surprise](#79-principle-of-least-surprise), [Convention over Configuration](general-design.md#20-convention-over-configuration), [Facade](../patterns/structural/facade.md) for a uniform entry point.

## 83. Statelessness Principle

**Definition.** Make each request carry the context needed to process it, rather than depending on hidden session state in one service instance; durable application state still lives in explicit stores.

**Rationale.** Instance-local sessions make routing and recovery depend on which process handled an earlier request. Self-contained credentials and explicit state access allow any healthy instance to serve the next request, simplifying scaling and failover while making revocation and storage costs visible.

**Example.** Before, login state lived in instance A's memory, so sticky routing was mandatory and killing A logged users out. After issuing a validated token that each request presents, instance B can authenticate the same request without that memory and return the same authorization outcome during failover; expired or revoked credentials still fail rather than becoming stateless exceptions.

**Anti-pattern / failure mode.** Moving mutable session data into another hidden cache and calling the service stateless, or putting confidential data in an unsigned client token. Review signal: requests fail without affinity, or horizontal scaling multiplies session-replication traffic.

**Related.** [Self-Describing Messages](#84-self-describing-messages), [Location Transparency](beam-otp.md#107-location-transparency), [Event-Driven Architecture](../architecture/system/event-driven.md) for explicit message boundaries.

## 84. Self-Describing Messages

**Definition.** Include the metadata required to identify, decode, route, and correlate a message, such as media type, schema version, message type, and correlation ID.

**Rationale.** A payload without explicit interpretation metadata couples consumers to out-of-band assumptions. Version and type metadata select the correct decoder and compatibility policy, while correlation metadata makes the resulting processing path observable.

**Example.** Before, a producer emitted unversioned bytes; after a schema change, consumers logged decode failures or misrouted the event. After adding `content-type`, `message-type`, `schema-version: 2`, and a correlation ID, routers select the v2 decoder and traces join the request to its outcome; a consumer without v2 rejects it as explicitly unsupported instead of interpreting it as v1.

**Anti-pattern / failure mode.** Adding a version label without publishing its schema and compatibility rules, placing secrets in broadly propagated headers, or assuming metadata proves a payload is trustworthy. Review signal: consumers infer types from payload shape or operators cannot correlate a failed message across hops.

**Related.** [Statelessness](#83-statelessness-principle), [Backward Compatibility](#80-backward-compatibility), [API Consistency](#82-api-consistency-principle).
