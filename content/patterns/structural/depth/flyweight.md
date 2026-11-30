# Flyweight — Depth

> Main page: [flyweight](../flyweight.md).

## Basic Recap

Flyweight reduces memory use by sharing immutable state common to many small
objects. The shared intrinsic state lives in a flyweight, while varying extrinsic
state is supplied by the context or caller. A factory usually interns flyweights
by a value key so equivalent requests receive the same instance. Correctness
depends on keeping shared objects immutable and separating identity from the
reusable representation.

## Complex Scenario

A logistics dashboard renders hundreds of thousands of vehicle markers on map
tiles. Markers share icon images, color palettes, and label fonts, but each has a
different position, heading, and vehicle identifier. An `IconStyleFactory`
returns one immutable style per visual key, and lightweight marker contexts hold
only dynamic values. Rendering passes the extrinsic state to the shared style
instead of storing a full icon and font description in every vehicle.

**Edge cases**

- **Memory pressure:** An unbounded style cache can recreate the problem it was
  meant to solve, especially when keys include tenant-specific colors; capacity
  and eviction must account for native image resources.
- **Concurrency:** Simultaneous requests for one style should not leak duplicate
  native allocations, and publishing a style must happen only after it is fully
  decoded.
- **Partial failure:** If an icon cannot load, markers need a bounded fallback
  style rather than caching a broken object forever or retrying once per marker.

Profile before applying the pattern: shared keys and object lifetime determine
whether flyweights save memory or merely add cache coordination.

**Sketch** (illustrative pseudocode, not runnable):

```text
styleKey = StyleKey(iconHash, paletteId, fontId)
style = styles.intern(styleKey, factory = loadImmutableStyle)

Marker.render(canvas):
    style.draw(
        canvas,
        position = this.position,
        rotation = this.heading,
        label = this.vehicleId
    )

Styles.evictWhenOverBudget():
    removeUnreferencedStyles()
    releaseNativeImagesForRemovedEntries()
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Vehicle position, selection, or other mutable state is put
  into the shared style to make drawing calls shorter, causing unrelated markers
  to change together. Another symptom is interning values that are almost never
  equal, producing a large cache with little actual reuse.
- **Review signal:** Look for setters on flyweights, cache keys containing unique
  request data, and factory dictionaries without eviction or concurrency tests.
  Memory profiles should distinguish shared intrinsic bytes from the growing
  key and context population; an object-count reduction alone is not proof of a
  smaller heap or native footprint.