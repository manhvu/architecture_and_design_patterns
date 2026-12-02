# Flyweight

## Intent

Reduce memory use by sharing immutable intrinsic state across many contexts while keeping varying extrinsic state outside the shared objects. A factory interns flyweights by value key so equivalent contexts reuse one representation instead of allocating repeated heavy copies.

## Motivation

A text view renders 1000 glyphs, but only two font styles appear: bold and italic. Storing a full font description inside every glyph repeats the same heavy data a thousand times and increases memory without adding information. A style factory keeps one immutable record per style, while each glyph retains only its character, position, and a style reference. The view now has 1000 lightweight contexts sharing just 2 style records, so repeated rendering reuses the same font data rather than duplicating it 998 times.

## Structure

**How to read this diagram:** the client obtains shared flyweights through the factory instead of constructing them per item. Each context keeps its own extrinsic values and a reference to shared intrinsic state; repeated keys converge on the same flyweight.

```mermaid
flowchart LR
  View["TextView<br/>client"] -->|intern style key| Factory["StyleFactory<br/>flyweight factory"]
  Factory -->|same key returns same instance| Bold["BoldStyle<br/>shared flyweight"]
  Factory -->|same key returns same instance| Italic["ItalicStyle<br/>shared flyweight"]
  View -->|renders many contexts| Glyph["Glyph x1000<br/>extrinsic contexts"]
  Glyph -->|position plus shared reference| Bold
  Glyph -->|position plus shared reference| Italic
```

- **Client (`TextView`)** — requests styles by a canonical value key and supplies per-item values when rendering.
- **Flyweight factory (`StyleFactory`)** — interns fully initialized immutable styles, coordinates concurrent loads, and bounds cache lifetime.
- **Flyweights (`BoldStyle`, `ItalicStyle`)** — contain shared intrinsic font data and never store a particular glyph's position or identity.
- **Contexts (`Glyph` instances)** — hold extrinsic character and position data plus references to shared styles.

## Consequences

- **Benefit:** when heavy state repeats, memory drops from one intrinsic copy per context to one per distinct reusable key.
- **Cost:** state partitioning, canonical keys, lookup, safe publication, and resource eviction add coordination that small collections do not need.
- **Boundary:** sharing helps only when reuse is substantial and keys are bounded; unique keys, mutable flyweights, or unmanaged native resources can make memory worse.

## Basic Recap

Flyweight separates what may be shared from what identifies an individual item. The factory owns reuse of immutable intrinsic values, while contexts or callers supply extrinsic values for each operation. Prototype instead creates a new tuned copy when independent mutation is required, and Singleton represents one unique owner rather than many value-keyed shared representations. Measure the whole footprint before adopting the pattern: cache keys, context objects, native images, and eviction policy all count, so an object-count reduction alone does not prove a memory saving.

## Complex Scenario

A logistics dashboard renders hundreds of thousands of vehicle markers on map tiles. Markers share icon images, color palettes, and label fonts, but each has a different position, heading, and vehicle identifier. An `IconStyleFactory` returns one immutable style per visual key, and lightweight marker contexts hold only dynamic values. Rendering passes the extrinsic state to the shared style instead of storing a full icon and font description in every vehicle.

**Scenario handoff:** `TextView` corresponds to `MapRenderer` (the client), `StyleFactory` to `IconStyleFactory` (the interning factory), `BoldStyle` and `ItalicStyle` to immutable `IconStyle` flyweights, and `Glyph` to `Marker` contexts. The constraint changes from repeated font records to bounded native resources and concurrent decoding: cache identity, publication, eviction, and load failure are now as important as saving allocations.

### Worked interning, rendering, and fallback trace

Start with visual key `(icon=h1, palette=blue, font=bold)` and two markers: `v1` at `(10,20)` heading `90`, then `v2` at `(30,40)` heading `45`. The cache initially lacks `h1` but has capacity for two styles plus one bounded fallback. A later request for key `broken` fails to decode.

**How to read this diagram:** the first key misses and loads once, the second equivalent request reuses the published instance without another loader call, and the failure path returns a bounded fallback without caching a broken object. Extrinsic marker data never enters the shared style.

```mermaid
sequenceDiagram
  autonumber
  participant R as MapRenderer<br/>client
  participant F as IconStyleFactory<br/>factory
  participant L as StyleLoader
  participant S as IconStyle<br/>shared flyweight

  R->>F: intern(key=h1-blue-bold)
  F->>L: load fully decoded immutable style
  L-->>F: style S for h1-blue-bold
  F-->>R: publish and return S
  R->>S: draw(position=10,20, heading=90, vehicle=v1)
  S-->>R: marker v1 using shared icon and font
  R->>F: intern(same key=h1-blue-bold)
  F-->>R: return same S with no loader call
  R->>S: draw(position=30,40, heading=45, vehicle=v2)
  S-->>R: marker v2 with distinct extrinsic state
  R->>F: intern(key=broken)
  alt Icon decode fails
    F->>L: load broken icon once per coordinated request
    L--xF: decode error
    F-->>R: bounded fallback style with no broken cache entry
  end
```

1. The first `h1-blue-bold` request misses. The factory publishes `S` only after the loader has completely decoded its immutable icon, palette, and font data.
2. `MapRenderer` passes `v1` position, heading, and identifier as extrinsic arguments. `S` supplies only shared drawing resources and returns the first marker rendering.
3. The second equivalent key resolves to the same `S` without calling `StyleLoader`; `v2` renders with different extrinsic values. Reuse therefore saves style allocation without merging vehicle identities.
4. The broken key uses coordinated loading but decoding fails. The factory returns its bounded fallback and does not retain a permanently broken entry or trigger one independent retry per marker.

### Edge cases

- **Memory pressure:** An unbounded style cache can recreate the problem it was meant to solve, especially when keys include tenant-specific colors; capacity and eviction must account for native image resources.
- **Concurrency:** Simultaneous requests for one style should not leak duplicate native allocations, and publishing a style must happen only after it is fully decoded.
- **Partial failure:** If an icon cannot load, markers need a bounded fallback style rather than caching a broken object forever or retrying once per marker.
- **State partition:** Position, heading, selection, and vehicle identity must remain extrinsic; moving them into a flyweight creates cross-marker interference and destroys safe reuse.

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

Styles.intern(key, factory):
    existing = cache.get(key)
    if existing exists:
        return existing
    return singleFlight(key, function:
        try:
            loaded = factory(key)
            publishFullyInitialized(key, loaded)
            return loaded
        except StyleLoadFailed:
            return boundedFallback
    )

Styles.evictWhenOverBudget():
    removeUnreferencedStyles()
    releaseNativeImagesForRemovedEntries()
```

## When to Use / When Not to Use

Use when:

- Many contexts repeat a small set of heavy intrinsic states, such as glyphs, tiles, or particles sharing textures.
- Shared values can be immutable, canonical keys have bounded cardinality, and measurement shows meaningful reuse.
- The factory can provide safe publication, single-flight loading, and explicit eviction of heap and native resources.

Avoid when:

- Items barely repeat or the collection is small; direct value objects are simpler and avoid lookup and cache-lifetime costs.
- The proposed shared state changes per item or requires unique keys, forcing copies or unbounded growth anyway.
- Independent mutable copies are the actual requirement; use Prototype or ordinary construction. One globally unique service owner is a Singleton concern, not a value-interning problem.

## Examples

Links to runnable code (same vehicle-marker scenario, four languages):

- `examples/elixir/flyweight/`
- `examples/dart/flyweight/`
- `examples/go/flyweight/`
- `examples/rust/flyweight/`

Expected outcome: each implementation prints shared-style marker rendering and explicit bounded-cache, load-failure fallback, and single-allocation or reuse guidance. Dart, Go, and Rust show same-instance reuse directly, and Dart and Rust demonstrate a cache size bounded at two; Elixir presents those policies as concise simulated checkpoints. Marker details, output order, and line counts vary.

Rendered output and source: [Example Gallery](../../examples/gallery.md#flyweight).

## Anti-pattern / Failure Mode

- **Misuse:** interning rarely repeated or highly unique state, adding lookup and retention costs without useful reuse.
- **Review signal:** shared values have setters, or one marker's position and selection changes affect unrelated markers.

The systemic failure is **an unbounded identity cache masquerading as memory optimization**. Tenant-specific keys can grow forever, failed decodes can be cached permanently, and duplicate in-flight loads can allocate native images faster than eviction releases them. Profile intrinsic bytes separately from keys, contexts, and native handles; test concurrent requests for one key, eviction while references remain valid, and bounded fallback behavior. If hit rate is low or extrinsic data keeps migrating into shared objects, return to ordinary per-item values rather than preserving the pattern by adding more cache machinery.

## Related

- [Prototype](../creational/prototype.md) — Flyweight shares immutable representations; Prototype clones a configured object when an independent copy is needed.
- [Singleton](../creational/singleton.md) — Singleton enforces one unique owner; Flyweight permits many immutable values, one per reusable key.
- [Bounded Resource](../../principles/performance.md#58-bounded-resource-principle) — capacity and eviction are necessary to keep sharing from creating unbounded retention.

## Exercise

1. Add a third style, underline, used by 50 of the 1000 glyphs. With bold and italic still present, the factory must hold exactly 3 shared records for those keys, and the reuse accounting must reflect the new distribution. Add one glyph whose position changes and prove that no other glyph changes.
2. Extend one runnable marker example with two simultaneous requests for the same key and a loader that fails for another key. Verify one fully initialized allocation per successful key, a bounded shared fallback for failure, and no permanently cached broken object. Then generate high-cardinality tenant colors and show that the capacity bound releases resources without exceeding it.

## Self-check

- Why does moving vehicle heading into `IconStyle` to shorten `draw` arguments break the design? <details><summary>Answer</summary>Heading is extrinsic and differs by marker. Sharing it makes one vehicle's update affect others and forces either incorrect rendering or per-marker copies, eliminating safe reuse.</details>
- A factory returns the same instance for every request but memory continues to grow. What should you inspect before adding more sharing? <details><summary>Answer</summary>Key cardinality, cache hit rate, key and context footprints, native resource ownership, eviction, and failed-load entries. Identity reuse alone does not bound total memory.</details>
- When is Prototype the simpler choice? <details><summary>Answer</summary>When each item needs an independently mutable configured copy. Cloning preserves isolation, whereas Flyweight deliberately shares immutable intrinsic state and keeps varying data outside it.</details>
