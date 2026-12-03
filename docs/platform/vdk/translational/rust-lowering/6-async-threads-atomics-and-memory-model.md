# 6. ASYNC, FUTURES, THREADS, ATOMICS AND THE MEMORY MODEL

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 6.1 `async` and futures

| Topic | Rule |
| :--- | :--- |
| `async fn`, `async` block, async closure | after the MIR coroutine transform: a state struct (layout from the facts) plus a `poll` function containing a `switch` on the state. Both are ordinary VBF; no `async.*` operation is needed for the future itself |
| `.await` | already a poll loop with a return of `Pending` |
| suspended locals | fields of the state struct |
| resumed after completion or panic | the MIR assert: panic |
| `Pin` | compile time only; self-references are ordinary pointers into the state, which the program never moves |
| `Future` trait objects | vtable call of `poll` |
| `Context`, `Waker`, `RawWakerVTable` | four function pointers called by `call.ind` |
| cancellation | dropping the future runs the drop glue of the current state |
| async drop | unstable: refused |
| executor | engine 26.5.1: the Vetra scheduler, not a third-party runtime. A vendored executor is just more Rust code and is lowered like any other, but its I/O needs capability rows |
| boundary | an exported `async fn` gets a driver function started by `async.spawn`; the Vetra caller uses `async.await`. The driver polls, and parks until the waker acknowledges, through `frt_rust_future_poll` (ASYNC) |
| `GRPH` | optional rows describing the state machine for recovery; code does not depend on them |

# 6.2 Threads

| Rust | Lowering (L2) |
| :--- | :--- |
| `std::thread::spawn`, scoped threads | engine 26.5.3: `routine.spawn` of a trampoline taking the boxed closure; `routine.spawn` is still pending typing in VBF, so the interim form is the runtime row `frt_rust_thread_spawn` |
| `join` | `async.await` on the handle; `Err` carries the panic payload |
| `park`, `unpark` | runtime rows |
| blocking calls inside a routine | a hazard: a program that assumes one operating system thread per Rust thread can deadlock if routines share workers. Default: each spawned Rust thread is bound to its own worker (RSQ-08) |
| `thread_local!` | VBF has no thread-local storage: row `frt_rust_tls_slot` returns a per-thread slot; destructors registered with it run at thread end |
| `Mutex`, `RwLock`, `Condvar`, `Once`, `OnceLock`, `mpsc`, `Barrier` | `full`: their MIR over futex rows (`frt_rust_futex_wait`, `frt_rust_futex_wake`); `base`: `vlib` mapping of file 8. Poisoning is ordinary library code and needs the unwind strategy |
| `Guarded[T]`, `chan.*` | engine 26.5.3 names them for the translation to Vetra; used only where semantics match (capacity, disconnect, poisoning) |
| `rayon` | a vendored crate: lowered as code; mapping to `$par_for` is an optional later rewrite, not a default |

# 6.3 Atomics

VBF order bytes and the Rust `Ordering` values correspond one to one.

| Rust | Order byte `o` | Header of the word (memory tier, no continuation) |
| :--- | :-: | :--- |
| `Relaxed` | 0 | `0x020040` (load, store); `0x220040` (read-modify-write) |
| `Acquire` | 1 | `0x020240`; `0x220240` |
| `Release` | 2 | `0x020440`; `0x220440` |
| `AcqRel` | 3 | `0x220640` |
| `SeqCst` | 4 | `0x220840` |

| Rust operation | VBF | Notes |
| :--- | :--- | :--- |
| `load`, `store` | `atomic.load`, `atomic.store` | VBF allows relaxed, acquire, seqcst for loads and relaxed, release, seqcst for stores, the same set Rust allows without panic |
| `swap` | `atomic.xchg` | |
| `compare_exchange`, `compare_exchange_weak` | `atomic.cmpxchg` | returns the old value; the `Result` is built from `icmp.eq`. The weak form is lowered strong, which is permitted |
| `fetch_add`, `sub`, `and`, `or`, `xor`, `nand`, `max`, `min` | `atomic.rmw.add` .. `umax` (signed or unsigned by type) | |
| `fetch_update` | compare-exchange loop | library code |
| `fence(order)` | `fence o` | relaxed fence panics in Rust and is refused by VBF |
| `compiler_fence` | no VBF operation: emitted as `fence` of the same order, which is stronger (RSG-05) | |
| `spin_loop` | nothing; a hint may be dropped | |
| `AtomicBool`, `AtomicPtr`, integer atomics up to 64 bits | `int 8`, `ptr`, `int w` | |
| 128-bit atomics | unstable in Rust `std`; accepted by VBF; refused unless the pinned sysroot instance uses them | E1-2536 |
| `read_volatile`, `write_volatile` | `load`/`store` with memory flag bit 4 | volatile is not synchronisation |

Atomic misalignment is pending in VBF (R8-VBF-12); Rust atomic types are always aligned, raw-pointer atomics (`from_ptr`) are `unsafe`.

# 6.4 Memory model

| Topic | Rule |
| :--- | :--- |
| source model | `core::sync::atomic` refers to the C++20 model without `consume` |
| requirement on VBF | every outcome of a lowered program must be allowed by that model. The lowering may strengthen an order, never weaken one |
| data races | undefined in Rust, impossible in safe code; in `unsafe` code the VBF result is some defined execution, not detected |
| mixed-size or overlapping atomics | undefined or restricted in Rust; not detected |
| non-atomic accesses | plain `load`/`store`; the back end must not introduce stores that were not in the source (RSQ-12: the VBF memory model text must say so) |
| `seqcst` fences and mixed accesses | the conformance litmus tests of file 11 are the acceptance criterion until the VBF model is stated formally |
| compiler today | the library `_base/sync/primitives/base/stamped/atomics.vtra` provides ordering-aware Vetra atomic types; the compiler's VBF output does not yet use VBF `atomic.*` operations because it writes no `FLOW` |
