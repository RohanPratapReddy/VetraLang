# MEMORY MANAGEMENT, GARBAGE COLLECTION AND MEMORY SAFETY

- **NOTE**: Status **DESIGN**. Basis: [`../../../../engines/memory-safety.md`](../../../../engines/memory-safety.md) Section 7 (collector for `$shared` arenas), [`../../../vvm/`](../../../vvm/) memory model. No collector is implemented today (gap `JG-04`).

## 1. Where Java objects live

All Java objects live in one **Java arena**: a `$vmem` tier 2 shared region managed by the precise generational collector. References are `ptr<obj, tier 2>`, so the module requires the `VMEM` feature. The arena is announced with `$vmem` control words (extent 1 in examples): allocate `0x02_002000_00100001`, free `0x02_022000_00100001`; pin and unpin for foreign access `0x02_052800_00100001`, `0x02_072000_00100001`. The VBF operations `vmem.alloc` (`0x20_030000_000300E0`) and `vmem.free` are issued by runtime support, not by translated methods.

| Property | Statement |
| :--- | :--- |
| size | limit from `$heap` (block parameter or build setting); default 256 MiB in a fused block, a stated build default otherwise |
| moving | allowed; references seen by the lowered code are **logically stable** (memory-safety 7: relocation is hidden behind a translation table, no load barrier in the code) |
| interior pointers | an element or field address is never live across a safepoint; it is recomputed from the object reference |

## 2. Allocation

`new`, `newarray`, `anewarray` call `frt_java_new` (engine 26.4.4, COMPUTE) with the class record address and, for arrays, the count. The result is zero filled with the header set. Allocation is a safepoint. Call words: `0x20_030000_0001009B` with the import operand `0x83_CA1318_80000000` (`FRIT` row 0 in examples).

## 3. Safety guarantees

| Hazard | Why it cannot occur |
| :--- | :--- |
| use after free | only the collector frees; every live reference is a root or reachable from one |
| out of bounds | explicit checks before every access; offsets come from the verified layout |
| type confusion | the class file verifier, `checkcast`, array store checks; `ptrcast` is emitted only after those proofs |
| uninitialized read | zeroed allocation; verifier rules for uninitialized objects |
| forged references | no integer-to-reference conversion exists in lowered Java |
| data race undefined behaviour | possibly shared accesses are atomic (file 10) |
| double free, manual lifetime | none |

Java code obtains no Vetra borrow, no `$secret` value and no raw pointer. Values that cross a fused boundary are copies or opaque handles (engine Section 26.4.5).

## 4. Roots without reference maps

VBF cannot say which values are references (gap `JG-03`). The lowering keeps its own **shadow root frames**:

```text
entry:        %f <- alloca root_frame(n)           # entry block only
              call rt:root_push(%f, n)             # proposed import (JP-03)
before every call or poll:
              store each reference that is live after the point, or passed to it, into its slot
dispatch blocks:
              call rt:root_reset(%f)               # drops frames of unwound callees
before every ret or resume:
              call rt:root_pop(%f)
```

| Rule | Statement |
| :--- | :--- |
| who roots arguments | the **caller** stores every reference argument in its frame before the call; a function therefore needs no slot for a parameter unless it stores a new value or the parameter outlives the argument convention (boundary stubs root their own arguments) |
| leaf elision | a function whose safepoints have no live reference other than caller-rooted parameters has no frame |
| slot assignment | by canonical value order; a slot is cleared when its value dies before a later safepoint |
| precision | exact: slots hold references or null only |
| unwinding | no collection can run during unwinding; the first dispatch block reached resets the chain |
| per routine | the chain head is routine local state of runtime support |
| cost | explicit stores; removed when `JP-01` (reference maps in VBF) is adopted |
| head words | `alloca` `0x20_030000_0104000A`; slot stores `0x20_030000_01040001` |

**JP-01**: a non-core or core VBF section listing, per safepoint instruction ordinal, the values that are managed references, so that back ends can build stack maps (VVM `REFMAP` is the model). No section kind is claimed.

## 5. Write barriers

Every store of a reference into the heap or into a static field is followed by the barriers of memory-safety 7:

```text
%m <- atomic.load relaxed marking_flag
brif %m -> satb: call rt:gc_record_old(address) ; br store
store (plain or atomic by file 10)
card <- arena card address computed from the destination; atomic.store relaxed card, 1
```

Stores into freshly allocated objects before any safepoint need no barrier. Reads need none. The barrier is emitted by the lowering so that the back ends need no knowledge of Java. (`rt:gc_record_old` and the card base are part of `JP-03`.)

## 6. Safepoints

| Point | Operation |
| :--- | :--- |
| loop back edges | `frt.poll`, `0x20_120000_01040032` (cancellation, interrupt and collector request) |
| calls and allocations | safepoints by definition |
| method entry of methods on call graph cycles | `frt.poll` |
| blocking runtime calls | the runtime marks the routine as stopped at its published roots |
| long bulk loops inside the library | poll every bounded number of elements |

`frt_java_gc_safepoint` (engine 26.4.4, SYNC-GATE) is used only where a poll is not sufficient: before entering a foreign domain. A loop without a poll is not emitted, so a collection can always proceed.

## 7. Reference objects, cleaners and finalization

| Java | Mapping |
| :--- | :--- |
| `WeakReference`, `WeakHashMap` | collector weak slots (`Weak[T]`): cleared before any finalization action |
| `SoftReference` | treated as strong until the arena is near its limit, then as weak, all at once, before `OutOfMemoryError` |
| `PhantomReference` | enqueued after weak clearing; `get` is null |
| `ReferenceQueue` | runtime queue filled by the collector's finalizer lane (`$p2`) |
| `Cleaner` | cleaning actions run on the finalizer lane; resurrection impossible |
| `finalize()` | never invoked (engine Section 26.4.3). Warning per overriding class; error under `$strict` |
| `AutoCloseable` | ordinary calls; recommended replacement |

## 8. Optimizations that must stay unobservable

Escape analysis to owned storage or scalar replacement only when the object is not stored, not returned, not synchronized on observably, has no identity hash use and no reference object points to it. Lock elision only for proven confined objects, keeping the memory effects irrelevant to other routines.

## 9. Interaction with Vetra code

A Java object handed to Vetra is an opaque `$handle` kept alive by `frt_java_handle_pin` and released by `frt_java_handle_free` (tied to the Vetra owner's drop). The handle is a table index, never a pointer. Cycles between Java objects and Vetra owners through handles are not collected; the runtime reports live handles at exit in `$dev`.
