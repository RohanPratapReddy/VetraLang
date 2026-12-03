# 5. FIBERS, THREADS, RACTORS AND THE MEMORY MODEL

- **NOTE**: Status **DESIGN**, managed profile. Index: [`0-index.md`](0-index.md).

# 5.1 Fibers and enumerators

A fiber can yield from any call depth, through blocks and built-in iterators, so a per-function state machine cannot express it. A fiber is therefore a routine with its own stack.

| Operation | Mapping |
| :--- | :--- |
| `Fiber.new`, `resume`, `Fiber.yield`, `transfer`, `raise`, `kill`, `alive?` | runtime calls that switch routines on the same worker; value passing and the resume/transfer rules of the reference with `FiberError` |
| VBF target form | `routine.spawn` and `routine.yield` (operand typing pending, R8-VBF-13) |
| interim form | the current compiler's prelude tasks on their own stacks |
| `Enumerator#next`, `peek`, `Generator`, `Lazy` | external iteration on a fiber; internal iteration stays plain calls |
| fiber scheduler interface (`Fiber.set_scheduler`, non-blocking fibers) | supported: the scheduler object is guest code; blocking primitives call its hooks |
| `Fiber[]` storage, thread-local variables | per-fiber maps |

# 5.2 Threads

| Topic | Rule |
| :--- | :--- |
| `Thread` | routine on the Ractor's worker; one runs at a time (the global lock discipline of the reference) |
| switching | blocking primitives, `Thread.pass`, I/O (ASYNC), and polls at back edges and calls with a deterministic quantum in deterministic mode |
| `Mutex`, `Monitor`, `ConditionVariable`, `Queue`, `SizedQueue` | runtime support over parking |
| `Thread#raise`, `kill`, `handle_interrupt` | delivered at polls; `ensure` runs |
| deadlock | all threads blocked with no timer or I/O: `fatal` "No live threads left. Deadlock?" |
| `fork` | refused |

# 5.3 Ractors (experimental in the reference)

| Topic | Rule |
| :--- | :--- |
| `Ractor.new(args) { }` | an agent with its own heap and worker; the block must not read outer locals (checked at translation, as the reference checks isolation) |
| `Ractor::Port`, `Ractor.receive`, `send`/`<<`, `select` over ractors and ports | bounded Vetra channels with unbounded guest overflow queue; only the creating Ractor receives from a port |
| passing objects | shareable objects by reference (immutable arena); others deep copied, or moved with `move: true` (the source object becomes `Ractor::MovedObject`) |
| shareable | integers and other immediates, deeply frozen strings and containers, classes and modules, ractors, shareable procs (`Ractor.shareable_proc`, `shareable_lambda`) |
| access rules | non-main ractors touching globals or unshareable constants raise `Ractor::IsolationError` |
| `join`, `value`, `monitor` | completion handles |
| classes shared across ractors | method tables are process wide: a table write publishes a new version with release ordering; readers acquire |
| removed in 4.0 | `Ractor.yield`, `take`, `close_incoming`, `close_outgoing`: `NoMethodError` |

# 5.4 Memory model

Ruby publishes no formal memory model. This lowering gives: within a Ractor, sequential consistency (one running thread; switches only at the points above); between Ractors, no shared mutable memory, with message send happening before receive. Parallel execution of threads is not offered. Outcomes that the reference permits through thread interleaving are a superset of what the deterministic schedule shows.

# 5.5 Boundary with Vetra async semantics

An exported method called from Vetra runs on the Ractor's loop; `$handle` results complete when the method returns (or its thread finishes). Cancellation raises in the guest thread at its next poll. Blocking guest I/O never blocks a Vetra worker.
