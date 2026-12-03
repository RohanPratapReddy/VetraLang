# MEMORY, LIFETIMES AND CONCURRENCY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Refines TE Sections 6 and 23.2, and [`../../../../engines/memory-safety.md`](../../../../engines/memory-safety.md).

## 1. What replaces reference counting

CPython reclaims most objects the moment the last reference disappears and uses a cycle collector for the rest. Vetra has ownership with deterministic `$drop`, atomic reference counts only where written (`Shared[T]`, `Weak[T]`), and a generational collector restricted to `$shared` arenas. The lowering never emulates `ob_refcnt`.

### 1.1 Storage classes (decision D-PY-07)

| Class | Assigned when analysis proves | Reclaimed | Allocation |
| :--- | :--- | :--- | :--- |
| value | immutable value type | with its holder | registers, stack |
| owned | exactly one owner at every point; borrows do not outlive it | at last use or scope end, deterministically | frame or `$vmem` allocation |
| region | many aliases, all of them dead when a statically known scope ends (a call, a task) and no finaliser or weak reference | region reset | region in tier 2 |
| shared | anything else: escaping aliases, cycles possible | tracing collection of the `$shared` arena | managed arena |

The class is a property of an **allocation site**, with the join over all uses. Promotion to `shared` is always safe; it is the default whenever analysis fails, so analysis precision affects speed only, never meaning. The class of each site is listed by `--explain`.

### 1.2 Allocation words

Explicit placements lower to the pair of doc 18 Section 6.4: `0x02` control word then the `vmem.alloc`/`vmem.free` record. Default tier is `tier2_dram` (0). Python code cannot name tiers except through array libraries (doc 11).

| Python-visible event | Words |
| :--- | :--- |
| allocate extent `e` | `0x02_002000_<e>`, `0x20_…_0C0000DE …` |
| free extent `e` | `0x02_022000_<e>`, `0x20_…_0C0000DF …` |

## 2. Managed objects and roots

| Requirement | Statement |
| :--- | :--- |
| exact roots | every safepoint (call, allocation, suspension, `frt.poll`) has a stack map listing managed references in registers, frame slots and generator or task state |
| barriers | writes of a managed reference into a managed object go through the collector's write barrier |
| owned inside shared | a managed object may own values; they are dropped when the object is collected, so such values must not have observable finalisation |
| shared inside owned | the owned holder is a root until dropped |
| foreign pointers | never in the managed arena; extension handles are separate (doc 11) |
| limits | the arena limit comes from the descriptor; exhaustion raises `MemoryError` after a full collection |

VBF has no operation for managed allocation or barriers: they are runtime imports `frt_py_obj_new`(+), `frt_py_obj_store_ref`(+), `frt_py_gc_safepoint`(+). Whether the stack-map information survives in plain VBF is gap G-PY-07.

## 3. `del`, scope exit and early release

| Statement | Effect |
| :--- | :--- |
| `del x` | unbind; an owned value is dropped at once; a shared one loses a root |
| rebinding | the old owned value is dropped after the new one is computed |
| end of function | live owned values dropped in reverse order of last binding |
| exception propagation | the same drops on unwind edges |

## 4. Finalisers (`__del__`, `weakref.finalize`, `atexit`)

| Site | Rule |
| :--- | :--- |
| class with `__del__`, all instances `owned` | `__del__` is `$drop`: it runs deterministically at the drop point, which is where CPython would run it for an unaliased object |
| class with `__del__`, some instance `shared` or in a cycle | refused (`ERR_PYL_NONDETERMINISTIC_FINALIZATION`) when the finaliser has observable effects (output, I/O, writes to reachable state). A finaliser that only releases resources whose release is unobservable is moved to the collector's finalisation lane |
| collector finalisers | clear-before-finalise, no resurrection (memory-safety engine): `__del__` that stores `self` anywhere is refused |
| exceptions in `__del__` | printed as "Exception ignored in" and discarded |
| `atexit.register` | LIFO list run at unit exit; callbacks with arguments |
| `weakref.finalize` | same rules as `__del__`; with `atexit=True` runs at exit if still alive |
| interpreter shutdown order of module globals | not reproduced; globals with observable finalisers are refused |

## 5. Weak references

| API | Lowering |
| :--- | :--- |
| `weakref.ref(o)`, calling it | `Weak[T]` over a shared object; returns `Optional[T]` |
| `weakref.proxy` | refused |
| `WeakValueDictionary`, `WeakKeyDictionary`, `WeakSet` | runtime tables keyed by object identity with weak entries |
| callbacks | run on the finalisation lane; observable callbacks refused |

Weak reference observation is inherently timing dependent: after the last strong reference disappears, CPython returns `None` immediately for acyclic objects. For `owned` and `region` objects the engine does the same at the drop point. For `shared` objects a weak reference may still resolve until the next collection: this is DIFF-5, and a program whose **output** depends on it (a test such as `del o; assert r() is None`) is detected where syntactically evident (`ERR_PYL_RECLAMATION_OBSERVED`) and otherwise needs `gc.collect()`.

## 6. The `gc` and `sys` memory interface

| API | Treatment |
| :--- | :--- |
| `gc.collect()` | full collection of the arena, synchronous; return value (count of collected objects) differs: its use is refused |
| `gc.disable/enable/freeze/set_threshold` | accepted as hints, no semantic effect; reading thresholds refused |
| `gc.get_objects`, `get_referrers`, `get_referents`, `gc.callbacks` | refused |
| `sys.getrefcount`, `sys.getsizeof`, `tracemalloc` | refused |
| `id(o)` | a stable per-object number, not an address; two objects with disjoint lifetimes may share it, as in the reference (DIFF-4) |
| default `repr` `<C object at 0x...>` | printed with the per-object number; flagged by `W_PYL_ADDRESS_IN_OUTPUT` when the value reaches output |
| `__sizeof__`, immortal objects (PEP 683) | no meaning |
| `copy.copy`, `copy.deepcopy` | generated per type, memo for shared structure |

## 7. Concurrency

### 7.1 What Python promises

With the GIL (default build) individual bytecode instructions do not tear and many container operations are effectively atomic. The free-threaded build (supported since 3.14, PEP 779) removes the GIL but keeps container integrity through per-object locks; data races on compound operations are program bugs in both. The language does not specify a memory model.

### 7.2 Lowering policy

| Case | Rule |
| :--- | :--- |
| pure single-threaded unit | no locks |
| unit using `threading`, `concurrent.futures.ThreadPoolExecutor` | the compiler computes which objects can be reached by two threads. Each such object is either immutable (frozen/transferred) or **monitor protected**: every operation on it takes its object lock, giving the same atomicity as single container operations under the free-threaded build |
| compound operations without a lock (`counter += 1` on a shared object) | translated as written (read, operate, write under separate critical sections), so lost updates remain possible as in the reference, but never memory unsafety. Lint `W_PYL_RACY_UPDATE` |
| module globals written from threads | lowered to atomic cells for word-sized values (`atomic.load/store`, order sequentially consistent, header order `4`), monitors otherwise |
| code that relies on GIL atomicity of a **sequence** of operations | not detectable in general; the descriptor option `$gil: hold` (TE 6) makes the whole region run under one region lock, reproducing the serialisation at the cost of parallelism |

`$gil` in `native_transpile` therefore selects semantics, not a real interpreter lock: `hold` one region lock, `scoped_release` (default) monitors, `disable` monitors with parallel execution required. In `vm_bridge` the TE 6 meanings apply to the real GIL, with `frt_py_gil_gate` (sync gate, header `22E040` for its call).

### 7.3 `threading` surface

| API | Lowering |
| :--- | :--- |
| `Thread` (start, join, daemon, name, is_alive) | `routine.spawn` is **pending** (R8-VBF-13): until allocated, threads use `async.spawn` on a parallel lane. Daemon threads are cancelled at exit |
| `Lock`, `RLock`, `Condition`, `Semaphore`, `Event`, `Barrier`, `Timer` | Vetra primitives; fairness unspecified as in the reference |
| `local` | per-thread map |
| `excepthook` | default only |
| `queue.Queue` family | channel based with the reference blocking, timeout and `task_done` rules |
| `signal`, `_thread` low level, `sys.settrace`, `sys.setprofile`, `sys.monitoring` | refused |

Transfer across threads follows Vetra's transfer rules: moving an owned value is free; sharing a mutable object promotes it to the shared arena with a monitor.

## 8. Processes and subinterpreters

| API | Lowering |
| :--- | :--- |
| `multiprocessing`, `ProcessPoolExecutor` | needs `pickle` transfer of closed types: `native_transpile` maps pool `map`/`submit` of module-level typed functions to isolated lanes with copied arguments; shared memory and managers: L3 or refused |
| `concurrent.interpreters`, `InterpreterPoolExecutor` (3.14, PEP 734) | isolated lanes with copied or shareable values |
| `os.fork` | refused |

## 9. Memory safety obligations of lowered code

| Obligation | Mechanism |
| :--- | :--- |
| no use after free | ownership and borrow checking on the lowered form; shared objects by the collector |
| no out of bounds | `bounds` + `gep.elem` |
| no null dereference | `Optional` tags |
| no uninitialised read | definite assignment flags |
| no data race on non-atomic memory | Section 7.2: reachable-by-two objects are immutable, atomic or monitor protected |
| stack depth | counter and guard pages; `RecursionError` |
| resource exhaustion | allocation limits, fuel (`trap fuel`) in sandboxed profiles |
