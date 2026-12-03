# 5. ASYNCHRONY, CONCURRENCY AND MEMORY MODEL

- **NOTE**: Status **DESIGN**, managed profile. Index: [`0-index.md`](0-index.md).

# 5.1 Mapping onto Vetra async semantics

| JavaScript notion | Vetra notion |
| :--- | :--- |
| agent (main thread, worker) | one affinity-pinned routine that owns a realm set and its heap; never runs on two workers at once |
| job (microtask) | entry of the realm's FIFO job queue, run by the loop routine; not a Vetra task of its own |
| macrotask (timer, I/O completion, immediate) | completion of a `$handle` or timer-wheel entry, queued to the agent's phase queues |
| pending host operation | ASYNC runtime call; the loop parks on its completion set; no OS thread blocks |
| `await` | return to the loop with a saved resumable frame; no stack is kept |

One job queue per agent keeps JavaScript's run-to-completion: no guest code is preempted by other guest code of the same agent. `frt.poll` and cancellation are observed only at job boundaries and loop back edges, where they terminate the agent, never interleave it.

# 5.2 Event loop ordering (host profile `node`)

```text
 run main (script, or module evaluation job)
 loop:
   phases: timers -> pending callbacks -> poll (I/O) -> check (setImmediate) -> close
   after the main script and after every callback of a phase:
       drain the nextTick queue, then the microtask queue, repeating until both are empty
   exit when no referenced handle remains
```

Real observed orders on `node` v24.21.0, for one program that pushes `a-start` from an async function, `sync`, and registers `setTimeout`, `process.nextTick`, two chained `then`, an `await null` and `queueMicrotask`:

| Goal symbol | Output |
| :--- | :--- |
| CommonJS | `a-start sync tick then1 a-after micro then2 timeout` |
| ES module | `a-start sync then1 a-after micro then2 tick timeout` |

The difference is real: ES module evaluation is itself inside a microtask. The lowering reproduces it by running module evaluation as a job and CommonJS main outside the job queue. Timer order with equal deadlines is insertion order. The relative order of `setTimeout(0)` and `setImmediate` from the main script is not defined by Node; the deterministic mode fixes it as timers first and tests must not depend on it.

Under the `neutral` host profile only ECMA-262 jobs exist, plus `queueMicrotask`.

# 5.3 Promises and async functions

| Source | Lowering |
| :--- | :--- |
| `new Promise(exec)`, `then`, `catch`, `finally`, `resolve`, `reject`, `all`, `allSettled`, `any`, `race`, `try`, `withResolvers` | runtime support implementing the specified job creation exactly (including the extra job for resolving with a thenable) |
| thenables | any object with a callable `then` is assimilated (lifts the typed-profile refusal) |
| async function | resumable function (file 4 Section 4.7) plus its result promise; `await v` is: resolve `v`, subscribe the continuation, return. Number of jobs per `await` follows ECMA-262 |
| async generator | resumable function with a request queue |
| rejection tracking | an unhandled rejection after the microtask drain terminates with status 1 in the `node` profile |
| boundary | an exported async function returns `$handle[T]`; Vetra `await` on it drives the agent loop until settlement; settling twice is impossible; cancellation of the handle detaches the waiter and does not kill guest jobs |

VBF operations used: ordinary calls and `switch` inside the agent. `async.spawn`, `async.await` (feature `ASYNC`) are used only at the boundary between Vetra and the agent and for host operations: spawn the agent routine, await completion handles. A single-threaded program with no boundary asynchrony needs no `ASYNC` feature at all.

# 5.4 Agents, workers, shared memory

| Topic | Rule |
| :--- | :--- |
| `worker_threads.Worker` | static module specifier only (code strings refused); a new agent routine with its own heap |
| messages | structured clone by the runtime support over the closed kind list; transfer of `ArrayBuffer` moves the extent (ownership transfer, zero copy); `MessagePort` is a pair of bounded Vetra channels with unbounded guest-side overflow queue |
| `SharedArrayBuffer`, growable | a shared `$vmem` extent outside every guest heap; reference counted |
| `Atomics.load/store/add/and/or/sub/xor/exchange/compareExchange` | `atomic.load`, `atomic.store`, `atomic.rmw.*`, `atomic.cmpxchg` with order byte `seqcst` (4); feature `ATOMIC` |
| `Atomics.wait`, `waitAsync`, `notify`, `pause` | runtime calls (ASYNC; `wait` parks the agent routine, not an OS thread); `wait` on the main agent throws as in the reference profile |
| non-atomic access to shared memory (typed arrays, `DataView`) | the ECMAScript memory model gives racy programs defined, weak results; VBF says a race on non-atomic accesses is a program error. Therefore every access to a shared buffer lowers to `atomic.load`/`atomic.store` with order `relaxed` of the element width; unaligned `DataView` accesses are per byte (tearing is permitted by the language) |
| non-shared memory | plain `load`/`store`: confined to one agent, race-free by construction |
| determinism | workers are scheduled in deterministic mode by a recorded round-robin over job boundaries; `Atomics.wait` timeouts use virtual time |
