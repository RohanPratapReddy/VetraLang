# VETRA BOOTSTRAP CONVERSION TABLES: `std/core` & `std/file` (45 SPECIFICATIONS)

- **NOTE**: This document defines the exhaustive, 1-to-1 asynchronous bootstrap conversion mappings for all **33 specifications in [`../std/core/`](../std/core/std-utilities-library.md)** and all **12 specifications in [`../std/file/`](../std/file/std-file-external-store-formats-library.md)**. The counts and the spec inventory below are **computed by walking `docs/`** (Section 0), not hand-maintained; `vetra check --verify-scaffolding` re-computes them and fails on drift.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (assembly-rooted, LLVM-free)**: the Stage-0 seed is hand-written x86-64/AArch64 assembly; Stage 1 is `Vetra-0`; no LLVM IR, C or Rust seed exists. Library lowering below is what `vetrac` emits through its own back ends (the instruction names are *emitted* instructions, not calls into vendor libraries); vendor GPU libraries are optional `$extern` accelerators, never required.
- **NOTE (namespaces)**: the namespace shown in each row is exactly the one in the spec's own title. Several earlier entries were wrong (for example `$std::exceptions`, `$std::pmr`, `$std::serialize`, `$std::archive`, `$std::sqlite`); the file specs use the `$std:$file:<name>` form declared in their titles.
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - x86-64 Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - TPU & SoC Architecture: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)
  - Math & ML/DL Tables: [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md)

## Table of Contents

0. [Computed Spec Inventory](#0-computed-spec-inventory)
1. [`std/core` Conversion Table (33)](#1-exhaustive-stdcore-conversion-table-33-specifications)
2. [`std/file` Conversion Table (12)](#2-exhaustive-stdfile-conversion-table-12-specifications)
3. [Instruction-Level Lowering & Determinism Detail](#3-instruction-level-lowering--determinism-detail)
4. [Bootstrap Stage Gating Rules](#4-bootstrap-stage-gating-rules)
5. [`$CoreFileBootstrapFSM`](#5-corefilebootstrapfsm-stmac)
6. [Reference Supplement](#6-reference-supplement-lowering-order-contract-edge-cases--verification)
7. [`docs/others` Rule Books (2)](#7-docsothers-rule-books-2-documents)

---

# 0. COMPUTED SPEC INVENTORY

The inventory below was produced by walking `docs/` (every `*.md`) and is the denominator of every "1-to-1" claim in the five table documents. Do not edit the numbers by hand: re-run `vetra check --verify-scaffolding --count-specs` (see [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) Section 6.2) which regenerates this block.

| Folder | `.md` files | Role |
| :--- | -: | :--- |
| `docs/conventions/` | 17 | language specs |
| `docs/engines/` | 16 | runtime / tooling engine specs |
| `docs/cli/` | 3 | CLI / make / debug specs |
| `docs/std/backend/` | 6 | standard library domain |
| `docs/std/core/` | 33 | standard library domain |
| `docs/std/crypto/` | 9 | standard library domain |
| `docs/std/db/` | 5 | standard library domain |
| `docs/std/devtools/` | 7 | standard library domain |
| `docs/std/file/` | 12 | standard library domain |
| `docs/std/graphics-flow/` | 2 | standard library domain |
| `docs/std/graphs/` | 3 | standard library domain |
| `docs/std/math/` | 17 | standard library domain |
| `docs/std/ml-dl/` | 15 | standard library domain |
| `docs/std/net/` | 4 | standard library domain |
| `docs/std/science/` | 7 | standard library domain |
| `docs/std/systems/` | 9 | standard library domain |
| **`docs/std/` subtotal** | 129 |  |
| `docs/non-std/net/` | 2 | non-standard library domain |
| `docs/non-std/sys/` | 6 | non-standard library domain |
| `docs/non-std/virt/` | 8 | non-standard library domain |
| **`docs/non-std/` subtotal** | 16 |  |
| **Classic spec set (conventions + engines + cli + std + non-std)** | 181 | every one of these is mapped 1-to-1 across the five table documents |
| `docs/vetra/` documents (excluding `targets.md`) | 11 | this document family (not mapped into itself) |
| `docs/others/regex-rules.md`, `docs/others/flowchart-rules.md` | 2 | rule books consumed by the regex and flowchart engines (Section 7) |
| **Total counted by `tools/spec_counts.py` (classic 181 + `docs/vetra/` 11 + `docs/others/` 2, excluding `targets.md`)** | **194** | computed by `tools/spec_counts.py` |
| *Provisional (not in the 194)* | 46 | `docs/adv-math-calc` (owner-managed, locked while another session expands it): 23 tree-container specs + 23 catalogs, mapped provisionally in the math/ml-dl table Section 3 |

Domain split handled by *this* document: `std/core` = 33, `std/file` = 12 (total 45). Other domains: math + ml-dl + adv-math-calc tree containers in [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md); systems/net/db/crypto/science in [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](vetra-bootstrap-tables-std-sys-net-db-sci.md); backend/devtools/graphics-flow/graphs in [`vetra-bootstrap-tables-std-backend-dev-graph.md`](vetra-bootstrap-tables-std-backend-dev-graph.md); cli/conventions/engines/non-std in [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md).

---

# 1. EXHAUSTIVE `std/core` CONVERSION TABLE (33 SPECIFICATIONS)

| # | Spec Document & Namespace (as declared in the spec title) | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | [`std-algo-library.md`](../std/core/std-algo-library.md) (`$std::algo`) | Stage 2 | Scalar `$while` quicksort / binary search on `int64` pointer arrays | Generic SIMD-accelerated sorting, radix sort, branchless binary search | AVX-512 `vpermt2q` / SVE2 `tbl` vector permutation | CUDA Thrust-style radix sort / Hexagon HVX parallel bitonic sort |
| **2** | [`std-clib-library.md`](../std/core/std-clib-library.md) (`$std::clib`) | Stage 2 | Zero `libc` dependency; raw `$sys_*` direct kernel syscalls only | Optional C-ABI bridge (`malloc`, `qsort`, POSIX headers) | SysV / Win64 C-call thunk wrappers (`call rax` / `blr x8`) | GPU device-side `malloc` / TPU host-bridge runtime |
| **3** | [`std-collections-abc-library.md`](../std/core/std-collections-abc-library.md) (`$std::collections, $std::collections::abc`) | Stage 2 | Concrete POD `$struct` slice records (no abstract interfaces) | Abstract `$trait` interfaces (`Iterable`, `Mapping`, `Sequence`) | Vtable indirect jump (`call [rax+off]` / `ldr x16, [x0, #off]; blr x16`) | Shared memory virtual method dispatch table |
| **4** | [`std-collections-library.md`](../std/core/std-collections-library.md) (`$std::collections`) | Stage 1/2 | Fixed `$buf[N]` + bump-allocated linear hash map | Dynamic `Vec`, `HashMap`, `BTreeMap`, `VecDeque` over `$vmem` | SIMD Robin Hood hash probes (`vpcmpeqd` / `cmeq v0.4s`) | GPU global memory hash tables / ANE scratchpad queues |
| **5** | [`std-compress-library.md`](../std/core/std-compress-library.md) (`$std::compress`) | Stage 2 | Uncompressed raw byte streams & raw binary emissions | Asynchronous Zstandard, LZ4, Snappy, Deflate compression | x86-64 BMI2 bit-manipulation / ARM64 CRC32 / AES-NI | GPU nvCOMP async batch compression streams |
| **6** | [`std-concepts-and-traits-library.md`](../std/core/std-concepts-and-traits-library.md) (`$std::traits / $std::concepts`) | Stage 1 | Monomorphic concrete `Vetra-0` type signatures only | Compile-time `$trait` constraints, associated types, SFINAE | Zero runtime cost (monomorphized compile-time checks) | Compile-time specialization of PTX/SPIR-V kernel templates |
| **7** | [`std-concurrency-library.md`](../std/core/std-concurrency-library.md) (`$std::concurrency`) | Stage 2 | Single-threaded sequential execution (zero locks/threads) | Lock-free queues, atomic primitives, thread pools, barriers | `lock cmpxchg` / `ldaxr`/`stlxr` atomic load/store | CUDA cooperative groups / ROCm wavefront barrier sync |
| **8** | [`std-decorators-library.md`](../std/core/std-decorators-library.md) (`$std::decorators`) | Stage 2 | Manual inline pre/post code emission in caller | Compile-time AST aspect-oriented wrapper injection (`$@`) | Inlined function entry/exit hooks (`rdtsc` / `cntvct_el0`) | GPU kernel profiling injection markers |
| **9** | [`std-encoding-library.md`](../std/core/std-encoding-library.md) (`$std::encoding`) | Stage 1/2 | Scalar ASCII/Hex byte translation loops | Base64, Hex, UTF-8/16/32, Varint, CBOR codecs | AVX-512 bit-shuffle (`vpshufb`) / NEON `tbl` tables | GPU parallel bulk string codecs |
| **10** | [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) (`$std::errors`) | Stage 1/2 | Explicit `int64` return code (`< 0` error) + stderr print | Structured error chains, diagnostic spans, DWARF unwinding | DWARF `.eh_frame` CIE/FDE tables / Win64 `.pdata` unwind | GPU kernel error status registers (`%status`) |
| **11** | [`std-exceptions-library.md`](../std/core/std-exceptions-library.md) (`$std::except`) | Stage 2 | Early `$ret -1;` or fatal `$sys_exit(1)` | Typed exception hierarchy, stack-trace capture, zero-cost unwinding | Itanium C++ ABI personality routine / Win64 SEH filter | GPU trap vectors (`trap`) / TPU fatal halt register |
| **12** | [`std-fs-library.md`](../std/core/std-fs-library.md) (`$std::fs`) | Stage 1/2 | Direct `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close` | High-level `Path`, directory walkers, non-blocking async file I/O | `io_uring_enter` / Windows `NtReadFile` IOCP queues | GPU DirectStorage / GPUDirect Storage (GDS) DMA |
| **13** | [`std-functional-dataclasses-library.md`](../std/core/std-functional-dataclasses-library.md) (`$std::dataclasses, $std::enum, $std::functools, $std::itertools, $std::contextlib, $std::abc, $std::copy, $std::weakref, $std::inspect`) | Stage 2 | Plain POD `$struct` records + explicit transformation `$fn` | Algebraic dataclasses, pattern matching, closures, currying | Heap-allocated closure context frames / callable pointers | GPU constant memory parameter block structures |
| **14** | [`std-future-typing-annotations-library.md`](../std/core/std-future-typing-annotations-library.md) (`$std::future, $std::annotations, $std::typing, $std::types`) | Stage 2 | Explicit scalar type keywords (`int64`, `bool`, `ptr`) | `Union`, `Optional`, `TypeGuard`, structural subtyping | Zero runtime cost (static verification in compiler sema) | Specialization of typed GPU constant memory offsets |
| **15** | [`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md) (`$std::generics`) | Stage 1/2 | Manual duplication of `$struct` and `$fn` per scalar type | Full `$spec[T]` monomorphization, NTTPs, variadic expansion | Specialized machine code emission per concrete type | Template specialization of PTX warp kernels |
| **16** | [`std-hash-library.md`](../std/core/std-hash-library.md) (`$std::hash`) | Stage 1 | Inline FNV-1a (symbol table) + SHA-256 for self-hosting | BLAKE3, SHA-256/512, XXH3, SipHash, CRC32C | SHA-NI hardware instructions (`sha256rnds2`) / ARM CE | GPU high-throughput batch hashing kernels |
| **17** | [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks / pkg: std-hooks`) | Stage 2 | Manual inline callback calls | `RemovableHandle`, `HookGuard`, PyTorch-parity hooks | Dynamic function pointer hook arrays with atomic guards | GPU kernel stream callback registration |
| **18** | [`std-io-library.md`](../std/core/std-io-library.md) (`$std::io`) | Stage 1 | Raw `$sys_read(fd, buf, len)` & `$sys_write(fd, buf, len)` | `BufReader`, `BufWriter`, `Read`/`Write`/`Seek` traits over `$vmem` | Syscall loop with 64-byte unrolled chunk copying | Async DMA transfer queues over PCIe bus |
| **19** | [`std-iterators-and-algorithms-library.md`](../std/core/std-iterators-and-algorithms-library.md) (`$std::iter / $std::algorithms`) | Stage 2 | Explicit index-based `$while (i < len)` loops | Zero-cost `$iter` combinators (`map`, `filter`, `zip`, `chain`) | Inlined loop headers with register-resident loop indices | GPU grid-stride loop lowering across thread blocks |
| **20** | [`std-mem-library.md`](../std/core/std-mem-library.md) (`$std::mem`) | Stage 1 | Single monotonic bump-pointer `$sys_mmap` arena | SIMD `memcpy`, `memmove`, `size_of`, `$vmem` six-tier allocators (`$tier0_cache`..`$tier5_storage`) | `rep movsb` (Enhanced ERMSB) / NEON vector copy | GPU `cudaMemcpyAsync` / ROCm async DMA copy |
| **21** | [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) (`$std::memops`) | Stage 1/2 | Raw `ptr` pointer addition and scalar bit-casts | Checked `bit_cast`, `transmute`, pointer alignment, slice cast | Inlined pointer arithmetic (`lea [rax+rcx*8]`) | Zero-overhead GPU lane pointer offset arithmetic |
| **22** | [`std-memory-resources-library.md`](../std/core/std-memory-resources-library.md) (`$std::memory`) | Stage 2 | Monotonic bump allocator arena | Polymorphic `ArenaResource`, `PoolResource`, `$vmem` tier pools | Thread-local bump pointer with atomic slab allocation | GPU slab allocators in Shared Memory & VRAM |
| **23** | [`std-profiler-library.md`](../std/core/std-profiler-library.md) (`$std::profiler`) | Stage 2 | Hardware cycle counting via `rdtsc` / `cntvct_el0` | Performance counters, FLOP counters, memory leak detectors | Hardware PMU performance monitor registers | GPU NVML / CUPTI hardware counter instrumentation |
| **24** | [`std-regex-library.md`](../std/core/std-regex-library.md) (`$std::regex / $std::re`) | Stage 2 | Hardcoded character comparison `$if` conditions | Non-backtracking Thompson/Glushkov DFA SIMD engine | AVX-512 vectorized state transition byte lookup | GPU parallel multi-string regex pattern matcher |
| **25** | [`std-routines-library.md`](../std/core/std-routines-library.md) (`$std::routines`) | Stage 2 | Synchronous call stack execution only | `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine` | Stackful coroutine context swap (`mov rsp, [rdi]`) | GPU cooperative thread block dispatch |
| **26** | [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::serialize / $std::marshal`) | Stage 2 | Raw little-endian byte writes of POD fields to `$buf` | Versioned binary marshal, schema validation, endian conversion | Endian swap instructions (`bswap` / `rev`) | High-speed GPU tensor buffer deserialization |
| **27** | [`std-stl-containers-library.md`](../std/core/std-stl-containers-library.md) (`$std::stl`) | Stage 2 | Fixed-size array slices over static `.bss` buffers | C++-STL-parity `Vector`, `Map`, `UnorderedMap`, `Set` | Cache-aligned continuous memory allocation | Coalesced GPU global memory container layouts |
| **28** | [`std-streams-library.md`](../std/core/std-streams-library.md) (`$std::streams`) | Stage 2 | Blocking file descriptor read/write loops | Asynchronous byte and object streams with reactive backpressure | Ring-buffered lock-free circular queues | Async GPU memory streaming pipelines |
| **29** | [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) (`$std::strings / $std::format`) | Stage 1 | Raw ASCII byte slices (`ptr` + `len`) | Full UTF-8 `String`, interpolation, formatting, substring ops | AVX-512 SIMD string length and character scanning | GPU parallel string search & delimiter splitting |
| **30** | [`std-sync-library.md`](../std/core/std-sync-library.md) (`$std::sync`) | Stage 2 | No-op synchronization (single-threaded execution) | `Mutex`, `RwLock`, `Semaphore`, `CondVar`, EBR RCU | `lock cmpxchg` / `ldaxr`/`stlxr` atomic primitives | CUDA warp barriers (`bar.sync`) / ROCm workgroup sync |
| **31** | [`std-time-library.md`](../std/core/std-time-library.md) (`$std::time`) | Stage 2 | Zero timestamps in Stage 1/2/3 (Strict Determinism Law) | Monotonic `Instant`, `Duration`, `SystemTime`, sleep | `rdtsc` / `cntvct_el0` calibrated to platform timer | GPU global timer register (`%globaltimer`) |
| **32** | [`std-utilities-library.md`](../std/core/std-utilities-library.md) (`$std::util`) | Stage 1 | Scalar `min`, `max`, `clamp`, `swap` integer functions | `Option`, `Result`, `Pair`, `ScopeGuard`, bit manipulation | Conditional moves (`cmovcc` / `csel`) & bit counts (`popcnt`) | Warp shuffle instructions (`shfl.sync`) |
| **33** | [`std-flowchart-library.md`](../std/core/std-flowchart-library.md) (`$std::flowchart`) | Stage 2 | Manual `$if`/`$else` control flow | Executable flowchart AST, node layout, Mermaid exporter (moved from `std/graphics-flow` into the core package set) | Sugiyama hierarchical layout coordinate solver | GPU parallel graph layout physics simulation |

---

# 2. EXHAUSTIVE `std/file` CONVERSION TABLE (12 SPECIFICATIONS)

| # | Spec Document & Namespace (as declared in the spec title) | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **34** | [`std-file-archive-bundle-library.md`](../std/file/std-file-archive-bundle-library.md) (`$std:$file:archive`) | Stage 2 | Direct concatenated binary stream reading | ZIP, TAR, 7Z, CPIO unpackers and bundle archives | Streaming memory-mapped I/O (`sys_mmap`) | Asynchronous decompression into GPU VRAM |
| **35** | [`std-file-csv-tsv-library.md`](../std/file/std-file-csv-tsv-library.md) (`$std:$file:csv`) | Stage 2 | Manual byte-by-byte comma/newline scanning loops | SIMD-accelerated CSV/TSV parser, quote unescaping | AVX-512 delimiter mask matching (`vpcmpeqb`) | GPU parallel CSV parsing into columnar tensors |
| **36** | [`std-file-excel-library.md`](../std/file/std-file-excel-library.md) (`$std:$file:excel`) | Stage 2 | TSV flat file fallback export | XLSX reader/writer with OpenXML decompression | Streaming XML parser over uncompressed ZIP entries | Pre-parsed table loading into GPU dataframe memory |
| **37** | [`std-file-external-store-formats-library.md`](../std/file/std-file-external-store-formats-library.md) (`$std:$file:stores`) | Stage 2 | Flat binary memory dump to disk | GGUF, SafeTensors, ONNX, TorchScript storage | Zero-copy `sys_mmap` file mapping with aligned offsets | DirectStorage / GPUDirect Storage DMA to VRAM |
| **38** | [`std-file-json-jsonl-library.md`](../std/file/std-file-json-jsonl-library.md) (`$std:$file:json`) | Stage 2 | Hand-rolled minimal JSON config parser | SIMD-accelerated JSON/JSONL DOM and streaming parser | SIMD quote/brace structural indexer (`vpmovmskb`) | Parallel JSONL record ingest into GPU tensors |
| **39** | [`std-file-media-formats-library.md`](../std/file/std-file-media-formats-library.md) (`$std:$file:media`) | Stage 2 | Uncompressed raw RGB/PCM byte dumps | PNG, JPEG, WAV, MP4 container decoders | SIMD DCT transform & color space conversions | Hardware video decoding engines (NVDEC / VCN) |
| **40** | [`std-file-parquet-arrow-library.md`](../std/file/std-file-parquet-arrow-library.md) (`$std:$file:columnar`) | Stage 2 | Flat TSV tabular fallback format | Apache Parquet / Arrow columnar IPC format reader | Snappy/Zstd decompression + dictionary decoding | Direct Arrow columnar array ingestion into GPU |
| **41** | [`std-file-pdf-docx-library.md`](../std/file/std-file-pdf-docx-library.md) (`$std:$file:office`) | Stage 2 | Plaintext ASCII text output fallback | PDF / DOCX structural parser, text extraction | Flate/Deflate decompression and font dictionary parser | CPU-side rasterization; GPU font glyph rendering |
| **42** | [`std-file-sqlite-hdf5-binary-library.md`](../std/file/std-file-sqlite-hdf5-binary-library.md) (`$std:$file:binaryfmt`) | Stage 2 | Flat TSV / raw binary record array | Embedded SQLite3 engine & HDF5 multidimensional store | B-Tree page decoding over memory-mapped files | Direct HDF5 chunk loading into GPU tensor memory |
| **43** | [`std-file-text-markdown-library.md`](../std/file/std-file-text-markdown-library.md) (`$std:$file:textdoc`) | Stage 2 | Raw ASCII string line reader | CommonMark / GFM parser, AST generator, HTML emitter | State-machine character scanner loop | CPU-rendered markdown AST into UI textures |
| **44** | [`std-file-xml-html-library.md`](../std/file/std-file-xml-html-library.md) (`$std:$file:markup`) | Stage 2 | Minimal tag-stripping scalar loops | Full XML/HTML5 compliant streaming DOM parser | AVX-512 vectorized tag delimiter search | Parallel document tree parsing on CPU worker pool |
| **45** | [`std-file-yaml-toml-ini-library.md`](../std/file/std-file-yaml-toml-ini-library.md) (`$std:$file:config`) | Stage 2 | Fixed key-value line scanner in `bootstrap_compiler.vtra` | YAML 1.2, TOML v1.0, and INI configuration parsers | Indentation stack tracking + hash table insertion | Offline config parsing into static runtime constants |

---

# 3. INSTRUCTION-LEVEL LOWERING & DETERMINISM DETAIL

For every spec in Sections 1 and 2: the concrete instructions `vetrac` emits (x86-64 per Intel SDM/AMD APM; AArch64 per the Arm ARM; GPU per PTX ISA / GCN / Xe) and the determinism contract that keeps `Stage 2 == Stage 3` and cross-target results stable. Syscall numbers are Linux x86-64 and Linux AArch64 (the latter is the generic `asm-generic/unistd.h` table: **no** `open`, `stat`, `pipe` ... only `*at` forms).

## 3.1 `std/core`

| # | Spec | x86-64 instructions & ABI points (Intel SDM / AMD APM / SysV / Win64) | AArch64 instructions & ABI points (Arm ARM / AAPCS64) | GPU / TPU / SoC instructions (PTX / GCN / Xe / HVX) | Determinism & verification contract |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **1** | `std-algo-library.md` | `vpminsd`/`vpmaxsd` bitonic networks (16 x i32 per `zmm`), `vpermt2d`, `vpcompressd` (partition/compaction), `vpcmpd`+`kmovw`; scalar `cmovcc`, `bsr` | NEON `smin`/`smax`/`sminv`, `tbl`/`tbx` permutes; SVE2 `compact`, `sel`, `histcnt`; scalar `csel` | PTX `redux.sync.min.u32`, `shfl.sync.bfly`, `bar.sync` bitonic in `.shared`; `prmt`, `popc`, `bfe` for radix digits; AMD DPP `row_shr`, `ds_swizzle_b32` | sorts are stable by contract; keys compared with total order (`-0.0 < +0.0`, NaN last) so x86/ARM/GPU results are bit-identical; golden vectors `std-algo` `$test`s |
| **2** | `std-clib-library.md` | SysV C call: args `rdi,rsi,rdx,rcx,r8,r9`, `al` = number of vector registers for varargs, stack 16-byte aligned at `call`; Win64: `rcx,rdx,r8,r9` + 32-byte shadow space; `call rax` | AAPCS64 `blr x8`; Darwin variadics on stack; `bti c` landing pad on exported thunks | device `malloc`/`printf` stubs: PTX `call.uni (retval), malloc, (size)`; AMD HIP-style device `hostcall` via AQL; Xe: none (host only) | zero libc in Stage 0/1; bridge is Stage 2+ and optional (`$extern`); symbol names mangled per platform (`_name` on Mach-O); `vetra check` forbids libc symbols in `$bootstrap` profile |
| **3** | `std-collections-abc-library.md` | vtable dispatch `call [rax+disp8]` (64-bit slots), 16-byte `{data, vtable}` fat pointers in `rax:rdx`; `endbr64` landing pads under CET-IBT | `ldr x16, [x0, #off]; blr x16`; `bti c`; fat pointer returned in `x0:x1` | PTX indirect call: `.callprototype` + `call (ret), %fptr, (args), proto;` with `.branchtargets` list; AMD `s_swappc_b64` through SGPR pair | vtable layout is part of the ABI (slot order = declaration order, sorted by mangled name for determinism); trait objects never cross the GPU boundary unmonomorphised |
| **4** | `std-collections-library.md` | SwissTable-style 16-byte group probe: `pcmpeqb`/`vpcmpeqb` + `pmovmskb` + `tzcnt`; `blsr` to iterate matches; `prefetcht0` on next group; growth via `rep movsb` | NEON group match: `cmeq v.16b` + `shrn v.8b, v.8h, #4` + `fmov x, d` (no `movemask`); SVE2 `match`; `rbit`+`clz` for ctz | PTX open-addressing with `atom.global.cas.b64` and `vote.sync.ballot`; AMD `global_atomic_cmpswap_x2`; ANE scratchpad queues are host-managed rings | iteration order is insertion-independent only for `BTreeMap`; `HashMap` uses a seeded SipHash-1-3 with a fixed seed under `$bootstrap`/`$test` so Stage-2 == Stage-3 |
| **5** | `std-compress-library.md` | BMI2 `pdep`/`pext` (bit-field pack), SSE4.2 `crc32`, `vpclmulqdq` CRC folding, `vpshufb` Huffman table lookups, `vpcompressb` (VBMI2) literal copying | `crc32x`/`crc32cx`, `pmull`/`pmull2` folding, `tbl`; SVE2 `bdep`/`bext`; FEAT_CSSC `cnt` | PTX `bfe.u32`/`bfi.b32`/`prmt.b32`, chunked independent blocks per CTA; GDeflate-style tiling for DirectStorage; AMD `v_bfe_u32`, `v_perm_b32` | compressor output must be reproducible: fixed block size, fixed match-finder tie-break (lowest distance), no wall-clock/hardware-thread-dependent splitting; CRC polynomials: IEEE `0xEDB88320` (`crc32x`) vs Castagnoli (`crc32cx`/SSE4.2 `crc32`) never mixed |
| **6** | `std-concepts-and-traits-library.md` | none (compile-time only); evidence in the symbol table: one mangled instantiation per satisfied bound set | none (compile-time only) | none; specialised `.func` names in PTX/GCN/SPIR-V are mangled from the same bound set | concept evaluation is a pure function of the AST; diagnostics sorted by span; Stage-1 implements the subset required by `$std::errors`/`$std::mem` only |
| **7** | `std-concurrency-library.md` | `lock cmpxchg`, `lock xadd`, `xchg`, `cmpxchg16b`, `mfence`, `pause`, `tpause`/`umwait` (WAITPKG); TSO makes release stores plain `mov` | `casal`, `ldaddal`, `swpal`, `ldaxr`/`stlxr`, `dmb ish`, `yield`, `sevl`/`wfe`, `casp` (128-bit) | PTX `atom.<sem>.<scope>`, `red`, `fence.acq_rel.gpu`, `bar.sync`; AMD `global_atomic_*`, `s_barrier`; Xe LSC atomics + fences | `MemoryOrder::Consume` lowers as `Acquire`; ARM and x86 litmus tests (SB, MP, IRIW, LB) in the verification suite; no Stage-0/1 use (single-threaded seed) |
| **8** | `std-decorators-library.md` | entry/exit hooks inline `rdtsc`/`rdtscp` + `lfence`; `call` to profiler thunk | `mrs x0, cntvct_el0` after `isb`; `bl` to thunk | PTX `%clock64`, `%globaltimer`; AMD `s_memrealtime`/`s_memtime` | decorator expansion is compile-time AST rewriting (deterministic order = lexical); instrumentation is excluded from `$bootstrap` builds |
| **9** | `std-encoding-library.md` | `vpshufb` nibble LUTs (base64/hex/UTF-8 validation), `vpmaddubsw`/`vpmaddwd` (base64 pack), `vpmovmskb`, `lzcnt`/`tzcnt`, `vpermb` (VBMI) | `tbl`/`tbx`, `rbit`, `clz`, `ld3`/`st3` (RGB-style 3-byte groups), `cnt` | PTX `prmt.b32` byte permute, `bfe`, `lop3.b32`; AMD `v_perm_b32`, `v_lshl_or_b32` | UTF-8 validation follows the Unicode 15 table of well-formed byte sequences (no overlongs, no surrogates, max U+10FFFF); varint decoders cap at 10 bytes for u64; round-trip `$test`s for every codec |
| **10** | `std-errors-and-exceptions-library.md` | `.eh_frame` CIE/FDE (DWARF reg numbers `rax=0 rdx=1 rcx=2 rbx=3 rsi=4 rdi=5 rbp=6 rsp=7 r8..r15=8..15 RA=16`); Win64 `.pdata` `RUNTIME_FUNCTION` + `.xdata` `UNWIND_INFO` | `.eh_frame` (RA = `x30`, `DW_CFA_AARCH64_negate_ra_state`); Darwin compact unwind; Windows ARM64 packed unwind | PTX `trap`, `brkpt`, `exit`; AMD `s_trap 2`; Xe exception register `cr0.1` + `illegal` | OOM path allocates nothing: `Result[T, E]`/`OutOfMemory` are value types; diagnostics carry spans only (no pointers) so output is address-independent |
| **11** | `std-exceptions-library.md` | two-phase unwinding (search/cleanup) with LSDA call-site tables (`DW_EH_PE_uleb128`/`udata4` encodings), personality routine in the Itanium model; `_Unwind_RaiseException`-equivalent written in Vetra | identical model; PAC-aware (`autiasp` before using a recovered `x30`); `ret` via `br x30` in landing pads | no unwinding on devices: `trap` aborts the kernel and surfaces `GpuError`; TPU fatal-halt register | zero-cost: no instructions on the non-throwing path; unwinder is `ASYNC`-safe because it only reads immutable tables; Stage-2 builds the table encoder, Stage-1 emits none |
| **12** | `std-fs-library.md` | Linux `syscall`: `read 0`, `write 1`, `open 2`, `close 3`, `mmap 9`, `openat 257`, `io_uring_setup 425`, `io_uring_enter 426`; SQE opcodes `IORING_OP_READ 22`, `WRITE 23`, `OPENAT 18`, `CLOSE 19`, `STATX 21`; Windows `NtReadFile`/overlapped + IOCP (`GetQueuedCompletionStatusEx`) | Linux AArch64 has **no** `open`/`stat`/`pipe`: `openat 56`, `read 63`, `write 64`, `close 57`, `mmap 222`, `io_uring_*` 425-427; Darwin `svc #0x80` with `x16` | GPUDirect Storage `cuFileRead/Write` (DMA to VRAM), DirectStorage on Windows; AMD/Intel via host staging + peer DMA | Stage-1 `$sys_*` wrappers are synchronous by design; `$std::fs` public API is `ASYNC` (`io_uring` SQE + completion `$intr`); directory iteration order is sorted bytewise for reproducible builds |
| **13** | `std-functional-dataclasses-library.md` | closure = `{fn, env}` 16-byte pair returned in `rax:rdx`, called `call [rdi]` with env in `rsi`; currying via heap thunk | closure returned in `x0:x1`; `ldr x16, [x0]; blr x16` | GPU closures are monomorphised (no indirect calls); params in `.param`/constant bank | dataclass derives (`eq`, `hash`, `order`) generate straight-line code in field-declaration order; `copy`/`weakref` semantics tested |
| **14** | `std-future-typing-annotations-library.md` | none at run time (static verification in sema) | none at run time | constant-memory offsets fixed by type layout | type layout is deterministic: field order = declaration order, alignment = natural, size rounded to alignment; verified by `size_of`/`offset_of` goldens |
| **15** | `std-generics-and-templates-library.md` | one machine-code body per concrete instantiation (monomorphisation); identical code folding by content hash (deterministic order) | same; branch veneers added per instantiation when > 128 MiB | PTX `.func`/`.entry` per instantiation, SPIR-V `OpFunction` per instantiation; AMD kernel descriptors per instantiation | instantiation order = sorted mangled name; recursion depth limit enforced; Stage-1 supports no generics (all monomorphic `Vetra-0`) |
| **16** | `std-hash-library.md` | SHA-NI `sha256rnds2`/`sha256msg1`/`sha256msg2`, `crc32 r64`, `pclmulqdq`, `aesenc`-based hashes, `vpmuludq`/`vprolq` (BLAKE3/XXH3) | `sha256h`/`sha256h2`/`sha256su0`/`sha256su1`, `sha512h` (FEAT_SHA512), `crc32cx`, `pmull`, `eor3` | PTX `lop3.b32`, `shf.l.wrap`, `prmt`; AMD `v_xor3_b32`, `v_alignbit_b32`; batch hashing one message per thread | Stage-1 FNV-1a (`0xcbf29ce484222325`, prime `0x100000001b3`) + scalar SHA-256 (FIPS 180-4) only; accelerated paths must match NIST CAVP vectors bit-for-bit |
| **17** | `std-hooks-library.md` | function-pointer arrays guarded by `lock cmpxchg`; `call [rax+rcx*8]` | array of code pointers; `ldaxr/stlxr` or `casal` guard; `blr` | stream callbacks: `cuLaunchHostFunc`, HSA signal handlers, Level Zero events (host side only) | hook registration order is the call order; removal is epoch-based (no ABA); never active during `$bootstrap` |
| **18** | `std-io-library.md` | `read 0`/`write 1` loops with 64-byte unrolled `vmovdqu ymm` copies; Windows `ReadFile`/`WriteFile` imports (x64 ABI) | `read 63`/`write 64`; `ldp/stp q` copies; Darwin `x16 = 3/4` | async DMA queues over PCIe (`cuMemcpyAsync`, `hsa_amd_memory_async_copy`, `zeCommandListAppendMemoryCopy`) | Stage-1 `$sys_read/$sys_write` are the only I/O of the seed; short reads/writes are looped until completion or `-errno`; text I/O is byte-exact (no newline translation) |
| **19** | `std-iterators-and-algorithms-library.md` | inlined loop headers, register-resident indices; `vpgatherdd` avoided (strided loads via `vpermd`) | `ld1`/`ld2`/`ld4` structure loads for strided iteration; SVE `whilelt`/`incw` loops | grid-stride loop: `mad.lo.u32 %i, %ctaid.x, %ntid.x, %tid.x`; stride `%nctaid.x * %ntid.x` | combinators fuse into one loop (no intermediate allocation); `$iter` generators lower to state machines; ordering identical on all targets |
| **20** | `std-mem-library.md` | `rep movsb` (ERMS/FSRM), `vmovdqu64`, non-temporal `vmovntdq`+`sfence`, `clflushopt`/`clwb`, `prefetcht0/t1/t2/nta` | `ldp/stp q`, `dc zva` (block size from `DCZID_EL0`), `prfm`, `ldnp/stnp`, `dc cvap` | `cp.async`, `cp.async.bulk` (non-tensor), `ld.global.nc`; AMD `buffer_load ... lds`; copy engines (SDMA/BCS) | `$vmem` has six tiers (`$tier0_cache` ... `$tier5_storage`, aliases in containers-and-constants §3.3); Stage-1 uses one bump arena; overlapping `memmove` semantics tested at every alignment 0..63 |
| **21** | `std-memory-ops-and-casting-library.md` | `lea [rax+rcx*8]`, `movbe`, `movq xmm, r64` (bit casts), `test al, 0xF` alignment checks | `fmov x0, d0`, `rev`, `ubfx`/`sbfx`, `add x0, x1, x2, lsl #3` | PTX `mov.b64 {lo, hi}, %rd`, `cvt.*`, `mad.wide.u32`; AMD `v_mad_u64_u32` | `bit_cast` between same-size types is the identity on bits; float -> int casts saturate (no UB); NaN payload canonicalised before comparison in tests |
| **22** | `std-memory-resources-library.md` | thread-local bump pointer via `fs:`/`gs:` segment base (Linux `fs`, Windows `gs`); slab refill `lock xadd` | thread pointer `TPIDR_EL0`; slab refill `ldaddal` | slabs in `.shared`/LDS: `atom.shared.add`, `ds_add_u32`; VRAM pools via `cuMemCreate`/`hsa_amd_memory_pool_allocate` | every resource is a `$vmem` tier pool; exhaustion returns `Result` (`ERR_*` in `MemResError`), never aborts; leak report deterministic (sorted by allocation site) |
| **23** | `std-profiler-library.md` | `rdtsc`/`rdtscp` (invariant TSC: CPUID `80000007H:EDX[8]`), `rdpmc`, `perf_event_open` (syscall 298) | `mrs cntvct_el0`, `cntfrq_el0`, PMU `pmevcntr<n>_el0` (enabled by the kernel), `perf_event_open` (241) | CUPTI, ROCprofiler, Level Zero metrics (host-side); PTX `%clock64`, `%globaltimer` | Stage 1-3 emit no timestamps (determinism law); profiler data never enters build artefacts |
| **24** | `std-regex-library.md` | AVX-512 `vpshufb` nibble lookup, `vpcmpeqb`+`kortestq`, `vpmovmskb`; DFA transition tables in `.rodata` | `tbl`, `cmeq`, SVE2 `match`/`nmatch` | PTX DFA tables in `.const` (`ld.const`), one thread per input; AMD scalar cache loads (`s_load`) | non-backtracking (Thompson/Glushkov) so worst case is `O(n * m)`; match semantics leftmost-first; Unicode classes generated from UCD 15 tables |
| **25** | `std-routines-library.md` | stackful switch saves `rbx rbp r12-r15 rsp` + `mxcsr`/x87 control word; Win64 also `rdi rsi xmm6-xmm15` and TEB stack limits; CET shadow stack `rdsspq`/`incsspq`/`wrssq` | saves `x19-x30`, `d8-d15`, `sp`, `TPIDR_EL0`; GCS (FEAT_GCS) `gcspushm`/`gcspopm` when enabled; SME `ZA` lazy save via `TPIDR2_EL0` | GPU: cooperative thread-block dispatch only (no stack switching); `$pico_routine` = predicated lane | context switch is a leaf, 5 loads + 5 stores order fixed; guard pages below every stack; routine stacks allocated from `$tier2_dram` |
| **26** | `std-serialization-and-marshal-library.md` | `bswap`, `movbe`, `vpshufb` endian swap | `rev`, `rev16`, `rev32`, `ld1`/`st1` with `rev64 v.16b` | PTX `prmt.b32 d, a, 0, 0x0123`; AMD `v_perm_b32` | wire format is explicit little-endian with version tag; schema hash = SHA-256 of canonical schema text; round-trip tests for every `$struct` kind |
| **27** | `std-stl-containers-library.md` | 32/64-byte aligned allocations for `vmovaps`/`vmovdqa64`; contiguous `Vector` growth `rep movsb` | 16-byte aligned `ld1`/`st1`; SVE contiguous `ld1w` | coalesced 128-byte transactions (NVIDIA), 64-lane dword-contiguous (AMD) | growth factor 2 (documented), iterator invalidation rules match the spec table; no Stage-0/1 use |
| **28** | `std-streams-library.md` | SPSC rings: plain `mov` acquire/release (TSO); MPMC via `lock cmpxchg`; `sfence` only after non-temporal stores | `stlr`/`ldar` rings; `casal` for multi-producer | async memory streaming pipelines: `cp.async` double buffering; AQL queue rings; Level Zero events | backpressure is credit-based; ring sizes powers of two; ordering FIFO per producer |
| **29** | `std-strings-and-format-library.md` | `vpcmpeqb`+`vpmovmskb`+`tzcnt` (strlen/find), `pcmpistri` (SSE4.2), `vpshufb` case mapping, `vpcompressb` | `cmeq`/`umaxv`/`addv`; SVE first-fault `ldff1b` + `setffr`/`rdffr` (page-safe strlen); `tbl` | PTX `prmt`, `vabsdiff4`; AMD `v_perm_b32` | UTF-8 only, NFC/NFD tables from UCD 15; `format` of floats uses shortest round-trip (Ryu-class) and is bit-identical across targets; no locale dependence |
| **30** | `std-sync-library.md` | `lock cmpxchg`, `xchg`, `pause`; `futex` syscall 202 (Linux), `WaitOnAddress`/`WakeByAddressSingle` (Windows), `__ulock_wait` (Darwin) | `casal`, `ldaxr/stlxr`, `wfe`; `futex` syscall 98 | CUDA `bar.sync`, `bar.warp.sync`; AMD `s_barrier`; no mutexes on device (spin on `atom` only for short sections) | EBR/RCU grace periods use epoch counters (no timing); mutexes are word + futex (no spurious-wakeup assumptions); Stage 0/1: no-ops (single thread) |
| **31** | `std-time-library.md` | `rdtsc` calibrated against `clock_gettime` (syscall 228 `CLOCK_MONOTONIC`); Windows `QueryPerformanceCounter` | `cntvct_el0`/`cntfrq_el0`; `clock_gettime` syscall 113 | PTX `%globaltimer` (ns, driver-quantised), `%clock64`; AMD `s_memrealtime` (100 MHz) | Stage 1-3 never read the clock (Strict Determinism Law); `Duration` arithmetic saturating/checked per API; leap seconds smeared or rejected as documented |
| **32** | `std-utilities-library.md` | `cmovcc`, `popcnt`, `lzcnt`, `tzcnt`, `blsr`, `andn`, `pext` | `csel`, `cnt` (NEON `cnt v.8b` + `addv`; FEAT_CSSC scalar `cnt`), `clz`, `rbit`+`clz` (ctz) | PTX `popc.b32`, `clz.b32`, `brev.b32`, `bfind`, `shfl.sync`; AMD `v_bcnt_u32_b32`, `v_ffbh_u32`, `v_readlane_b32` | `min/max` of floats follow IEEE `minimum/maximum` (NaN-propagating) documented; `clamp` argument-order checks |
| **33** | `std-flowchart-library.md` | Sugiyama layering: longest-path layering then crossing minimization (barycenter), coordinates by Brandes-Koepf; scalar integer coordinate solver | same algorithms on NEON/SVE2 `sdot`-free integer lanes | GPU layout passes are optional `$extern` accelerators | layout is a pure function of the AST and seed-free tie-breaking (stable sort by node id) |

## 3.2 `std/file`

| # | Spec | x86-64 instructions & ABI points (Intel SDM / AMD APM / SysV / Win64) | AArch64 instructions & ABI points (Arm ARM / AAPCS64) | GPU / TPU / SoC instructions (PTX / GCN / Xe / HVX) | Determinism & verification contract |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **34** | `std-file-archive-bundle-library.md` | ZIP local header `0x04034B50`, central dir `0x02014B50`, EOCD `0x06054B50`; TAR 512-byte ustar blocks; `mmap`/`MapViewOfFile`; CRC-32 `vpclmulqdq` folding | `crc32x` (IEEE), `pmull` folding; `mmap 222` | chunked GPU inflate (independent deflate blocks per CTA); DirectStorage GDeflate | extraction order = central-directory order; path traversal (`..`, absolute) rejected; entry timestamps ignored when repacking (reproducible archives) |
| **35** | `std-file-csv-tsv-library.md` | simdjson-style masks: `vpcmpeqb k, zmm, zmm` for `,`/`"`/`\n`, `kmovq`, `tzcnt`, `blsr`, `vpclmulqdq` for quote-parity prefix-XOR | NEON `cmeq` + `shrn` mask extraction, `pmull` prefix-XOR; SVE2 `match` | PTX per-CTA newline `ballot`, columnar scatter into `.global` | RFC 4180 + strict mode; field limits enforced; BOM handling documented; decode into columnar buffers in row order |
| **36** | `std-file-excel-library.md` | inflate + SAX-style XML tokenizer over OOXML parts (`xl/worksheets/*.xml`, `sharedStrings.xml`) | same (scalar + NEON `cmeq` tag scan) | pre-parsed columns uploaded to VRAM (dataframe) | no macros/VBA execution ever; zip-bomb limits (ratio and absolute); sheet order preserved |
| **37** | `std-file-external-store-formats-library.md` | GGUF magic `GGUF` (`0x46554747` LE) + version 3, alignment default 32; safetensors: u64 LE header length + JSON header; ONNX protobuf varints; `mmap` + `MAP_POPULATE` | same layouts; `mmap 222`; `ld1`/`st1` copies | GPUDirect Storage DMA; `cuMemHostRegister`/`hipHostRegister`; Level Zero USM host | `.pt`/pickle loading runs inside `StoreSandboxPolicy` (no arbitrary object construction); tensor alignment verified before zero-copy mapping |
| **38** | `std-file-json-jsonl-library.md` | simdjson stage 1: `vpshufb` byte classification, `vpclmulqdq` prefix-XOR (quote mask), `vpmovmskb`; stage 2 scalar/branchless | `pmull` (`pmull v.1q, v.1d, v.1d` with all-ones) prefix-XOR, `tbl` classification | parallel JSONL record ingest: one record per warp, `ballot` structural index | numbers parsed with correctly-rounded decimal -> binary (Eisel-Lemire fast path + fallback); duplicate-key policy explicit; depth limit 1024 |
| **39** | `std-file-media-formats-library.md` | PNG: CRC-32 + inflate + Paeth/Sub/Up filters with `vpsadbw`/`psubusb`; JPEG: AAN IDCT `vpmulhw`; colour convert `vpmaddubsw`; WAV PCM; MP4 box parser | IDCT with `smull`/`sqrdmulh`; `tbl` for channel shuffles | NVDEC (`cuvidDecodePicture`), AMD VCN (VA-API/AMF), Intel QSV hardware decoders (host driver calls) | decoders are bit-exact to the reference (JPEG IDCT accuracy class stated); metadata (EXIF/XMP) parsed with bounded sizes |
| **40** | `std-file-parquet-arrow-library.md` | bit-unpack `vpmultishiftqb` (VBMI), `pdep`/`pext`; Snappy/Zstd; dictionary/RLE hybrid; Arrow IPC (flatbuffers) zero-copy | SVE2 `bext`/`bdep`, `tbl`; NEON `ushr`/`and` unpack | direct Arrow columnar buffers into VRAM (`cuMemcpyHtoDAsync` from 64-byte aligned buffers) | validity bitmaps LSB-first; offsets 32/64-bit checked; row-group order preserved |
| **41** | `std-file-pdf-docx-library.md` | Flate inflate, xref streams, LZW; TrueType `glyf` parsing; DOCX = ZIP + XML | same (scalar + NEON scans) | CPU rasterization; GPU glyph atlas sampling | no JavaScript/embedded-file execution; object-stream recursion depth bounded; text extraction order = content-stream order |
| **42** | `std-file-sqlite-hdf5-binary-library.md` | SQLite file: 100-byte header `SQLite format 3\0`, page size 512..65536, varints (1-9 bytes), B-tree pages; HDF5 superblock `\x89HDF\r\n\x1a\n`, chunk B-trees; `mmap` | same layouts; big-endian field decode with `rev` | HDF5 chunk loading straight into GPU tensor memory | read-only by default; journal/WAL replay semantics tested; checksum validation on HDF5 object headers (v2) |
| **43** | `std-file-text-markdown-library.md` | scalar state machine; `vpcmpeqb` bitmaps for `\n`, `#`, `*`, `` ` `` | scalar + NEON `cmeq` special-character mask | CPU-rendered AST into UI textures | CommonMark 0.31 / GFM spec conformance suite; HTML output escaped by default |
| **44** | `std-file-xml-html-library.md` | `vpcmpeqb` for `<`, `>`, `&`; HTML5 tokenizer (WHATWG states); entity table lookup | `cmeq` scans; `tbl` entity classes | parallel document tree parsing on CPU worker pool | XXE/external entities disabled by default; billion-laughs expansion limits; HTML5 tree-construction conformance tests |
| **45** | `std-file-yaml-toml-ini-library.md` | indentation stack + hash insertion; scalar tokenizer; `vpcmpeqb` for `:`/`#`/newline | scalar + NEON | offline config parsing into static runtime constants | YAML 1.2 core schema (no implicit `yes/no` booleans); TOML v1.0 datetime types preserved; anchors/aliases depth-limited |

---

# 4. BOOTSTRAP STAGE GATING RULES

| Stage | What must exist | Library surface allowed | Execution class |
| :-: | :--- | :--- | :--- |
| 0 (assembly seed) | `primitive_x86_64.asm`, `primitive_aarch64.s` | none (only 6 raw intrinsics `$sys_open/read/write/close/mmap/exit`) | seed-synchronous |
| 1 (`bootstrap_compiler.vtra`, `Vetra-0`) | `$std::errors` (value-only subset), `$std::mem` (bump arena), `$std::strings` (byte slices), `$std::io` (raw read/write), `$std::fs` (open/read/write/close), `$std::hash` (FNV-1a + SHA-256), `$std::utilities` (`min/max/clamp/swap`) | monomorphic, no generics/traits/closures | seed-synchronous |
| 2 (full `Language-1`) | everything else in `std/core` and all of `std/file` | full library | Hyper-Async (`ASYNC` everywhere except the SYNC-GATE list of Section 6.3) |
| 3 (self-verification) | same as 2, rebuilt by Stage 2 | same | same; output hashes must equal Stage 2's |

A spec marked "Stage 1/2" is *implemented twice*: a minimal `Vetra-0` subset for Stage 1, and the full version for Stage 2; the two share the same ABI so Stage 2 can replace Stage 1's object code module by module.

---

# 5. `$CoreFileBootstrapFSM` (`$stmac`)

```vetra
$struct: $state_cf_seed_init { $var: core_specs_loaded: uint32; $var: file_specs_loaded: uint32; }
$struct: $state_cf_core_lowered { $var: core_functions_compiled: uint64; $var: simde_active: bool; }
$struct: $state_cf_file_lowered { $var: format_parsers_ready: uint32; $var: mmap_active: bool; }
$struct: $state_cf_cross_verified { $var: x86_sha256: string; $var: arm_sha256: string; }
$struct: $state_cf_bootstrap_complete { $var: all_specs_ready: bool; $var: spec_count: uint32; }
$struct: $state_cf_bootstrap_fault { $var: spec_id: uint32; $var: error_code: string; }

$stmac: $CoreFileBootstrapFSM {
    $states: [
        $state_cf_seed_init, $state_cf_core_lowered, $state_cf_file_lowered,
        $state_cf_cross_verified, $state_cf_bootstrap_complete, $state_cf_bootstrap_fault
    ];
    $initial: $state_cf_seed_init;
    $transitions: [
        $state_cf_seed_init -> $state_cf_core_lowered,
        $state_cf_core_lowered -> $state_cf_file_lowered,
        $state_cf_file_lowered -> $state_cf_cross_verified,
        $state_cf_cross_verified -> $state_cf_bootstrap_complete,
        $state_cf_seed_init -> $state_cf_bootstrap_fault,
        $state_cf_core_lowered -> $state_cf_bootstrap_fault,
        $state_cf_file_lowered -> $state_cf_bootstrap_fault,
        $state_cf_cross_verified -> $state_cf_bootstrap_fault
    ];
}
```

`spec_count` is not a literal: the FSM entry action reads it from the computed inventory (`33 + 12` today, re-derived on every run). `$state_cf_cross_verified` holds the two per-architecture hashes of the library object set; equality (`ERR_BOOT_014` on mismatch) is required before `$state_cf_bootstrap_complete`.

---

# 6. REFERENCE SUPPLEMENT: LOWERING ORDER CONTRACT, EDGE CASES & VERIFICATION

## 6.1 Topological Lowering Order Contract
- **Stage-1 Core (`Vetra-0` subset)**: `$std::errors`, `$std::mem`, `$std::strings`, `$std::io`, and `$std::fs` (minimal sync POSIX/Win32 syscalls) MUST compile under Stage-0 ASM so Stage-1 can read `.vtra` files and emit binaries.
- **Stage-2+ Full Core & File Formats**: `$std::collections`, `$std::marshal`/`$std::serialize`, `$std::profiler`, and the `$std:$file:*` namespaces (columnar/Arrow-Parquet, binaryfmt/HDF5-SQLite, archive/ZIP) compile once Stage-1 is self-hosted.

## 6.2 Edge Cases & Failure Modes
1. **Allocation in `$std::errors` during OOM**: `Result[T, E]` and `OutOfMemory` error structs are strictly stack/value-allocated (`0` heap allocations) so OOM never triggers recursive allocation.
2. **Untrusted external store deserialization (`.pt`/`.pkl`)**: `StoreSandboxPolicy` (`ERR_EXT_003`) is enforced even during Stage-2 tooling builds.
3. **AArch64 syscall table differences**: `$sys_open` lowers to `openat(AT_FDCWD, ...)` (Linux AArch64 has no `open`); code that hard-codes x86-64 syscall numbers is rejected by the Stage-0 emitter's target table (`ERR_BOOT_006`).
4. **NaN canonicalisation**: x86 SSE produces the *negative* quiet NaN (`0xFFC00000`) for invalid operations, AArch64 the *positive* one (`0x7FC00000`); every serializer and hash canonicalises NaN payloads before encoding so cross-architecture digests agree.
5. **Directory enumeration order** (`getdents64` returns filesystem order): `$std::fs` sorts entries bytewise before exposing them to any code path that feeds a build artefact.
6. **CRC polynomial mix-ups**: ZIP/PNG/gzip use IEEE CRC-32 (`0xEDB88320`; ARM `crc32x`), storage/iSCSI-style checks use CRC-32C (`crc32cx`, x86 SSE4.2 `crc32`); the two are separate APIs.

## 6.3 Pure-Vetra Lowering Gate Example

```vetra
$fn:"verify_core_file_bootstrap"(bool stage0_io_ok, bool stage1_fs_ok) -> Result[bool, str] {
    if (!stage0_io_ok) { $ret Err("stage0_io_syscall_bridge_missing"); }
    $ret Ok(stage1_fs_ok);
}

# Inventory check: the table documents must cover exactly the specs found on disk.
$fn:"verify_spec_inventory"(uint32 on_disk, uint32 mapped) -> Result[bool, str] {
    if (mapped < on_disk) { $ret Err("spec_missing_from_table"); }
    if (mapped > on_disk) { $ret Err("table_references_unknown_spec"); }
    $ret Ok(true);
}

$test: "inventory_check_detects_drift" {
    assert_eq(verify_spec_inventory(45, 45), Ok(true));
    assert_eq(verify_spec_inventory(46, 45), Err("spec_missing_from_table"));
    assert_eq(verify_spec_inventory(45, 46), Err("table_references_unknown_spec"));
}
```

## 6.4 Hyper-Async vs. Minimal Synchronous Gates

Across `std/core` and `std/file`, **only** required Vetra-internal and backend-necessary tasks execute synchronously: Stage-0/1 seed syscalls, `$std::sync` atomic CAS/fence primitives, stack-allocated OOM `Result[T, E]` traps, constant-time zeroization on drop, and `StoreSandboxPolicy` (`ERR_EXT_003`) validation. **Everything else** (`$std::fs`, `$std::io`, `$std::streams`, `$std::routines`, compression, and Arrow/Parquet/HDF5/SQLite I/O) executes asynchronously via `$intr`/`$intr_cycle` and `$async`/`$handle[T]`.

| API family | Execution class | Completion |
| :--- | :--- | :--- |
| `$std::fs` open/read/write/stat/readdir | `ASYNC` | `io_uring` CQE / IOCP packet -> `$intr` -> `$handle[T]` |
| `$std::io` buffered readers/writers | `ASYNC` (buffer hit completes inline without parking) | as above |
| `$std::sync` Mutex/RwLock/Semaphore/CondVar | `ASYNC` on contention (parks the routine on a futex word), `SYNC-GATE` only for the atomic CAS itself | futex wake -> routine resume |
| `$std::streams` | `ASYNC` | credit return |
| `$std::compress`, `$std:$file:*` codecs | `ASYNC` (CPU worker or GPU stream) | `$handle[T]` |
| `$std::hash`, `$std::encoding`, `$std::strings`, `$std::utilities` | pure compute, never park | n/a |

## 6.5 Verification & Cross-Links
- **Verification**: Validate the `$std::core` and `$std:$file:*` symbol tables against Stage-2 == Stage-3 deterministic builds; run round-trip serialization `$test`s; run the NIST CAVP vectors for every accelerated hash; run the cross-architecture NaN/endianness goldens; verify that the Section 0 inventory equals the number of rows in Sections 1-2.
- **Cross-Links**: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) · [`../engines/memory-safety.md`](../engines/memory-safety.md) · [`../conventions/containers-and-constants.md`](../conventions/containers-and-constants.md)

---

# 7. `docs/others` RULE BOOKS (2 DOCUMENTS)

These two documents are not library specs; they are normative rule books consumed by the regex and flowchart parser engines and by the `std/core` regex and flowchart libraries. They are counted in the 194 (classic 181 + `docs/vetra/` 11 + `docs/others/` 2) but are not part of the 181 classic set.

| # | Document | Mapping | Consumer(s) | Bootstrap treatment |
| :-: | :--- | :--- | :--- | :--- |
| **O1** | [`regex-rules.md`](../others/regex-rules.md) | rule book consumed by the regex engine | [`../engines/regex-parser-engine.md`](../engines/regex-parser-engine.md), [`../std/core/std-regex-library.md`](../std/core/std-regex-library.md) (row 24) | Stage 2: rules are data tables compiled into the regex engine's matcher tables; no code of their own |
| **O2** | [`flowchart-rules.md`](../others/flowchart-rules.md) | rule book consumed by the flowchart engine | [`../engines/flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md), [`../std/core/std-flowchart-library.md`](../std/core/std-flowchart-library.md) (row 33) | Stage 2: rules are data tables compiled into the flowchart parser/layout tables; no code of their own |


---

# 8. C `<stdio.h>` AND SYSCALL REFERENCE POINTERS (ADDED)

For the freestanding bottom of `$std::io` and `$std::fs` the seed needs only the six raw intrinsics. The following sections hold the verified detail and were added without changing the rows above:

| Topic | Where |
| :--- | :--- |
| C stdio function to syscall mapping, `fopen` mode to `openat` flag table (`0x241` for `"w"`), observed `strace` behaviour of a hosted libc | [`../std/core/std-io-library.md`](../std/core/std-io-library.md) Section 8.8 |
| Linux x86-64 syscall ABI (`RAX`, `RDI, RSI, RDX, R10, R8, R9`; `RCX`/`R11` clobbered), raw read/write and file-creation sequences, i386 `int 0x80` reference | [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) Sections 2.1.1, 2.1.2, 2.1.4 |
| Freestanding formatted output (`mini_printf`: `%s %d %u %x %ld %c %%`, buffered, stack arguments, 32-bit `%d`) | [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) Section 2.1.3 |
| System V versus Microsoft x64 (shadow space, variadic float mirroring, callee-saved sets, red zone) | [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) Section 1.3.1 |
| Generic syscall table shared by AArch64 and RISC-V 64, libc argument registers of the three 64-bit ISAs | [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) Section 2.1.1 |
