# 7. Atomics, memory model, threads, assembly, intrinsics, vectors

## 7.1 Memory model

The translation keeps the C11/C++11 model: sequenced-before, synchronises-with, happens-before. Plain accesses are non-atomic `load`/`store`. A data race is undefined in the source (`[intro.races]`) and a program error in VBF; the translation neither promotes plain accesses to atomics nor promises a result.

| Source | VBF |
| :--- | :--- |
| `atomic_load`, `.load(o)` | `atomic.load` (`98`) with order byte |
| store, exchange | `99`, `9A` |
| compare exchange strong and weak | `cmpxchg` (`9B`) with success and failure orders; weak is lowered as strong (permitted); the expected-value write-back is explicit code |
| fetch add, sub, and, or, xor, nand | `9C` to `A1` |
| fetch min and max (C++26 spelling, GNU builtins) | `A2` to `A5` |
| `atomic_thread_fence(o)` | `fence` (`A6`) |
| `atomic_signal_fence` | no VBF signal fence; resumable signal handlers are refused, so it lowers to nothing and is recorded (limit CCL-L6) |
| orders | 0 relaxed, 1 acquire, 2 release, 3 acqrel, 4 seqcst; `consume` becomes acquire |
| non-constant order argument | `switch` over the five encodings |
| `_Atomic` aggregates, atomics wider than 128 bits, atomic floating add | lock-based support functions, or compare-exchange loops on the integer image for floats up to 64 bits; the lock table is part of the translated module (limit CCL-L7) |
| `atomic::wait`, `notify_one`, `notify_all`, `atomic_flag::wait` | support library on the operating-system futex or the Vetra wait primitive; no VBF operation (CCL-P05) |
| `is_lock_free`, `ATOMIC_*_LOCK_FREE` | constants from the provider; must agree with `target.query` 4 |
| `volatile` | not a synchronisation tool; stays volatile |
| misaligned atomic | refused when visible; trap otherwise (VBF rule pending, R8-VBF-12) |

Words: atomics use the proposed mirrors `0x20_hhhhhh_01010098` to `010100A5` with the order in the header `ORD` field (acquire load `0x20_030200_01010098`, release store `0x20_030400_01010099`; the failure order of `cmpxchg` is an operand word). A fence reuses `$fence`: sequentially consistent `atomic_thread_fence` is `0x20_220800_0001005C` (`EXEC` SYNC-GATE, `ORD` 4). Vector operations mirror `010100B0` to `010100B9` and `01010100` to `01010157`.

The queued owner answer adds a scope operand to VBF atomics and fences; until it is allocated all translated atomics have system scope.

## 7.2 Threads and synchronisation

| Source facility | Mapping |
| :--- | :--- |
| `pthread_create`, `thrd_create`, `std::thread`, `jthread` | an operating-system thread through the Vetra threading library (MAPPED in the standard-library plan), **not** a Vetra routine: C code assumes thread identity, thread-local storage and blocking calls |
| join, detach | library calls; ASYNC from the point of view of a Vetra caller |
| mutex, condition variable, rwlock, `call_once`, semaphores, latches, barriers | the corresponding Vetra sync primitives bound to the C object's address, or the foreign library in L0 |
| thread-local storage and destructors | `THREAD_LOCAL` globals; per-thread destructor list run at thread exit |
| `pthread_cancel`, asynchronous cancellation | refused |
| `std::stop_token` | translated library code |
| `fork` | refused (not bridged) |
| signals | only handlers that set `volatile sig_atomic_t` or lock-free atomics and return, delivered at safe points; resuming or non-returning handlers refused |
| `std::async`, futures | translated library over threads |
| parallel algorithms (`std::execution`) | sequential execution (a conforming choice), diagnostic |

**Calling from Vetra.** A translated function that may block is run on the foreign-call ring (`frt_c_blocking_call`, ASYNC): the caller parks and the OS worker is not held. Pure computation may be marked `@nonblocking` (pending convention R2-A4-17). A callback from a thread that the runtime did not create attaches through `frt_c_callback_attach` (the only SYNC-GATE of the C runtime set); without attachment the call is `ERR_TRN_CALLBACK_THREAD`.

## 7.3 Inline assembly

| Form | Treatment |
| :--- | :--- |
| GNU extended `asm`, basic `asm`, MSVC `__asm` | VBF has **no inline machine instructions**. L1 and L2 refuse (`LOWERING_FORBIDDEN`) |
| L3 under `$unsafe` | the enclosing function (not the statement) is compiled by the provider into a sealed `FPAY` object payload, called with `pay.run`; pinned, target-specific, capability gated |
| recognised idioms (extended, closed list) | empty `asm volatile("" ::: "memory")` becomes a compiler-only barrier, recorded; `pause` and time stamp read map to native namespace 2 services (**IMPLEMENTED** in the Vetra compiler for Vetra source); `cpuid`-style probes become `target.query` where one exists |
| `asm goto`, `naked` functions, global `asm` | refused |

The compiler's `$asm` blocks with an x86-64 subset assembler are a Vetra source feature stored as records in global data; they are not a portable VBF form and translated code MUST NOT depend on them.

## 7.4 Intrinsics and vectors

| Source | Treatment |
| :--- | :--- |
| GNU vector extensions, `__builtin_shufflevector`, `__builtin_convertvector` | `vec` type; `FE`-prefixed vector arithmetic (`100` up), `vec.shuffle`, `vec.splat`, `vec.extract`, `vec.insert`, `vec.reduce` |
| SSE/AVX/AVX-512/NEON intrinsics with a one-to-one meaning | the same operations; the mapping is a closed table with one test per intrinsic |
| masked and gather/scatter | `maskedload`, `maskedstore`, `gather`, `scatter`, `vec.select` |
| intrinsics without equivalent (string compare, crypto, approximate reciprocal, rounding control) | portable scalar expansion only if bit-exact; otherwise refused, or L3. Approximate instructions are **never** replaced by exact ones silently |
| `_mm_prefetch`, `clwb`, streaming stores, fences | `cache.prefetch`, `clwb`, `stream_store`, `fence.*` |
| SVE, RVV scalable types | refused (scalable vector lowering is not covered) |
| `std::simd` (experimental, C++26) | outside C++23 |
| `__cpuid`, feature dispatch (`target`, `target_clones`, `__builtin_cpu_supports`) | one variant per request predicate through `VARSET`/`TREQ` (extended); otherwise the baseline |

Vector widths: the VBF type text allows 8 to 64 bytes with elements i8 to i64, f32, f64; the compiler records blocks up to 512 bytes. A translation uses only what the VBF text allows and records the discrepancy (limit CCL-L8). Auto-vectorisation is never done by the lowering.
