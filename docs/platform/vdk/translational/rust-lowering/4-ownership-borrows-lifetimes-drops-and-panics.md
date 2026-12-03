# 4. OWNERSHIP, BORROWS, LIFETIMES, DROPS, PANICS AND UNWINDING

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 4.1 Locals, places and SSA

| MIR | VBF |
| :--- | :--- |
| local never borrowed, not an aggregate written by parts | SSA value; block parameters at joins (minimal pruned form of the canonical writer) |
| local that is borrowed, is a large aggregate, or is written field by field | one `alloca` in the entry block, in declaration order, tier 2 |
| projection `.f` | `gep.field` or `gep.field.p` (byte path for enum variants) |
| projection `[i]` | `bounds` (when MIR asserts it, see 4.4) and `gep.elem.pu` |
| constant index, subslice | `gep.elem`, new length by `sub` |
| deref | `load` of the pointer, then the access |
| `StorageLive`, `StorageDead` | nothing: VBF frames have no per-slot lifetime; slot reuse is a back-end matter |
| `Retag`, `FakeRead`, `PlaceMention`, `AscribeUserType`, coverage statements | nothing |
| `Intrinsic::Assume` | nothing (never turned into an assumption) |
| `copy`/`move` operand | value use, or `memcpy` for memory-resident aggregates |

VBF `alloca` content is not specified as zero. Where MIR may read bytes it never wrote (`MaybeUninit`, padding copied as a value) the slot is cleared with `memset` after allocation, so that the result is deterministic.

# 4.2 Ownership, moves, borrows, lifetimes

| Concept | What reaches VBF |
| :--- | :--- |
| ownership | nothing; proven by `rustc` |
| move | a copy of the bytes; the source is dead by construction. No poisoning is written |
| `Copy`, `Clone` | `Copy` is a byte copy; `clone` is a call |
| shared and mutable borrow | the address (`alloca`, `gep`) |
| two-phase borrows, reborrows | addresses |
| lifetimes, variance, `'static` | erased; they have no run-time meaning. `'static` data lives in `DATA` or globals |
| aliasing guarantees (`&mut` exclusive, `&T` immutable without `UnsafeCell`) | **not asserted** (RSD-06, RSQ-05) |
| boundary borrows | `FTYP` marshal class V, `RFRC` common item `0x0A` intent flags (`&` read, `&mut` write exclusive); the exclusive loan is checked by the Vetra side |

# 4.3 Drops

Drop placement is decided by drop elaboration; the lowering invents none.

| MIR | VBF |
| :--- | :--- |
| `Drop { place, target, unwind }` | `call` or `invoke` of the drop glue instance of the place type with the address of the place, then `br target` |
| drop glue of a type | an ordinary function entity per instance: calls `Drop::drop`, then drops the fields in the order MIR gives; trivially empty glue is not emitted |
| drop flags | ordinary `i1` locals already present in MIR |
| `Box<T>` | glue of `T`, then deallocation through `frt_rust_alloc` |
| `Vec<T>` and other containers | `full`: their own MIR; `base`: the runtime or `vlib` row of file 8 |
| `dyn` value | load slot 0 of the vtable (`drop_in_place`, may be null), test, `call.ind`/`invoke.ind` |
| `Rc`, `Arc` | counts are ordinary code; `Arc` uses `atomic.rmw` with the orderings of its source |
| `mem::forget`, `ManuallyDrop` | no glue |
| leaks, reference cycles | preserved |
| statics | never dropped |
| generic or `Drop` handle crossing the boundary | opaque handle H; released by an exported glue function |

# 4.4 Checks

MIR `Assert` terminators (`BoundsCheck`, `Overflow`, `OverflowNeg`, `DivisionByZero`, `RemainderByZero`, misaligned or null pointer checks of debug builds, resumed-after-return of coroutines) are lowered as follows:

| Strategy | Bounds | Others |
| :--- | :--- | :--- |
| abort (`$panic <- trap`) | `bounds` (trap `oob` 6) | `trap.if` with `overflow` 2 or `div0` 1; misaligned and null use `trap.if` with the reserved reasons only once allocated, until then `unreachable` 7 |
| unwind | `brif` to a panic block that calls the panic row through `invoke` | same |

# 4.5 Panics

| Topic | Rule |
| :--- | :--- |
| `panic!`, `unreachable!`, failed `unwrap`, `expect`, `assert!` | a call of the panic instance; its end is `frt_rust_panic` (message, `Location` constant), which never returns |
| abort strategy | `frt_rust_panic` records the bounded message and ends in `trap` 7 (`unreachable`). VBF has no trap reason named for a panic or abort (RSG-03) |
| unwind strategy | feature `EH`; the panic row raises an exception object pointer |
| `UnwindAction::Continue` | plain `call`: the unwinder passes through the frame |
| `UnwindAction::Cleanup(bb)` | `invoke` with a pad; the pad has one pointer parameter and branches into the cleanup blocks |
| `UnwindResume` | `resume` of the pad parameter, carried to the resume block as a block argument |
| `UnwindAction::Terminate` (panic during cleanup, drop panicking while unwinding) | pad that ends in `trap` after `frt_rust_panic` records "double panic" |
| `UnwindAction::Unreachable` | plain `call` |
| `catch_unwind`, `join` | `invoke` of the closure; the pad calls `frt_rust_catch`, which turns the object into `Box<dyn Any + Send>` |
| `resume_unwind` | `resume` |
| panic hook | process-wide state in the runtime; default prints the message and location; paths are the remapped ones |
| stack overflow, allocation failure | VVM trap `stack_depth` 9; `handle_alloc_error` calls its instance (default abort) |
| executable exit status | 101 for an unhandled panic of the main thread (the status Rust uses; the Vetra prelude `panic` also exits 101) |

**Boundary (engine 23.1 rule 3).** No unwind leaves a block. Every export of an unwinding block has a generated stub that `invoke`s the function and converts the pad into `Err(ForeignError::RustPanic{message})`. `extern "C"` functions abort on unwind, as in Rust. `extern "C-unwind"` and the other `-unwind` ABIs are refused (E1-2535).

# 4.6 Two-phase unwinding

VBF stores no unwind tables; the pads are derived from `invoke` edges. The search and cleanup phases belong to the runtime. The VVM documents mark `EXC` unwinding as design, so unwinding Rust output cannot execute on the VVM today (RSG-04).
