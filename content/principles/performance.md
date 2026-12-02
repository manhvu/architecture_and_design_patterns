# Performance and Resource Management Principles

## 53. Premature Optimization Principle

**Definition.** Avoid optimizing before identifying actual bottlenecks; measure first, then optimize the hot paths.

**Rationale.** Guessing at bottlenecks wastes effort and often complicates code for no user-visible gain. A profile tied to a latency or throughput budget reveals where time and resources actually go, and a repeated measurement shows whether the change helped.

**Example.** A 2,000-request/s endpoint misses its 120 ms p95 budget at 180 ms. Instead of rewriting a suspected loop, the team profiles it, finds 65% of request time in JSON serialization, and changes that hot path. The same load test then records 105 ms p95; cold parsing code remains simple.

**Anti-pattern / failure mode.** Micro-optimizing cold code while ignoring measured hot paths, or accepting complexity without a before/after benchmark. Review signal: no baseline, workload, or target supports the “optimization”; this boundary does not prohibit fixing an evident correctness or resource-safety defect.

**Related.** [Locality of Reference](#54-locality-of-reference), [Data-Oriented Design](#60-data-oriented-design), [Feedback Loop](development.md#88-feedback-loop-principle).

## 54. Locality of Reference

**Definition.** Favor access patterns that improve cache efficiency; keep related data close in memory and traverse it in an order that reuses loaded data.

**Rationale.** Modern CPUs can execute instructions much faster than they can fetch distant memory. Contiguous storage and predictable access exploit cache lines and prefetching, while pointer chasing turns one logical scan into many expensive, dependent memory accesses.

**Example.** Scanning 10 million pointer-linked records takes 850 ms and profiles poorly on cache misses. For this measured hot scan, the team chooses a contiguous array and sequential traversal; the equivalent run takes 300 ms. A rarely used administrative traversal keeps its simpler representation rather than forcing this layout everywhere.

**Anti-pattern / failure mode.** Pointer-heavy structures with scattered allocations or random access over large working sets. Review signal: high cache-miss rates and memory stalls in profiling; compact storage is not a license to return mutable aliases or discard an access pattern that measurements show is more important.

**Related.** [Data-Oriented Design](#60-data-oriented-design), [Zero-Copy](#59-zero-copy-principle), [Premature Optimization](#53-premature-optimization-principle).

## 55. Batch Processing Principle

**Definition.** Group operations to reduce per-item overhead and amortize fixed costs across many items, with an explicit batch-size and completion boundary.

**Rationale.** Syscalls, network round trips, transaction commits, and scheduling can dominate small operations. Batching reduces those repeated costs, but larger batches also retain memory, extend locks, and increase the work delayed or repeated on failure.

**Example.** An import of 1,000 rows performs 1,000 commits and takes 12 seconds. After measuring commit and round-trip overhead, the importer chooses 20 transactions of 50 rows, reducing runtime to 1.4 seconds. Each batch has its own success or retry result; it does not turn the whole import into one unbounded transaction.

**Anti-pattern / failure mode.** Per-item network or database calls in a loop, and the opposite misuse of batches so large that they exhaust memory or hold locks. Review signal: high request counts for bulk work, or improving throughput while batch delay and failure replay grow beyond their budgets.

**Related.** [Resource Pooling](#57-resource-pooling), [Bounded Resource](#58-bounded-resource-principle), [Backpressure](distributed-systems.md#48-backpressure-principle).

## 56. Lazy Evaluation

**Definition.** Delay computation until its result is needed, avoiding work whose result may never be consumed.

**Rationale.** Eager computation spends CPU and memory before demand is known. Laziness can eliminate unused work and reduce startup cost, but it moves latency to first use and requires clear ownership of captured inputs, errors, and repeated evaluation.

**Example.** A dashboard is opened 200 times, but its expensive export is requested only 5 times. Eager generation allocates 80 MB per opening, so the team decides to generate on export click. The 195 unused exports no longer allocate that memory; each actual export has a visible 300 ms first-use delay and its own error result.

**Anti-pattern / failure mode.** Eagerly loading large datasets “just in case,” or hiding unbounded work behind a property access that callers assume is cheap. Review signal: CPU or memory spent on unused results, surprise first-request timeouts, repeated recomputation, or lazy reads made after their underlying resource has closed.

**Related.** [Premature Optimization](#53-premature-optimization-principle), [Resource Pooling](#57-resource-pooling), [Bounded Resource](#58-bounded-resource-principle).

## 57. Resource Pooling

**Definition.** Reuse expensive resources instead of repeatedly creating them; pool connections, threads, or buffers within explicit capacity and ownership rules.

**Rationale.** Handshakes, process startup, and large-buffer allocation add latency and churn. A bounded pool amortizes creation and caps concurrent use, while acquisition timeouts and lifecycle checks prevent idle or broken resources from becoming another failure source.

**Example.** At 200 requests/s, opening a database connection per request adds a 40 ms handshake and produces a 45 ms p95 setup time. The service chooses a pool of 20 validated connections with a 200 ms acquisition deadline. Reuse lowers setup p95 to 2 ms; when all 20 are busy beyond the deadline, the request fails explicitly rather than creating connection 21.

**Anti-pattern / failure mode.** Opening a new connection per request, creating an unbounded pool, leaking borrowed resources, or returning corrupted state to the pool. Review signal: connection churn, allocation/GC spikes, acquisition queues without deadlines, or one workload exhausting a pool shared by unrelated operations.

**Related.** [Bounded Resource](#58-bounded-resource-principle), [Batch Processing](#55-batch-processing-principle), [Bulkhead](distributed-systems.md#39-bulkhead-principle).

## 58. Bounded Resource Principle

**Definition.** Put explicit limits on memory, connections, queues, caches, and workloads so demand cannot exhaust resources without a controlled response.

**Rationale.** An unbounded structure only postpones overload while increasing latency and memory use until the process or host fails. Bounds expose capacity at the admission point, enabling rejection, blocking, eviction, or backpressure before unrelated work is destroyed.

**Example.** A service receives 1,500 requests/s but can process 1,000; its unbounded queue reaches 300 MB and 8-second p99 latency. The team caps the queue at 1,000 and returns retryable overload responses at saturation. Under the same load, memory stays within the queue budget and excess work is observably shed instead of crashing the process.

**Anti-pattern / failure mode.** Unbounded in-memory queues, caches, or buffers, and limits with no overload policy. Review signal: out-of-memory termination, queue age and GC latency rising together, or rejected work with no metric; bounds must not silently drop operations whose loss violates correctness.

**Related.** [Backpressure](distributed-systems.md#48-backpressure-principle), [Resource Pooling](#57-resource-pooling), [Fault Isolation](distributed-systems.md#49-fault-isolation-principle-distributed-services).

## 59. Zero-Copy Principle

**Definition.** Minimize unnecessary data copying by passing safe references or sharing buffers while preserving ownership, lifetime, and immutability guarantees.

**Rationale.** Copying large payloads consumes CPU and memory bandwidth and can increase allocation and garbage-collection pressure. Kernel transfer facilities or shared read-only buffers remove redundant copies, but only when the operation does not need independent mutable versions.

**Example.** Serving a 200 MB file through application buffers sustains 1.2 GB/s at 60% CPU. Because the bytes need no transformation, the server chooses an operating-system file-to-socket transfer. The same benchmark sustains 2.0 GB/s at 25% CPU; a response requiring per-user encryption remains on its measured copying path.

**Anti-pattern / failure mode.** Repeatedly copying large payloads between layers, or avoiding a copy by sharing a mutable buffer whose producer later overwrites it. Review signal: CPU concentrated in serialization and memory copies, use-after-release errors, torn data, or a zero-copy claim that ignores unavoidable parsing and encryption work.

**Related.** [Locality of Reference](#54-locality-of-reference), [Data-Oriented Design](#60-data-oriented-design), [Message Passing](beam-otp.md#106-message-passing).

## 60. Data-Oriented Design

**Definition.** Organize data around measured read and transformation patterns so hot operations process the required fields efficiently.

**Rationale.** Deep object graphs and polymorphic access can scatter a hot working set and carry unused fields through memory. Structuring hot data as compact columns or contiguous records improves locality and simplifies transformations, at the cost of adapting code built around individual objects.

**Example.** Updating 2 million particles takes 30 ms per frame with scattered `Point` objects. Profiling shows that only `x/y/z` participate, so the team chooses three contiguous coordinate arrays for this loop. Frame time falls to 12 ms under the same input; unrelated editor operations retain their object view instead of adopting the hot-loop layout blindly.

**Anti-pattern / failure mode.** Traversing deep object graphs in hot loops, or splitting every data structure without a workload to justify the added mapping complexity. Review signal: profiling shows field chasing and cache stalls, while benchmarks omit representative sizes or measure only a convenient synthetic case.

**Related.** [Locality of Reference](#54-locality-of-reference), [Zero-Copy](#59-zero-copy-principle), [Premature Optimization](#53-premature-optimization-principle).

## 61. Concurrency over Parallelism

**Definition.** Structure independent activities so they can make progress without requiring simultaneous execution; concurrency concerns task coordination, while parallelism concerns executing work on multiple processing units.

**Rationale.** Nonblocking coordination lets one core handle many waiting operations and makes ownership explicit. Adding parallel execution can increase CPU throughput only for suitable independent work; without that separation, threads introduce races and contention rather than useful progress.

**Example.** A server handles 2,000 mostly idle connections with one thread each, using 2 GB and adding scheduling delay. It chooses a single-threaded nonblocking event loop for I/O, reducing memory to 200 MB and connection-handling p95 to 5 ms. A CPU-bound hash job is sent to bounded workers because the event loop alone cannot make that computation parallel.

**Anti-pattern / failure mode.** Bolting threads onto tightly coupled code or expecting concurrency to accelerate CPU-bound work. Review signal: data races, lock contention, unbounded executors, or event-loop stalls; adding cores cannot repair shared-state operations that still require serialization.

**Related.** [Share Nothing](beam-otp.md#103-share-nothing), [Message Passing](beam-otp.md#106-message-passing), [Backpressure](distributed-systems.md#48-backpressure-principle).
