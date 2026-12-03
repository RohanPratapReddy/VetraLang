# 8. STANDARD LIBRARY MAPPING

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). "Present" below means a declaration of that name was found by text search under `vetra/vdk/vre/vlib` on 2026-12-03 (paths relative to it). It does **not** mean that the behaviour equals Rust's: nothing was compiled or tested. The library was being edited by others while this was written.

# 8.1 Strategy

| Layer | `base` | `full` (**PROPOSED**) |
| :--- | :--- | :--- |
| `core` | closed table: operations of files 3 to 7 | translated from MIR of the pinned sysroot (generic and inlinable bodies are carried in the sysroot libraries) with a closed intrinsic table |
| `alloc` | runtime rows and the mapping below | translated; only the global allocator is a row |
| `std` | mapping below; the rest refused | translated down to a **platform overlay**: every operating system call is replaced by a capability-checked row; non-generic functions whose MIR the sysroot does not carry need overlay bodies or the sources (`rust-src`, absent on the host) |
| third-party crates | refused unless vendored and self-contained | translated from vendored sources |

The default is translation of the real library where its MIR is available, because a hand mapping has to reproduce every edge of the semantics. The Vetra parity libraries are used in `base` and for conversion to Vetra source, and each use needs a differential test.

# 8.2 Mapping table

| Rust item | Vetra library | Gap |
| :--- | :--- | :--- |
| `Option`, `Result` | present: `_base/errors/errors.vtra`, `_base/generics/generic_programming/generic_option.vtra`; compiler `prelude.vtra` | combinator coverage not audited |
| `Vec`, `VecDeque`, `LinkedList`, `BinaryHeap` | present: `RustVec`, `RustVecDeque`, `RustLinkedList`, `RustBinaryHeap` in `_base/container/ds/polyglot/rust_go_std.vtra` | not a layout match; capacity growth not compared |
| `HashMap`, `HashSet`, `BTreeMap`, `BTreeSet` | present: `RustHashMap`, `RustHashSet`, `RustBTreeMap`, `RustBTreeSet` (same file) | hashing seed policy, iteration order, entry API not compared; `Hasher`, `RandomState` not found |
| slice methods, iterator adapters | present: `_base/algorithm/polyglot/rust_iter_slice.vtra`, `_base/algorithm/iterator/` | trait-based adapter chains not reproduced |
| `String`, `str` | Vetra `$str` and `_base/encoding/string` | no `String` type found; UTF-8 method surface not audited |
| `core::fmt` (`Formatter`, `Display`, `Debug`, `format_args!`) | formatting under `_base/encoding/` | **missing**: no `Formatter` found; padding, precision and float printing must match byte for byte |
| `Box` | `Unique` (untyped) in `_base/mem/allocation/composition/smart.vtra` | **missing** typed `Box[T]` |
| `Rc`, `Weak` | `Shared`, `Weak` (untyped) in `smart.vtra` | typed form missing |
| `Arc` | none | **missing**: the header of `smart.vtra` states that its counts are plain integers, correct for one thread only |
| `Cell` | integer instances `Cell_i8` .. `Cell_u64` (`_base/mem/memory/ops_casting/scalars.vtra`) | generic `Cell[T]` not found |
| `RefCell`, `OnceCell`, `LazyCell` | present (untyped, explicit release) in `ops_casting/cells.vtra` | no automatic release; typed form missing |
| `UnsafeCell` | none | **missing** (needed only for source conversion; in VBF it is plain storage) |
| `ManuallyDrop`, `MaybeUninit` | integer instances in `scalars.vtra` | generic forms not found |
| `NonNull`, `Pin` | present in `ops_casting/pointers.vtra` | |
| `PhantomData` | present in `_base/generics/generics_templates.vtra` | |
| `Layout`, allocator API | `ops_casting/layout.vtra`, `Allocator` in `mem/allocation/composition/interface.vtra` | `GlobalAlloc` adapter missing |
| atomics | `AtomicBool`, `Atomic_i8` .. `Atomic_u64`, `AtomicPtr` in `_base/sync/primitives/base/stamped/atomics.vtra` | `AtomicUsize`/`AtomicIsize` by width alias; reads of the ordering table to be audited |
| `Mutex`, `Condvar` | present (futex) in `_base/sync/primitives/base/mutex.vtra` | poisoning, guards missing |
| `RwLock` | `RwSpinLock` in `primitives.vtra` | blocking `RwLock` missing |
| `Barrier`, `Once`, `OnceLock`, `LazyLock` | `Barrier`, `Once` in `primitives.vtra`; `SyncOnce[T]` in `lazy/lazy.vtra` | names and poisoning differ |
| `mpsc` | `BoundedChan`, `PriorityChan` in `_base/routines/engine/chan.vtra` | sender/receiver ownership, disconnect, unbounded form missing |
| `thread` | `ConcThread` and functions in `_base/concurrency/execution/threads.vtra` | `scope`, `JoinHandle<T>` results, thread locals not found |
| `Future`, `Waker`, `Context` | cooperative polling in `_base/concurrency/execution/futures.vtra` | `Waker` and `RawWakerVTable` **missing** |
| `panic` machinery | `PanicInfo` in `_base/errors/runtime/handling.vtra` | hook, payload boxing, `catch_unwind` adapter missing |
| `time` | `Instant` (`_base/time/clocks/clock.vtra`), `SystemTime` (`_base/time/core.vtra`), `Duration` (`_base/vetra_util/utilities/chrono.vtra`) | overflow and panic behaviour not audited |
| `fs`, `io` | `_base/fs/native/`, `_base/streams/`, `_base/stdio/` | `File`, `Read`, `Write`, `BufReader`, `io::Error` kinds missing as names |
| `net` | `_base/vetra_net/sockets.vtra` | `TcpStream`, `UdpSocket` names missing |
| `process`, `env` | `Command` in `_base/os/process/model.vtra` | capability rows only (engine 26.5.1) |
| `ffi` | `_base/os/native_ffi/` | `CString`, `OsString` not found |
| `any::TypeId` | `TypeId` in `_base/generics/core.vtra` | not usable: Rust identifiers come from the pin |
| `num` (`NonZero*`, `Wrapping`, checked ops) | scalar operations in VBF | wrappers missing |
| `core::arch`, `core::simd` | `_base/hw/simd_intrinsics/` | per intrinsic mapping missing |
| `proc_macro` | none | never needed at run time |

# 8.3 Ledger

[`../../../../std/ledger/rust.tsv`](../../../../std/ledger/rust.tsv) lists the Rust standard names (50,487 rows) and `rust_libraries.tsv` third-party names. The coverage file reports 58 `built` and 81 `subset` standard rows and warns that these counts were computed against the former library tree. They are not used here as evidence. A re-measurement against `vlib` is required work (RSG-08).

# 8.4 Runtime-support imports (namespace `0x46525405`)

Existing names of engine 26.5.4 take `rt_id` 1 to 6 in table order (default numbering used by the sibling sets, not allocated by the engine).

| `rt_id` | Name | Class | Purpose |
| :-: | :--- | :--- | :--- |
| 1 | `frt_rust_alloc` | COMPUTE | allocate, reallocate, free |
| 2 | `frt_rust_panic` | COMPUTE | record message and location; raise or trap |
| 3 | `frt_rust_catch` | COMPUTE | catch frame |
| 4 | `frt_rust_drop_glue` | COMPUTE | drop by type id (boundary handles) |
| 5 | `frt_rust_future_poll` | ASYNC | drive an exported future |
| 6 | `frt_rust_arc_retain` | COMPUTE | handle counting at the boundary |
| `0x0100` | `frt_rust_tls_slot` | COMPUTE | **proposed**: per-thread slot |
| `0x0101` | `frt_rust_thread_spawn` | ASYNC | **proposed** |
| `0x0102` | `frt_rust_thread_join` | ASYNC | **proposed** |
| `0x0103` | `frt_rust_park` | ASYNC | **proposed**: park and unpark |
| `0x0104` | `frt_rust_futex_wait` | ASYNC | **proposed** |
| `0x0105` | `frt_rust_futex_wake` | COMPUTE | **proposed** |
| `0x0106` | `frt_rust_panic_payload` | COMPUTE | **proposed**: box and rethrow a payload |
| `0x0107` | `frt_rust_float_format` | COMPUTE | **proposed**: only if `core::fmt` is not translated |
| `0x0108` | `frt_rust_cap_call` | ASYNC | **proposed**: closed table of operating system services, each with a capability |

`rt_id` values are per language namespace; they are not 64-bit word sub-domains.
