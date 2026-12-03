# CONCURRENCY AND THE JAVA MEMORY MODEL

- **NOTE**: Status **DESIGN**. JLS chapter 17. VBF memory and atomic operations: [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) Sections 9 and 10.

## 1. The obligation

Java gives every racy program defined behaviour (no out-of-thin-air values, no torn references or 32-bit values, type safety preserved). A racy **non-atomic** VBF access is a program error. Therefore every access to a location that another thread might access concurrently is lowered to an atomic operation (JD-09).

## 2. Confinement

A location is **confined** when the lowering proves it: a local object that has not escaped, its fields before publication, a freshly allocated array before publication, or immutable runtime fields (`klass`, `length`). Everything else is shared. The proof is intraprocedural in the first build, so most heap accesses are atomic.

## 3. Mapping

| Java access | Words (head, canonical, more words follow) |
| :--- | :--- |
| shared primitive field or element read | `atomic.load` relaxed `0x20_030000_01040002` |
| shared primitive write | `atomic.store` relaxed `0x20_030000_01040003` |
| shared reference read | `atomic.load` **acquire** `0x20_030200_01040002` |
| shared reference write | `atomic.store` **release** `0x20_030400_01040003`, plus barriers (file 9) |
| `volatile` read, write | `atomic.load` / `atomic.store` seqcst `0x20_030800_01040002` / `0x20_030800_01040003` |
| confined access | `load` `0x20_030000_01040000`, `store` `0x20_030000_01040001` |
| `float`, `double` | the integer atomic of equal width plus `bitcast` `0x20_030000_00000122` |
| `byte`, `boolean`, `char`, `short` | 8 and 16 bit atomics; no word tearing between neighbours |
| `long`, `double` | always single atomic 64-bit accesses (stronger than JLS 17.7) |
| `final` field freeze | `fence` release `0x20_020400_0001005C` before each normal constructor return |
| `final` field read | covered by the acquire load of the reference (VBF has no consume ordering) |
| static final after initialization | plain load, ordered by the class initialization guard |

The acquire and release orders on every shared reference are stronger than Java requires and make unsafe publication safe on all targets; relaxing them needs a dependency-ordering operation that VBF does not have.

## 4. `VarHandle` and atomic classes

| Java mode | Order |
| :--- | :--- |
| plain, opaque | relaxed |
| acquire, release | acquire, release |
| volatile | seqcst |
| `compareAndSet`, `getAndAdd`, `getAndSet`, bitwise RMW | `cmpxchg` `0x20_030800_01040004`, `rmw` `0x20_030800_01040006`, `xchg` `0x20_030800_01040005` |
| weak forms | the strong operation |
| `fullFence`, `acquireFence`, `releaseFence`, `loadLoadFence`, `storeStoreFence` | `fence` seqcst, acquire, release, acquire, release |

`AtomicInteger`, `AtomicReference`, field updaters and adders are library classes over these. A `VarHandle` is accepted only when it is a constant resolvable at translation time (file 11 Section 3). `jdk.internal.misc.Unsafe` and `sun.misc.Unsafe` are refused.

## 5. Happens-before obligations of runtime support

Each of these edges must be provided by the implementation of the named operation: monitor exit to later enter; volatile write to later read; thread start to first action; last action to successful `join`; interrupt to detection; default initialization before first access; class initialization to every use; and the edges documented by `java.util.concurrent`.

## 6. Monitors

| Item | Rule |
| :--- | :--- |
| `monitorenter`, `monitorexit` | `frt_java_monitor` (engine 26.4.4, ASYNC) with an operation code: 1 enter, 2 exit. Head word of the call `0x20_130000_0001009B` |
| fast path | an optional inline `cmpxchg` on the header `state` word with the runtime call as slow path |
| reentrancy | counted per routine |
| contention | the routine parks; the worker runs other routines. A `synchronized` block never pins a worker |
| `synchronized` method | monitor of `this`, or of the class mirror for static methods; exit on both normal and unwind paths |
| `wait`, `notify`, `notifyAll` | proposed imports (JP-03); spurious wakeups allowed; interruption throws after reacquiring |
| deadlock | as in Java; the runtime's wait-for detection reports it |

## 7. Threads

| Java | Vetra mapping |
| :--- | :--- |
| platform thread | a `$routine` on the default `$tc` lane; `Thread.start` is `routine.spawn` (`$spawn`, `0x20_130000_00010066`) of a generated entry that calls `run` (engine 26.4.3). `routine.spawn` is PENDING CONVENTION (R8-VBF-13) |
| virtual thread | the same primitive; the difference is only the thread object's flags (daemon, no priority). There are no carrier threads to observe |
| `join` | runtime wait (ASYNC) |
| `Thread.sleep`, `yield`, `onSpinWait` | timer wait; `routine.yield` `0x20_130000_0001006A`; spin hint ignored |
| priorities | hints mapped to `$p0` to `$p2` |
| interruption | a flag in the thread object; blocking runtime operations and `frt.poll` observe cancellation; `InterruptedException` is thrown only by interruptible operations |
| daemon threads | excluded from the termination wait |
| `ThreadLocal`, `InheritableThreadLocal` | per-routine table of the runtime |
| `ScopedValue` | immutable binding chain captured at spawn where the API says so |
| thread groups, `stop`, `suspend`, `resume` | removed or refused as in the platform |
| structured concurrency (preview) | refused |

## 8. `java.util.concurrent` and asynchrony

| Java | Mapping |
| :--- | :--- |
| `LockSupport.park` / `unpark` | runtime park permit (ASYNC) |
| `ReentrantLock`, `Semaphore`, `CountDownLatch`, AQS-based classes | library classes over atomics and park |
| blocking queues | library classes; `chan.send` and `chan.recv` are not used (their semantics are not those of Java queues) |
| `ExecutorService`, thread pools | library; workers are routines; `newVirtualThreadPerTaskExecutor` spawns per task |
| `ForkJoinPool`, parallel streams | work-stealing routines; encounter-order guarantees as specified |
| `CompletableFuture` | library; across a fused boundary a `$handle` whose completion is awaited with `async.await` (`0x20_130000_00010090`) |
| blocking I/O | the runtime submits the operation and parks the routine |

A lowered Java method is **not** an `$async` function: suspension happens inside runtime imports of class ASYNC, and the routine keeps its own stack, so no state machine transformation is applied. Fused calls into Java from a `$async` Vetra function are ASYNC calls.

## 9. Determinism and testing

Programs with races or timing dependence are not deterministic. With one worker and the deterministic scheduler, thread switches happen only at runtime calls and polls in a fixed order; differential tests use this only to reproduce failures, never to compare with a JVM. Memory model behaviour is checked with litmus programs whose allowed outcomes are taken from the JLS (file 16).
