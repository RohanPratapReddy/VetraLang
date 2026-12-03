# TRANSLATIONAL ENGINE & POLYGLOT COMPILATION SPECIFICATION

- **NOTE**: This specification defines the architecture, compilation pipelines, foreign function interface (FFI), zero-copy tensor sharing protocols, type-marshaling rules, error mapping, sandboxing, and execution models for Vetra's built-in **Translational Engine** (`$translate: true`). The *import-side syntax and property reference* is normative in [`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3 (Wave A, authoritative); this document specifies the engine behind it and must not contradict it. Where the older text of this document used different spellings (`$gil: release | acquire | isolate`, `try/except` around foreign calls, `<<<grid, block>>>` launch syntax), the conventions' forms are used below and the old spelling is listed in Section 6.1 / Section 7.1 as a deprecated alias or logged as a gap.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; Python dunders are lowered to Vetra hooks and never emitted as `__xxx__` (Section 4.3).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Execution classes (conventions Section 3.7 of imports-and-exports): a foreign call is `ASYNC` (dedicated `$tc` foreign-call ring, returns `$handle[T]`; the caller parks, the OS worker is not held) unless the bridge function is annotated `@nonblocking` (**PENDING R2-A4-17**), in which case it is a non-parking `COMPUTE` call. The only SYNC-GATEs of this engine are the atomic publication of a patched call-site pointer, the `PinGuard` pin/unpin page-table commit, the GIL state transition, and the foreign-fault trap (Section 10.7).
- **NOTE**: Error enums carry `@error_band(...)`: `TranslateError` is `@error_band("E9880..E9899")` (Section 16; gap `R2-B4-05`).
- **NOTE (add-only expansion, parts 21 to 30)**: this document is expanded **add-only**: Sections 0 to 20 and the addendum keep their numbers and text; new top-level parts 21 to 30 follow the addendum (fused polyglot code, one pipeline for any language mix, foreign code to VBF/DCVBF, the presence rule and the closed provider table, the reverse direction, one section per base language, extended support (later), coverage/conformance/glossary/error codes, cross-references, implementation backlog). Where the older text is affected an add-only `Note (parts 21-30)` line is placed in the section. The new byte formats are in `platform/vbf/32` to `34` and `platform/dcvbf/24` and `25`.
- **NOTE (reading guide)**: to **write** a fused unit read Part 21; to understand **how it is built and run** read Part 22; to **add or audit a language** read Parts 23, 26 and 27; to find out **why a translation refused to start** read Part 24 (presence rule, error `ERR_TRANSLATE_FRONTEND_MISSING`); to **emit Vetra as another language** read Part 25; error codes, matrices and the glossary are in Part 28; byte layouts are in the VBF/DCVBF documents cited by Part 29. Part 30 is only a backlog (nothing is implemented). Error band of the new codes: `PolyglotError` `E1-1000..E1-1079` (Part 28.5), docs only.
- **NOTE (C and C++ lowering)**: the end-to-end design of lowering C and C++ to VBF and DCVBF in the 64-bit word format (add-only; Sections 26.1 and 26.2 stay normative for the base subsets) is [`../platform/vdk/translational/c-and-cpp-lowering/0-index.md`](../platform/vdk/translational/c-and-cpp-lowering/0-index.md).
- **NOTE (LLVM IR lowering)**: the end-to-end design of lowering LLVM IR (textual and bitcode) to VBF and DCVBF in the 64-bit word format (add-only; it refines the LLVM bitcode path of Section 19.1 and the bitcode lifter of Section 2 and replaces nothing) is [`../platform/vdk/translational/llvm-lowering/0-index.md`](../platform/vdk/translational/llvm-lowering/0-index.md).

# 0. VBF AS THE TRANSLATION PIVOT (STREAMING, NO AST)

**Decision (default).** Translation (polyglot interop and source-to-source) no longer round-trips through an AST. Foreign front ends stream per declaration into the same VBF function records (with DCVBF source maps) as `.vtra` does ([`compilation-engine.md`](compilation-engine.md) section 0.1); code translated from VBF to another language is generated from VBF records plus DCVBF names, one function at a time. Bindings and polyglot stubs are VBF records with extern relocations by hash; loading and mapping of translated or JIT code follows the async lazy executor model in [`execution-engine.md`](execution-engine.md). Source formatting of generated output uses the token stream only.


## 0.1 JIT as a consumer of the back ends

```text
 Source/VBF ──> [Loader] ──> [VBF Verifier] ──> [Interpreter]   (always the first executor)
                  class-loader      │                 ▲
                  role              │ dashed          │ dashed
                                    ▼                 ┆
                                  [JIT] ┄┄┄┄┄┄┄┄┄┄┄┄┄┘
   verifier -> JIT (dashed): verified VBF, hot-candidate hints, profile data
   JIT -> interpreter (dashed): compiled code installed into the interpreter's function dispatch table,
        entered on the next call or by on-stack replacement; a guard failure deoptimizes back to the interpreter
   everything is async: compile queue, install, deopt notifications
```

The JIT of the VVM lowers verified VBF through the same back-end emitters the translational engine uses (`platform/vdk/backends`: x86-64 machine code, simulated back-end for other targets); its output is installed into the interpreter's dispatch table, not written to a file. Accelerator targets are chosen by the vctrl placement. See `platform/vvm/5-execution-engine-interpreter-and-tiered-jit.md` section 0.

- **Translational Engine Wire Word (`CLS = 0x04`)**: Polyglot forward/reverse operations use MSB classifier `0x04` (`bits[63:56]`) + 3B header (`bits[55:32]`: `DIRECTION[55:54]` [`00=Fwd->VBF/DCVBF`, `01=Fwd->Machine Code & Exec`, `10=Rev->Target Source`, `11=Rev->Target Compile & Exec`], `INTERMEDIATE_FMT[53:52]`, `TRANSLATE_MODE[51:50]`, `FIDELITY_TRUST[49:48]`, `LANG_ID[47:42]` [`0=Vetra`, `1..18=CPU`, `19..32=GPU`], `PIPELINE_STAGE[41:40]`, `TARGET_ARCH[39:36]`, `OPT_CACHE_FLAGS[35:32]`) + 4B `[provider_or_block_id:16 | unit_or_fn_uid:16]` payload (`bits[31:0]`). Dynamically referenced packages, imports, and modules/containers across Pure Vetra, Mixed, and Pure Foreign units lower via `0x82` (Packages), `0x83` (Imports), and `0x84` (Modules & Containers).

## Table of Contents

0. [VBF AS THE TRANSLATION PIVOT (STREAMING, NO AST)](#0-vbf-as-the-translation-pivot-streaming-no-ast)
1. Core architecture & the translational engine (1.1 philosophy, 1.2 `$translate` flag, 1.3 cache, 1.4 pipeline stages, 1.5 trust model)
2. Import syntax & translation descriptors (2.1 full form, 2.2 compact, 2.3 whole library, 2.4 resolution rules, 2.5 property reference)
3. Translation modes & compilation backends (A-D, per-language backend matrix, mode-selection guide)
4. Cross-language type marshaling & ABI classification (4.1 scalars, 4.2 strings, 4.3 composites/classes, 4.4 enums/unions/callbacks, 4.5 ownership, 4.6 SysV/Win64/AAPCS64 aggregate classification)
5. Zero-copy memory & tensor interoperability (DLPack, buffer protocol, Arrow, CUDA)
6. Concurrency, threading & GIL management
7. Exception propagation & error marshaling
8. Language-specific translation workflows & concrete examples
9. Bidirectional exporting (native modules to external languages)
10. CLI & toolchain integration
11. Multi-language concurrency & pipeline translation bridge (Go, Rust, C++20, CUDA)
12. Formal polyglot translation lifecycle state machine
13. Python `__future__`, `annotationlib`, `typing`, `collections` & companion stdlib lowering
14. Proposed: inline polyglot blocks (`$lang_block`)
15. Bidirectional & foreign-to-foreign conversion (`$std::translate`)
16. Store interoperability, error band `TranslateError` & end-to-end example
17. Hyper-async polyglot FFI with minimal sync gates
18. Reference supplement: contracts, ABI safety, edge cases, parity, migration table
19. Translation-toolchain parity & conformance tests
20. Cross-links
21. Fused polyglot code (foreign blocks inside a Vetra unit: forms, properties, scope, marshaling, ordering, isolation, examples)
22. One pipeline regardless of language mix (compiler path, interpreter path, flags, per-block front ends, cache keys, determinism)
23. Foreign code to VBF/DCVBF (lowering levels, per language family, VBF extensions, recovery records, conformance matrix)
24. Presence rule and the closed provider table (discovery, probing, hash pinning, errors, offline, exploit-class rules)
25. Reverse direction: Vetra and fused code to other languages (emission tables, relooper, shims, profiles, round trips)
26. Base language support (26.1 C, 26.2 C++, 26.3 C#, 26.4 Java, 26.5 Rust, 26.6 Go, 26.7 JavaScript, 26.8 TypeScript, 26.9 HTML, 26.10 CSS, 26.11 WebAssembly, 26.12 Python, 26.13 R, 26.14 Ruby, 26.15 Perl, 26.16 Zig, 26.17 Julia, 26.18 Fortran)
27. Extended support (later): placeholder and extension procedure
28. Coverage matrix, conformance set, glossary, error code table and band claim
29. Cross-references of parts 21 to 30
30. Implementation backlog and open questions
31. GPU languages as base languages (owner decision 2026-11-21: roles, three flows, matrix of 14 GPU languages, why Mojo and Futhark are not primary)
32. Provider rows 23 to 51 for the GPU languages, library providers, probing, real dev-host findings
33. Base GPU language support (33.1 CUDA C++, 33.2 PTX, 33.3 SASS, 33.4 HIP, 33.5 AMD assembly, 33.6 OpenCL C, 33.7 SYCL, 33.8 SPIR-V, 33.9 Vulkan GLSL, 33.10 WGSL, 33.11 MSL, 33.12 HLSL/DXIL, 33.13 Triton, 33.14 Rust GPU flows, 33.15 Mojo/Futhark record)
34. Vetra to GPU language emission (kernels and commands, emission targets, command to driver call table, worked example, representability)
35. The compile, load, launch and driver path (pipelines, JIT policy, fat modules, streams, completion, cache keys, fallback rules)
36. Device memory model mapping to `$vmem` (spaces and tiers, unified/pinned/peer/virtual memory, consistency, atomics, cache control)
37. Execution model, scheduling hook and numerics (hierarchy, `dev_*` intrinsics, interrupt cycle, vvm 30 to 35 hook, determinism modes, exact integer kernels)
38. VBF and DCVBF items, error codes (`GpuTranslateError`), GPU exploit-class rules, sources, open owner questions
39. GPU conformance plan, glossary, cross-references and backlog delta

---

# 1. CORE ARCHITECTURE & THE TRANSLATIONAL ENGINE

## 1.1 Architectural Philosophy & Zero-Boilerplate Interop
- In modern heterogeneous software systems, high-performance computing requires tapping into existing foreign ecosystems (e.g. PyTorch and NumPy for AI, OpenBLAS and LAPACK for linear algebra, OpenCV for image processing, Rust crates for safe concurrency, and CUDA for GPU acceleration).
- Traditional cross-language bridges rely on fragile, high-overhead intermediate glue: manual C-wrappers, SWIG interface files, PyBind11 bindings, or manually maintained `extern "C"` declarations.
- The **Translational Engine** eliminates this friction. By specifying `$translate: true` inside import declarations, the Vetra runtime automatically:
  1. Inspects, parses, or dynamically introspects the target foreign module.
  2. Synthesizes low-level ABI bindings or transpiles the source code into native representations.
  3. Marshals data types, pointers, and tensors between the foreign and native memory spaces.
  4. Wraps foreign functions, classes, and structs into native descriptors (`$fn`, `$cls`, `$struct`, `$arr`, `$buf`).

## 1.2 The $translate Flag & First-Time Compilation Overhead
- The `$translate` property explicitly governs whether the translation compiler is engaged:
  - `$translate: true` (default for foreign imports): Activates the translational compilation pipeline.
  - `$translate: false`: Bypasses translation. Used strictly for Vetra-to-Vetra imports where foreign bridging is unnecessary.
- **First-Time Overhead**: During the initial execution of an import with `$translate: true`, a one-time compilation/transpilation step occurs. Depending on the target language, this involves header parsing, Clang/LLVM JIT compilation, or CPython `ast` inspection of the foreign module (the foreign tool's own tree, consumed one declaration at a time).
- Once compiled, the resulting binary objects, symbols, and type-marshaling trampolines are serialized into native cache artifacts. Subsequent program runs load the cached artifacts directly, achieving near-zero-latency native execution speed.
- `$translate: false` combined with an `$extern` declaration ([`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3.5) loads the library as an opaque native library with no header parsing: the signatures are exactly the hand-written `$extern` ones and every call needs an `$unsafe` boundary.

## 1.3 Persistent Binary & IR Caching Architecture (.cache/$translate/)
- All translation artifacts are cached deterministically under `.cache/$translate/{hash}/`.
- The cache key hash is computed from:
  $$\text{Hash} = \text{SHA-256}(\text{Source Code/Headers} + \text{Compiler Flags} + \text{Target Arch} + \text{Language Runtime Version})$$
- Cache artifacts include:
  - Compiled shared objects (`bridge.so` / `bridge.dll` / `bridge.dylib`).
  - Optimized LLVM bitcode (`bridge.bc`) when the foreign front end is LLVM-based (clang, rustc, nvcc/NVPTX, Zig).
  - Native symbol mapping tables (`symbols.map`).
  - Type layout descriptors for structs and classes (`layout.vlay`: field name, offset, size, alignment, bit-field widths, endianness).
  - A manifest `MANIFEST.sha256` listing every artifact's digest (verified on load; mismatch = `ERR_TRN_CACHE_INTEGRITY`, the entry is dropped and rebuilt).
- **Determinism**: the key contains no timestamps or absolute paths (`--remap-path-prefix` applied to foreign compilers where supported), so identical inputs yield identical keys on every machine and the cache can be shared (`$cache: true` + remote CAS of the build system, [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)).
- **Invalidation**: any key component change (source/header bytes, `$flags`, target/`--mcpu`, runtime version string reported by the bridge), a different `vetrac` ABI version, or a manifest mismatch. A concurrent first compile of the same key by two processes is serialised by an `O_EXCL` lock file `<hash>.lock`; the loser waits asynchronously and then reads the winner's artifacts (no duplicate work, no torn files: artifacts are written to a temp dir and `rename(2)`d into place, the atomic publication step).
- **Eviction**: `vetra cache --clean-translate [--older-than=<dur>]` (CLI Section 3.5); size cap `translate_cache_max` (default `2 GiB`, LRU by last access).

```vetra
# Cache structure on disk:
# .cache/$translate/
#   └── a1f89c02d4b.../
#       ├── bridge.so
#       ├── bridge.bc
#       ├── symbols.map
#       ├── layout.vlay
#       └── MANIFEST.sha256
```

## 1.4 Pipeline Stages (what happens on a cache miss)

| # | Stage | Input | Output | Execution class | Failure |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | Descriptor validation | `$lang:$properties{...}` | validated property set | COMPUTE | unknown key for the language -> `ERR_MOD_004` (conventions) |
| 2 | Cache probe | key (Section 1.3) | hit -> stage 9; miss -> stage 3 | COMPUTE (file stat) | - |
| 3 | Toolchain discovery | `$lang`, `$env:$path`, `PATH`, `CC`/`CXX` env (sandbox allow-list) | resolved compiler/runtime + version | ASYNC (process spawn) | `ERR_TRN_TOOLCHAIN_MISSING` |
| 4 | Front-end / introspection | foreign source/headers/module | foreign declaration records + symbol table (the foreign tool's own parse output, consumed one declaration at a time; clang LibTooling for C/C++; `rustc` metadata + `syn`-class parse for Rust; CPython `ast` + `inspect` for Python; Zig `std.zig.Ast`; Julia `Meta.parse`; wasm module imports/exports) | ASYNC (worker pool) | `ERR_TRN_HEADER_PARSE`, `ERR_TRN_BLOCK_TYPE_ERROR` |
| 5 | Type mapping | foreign types | Vetra types + ABI descriptors (Section 4) | COMPUTE | `ERR_TRN_UNREPRESENTABLE`, `ERR_TRN_ABI_LAYOUT_MISMATCH` |
| 6 | Code generation | per `$mode` (Section 3) | `native_transpile`: VIR; `jit_compile`/`ffi_direct`: object/shared object + stubs | ASYNC | foreign compiler diagnostics are forwarded as `E`-coded notes with the foreign span |
| 7 | Stub synthesis | symbol table | marshaling trampolines (ABI stubs, GIL gates, error converters) emitted as VIR | COMPUTE | - |
| 8 | Link + seal | objects + stubs | `bridge.so`, `symbols.map`, manifest | ASYNC | link error forwarded |
| 9 | Bind | artifacts | symbol addresses patched into call sites (lazy `$lazy` symbols patched on first call) | ASYNC + one SYNC-GATE (atomic call-site pointer publish) | `ERR_TRN_SYMBOL_NOT_FOUND` |

All stages 3-8 run on the compiler worker pool and never block the driver thread; independent imports translate in parallel. With `--translate-all` the driver runs stages 1-8 ahead of time for every `$translate: true` module in the build graph.

## 1.5 Trust Model of Foreign Code

| Mode | Code runs... | Memory isolation | What a hostile/buggy foreign library can do |
| :--- | :--- | :--- | :--- |
| `native_transpile` | as Vetra IR in the module's own domain | full Vetra safety (borrow checker, bounds checks) after translation | nothing beyond what safe Vetra can do |
| `jit_compile` / `ffi_direct` | in-process native code | **none** (shares the address space) | arbitrary memory corruption, crash the process; outside `$unsafe` only *checked-header-synthesised* signatures may be called |
| `vm_bridge` (CPython, V8/QuickJS, Julia, wasmtime) | in an embedded runtime | VM-level (wasm: linear memory + capabilities); CPython/V8/Julia: none from native extension modules | VM-level code is contained only as far as the VM is; native extensions inside the VM are not |
| `$isolate: process` (**proposed**, Section 10.7) | child process behind a shared-memory `$chan_ring` | OS process boundary + optional `seccomp`/`landlock` | crash of the child only |

Untrusted foreign code MUST use `vm_bridge` for WASM or the process-isolated form; the conventions state that a segfault inside `ffi_direct` code is undefined unless the call runs sandboxed ([`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3.6, rule 2). This document's earlier claim that SIGSEGV is transparently trapped and the call replayed is withdrawn: signal-handler recovery is *best-effort diagnostics*, never a safety guarantee (Section 7.4).

---

# 2. IMPORT SYNTAX & TRANSLATION DESCRIPTORS ($lang:$properties)

## 2.1 Full-Form Translation Property Descriptor
- When fine-grained control over the translation backend, compiler optimization, or threading is required, the full-form descriptor syntax is used (property names and values follow [`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3.5):

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import torch; import torchvision.models as models";
    $translate: true;
    $mode: jit_compile;              # native_transpile, jit_compile, ffi_direct, vm_bridge
    $cache: true;                    # enable persistent disk caching
    $opt: 3;                         # optimization level (0, 1, 2, 3, fast)
    $gil: scoped_release;            # hold | scoped_release | disable   (Section 6.1)
    $flags: ["-lcuda", "-lcudart"];  # extra foreign compiler/linker flags (part of the cache key)
} <- "torch_vision" get "models.resnet50" alias ResNet50
```

> **Note (round 2)**: the earlier text of this example wrote `$link: [...]` and `$include_dirs: [...]`. The conventions define a single `$flags` list (`-l...`, `-I...`, `-march=...` are passed through to the foreign toolchain); `$link`/`$include_dirs` are accepted as **sugar** that the descriptor validator rewrites into `$flags` entries (`-l<name>`, `-I<dir>`) so they remain part of the cache key. See Section 2.5.

## 2.2 Compact Inline / Object-Literal Syntax
- For rapid prototyping and standard library imports, a compact object literal syntax is supported:

```vetra
# 1. Importing Python PyTorch sigmoid activation
at $env:$path = {$lang: "python"; $run: "import torch"; $translate: true} get "torch.sigmoid" alias sigmoid;

# 2. Importing C standard library math function
at $env:$path = {$lang: "c"; $run: "#include <math.h>"; $translate: true} get "cos" alias c_cos;

# 3. Importing Rust fast matrix multiplication
at $env:$path = {$lang: "rust"; $run: "use fast_matrix::gemm;"; $translate: true} get "gemm" alias rust_gemm;

# 4. Importing CUDA custom kernel
at $env:$path = {$lang: "cuda"; $run: "void vector_add(...); /* CUDA kernel */"; $translate: true} get "vector_add" alias cu_vec_add;
```

## 2.3 Whole-Library Translation & Alias Scoping (get .)
- The `get .` operator imports and translates all exported symbols of the foreign module simultaneously under a single namespace alias:

```vetra
# Translate all symbols from Python's scipy.signal module
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import scipy.signal";
    $translate: true;
} get . alias py_signal;

# Accessing internal translated functions via dot notation
filtered_signal = py_signal.medfilt(raw_data, kernel_size <- 5);
```

## 2.4 Path & Dynamic Library Resolution Rules
- The runtime searches for foreign packages and headers in the following order:
  1. `$env:$path` explicitly declared directory path.
  2. System environment variables (`PYTHONPATH`, `LD_LIBRARY_PATH`, `PATH`, `LIBRARY_PATH`).
  3. System package managers (Active Python virtual environment, Conda, Cargo target directories, System library paths `/usr/lib`, `C:\Program Files`).

## 2.5 Property Reference (engine view)

The authoritative table is the conventions' Section 3.5; this table adds the engine-side behaviour and the language applicability that the conventions leave open.

| Property | Languages | Values (default) | Engine behaviour |
| :--- | :--- | :--- | :--- |
| `$lang` | python, c, cpp, rust, julia, wasm, zig | string | selects front end + runtime; `"zig"` goes through the C ABI (conventions) |
| `$run` | all but wasm (wasm: module file) | string | bootstrap statement(s) evaluated/compiled once per cache key |
| `$translate` | all | `true` (default for foreign imports) / `false` | `false` = opaque native library + explicit `$extern` |
| `$mode` | all | `native_transpile`, `jit_compile`, `ffi_direct`, `vm_bridge` (`jit_compile`) | Section 3; invalid combos are `ERR_MOD_004` (e.g. `ffi_direct` for Python, `vm_bridge` for C) |
| `$cache` | all | `true` | persistent cache (Section 1.3) |
| `$opt` | c, cpp, rust, julia, wasm (+ zig) | `0`..`3`, `fast` (`2`) | passed to the foreign optimizer (`-O<n>`, `opt-level`, Cranelift/wasmtime opt level); `fast` = `-O3 -ffast-math`-class (C/C++), **forbidden for `$const_time` callers** |
| `$abi` | c, cpp, rust | `cdecl`, `stdcall`, `sysv64`, `win64`, `aapcs64` (target default) | calling convention of generated stubs; Section 4.6 |
| `$gil` | python | `hold`, `scoped_release`, `disable` (`scoped_release`) | Section 6 |
| `$flags` | c, cpp, rust (+ zig, julia `--sysimage`) | list of strings | extra foreign flags, in the cache key |
| `$edition` | rust | `"2021"`, `"2024"` | bridge-crate edition |
| `$checksum` | `$url` source | `"sha256:<64 hex>"` (required) | archive integrity |
| `$profile` | all | `true`/`false` (`false`) | emit translation + ABI-hop latency telemetry (Section 10.3) |
| `$link` / `$include_dirs` | c, cpp, rust | list | sugar for `$flags` (`-l`, `-I`) |

> **PENDING CONVENTION (R2-B4-11)**: the following keys appear in this document and in examples but are not defined by the conventions: `$profile` (telemetry), `$isolate` (`process`/`wasm`, Section 10.7), `$link`/`$include_dirs` (sugar). Python-only `$gil: isolate` (sub-interpreter per handle) is mapped to `$isolate: subinterp` pending the owner's decision. See `gaps/B4.md`.

---

# 3. TRANSLATION MODES & COMPILATION BACKENDS

The Translational Engine provides 4 execution and compilation modes configured via `$mode`:

## 3.1 Mode A: native_transpile (Source-to-Source Transpilation, Declaration at a Time)
- **Mechanism**: The engine reads the foreign source one declaration at a time, performs type-inference and semantic validation on that declaration's working data, and directly synthesizes native `$fn`, `$struct`, and `$cls` code, compiled together with the importing module into VIR and then VBF function records (cross-language inlining, constant propagation and vectorization apply).
- **Ideal For**: Pure algorithmic functions, math kernels, and data structures in Python, C, Zig, or Julia numerics.
- **Advantage**: Zero foreign runtime dependency after translation. The generated code runs natively on the native virtual machine / compiler.
- **Limits (normative)**: the subset translated must be *statically typeable*. Python: annotated functions (PEP 484/526) and locals whose types are inferable (numeric loops, list/dict/tuple of known element types); `eval`/`exec`, metaclasses, `__getattr__`/`__setattr__` hooks, monkeypatching, dynamic imports, `*args/**kwargs` forwarding of unknown arity and operator overloading on unknown types are **not translatable** -> compile error `ERR_TRN_UNREPRESENTABLE` naming the construct and the foreign span, with the hint "use `$mode: vm_bridge`". C: all of C23 except `setjmp/longjmp`, `va_arg` over unknown types, inline asm (the engine maps GNU inline-asm only for the target ISA under `$unsafe`), and VLAs in struct members. There is **never** a silent fallback to a different mode (a silent mode change would change performance, isolation and numerics).
- **Numerics**: Python `int` -> `int64` with overflow check (promotion to `int1k` only where annotated `int` is proven to exceed 64 bits is *not* done implicitly; overflow is `Err`/`$panic` per profile); Python `/` is true division (`float64`), `//` floor division, `%` sign-follows-divisor - lowered to Vetra's `/`, `//`, `%` forms; C integer promotions and UB (signed overflow) are made explicit (wrapping under `-fwrapv` semantics in `$release`, trapping in `$dev`) so the translated code is deterministic.

```vetra
# Python source directly transpiled into native instructions
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "def fast_poly(x): return 3*(x**2) + 2*x + 1";
    $translate: true;
    $mode: native_transpile;
} get "fast_poly" alias poly_eval;

# Executed as a native Vetra function with zero CPython overhead
float64 y = poly_eval(5.0);
```

## 3.2 Mode B: jit_compile (foreign compiler on first use, trampoline binding)
- **Mechanism**: Foreign source code (C, C++, Rust, Zig, CUDA, Fortran) is compiled on first use by the foreign toolchain (clang, rustc, zig cc, nvcc) into a relocatable object / shared object plus LLVM bitcode (`bridge.bc`) where applicable, then linked into `bridge.so` and bound through a trampoline that is patched with the real address after warm-up. When `bridge.bc` exists and `$opt >= 2`, the **bitcode lifter** may import small leaf functions into VIR for inlining across the boundary; otherwise the boundary is a real call (stub + callee).
- **Ideal For**: High-performance compute kernels, AVX-512/NEON vectorized code, and custom CUDA kernels.
- **Advantage**: Peak hardware execution efficiency matching hand-tuned C/Assembly.
- **Note**: Vetra's own backend is LLVM-free; LLVM appears only as a *foreign* front end/optimizer and as the exchange format `bridge.bc`.

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "
        void fast_scale(float* data, int n, float scale) {
            #pragma omp simd
            for (int i = 0; i < n; i++) data[i] *= scale;
        }
    ";
    $translate: true;
    $mode: jit_compile;
    $opt: 3;
} get "fast_scale" alias c_scale;
```

## 3.3 Mode C: ffi_direct (Direct C-ABI Dynamic Library Linking)
- **Mechanism**: Loads precompiled shared libraries (`.so`, `.dll`, `.dylib`) directly into memory via dynamic symbol resolution (`dlopen`/`dlsym` or `LoadLibrary`/`GetProcAddress`; macOS `dlopen` with `RTLD_LOCAL|RTLD_NOW`; symbol versions respected on glibc). Signatures come from checked headers (`$run: "#include <zlib.h>"`) or an explicit `$extern`.
- **Ideal For**: Standard system libraries, proprietary precompiled binaries, vendor SDKs.
- **Advantage**: Instantaneous import with zero compilation overhead.
- **Requirements**: C ABI (`extern "C"` for C++/Rust; C++ name mangling is not understood by `ffi_direct`: Itanium/MSVC mangled names need an explicit `$extern` signature); library search order: `$env:$path` -> `LD_LIBRARY_PATH`/`DYLD_LIBRARY_PATH`/`PATH` -> system directories (Section 2.4); `RTLD_DEEPBIND` is *not* used (it breaks `libstdc++` singletons).

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "#include <zlib.h>";
    $translate: true;
    $mode: ffi_direct;
    $link: ["-lz"];
} <- "libz" get "crc32" alias zlib_crc32;
```

## 3.4 Mode D: vm_bridge (Embedded Runtimes: CPython, V8, LuaJIT, Julia, wasmtime)
- **Mechanism**: Embeds the external language runtime directly inside the process (e.g. `libpython3.so`, Node/V8 or QuickJS, LuaJIT, `libjulia`, wasmtime). Objects remain managed by the foreign runtime's garbage collector; Vetra holds *handles* (reference-counted for CPython, persistent handles for V8, `GC.@preserve` roots for Julia) whose finalizers run when the Vetra wrapper is dropped.
- **Ideal For**: Complex dynamic libraries (PyTorch with autograd, HuggingFace Transformers, Pandas dataframes) requiring full foreign runtime capabilities.
- **Runtime lifecycle**: one interpreter per process per `(runtime, version, $flags)` key, created lazily on first call (ASYNC), finalised at exit after all handles dropped (`Py_FinalizeEx`); sub-interpreters only under `$isolate: subinterp` (Section 6). A second import with a different runtime version of the same language is `ERR_TRN_RUNTIME_VERSION`.

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import transformers; model = transformers.AutoModel.from_pretrained('bert-base-uncased')";
    $translate: true;
    $mode: vm_bridge;
} get "model" alias bert_model;
```

## 3.5 Per-Language Backend Matrix

| `$lang` | Front end / compiler | Modes | Foreign runtime needed at run time | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `"c"` | clang (LibTooling) or the system `cc`; C23 | `native_transpile`, `jit_compile`, `ffi_direct` | none | headers parsed, not executed; `#include` resolved against `-I` flags |
| `"cpp"` | clang++ (C++20/23), Itanium or MSVC ABI | `jit_compile`, `ffi_direct` | `libc++`/`libstdc++` of the foreign build | templates instantiated by the foreign compiler for requested specialisations only; exceptions never cross (Section 7.2) |
| `"rust"` | `rustc` (edition 2021/2024) + cargo for crates | `native_transpile` (restricted), `jit_compile`, `ffi_direct` (`extern "C"`) | none | crates bridged via `extern "C"` shim crate + `cbindgen`-class header generation; panics `abort` at the boundary |
| `"zig"` | `zig cc` / `zig build-lib` through the C ABI | `native_transpile`, `jit_compile` | none | comptime evaluated by Zig |
| `"python"` | CPython 3.12+ (`ast`, `inspect`, C-API) | `native_transpile` (typed subset), `vm_bridge` | `libpython` (or free-threaded build for `$gil: disable`) | dunders lowered (Section 4.3) |
| `"julia"` | `libjulia` | `vm_bridge`, `jit_compile` | `libjulia` | numerics bridge |
| `"wasm"` | wasmtime/Cranelift AOT, component model | `vm_bridge` | wasmtime | capability-based sandbox |

Backends beyond this list that older text of this document describes (Go, CUDA, Triton, inline assembly, JS/TS, R, SQL) are specified as **proposed extensions** in Section 14 (`R2-B4-09`); they are not part of the conventions' `$lang` registry.

> **Note (parts 21-30, add-only)**: the base version now supports 18 languages (Part 26): Go, JavaScript, TypeScript, R, HTML, CSS, C#, Java, Ruby, Perl and Fortran join the seven rows above; Part 26.0 holds the full language/provider/mode matrix, which **supersedes this table additively** for fused units (for example `wasm` also has `native_transpile`, Java and C# have `vm_bridge` through `java_vm` and `dotnet_sdk`). Presence of the front end is mandatory (Part 24).

## 3.6 Mode-Selection Guide

| Situation | Choose | Why |
| :--- | :--- | :--- |
| 5-line numeric helper from a Python/C notebook | `native_transpile` | inlines into the caller, no foreign runtime |
| A C/C++/Rust library you compile yourself, hot loop | `jit_compile` (`$opt: 3`) | foreign optimizer, real machine code, cached |
| System library already on disk (`libz`, `libsqlite3`, `libcurl`) | `ffi_direct` | zero compile cost, C ABI |
| A Python package with native extensions (PyTorch, NumPy, pandas) | `vm_bridge` | needs the real interpreter and its extension modules |
| Untrusted code | `vm_bridge` WASM or `$isolate: process` | only these are isolation boundaries |
| Latency-critical call every few ns | `native_transpile` or `jit_compile` + `@nonblocking` | avoids the foreign-call ring (`ASYNC` parks the caller) |
| Needs GIL-free parallelism over many Python workers | `$gil: scoped_release` with C-level work, or `$gil: disable` on a 3.13t build | Section 6 |

---

# 4. CROSS-LANGUAGE TYPE MARSHALING & CONVERSION MATRIX

## 4.1 Scalar Numeric & Boolean Type Mapping
The Translational Engine enforces strict, deterministic bi-directional type conversions (the Vetra side column follows the conventions' marshaling table, [`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3.6):

| Foreign Language Type | Vetra Equivalent | Conversion Cost |
| :--- | :--- | :--- |
| C `int8_t`, `int16_t`, `int32_t`, `int64_t` | `int8`, `int16`, `int32`, `int64` | **Zero** (Direct Register Pass) |
| C `uint8_t`, `uint16_t`, `uint32_t`, `uint64_t` | `uint8`, `uint16`, `uint32`, `uint64` | **Zero** (Direct Register Pass) |
| C `char` (signedness is platform-defined: signed on x86-64 Linux, unsigned on AArch64 Linux) | `int8` or `uint8` per target; a `char`-as-text parameter maps to `c"..."`/`str` | **Zero** (signedness fixed at translation time per target; mismatch is `ERR_TRN_ABI_LAYOUT_MISMATCH`) |
| C `int` / `long` / `long long` / `size_t` / `ptrdiff_t` / `intptr_t` | `int32` / `int64` on LP64 (`int32` on LLP64 Windows) / `int64` / `usize` / `isize` / `isize` | **Zero** (width resolved from the *foreign* ABI of the target triple, never assumed) |
| C `float`, `double`, `long double` | `float32`, `float64`, `float80` on x86-64 SysV (x87) / `float128` on AArch64 and Windows-ARM64 (IEEE quad) / `float64` on Win64 MSVC | **Zero** (IEEE 754 Floating-Point Register; x87 80-bit goes through the x87 stack in the stub) |
| C `_Float16` / `__bf16` / `_Float128` | `float16` / `bfloat16` / `float128` | **Zero** where the ISA has native support, else stub conversion |
| C `_Complex float/double` | `cmplx-float32` / `cmplx-float64` | **Zero** (two registers or `xmm` pair per ABI) |
| C `_BitInt(N)` | `intN` / `uintN` | **Zero** up to 128, multi-limb above |
| Python `int` | `int64` (or `int1k` for arbitrary precision; overflow beyond the declared width is `Err`) | Micro-cost (Unboxing from `PyLongObject`) |
| Python `float` | `float64` | Micro-cost (Unboxing from `PyFloatObject`) |
| Python `complex` | `cmplx-float64` | Micro-cost |
| Python `bool` / C `bool` / Rust `bool` | `bool` | **Zero** (Bit-exact match; foreign values other than `0/1` are rejected, not normalised silently, in checked mode) |
| Python `bytes` / `bytearray` / `memoryview` | `Slice[uint8]` / `$buf[uint8]` | **Zero** via PEP 3118 buffer (Section 5.3) |
| Rust `i8` .. `i128`, `u8` .. `u128`, `isize`, `usize` | `int8` .. `int128`, `uint8` .. `uint128`, `isize`, `usize` | **Zero** (`i128` alignment is 16 on x86-64 since Rust 1.77/LLVM 18; the engine reads the layout from `layout.vlay`, not from a table) |
| Rust `f32`, `f64`, `f16` (nightly) | `float32`, `float64`, `float16` | **Zero** (Direct Register Pass) |
| Java-style `jint` etc. (via JNI-style C ABI shims) | `int32` | **Zero** (no JVM bridge is provided; see Section 18 "Not provided") |
| Julia `Int8..UInt64`, `Float32/64`, `Bool` | same names | **Zero** (isbits) |
| WASM `i32`/`i64`/`f32`/`f64`/`v128` | `int32`/`int64`/`float32`/`float64`/`$vec[uint8, 16]` | **Zero** |

## 4.2 Strings, Characters & Encodings
- C `const char*`, `char*`: Converted to native `str` via null-terminated pointer wrapping (`c"..."`/`&CStr` for NUL-terminated borrowed views, validated as UTF-8 only when converted to `str`; invalid sequences are `Err`, never silently replaced) or copied into safe native memory.
- Python `str` / Rust `&str` / `String`: Zero-copy view into underlying UTF-8 byte buffers where the layout is UTF-8 (Rust; CPython only for ASCII/compact strings through `PyUnicode_AsUTF8AndSize`, which caches a UTF-8 copy in the object - one-time cost, then borrowed).
- C `wchar_t` (16-bit on Windows, 32-bit on Linux/macOS) / `char16_t` / `char32_t`: Mapped to native `char16` / `char32`; `wchar_t` width is taken from the target ABI.
- **Embedded NULs**: Vetra `str` may contain `\0`; passing it to a `const char*` parameter is `Err(ERR_TRN_UNREPRESENTABLE)` unless the parameter is declared `(ptr, len)`.
- **Lifetime**: a borrowed `str` view is valid only for the duration of the foreign call (or the foreign object's lifetime for returned views, tracked by a borrow token, imports doc Section 3.6 rule 4); retaining the pointer past the call is rejected by the borrow checker.

## 4.3 Composite Structs, Classes & Memory Layouts
- C `struct`: Mapped to native `$struct` carrying `@repr(C)`. The translational engine matches exact field byte offsets, padding, and packing attributes (including `#pragma pack(n)`, `__attribute__((packed))`, `_Alignas`); **layout is read from the foreign compiler's own record layout** (clang `-fdump-record-layouts` / `ASTRecordLayout`), never recomputed, and cross-checked against Vetra's `@repr(C)` computation: mismatch -> `ERR_TRN_ABI_LAYOUT_MISMATCH`.
- C bit-fields: allocation-unit and ordering are implementation-defined; the engine reads them from the foreign layout and exposes accessor `$fn`s (`get_flags_mode()`, `set_flags_mode(v)`) rather than Vetra fields, unless `@repr(C, bitfields)` is requested for an identical target ABI.
- C++ `class` / Python `class`: Mapped to native `$cls` with member methods translated to native `$mtd` functions. Foreign legacy dunder hooks (`__init__`, `__del__`, `__repr__`, `__str__`, `__call__`, `__len__`) automatically lower to native **`$`** hooks (`$init`, `$drop`, `$repr`, `$str`, `$call`, `$len`), while Python `__private` name-mangled members lower to anti-dunder Vetra class forms (`$_private` / `private_$` / `$_private_$`)—never emitting `__xxx__` inside translated `$cls` or `$fn` bodies (see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md#44-member-visibility-matrix--object-lifecycle)). The full dunder map:

| Python dunder | Vetra hook | Note |
| :--- | :--- | :--- |
| `__init__` / `__new__` | `$init` / `$static $mtd "new"` | `__new__` returning a different type is untranslatable |
| `__del__` | `$drop` | runs deterministically at scope end (not at GC time) |
| `__repr__` / `__str__` | `$repr` / `$str` | |
| `__eq__` / `__lt__` ... | `$eq` / `$cmp` (via `PartialEq`/`PartialOrd`) | rich comparison |
| `__hash__` | `$hash` | with `__eq__` consistency check |
| `__len__` / `__getitem__` / `__setitem__` / `__contains__` / `__iter__` / `__next__` | `$len` / index operators / `$contains` / `$iter` / `$next` | |
| `__call__` | `$call` | |
| `__enter__` / `__exit__` | `$enter` / `$exit` of `$with` | |
| `__getattr__` / `__setattr__` / `__getattribute__` | **not translatable** (dynamic attributes) | `vm_bridge` |
| `__add__` / `__radd__` / `__iadd__` ... | `$add` / reflected `$add` with swapped receivers / `+=` | |

```vetra
# Foreign C Struct:
# struct SensorPacket { uint32_t id; float temperature; double timestamp; };

# Translates automatically to native struct:
@repr(C)
$struct: $name <- "SensorPacket"{
    uint32 id;
    float32 temperature;
    float64 timestamp;
}
```

## 4.4 Enums, Unions, Function Pointers, Callbacks, Variadics, Opaque Types

| Foreign construct | Vetra mapping | Rules |
| :--- | :--- | :--- |
| C `enum` (unscoped) | `$enum: E : <underlying>` with values preserved; unknown incoming values are *not* UB: conversion from integer is `Result` (checked) | underlying type from the foreign ABI (`int`-sized unless `-fshort-enums`) |
| C++ `enum class` / Rust fieldless `enum #[repr(u8)]` | `$enum` with the same underlying type | |
| Rust `enum` with payload (`#[repr(C, u8)]`) | tagged `$enum` payload variants, layout from `layout.vlay` | niche-optimised layouts (`Option<&T>`) are mapped by the documented niche rule or rejected |
| C `union` | `@repr(C) $union` (requires `$unsafe` reads) | reading a different member than last written is `$unsafe` |
| C function pointer `R (*)(A...)` | `$fn(A...) -> R` value type (non-capturing); capturing Vetra closures passed to C use an explicit `(fn, void* ctx)` pair: `Callback[R, A...]` with `ctx` owned by the Vetra wrapper | callbacks into Vetra from foreign threads must be attached (conventions rule 3); a callback that unwinds a Vetra panic across C frames aborts (never UB) |
| C `void*` context | `$ptr[$void]` (opaque) / `$own Box[T]` when ownership transfers | |
| Variadic `printf`-style | `$extern` variadic ABI (`al` = vector register count on SysV x86-64; Apple arm64 passes variadics on stack, imports Section "Variadic C calls") | each variadic argument must have an explicit static type; no `va_list` forwarding |
| Opaque incomplete types (`typedef struct Foo Foo;`) | `$opaque: Foo` handle type; only used behind pointers; `$drop` bound to the library's destroy function if declared via `@finalizer("foo_free")` | |
| C `restrict`, `const`, `volatile` | `&mut`-exclusive hint (checked at the boundary where possible), `&`, `$volatile` | |
| Rust `Box<T>`, `Arc<T>`, `Vec<T>`, `String` | opaque owned handles by default (ABI of std types is unstable); `extern "C"`-exposed `(ptr, len, cap)` triples convert to `$own Buffer[T]` | std ABI is never relied upon |
| Rust trait objects / generics | not representable across the boundary; monomorphic `extern "C"` wrappers are generated for requested instantiations | |
| Python `callable` | `PyObject*` handle with call stub; calling takes the GIL | |
| Python generators / async functions | `$iter[T]` pull handle / `$handle[T]` via the asyncio bridge (loop owned by the bridge) | |

## 4.5 Ownership & Lifetime Rules at the Boundary (normative)
1. **Into foreign code** values are *borrowed* for the call unless the descriptor declares an ownership transfer (`$move` in the argument list of the stub). A borrowed `$mut_ref` is exclusive for the duration; two concurrent calls cannot hold the same `$mut_ref` (`ERR_TRN_BORROW_VIOLATION`, the old `E0382`-style aliasing check).
2. **Out of foreign code**: returned owned memory is adopted into a `$vmem` allocation (default `$tier2_dram`) when the foreign allocator is known (malloc family -> freed with the matching `free`), otherwise wrapped as an opaque foreign handle with its registered finalizer.
3. **Pinned pages**: any `$vmem` region lent to foreign code that may retain a pointer (async GPU DMA, DLPack consumers) is pinned with `PinGuard[T]` for exactly the borrow's lifetime; the pin is lifted when the consumer's `deleter` fires.
4. **Reference counting**: CPython objects are held with `Py_INCREF` while a Vetra handle exists; handles dropped on a thread without the GIL are queued to a per-bridge release list drained under the GIL (no GIL acquisition in `$drop`, avoiding lock-order inversion).
5. **Panics/exceptions never cross as unwinds** (Section 7).

## 4.6 Aggregate Classification (what the stub generator must reproduce)

| ABI | Struct passing rule (simplified) | Return rule |
| :--- | :--- | :--- |
| System V AMD64 | aggregates `<= 16 B` are classified per eightbyte (`INTEGER`, `SSE`, `X87`, `MEMORY`) and passed in `rdi/rsi/rdx/rcx/r8/r9` and `xmm0-7`; if any eightbyte is `MEMORY` (or size `> 16 B` without `__m256`), copied to the stack | `rax:rdx`, `xmm0:xmm1`, `st0` for `long double`; `MEMORY` -> hidden pointer in `rdi` returned in `rax` |
| Win64 | aggregates of size 1, 2, 4, 8 B passed by value in the integer register; any other size passed **by hidden reference** to a caller-made copy; floats in `xmm0-3` position-shared with integers; 32 B shadow space | `rax` for `<= 8 B` integer-like, `xmm0` for float/double, hidden pointer in `rcx` otherwise |
| AAPCS64 | Homogeneous Floating-point Aggregates (up to 4 members of the same FP type) in `v0-v7`; aggregates `<= 16 B` in `x0-x7` pairs; larger copied and passed by reference in a general register | `x0/x1`, `v0-v3` for HFA/HVA, `x8` indirect result |
| Apple arm64 | AAPCS64 with differences: variadic args on stack, `x18` reserved, 16-bit/8-bit arguments *not* widened by the callee contract (caller extends) | as AAPCS64 |

The generated stub preserves callee-saved registers per ABI, aligns the stack to 16 B at the call, and (Win64) reserves the 32 B shadow space. The stub generator is differential-tested against the foreign compiler's own output for every aggregate shape in a generated corpus (Section 18.6).

---

# 5. ZERO-COPY MEMORY & TENSOR INTEROPERABILITY

## 5.1 DLPack Protocol & Unified Memory Sharing
- The Translational Engine implements the open standard **DLPack** protocol: the legacy `DLManagedTensor` (`dl_tensor`, `manager_ctx`, `deleter`) and the versioned `DLManagedTensorVersioned` (DLPack `>= 1.0`: adds `DLPackVersion version`, `uint64 flags` with `DLPACK_FLAG_BITMASK_READ_ONLY = 1` and `DLPACK_FLAG_BITMASK_IS_COPIED = 2`). Producer/consumer negotiation follows the Python array API: `__dlpack__(stream, max_version, dl_device, copy)` and `__dlpack_device__()`; capsules are named `"dltensor"` / `"dltensor_versioned"` and renamed `"used_dltensor"` / `"used_dltensor_versioned"` after consumption.
- Tensors passed between PyTorch, TensorFlow, CuPy, JAX, and native `Arr[dtype:shape]` or `$buf` containers share the **exact same memory buffer** with zero memory copying.
- `DLTensor` field mapping:

| `DLTensor` field | Vetra | Notes |
| :--- | :--- | :--- |
| `data` + `byte_offset` | `$vmem` pointer + offset | pointer carries its tier in the high bits of the 256-bit pointer (compact modes: tier in the PTE); aligned `>= 256 B` for CUDA per spec recommendation |
| `device` (`DLDevice{device_type, device_id}`) | `$vmem` tier + device ordinal | `kDLCPU(1)` -> `$tier2_dram`; `kDLCUDA(2)` / `kDLROCM(10)` -> `$tier1_vram`; `kDLCUDAHost(3)` / pinned -> `$tier2_dram` pinned; `kDLCUDAManaged(13)` -> managed mapping (resident tier tracked by the driver, migrations are ASYNC); `kDLOneAPI(14)`, `kDLVulkan(7)`, `kDLMetal(8)`, `kDLWebGPU(15)`, `kDLOpenCL(4)` -> `$tier1_vram` of that device where a driver exists, else `ERR_TRN_DLPACK_MISMATCH` |
| `ndim`, `shape[]` (int64) | `Arr[...]` dims | rank limit `32` in Vetra (DLPack allows more -> `ERR_TRN_DLPACK_MISMATCH`) |
| `strides[]` (in **elements**, not bytes; may be `NULL` = compact row-major) | Vetra strides (elements) | negative/zero strides: negative rejected unless the Vetra view type is `StridedView`; zero strides (broadcast) become read-only views |
| `dtype` (`code`, `bits`, `lanes`) | Vetra scalar type | `kDLInt(0)`, `kDLUInt(1)`, `kDLFloat(2)`, `kDLOpaqueHandle(3)`, `kDLBfloat(4)`, `kDLComplex(5)`, `kDLBool(6)`; `lanes > 1` -> SIMD vector type; unsupported (e.g. fp8 code) -> `ERR_TRN_DLPACK_MISMATCH` |
| `deleter` / `manager_ctx` | `PinGuard` release | called exactly once when the last borrower drops; Vetra never frees memory it does not own |
| read-only flag | `$ref` vs `$mut_ref` | a read-only tensor cannot be borrowed `$mut_ref` |

- **Stream semantics**: for CUDA/ROCm tensors the producer gives the consumer a stream (`stream` argument of `__dlpack__`: `1` legacy default stream, `2` per-thread default, `>2` an explicit `cudaStream_t`, `-1` no sync). Vetra's contract: the consumer must wait on the producer's stream *asynchronously* (a stream-event dependency inserted into the `$tc` accelerator queue, never a host-blocking `cudaStreamSynchronize` - that would be `E9006` `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION`).

```vetra
# Ingestion of PyTorch GPU tensor into native pipeline
at $env:$path = {$lang: "python"; $run: "import torch"; $translate: true} get "torch.randn" alias py_randn;

# Allocates tensor directly in GPU VRAM
torch_tensor = py_randn([1024, 1024], device <- "cuda");

# Native array wraps foreign tensor memory directly via DLPack (Zero-Copy)
Arr[float32:1024, 1024] native_view <-=> torch_tensor;

# Modifying elements in native array modifies underlying PyTorch GPU tensor
native_view[0, 0] = 99.5;
```

## 5.2 NumPy ndarray & Apache Arrow Columnar Interop
- Contiguous C-order (`C_CONTIGUOUS`) and Fortran-order (`F_CONTIGUOUS`) NumPy arrays map directly to native multi-dimensional arrays (`Arr[dtype:dim1, dim2]`) through the buffer protocol (below) or `__array_interface__` / `__array_struct__`; byte-order `>`-prefixed dtypes (big-endian) are rejected for zero-copy (a swap-copy is made only if the user requests `convert`).
- Strided memory access patterns are retained through native array strides (NumPy strides are in **bytes**; DLPack's in **elements** - the engine converts and checks divisibility).
- Structured/record dtypes map to `@repr(C)` `$struct` when the NumPy `itemsize`/offsets match natural alignment (`align=True`), else `ERR_TRN_ABI_LAYOUT_MISMATCH`.
- Apache Arrow: the **Arrow C Data Interface** (`ArrowSchema`, `ArrowArray` with a `release` callback) and **C Stream Interface** (`ArrowArrayStream`) are implemented for zero-copy exchange with pyarrow/Polars/DuckDB; validity bitmaps, offsets and data buffers are exposed as `$buf` views (64-byte alignment recommended; unaligned buffers copy). RecordBatches are accessible directly via native `$buf` and `$table` structures; dictionary, run-end and view types follow the Arrow spec; `release` is called when the Vetra view drops.

## 5.3 Python Buffer Protocol (PEP 3118) & Memoryviews
`Py_buffer` (`buf`, `len`, `itemsize`, `format`, `ndim`, `shape`, `strides`, `suboffsets`) is the universal zero-copy path for `bytes`, `bytearray`, `array.array`, `mmap`, and NumPy. `PyBUF_FORMAT|PyBUF_STRIDES` negotiation is used; `suboffsets` (PIL-style indirect arrays) are rejected. A view holds a buffer export that **locks resizing** of the exporter (`bytearray` cannot be resized while exported); the lock is released when the Vetra view drops.

## 5.4 GPU VRAM Direct Pointer Sharing (CUDA / HIP / Level Zero Unified Memory)
- GPU memory pointers allocated via `cudaMalloc` or `cudaMallocManaged` are passed directly into native memory unit descriptors (`$mem: $vram`, tier `$tier1_vram`); CUDA IPC handles (`cudaIpcGetMemHandle`) allow cross-process sharing; `cuMemExportToShareableHandle` for VMM allocations.
- Hardware coherence operations (`cohere(...)`) synchronize dirty cache lines between host CPU and foreign GPU contexts without driver round-trips where the platform provides coherent access (NVLink-C2C Grace-Hopper, ATS/HMM, CXL.cache); on non-coherent PCIe systems `cohere` degrades to an explicit ASYNC copy + fence.
- **Context ownership**: foreign CUDA contexts are *retained* via the primary context (`cuDevicePrimaryCtxRetain`) not replaced; Vetra never calls `cudaDeviceReset`.

---

# 6. CONCURRENCY, THREADING & GIL MANAGEMENT

## 6.1 Python Global Interpreter Lock (`$gil: hold | scoped_release | disable`)
- When invoking Python modules inside high-scale, multi-core native pipelines (`$pl: $threading <- MIME` or `SIME`), the Python Global Interpreter Lock (GIL) poses a major serialization bottleneck.
- The translational engine provides explicit GIL control using the **conventions' values** ([`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3.5):
  - `$gil: scoped_release` (default): drops the GIL around pure-native sections (`Py_BEGIN_ALLOW_THREADS` / `PyEval_SaveThread`) and re-acquires on callbacks into Python (`PyGILState_Ensure`/`PyEval_RestoreThread`); C/C++/Rust JIT functions called *from* Python-hosted code run without the GIL.
  - `$gil: hold`: keeps the GIL for the whole call, for thread-unsafe Python operations; all such calls serialise on the single GIL-holder ring (`ASYNC`, other Vetra routines keep running).
  - `$gil: disable`: requires a free-threaded CPython build (3.13t+, PEP 703); no GIL at all - Vetra's borrow checker is the only protection for shared Python objects, so `disable` additionally requires `@thread_safe` bridge functions or per-object locks.
- **Deprecated aliases (earlier revisions of this document)**: `$gil: release` == `scoped_release`; `$gil: acquire` == `hold`; `$gil: isolate` (a sub-interpreter with its own GIL per execution handle, PEP 684, CPython 3.12+) has no conventions equivalent and is carried as the proposed `$isolate: subinterp` (**PENDING R2-B4-11**). The validator accepts the aliases with a deprecation warning `W_TRN_DEPRECATED_GIL_VALUE`.

| Concern | `hold` | `scoped_release` | `disable` (3.13t) | `$isolate: subinterp` (proposed) |
| :--- | :--- | :--- | :--- | :--- |
| Parallel Python bytecode | no | no (native sections only) | yes | yes, across sub-interpreters |
| Shared Python objects across handles | yes (serialised) | yes | yes (unsafe without locks) | **no** (objects not shareable; data crosses by copy/buffer) |
| Extension-module compatibility | all | all | only modules declaring free-threading support | only modules supporting multi-phase init + per-interpreter state |
| Per-call overhead | GIL ring hop | `~50-100 ns` (save/restore) | none | interpreter-local |

```vetra
# Multithreaded execution without GIL contention
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import numpy as np; def compute_fft(chunk): return np.fft.fft(chunk)";
    $translate: true;
    $mode: vm_bridge;
    $gil: scoped_release;            # NumPy's C core releases the GIL during the FFT; Python glue holds it briefly
} get "compute_fft" alias fast_fft;

# Executed across 8 parallel handles concurrently
$bulk: ($name <- "parallel_fft_cluster"; $model <- MIME){
    $pu: {$type: "cpu"; $cores: 8; $handles: ["h0", "h1", "h2", "h3", "h4", "h5", "h6", "h7"];};

    $handle: "h0" <- $async $fn:"worker"(data_chunk){
        res = fast_fft(data_chunk);  # ASYNC foreign call: GIL scope handled by the bridge, caller parks
        ack "h0";
    };
}
```

## 6.2 Foreign Threads, Callbacks & Reentrancy
- **Attach rule**: a foreign thread may call back into Vetra only after `bridge.attach_thread()` (creates a Vetra thread context bound to a `$tc` worker; detaching is automatic on thread exit). Callbacks from an unattached thread are `ERR_TRN_CALLBACK_THREAD`.
- **Reentrancy**: Vetra -> foreign -> Vetra -> foreign nesting is allowed to a bounded depth (`64`); the per-call GIL state is a stack so nested `scoped_release` regions restore correctly.
- **Deadlock avoidance**: while a Vetra routine holds a Python `$gil: hold` call, any other routine's call into Python parks on the GIL ring instead of blocking its OS worker; a call chain that would wait on itself (Vetra routine A holds the GIL and awaits routine B which calls Python) is detected by the wait-for graph and fails with `ERR_TRN_GIL_DEADLOCK_AVOIDED` rather than hanging.
- **Other runtimes**: V8/QuickJS isolates are single-threaded: one isolate = one affinity-pinned worker, calls enqueue to it; Julia tasks run under `libjulia`'s own scheduler (`JULIA_NUM_THREADS`), calls from foreign threads need `jl_adopt_thread`; Go (`cgo`) callbacks are not provided (no embedded Go runtime).

---

# 7. EXCEPTION PROPAGATION & ERROR MARSHALING

## 7.1 Errors Become Values (conventions rule)
Per [`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3.6 rule 2 and [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 7.8, errors arising inside foreign code are intercepted at the ABI boundary and returned as `Err(e)` of the bridge's error type. The earlier example that wrapped a foreign call in `try { ... } except ("LinAlgError") { ... } catch (err) { ... }` is replaced by `Result` handling; a foreign **exception type name** is preserved in the payload so it can be matched:

```vetra
$var: Result[Matrix, ForeignError] r <- foreign_matrix_inv(singular_matrix);
$match (r) {
    Ok(m) => m,
    Err(ForeignError::Python { type_name: "LinAlgError", .. }) => {
        log("foreign linear algebra singular matrix intercepted");
        fallback_pseudo_inverse(singular_matrix)
    },
    Err(ForeignError::Python { type_name: "ValueError", message, .. }) => { log(f"value error: {message}"); Matrix::zeros(1, 1) },
    Err(e) => $ret Err(e)
}
```

Equivalent short form with `?`: `$var: Matrix m <- foreign_matrix_inv(a)?;` (propagates `ForeignError` converted to the caller's error type through `From`).

## 7.2 Foreign Error Handling Specifics

| Foreign convention | Boundary rule | Vetra result |
| :--- | :--- | :--- |
| **Python** exceptions | `PyErr_Occurred()` after every call; `PyErr_Fetch`/`PyErr_NormalizeException`; capture type name, message (`str(exc)`), traceback (`traceback.format_exception`), `__cause__`/`__context__` chain; `PyErr_Clear` | `Err(ForeignError::Python{type_name, message, traceback, cause})`; `KeyboardInterrupt`/`SystemExit` are **not** swallowed: they map to Vetra cancellation / process exit |
| **C++** exceptions | `catch (...)` in the generated C++ shim; `std::exception::what()`, `typeid(e).name()` demangled; non-`std` exceptions captured as `unknown` | `Err(ForeignError::Cpp{type_name, what})`; an exception escaping a bridge function that was *not* wrapped (`ffi_direct` to a raw C++ symbol) is `std::terminate` - hence `ffi_direct` requires `extern "C" noexcept` |
| **Rust** `Result<T, E>` | `extern "C"` shim returns `(status, payload)`; `E` converted via `Display` into the message | `Err(ForeignError::Rust{message, code})` |
| **Rust** panics | `panic = "abort"` at the boundary, or `catch_unwind` in the shim | `Err(ForeignError::RustPanic{message})` when caught; otherwise process abort (never unwinding into Vetra frames) |
| **C** `errno` / negative returns | snapshot `errno` *immediately* after the call (before any other call) | `Err(Errc::from_errno(snapshot))` ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 7.8) |
| **C** `NULL` on failure | `Option[$own Box[T]]` or `Err` if `errno` meaningful | |
| **Java-style** JNI exceptions | `ExceptionCheck`/`ExceptionClear` after each call | only through C shims; no JVM bridge |
| **WASM** traps | trap kind (`unreachable`, OOB, stack overflow, fuel exhausted, epoch interruption) | `Err(ForeignError::WasmTrap{kind, backtrace})` |
| **Julia** exceptions | `jl_exception_occurred` + `jl_current_exception` | `Err(ForeignError::Julia{type_name, message})` |
| `longjmp` out of a callback | forbidden across Vetra frames | abort with `ERR-FFI-001` (error doc) |
| Hardware faults (`SIGSEGV`, `SIGBUS`, `SIGFPE`, `SIGILL`) | Section 7.4 | `Err(ForeignError::Crashed{signal, address, foreign_symbol})` **only** in isolated modes |

## 7.3 The `ForeignError` and `TranslateError` types
`ForeignError` is the *payload* of runtime errors raised **inside** foreign code (above); `TranslateError` (Section 16, `@error_band("E9880..E9899")`) is the engine's own diagnostic enum (translation-time and binding-time failures). `ForeignError` carries `@error_band` of the bridge's owner (provisional discriminants `E13400`-range external enums, registry Section 8.13) because its variants are classifications of foreign failures; `ERR_TRN_FOREIGN_EXCEPTION` is what a *propagated* foreign failure turns into when it must be reported through `TranslateError`.

## 7.4 Hardware Faults in Foreign Code (what is and is not guaranteed)
- **Guaranteed (all modes)**: a fault in *Vetra-owned* code never corrupts foreign state silently (borrow checker, ECC, `$vmem` checks).
- **Best-effort (in-process `jit_compile`/`ffi_direct`)**: the engine installs an alternate-stack signal handler (`sigaltstack`, `SA_ONSTACK|SA_SIGINFO`; Windows vectored exception handler + `__try`-free shims). On `SIGSEGV`/`SIGBUS` while a foreign frame is active it records `siginfo` (fault address, `si_code`), the foreign symbol (from `symbols.map`) and a backtrace, then **terminates the process with the structured report** (exit `139`/`SIGSEGV` is preserved: `128 + signo`) - it does not resume, because the foreign library's internal state (locks, allocator metadata) is unknowable. The earlier statement that execution "replays the failed call and resumes" is withdrawn for in-process code.
- **Contained (isolated modes)**: `$isolate: process` runs the foreign library in a child; a fault is a child death observed via `waitpid`/pipe EOF: the call completes `Err(ForeignError::Crashed{...})`, the child is restarted lazily, and *the call is not replayed* unless the bridge function is annotated `@idempotent` (**PENDING R2-B4-12**; replay of non-idempotent calls could double-apply side effects). WASM traps are contained by the VM.
- Hardware-trap integration with Vetra's interrupt model: a software interrupt `intr(0x0E)` (page fault) raised for Vetra-owned memory follows the interrupt engine; foreign faults are *not* converted into Vetra interrupts (the earlier text mapping `SIGSEGV` to `intr(0x0E)` conflated two different mechanisms).

---

# 8. LANGUAGE-SPECIFIC TRANSLATION WORKFLOWS & CONCRETE EXAMPLES

## 8.1 Python Workflow: PyTorch Neural Network & HuggingFace Transformer

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "
        import torch
        import torch.nn as nn

        # Functional neural network module
        weights = torch.randn(128, 10)
        def model(x):
            return torch.softmax(x @ weights, dim=-1)
    ";
    $translate: true;
    $mode: vm_bridge;
    $gil: scoped_release;
} get "model" alias neural_net;

# Running inference from native code; the call is ASYNC and returns a $handle
Arr[float32:128] input_vector <- [0.5, 0.2, ...];
predictions = await neural_net(input_vector);
```

## 8.2 C / C++ Workflow: High-Performance OpenBLAS Matrix Multiplication

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "
        #include <cblas.h>
        void matmul(const float* A, const float* B, float* C, int N) {
            cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans,
                        N, N, N, 1.0f, A, N, B, N, 0.0f, C, N);
        }
    ";
    $translate: true;
    $mode: jit_compile;
    $flags: ["-lopenblas"];
    $opt: 3;
} get "matmul" alias blas_sgemm;

Arr[float32:512, 512] mat_a;
Arr[float32:512, 512] mat_b;
Arr[float32:512, 512] mat_c;

await blas_sgemm(&mat_a, &mat_b, &mat_c, 512);       # ASYNC: ~0.27 GFLOP -> parked caller, not a held worker
```

## 8.3 Rust Workflow: Memory-Safe Cryptographic Hashing

```vetra
at $env:$path::$lang:$properties{
    $lang: "rust";
    $run: "
        use sha2::{Sha256, Digest};
        pub fn hash_payload(data: &[u8]) -> [u8; 32] {
            let mut hasher = Sha256::new();
            hasher.update(data);
            hasher.finalize().into()
        }
    ";
    $translate: true;
    $mode: jit_compile;
    $edition: "2024";
    $opt: 3;
} get "hash_payload" alias rust_sha256;

Arr[uint8:64] raw_bytes;
Arr[uint8:32] digest = await rust_sha256(raw_bytes);
```

> **Note**: hashing through a foreign crate is shown for interop illustration; production hashing uses `$std::crypto` (`$const_time` verified, hardware-dispatched; [`security-and-cryptography.md`](security-and-cryptography.md)). A foreign crate is outside the `$const_time` checker, so secrets must not be passed to it.

## 8.4 CUDA Workflow: Direct GPU Vector Addition Kernel

```vetra
at $env:$path::$lang:$properties{
    $lang: "cuda";
    $run: "
        extern \"C\" __global__ void saxpy(int n, float a, const float *x, float *y) {
            int i = blockIdx.x * blockDim.x + threadIdx.x;
            if (i < n) y[i] = a * x[i] + y[i];
        }
    ";
    $translate: true;
    $mode: jit_compile;
} get "saxpy" alias cu_saxpy;

# Direct GPU dispatch with grid and block dimensions (defined call syntax: named arguments)
$var: $handle[$void] k <- cu_saxpy.launch(grid <- 256, block <- 256, stream <- s0)(1024, 2.5, &gpu_x, &gpu_y);
await k;
```

> **PENDING CONVENTION (R2-B4-13)**: earlier text used a CUDA-style `cu_saxpy<<<grid: 256, block: 256>>>(...)` chevron launch. In Vetra `<<<` is the "exponentially lesser than" comparison operator ([`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) Section 3.2), so the chevron syntax is ambiguous and is dropped. The proposed form is the method-call `kernel.launch(grid <- ..., block <- ..., stream <- ...)(args)` using only defined named-argument calls; `"cuda"` itself is a proposed `$lang` (Section 14). See `gaps/B4.md`.

## 8.5 Julia, Zig and WebAssembly (short forms)

```vetra
# Zig through the C ABI (conventions: "zig" via C ABI)
at $env:$path::$lang:$properties{
    $lang: "zig";
    $run: "export fn popcount64(x: u64) u32 { return @popCount(x); }";
    $translate: true;
    $mode: jit_compile;
} get "popcount64" alias zig_popcnt;

# Sandboxed WASM (vm_bridge): capabilities granted explicitly, fuel-limited
at $env:$path::$lang:$properties{$lang: "wasm"; $run: "argon2.wasm"; $translate: true; $mode: vm_bridge}
  <- "argon2.wasm" get "argon2id_hash" alias wasm_argon2;
```

---

# 9. BIDIRECTIONAL EXPORTING (NATIVE MODULES TO EXTERNAL LANGUAGES)

- The Translational Engine supports bidirectional compilation: Vetra functions, structs, and pipelines can be exported for consumption by external languages. The export *surface* is declared with the ordinary `$export` block of the module (one authoritative block per library) plus `@abi("c")` on exported callables and `@repr(C)` on exported structs; the *artifact kind* is selected by the build, not by a second `$export` form. The earlier text's `$export: { $target: "c_shared_lib"; $output: ...; $symbols: [...] }` is retired because it overloaded `$export` with build-system keys and conflicted with the single-authoritative-block rule ([`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 5).

## 9.1 Compiling Native $fn & $struct to C-Shared Libraries (.so / .dll / .dylib)
```vetra
$export: {
    $fn: { filter_audio },
    $struct: { SensorDataStruct }
}

@abi("c")
$fn:"filter_audio"(Slice[float32] samples, uint32 taps) -> Result[uint32, DspError] { ... }
```
Build: `vetra build --emit=cdylib -o libnative_dsp.so` (CLI makefile Section 3.3.1: `cdylib` = shared object with C exports only; `so`/`dll`/`dylib` per platform; `staticlib` for `.a`). The generated C header (`native_dsp.h`) declares `@repr(C)` structs, `extern "C"` prototypes, error-code enum constants and an `*_free` function for every returned owned buffer. `Result[T, E]` crosses the C ABI as `struct { int32 status; T value; }` with `status = 0` for `Ok`, else the registry code of `E` (error doc Section 1.7, ABI of `Result`); panics are caught at the export boundary and returned as `status = <E9xxx-class code>` (never unwinding into C).

## 9.2 Generating Python C-Extension Wheels
```vetra
$export: {
    $fn: { matrix_multiply, fast_fourier_transform }
}
```
Build: `vetra build --emit=wheel -o dist/` produces `native_fast_math-<ver>-<python-tag>-<abi-tag>-<platform-tag>.whl` (the tag triple is computed from `$edition`-like build metadata: CPython tags `cp311-cp311-manylinux_2_28_x86_64`, free-threaded `cp313t`, stable-ABI `abi3` when only the limited API is used), the module `.so`, and `.pyi` type stubs generated from the Vetra signatures. NumPy arrays and buffers map zero-copy via the buffer protocol; the GIL is released around exported functions (`Py_BEGIN_ALLOW_THREADS`) when they are `@nonblocking`-free of Python-object access.

## 9.3 Other targets
| Target | Artifact | Mechanism |
| :--- | :--- | :--- |
| Rust crate | `Cargo.toml` + `src/lib.rs` with `extern "C"` bindings + safe wrapper | Section 15 |
| Go package | `cgo` package (`import "C"`) over the C header | Section 15 |
| Node.js | N-API addon (`.node`) via the C ABI + `napi_*` shim | proposed |
| WebAssembly | `.wasm` component + `.d.ts` bindings (WIT-derived) | `--target wasm32-wasip2` |
| Java | JNI is **not provided**; Panama FFM `Linker` against the C ABI header | Section 18 |

---

# 10. CLI & TOOLCHAIN INTEGRATION

## 10.1 Ahead-of-Time (AOT) Pre-compilation
- To eliminate any runtime first-import overhead in production environments (the flag is the build-system global `--translate-all`, [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.2):
```text
$ vetra build --translate-all -O3 ./src/main.vtra
```
The old spelling `vetra compile --translate-all --opt=3` is not a defined command; `vetrac compile` exists for the compiler-only driver and accepts `--translate-all` too.

## 10.2 Cache Inspection & Maintenance
- Cache management primitives (CLI Section 3.5):
```text
$ vetra cache --list-translate               # lists .cache/$translate/<hash>/ with size and age
$ vetra cache --clean-translate --dry-run    # prints what would be deleted
$ vetra cache --clean-translate --older-than=30d
```
- `vetra translate <input_file> --lang=<python|c|cpp|rust|go|cuda> [-o out.vtra] [--strict] [--report=<path>]` performs the *foreign -> pure Vetra* conversion of Section 15 without executing foreign code.

## 10.3 Runtime Translation Telemetry
- Diagnostic properties can be enabled inside `$properties` for performance profiling:
```vetra
$properties: {
    $lang: "python";
    $run: "import torch";
    $translate: true;
    $profile: true;                  # outputs translation and ABI hop latency to logs
}
```
- Reported counters per bridge function: calls, `ASYNC` ring wait (ns), marshaling cost (ns), foreign execution (ns), GIL wait (ns), bytes copied, zero-copy bytes shared. `vetra profile --translate` aggregates them.

## 10.4 Diagnostics
Translation diagnostics follow the common model ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 3.4): a primary Vetra span (the `at ... get ...` import), a *foreign span* note (file/line/column in the foreign source or header), the foreign compiler's own message, and a fix-it where mechanical (e.g. add `extern "C"`, change `$mode`). `--message-format=json|sarif` includes `foreign_span` and `toolchain` fields.

## 10.5 Reproducibility
`--deterministic` pins the cache key inputs (no timestamps/paths), orders symbol tables lexicographically, and forbids `$opt: fast` foreign flags; a bootstrap build (`$bootstrap` profile) refuses all `$translate: true` imports (`ERR_BOOT_001`-class: foreign toolchains are not part of the trusted seed, [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md)).

## 10.6 Sandbox & Capability Flags
Foreign toolchain invocation (compilers, `pip`, `cargo`) runs in the build sandbox: network off by default (`--offline`), environment filtered to the allow-list of the makefile doc (`CC`, `CXX`, `AR`, `LD`, `PKG_CONFIG_PATH`), writes only under `.cache/$translate/` and the temp dir.

## 10.7 Process isolation (`$isolate: process`, proposed)
The proposed `$isolate: process` property runs the foreign runtime in a supervised child process: arguments cross through a shared-memory `$chan_ring` (zero-copy for DLPack/Arrow buffers via `memfd` + `SCM_RIGHTS`), the child is started under `seccomp`/`landlock` with an allow-list derived from `$flags`, crashes become `Err(ForeignError::Crashed)`, and the supervisor restarts it with backoff. Cost: one ring hop per call (`~1-3 us`). This is the only in-process-ABI-compatible way to get fault containment for `ffi_direct`/`jit_compile` code. See gap `R2-B4-11`.

---

# 11. MULTI-LANGUAGE CONCURRENCY & PIPELINE TRANSLATION BRIDGE (GO, RUST, C++20, CUDA)

When `$translate: true` ingests existing concurrent systems code from **Go (`$lang: "go"`, proposed)**, **Rust (`$lang: "rust"`)**, **C++20 (`$lang: "cpp"`)**, or **CUDA (proposed)**, the Translational Engine lowers foreign task/channel constructs directly into native multi-scale routines, pipelined `$pl` stages, and `$tc`-governed `$worker_pool` primitives:

| Source Language Construct | Translated Native Target Construct | Lowering Optimization Notes |
| :--- | :--- | :--- |
| **Go `go fn()`** | `~> $routine:"fn"()` or `~> $micro_routine:"fn"()` | Automatically demoted to `$micro_routine` (`128-512 B`) if stack depth is statically bounded! |
| **Go `make(chan T, N)`** | `$chan[T, cap: N]` | Mapped to lock-free Vyukov ring in `$vmem`; zero-cap maps to synchronous rendezvous channel. |
| **Go `select { case ... }`** | `$select { case ... }` | Lowered to fair randomized poll + worker yield without OS thread blocking. |
| **Go `sync.WaitGroup`** | `RoutineWaitGroup` | Atomic counter + `$routine`/`$micro_routine` park list. |
| **Rust `tokio::spawn` / `rayon::par_iter`** | `$micro_routine` + `$par_for` + `$deque[work_steal]` | Preserves `Send`/`Sync` borrow proofs directly in native `$borrow_checker`. |
| **C++20 `co_await` / OpenMP `#pragma omp`** | `$micro_routine` + `@pipeline(mode = parallel)` | Transforms heap coroutines into arena-pinned `$tny-ptr` slabs; loops lower to `$worker_pool`. |
| **CUDA Threadblocks / Warps** | `$pico_routine` / `$warp_routine` (`SIME` `$pl`) | Preserves warp-mask predication (`@lane_predicated`) & shared memory latches. |
| **Go `defer`** | `$defer { ... }` | runs at scope exit in LIFO order, also on `$panic` unwind |
| **Go `sync.Mutex` / `RWMutex`** | `$std::concurrency::Guarded[T]` / `RwGuarded[T]` | routine-aware: `lock()` is ASYNC (parks the routine), never an OS block |
| **Go `context.Context`** | `CancelToken` + deadline | cooperative cancellation, timer-wheel deadline |
| **Java `ExecutorService` / `CompletableFuture`** (via source translation, no JVM bridge) | `$worker_pool` / `$handle[T]` | `thenApply` chains -> `await`/combinators |
| **Python `asyncio.gather` / `TaskGroup`** | `$handle` join set / structured spawn scope | exceptions aggregate into `ErrorGroup` |

### Go-to-Native Bulk Worker Translation Example (`$translate: true`):
```vetra
# Source Go Pattern: worker pool consuming jobs chan -> results chan
# Translated Native Output:
$chan[Job, cap: 4096] jobs_ch;
$chan[Result, cap: 4096] results_ch;

$worker_pool: "translated_go_workers" { $hyperthreads: 8; $threads: 8; }

$fn:"launch_translated_pool"(u32 num_workers) {
    $var: RoutineWaitGroup wg <- RoutineWaitGroup::new();
    $for ($var: u32 w in 0..num_workers) {
        wg.add(1);
        ~> $micro_routine:"worker_task"(jobs_ch, results_ch, &wg);
    }
    ~> $routine:"await_and_close"(&wg, results_ch);
}
```

---

# 12. FORMAL POLYGLOT TRANSLATION LIFECYCLE STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state inside **`polyglot_translation_engine_fsm`** MUST be declared as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_trans_idle {
    $id: 0;
    $name: "TRANS_IDLE";
    $source_lang: str;
}

$struct: $state_trans_cache_probing {
    $id: 1;
    $name: "TRANS_CACHE_PROBING";
    $sha256_key: str;
}

$struct: $state_trans_ast_introspecting {
    $id: 2;
    $name: "TRANS_AST_INTROSPECTING";
    $symbols_discovered: uint32;
}

$struct: $state_trans_llvm_jit_lowering {
    $id: 3;
    $name: "TRANS_LLVM_JIT_LOWERING";
    $opt_level: uint8;
}

$struct: $state_trans_dlpack_marshaling {
    $id: 4;
    $name: "TRANS_DLPACK_MARSHALING";
    $zero_copy_active: bool;
}

$struct: $state_trans_bound_ready {
    $id: 5;
    $name: "TRANS_BOUND_READY";
    $abi_trampoline_addr: uint64;
}

$struct: $state_trans_failed {
    $id: 6;
    $name: "TRANS_FAILED";
    $error_code: uint16;
}

$stmac: ($name <- "polyglot_translation_engine_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_trans_idle;

    $transition: ($from <- &$state_trans_idle, $to <- &$state_trans_cache_probing, $guard <- (translate_enabled == true)) {
        $current_state <- &$state_trans_cache_probing;
    }
    $transition: ($from <- &$state_trans_cache_probing, $to <- &$state_trans_bound_ready, $guard <- (cache_hit == true)) {
        $current_state <- &$state_trans_bound_ready;
    }
    $transition: ($from <- &$state_trans_cache_probing, $to <- &$state_trans_ast_introspecting, $guard <- (cache_miss == true)) {
        $current_state <- &$state_trans_ast_introspecting;
    }
    $transition: ($from <- &$state_trans_ast_introspecting, $to <- &$state_trans_llvm_jit_lowering, $guard <- (ast_valid == true)) {
        $current_state <- &$state_trans_llvm_jit_lowering;
    }
    $transition: ($from <- &$state_trans_llvm_jit_lowering, $to <- &$state_trans_dlpack_marshaling, $guard <- (bitcode_linked == true)) {
        $current_state <- &$state_trans_dlpack_marshaling;
    }
    $transition: ($from <- &$state_trans_dlpack_marshaling, $to <- &$state_trans_bound_ready, $guard <- (trampoline_sealed == true)) {
        $current_state <- &$state_trans_bound_ready;
    }
    $transition: ($from <- &$state_trans_ast_introspecting, $to <- &$state_trans_failed, $guard <- (ast_valid == false)) {
        $current_state <- &$state_trans_failed;
    }
    $transition: ($from <- &$state_trans_llvm_jit_lowering, $to <- &$state_trans_failed, $guard <- (foreign_compile_failed == true)) {
        $current_state <- &$state_trans_failed;
    }
}
```

The machine instance is per *import*; the table in Section 1.4 maps stages to states (`cache_probing` = stages 1-2, `ast_introspecting` = 3-5, `llvm_jit_lowering` = 6, `dlpack_marshaling` = 7, `bound_ready` = 8-9). Failure is absorbing for that import and surfaces as `Err(TranslateError)` at the `at ... get ...` site.

---

# 13. PYTHON `__future__`, `annotationlib`, `typing`, `collections` & COMPANION STDLIB LOWERING

When `$translate: true` ingests Python source modules using **`__future__`**, **`annotationlib`**, **`typing`**, **`types`**, **`collections`**, **`collections.abc`**, **`dataclasses`**, **`enum`**, **`functools`**, **`itertools`**, **`contextlib`**, **`abc`**, **`copy`**, **`weakref`**, or **`inspect`**, the Translational Engine lowers them deterministically to Vetra's native Python-parity standard libraries without emitting any forbidden `__xxx__` tokens in Vetra IR/source:

| Python Source Construct | Translated Vetra Target | Lowering Notes |
| :--- | :--- | :--- |
| `from __future__ import annotations` / `division` / etc. | `$std::future::enable_future_feature(...)` | Maps `__future__` flags cleanly to `$std::future` (`std-future-typing-annotations-library.md`); never emits `__future__` in Vetra code |
| `annotationlib` (`Format`, `get_annotations`, `ForwardRef`) | `$std::annotations::*` | Deferred `$annotate` thunks lower to `$AnnotationEvalFSM` in `$vmem.$tier2_dram` |
| `typing` (`TypeVar`, `ParamSpec`, `Protocol`, `TypedDict`, `TypeAliasType`, `type X[T] = ...`) | `$std::typing::*` & `$std::types::*` | Compile-time generic parameters + `@runtime_checkable` `$trait` dispatch |
| `collections` & `collections.abc` (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `deque`, ABCs) | `$std::collections::*` & `$std::collections::abc::*` | Backed by `$std::collections` SwissTable/Deque (`std-data-structures-library.md`) & `$vmem`; ABC dunders lower to `$trait` methods (`iter()`, `next()`, `len()`, `get_item()`) |
| `dataclasses`, `enum`, `functools`, `itertools`, `contextlib`, `abc`, `copy`, `weakref`, `inspect` | `$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, `$std::inspect` | `@dataclass` synthesizes `$init`/`$repr`/`$eq`/`post_init`; `with`/`async with` lowers to `$with` + `$ExitStackFSM`; `@lru_cache` uses `$vmem` O(1) LRU (`std-higher-order-functions-library.md`) |

---

# 14. PROPOSED: INLINE POLYGLOT CODE BLOCKS INSIDE `.vtra` FILES (`$lang_block` / `$inline_lang`)

> **PENDING CONVENTION (R2-B4-10 / R2-B4-09)**: `$lang_block` / `$inline_lang` and the extra `$lang` identifiers `"go"`, `"cuda"`, `"triton"`, `"asm"`, `"js"`/`"ts"`, `"r"`, `"sql"` are **not** defined in `docs/conventions/` (the conventions register `python`, `c`, `cpp`, `rust`, `julia`, `wasm` and `zig` through the C ABI, and declare foreign code exclusively through `at $env:$path::$lang:$properties{...}` descriptors). This section documents the proposed form so the owner can decide; nothing else in this document depends on it. Everything below that can be expressed with the descriptor syntax already is (Sections 2-8). See `gaps/B4.md`.

Vetra `.vtra` source files could support **first-class inline foreign language blocks** (`$lang_block` / `$inline_lang`), letting developers write, type-check, compile/JIT, and execute foreign code directly inside `.vtra` files without external glue files or string-escaped `$run` literals. Semantically a `$lang_block` is *sugar for an anonymous descriptor + a call*: the block text becomes the `$run` payload, `$capture` becomes the argument list, `$out` the return tuple.

## 14.1 Syntax, Variable Capture (`$capture`, `$out`), & Borrow Safety
```vetra
$fn:"process_signal_and_weights"(&mut Arr[float32:1024] buf, &str model_path) -> float64 {
    $var: float64 norm_val <- 0.0;

    # 1. Inline Rust block with zero-copy mutable borrow of Vetra array `buf`
    $lang_block: ($lang <- "rust", $mode <- jit_compile, $opt <- 3, $capture <- [&mut buf], $out <- [norm_val]) {
        let sum_sq: f64 = buf.iter().map(|&x| (x as f64) * (x as f64)).sum();
        norm_val = sum_sq.sqrt();
        for x in buf.iter_mut() { *x /= norm_val as f32; }
    }

    # 2. Inline Python block sharing `buf` via zero-copy DLPack + loading .safetensors
    $var: float64 loss <- 0.0;
    $lang_block: ($lang <- "python", $mode <- vm_bridge, $gil <- scoped_release, $capture <- [&buf, &model_path], $out <- [loss]) {
        import torch
        from safetensors.torch import load_file
        weights = load_file(model_path)
        t = torch.from_dlpack(buf)
        loss = float((t @ weights["proj.weight"].T).pow(2).mean().item())
    }

    $ret loss;
}
```
- **Borrow-Checker Integration**: Captured Vetra variables inside `$capture` obey Vetra's `$borrow_checker` (`&x` shared read-only, `&mut x` exclusive mutable borrow, `$move x` ownership transfer). Concurrent `$lang_block`s cannot alias `&mut x` (`ERR_TRN_BORROW_VIOLATION`, formerly annotated `E0382`).
- **Inline `$pl` / `$ppl` Stage Embedding**: Any `$lang_block` can sit directly inside a `$pl` or differentiable `$ppl` stage, governed by `$tc` QoS (`p0`/`p1`/`p2`) and `$vmem` tier pinning. A foreign block inside a `$ppl` stage is a *non-differentiable* node (the autograd tape stops at it) unless it is a `vm_bridge` PyTorch call that registers a custom VJP; the compiler reports `E6003` `GradientPathCutError` for a cut gradient path as for any non-parametric node.
- **Execution class**: identical to a descriptor call (Section 1 note): `ASYNC` unless `@nonblocking`.
- **Block text is opaque to Vetra's lexer**: it is delimited by balanced braces *of the block*, so `/? ... ?/`, `#` and `//` inside it are foreign syntax. Block text ending inside a string/char/raw-string of the foreign language that contains an unbalanced `}` is the author's responsibility (use `$run` string form).

## 14.2 Proposed Extended Language Matrix

| `$lang` | Registry status | Backend / Compiler | Modes Supported | Zero-Copy `$vmem` / `DLPack` | Sandbox / Isolation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `"python"` | conventions | Declaration Transpiler + CPython 3.12+ / PEP 684 Subinterpreters | `native_transpile`, `vm_bridge` | `DLPack` + `Py_buffer` | `StoreSandboxPolicy` + `PEP 684` |
| `"c"` | conventions | Clang/LLVM-IR + `libffi` | `native_transpile`, `jit_compile`, `ffi_direct` | Direct `$vmem` ptr | `W^X` + `MPK`/`MTE` slab guard |
| `"cpp"` | conventions | Clang++ C++20/23 | `jit_compile`, `ffi_direct` | Direct `$vmem` ptr + `std::span` | `W^X` + CFI unwind bridge |
| `"rust"` | conventions | `rustc` | `native_transpile`, `jit_compile` | `&[T]` / `&mut [T]` zero-copy | Safe borrow bridge |
| `"zig"` | conventions (C ABI) | Zig comptime + `zig cc` | `native_transpile`, `jit_compile` | `[]T` zero-copy slice | `W^X` + bounds-checked slice |
| `"julia"` | conventions | `libjulia` JIT | `vm_bridge`, `jit_compile` | `UnsafeArray` / `DLPack` | Sub-runtime task lock |
| `"wasm"` | conventions | Wasmtime / Cranelift AOT | `vm_bridge` | Linear memory `$vmem` view | Capability-gated enclave |
| `"go"` | **proposed** | Go declarations -> `$routine`/`$chan` + `cgo` | `native_transpile`, `ffi_direct` | Slice header pin (`$vmem`) | `$routine` stack isolation |
| `"cuda"` | **proposed** | `nvcc`/NVPTX + CUDA Driver | `jit_compile` | `$tier1_vram` device ptr + `DLPack` | GPU context/stream isolation |
| `"triton"` | **proposed** | Triton MLIR -> PTX/AMDGPU | `jit_compile` | `$tier1_vram` tile tensor | Warp-predicated `@lane_predicated` |
| `"asm"` | **proposed** | Native `x86_64` / `aarch64` assembler | `jit_compile` | Register / `$vmem` operand binding | Privilege / `W^X` audit |
| `"js"` / `"ts"` | **proposed** | V8 / QuickJS + TypeScript strip | `vm_bridge`, `sandbox_wasm` | `ArrayBuffer` / `SharedArrayBuffer` | Isolate heap + Wasm sandbox |
| `"r"` | **proposed** | `libR` + ALTREP zero-copy vector | `vm_bridge` | `ALTREP` `$vmem` backing | `R` sandboxed eval env |
| `"sql"` | **proposed** | [`database-engine.md`](database-engine.md) + SQLite/DuckDB | `native_transpile`, `vm_bridge` | Arrow / `$df` zero-copy | Read-only / authorizer ACL |

The extra mode name `sandbox_wasm` seen in earlier text is not in the conventions' `$mode` set (`native_transpile`, `jit_compile`, `ffi_direct`, `vm_bridge`); it is expressed as `$lang: "wasm"` + `vm_bridge`, or `$isolate: wasm` (Section 10.7, proposed).

> **Note (parts 21-30, add-only)**: this proposal is specified in Part 21 (forms, properties `$kind`, `$name`, `$export`, `$import`, scope rules, ordering, isolation) and Part 22 (pipeline); `$lang_block` is the brace form F1 there. Language ids and `$isolate` values are in Part 21.2 and 26.0.

---

# 15. BIDIRECTIONAL & FOREIGN-TO-FOREIGN CROSS-LANGUAGE CONVERSION (`$std::translate`)

The Translational Engine routes all supported languages through Vetra's unified **VIR (Vetra Intermediate Representation)** hub ([`compilation-engine.md`](compilation-engine.md) Section 3):

$$\text{Source}(\text{Lang A}) \longrightarrow \text{PolyglotAST} \longrightarrow \text{VIR (SSA + } \$vmem \text{ Tiers)} \longrightarrow \text{TargetEmitter} \longrightarrow \text{Source}(\text{Lang B}) \;/\; \text{Binary}$$

## 15.1 Three Cross-Conversion Pathways
1. **Foreign $\rightarrow$ Pure Vetra (`.vtra`)**: Converts Python, C, C++20, Rust, Go, Zig, CUDA, JS/TS, Julia, or R modules into idiomatic `.vtra` (automatically lowering Python `__xxx__` dunders to `$` hooks or `$_`/`_$` anti-dunder rules, synthesizing `$stmac` `$struct: $state_*` machines from enum-driven `match`/`switch` loops where requested, and lowering Go/Rust/CUDA concurrency to `$routine`/`$chan`/`$pl`). Unsupported constructs become `TODO(translate)` comments plus a report entry (`vetra translate --report`); `--strict` makes any such entry an error.
2. **Pure Vetra (`.vtra`) $\rightarrow$ Foreign**: Emits C23/C++20 `.h`/`.cpp`, standalone Rust crate (`Cargo.toml` + `src/lib.rs`), Python C-extension `.whl` + `.pyi` type stubs, Go `cgo` package, CUDA `.cu`/PTX, or `.wasm` + TypeScript `.d.ts` bindings. Vetra features without a foreign analogue (`$vmem` tiers, `$stmac` async controls, `$tc` pipelines, `$const_time` guarantees) are either lowered to a documented runtime shim library (`libvetra_rt`) or rejected with `ERR_TRN_UNREPRESENTABLE` - never silently dropped: in particular `$const_time` functions convert to C/Rust only with a `vetra audit ct` re-verification note, because the foreign compiler may reintroduce secret-dependent branches.
3. **Foreign $\rightarrow$ Foreign (via VIR)**: Cross-converts e.g. `Python -> Rust`, `Python -> C++/CUDA`, `C -> Rust`, `Go -> Rust`, or `CUDA -> SPIR-V` with automated differential equivalence testing. Semantic differences are *reported*, not hidden: integer overflow (Python bignum vs Rust wrapping/panicking), division/modulo sign rules, string indexing (code points vs bytes vs UTF-16 units), evaluation order, float formatting, hash-map iteration order, GC vs RAII destruction timing.

> **Note (parts 21-30, add-only)**: pathway 2 (Vetra to foreign) is specified by Part 25 (emission tables, relooper, shims, profiles, round-trip levels); pathway 1 and the VBF conversion format by Part 23; the `PolyglotAST` of the diagram above is replaced by streaming per-block VBF as stated in Section 0. Every pathway obeys the presence rule of Part 24.

## 15.2 Public API (`$std::translate`)
```vetra
$enum: TranslateTargetLang : uint16 {
    Vetra = 0, C23 = 1, Cpp20 = 2, Rust = 3, Go = 4, Zig = 5,
    PythonExt = 6, Cuda = 7, Triton = 8, TypeScriptWasm = 9, LlvmBitcode = 10
}

$struct: CrossConvertOptions {
    str src_lang;
    TranslateTargetLang dst_lang;
    uint8 opt_level <- 3;
    bool emit_type_stubs <- true;         # e.g. .pyi, .d.ts, .h
    bool preserve_vmem_tiers <- true;
    bool verify_equivalence <- true;      # Differential fuzz/test pass across VIR
    uint32 verify_cases <- 10_000;        # number of differential cases
    bool strict <- false;                 # any untranslatable construct is an error
}

$fn:"translate_source"(str code, $ref CrossConvertOptions opts) -> Result[str, TranslateError];
$fn:"transpile_file"(str src_path, str out_dir, $ref CrossConvertOptions opts) -> Result[Vec[str], TranslateError];
$fn:"verify_translation_equivalence"(str src_code, str dst_code, str src_lang, str dst_lang) -> Result[bool, TranslateError];
```

Execution class of all three: `ASYNC` when called through the `$async` forms (`translate_source_async` etc. return `$handle[...]`; the synchronous spellings above are *facades* that `await` internally and are only legal in a `$main`/tool context or an `$async $fn`).

## 15.3 Differential Equivalence Testing (`verify_translation_equivalence`)
1. Both programs are compiled/loaded in isolated workers (`$isolate: process` or wasm) so a crashing candidate cannot take the verifier down.
2. Inputs: user-provided vectors, property-based generators derived from the translated function signature (`Gen[T]` of [`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 10), and coverage-guided fuzzing (`$fuzz`) on the *source* program to reach diverse paths.
3. Oracle: bitwise equality of results for integer/byte outputs; `assert_ulps(max_ulps)` for floats with configurable tolerance (`0` ULP for translated integer code, `<= 4` for libm-dependent code, since libm results legitimately differ); equality of side-effect traces (file writes, channel sends) in order.
4. A mismatch yields `ERR_TRN_EQUIVALENCE_MISMATCH` with the minimised input (shrinking) and both outputs; success is not a proof (`verify_equivalence` is testing, not verification) - `$verify` obligations (`SMT`) can be requested for pure integer kernels.

---

# 16. STORE INTEROPERABILITY, ERROR BAND `TranslateError` & END-TO-END EXAMPLE

## 16.1 Full Store Interoperability & Cross-Language Store Bridging

Foreign blocks and cross-converted modules share direct, zero-copy `$vmem` access and bidirectional conversion across **all Vetra-native and external stores**:

| Store Family | Formats | Cross-Language Bridge & Security Behavior | Spec Reference |
| :--- | :--- | :--- | :--- |
| **Vetra Model, Pipeline, Graph & FSM** | `.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm` | Foreign blocks (`python`, `rust`, `cpp`, `cuda`) read `.vts`/`.vtm`/`.vgr` zero-copy via `DLPack` / `$vmem` `mmap`; Python `nn.Module` / `sklearn` objects created in `$lang_block` export directly to `.vts`/`.vtm`/`.vml` without pickle. | [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) (`$std::model`) |
| **Vetra Object, Marshal & Zero-Copy Arena** | `.vobj`, `.vmar`, `.vzbuf` + `VBW`/CBOR/MsgPack/BSON/Protobuf | Foreign structs/objects cross into `.vobj` via closed `TypeRegistry`; `.vzbuf` arenas expose `RelPtr` views directly to C/C++/Rust/Zig; `.vmar` caches compiled `$lang_block` VIR/bytecode. | [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`) |
| **External ML/DL, Schema & Sci Stores** | `.pt`/`.pth`, `.safetensors`, `.joblib`, `.pkl`/`.dill`/`.pyc`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.proto`/`.pb`/`.fbs`/`.capnp`/`.avro`, `.mat`/`.rds`/`.sst` | `.pt`/`.pkl`/`.joblib` always pass through `StoreSandboxPolicy` (`weights_only` + `SafeGlobals`, `ERR_EXT_003`); `.safetensors`/`.gguf`/`.fbs` map zero-copy into `$vmem`; one-call `convert_to_vetra()` / `export_from_vetra()`. | [`std-file-external-store-formats-library.md`](../std/file/std-file-external-store-formats-library.md) (`$std:$file:stores`) |

## 16.2 End-to-End Multi-Language + Store `.vtra` Example

```vetra
$import: { $std::translate; $std::model; $std::serialize; $std:$file:stores; }

$async $fn:"polyglot_pipeline"(str pt_path, str proto_bytes_path) -> Result[$void, TranslateError] {
    # 1. Sandboxed import of external .pt weights -> Vetra zero-copy .vts
    $std:$file:stores::convert_to_vetra(pt_path, "work/weights.vts")?;
    $var: weights = $std::model::mmap_vts("work/weights.vts", vmem_tier: $vmem.$tier1_vram);

    # 2. C++20 decoder (descriptor form) turning Protobuf telemetry into a Vetra .vzbuf arena
    $var: str arena_path <- "work/telemetry.vzbuf";
    await pb_to_vzbuf(proto_bytes_path, arena_path)?;           # alias bound by an `at ... $lang: "cpp"` import

    # 3. Python transform over $tier1_vram weights via DLPack (zero copy), then snapshot + cross-convert to Rust
    $var: Summary s <- await py_summarize(&weights)?;           # alias bound by an `at ... $lang: "python"` import
    $std::serialize::save_vobj(weights.metadata(), "work/run_meta.vobj")?;
    await $std::translate::transpile_file("src/kernel.py", "out_rust/", CrossConvertOptions{
        src_lang: "python", dst_lang: TranslateTargetLang::Rust
    })?;
    $ret Ok($void);
}
```

## 16.3 `TranslateError`

> **PENDING CONVENTION (R2-B4-05)**: `TranslateError` has no registry slot yet; `E9880..E9899` (inside `E9700-E9899`) is requested. The earlier symbolic ordinals `ERR_TRN_001`-`ERR_TRN_024` (names, not numbers, registry Section 8.9) are retained in the "Legacy id" column and as comments.

```vetra
@error_band("E9880..E9899")
$enum: TranslateError : uint16 {
    ERR_TRN_UNSUPPORTED_LANG = 9880,        # legacy ERR_TRN_001: unsupported $lang identifier
    ERR_TRN_TOOLCHAIN_MISSING = 9881,       # legacy ERR_TRN_001: clang / rustc / nvcc / python3 / zig not found
    ERR_TRN_BLOCK_TYPE_ERROR = 9882,        # legacy ERR_TRN_003: foreign syntax/type error during introspection
    ERR_TRN_BORROW_VIOLATION = 9883,        # legacy ERR_TRN_005: &mut aliasing across $capture / call boundary
    ERR_TRN_DLPACK_MISMATCH = 9884,         # legacy ERR_TRN_008: DLPack/$vmem device, dtype, rank or stride mismatch
    ERR_TRN_FOREIGN_EXCEPTION = 9885,       # legacy ERR_TRN_011: foreign exception/panic bridged to Err
    ERR_TRN_SANDBOX_VIOLATION = 9886,       # legacy ERR_TRN_014: W^X, WASM capability, pickle allow-list (ERR_EXT_003)
    ERR_TRN_UNREPRESENTABLE = 9887,         # legacy ERR_TRN_018: construct not representable in destination language
    ERR_TRN_EQUIVALENCE_MISMATCH = 9888,    # legacy ERR_TRN_021: differential output mismatch across VIR
    ERR_TRN_CACHE_INTEGRITY = 9889,         # legacy ERR_TRN_024: .cache/$translate/ SHA-256 / manifest mismatch
    ERR_TRN_GIL_DEADLOCK_AVOIDED = 9890,    # wait-for cycle through the Python GIL detected
    ERR_TRN_ABI_LAYOUT_MISMATCH = 9891,     # foreign vs Vetra struct layout / char signedness / bit-field disagreement
    ERR_TRN_SYMBOL_NOT_FOUND = 9892,        # dlsym / symbols.map lookup failed
    ERR_TRN_FOREIGN_CRASH = 9893,           # isolated foreign process/VM died (signal or trap)
    ERR_TRN_HEADER_PARSE = 9894,            # clang/rustc/ast failure on header or module
    ERR_TRN_RUNTIME_VERSION = 9895,         # conflicting runtime versions of one language in a process
    ERR_TRN_CALLBACK_THREAD = 9896,         # callback from a foreign thread not attached to Vetra
    ERR_TRN_LIFETIME_ESCAPE = 9897          # borrowed foreign view retained past its owner
}
```

| Legacy id (symbolic) | Variant | Condition |
| :--- | :--- | :--- |
| `ERR_TRN_001` | `ERR_TRN_UNSUPPORTED_LANG` / `ERR_TRN_TOOLCHAIN_MISSING` | Unsupported `$lang` identifier or missing foreign toolchain (`clang`, `rustc`, `nvcc`, `python3`) |
| `ERR_TRN_003` | `ERR_TRN_BLOCK_TYPE_ERROR` | Foreign syntax or type-checking error during foreign declaration introspection |
| `ERR_TRN_005` | `ERR_TRN_BORROW_VIOLATION` | Borrow-checker violation across `$capture` / `$out` / argument boundary (`&mut` aliasing) |
| `ERR_TRN_008` | `ERR_TRN_DLPACK_MISMATCH` | `DLPack` / `$vmem` device or stride mismatch across language boundary |
| `ERR_TRN_011` | `ERR_TRN_FOREIGN_EXCEPTION` | Foreign runtime exception (`PyErr`, `std::exception`, Rust `Err`) bridged to a Vetra `Err` |
| `ERR_TRN_014` | `ERR_TRN_SANDBOX_VIOLATION` | Security sandbox violation (`W^X`, Wasm capability escape, or `ERR_EXT_003`) |
| `ERR_TRN_018` | `ERR_TRN_UNREPRESENTABLE` | Cross-language conversion failure: unrepresentable construct for `dst_lang` |
| `ERR_TRN_021` | `ERR_TRN_EQUIVALENCE_MISMATCH` | `verify_translation_equivalence` differential output mismatch across VIR |
| `ERR_TRN_024` | `ERR_TRN_CACHE_INTEGRITY` | Translation cache `.cache/$translate/` SHA-256 or `.vmar` integrity mismatch |

```vetra
$export: {
    TranslateTargetLang, CrossConvertOptions, TranslateError,
    translate_source, transpile_file, verify_translation_equivalence,
    $state_trans_idle, $state_trans_cache_probing, $state_trans_ast_introspecting,
    $state_trans_llvm_jit_lowering, $state_trans_dlpack_marshaling, $state_trans_bound_ready,
    $state_trans_failed
}
```

---

# 17. HYPER-ASYNC POLYGLOT FFI WITH MINIMAL SYNC GATES, RING-0 `__pipeline__`, PREDICTIVE MARSHALING & FOREIGN FAULT HANDLING

The Vetra Translational Engine bridges foreign languages (C, C++, Rust, Python, CUDA) under the **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary boundary tasks—C-ABI/FFI borrow & `PinGuard` fences, `$gil` acquire/release state gates, and foreign fault-signal interception—execute synchronously so foreign runtimes never corrupt `$vmem` or race GIL ownership. **Everything else**—polyglot declaration/VBF translation, `.cache/$translate/` binary persistence, `$spec_predict` marshaling, and non-blocking foreign calls—executes **asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls**.

## 17.1 Zero-Wait Asynchronous Polyglot Invocations
- **Non-Blocking Foreign Dispatches**: Calls across C/C++, Rust, and Python bindings execute asynchronously on the `$tc` foreign-call ring through lightweight fiber trampolines without stalling the Vetra execution scheduler.
- **Immediate Async Result Handles**: Foreign function calls return asynchronous future handles (`$handle[T]`) immediately, allowing parallel Vetra execution to proceed unhindered.
- **Blocking-in-foreign detection**: a foreign call that exceeds `blocking_threshold` (default `100 us`) on a worker is *migrated*: the worker is replaced from the elastic pool (Go-style handoff) so a blocked `read(2)` or `pthread_join` cannot starve other routines.

## 17.2 Ring-0 `__pipeline__` Foreign Call Waitlist Coordination
- Under massive concurrent FFI requests or multi-agent Python model invocations, foreign calls awaiting runtime handles or GIL locks are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor boundary, distinct from foreign thread runtimes and distinct from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as prerequisite argument conversions finish.

## 17.3 Asynchronous Multi-Step Lookahead Marshaling Staging (`$spec_predict`)
- Anticipates foreign language call sequences K steps in advance:
  - **ABI Layout Pre-Arming**: Pre-converts Vetra data structures into C-ABI, Rust `repr(C)`, or DLPack tensor formats inside verified-free physical `$vmem` slabs.
  - **Zero-Loss Near-Miss Locality Retention**: If a foreign function returns an unexpected type variant or takes an alternate branch, the pre-staged memory buffers and marshaled descriptors are retained and reused by adjacent foreign calls with zero re-allocation waste.

## 17.4 Self-Sustaining Async FFI Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter tracks foreign memory lock contention and external runtime thread pool occupancies.
- Meters foreign call invocations dynamically using non-blocking token buckets, preventing thread pool deadlocks. (Engine behaviour; see the PENDING note on `$rate_limiter` in [`security-and-cryptography.md`](security-and-cryptography.md) Section 10.4.)

## 17.5 Foreign Fault Interception (corrected)
- If a foreign C/Rust/Python library triggers a segmentation fault (`SIGSEGV`), memory access violation, or foreign panic, the behaviour is mode-dependent (Section 7.4): in-process modes produce a structured crash report and terminate (exit status `128 + signo`); `$isolate: process`, `vm_bridge` WASM and `vm_bridge` runtimes return `Err(ForeignError::Crashed{...})` / `Err(ForeignError::WasmTrap{...})` as `ERR_TRN_FOREIGN_CRASH` and resume normal asynchronous execution; the failed call is replayed only for `@idempotent` bridge functions.

## 17.6 Formal Asynchronous Translational State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Translational State Machine Phase (E4001 compliance)
$struct: $state_atrn_idle {
    uint64 timestamp;
}

$struct: $state_atrn_waitlisted {
    uint64 ffi_call_id;
    uint8 priority_tier;
    uint32 waitlist_depth;
}

$struct: $state_atrn_lookahead_marshaled {
    uint64 ffi_call_id;
    uint64 prestaged_abi_bytes;
}

$struct: $state_atrn_rate_throttled {
    float32 foreign_lock_contention;
    uint32 tokens_remaining;
}

$struct: $state_atrn_async_executing {
    uint64 ffi_call_id;
    uint8 target_lang_id;
}

$struct: $state_atrn_near_miss_reused {
    uint64 ffi_call_id;
    uint64 reused_descriptor_bytes;
}

$struct: $state_atrn_foreign_fault {
    uint64 ffi_call_id;
    uint32 signal_code;
}

$struct: $state_atrn_isolated_recovery {
    uint64 ffi_call_id;
    bool child_restarted;
}

$stmac: ($name <- "AsyncTranslationalEngineFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_atrn_idle,
        $struct:$state_atrn_waitlisted,
        $struct:$state_atrn_lookahead_marshaled,
        $struct:$state_atrn_rate_throttled,
        $struct:$state_atrn_async_executing,
        $struct:$state_atrn_near_miss_reused,
        $struct:$state_atrn_foreign_fault,
        $struct:$state_atrn_isolated_recovery
    ];
    $init: $struct:$state_atrn_idle;

    $transition: (from: $state_atrn_idle, to: $state_atrn_waitlisted, on: ffi_surge);
    $transition: (from: $state_atrn_waitlisted, to: $state_atrn_lookahead_marshaled, on: lookahead_marshal);
    $transition: (from: $state_atrn_lookahead_marshaled, to: $state_atrn_rate_throttled, on: foreign_lock_busy);
    $transition: (from: $state_atrn_lookahead_marshaled, to: $state_atrn_async_executing, on: tokens_available);
    $transition: (from: $state_atrn_rate_throttled, to: $state_atrn_async_executing, on: lock_freed);
    $transition: (from: $state_atrn_async_executing, to: $state_atrn_near_miss_reused, on: return_type_diverged);
    $transition: (from: $state_atrn_near_miss_reused, to: $state_atrn_async_executing, on: adjacent_abi_reused);
    $transition: (from: $state_atrn_async_executing, to: $state_atrn_foreign_fault, on: foreign_fault_trip);
    $transition: (from: $state_atrn_foreign_fault, to: $state_atrn_isolated_recovery, on: engage_isolation);
    $transition: (from: $state_atrn_isolated_recovery, to: $state_atrn_idle, on: isolated_execution_repaired);
}
```

## 17.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Translational Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| FFI/ABI boundary `$vmem` `PinGuard` pin/unpin & borrow fence | **SYNC-GATE (TLB/page-table commit)** | `PinGuard[T]` + `$borrow_checker` | Locks physical PFN and enforces exclusive/shared borrow rules across C/Rust/CUDA ABI |
| Python `$gil` acquire / release state transition | **SYNC-GATE (Vetra-internal)** | CPython GIL atomic gate | Prevents borrowed `PyObject` access while the GIL is released (compile + runtime check); bounded, never held across an `await` |
| Foreign fault-signal interception | **SYNC-GATE (capability/ECC trap class)** | top-half signal handler on alternate stack | Records the fault and the foreign symbol; terminates or isolates per Section 7.4 |
| Call-site pointer publication after first bind | **SYNC-GATE (atomic slot commit)** | single atomic pointer store (`__pipeline__` commit class) | no call executes through a torn pointer |
| Polyglot declaration-to-VBF transpilation & foreign compiler/JIT | **ASYNC** (`$async`, `$handle[T]`) | Compiler worker pool | Translates C/C++/Rust/Python/CUDA modules concurrently without blocking caller |
| Foreign C/Rust/Python/CUDA call execution & DLPack DMA | **ASYNC** + interrupt | `$async` + `$intr_cycle` | Dispatches foreign calls on offload workers and wakes Vetra fibers via `$intr_cycle` |
| `.cache/$translate/` persistence & `$spec_predict` staging | **ASYNC** background | `$nano_routine` + NVMe IRQ | Writes compiled `.so`/IR caches and pre-stages ABI buffers asynchronously |

### Pure-Vetra Sync-Gate + Async-FFI Callout Example

```vetra
$async $fn:"ffi_cblas_gemm_hyper_async"($ref Slice[float32] a, $ref Slice[float32] b, $mut_ref Buffer[float32] out) -> Result[$void, TranslateError] {
    # 1. SYNC-GATE (page-table commit): pin the $vmem buffer; the ABI alignment check is COMPUTE
    $var: PinGuard[float32] pin_out <- vmem_pin[float32](&out)?;
    $if (!is_aligned(a.ptr(), 64) || !is_aligned(b.ptr(), 64) || !is_aligned(pin_out.ptr(), 64)) {
        $ret Err(TranslateError::ERR_TRN_ABI_LAYOUT_MISMATCH);
    }

    # 2. Everything else runs asynchronously: the bound alias `blas_sgemm` submits to the foreign-call ring
    #    and completes through $intr_cycle; `await` parks only this routine.
    await blas_sgemm(a.ptr(), b.ptr(), pin_out.ptr(), 512)?;
    $ret Ok($void);                            # pin_out dropped here: unpin = page-table gate
}
```

### Failure & Stability Invariants
- **Zero Unpinned Foreign Pointers**: No foreign C/CUDA pointer may outlive its synchronous `PinGuard[T]` scope.
- **Fault Containment**: in isolated modes a foreign fault yields `ERR_TRN_FOREIGN_CRASH` without crashing the Vetra host; in-process modes terminate with a report (Section 7.4).

---

# 18. REFERENCE SUPPLEMENT: FFI/POLYGLOT CONTRACTS, ABI SAFETY, EDGE CASES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); the translation API lives in `$std::translate`.

## 18.1 Cross-Language FFI & Polyglot Interop Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$translate` / descriptors) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| C ABI callout | native | `extern "C"` | `ctypes` / `cffi` | `extern "C" fn` | Panama FFM (`Linker`), JNI | `ffi_direct` + `jit_compile` descriptor |
| Header ingestion / binding generation | `h2xml`, SWIG | SWIG, `pybind11` stubs | `cffi` ABI mode, `ctypesgen` | `bindgen`, `cbindgen` | `jextract` | engine front end (clang LibTooling, `rustc`), cached `layout.vlay` |
| Embedded Python | `Py_Initialize` | `pybind11` / `nanobind` | native | `PyO3` | GraalPy / JEP | `vm_bridge` + `$gil: hold / scoped_release / disable` |
| Calling Rust from other languages | `cbindgen` header | `cxx` | `PyO3`/`maturin` | native | JNI via `jni` crate | `jit_compile`/`ffi_direct` of `extern "C"` shim |
| Zero-copy tensors | DLPack C struct | DLPack | `__dlpack__` / Buffer | `dlpack` / `pyo3` | FFM `MemorySegment` | Native DLPack (+ versioned) + `$vmem` unified pointer sharing |
| Columnar interchange | Arrow C Data Interface | same | `pyarrow` | `arrow-rs` FFI | Arrow Java C-Data | Arrow C Data/Stream Interface |
| Exception marshaling | `errno` | `catch (...)` | `PyErr_*` | `catch_unwind` | JNI `ExceptionCheck` | `Err(ForeignError::..)` + `TranslateError::ERR_TRN_FOREIGN_EXCEPTION` mapped into Vetra `Result` |
| Sandboxed foreign calls | `seccomp` / Wasm | Wasm / RLBox | subprocess | Wasmtime | SecurityManager (deprecated) | `$isolate: process` (proposed) / `vm_bridge` WASM / `StoreSandboxPolicy` |
| Callbacks from foreign threads | arbitrary | arbitrary | `PyGILState_Ensure` | `Send` + `'static` | `AttachCurrentThread` | `bridge.attach_thread()` |
| Dynamic loading | `dlopen` | `dlopen`, `std::filesystem` | `ctypes.CDLL` | `libloading` | `System.load` | `ffi_direct` (`$lazy` symbols) |
| Not provided | N-A: JVM/JNI bridge and classloaders (no JVM runtime; Java code is reached through its C ABI exports or via source translation); GIL for Vetra itself (`$gil` governs *Python's* GIL only); `ctypes`-style runtime struct building (layouts are static); C++ template/`constexpr` execution across the ABI | | | | | |

## 18.2 Translational Engine API Reference & Contracts

| Symbol | Signature | Exec class | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `translate_source` | `$fn:"translate_source"(str code, $ref CrossConvertOptions opts) -> Result[str, TranslateError]` | ASYNC (`translate_source_async`) | `O(source size)` | Pure stateless | Returns owned Vetra/target source string |
| `transpile_file` | `$fn:"transpile_file"(str src_path, str out_dir, $ref CrossConvertOptions opts) -> Result[Vec[str], TranslateError]` | ASYNC | `O(source size)` | File-level parallel | Writes to `out_dir`; returns emitted paths |
| `verify_translation_equivalence` | `$fn:"verify_translation_equivalence"(str src, str dst, str src_lang, str dst_lang) -> Result[bool, TranslateError]` | ASYNC | `O(cases * VIR)` | Isolated worker per run | No persistent state; cleans temp `.vmar` |
| `dlpack_borrow_vmem` | `$fn:"dlpack_borrow_vmem"[T]($ref Tensor[T] t) -> Result[$own DLManagedTensor, TranslateError]` | COMPUTE (pin = SYNC-GATE) | `O(1)` | Pins the address-reference table entry | Foreign consumer borrows `$vmem` until `deleter` fires |
| `dlpack_from_capsule` | `$fn:"dlpack_from_capsule"[T](PyCapsule c) -> Result[Tensor[T], TranslateError]` | COMPUTE | `O(1)` | GIL held for the capsule rename only | Takes the producer's `deleter`; capsule renamed `used_dltensor` |
| `bridge.attach_thread` | `$fn:"attach_thread"() -> Result[ThreadGuard, TranslateError]` | COMPUTE | `O(1)` | per-thread | guard detaches on drop |
| `cache_probe` | `$fn:"cache_probe"(CacheKey k) -> Option[CacheEntry]` | COMPUTE (file stat) | `O(1)` | lock-free read | read-only mapping of artifacts |

## 18.3 ABI Safety, Failure Modes & Edge Cases

1. **Foreign `SIGSEGV` / `SIGABRT`**: handled per Section 7.4 - process-terminating with a structured report in-process; contained and returned as `ERR_TRN_FOREIGN_CRASH` in isolated modes; never "resumed in place".
2. **Python GIL deadlock**: Calling back into Vetra from a Python thread that still holds the GIL while Vetra awaits a Python worker is detected on the wait-for graph and fails with `TranslateError::ERR_TRN_GIL_DEADLOCK_AVOIDED`; use `$gil: scoped_release` for blocking/parallel blocks.
3. **Struct padding / endianness mismatch**: Foreign `struct`s with `#pragma pack(1)` or non-native endianness are lowered with explicit byte-offset loads (`ERR_TRN_ABI_LAYOUT_MISMATCH` if the stride is unaligned for SIMD or if the foreign compiler's layout disagrees with `@repr(C)`).
4. **C++ name mangling & templates**: `ffi_direct` requires `extern "C"` or explicit Itanium/MSVC symbol signatures; `jit_compile` (`$lang: "cpp"`) instantiates only the template specialisations requested by name (`get "std::vector<int>::size"` is *not* supported; wrap in an `extern "C"` function in `$run`).
5. **Stale `.cache/$translate/` artifact**: SHA-256/manifest mismatch (`ERR_TRN_CACHE_INTEGRITY`) invalidates the cached `bridge.so`/`.vmar` and triggers a clean recompile.
6. **Two Python runtimes**: importing with `$gil: disable` (free-threaded build) and `$gil: hold` (regular build) in one process is `ERR_TRN_RUNTIME_VERSION`.
7. **Dropping a foreign handle off-GIL**: queued for release under the GIL (Section 4.5 rule 4); a process exiting with queued releases drains them before `Py_FinalizeEx`.
8. **Fork**: forking after a `vm_bridge` runtime started is unsafe (CPython/V8 lose threads); the engine registers `pthread_atfork` handlers that mark the bridge `poisoned` in the child; any call returns `ERR_TRN_RUNTIME_VERSION`-class error "runtime unavailable after fork" (spawn instead).
9. **Signals**: the engine installs its fault handlers with `SA_ONSTACK` and chains to previously installed handlers (CPython `faulthandler`, V8); it never replaces `SIGINT` (Python `KeyboardInterrupt` maps to cancellation of the awaiting `$handle`).
10. **`long double`/`__int128` across Win64**: not representable in MSVC ABI -> rejected for `$abi: win64` with `ERR_TRN_ABI_LAYOUT_MISMATCH`.
11. **Integer width surprises**: `long` is 32-bit on Win64 and 64-bit on LP64; the engine reads `sizeof` from the foreign compiler for the *target triple* so a cross build (`--target`) is correct without a native foreign toolchain on the host (requires the foreign cross compiler/sysroot, `ERR_TRN_TOOLCHAIN_MISSING` otherwise).

## 18.4 Pure-Vetra Worked Example: Safe FFI Callout With Borrowed `$vmem` Slice

```vetra
$struct: $state_ffi_ready {
    uint64 call_id;
}

$struct: $state_ffi_completed {
    uint64 call_id;
    uint32 checksum;
}

$stmac: ($name <- "ffi_callout_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ffi_ready;
    $transition: ($from <- &$state_ffi_ready, $to <- &$state_ffi_completed, $guard <- (ret_ok == true)) {
        $current_state <- &$state_ffi_completed;
    }
}

# zlib's crc32 through the descriptor form (see imports-and-exports.md Section 3.7)
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "#include <zlib.h>";
    $translate: true;
    $mode: ffi_direct;
    $abi: cdecl
} <- "zlib.h" get "crc32" alias "c_crc32";

$async $fn:"run_native_crc32"($ref Buffer[uint8] data) -> Result[uint32, TranslateError] {
    $var: PinGuard[uint8] pin <- vmem_pin[uint8](data)?;                       # SYNC-GATE: page-table commit
    $var: uint32 crc <- await c_crc32(0, pin.ptr(), data.len() as uint32);     # ASYNC foreign call
    $ret Ok(crc);
}

$test: "native_crc32_check_value" {
    $var: Buffer[uint8] b <- Buffer::from(b"123456789");
    assert_eq(await run_native_crc32(&b)?, 0xCBF4_3926);                       # CRC-32 check value
}
```

## 18.5 Performance, Platform & Test Guidance

- **Performance notes**: Prefer `native_transpile` or `jit_compile` over `vm_bridge` for hot inner loops to eliminate CPython/V8 marshaling; reuse `.cache/$translate/` across builds; batch many small foreign calls into one foreign function (each `ASYNC` call costs a foreign-call-ring hop, `~0.3-1 us`; `@nonblocking` + `ffi_direct` of a leaf C function is `~2-5 ns`); keep tensors on one device to avoid implicit host staging.
- **Platform notes**: Linux emits ELF `.so` bridges; Windows emits PE/COFF `.dll`; macOS emits Mach-O `.dylib` (and requires `@rpath`/hardened-runtime entitlements for JIT'd foreign code, `MAP_JIT`); CUDA `DLPack` sharing requires unified virtual addressing (UVA) or NVLink P2P; AArch64 macOS enforces `W^X` per thread (`pthread_jit_write_protect_np`) for JIT'd foreign code.
- **Test & benchmark guidance**: Always run `verify_translation_equivalence` differential tests on transpiled kernels; benchmark FFI call overhead with `$bench` (see ranges above); test fault isolation with fault-injection `$test`s in `$isolate: process` mode; golden-test diagnostics with the foreign span; run the aggregate-ABI differential corpus (Section 18.6).

## 18.6 Verification of the ABI Stub Generator
A generated corpus of C structs (every combination of `int8/16/32/64`, `float`, `double`, `long double`, pointers, arrays `[1..4]`, nested structs, bit-fields, `packed`/aligned attributes, up to 6 members) is compiled by the foreign compiler into a C function pair (`take(struct S)` / `give() -> struct S`); the stub generator's calling sequence is differential-tested against it on x86-64 SysV, Win64 and AArch64 AAPCS64 (Section 4.6) under `$test` (`ABI-corpus`), with QEMU user-mode for the non-native ISA. Any divergence is a release blocker.

## 18.7 Migration Table: Foreign Tool -> Vetra

| Foreign facility | Vetra equivalent |
| :--- | :--- |
| `ctypes.CDLL("libz.so").crc32` | `ffi_direct` descriptor (Section 3.3) |
| `cffi` ABI/API mode | `$lang: "c"` with `$run: "#include ..."` |
| `pybind11` / `nanobind` module | `vetra build --emit=wheel` export (Section 9.2) |
| `PyO3` `#[pyfunction]` | `$export` + `@abi("c")` + `--emit=wheel` |
| `bindgen` / `cbindgen` | automatic header ingestion / generated header |
| `numpy.ctypeslib` | buffer protocol / `__array_interface__` zero-copy (Section 5.2) |
| `torch.utils.dlpack.from_dlpack` / `to_dlpack` | DLPack (Section 5.1) |
| `pyarrow` C data interface | Arrow C Data/Stream (Section 5.2) |
| `Py_BEGIN_ALLOW_THREADS` | `$gil: scoped_release` |
| `go func()` / `chan` | `~> $routine` / `$chan` (Section 11) |
| `extern "C"` Rust cdylib | `jit_compile` / `ffi_direct` (`$lang: "rust"`) |
| `cgo` | `$lang: "c"` (Go side not embedded) |
| JNI `System.loadLibrary` | not provided; use the C ABI |
| Cython `cdef extern` | descriptor header ingestion |
| SWIG interface files | not needed (header ingestion) |

## 18.8 Upstream Coverage Note
The item-level triage of FFI/interop surfaces (CPython C-API, PEP 3118/384/489/554/684/703/734, DLPack, Arrow C interfaces, libffi, cffi, ctypes, pybind11, nanobind, PyO3, cbindgen/bindgen, cxx, JNI, Panama, wasmtime/WASI, Cython, SWIG, clang LibTooling) is recorded in `ledgers/engines__translational-engine.md`.

---

# 19. TRANSLATION-TOOLCHAIN PARITY & CONFORMANCE TESTS

## 19.1 Which Upstream Tool Each Pipeline Stage Replaces or Drives

| Translational stage | Upstream tool(s) it drives or mirrors | Relationship |
| :--- | :--- | :--- |
| C / C++ header ingestion | `clang -Xclang -ast-dump=json`, libclang (`clang_parseTranslationUnit`), `bindgen` (libclang based), `cbindgen` | the engine invokes `clang` as a child process (ASYNC) and reads the JSON/AST; layout (`sizeof`/`offsetof`/bit-fields) is taken from clang, never recomputed (`ERR_TRN_ABI_LAYOUT_MISMATCH` on disagreement) |
| C / C++ code generation | `clang -O3 -c` / `gcc -O3 -c`, driver phases preprocess -> compile -> assemble -> link (`-E`, `-S`, `-c`) | mode B drives the clang driver with `-fPIC -fvisibility=hidden -ffunction-sections`; `--target` mirrors `-target <triple>`; `-fno-strict-aliasing` is *not* assumed |
| Rust ingestion / codegen | `rustc --emit=obj,metadata`, `cargo rustc`, `cbindgen` | `cdylib` with `extern "C"` only; no Rust ABI is relied on (unstable) |
| LLVM bitcode path (`TranslateTargetLang::LlvmBitcode`) | `llvm-as`, `llvm-dis`, `opt`, `llc`, `llvm-link`, `lld` | emission of `.bc` is checked with the bitcode verifier equivalent (`opt -verify`); linking uses the host `lld`/`ld` via the CLI `vetra build` |
| GPU (CUDA / Triton / SPIR-V) | `nvcc`/`nvrtc`, `clang -x cuda`, `ptxas`, `spirv-cross`, `spirv-opt` | per-device JIT through the accelerator runtimes of [`tensor-engine.md`](tensor-engine.md) |
| Python bridge | `python3-config --includes --ldflags`, `Py_Initialize`/`Py_FinalizeEx`, PEP 489 multi-phase init | the version check is `ERR_TRN_RUNTIME_VERSION` |
| WASM | `clang --target=wasm32-wasip1`, `wasm-ld`, `wasm-opt` | capability-restricted instantiation (`ERR_TRN_SANDBOX_VIOLATION`) |
| Source-to-source (foreign -> foreign) | c2rust, `cxx`/`autocxx`, Emscripten, `cgo`, Cython | goes through VIR; differential testing replaces trust (Section 15.3) |

Driver-flag parity (informational): `-E` (preprocess only) maps to `vetra translate --stop-after=ingest`, `-S` to `--emit=asm`, `-c` to `--emit=obj`, `-###` (print commands) to `vetra translate --dry-run --verbose`, `-save-temps` to `--keep-intermediates`, and `-MD -MF` dependency files to the manifest of the cache entry. These CLI spellings are proposed (see below).

> **PENDING CONVENTION (R2-AFIX-05)**: the `vetra translate` subcommand and its flags `--stop-after`, `--emit`, `--dry-run`, `--keep-intermediates` are not defined in [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md); the driver-flag mapping above documents the proposed form only.

## 19.2 Conformance Tests

```vetra
$test: "translate_c_header_layout_matches_clang" {
    # struct { uint8_t tag; uint32_t value; } has sizeof 8, offsetof(value) 4 on every LP64 / LLP64 target.
    $var: ImportInfo info <- translate_inspect_header("tests/data/tag_value.h", "c")?;
    $var: StructLayout l <- info.struct_layout("tag_value")?;
    assert_eq(l.size, 8u64);
    assert_eq(l.align, 4u64);
    assert_eq(l.offset_of("value")?, 4u64);
}

$test: "translate_python_to_rust_checksum_equivalent" {
    $var: CrossConvertOptions o <- CrossConvertOptions { src_lang: "python", dst_lang: TranslateTargetLang::Rust,
                                                          verify_equivalence: true, verify_cases: 2_000 };
    $var: str py <- "def crc(b):\n    c = 0xFFFFFFFF\n    for x in b:\n        c ^= x\n        for _ in range(8):\n            c = (c >> 1) ^ (0xEDB88320 & -(c & 1))\n    return c ^ 0xFFFFFFFF\n";
    $var: str rs <- translate_source(py, &o)?;
    assert(verify_translation_equivalence(py, rs, "python", "rust")?);
    # The CRC-32 check value of "123456789" is 0xCBF43926 in both languages.
}

$test: "translate_unrepresentable_is_strict_error" {
    $var: CrossConvertOptions o <- CrossConvertOptions { src_lang: "python", dst_lang: TranslateTargetLang::C23, strict: true };
    $var: Result[str, TranslateError] r <- translate_source("def f(x): return eval(x)\n", &o);
    assert_eq(r.err().unwrap(), TranslateError::ERR_TRN_UNREPRESENTABLE);
}
```

> **PENDING CONVENTION (R2-AFIX-06)**: `translate_inspect_header`, `ImportInfo` and `StructLayout.offset_of` are proposed introspection helpers; Section 18.2 lists only the import/translate entry points.

Upstream parity: LLVM's `llvm-lit`/FileCheck (golden-output tests), Clang's `-fsyntax-only` AST tests, rustc `ui` tests, Python `ctypes.sizeof/alignment` struct assertions and `cffi.verify()` layout verification are the practices these tests mirror.

## 19.3 Foreign Sources Inside Directory Packages

A foreign source (`$translate: true`, [`../conventions/imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3) placed under a directory package is reached only through the package facade: `vpi.vtra` imports it with the canonical `$lang:$properties` form and re-publishes the translated symbols with `$reexport`; callers import the directory, never the foreign file (`ERR_PKG_VPI_BYPASS_FACADE`). The translation cache key (Section 3.4 of the imports document) includes the content hash of the owning `vpi.vtra` when the descriptor lives there. Directory-package rules: [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10.

# 20. CROSS-LINKS
[`compilation-engine.md`](compilation-engine.md) · [`memory-safety.md`](memory-safety.md) · [`tensor-engine.md`](tensor-engine.md) · [`security-and-cryptography.md`](security-and-cryptography.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`database-engine.md`](database-engine.md) · [`../conventions/imports-and-exports.md`](../conventions/imports-and-exports.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) · [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md)


---

> **Note (parts 21-30, add-only)**: cross-links of the added parts are in Part 29.

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Translational output gains a per-target lowering contract: one portable VBF body plus lowered bodies keyed by `(function_hash, target_id, isa_level)`, with target ids `x86_64_*`, `aarch64_*`, `apple_silicon_*`, `nvidia_ptx`, `nvidia_sass`, `amd_gcn`, `amd_rdna`, `amd_cdna`, `google_tpu_xla`, `aws_neuron`, `intel_gpu_spirv` (doc 30 Sections 1 to 6). Cross-ISA re-materialization uses the `COMPILE` command (async, signed output, doc 33 Section 4). Platform-neutral fallback is VBF/`.vmar` (doc 30 Section 8). New module paths: `platform/vdk/translational` and `platform/vdk/backends/<target>`.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.


---

# 21. FUSED POLYGLOT CODE (FOREIGN BLOCKS INSIDE A VETRA UNIT)

> **Reading guide (parts 21 to 30, add-only).** Part 21: how fused source is written and how values and names cross blocks. Part 22: the one pipeline (`code -> vbf/dcvbf -> compiled code -> executed code`) for any language mix. Part 23: how foreign constructs become VBF/DCVBF. Part 24: the presence rule (no front end, no translation) and the closed provider table. Part 25: the reverse direction (VBF to other languages' source). Part 26: one complete section per base language. Part 27: extended languages (later) and the extension procedure. Part 28: coverage matrix, glossary, error codes, the error band claim. Part 29: cross-references. Part 30: implementation backlog. The byte formats are in [`../platform/vbf/32-polyglot-sections-and-foreign-lowering.md`](../platform/vbf/32-polyglot-sections-and-foreign-lowering.md) (sections, operations, verifier rules `V19.nn`), [`../platform/vbf/33-polyglot-worked-example.md`](../platform/vbf/33-polyglot-worked-example.md), [`../platform/vbf/34-emission-tables-and-structured-control-flow.md`](../platform/vbf/34-emission-tables-and-structured-control-flow.md), [`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md) and [`../platform/dcvbf/25-polyglot-recovery-worked-example.md`](../platform/dcvbf/25-polyglot-recovery-worked-example.md). Parts 21 to 30 **extend** Section 14 (which stays as written; where it says "proposed" the proposal is now specified here) and do not change any numbered section above.

A **fused unit** is a Vetra unit that contains **foreign blocks**: regions of source of other languages, translated together with the Vetra code to build custom code for one purpose (a C kernel next to a Python post-processing step next to a Rust checksum). Every block goes through the same pipeline as Vetra code and meets Vetra code in VBF (Part 22); nothing in the unit is "glue".

## 21.1 Forms of fusion

| Form | Where | Surface |
| :--- | :--- | :--- |
| F1 brace block | inside a function body or at unit top level | `$lang_block: (props) { text }` (Section 14.1; text delimited by the balanced braces of the foreign text) |
| F2 fence block | same places; for text whose braces are not balanced (raw strings, shell-like text, assembly) | `$lang_block: (props) $fence "TAG"` then raw lines up to a line that is exactly `TAG` (proposed spelling) |
| F3 host-file form | a foreign source file that carries Vetra parts | marker lines `vetra:begin <props>` and `vetra:end` inside line comments of the host language (for example `//~ vetra:begin $lang <- "vetra"` in C); the part outside markers is a block of the host language, the marked parts are Vetra source |
| F4 multi-language file | one file with several top-level blocks and no other code | unit header `$unit_mode: fused;` followed only by `$lang_block` forms and `$export`/`$import`; extension `.vtra` |

F1 is the only form the syntax-only front end accepts today (the corpus check covers the examples of this part that use it); F2 to F4 are proposals that need a front end change (**PENDING CONVENTION R15-POLY-06**), and their examples are fenced `vetra_fence`, which the corpus harness ignores.

## 21.2 Block properties

| Property | Applies to | Values (default) | Meaning |
| :--- | :--- | :--- | :--- |
| `$lang` | all | a language id of Section 26 (`"c"`, `"cpp"`, `"csharp"`, `"java"`, `"rust"`, `"go"`, `"js"`, `"ts"`, `"html"`, `"css"`, `"wasm"`, `"python"`, `"r"`, `"ruby"`, `"perl"`, `"zig"`, `"julia"`, `"fortran"`; extended ids by Part 27) | selects the front end and the lowering table; required |
| `$kind` | all | `decl`, `body`, `expr` (`body`) | `decl`: top-level declarations of the foreign language, nothing runs at the block's place; `body`: statements that run at the block's place with captures and outs; `expr`: one expression whose value is the single `$out` |
| `$name` | all | snake_case identifier (generated `block_<index>` is **refused**; a name is required for `decl` blocks, optional for `body` blocks) | block id inside the unit and namespace of its exports |
| `$mode` | all | `native_transpile`, `jit_compile`, `ffi_direct`, `vm_bridge` (the language default of Section 3.5 / 26.k.1) | Section 3 |
| `$dialect` | all | language standard word (`"c17"`, `"cpp20"`, `"py313"`, ...; the language default) | part of the cache key; per-language list in Section 26.k.2 |
| `$opt` | compiled languages | as Section 2.5 | passed to the foreign optimizer |
| `$capture` | `body`, `expr` | list of Vetra bindings with access mode: `x`, `&x`, `&mut x`, `$move x` | Section 14.1 borrow rules; the only way a body block sees a Vetra local |
| `$in` | `decl`, `expr` | list of `name: Type` | typed parameters of an exported function or of the expression |
| `$out` | `body`, `expr` | list of Vetra bindings (or `name: Type` for `expr`) | values written back (tuple return) |
| `$export` | `decl`, `body` | list of foreign symbol names | symbols that enter the unit's fusion namespace as `<block name>.<symbol>`; a symbol not listed stays private to the block |
| `$import` | all | list of `other_block.symbol` or `$vetra::function` with the signature if not inferable | symbols of other blocks or Vetra functions that the block may call (resolved at link time to direct VBF calls) |
| `$expose` | `decl` | list of exported symbols to publish **unqualified** in the unit scope | opt-in; a collision is `ERR_TRANSLATE_BLOCK_SCOPE_VIOLATION` |
| `$isolate` | all | `in_domain` (native_transpile default), `shared_process`, `vm_runtime`, `process`, `wasm` | isolation class (Section 21.7) |
| `$cap` | `vm_bridge`, `wasm`, `process` | list of capabilities | granted explicitly; default empty (Section 26.k.7) |
| `$phase` | `decl`, `body` | `init`, `run` (`run`) | `init`: foreign module-level initialisation order (Section 21.6) |
| `$pin` | all | a pin set name of the unit's pin file | overrides the default pin set of Section 24.5 |
| `$flags`, `$gil`, `$edition`, `$abi`, `$cache`, `$profile`, `$checksum` | as Section 2.5 | | unchanged |

An unknown property for the language, a value outside its set, or a property used with a kind that does not take it is `ERR_TRANSLATE_BLOCK_SYNTAX` (and `ERR_MOD_004` in descriptor imports).

## 21.3 Surface syntax

```vetra
$fn:"scaled_norm"(&mut Arr[float32:8] buf, float32 scale) -> float64 {
    $var: float64 total <- 0.0;

    $lang_block: ($lang <- "rust", $name <- "rs_square_sum", $mode <- native_transpile, $capture <- [&buf], $out <- [total]) {
        let mut s: f64 = 0.0;
        for x in buf.iter() { s += (*x as f64) * (*x as f64); }
        total = s;
    }

    $lang_block: ($lang <- "python", $name <- "py_root", $mode <- native_transpile, $capture <- [&total, scale], $out <- [total]) {
        total = (total ** 0.5) * scale
    }

    $ret total;
}
```

Reading: the Rust block borrows `buf` (shared, zero-copy view, class V of Section 21.5) and writes `total`; the Python block reads `total` and `scale` (copies, class C for the `float32` to Python `float`, Z for the `float64`) and writes `total`. Blocks are ordinary statements: the Python block runs after the Rust block because they are in statement order (Section 21.6). With `native_transpile` neither block starts a foreign runtime: both are VBF functions of the unit after Part 22.

Fence form (proposed) for text that is not brace balanced:

```vetra_fence
$fn:"banner"() -> int32 {
    $var: int32 n <- 0;
    $lang_block: ($lang <- "c", $name <- "c_count", $mode <- native_transpile, $out <- [n]) $fence "END_C"
        const char *s = "a { b";     /* the unbalanced brace is legal here */
        n = (int) sizeof("a { b") - 1;
END_C
    $ret n;
}
```

Fence rules: the tag is `[A-Z_]{3,32}` (uppercase letters and underscore, to avoid collisions with foreign code); the block text is every line between the header line and the first following line whose trimmed content equals the tag; a tag that never appears is `ERR_TRANSLATE_BLOCK_FENCE_UNTERMINATED`; the tag line is not part of the text; the text is not scanned for the tag inside strings (the first matching line ends it). Host-file form (proposed):

```c
/* sums.c  (a C file with a Vetra part) */
int sum_sq(int n) { int s = 0; for (int i = 1; i <= n; i++) { s += i * i; } return s; }
//~ vetra:begin $lang <- "vetra"
//~ $fn:"checked_sum"(int32 n) -> int64 { $ret sums.sum_sq(n); }
//~ vetra:end
```

The splitter is language agnostic: it only looks for marker lines (the marker prefix of a host language is a comment prefix listed in its Section 26.k.2); the host text becomes a `decl` block named after the file stem (`sums`), the marked part Vetra source with the marker prefix removed from each line.

## 21.4 Binding and scope rules

| # | Rule |
| :-: | :--- |
| 1 | A block has its own foreign scope: foreign identifiers declared in a block are invisible to the Vetra code and to other blocks unless exported. |
| 2 | A body or expression block sees **only** what `$capture`/`$in`/`$import` names; there is no implicit capture of Vetra locals (a typo is `ERR_TRANSLATE_BLOCK_SCOPE_VIOLATION`, not a silent new variable). Captured names appear inside the block under the same spelling (the block language's identifier rules apply; a name that is a reserved word of the language is renamed by the front end with the suffix `_v` and the DCVBF name table keeps both). |
| 3 | `$export` publishes symbols into the **fusion namespace** `<block name>.<symbol>`; Vetra code and other blocks reference them with the dot form, which the front ends resolve to a direct VBF entity (no lookup by name at run time, no reflection). Block names are unique in the unit (`ERR_TRANSLATE_BLOCK_NAME_DUPLICATE`). |
| 4 | A symbol exported by a block with a **type** in its signature that the block declares (a C struct, a Rust struct) makes that type visible as `<block name>.<Type>` with the `@repr(C)` layout read from the foreign compiler (Section 4.3); a second block names it with `$import_type <- [c_block.Packet]`; both blocks then use the same nominal VBF type (FTYP row). |
| 5 | Calls between blocks of different languages are ordinary VBF calls after linking; the marshaling of Section 21.5 is inserted at the boundary as stub code (boundary stubs are VBF functions of the unit, not run-time glue). |
| 6 | Vetra functions may be imported by a foreign block (`$import <- [$vetra::checked_sum]`): the foreign side sees a function with the signature mapped by Section 4. A Vetra panic never unwinds into foreign code (Section 7.1). |
| 7 | Shadowing: an export that equals a Vetra top-level name is qualified only (the dot form); `$expose` of such a name is an error. Two `$expose`d names that collide are an error. |
| 8 | Scope is lexical for `body` blocks (the captures are those visible at the block's place) and unit-wide for `decl` blocks (order independent, like Vetra top-level declarations). |
| 9 | Visibility modifiers of the foreign language (`static` in C, `private` in Java) are honoured: only symbols with external linkage in the block can be exported (`ERR_TRANSLATE_BLOCK_SCOPE_VIOLATION` otherwise). |

## 21.5 Values crossing blocks (the marshaling matrix)

Every cross-block value passes through its **Vetra type**: foreign A to Vetra type to foreign B; a pair of foreign blocks therefore needs no pair-specific rule, only that both languages can map the Vetra type (a missing mapping is `ERR_TRANSLATE_MARSHAL_UNSUPPORTED`; a mapping that loses information needs an explicit cast in the unit or `$lossy <- true` on the block: `ERR_TRANSLATE_MARSHAL_LOSSY`). Scalar, string and composite rules are those of Section 4; the table below fixes the **class** per language family (Z zero-copy, V borrowed view, C copy, H opaque handle, X rejected; classes defined in the glossary of Part 28) and is the normative summary of the per-language Section 26.k.5 tables.

| Vetra type | C / C++ / Zig / Fortran / Rust / Go | Java / C# | JavaScript / TypeScript | Python / Ruby / Perl / R / Julia | wasm | HTML / CSS |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| `intN`, `uintN` (N <= 32) | Z | Z (Java: unsigned rejected for `uint32`/`uint64`: C) | Z (as number) | C (boxed) | Z | C (text) |
| `int64`, `uint64` | Z | Z (`long`; `uint64` C#) | C (BigInt) | C (arbitrary-precision int) | Z | X |
| `float32`, `float64` | Z | Z | C (number; `float32` widened) | C | Z | C (text) |
| `bool` | Z (1 byte; other values rejected) | Z | C | C | Z | C |
| `char32` / `str` (UTF-8) | V (ptr, len); C where the language needs NUL or UTF-16 | C (UTF-16 transcode) | C (UTF-16) | C (Python/Ruby: C; Julia: V UTF-8) | V (linear memory range) | C |
| `bytes` / `Slice[uint8]` / `$buf` | V (Z for Fortran contiguous) | V via native buffer / `ByteBuffer`, else C | V (`ArrayBuffer` view), else C | V (buffer protocol / `memoryview`, NumPy, Julia `Vector`), else C | V (memory range) | X |
| `Arr[T:N]` / `Slice[T]` numeric | V (Fortran: V with `farray_f`, order conversion C if layout differs) | V/C | V (`TypedArray`) | V (buffer protocol) / C | V | X |
| struct (`@repr(C)`) | Z (layout from the foreign compiler) | C (field copy) or H | C (object) | C (dataclass / struct) | Z (linear memory image) | X |
| `$enum` (fieldless) | Z | Z | C (number or string by block property) | C | Z | X |
| `Option[T]` / `Result[T, E]` | niche or tagged struct Z (Rust, C++ `std::optional` by shim) | C (nullable / exception shim) | C (`undefined`, `null`, `{ok}` object) | C | tagged struct Z | X |
| `$fn` / callback | function pointer Z (non-capturing) or `(fn, ctx)` pair | H (functional interface / delegate) | H (function object) | H (callable) | table index Z | X |
| opaque handle (`$opaque`) | Z (pointer) | H | H | H | Z (i32 handle) | X |
| tensor / `Arr` with DLPack | V via DLPack (Section 5.1) | X | V via `ArrayBuffer` | V (DLPack, buffer, Julia array) | X | X |
| list / map / set | C (copy into foreign container) or V for flat numeric arrays | C | C | C (lists of known element type: C; `Slice` view when flat) | X | X |
| error (`Err`) | `fresult` struct Z | exception shim (C) | exception shim (C) | exception shim (C) | trap or `fresult` Z | X |

Direction matters only for ownership: values passed **into** a block are borrowed for the block's execution (Section 4.5 rule 1); values **out** of a block are adopted (Section 4.5 rule 2); H handles carry their runtime's retain/release (`frt_<lang>_retain/release`, glossary). A class-V view into Vetra memory handed to a `vm_bridge` block of a managed runtime is pinned for the call (Section 4.5 rule 3) and revoked at the block's end; the foreign object holding the view after the end becomes invalid (`ERR_TRN_LIFETIME_ESCAPE` at the boundary check, never a dangling read).

## 21.6 Ordering and evaluation rules

| Rule | Statement |
| :-: | :--- |
| 1 | Statement order: `body` and `expr` blocks run **at their place**, strictly after the preceding Vetra statement completes and before the next starts. Their captures are evaluated (borrowed or copied) when the block starts, their outs are written back when it ends, in the order of `$out`. |
| 2 | `decl` blocks have no place: they are linked, and their functions run only when called. Their foreign module-level initialisers (C static initialisers with constant values need none; Python module top level, Java static initialisers, JavaScript top level, Go `init`, Julia `__init__`-like top level) form the **init phase**. |
| 3 | Init phase order: blocks with `$phase <- init` (or any block that has module-level effects, which the front end flags) run **before** `main`/first use in the topological order of the `$import` edges (an importing block after the imported one); ties broken by source order; a cycle is `ERR_TRANSLATE_BLOCK_CYCLE`. A foreign runtime is started lazily at the first call into it (`frt.enter` of its domain) and finalised at unit exit after all handles are dropped. |
| 4 | Within one block the order is the language's own; across blocks no concurrency is introduced: two blocks never run at the same time unless the surrounding Vetra code spawns them (`~> $routine`, `$async`), in which case the `&mut` rule of Section 14.1 and the borrow checker decide which captures are legal. |
| 5 | Evaluation of arguments at a cross-language call: left to right, as the Vetra call (the foreign language's own evaluation-order rules apply inside the callee only). |
| 6 | Side-effect order at a boundary: a foreign write to a captured `&mut` binding is visible to Vetra code after the block's `frt.leave`; a block that raises an error (`Err`) leaves outs unwritten. |
| 7 | Floating point and integer semantics are those of the **language of the code being executed** (made explicit in VBF, Part 23); a value does not change meaning by crossing, only by the declared conversion. |

## 21.7 Nesting, call depth and isolation

**Textual nesting is not allowed**: the text of a block is opaque, so a block cannot contain another block (`ERR_TRANSLATE_BLOCK_NESTING_DENIED`); composition is by calls through exports and imports. **Call nesting** (Vetra to C to Python to Vetra) is allowed up to a boundary depth of 8 (Part 28 limits), counted dynamically and checked statically on the call graph (`V19.31`).

| Isolation class | Value (`$isolate`) | Where it runs | A pointer may cross | Typical block |
| :-: | :--- | :--- | :-: | :--- |
| 0 | `in_domain` | VBF code of the unit | yes (borrow-checked) | `native_transpile` |
| 1 | `shared_process` | foreign object code in the process | yes (class V, pinned) | `jit_compile`, `ffi_direct` |
| 2 | `vm_runtime` | embedded runtime in the process | handles only (class H) or pinned views | `vm_bridge` (CPython, V8, JVM, CLR, Julia, R, Ruby, Perl) |
| 3 | `process` | child process behind a shared-memory ring | no (values and shared-memory views by id) | untrusted code, `$isolate: process` (Section 10.7) |
| 4 | `wasm` | wasm instance with capabilities | no (linear-memory ranges by id) | untrusted code, wasm blocks |

Rules: (1) a call from class `a` to class `b` is legal when the values crossing are legal for `max(a, b)` (the stricter class): `V19.29` rejects pointer-class signatures at classes 3 and 4; (2) a call from class 0 to class 3 or 4 goes through an ASYNC `FRIT` entry only (`V19.30`); (3) a block may not **lower** the isolation of a callee (a class 3 block calling a class 0 Vetra function is a callback through the ring and runs in the host's domain with the arguments copied); (4) an untrusted block (`$cap` not granted for the operation) cannot reach host authority: file, network, process and environment access exist only through capabilities listed in `$cap` and mirrored by the `FRIT` row `cap` (`ERR_TRANSLATE_SANDBOX_REQUIRED` when a block that needs a class 3 or 4 sandbox is requested at a lower class under the `$untrusted` policy, Part 24); (5) foreign faults follow Section 7.4 by class: contained for 3 and 4, process-terminating with a report for 1 and 2 (unless a `vm_bridge` runtime catches its own exceptions, which become `Err`).

## 21.8 Diagnostics

| Situation | Code | Message form |
| :--- | :--- | :--- |
| unknown or invalid property, wrong kind | `ERR_TRANSLATE_BLOCK_SYNTAX` | `block <name>: property $x not valid for language c kind decl (unit.vtra:12:5)` |
| fence tag never closed | `ERR_TRANSLATE_BLOCK_FENCE_UNTERMINATED` | `block <name>: fence "END_C" not terminated before end of file (opened at unit.vtra:9:1)` |
| duplicate block name | `ERR_TRANSLATE_BLOCK_NAME_DUPLICATE` | names both places |
| unbound capture, unexported symbol, collision | `ERR_TRANSLATE_BLOCK_SCOPE_VIOLATION` | names the binding and the rule number of Section 21.4 |
| `$import` cycle | `ERR_TRANSLATE_BLOCK_CYCLE` | prints the cycle of block names |
| block inside block, depth above 8 | `ERR_TRANSLATE_BLOCK_NESTING_DENIED` | |
| pointer across class 3/4, lower isolation | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` | |
| block text above 4 MiB, more than 4096 blocks | `ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED` | |
| type pair missing in the matrix | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `cannot pass Vetra Option[str] to wasm block py_x` |
| lossy conversion | `ERR_TRANSLATE_MARSHAL_LOSSY` | `int64 to JavaScript number loses bits; use BigInt block property or cast` |
| foreign syntax or type error | `ERR_TRN_BLOCK_TYPE_ERROR` | the front end diagnostic with the **foreign span** mapped to the unit file: line = `line_base` of the block plus the line inside the block text, column inside the line; foreign severity and text are kept verbatim after the Vetra prefix |

All diagnostics carry the block name, the language, the provider and its pinned version; a foreign diagnostic never reveals the contents of other blocks (only its own text and span).

## 21.9 Worked examples (several language pairs)

**Example 1: Rust + Python (above, Section 21.3).** Expected: with `buf = [1, 2, 2, 4, 0, 0, 0, 0]` and `scale = 2.0`, `total` is `sqrt(25) * 2 = 10.0`.

**Example 2: Go + JavaScript.** A Go worker pool sums a slice; the result is formatted by a JavaScript block in a V8 runtime (`vm_bridge`, class H/C values only).

```vetra
$fn:"pool_sum_label"(Slice[int64] data) -> str {
    $var: int64 sum <- 0;
    $var: str label <- "";

    $lang_block: ($lang <- "go", $name <- "go_pool", $mode <- native_transpile, $capture <- [data], $out <- [sum]) {
        jobs := make(chan int64, 4)
        results := make(chan int64, 4)
        go func() { var s int64; for v := range data { s += v }; results <- s; close(jobs) }()
        sum = <-results
    }

    $lang_block: ($lang <- "js", $name <- "js_label", $mode <- vm_bridge, $isolate <- vm_runtime, $capture <- [sum], $out <- [label]) {
        label = "total=" + String(sum) + "n";
    }

    $ret label;
}
```

Expected for `data = [3, 4, 5]`: `sum = 12`, label `total=12n` (the JavaScript block receives a BigInt for `int64`, class C; `String(sum)` is `12` and the literal suffix `n` is appended by the block).

**Example 3: Fortran + C (array semantics).** A Fortran block computes a column-major matrix-vector product on a Vetra `Arr[float64:6]` viewed as 2 x 3; the C block reduces the result.

```vetra
$fn:"mv_then_max"(Arr[float64:6] a, Arr[float64:3] x) -> float64 {
    $var: Arr[float64:2] y <- $zeros;
    $var: float64 best <- 0.0;

    $lang_block: ($lang <- "fortran", $name <- "f_mv", $mode <- native_transpile, $capture <- [&a, &x, &mut y]) {
        integer :: i, j
        do i = 1, 2
          y(i) = 0.0d0
          do j = 1, 3
            y(i) = y(i) + a(i, j) * x(j)
          end do
        end do
    }

    $lang_block: ($lang <- "c", $name <- "c_max", $mode <- native_transpile, $capture <- [&y], $out <- [best]) {
        best = y[0] > y[1] ? y[0] : y[1];
    }

    $ret best;
}
```

Expected: `a` is seen by Fortran as `a(2, 3)` column-major, so with `a = [1, 2, 3, 4, 5, 6]` (Vetra row-major flat order is the memory order, Fortran reads columns: column 1 = `1, 2`, column 2 = `3, 4`, column 3 = `5, 6`) and `x = [1, 1, 1]`: `y = [1 + 3 + 5, 2 + 4 + 6] = [9, 12]`, `best = 12.0` (the flat array is **not** reinterpreted: the block property `$shape <- [2, 3]` of the `farray_f` descriptor states the view).

**Example 4: C decl block exporting a struct and a Vetra caller** (type sharing of rule 4).

```vetra
$lang_block: ($lang <- "c", $kind <- decl, $name <- "c_pack", $mode <- native_transpile, $export <- [Packet, packet_total]) {
    typedef struct { unsigned id; float temperature; double timestamp; } Packet;
    double packet_total(const Packet *p, int n) {
        double t = 0.0;
        for (int i = 0; i < n; i++) { t += p[i].temperature; }
        return t;
    }
}

$fn:"total_temperature"(Slice[c_pack.Packet] packets) -> float64 {
    $ret c_pack.packet_total(packets.ptr(), packets.len() as int32);
}
```

Expected: for three packets with temperatures `1.5`, `2.5`, `3.0` the result is `7.0` (layout `size 16`, `align 8`, offsets `0`, `4`, `8` read from the foreign compiler, Section 4.3).

**Example 5: WebAssembly guest in a sandbox next to a TypeScript host** (untrusted code).

```vetra
$fn:"guest_double"(int32 v) -> int32 {
    $var: int32 r <- 0;
    $lang_block: ($lang <- "wasm", $name <- "wasm_guest", $mode <- vm_bridge, $isolate <- wasm, $cap <- [], $capture <- [v], $out <- [r]) {
        (module (func (export "run") (param i32) (result i32) local.get 0 i32.const 2 i32.mul))
    }
    $ret r;
}
```

Expected: `guest_double(21)` is `42`; the guest has no capability, fuel is limited by the sandbox policy (Section 26.11).

## 21.10 Limits of fused units

| Quantity | Limit |
| :--- | :--- |
| blocks per unit | 4096 |
| text per block | 4 MiB |
| languages per unit | 32 |
| captures + ins + outs per block | 255 |
| boundary call depth | 8 |
| exports per block | 65535 |
| `$import` edges per unit | 65535 |

---

# 22. ONE PIPELINE REGARDLESS OF LANGUAGE MIX

A unit with no foreign block, with one, or with eighteen goes through the **same stages**; foreign languages only change which front end produces the VBF of a block. The pipeline is the one of [`compilation-engine.md`](compilation-engine.md) Section 0.1 and [`../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md`](../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md) Section 1.

```text
 compiler path :    code ──> vbf/dcvbf ──> compiled code
 interpreter path:  code ──> vbf/dcvbf ──> compiled code ──> executed code      (tiered / native after verify)
                    code ──> compiled code ──> executed code                     (direct path, user demand)

 fused unit:
   .vtra unit ──> [splitter] ──┬─ Vetra source ──────────────> [vetra front end] ──> VBF module (+ DCVBF)  ──┐
                               ├─ block 0 (C) ───> [presence] ─> [clang front end] ──> VBF module (+ RF*) ──┤
                               ├─ block 1 (Python) ─> [presence] ─> [python3 front end] ─> VBF module (+RF*)─┤ [vbf link]
                               └─ block n ...                                                              ──┘     │
                                                                                                                   ▼
                                       one canonical VBF/DCVBF module (PGLM, FTYP, FRIT, FPAY, EMHT)  ──> verify (check 19) ──> exec
```

## 22.1 Stages for a fused unit

| # | Stage | Input | Output | Class | Failure |
| :-: | :--- | :--- | :--- | :-: | :--- |
| P0 | split | unit bytes | Vetra source, list of blocks (form, props, text, span), block graph (`$import` edges) | COMPUTE | `ERR_TRANSLATE_BLOCK_*` |
| P1 | resolve | block graph | unit scope with fusion namespaces, init order, isolation classes | COMPUTE | scope, cycle, isolation errors |
| P2 | presence | each block's language | provider found, probed, pinned (Part 24) | ASYNC (process spawn) | `ERR_TRANSLATE_FRONTEND_*` |
| P3 | front end, per block | block text, props, pins | a VBF module for the block (functions, types, constants, FRIT/FPAY as needed) and the block's DCVBF records | ASYNC (worker pool, one block per worker, declaration at a time as Section 0) | `ERR_TRN_BLOCK_TYPE_ERROR`, `ERR_TRANSLATE_LOWERING_*` |
| P4 | boundary stubs | signatures at every cross-block edge | VBF stub functions (marshaling, `frt.enter`/`leave`, error conversion) added to the unit | COMPUTE | marshal errors |
| P5 | link | all block modules, the Vetra module, stubs | one canonical module (`vbf link`, [`../platform/vbf/16-libraries-modules-and-linking.md`](../platform/vbf/16-libraries-modules-and-linking.md) Section 6): types unified, constants merged, imports resolved, `PGLM` merged, renumbered | ASYNC | `ERR_TRANSLATE_LINK_*` |
| P6 | verify | module | check 1 to 19 at the safe level (canonical level in the compiler) | COMPUTE | `ERR_INTERP_BYTECODE_VERIFY` + cause |
| P7 | seal/recover | module | DCVBF sections attached or stripped by profile; seal if requested | COMPUTE | `DcvbfError` |
| P8 | lower/execute | module | per exec mode (Section 22.5) | ASYNC | as the VVM |

P3 for different blocks runs in parallel; P3 for a block never waits for another block's P3 (cross-block types are known from the **signature pass**: P3a reads declarations only, and P3b lowers bodies, so a body that calls another block's export needs only that export's signature).

## 22.2 Compiler path

`code -> vbf/dcvbf -> compiled code`: P0 to P7 produce the module; the compilation engine lowers it per target (ahead of time, `native` mode, [`../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md`](../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md) Section 1 path B) into one executable/library. Blocks of `jit_compile`/`ffi_direct` mode additionally carry their foreign object code (`FPAY` kind 0) or are linked as native libraries; `vm_bridge` blocks link the runtime-support imports and ship their payload; at run time the runtime is started lazily (Section 21.6 rule 3).

## 22.3 Interpreter path

`code -> vbf/dcvbf -> compiled code -> executed code`: the VBF module is loaded, verified, and run by the interpreter; hot functions (of Vetra or of any block lowered at L1/L2) are compiled by the tier-up lowering and installed (`tiered`). The compiled code **is** what executes: the "compiled code" step of the interpreter path is the tier-up code cache or the AOT output. Variant without VBF: `code -> compiled code -> executed code` is the **direct path** (Section 22.4), for latency-critical development loops.

## 22.4 Flags and profiles

| Flag / profile key | Values (default) | Effect |
| :--- | :--- | :--- |
| `--pivot=<p>` / `$pivot` | `vbf` (default), `direct`, `auto` | `vbf`: every block goes through VBF. `direct`: blocks of mode `jit_compile` or `ffi_direct` skip VBF: the foreign compiler output is linked as an object (no VBF function, no cross-language inlining, no DCVBF, no cross-ISA re-materialisation, `RFBL` row with flag direct path); `native_transpile` and `vm_bridge` blocks are **not** eligible and make `--pivot=direct` an error for the unit (`ERR_TRANSLATE_PIPELINE_MODE_CONFLICT`), never a silent fallback. `auto`: `direct` for a unit whose blocks are all eligible and no recovery requested, else `vbf`. |
| `--recover=<r>` / `$recover` | `none`, `dcvbf` (`dcvbf` in `$dev`, `none` in `$release`) | whether the foreign source records (`RFBL`, `RFMP`, `RFNM`, `RFRC`) are kept; `none` produces plain VBF. A sealed release keeps the records encrypted (recovery policy of [`../platform/dcvbf/10-recovery-authorization-rules.md`](../platform/dcvbf/10-recovery-authorization-rules.md)). |
| `--exec-mode=<m>` | `interpret`, `tiered`, `native`, `auto` (`auto`) | [`../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md`](../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md); applies **per module** (Section 22.5). |
| `--translate-all` | flag | run P0 to P7 ahead of time for every fused unit in the build graph (Section 10.1). |
| `--offline` | flag | Part 24.7: no network, only pinned local artifacts. |
| `--untrusted` | flag | blocks default to isolation class 3 or 4 and need `$cap` grants (Part 24). |

## 22.5 Execution modes per module

The exec modes `interpret`, `tiered`, `native`, `auto` of the VVM apply to **each module** of a program independently as resolved by `auto` (a program is a set of modules; the linked unit is one module). Fused-unit rules: (1) `native` requires every block of the module to be lowerable ahead of time: blocks at level L3 (sealed payload run by a runtime) make the module **ineligible** for `native` unless the runtime is linked into the executable (`vm_bridge` runtimes are linkable for CPython, V8-class, Julia, JVM, CLR; otherwise `auto` resolves to `tiered`, and an explicit `native` is `ERR_TRANSLATE_PIPELINE_MODE_CONFLICT` naming the block); (2) `interpret` never starts a foreign compiler (L1/L2 blocks are interpreted VBF; `jit_compile`/`ffi_direct` blocks need their object code in `FPAY` or an installed library); (3) the **equivalence rule** (VVM 37 Section 6) holds across modes: the same fused unit gives identical results in every mode that can run it; (4) `XMOD` hints (kind 44) work as for any module, with `hot` hints allowed on boundary stubs.

## 22.6 Per-block front ends and link passes

A front end of a block implements the **block front end contract**: (1) read the block text and properties, the pins and the unit signature table; (2) produce, for every entity of the block, a VBF function/global/type via the lowering table of its language (Part 23, Section 26.k.3) at the highest level the construct allows, never above the block's `$mode` limit; (3) produce the block's DCVBF records when recovery is on; (4) refuse (never guess) what the base subset excludes (`ERR_TRANSLATE_LOWERING_UNSUPPORTED`, `..._FORBIDDEN`, `..._TOO_DYNAMIC`). Link passes (P5, in order): (a) **type unification** (FTYP rows of equal origin unify nominal types: a C struct and its Rust `repr(C)` twin stay two nominal types unless the unit declares `$import_type`); (b) **constant and data merge** with dedup; (c) **import resolution**: block exports and `$import` edges to direct `call`s; remaining imports stay `IMPI` rows (including `NATIVE` runtime-support namespaces); (d) **boundary stub inlining** for Z-class edges (a Z/Z boundary compiles to a direct call with no stub); (e) **dead function removal** from the roots (export, entry, `KEEP`); (f) **weak/duplicate rules** of VBF link Section 6; (g) **renumbering** to canonical uids and rewriting `PGLM` block ranges, `FRIT`, `FTYP`; (h) **manifest merge** (`V19.33` checks pin agreement). DCVBF is merged by the id remap table (`RFBL` by block index).

## 22.7 DCVBF recovery keeps the foreign source

With recovery on, each block's front end emits `RFBL` (text, header, pins, hash), `RFMP` (function and instruction spans), `RFNM` (spelling, mangled name, scope), `RFRC` (construct records) next to the existing `RMAP`/`RNAM` rows of the Vetra part; a debugger shows the **foreign source line** for a frame inside a lowered block (span through `line_base`), `vetra recover` rebuilds the original fused unit text (Vetra parts by the recovery set, block parts from `RFBL`), and the idiom-preserving emitter (Part 25) uses the records. A block built through the direct path has an `RFBL` row (text, pins) but no `RFMP`.

## 22.8 Cache keys

```text
block_key   = SHA-256( "vetra.polyglot.block" || lang_id || dialect || normalised_text || canonical_props
                       || pin_digest(lang) || target_triple || runtime_support_table_version || vbf_version || vetrac_abi )
unit_key    = SHA-256( "vetra.polyglot.unit" || vetra_part_core_hash || [block_key ...] in block index order
                       || pivot || recover || exec_profile || vpi_content_hash_if_any )
```

`normalised_text` is the block text with LF line ends and one trailing LF removed; `canonical_props` is the property list in a fixed key order with defaults filled in; `pin_digest(lang)` is the SHA-256 of the language row of `PGLM` (tools, versions, hashes); no key contains a path, a time, a host name or an environment value. Cache entries live under `.cache/$translate/<unit_key>/` with the layout of Section 1.3 extended by `blocks/<block_key>/` (the block VBF module, `rf.bin` records, foreign object code, `MANIFEST.sha256`); a block entry is reusable by any unit with the same `block_key` (content addressed). A different pin digest, dialect, target or table version is a different key (no reuse across tool versions). An entry whose manifest hash fails is dropped and rebuilt (`ERR_TRN_CACHE_INTEGRITY`); a key that does not recompute from the entry's recorded inputs is `ERR_TRANSLATE_CACHE_KEY_MISMATCH`.

## 22.9 Determinism

The pipeline is a pure function of its inputs: same unit bytes, pin set, target and flags give the same module bytes (`core_hash` equal) on every machine (the foreign front ends are run with fixed flags: `--remap-path-prefix`, no timestamps, deterministic ordering of declarations, fixed locale `C`, `SOURCE_DATE_EPOCH` set to zero, hash seeds fixed (`PYTHONHASHSEED=0` where a runtime is used for parsing), threads limited to one worker per block). Two builds that differ are `ERR_TRANSLATE_NONDETERMINISTIC`. `vetra translate --verify-determinism` builds twice and compares (Part 30 backlog).

## 22.10 Equivalence of the paths

The VBF path, the direct path and the interpreter/tiered/native modes must agree on results for every unit that all of them can run; the conformance set of Part 28 (Section 28.2) runs each fused sample in `interpret`, `tiered`, `native` and (where eligible) `direct`, and compares output bytes. A difference is a release blocker (like the ABI corpus of Section 18.6).

---

# 23. FOREIGN CODE TO VBF / DCVBF (THE CONVERSION FORMAT)

Foreign code is converted **into** VBF function records and tables, one declaration at a time (Section 0), never through a retained foreign syntax tree. This part states the conversion format: which VBF constructs each language family lowers to, the extensions VBF needed (byte layouts in [`../platform/vbf/32-polyglot-sections-and-foreign-lowering.md`](../platform/vbf/32-polyglot-sections-and-foreign-lowering.md)), and the DCVBF recovery records per language (byte layouts in [`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md), style of RALT/RDER/RINS of docs 22 and 23 and the container-based transport of [`../platform/vbf/28-transport-over-the-value-container.md`](../platform/vbf/28-transport-over-the-value-container.md)).

## 23.1 Lowering levels and the universal rules

| Level | Name | Meaning | VBF form |
| :-: | :--- | :--- | :--- |
| L0 | `abi_stub` | the foreign code stays foreign object code; only its signature is known | a `NATIVE` or module import with `ABI_C`, an `FTYP` signature, a stub function; object code in `FPAY` kind 0 or an installed library |
| L1 | `typed_core` | the construct is lowered to VBF operations on VBF types | ordinary function bodies in `FLOW`, types in `TYPS`, constants in `CNST`/`DATA` |
| L2 | `runtime_assisted` | L1 plus calls to closed runtime-support functions for what has no VBF operation (managed allocation, string and collection operations, dynamic arithmetic, cascade resolution) | `call` to `NATIVE` imports `frt_<lang>_<name>`, rows of `FRIT` |
| L3 | `sealed_payload` | a residual construct kept as foreign code: precompiled by the pinned tool at build time, stored hash-addressed, run by the pinned runtime | `FPAY` row, `pay.run` by index, `FRIT` run entry; never from a string |

Universal rules (the base of every Section 26.k.3):

1. **No undefined behaviour in the result.** A source-language construct whose behaviour is undefined (C signed overflow, shifts by too much, null dereference, out-of-bounds, use after free, Fortran aliasing violations) is lowered to the VBF operation with a **defined** result: overflow-checked (`add.ovf.s`, trap) in `$dev`, wrapping (`add.wrap`, `-fwrapv` semantics) in `$release` unless the block says `$overflow <- trap`; indexing through `bounds` plus `gep.elem`; division by zero traps (`trap` reason of the VVM table); the choice is recorded per function in `RFRC` item `numeric_semantics`.
2. **Source semantics are made explicit.** Division and modulo signs (`sdiv`/`srem` for C, `sdiv.fl`/`srem.fl` for Python, Ruby, Julia `div`/`mod`), integer width and promotion (C integer promotions become explicit `sext`/`zext`/`trunc`), float evaluation (no `fast` contraction unless `$opt: fast` and the callers are not `$const_time`), string indexing unit (bytes, UTF-16 units, code points, grapheme-free), evaluation order inside expressions (fixed by the front end and emitted as a sequence of SSA values), short-circuit operators as branches.
3. **No unwinding across a block boundary.** Inside a block, exceptions lower to `invoke`/pad/`resume` (feature `EH`), panics to `trap` or `fresult`; at a boundary the stub converts to and from `fresult` (Section 7).
4. **Reflection and dynamic evaluation are refused**, not lowered (`ERR_TRANSLATE_LOWERING_FORBIDDEN`): `eval`, `exec`, `Function(...)`, `Class.forName`, `getattr` with a runtime name, `dlopen` with a runtime string, `require(variable)`, `import_module`, `send` with a computed name (Section 24 and each Section 26.k.7); static, compile-time-known uses are lowered (a `getattr(x, "name")` with a literal string is rewritten to the field access before lowering and recorded).
5. **Generics and templates are instantiated by the foreign front end** for the requested instantiations only; each instance is a separate function entity (`INST` rows); the generic text lives in DCVBF.
6. **Closed world.** Virtual dispatch and interface calls use a vtable from the unit's closed class hierarchy; a class loaded by name at run time does not exist.
7. **Determinism.** The lowering is a function of the block text, pins, target and flags; entity discovery order is the order of declaration in the block text.

## 23.2 Lowering by language family

### 23.2.1 C-like (C, C++; the C ABI core also of Zig and Fortran)

| Source construct | VBF form |
| :--- | :--- |
| scalar types | `int` of the target ABI width (read from the foreign compiler for the target triple, Section 18.3 item 11), `float` kinds, `ptr` (tier 2) |
| pointers, arrays | `ptr` plus `gep.elem`/`gep.byte`; arrays decay as in the source; `restrict` -> `noalias` memory flag, `volatile` -> `volatile` flag, `const` is checked at the boundary only |
| struct, union, enum, bit-fields | `struct` entry with layout 1 (`@repr(C)`) and `NOMINAL`, `union` entry, enum = underlying `int`; bit-fields lower to accessor functions with explicit shifts and masks over the foreign allocation unit (layout from the foreign compiler, Section 4.3) |
| functions, calls | local function entity (Vetra convention) or `ABI_C` for exported/imported symbols; direct `call`, indirect `call.ind`/`faddr`; variadic `fnvar` (C ABI only); `static inline` functions are lowered per use only if called |
| control flow | block graph with block parameters; `switch` -> `switch` terminator; `goto` is a plain `br` (a goto into a different scope or computed goto is refused); `setjmp`/`longjmp` refused |
| preprocessor | expanded by the foreign front end; each function records its macro expansion origin in `RFRC` item `macro_expansion` |
| C++ templates and classes | requested instantiations as functions; classes as `struct` with a vtable pointer first when virtual; constructors/destructors as functions called at scope exits (`invoke` pads for destructors on exception paths when exceptions are enabled inside the block); RTTI and exceptions across the boundary refused |
| inline assembly, intrinsics | refused at L1; vector intrinsics map to VBF vector operations when a one-to-one portable form exists, else refused |

### 23.2.2 Managed/object (Java, C#)

| Source construct | VBF form |
| :--- | :--- |
| primitives | `int`/`float` of the language width; `boolean` `i8`; `char` `i16` |
| objects, arrays | an object is a `struct` (header word with the class id, then fields) in a runtime-managed arena addressed by `ptr` tier 2; arrays are `struct { i32 length; elements }`; allocation by `frt_<lang>_new` |
| virtual and interface calls | vtable of the closed hierarchy, `call.ind`; `instanceof`/`checkcast` compare class ids |
| exceptions | exception table rows -> `invoke` with pads; `throw` -> `resume`; class dispatch by `exc.class` |
| GC and ownership | the arena is collected by the runtime-support collector (`frt_<lang>_gc_*`, safepoints from `frt.poll`); objects lent to Vetra are class H handles (`fhandle`), pinned by `frt_<lang>_handle_pin`; finalizers are never run |
| generics | Java erasure (no reified generics); C# generics instantiated per value-type arguments, shared for references |
| delegates, lambdas, streams | closures as `fclosure` rows; streams and LINQ only the closed vendored subset (Section 26.3.1, 26.4.1) |
| reflection, dynamic loading, serialization | refused (PGX-2, PGX-3, PGX-10) |

### 23.2.3 Systems (Rust, Zig, Go)

| Source construct | VBF form |
| :--- | :--- |
| ownership and borrows | already checked by the foreign front end; the lowered code keeps no ownership metadata except `RFRC` `intent_flags`; `Drop` and `defer` become calls at scope exits (and on pad paths) |
| enums with payload, `Option`, `Result` | tagged `struct`/`union` with the niche rule recorded in `FTYP` `foption`; matches lower to `switch` on the tag |
| traits, interfaces, dyn | static dispatch monomorphised; `dyn Trait` and Go interfaces as `fdyn` (data pointer plus vtable) |
| panics | `trap` (reason class of the VVM table) or `fresult` per block property `$panic <- trap | result`; `catch_unwind`/`recover` inside a block lowered to pads |
| slices, strings | `fslice`/`fstr` rows: `struct { ptr, intptr }` |
| goroutines, channels, select | `routine.spawn`, `chan.send`/`chan.recv` (PENDING R8-VBF-13), `select` as a polling `switch` over ready flags with the fairness rule of the runtime support |
| `comptime` (Zig), `const fn`/macros (Rust) | evaluated by the foreign front end; only the residue is lowered |
| `unsafe`, raw pointers | lowered as pointers; the block is class 1 isolation at least; `$unsafe` required at the Vetra call site as for `jit_compile` |

### 23.2.4 Dynamic (JavaScript, Python, Ruby, Perl, R, Julia)

| Source construct | VBF form |
| :--- | :--- |
| typed subset | locals, numeric loops, typed containers lowered at L1/L2 by static inference from annotations, literals and the unit's signatures; `$int_width` (default 64, checked) for unbounded integers |
| dynamic values | no boxed `any` is lowered; a value of unknown type is REFUSED at L1/L2 and, if the construct is wanted, kept at **L3** (the whole function becomes a sealed payload run by the pinned runtime) and only under `$mode: vm_bridge` (otherwise `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`) |
| containers | `list[T]` -> `(ptr, len, cap)` struct, `dict[K, V]` -> SwissTable struct of `$std::collections`, `Map`/`Set`/`Array` likewise; iteration order is the language's (insertion order for Python/JS/Ruby Hash) |
| closures, generators, async | closure = `fclosure` (`fn`, env box); generator/coroutine = state struct plus resume function with `GRPH` rows when an enum-driven loop is the source form; `async`/`await` -> `async.spawn`/`async.await` |
| dispatch | method calls on classes of the closed hierarchy by vtable; duck typing on unknown receivers REFUSED (L3 or error) |
| contexts and NA (Perl scalar/list context, R `NA`) | made explicit: context is a static parameter of the call, `NA` is a tagged scalar (`fscalar` repr plus mask) |
| module top level, imports | init phase only; `import` of a module by static name from the allow-list; no import by runtime name |

### 23.2.5 Markup and style (HTML, CSS)

HTML lowers to a **constant tree** (element kinds, attributes, text) in `DATA` plus generated `emit` and `serialize` functions; CSS to **constant rule tables** (selector programs, specificity, declarations in source order) plus the closed cascade resolver `frt_css_resolve` at L2. Neither has control flow, so neither has VBF function bodies beyond generated accessors; `script`/`style` elements inside HTML are separate blocks of their own language in the fused unit (Section 26.9, 26.10); inline event-handler attributes and `javascript:` URLs are refused (PGX-1).

### 23.2.6 Assembly-like (WebAssembly)

A wasm function body maps op by op: structured control (`block`, `loop`, `if`, `br`, `br_if`, `br_table`) to a block graph (`br_table` to `switch`), locals to SSA values with block parameters, linear memory to a `ptr` range with `bounds` against the memory size, `i32`/`i64`/`f32`/`f64`/`v128` to the VBF types, traps to the VVM trap reasons, imports to `FRIT`/capability-checked natives, tables and `call_indirect` to a closed function table (`call.ind` with a type check), exceptions (`try`/`catch`) to `invoke` pads when the proposal is enabled. Because wasm already has structured control flow and a defined semantics, the lowering is one-to-one and the reverse emission (Section 25) is exact.

### 23.2.7 Fortran array semantics

Arrays carry **descriptors** (`farray_f`: data pointer, rank, per-dimension lower bound, extent and stride) with **column-major** order; assumed-shape and explicit-shape dummies lower to descriptor parameters; `intent(in)` to a borrowed view, `intent(out)`/`inout` to a `&mut` view; array expressions and elemental procedures lower to loops in column-major order (iteration order fixed, so reductions are reproducible); `do concurrent` to independent iterations marked for the vector/parallel lowering; aliasing rules of the language (no dummy overlap) become `noalias` flags checked at the boundary (violations are refused, not assumed); `COMMON` blocks and `EQUIVALENCE` are refused in the base; `stop`/`error stop` become traps.

## 23.3 VBF extensions required (summary)

| Need | Extension | Where |
| :--- | :--- | :--- |
| which language, tool and block produced which entities | section `PGLM` (kind 17), feature `POLY` (bit 18) | VBF 32 Section 3 |
| foreign types and marshal class | section `FTYP` (kind 18), no new `TYPS` tag | VBF 32 Section 4 |
| closed runtime-support functions | `NATIVE` import namespaces `0x46525400 + lang_id`, section `FRIT` (kind 19) | VBF 32 Section 5 |
| residual foreign units | section `FPAY` (kind 20), operation `pay.run` | VBF 32 Section 6, 8 |
| emission hints | section `EMHT` (kind 45, non-core) | VBF 32 Section 7 |
| foreign runtime attachment | operations `frt.enter`, `frt.leave`, `frt.poll` | VBF 32 Section 8 |
| foreign exception dispatch | operation `exc.class` over the existing `EH` operations | VBF 32 Section 8 |
| calling conventions | `ABI_C` entity flag, no new convention | VBF 32 Section 9 |
| GC and ownership | `fhandle` rows, retain/release `FRIT` entries, `vmem.pin`/`unpin` | VBF 32 Section 9 |
| async/await | existing `async.*`, `routine.*`, `chan.*`, `GRPH` | VBF 32 Section 9 |
| generics/templates | existing `INST` plus DCVBF `RINS` | VBF 32 Section 9 |
| dynamic dispatch | vtable arrays plus `call.ind`; no new operation | VBF 32 Section 9 |
| reflection | none (refused; verifier rule `V19.32`) | VBF 32 Section 11 |
| verifier | check 19 `polyglot`, rules `V19.01` to `V19.36` | VBF 32 Section 11 |

## 23.3.1 Exceptions and unwinding (encoding summary)

| Source | Inside a block | At a boundary |
| :--- | :--- | :--- |
| C++ exceptions, Java/C# `try`, Python/Ruby/JS `raise`/`throw`, Perl `die`, R `stop`, Julia `throw` | `invoke` with a pad; class id by `exc.class`; `resume` to continue unwinding | `fresult` `Err(ForeignError)` with class name and message strings from the closed class table (no stack walk by name) |
| Rust panic, Go panic | `trap` or pad per `$panic` | `Err` or abort by property; never an unwind into another language |
| C `errno`/return codes | ordinary values | unchanged |
| wasm trap | VVM trap reason | `ERR_TRN_FOREIGN_CRASH` for class 4, or `Err` for a declared trap kind |

## 23.4 DCVBF recovery records per language

Each block's front end writes, when recovery is on: `RFBL` (block text, header, pins), `RFMP` (spans), `RFNM` (spelling, mangled name, scope, visibility), `RFRC` (construct records; common items `0x00` to `0x0D` of [`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md) Section 8). Per-language items (`0x20` and above) the front ends emit:

| Language | Items (`RFRC` item byte: meaning) |
| :--- | :--- |
| C, C++ | `0x20` preprocessor include list; `0x21` `#define` constant spelling; `0x22` typedef chain; `0x23` template instantiation text (C++); `0x24` `goto` label names; `0x25` `static`/`inline` storage spelling |
| C#, Java | `0x20` annotation/attribute list; `0x21` checked exception list (Java `throws`); `0x22` generic parameter spelling and erasure; `0x23` access modifiers; `0x24` lambda or delegate form; `0x25` try-with-resources / `using` scope |
| Rust, Zig, Go | `0x20` derive and attribute list (Rust); `0x21` lifetime annotations text; `0x22` `defer` order (Go, Zig); `0x23` `comptime` evaluation record (Zig); `0x24` receiver form (method set); `0x25` `unsafe` region |
| JavaScript, TypeScript | `0x20` declaration kind (`var`/`let`/`const`); `0x21` arrow versus function form; `0x22` TypeScript declared type text; `0x23` module import/export form; `0x24` optional chaining and nullish forms |
| Python, Ruby, Perl, R, Julia | `0x20` decorator or macro list; `0x21` comprehension/block form; `0x22` string prefix and quote form; `0x23` docstring/POD text; `0x24` Perl context and sigil record; `0x25` R `NA` handling and 1-based flag; `0x26` Julia method signature specialisation text |
| HTML, CSS | `0x20` attribute order and quoting; `0x21` whitespace and comment trivia anchors; `0x22` CSS rule order and `!important` flags; `0x23` selector spelling |
| WebAssembly | `0x20` text-form names (`$id`) of functions, locals and labels; `0x21` folded versus linear instruction form; `0x22` custom name section |
| Fortran | `0x20` `intent` and `optional` of dummies; `0x21` array spec spelling; `0x22` `implicit none` and kind spellings; `0x23` fixed versus free form |

## 23.5 Conformance matrix (lowering)

Cells give the maximum level that a base-version construct reaches (`-` = refused in the base). Detailed per-construct tables are in Section 26.k.1.

| Language | Scalars/control | Aggregates | Strings | Collections | Exceptions | Concurrency | Generics | Dyn dispatch | Reflection |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| C | L1 | L1 | L1 | L1 (arrays) | - (setjmp) | L1 (atomics) | - | L1 (fn ptr) | - |
| C++ | L1 | L1 | L1 | L1 (instances) | L1 inside block | L1 | L1 (instances) | L1 | - |
| C# | L1 | L2 | L2 | L2 | L1 | L2 | L1 | L2 | - |
| Java | L1 | L2 | L2 | L2 | L1 | L2 | L1 (erasure) | L2 | - |
| Rust | L1 | L1 | L1 | L1 | L1 (panic as trap) | L2 | L1 | L1 | - |
| Go | L1 | L1 | L1 | L2 | L1 | L2 | L1 | L1 | - |
| JavaScript | L1 | L2 | L2 | L2 | L2 | L2 | n/a | L2 | - |
| TypeScript | L1 | L2 | L2 | L2 | L2 | L2 | erased | L2 | - |
| HTML | n/a | L1 (const tree) | L1 | n/a | n/a | n/a | n/a | n/a | - |
| CSS | n/a | L1 (tables) | L1 | n/a | n/a | n/a | n/a | n/a | - |
| WebAssembly | L1 | L1 | L1 | L1 | L1 | L1 | n/a | L1 (table) | - |
| Python | L1 | L2 | L2 | L2 | L2 | L2 | L1 | L2 | - (L3 only vetted) |
| R | L1 | L2 | L2 | L2 | L2 | - | n/a | L2 | - |
| Ruby | L1 | L2 | L2 | L2 | L2 | L2 | n/a | L2 | - |
| Perl | L1 | L2 | L2 | L2 | L2 | - | n/a | L2 | - |
| Zig | L1 | L1 | L1 | L1 | L1 (error unions) | L1 | L1 (comptime residue) | L1 | - |
| Julia | L1 | L2 | L2 | L2 | L2 | L2 | L1 (specialisation) | L1 | - |
| Fortran | L1 | L1 (descriptors) | L1 | L1 (arrays) | - | L1 | n/a | L1 | - |

---

# 24. PRESENCE RULE AND THE CLOSED PROVIDER TABLE

## 24.1 The rule

**The translational engine translates a foreign language only if that language's compiler, interpreter or front end is present**: installed, discovered through the closed provider table, and verified against the hash/version pin. If it is not present the engine **throws a defined error and stops that translation**; it never falls back silently to another tool, another mode, another version, a "best effort" parse, a cached result for a different tool version, or an emulation. Specifically forbidden fallbacks: switching `$mode` (Section 3.1 rule), using another provider of the same language that the pin does not name (`clang` absent does not mean `gcc` is tried unless the pin set lists both), skipping a block, treating a block as comment text, and running the block in a different isolation class.

The rule applies to every path that lowers or runs foreign code: descriptor imports (Section 2), fused blocks (Part 21), cross-conversion (Section 15), recovery recompile checks ([`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md) Section 7), differential tests. It does **not** apply to VBF that already contains the lowered code of a block: a module that was built with the tool runs without the tool unless it holds L3 payloads whose runtime must be present (the runtime is then a provider too, `role` runtime).

## 24.2 The closed provider table

The table is part of the toolchain build (a constant, compiled in): it is **not** read from the environment, from the unit, or from a file at run time; the unit cannot add a row. Memory-safety 18.11 rules apply: MSX-7 (a configuration value is an inert string, never used to select a type, function or library by name; here: never used to select a *provider*), MSX-8 (helpers are started from an argument vector with an explicit environment), MSX-9 (no network or file lookup as a side effect of probing).

| `tool_id` | Provider | Languages | Role | Probe argument vector (version) | Version pattern (host example) | Minimum | Host status |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `clang` | c, cpp (driver `clang++`), also cuda-like and wasm32 target objects | front end, compiler | `["clang", "--version"]` | `clang version 21.1.8` (Ubuntu build string) | 17.0 | present, 21.1.8 |
| 2 | `gcc` | c | compiler (second provider) | `["gcc", "--version"]` | `gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0` | 12.0 | present, 15.2.0 |
| 3 | `gxx` | cpp | compiler (second provider) | `["g++", "--version"]` | `g++ (Ubuntu 15.2.0-16ubuntu1) 15.2.0` | 12.0 | present, 15.2.0 |
| 4 | `rustc` | rust | front end, compiler | `["rustc", "--version"]` | `rustc 1.98.1 (48a229cea 2026-09-01)` | 1.78 | present, 1.98.1 |
| 5 | `go_tool` | go | front end, compiler | `["go", "version"]` | `go version go1.26.8 linux/amd64` | 1.22 | present, go1.26.8 |
| 6 | `javac` | java | front end | `["javac", "-version"]` | `javac 25.0.5.1` | 21 | present, 25.0.5.1 |
| 7 | `java_vm` | java | runtime (`vm_bridge`) | `["java", "-version"]` (stderr) | `openjdk version "25.0.5.1"` | 21 | present with the JDK |
| 8 | `node` | js, ts (as runtime of `tsc`) | front end, runtime | `["node", "--version"]` | `v24.21.0` | 20 | present, v24.21.0 |
| 9 | `python3` | python | front end, runtime | `["python3", "--version"]` | `Python 3.14.4` | 3.12 | present, 3.14.4 |
| 10 | `perl` | perl | front end, runtime | `["perl", "-e", "print $^V"]` is **not** used (a string program, PGX-1); the probe is `["perl", "-V:version"]` | `version='5.40.1';` | 5.36 | present, v5.40.1 |
| 11 | `ruby` | ruby | front end, runtime | `["ruby", "--version"]` | `ruby 3.3.x` | 3.3 | not installed on the dev host |
| 12 | `rscript` | r (executable `Rscript`) | front end, runtime | `["Rscript", "--version"]` | `R scripting front-end version 4.x` | 4.3 | not installed on the dev host |
| 13 | `julia_vm` | julia | front end, runtime | `["julia", "--version"]` | `julia version 1.x` | 1.10 | not installed on the dev host |
| 14 | `zig` | zig | front end, compiler | `["zig", "version"]` | `0.13.x` or later | 0.13 | not installed on the dev host |
| 15 | `gfortran` | fortran | front end, compiler | `["gfortran", "--version"]` | `GNU Fortran ... 15.x` | 12.0 | not installed on the dev host |
| 16 | `flang` | fortran | front end (second provider) | `["flang-new", "--version"]` | `flang version ...` | 18 | not installed on the dev host |
| 17 | `dotnet_sdk` | csharp | front end, compiler | `["dotnet", "--version"]` | `8.x` or later | 8.0 | not installed on the dev host |
| 18 | `tsc` | ts | front end | `["tsc", "--version"]` | `Version 5.x` | 5.0 | not installed on the dev host |
| 19 | `wasm_ld` | wasm (and C/Rust/Zig to wasm link) | linker | `["wasm-ld", "--version"]` | `LLD 21.x (compatible with GNU linkers)` | 17 | not installed on the dev host |
| 20 | `wasmtime` | wasm | runtime, validator, text converter | `["wasmtime", "--version"]` | `wasmtime 2x.x.x` | 20 | not installed on the dev host |
| 21 | `wasm_opt` | wasm | optimiser (optional, off by default) | `["wasm-opt", "--version"]` | `wasm-opt version 1xx` | 116 | not installed on the dev host |
| 22 | `builtin_markup` | html, css | front end, resolver (built into the Vetra toolchain) | the toolchain's own `["vetrac", "provider", "probe", "builtin_markup"]` (spelling PENDING R15-POLY-07) | `html=<snapshot>; css=<snapshot>` | the toolchain release | present with `vetrac` |

Rows `23` to `127` are reserved for extended providers (Part 27); a provider can serve several languages, a language can have several providers; **which providers are acceptable for a language and in which order they are tried is fixed by the pin set (Section 24.5), not by availability**. Probe vectors never contain a string program; stderr/stdout of a probe is parsed with the fixed pattern of its row and bounded to 4 KiB.

**Add-only note (GPU providers, 2026-11-21).** Rows `23` to `51` are **assigned** by Part 32.2 (`nvcc`, `nvrtc`, `ptxas`, `cuobjdump`, `nvdisasm`, `cuda_driver`, `hipcc`, `hip_runtime`, `icpx`, `level_zero_loader`, `opencl_icd`, `glslang`, `spirv_as`, `spirv_val`, `spirv_dis`, `spirv_opt`, `naga`, `tint`, `dxc`, `metal_tool`, `metallib_tool`, `metal_framework`, `vulkan_loader`, `webgpu_impl`, `llvm_spirv`, `ocloc`, `triton_compiler`, `rust_gpu_backend`, `cuda_oxide`); rows `52` to `127` stay reserved. Runtime-library providers (drivers, loaders) are discovered through `lib_roots` and probed by the toolchain's own probe (Section 32.1). The `clang` row `1` also serves `cuda`, `hip`, `opencl_c` and `amdgcn` (device-only on the dev host).

## 24.3 Discovery

1. **Search roots** are a list in the pin file or in the toolchain configuration (`tool_roots`, absolute directories, default: the directories named by the platform's standard tool locations of the install layout (`/usr/bin`, `/usr/local/bin`, the Vetra tool directory)); the environment `PATH` is **not** consulted unless the configuration lists `path_env: true`; no other environment variable chooses a tool (`CC`, `CXX`, `JAVA_HOME` are inert strings, MSX-7).
2. For each provider the engine builds the candidate path **root + the provider's fixed executable names** (`clang`, `clang-21` is *not* guessed: version-suffixed names appear only as explicit `names` of the pin entry); a candidate must be a regular file with the execute bit, resolved with `realpath`, not writable by group/other (policy `tool_perm`), owned by root or the current user.
3. A provider is **discovered** when exactly one candidate satisfies Section 24.4 and 24.5; with several candidates the one the pin names by hash wins, otherwise the first root in order that passes; ambiguity without a pin is accepted only in `$dev` and logged.
4. Discovery is cached for the process (keyed by provider and root list); a changed executable (`mtime`, size, inode) is re-probed.

## 24.4 Version and capability probing

| Step | Rule | Failure |
| :-: | :--- | :--- |
| V1 | run the probe vector with an explicit environment (`LC_ALL=C`, empty `PATH`, no network), 5 s timeout, output bounded to 4 KiB, no shell | `ERR_TRANSLATE_FRONTEND_PROBE_FAILED` (spawn failed, timeout, garbage) |
| V2 | parse the version with the row's pattern; compare with the pin range and the table minimum | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` |
| V3 | capability probes for the block: language standard flag accepted (`-std=c17`), target triple supported (`--target`), `-fsyntax-only` on a built-in probe file (a **pinned probe source of the toolchain**, never user text, for example `int probe(void){return 0;}`), `rustc --print target-list` contains the target, `python3` can import the allow-listed `ast` module (checked by a pinned probe **file**, not by `-c`) | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` naming the capability |
| V4 | record the probe results (provider, path, version string, capability bits, hash) in the translation report and in the cache key via the pin digest | - |

## 24.5 Hash pinning and the pin file

The **pin file** (`translate.pins`, at the unit's project root, text, one table; its own SHA-256 is recorded in the build manifest) lists, per language, the acceptable providers in order with: `names` (executable names), `version` (exact or range), `sha256` (hash of the executable image or of the provider's distribution archive) and the `hash_policy` of the VBF registry (`0` exact hash, `1` range only, `2` exact version and hash).

```text
# translate.pins (one row per provider entry; fields separated by spaces; comments start with #)
lang c      provider clang    names clang       version 21.1.8  sha256 89de05502b264b9959ba5499c56e2573b285f27b36b61edee21cbe92c1419e19 policy 2
lang c      provider gcc      names gcc         version >=12    policy 1
lang rust   provider rustc    names rustc       version >=1.78  policy 1
lang python provider python3  names python3     version >=3.12  policy 1
lang java   provider javac    names javac       version >=21    policy 1
```

Rules: (1) `policy 0` and `2` verify the SHA-256 of the executable before the first use in a process (`ERR_TRANSLATE_FRONTEND_HASH_MISMATCH`); a **release build** requires policy 0 or 2 for every provider it uses (`ERR_TRANSLATE_PIN_FILE_INVALID` otherwise, since a range is not reproducible); (2) a malformed row, an unknown provider name, a provider that does not serve the language, or a duplicate is `ERR_TRANSLATE_PIN_FILE_INVALID` and a provider name that is not in the closed table is `ERR_TRANSLATE_PROVIDER_NOT_IN_TABLE`; (3) pins are copied into `PGLM` (VBF 32 Section 3) so a module records exactly which tool versions produced it; (4) `vetra translate --pin-update` writes a pin file from the currently discovered tools (a human reviews and commits it; the tool never changes pins silently); (5) a block's `$pin` property selects a named pin set of the file; without it the unit's default set applies.

## 24.6 The error and its diagnostic

```text
error[ERR_TRANSLATE_FRONTEND_MISSING]: no front end for language "ruby" (block rb_report, unit.vtra:21:5)
  expected provider : ruby (tool_id 11), version >=3.3, hash policy 1   [translate.pins:4]
  search roots      : /usr/bin, /usr/local/bin, /opt/vetra/tools          [no PATH lookup]
  probe results     : /usr/bin/ruby            not found
                      /usr/local/bin/ruby      not found
                      /opt/vetra/tools/ruby    not found
  note              : the translational engine never falls back to another tool or mode
  help              : install ruby 3.3 or newer, then run `vetra translate --pin-update`; for an air-gapped host see Section 24.7
```

The diagnostic names the language, the block, the expected provider and version from the pin, every candidate path and its probe result (not found, not executable, wrong permissions, version string and why unsupported, hash computed vs pinned), and the pin file line; it contains no environment values and no host name. Variants: `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` (found version, required range), `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` (computed and pinned hash), `ERR_TRANSLATE_FRONTEND_PROBE_FAILED` (command, exit status, first 256 bytes of output, escaped), `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` (capability and probe file). In descriptor imports (Section 2) the outer error is `ERR_TRN_TOOLCHAIN_MISSING` with this error as its cause. Exit status of `vetra` for presence errors is the compile-class failure status (`1`); `--keep-going` collects all missing providers of the build graph and reports them together before stopping.

## 24.7 Offline and air-gapped behaviour

| Item | Rule |
| :--- | :--- |
| network | the engine never downloads a tool, a crate, a package, a header set or a runtime; `--offline` (and any host without network) changes nothing about the rule, it only forbids the build system's remote CAS and package fetch |
| vendored inputs | crates, Python packages, Java jars, npm packages and Julia packages a block imports must be **vendored** under the unit's `vendor/` tree with their hashes in the pin file (`lang rust provider rustc vendor vendor/rust sha256 ...`); an import that needs a fetch is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` naming the artifact |
| cache | a cache entry made with pinned tool X is reusable offline (the key contains the pin digest); a missing tool does not invalidate a cached VBF module: a module whose block entries are all cached and which has no L3/`vm_bridge` payload **does not need the tool to be present** to be built again from cache (presence is checked only when a cache miss needs the tool) |
| air-gapped install | a **tool bundle** (a directory with the executables, their `sha256` list and the pin file) is copied to the host; `vetra translate --pin-update --from <bundle>` verifies hashes against the bundle's signed list (seal set) and writes the pin file; no other action is needed |
| probes | never need network; a probe that tries to resolve a host name is a probe failure |

## 24.8 Exploit-class rules for this engine (memory-safety 18.11 mapping)

| Rule | Statement | Closes |
| :-: | :--- | :--- |
| PGX-1 | no string is evaluated as code in any front end or probe (`eval`, `exec`, `Function`, `-c`/`-e` program strings, shell strings); sources reach tools as files in a private read-only directory | Log4Shell/Shellshock class (18.11.2) |
| PGX-2 | no reflection or lookup by a runtime-supplied name; the verifier rule `V19.32` checks the lowered code | 18.11.3 |
| PGX-3 | no dynamic loading by runtime string (`dlopen`, `LoadLibrary`, `Class.forName`, `require(var)`, `importlib`, `plugin.Open`); libraries are named statically in the unit and resolved at link time | 18.11.3 |
| PGX-4 | the provider table is closed; no runtime-string provider selection; a unit cannot name an executable path | 18.11.2, 18.11.6 |
| PGX-5 | tools and payloads are hash-pinned and verified before use; release builds require exact pins | 18.11.6 (trusting trust: pins + the diverse-compiler check of Section 19.2 for the ABI corpus) |
| PGX-6 | helper processes are started from an argument vector with an explicit environment (MSX-8) | 18.11.2 |
| PGX-7 | front ends run with no network access and a read-only view of the unit tree and vendor tree (sandboxed spawn: namespaces/`landlock`/`seccomp` where available, else refused under `--untrusted`) | 18.11.5 |
| PGX-8 | every input is bounded: block text 4 MiB, 4096 blocks, probe output 4 KiB, time limit per front end (default 60 s), memory limit per front end (default 2 GiB), all checked before allocation (MSX-1 style) | 18.11.1, 18.11.4 |
| PGX-9 | foreign runtimes are sandboxed by isolation class and capabilities (`$cap`); wasm capability list empty by default | 18.11.5 |
| PGX-10 | no insecure deserialization: pickle, marshal, Java serialization, `BinaryFormatter`, Ruby `Marshal.load`, Perl `Storable::thaw`, R `readRDS` of untrusted bytes, YAML unsafe load are refused as inputs and as constructs (the `StoreSandboxPolicy` of Section 16.1 for the allowed formats) | 18.11.3 |
| PGX-11 | no implicit execution on import: module-level code of a block runs only in the init phase, only for allow-listed modules of the block's language section, with the block's capabilities | 18.11.3 |

## 24.9 Tests for the presence rule

| Test id | Setup | Expected |
| :--- | :--- | :--- |
| `presence_missing_provider_errors` | pin names `ruby`, no ruby in the roots | `ERR_TRANSLATE_FRONTEND_MISSING`, diagnostic lists the roots |
| `presence_no_silent_fallback_gcc_for_clang` | pin lists only `clang`, `clang` hidden, `gcc` present | `ERR_TRANSLATE_FRONTEND_MISSING` (gcc is not tried) |
| `presence_version_too_old` | provider reports a version below the minimum | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` |
| `presence_hash_mismatch` | executable replaced after pinning | `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| `presence_probe_garbage` | provider prints a banner that does not match the pattern | `ERR_TRANSLATE_FRONTEND_PROBE_FAILED` |
| `presence_unknown_provider_name` | pin names `my_clang` | `ERR_TRANSLATE_PROVIDER_NOT_IN_TABLE` |
| `presence_environment_ignored` | `CC=/tmp/evil` set | ignored (inert string); discovery unchanged |
| `presence_cached_module_no_tool` | all block entries cached, tool removed | build succeeds from cache; a changed block text fails with `ERR_TRANSLATE_FRONTEND_MISSING` |
| `presence_offline_vendor_missing` | block imports a crate absent from `vendor/` | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| `presence_host_toolchains` | on the dev host | clang 21.1.8, gcc 15.2.0, g++ 15.2.0, rustc 1.98.1, go1.26.8, javac 25.0.5.1, node v24.21.0, python3 3.14.4, perl 5.40.1 discovered; ruby, Rscript, julia, zig, gfortran, dotnet, tsc, wasm-ld, wasmtime, wasm-opt absent (those languages report the error) |
| `presence_gpu_host_toolchains` (add-only) | on the dev host | see Section 38.6: clang serves the `nvptx64`, `spirv64` and `amdgcn` targets (real); no GPU provider chain is complete; GPU language blocks report `ERR_TRANSLATE_FRONTEND_MISSING` |

---

# 25. REVERSE DIRECTION: VETRA AND FUSED CODE TO OTHER LANGUAGES

Pure Vetra code or fused code is compilable into other languages' source. VBF and DCVBF are tables, so a **table-driven emitter per target language** is possible: VBF to target-language source through **emission tables** (mapping tables from VBF operations, types and control flow to source templates). This extends Section 15.1 pathway 2 (which lists the targets) with the model and the guarantees. The table format, the control flow recovery and the shim rules are normative in [`../platform/vbf/34-emission-tables-and-structured-control-flow.md`](../platform/vbf/34-emission-tables-and-structured-control-flow.md); this part is the engine view.

## 25.1 Emitter model

```text
 VBF module (+ optional DCVBF) ──> per function: block graph ──> structured tree ──> templates ──> source text
                                                    (relooper)        (emission table)      + prelude of lowering shims
```

One function at a time, streaming, deterministic. Inputs: the module, the **emission table** of the target (a member of the closed set compiled into the toolchain), an **emission profile**, optional recovery records. Outputs: source files of the target language (a library or program), a prelude of shims, an optional header/stub file (`.h`, `.pyi`, `.d.ts`) and a report. API: `$std::translate::emit_source(module, TranslateTargetLang, EmitOptions)` extends Section 15.2 (`EmitOptions`: `profile`, `strict`, `idiom`, `split_limit`, `reloop_limit`, `names <- recovered | generated`); the facade rules of Section 15.2 apply.

## 25.2 Emission tables (per target)

A table has: **type rows** (VBF int/float/ptr/vec/struct/array/function types to target types), **operation rows** (each VBF operation to an expression or statement template, precedence, required shims), **control flow rows** (the structured constructs the target has), **naming rules**, **profile rows**, **idiom rows**, **residual rows**. Placeholders are inert text, no evaluation, no conditionals ([`../platform/vbf/34-emission-tables-and-structured-control-flow.md`](../platform/vbf/34-emission-tables-and-structured-control-flow.md) Section 3). A table is verified before use (Section 8 of that file); an unverified table (toolchain absent) is usable only in profile `lenient`/`readable`, never `strict`.

## 25.3 Structured control flow recovery (the relooper problem)

Goto-free targets (JavaScript, TypeScript, Python, Go without labelled gotos, Java, C#, Rust, Ruby, Perl, R, Julia, Zig, wasm structured control flow, structured Fortran) need `if`/`loop`/`switch`/`break`/`continue` from the block graph. The normative algorithm (dominators and loop forest; structuring of sequence, conditional, switch, loop, early exit; block parameters as locals with parallel-copy resolution; multi-level exits by labelled `break` or loop-with-state; **irreducible regions by the dispatch-loop form** or bounded node splitting; exceptions by `try`/result values; tail calls) is in VBF 34 Section 4. Properties: linear time in blocks plus edges, no duplication unless the profile allows splitting (`split_limit`, default 2), always semantically equal to the block graph; targets that have `goto` (C, C++, Go labels, Fortran, assembly-like text) may keep irreducible regions as `goto` (`HAS_GOTO`), the `readable` profile still prefers structured output.

## 25.4 Lowering shims and runtime support

A **lowering shim** is a small target-language function that implements one VBF semantic the target lacks (checked or wrapping arithmetic on a different width, floor division, saturating arithmetic, 64-bit integers on number-only targets, linear memory emulation for `load`/`store`/`gep`, `fcmp` NaN predicates, the `fresult` error convention, `ct.select`/`mem.wipe` where constant-time is representable). Shims are rows of the table, emitted once in a prelude, topologically ordered, never I/O or evaluation; their semantics are exactly the VBF operation's (tested against vectors). A larger **runtime-support library** (`libvetra_rt` of Section 15.1) exists for `$vmem` tiers, `$stmac`, `$tc` pipelines and async; a target that cannot host it makes those constructs residual.

## 25.5 New terms of the reverse direction

| Term | Definition |
| :--- | :--- |
| **emission table** | per-target data file (`.vemt`) of rows mapping VBF to source templates |
| **emission profile** | named bundle of emitter choices: `compact`, `readable` (default), `idiom`, `strict`, `lenient` |
| **lowering shim** | table-listed target function standing in for a missing VBF semantic; emitted once per output unit |
| **residual construct** (emission) | a VBF construct with no row and no shim in the target table; refused by default |
| **dispatch loop** | `while (true) { switch (label) ... }` form used for irreducible regions |
| **result-value form** | error convention for targets without exceptions: calls return an `fresult` pair and are checked |
| **prelude** | the block of shims emitted before the translated functions |
| **provenance comment** | comment naming the origin block and source line, emitted by `readable`/`idiom` when DCVBF spans exist |
| **idiom skeleton** | table template that reproduces an original source construct (comprehension, counted `for`, `switch`) from `RFRC` rows |

## 25.6 Emission profiles and readability levels

| Profile | Names | Shape | Behaviour on residual | Needs DCVBF |
| :--- | :--- | :--- | :--- | :-: |
| `compact` | generated, short | deepest expressions, dispatch loops | refuse | no |
| `readable` (default) | recovered if present else generated (`fn_<uid>`, `v_<index>`) | guard clauses, `for` from hints, precedence-aware parentheses, provenance comments | refuse | no |
| `idiom` | recovered | original construct shapes and comments | refuse | yes (`ERR_TRANSLATE_RECOVERY_ABSENT` otherwise) |
| `strict` | as `readable` | any residual is an error | `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` | no |
| `lenient` | as `readable` | run-time `unsupported` stubs with a `RESIDUAL` comment | stub | no |

Readability order: `compact` < `readable` < `idiom`; a higher level never changes behaviour.

## 25.7 Idiom-preserving mode (using DCVBF)

With recovery records (`RFBL`, `RFMP`, `RFNM`, `RFRC`, plus `RNAM`, `RTRV`, `RAST` of the Vetra part), `idiom` (1) uses the recorded names and scopes, (2) selects idiom skeletons from the `RFRC` construct rows and the target's idiom rows (a Python comprehension recorded in a Python block, emitted to JavaScript as `map`/`filter` where the table has the row, else as the loop), (3) restores comments (`RTRV`), (4) when the target language equals the origin language and the function and its provenance hash are unchanged (`RFBL.text_sha256` equals the block text hash) emits the **original block text** (byte-identical round trip). Without the records the request is an error, never a silent downgrade to `readable`.

## 25.8 Representability per target

Cells: `ok` representable, `shim` via a lowering shim, `res` residual (refused by default), `n/a`. Rows are VBF constructs; columns the targets of the base set.

| VBF construct | C | C++ | Rust | Go | Java/C# | JS/TS | Python | wasm text | Fortran | Zig | Ruby/Perl/R/Julia |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| integers up to 64 bit, wrap/ovf/sat | ok / shim / shim | ok / shim / shim | ok | ok / shim / shim | ok / shim / shim | shim (numbers/BigInt) | shim | ok / shim / shim | shim | ok | shim |
| `i128`, wide ints | ok (`__int128`) / shim | shim | ok | shim | shim | shim (BigInt) | ok (int) | shim | shim | ok | shim |
| `f80`, `f128` | ok (platform) | ok | shim | shim | shim | res | res | res | ok (kinds) | ok | res |
| raw pointers, `gep`, `ptrtoint`/`inttoptr` | ok | ok | ok (`unsafe`) | ok (`unsafe.Pointer`) | res | shim (memory emulation) | shim (memory emulation) | ok (linear memory) | shim | ok | res |
| structs, unions | ok | ok | ok | struct only (union: shim) | struct only | shim (object/ArrayBuffer) | shim | shim | ok (`type`, `equivalence` refused) | ok | shim |
| atomics, fences | ok | ok | ok | ok | ok | shim (single thread) | shim (single thread) | ok | res | ok | res |
| exceptions (`invoke`, pads) | res (use result form) | ok | res (panic form) | result form | ok | ok | ok | ok (proposal) | result form | result form | ok |
| tail calls | trampoline | trampoline | trampoline | trampoline | trampoline | trampoline | trampoline | ok (`return_call`) | trampoline | ok | trampoline |
| `async.*`, `routine.*`, `chan.*` | res | shim | ok (std) | ok (goroutines) | ok | ok (Promise) | ok (asyncio) | res | res | res | shim |
| `vmem.*` tiers 1 to 5 | res | res | res | res | res | res | res | res | res | res | res (tier 2 only through `libvetra_rt`) |
| `ct.select`, `mem.wipe` | ok (barrier idiom with audit note) | ok | ok | ok | res | res | res | ok | res | ok | res |
| vectors (`vec`, `svec`) | ok (intrinsics) | ok | ok | shim | shim | shim | shim | ok (`v128`) | shim | ok | shim |
| `stmac.step`, `GRPH` | ok (function + struct) | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok |
| `call.ind` to foreign pointers | ok | ok | ok | ok | res | res | res | ok (table) | ok | ok | res |
| irreducible control flow | goto or dispatch loop | goto or dispatch loop | dispatch loop | goto or dispatch loop | dispatch loop | dispatch loop | dispatch loop | dispatch loop | goto | dispatch loop | dispatch loop |

HTML and CSS are not emission targets in the base version (they have no computation): a Vetra `$struct` tree can be **serialised** to HTML/CSS by the `emit`/`serialize` functions of Section 26.9/26.10, which is data emission, not code emission. Per-language emitter notes are in Section 26.k.6.

**Add-only note (GPU targets, 2026-11-21).** The columns above are the CPU-side and text targets. The emission tables and representability of the GPU targets (`ptx`, `amdgcn`, SPIR-V kernel and shader flavours, `wgsl`, `msl`, `hlsl`, CUDA/HIP C++, OpenCL C, GLSL) are in Section 34.2 and Section 34.6; SYCL, Triton, Rust GPU and SASS are not emission targets.

## 25.9 Round-trip guarantees and their limits

| Level | Guarantee | Conditions | Not guaranteed |
| :--- | :--- | :--- | :--- |
| `behavioral` | emitted program has the same observable behaviour as the VBF for every input the VBF defines (same results, same traps mapped to the target's error form) | table verified, shims in prelude | timing, memory layout, exact trap kind names, floating point printing format |
| `structural` | `behavioral` plus the same function set, call graph and control flow shape (loops stay loops) | `readable`/`idiom` with `EMHT` or records | variable names without records |
| `source_identical` | the emitted text equals the original block text | same language as origin, `idiom`, unchanged function and hash, DCVBF `RFBL` present | anything else |
| `vbf_identical` | lowering the emitted source with the pinned front end gives a module with the same `core_hash` as the input | a deterministic front end whose pins equal the module's `PGLM`, `source_identical` or a target whose lowering is the inverse of the table (wasm text, Vetra `.vtra`) | cross-language round trips (C to JavaScript to C) |

Limits stated plainly: a round trip **through a different language** is `behavioral` at best (integer widths, string indexing units, float formatting and map iteration order differ: Section 15.1 pathway 3 list); shims make results correct, not fast; irreducible regions become dispatch loops that read poorly; `$const_time` semantics are never claimed for dynamic-language targets. `emit_source` returns a report listing, per function, the achieved level and every shim and residual used. `verify_translation_equivalence` (Section 15.3) can be run on the emitted program.

## 25.10 Diagnostics

| Situation | Code |
| :--- | :--- |
| target not in the closed table | `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN` |
| residual construct under `strict` or default | `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` (construct, function uid, target, hint: profile `lenient` or shim) |
| irreducible region above `reloop_limit` | `ERR_TRANSLATE_EMIT_RELOOP_FAILED` |
| a shim required by a row is missing in the table | `ERR_TRANSLATE_EMIT_SHIM_MISSING` |
| profile not valid for the target, table failed verification | `ERR_TRANSLATE_EMIT_PROFILE_INVALID` |
| round trip check failed (`vbf_identical` requested) | `ERR_TRANSLATE_EMIT_ROUNDTRIP_FAILED` |
| two names collide after the case/mangling rule | `ERR_TRANSLATE_EMIT_NAME_COLLISION` |
| `idiom` without records | `ERR_TRANSLATE_RECOVERY_ABSENT` |

Emission tests (Section 28.2) include the C/Python unit emitted to JavaScript, which was run with `node` on the dev host (VBF 33 Section 6).


---

# 26. BASE LANGUAGE SUPPORT (ONE SECTION PER LANGUAGE)

The base version of the translational engine supports the 18 languages below (C/C++ is two sections). Each section has the same nine parts (26.k.1 base subset, .2 front end, .3 lowering to VBF, .4 runtime-support imports, .5 marshaling, .6 reverse emitter notes, .7 security notes, .8 diagnostics, .9 test plan), follows the rules of Parts 21 to 25 and does not contradict them. Where a language section and the older Section 3.5 / 4.1 / 18.1 text differ (Java and WebAssembly modes, a Java `vm_bridge`, Zig front end), the **language section of this part governs for fused units and for the new `$lang` ids**; Section 3.5 is **superseded additively** by the matrix below (the old rows stay valid for descriptor imports of the seven registry languages). Language ids other than `python`, `c`, `cpp`, `rust`, `julia`, `wasm`, `zig` are **PENDING CONVENTION R15-POLY-01** (not in the conventions registry yet).

## 26.0 Matrix of languages, providers and modes

| # | Language | `$lang` | `lang_id` | Providers (Part 24.2) | Modes (A native_transpile, B jit_compile, C ffi_direct, D vm_bridge) | Default | Dev host |
| :-: | :--- | :--- | :-: | :--- | :--- | :-: | :--- |
| 1 | C | `c` | 1 | clang, gcc | A, B, C | B | clang 21.1.8, gcc 15.2.0 |
| 2 | C++ | `cpp` | 2 | clang, gxx | A (instances, no exceptions across), B, C | B | clang++, g++ 15.2.0 |
| 3 | C# | `csharp` | 3 | dotnet_sdk | A, D | A | not installed |
| 4 | Java | `java` | 4 | javac, java_vm | A, D | A | javac 25.0.5.1 |
| 5 | Rust | `rust` | 5 | rustc | A, B, C | A | rustc 1.98.1 |
| 6 | Go | `go` | 6 | go_tool | A, C (c-shared) | A | go1.26.8 |
| 7 | JavaScript | `js` | 7 | node | A (typed subset), D | D | node v24.21.0 |
| 8 | TypeScript | `ts` | 8 | tsc (+ node) | A (typed subset), D | A | not installed (tsc) |
| 9 | HTML | `html` | 9 | builtin_markup | A | A | builtin |
| 10 | CSS | `css` | 10 | builtin_markup | A | A | builtin |
| 11 | WebAssembly | `wasm` | 11 | wasmtime, wasm_ld, wasm_opt | A, D | A | not installed |
| 12 | Python | `python` | 12 | python3 | A (typed subset), D | D | python3 3.14.4 |
| 13 | R | `r` | 13 | rscript | A (vector subset), D | D | not installed |
| 14 | Ruby | `ruby` | 14 | ruby | A (subset), D | D | not installed |
| 15 | Perl | `perl` | 15 | perl | A (subset), D | D | perl 5.40.1 |
| 16 | Zig | `zig` | 16 | zig | A, B | B | not installed |
| 17 | Julia | `julia` | 17 | julia_vm | A (specialised functions), D | D | not installed |
| 18 | Fortran | `fortran` | 18 | gfortran, flang | A, B, C | B | not installed |

Dialect defaults (the `$dialect` words per language are listed in each Section 26.k.2): C `c17`, C++ `cpp20`, Java the installed JDK feature release, Rust edition 2021, Go 1.22 semantics, Python 3.12+, ECMAScript 2023, WebAssembly 2.0, Fortran 2018, Zig 0.13+, Julia 1.10+, Ruby 3.3, Perl 5.36+, R 4.3+. Languages whose providers are absent on a host report `ERR_TRANSLATE_FRONTEND_MISSING` at their first block (Part 24); tests marked "expected by reasoning, not run on the dev host" were not executed.

**Add-only note (GPU languages, 2026-11-21).** The matrix continues in Section 31.3 with `lang_id` 19 to 32 (the 14 GPU base languages) and their providers (rows 23 to 51 of Section 32.2). The dialect words of the GPU languages are in Section 31.3; the same presence rule and error form apply (Part 24); GPU devices and drivers are runtime-library providers (Section 32.1).

## 26.1 C (`$lang: "c"`, lang_id 1)

Base version: C17 plus the common C23 additions (`bool`/`true`/`false` keywords, `nullptr`, `typeof`, `constexpr` objects, `_BitInt`, `#embed` refused, digit separators, `[[nodiscard]]`/`[[maybe_unused]]` attributes). Front end: clang (first provider), gcc (second provider, same subset, used when clang is absent or by explicit pin). C is the reference language of the engine: every other language reaches Vetra either through the C ABI (levels L0) or through its own table.

### 26.1.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| scalar types `int8_t`..`int64_t`, `uint*`, `size_t`, `bool`, `float`, `double` | L1 | widths from the foreign ABI of the target triple (Section 4.1), never assumed |
| `long double`, `_Float16`, `__bf16`, `_Complex`, `_BitInt(N)` | L1 | `float80`/`float128` per target, `cmplx_*`, `intN`; `long double` on Win64 is REFUSED for `$abi: win64` |
| `struct`, `union`, `enum`, `typedef`, arrays, pointers | L1 | layout read from clang record layout (Section 4.3), never recomputed; `@repr(C)` cross-check |
| bit-fields | L1 | accessor ops over the allocation unit; layout read from the foreign layout |
| functions, static functions, `inline`, recursion | L1 | each function becomes one VBF function record, streamed per declaration (Section 0) |
| control flow (`if`, loops, `switch`, `goto`, labels) | L1 | `goto` kept as CFG edges; irreducible flow is legal in VBF, reloop only matters on emission (Section 26.1.6) |
| integer promotions, signed overflow | L1 | made explicit: `add.wrap` under `$release` (fwrapv class), `add.ovf.s` under `$dev`; no undefined behaviour is carried into VBF |
| pointer arithmetic, `restrict`, `volatile`, `_Atomic` | L1 | `gep.elem`, `!noalias` assertion, volatile memory flag, `atomic.*` ops (feature ATOMIC) |
| `malloc`/`free`/`memcpy`/`strlen` and libc | L0 | extern calls into the pinned libc; `$vmem` adoption rules of Section 4.5 rule 2 |
| variadic definitions (`va_start`, `va_arg`) | L2 | typed pack through `frt_c_varargs_pack`; `va_arg` over unknown types REFUSED |
| `printf`-style variadic calls | L0 | explicit static type per argument; no `va_list` forwarding (Section 4.4) |
| inline assembly | L3 | only for the target ISA, only under `$unsafe`, kept as sealed payload |
| `setjmp`/`longjmp` | REFUSED | `ERR_TRANSLATE_LOWERING_FORBIDDEN`; a block using them can only be L3 |
| VLA in struct members, `alloca`, `_Generic` over unknown types | REFUSED | `_Generic` resolved by clang before lowering; VLA locals lower to `alloca.n` |
| preprocessor (`#include`, macros, `#pragma`) | front end | resolved by the pinned tool; `#include` only against `-I` flags and the read-only unit tree (PGX-7) |

### 26.1.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `clang` (primary), `gcc` (secondary); closed provider table, Section 24 |
| minimum version | clang 18.1 or newer, gcc 13.1 or newer; C17 is mandatory, C23 keywords probed |
| probe 1 | argument vector `["clang", "--version"]`, expected pattern `^(Ubuntu )?clang version [0-9]+\.[0-9]+\.[0-9]+` |
| probe 2 | `["clang", "-print-targets"]` must list the target triple family of the build (`x86-64`, `aarch64`, `wasm32`) |
| probe 3 | `["clang", "-x", "c", "-std=c17", "-fsyntax-only", "-"]` fed an empty unit (stdin), exit status 0; then `-std=c2x` probe sets the capability bit `c23_keywords` |
| gcc probe | `["gcc", "--version"]`, pattern `^gcc \(.*\) [0-9]+\.[0-9]+\.[0-9]+`; capability probe `-std=c17 -fsyntax-only` |
| hash pin | the pin file (Section 24) stores `sha256` of the resolved binary and its version string; a mismatch is `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` before any run (PGX-5) |
| offline | front end runs with no network and a read-only unit tree (PGX-7); missing system headers are `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| dev host | clang 21.1.8 (Ubuntu clang version 21.1.8) and gcc 15.2.0 installed; both compile the sample of Section 26.1.9 |

Host finding (real): `clang --target=wasm32 -c t.c` fails on this host with `fatal error: 'stdio.h' file not found` because no wasm32 sysroot is installed; the capability probe therefore reports `target_wasm32 = false` and a build asking for it fails with `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING`, never with a silent fallback.

### 26.1.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | `intN` -> VBF `int` width N; `double` -> `float` kind 3; `struct` -> `struct` with `layout` byte 1 (`@repr(C)`); `union` -> `union`; pointer -> `ptr<T, tier 2>` for foreign memory; `size_t` -> `intptr` |
| calls/ABI | L1 direct call -> `call X L`; function pointer -> `call.ind`; L0 symbol import has FTYP signature only; SysV/Win64/AAPCS64 aggregate rules of Section 4.6 apply to L0 stubs |
| memory model | `load`/`store` with the memory flags byte; `alloca` only in the entry block; struct access `gep.field`; array index `gep.elem` followed by `bounds`/`trap.if` when the bound is known from the declaration |
| strings | `char*` is `ptr<int8>`; NUL-terminated views validated only on conversion to `str` (Section 4.2); string literals become data blobs (`dataaddr` constants) |
| collections | none in the language; arrays and `struct` only |
| exceptions/errors | no exceptions; `errno` snapshot right after a libc call via `frt_c_errno_snapshot`; `abort()` -> `trap` reason abort; `longjmp` REFUSED |
| concurrency/async | `pthread`/C11 threads are L0 libc calls (ASYNC class); `_Atomic` -> `atomic.*`; no goroutine-style lowering |
| generics/templates | none; `_Generic` is resolved by the front end |
| dynamic dispatch | function pointers only (`call.ind`); the pointer must be a `faddr` or a verified table entry |
| GC/ownership interplay | no GC; returned malloc memory adopted into `$vmem` tier 2 and freed with the matching `free`; opaque `FILE*` is an `H` handle with finalizer |

### 26.1.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_c_errno_snapshot` | read `errno` immediately after a call | COMPUTE | thread-local; used by every L0 call that declares `errno` use |
| `frt_c_varargs_pack` | build a typed argument pack for a variadic definition | COMPUTE | element types come from the FFRT signature; unknown type is `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` |
| `frt_c_longdouble_ext` | x87 80-bit load/store/convert stub | COMPUTE | only on SysV x86-64; other targets use `float128` ops |
| `frt_c_bitfield_access` | accessor for non-natural bit-field units | COMPUTE | emitted only when the unit straddles the natural access width |
| `frt_c_callback_attach` | attach a foreign thread that calls back into Vetra | SYNC-GATE | thread context bound to a `$tc` worker; absent attach is `ERR_TRN_CALLBACK_THREAD` |
| `frt_c_blocking_call` | run a potentially blocking libc call on the foreign-call ring | ASYNC | caller parks, worker not held (Section 17.1) |

### 26.1.5 Marshaling

| Vetra type | C type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int32`, `uint64`, `float64`, `bool` | `int32_t`, `uint64_t`, `double`, `_Bool` | Z | register pass; `_Bool` values other than 0/1 rejected in checked mode |
| `usize` / `isize` | `size_t` / `ptrdiff_t` | Z | width from the target triple |
| `Slice[T]` (ptr, len) | `const T*` + `size_t` | V | borrowed for the call; `$mut_ref` exclusive |
| `str` | `const char*` | V | NUL check: embedded NUL is `ERR_TRN_UNREPRESENTABLE` unless the parameter is `(ptr, len)` |
| `@repr(C) $struct` | `struct` | Z | by-value per aggregate class; layout from clang |
| `$own Buffer[T]` | `T*` from malloc | C | adopted into `$vmem`, freed with the matching `free` |
| `$opaque: Foo` | `Foo*` incomplete type | H | `@finalizer("foo_free")` retained/released through the library function |
| `$fn(A) -> R` | `R (*)(A)` | Z | non-capturing; capturing closure uses a `(fn, void* ctx)` pair |
| `Arr[T:N]` | `T[N]` | Z | same bytes; row-major |
| `$union` | `union` | X | rejected unless under `$unsafe` (then Z) |

### 26.1.6 Reverse emitter notes

- VBF to C17 (profile `readable` or `idiom`): `int`/`float` types map to `<stdint.h>` names; `struct` records emitted in declaration order with `_Static_assert` on `sizeof` and `offsetof` taken from the layout; `add.ovf.s` becomes `__builtin_add_overflow` (strict) or a checked helper shim; `.def` shifts become a masked shift expression.
- Structured control flow: reducible CFGs become `if`/`while`/`for`/`switch`; irreducible flow is re-looped with a state variable (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` if the budget is exceeded); `goto` is emitted only under profile `compact`.
- Residuals: `async.*`, `chan.*`, `routine.*` and `$vmem` tier ops have no C analogue and need the `libvetra_rt` shim (`ERR_TRANSLATE_EMIT_SHIM_MISSING` when absent); `ct.select`/`mem.wipe` convert only with the audit note of Section 15.1 item 2.
- Not representable: handle types, `never`-typed exact traps with registered status numbers (emitted as `abort()` plus a comment), vectors wider than the target intrinsics (emitted as arrays plus loops).
- Name collisions with C keywords and macros are renamed by the DCVBF name record (`ERR_TRANSLATE_EMIT_NAME_COLLISION` if no free name).

### 26.1.7 Security notes

| Rule | Effect for C |
| :--- | :--- |
| PGX-1, PGX-2, PGX-3 | `dlopen`/`dlsym` with a runtime string, `system`, `popen`, `exec*` are refused in L1 blocks (`ERR_TRANSLATE_LOWERING_FORBIDDEN`); L0 libc imports go through the closed import list only |
| PGX-6 | the compiler is spawned from an argument vector with an explicit environment (`CC`, `CXX` allow-list) |
| PGX-7 | `#include` reads only `-I` directories inside the read-only unit tree and the system header set; `#include` of a path built by macro from a runtime string is impossible (no runtime) |
| PGX-8 | block text, include depth (64), macro expansion (1 MiB) bounded |
| PGX-9 | `ffi_direct` code is in-process with no isolation; untrusted C uses `$isolate: process` (Section 10.7) or is lowered to L1 where VBF bounds checks apply |
| MSX-1..MSX-5 | an L1 block inherits bounds checks (`bounds`, `trap.if`); a lying length from a foreign buffer is checked in the subtraction form |
| forbidden APIs | `gets`, `system`, `popen`, `dlopen`, `longjmp`, `signal` handlers that resume, `printf` with a non-literal format in a block (diagnosed, MSX-6) |

### 26.1.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| clang/gcc not found | `ERR_TRANSLATE_FRONTEND_MISSING` | `c front end not installed: tried clang, gcc` |
| version below 18.1 / 13.1 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `clang X.Y.Z is older than the minimum 18.1` |
| binary hash differs from pin | `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` | `provider clang does not match pinned sha256` |
| target triple not supported | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | `clang cannot target wasm32 (no sysroot)` |
| `setjmp`/`longjmp`, VLA in struct | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `construct 'longjmp' cannot be lowered; keep the block at level L3` |
| `va_arg` of unknown type | `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` | `va_arg type is not statically known` |
| struct layout disagrees with `@repr(C)` | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` | `layout of 'tag_value' differs from the foreign record layout` |
| union read outside `$unsafe` | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `union argument needs $unsafe` |
| embedded NUL into `const char*` | `ERR_TRN_UNREPRESENTABLE` | `str contains NUL; declare the parameter as (ptr, len)` |
| clang syntax error in a block | `ERR_TRN_BLOCK_TYPE_ERROR` | clang message with the foreign span |

### 26.1.9 Test plan

Sample (run on the dev host with clang 21.1.8 and gcc 15.2.0, `-std=c17 -O2`):

```c
#include <stdint.h>
#include <stdio.h>
#include <stddef.h>
typedef struct { uint8_t tag; uint32_t value; } tag_value;
int64_t sum_sq(const int32_t *p, size_t n) {
    int64_t s = 0;
    for (size_t i = 0; i < n; i++) s += (int64_t)p[i] * p[i];
    return s;
}
int main(void) {
    int32_t a[5] = {1, 2, 3, 4, 5};
    printf("sum_sq=%lld\n", (long long)sum_sq(a, 5));
    printf("sizeof=%zu align=%zu off_value=%zu\n", sizeof(tag_value), _Alignof(tag_value), offsetof(tag_value, value));
    return 0;
}
```

Real output, identical from clang and gcc: `sum_sq=55` then `sizeof=8 align=4 off_value=4`.

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `c_sum_sq_typed_core` | the fused block below lowers at L1; result equals the host program | `55` |
| `c_layout_matches_clang` | `tag_value` layout read from clang equals `@repr(C)` computation | size 8, align 4, offset of value 4 |
| `c_two_providers_agree` | clang and gcc objects give the same result for the sample | both print `sum_sq=55` |
| `c_setjmp_refused` | a block with `longjmp` at level L1 | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| `c_wasm_target_probe` | target wasm32 requested on this host | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` (real: header not found) |
| `c_hash_pin_mismatch` | pin file with a wrong sha256 | `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` before any compile |

```vetra
$fn:"sum_sq_c"(&Arr[int32:5] a) -> int64 {
    $var: int64 acc <- 0;
    $lang_block: ($lang <- "c", $kind <- "body", $name <- "sum_sq_blk", $mode <- native_transpile, $capture <- [&a], $out <- [acc]) {
        long long s = 0;
        for (int i = 0; i < 5; i++) { s += (long long)a[i] * a[i]; }
        acc = s;
    }
    $ret acc;
}
```

## 26.2 C++ (`$lang: "cpp"`, lang_id 2)

Base version: a C++20 subset. Exceptions never cross a block boundary (Section 7.2). Templates are instantiated by the foreign compiler for the specialisations a block requests by name, then each instance is lowered like an ordinary function. Front end: clang++ driver of clang (primary) and `gxx` (g++, second provider). Everything not in the subset stays at L0 behind `extern "C" noexcept` wrappers or at L3.

### 26.2.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| the C subset of Section 26.1 | L1 | same rules; `bool` is a keyword type |
| free functions, `constexpr`/`consteval` functions | L1 | `consteval` evaluated by the compiler; only the result reaches VBF |
| `class`/`struct` with fields, constructors, destructors, member functions | L1 | member function -> function with explicit receiver pointer; `$init`/`$drop` hooks synthesised from ctor/dtor |
| inheritance without virtual bases | L1 | base subobject at its record-layout offset (read from the foreign layout) |
| virtual functions, single and multiple inheritance | L2 | vtable read from the Itanium layout; dispatch -> `call.ind` through a verified table (frt_cpp_vcall_check); virtual bases REFUSED |
| function templates, class templates | L1 | only requested specialisations (`get "sum3<int>"`); an instance with a non-type argument is keyed by value |
| lambdas without capture / with capture by value | L1 | closure object is a `struct`; call operator is a function |
| references, `const`, `noexcept`, `[[nodiscard]]` | L1 | reference = non-null `ptr`; `noexcept` required on every L0 boundary function |
| `std::span`, `std::array`, `std::string_view` | L1 | fat pointer / array / (ptr, len) views |
| `std::vector`, `std::string`, `std::unique_ptr`, `std::shared_ptr` | L2 | owned handles (class H) unless the block is compiled whole at L3; std ABI is never relied on (Section 4.4) |
| `co_await`/coroutines | L2 | lowered to a state machine plus `async.*`; frame allocation through `$vmem` arena (Section 11) |
| exceptions (`throw`/`catch`) inside a block | L2 | EH ops `invoke`/`resume` (feature EH); an exception escaping the block is `std::terminate` unless wrapped |
| RTTI (`typeid`, `dynamic_cast`) | L2 | `frt_cpp_dyncast`; `typeid` names are inert strings (PGX-2) |
| `reinterpret_cast`, placement new, `union` punning | L1 under `$unsafe` | otherwise `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| template metaprogramming over unknown arguments, SFINAE at the boundary | REFUSED | needs a concrete requested specialisation |
| `#include <iostream>`/`<fstream>`/locale facets | L0 | linked from the foreign runtime; not lowered |

### 26.2.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `clang` (driver `clang++`), `gxx` |
| minimum version | clang 18.1, g++ 13.1; `-std=c++20` mandatory |
| probe | `["clang++", "--version"]`, pattern `^(Ubuntu )?clang version [0-9]+\.[0-9]+\.[0-9]+`; `["g++", "--version"]`, pattern `^g\+\+ \(.*\) [0-9]+\.[0-9]+\.[0-9]+` |
| capabilities probed | `["clang++", "-x", "c++", "-std=c++20", "-fsyntax-only", "-"]` on a unit with `concept`, `consteval`, coroutine header; `-print-targets`; ABI probe (`-dM -E` sees `__GXX_ABI_VERSION`); `-fno-exceptions` support |
| hash pin | `sha256` of `clang++` (or g++) and of the C++ standard library headers directory listing; mismatch `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| offline | same rules as C; the standard library headers come from the host install, read-only |
| dev host | clang 21.1.8 and g++ 15.2.0; both compile and run the sample of Section 26.2.9 |

### 26.2.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | scalars and `struct` as C; `class` -> `struct` with `layout` 1 plus an entity row for each member function; `enum class` -> int type of the declared underlying width |
| calls/ABI | L1 member call -> `call X L` with receiver first; mangled names kept in the FRIT symbol column only; `ffi_direct` needs `extern "C"` (Section 18.3 item 4) |
| memory model | as C; references lower to `ptr` with a not-null assertion (`trap.if` on a null argument at L0 boundaries) |
| strings | `std::string_view` -> (ptr, len) `V`; `std::string` -> owned `H` unless converted at the boundary to a `C` copy |
| collections | `std::vector<T>` of a trivially copyable `T` -> `$own Buffer[T]` at the boundary (ptr, len, cap triple, `C` copy); node containers stay H |
| exceptions/errors | `catch (...)` in a generated shim -> `Err(ForeignError::Cpp{type_name, what})`; inside an L1/L2 block `invoke` edges carry the exception value; escape = abort |
| concurrency/async | `std::thread`, `std::mutex` L0 (ASYNC class); `std::atomic<T>` -> `atomic.*`; `co_await` -> `async.await` over a generated state struct |
| generics/templates | each requested instance is one function entity named by its hashed canonical specialisation; instance set is closed at translation time |
| dynamic dispatch | virtual call -> load vptr, load slot, `call.ind`; slot index from the layout; the target must be inside the module's verified method set |
| GC/ownership interplay | RAII destructors run at scope end (`$drop`); `unique_ptr` moves are `$move`; `shared_ptr` reference counts stay foreign (H) |

### 26.2.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_cpp_vcall_check` | verify a vtable slot target belongs to the module's method set | COMPUTE | trap on a foreign target (control-flow integrity) |
| `frt_cpp_dyncast` | `dynamic_cast` through the type-info table | COMPUTE | table from the layout, no name lookup |
| `frt_cpp_exception_capture` | capture type name and `what()` into `ForeignError::Cpp` | COMPUTE | at a block boundary only |
| `frt_cpp_eh_unwind` | personality helper for `invoke`/`resume` in a block | COMPUTE | table-driven, bounded depth |
| `frt_cpp_coro_frame` | allocate/free a coroutine frame in a `$vmem` arena | ASYNC | `$tny_ptr` slab (Section 11) |
| `frt_cpp_string_adopt` | copy a `std::string` into `$vmem` and release the foreign one | ASYNC | produces a class C result |

### 26.2.5 Marshaling

| Vetra type | C++ type | Class | Rule |
| :--- | :--- | :-: | :--- |
| scalars | `int32_t`, `double`, `bool` | Z | as C |
| `Slice[T]` | `std::span<const T>` | V | (ptr, len) pair; span is rebuilt on the C++ side |
| `str` | `std::string_view` | V | borrowed; UTF-8 validated on conversion |
| `str` owned | `std::string` | C | copy in/out; the foreign string is released by `frt_cpp_string_adopt` |
| `@repr(C) $struct` | standard-layout `struct` | Z | non-standard-layout classes are H |
| `$cls` | non-trivial `class` | H | opaque handle; methods via wrappers |
| `Option[$own Box[T]]` | `std::unique_ptr<T>` | H | ownership transfer (`$move`) |
| `$enum` | `enum class : T` | Z | unknown incoming values checked |
| `Result[T, E]` | `noexcept` function returning `(status, T)` | C | wrapper generated by the shim |
| `$fn` callback | `std::function` | X | rejected; use `(fn, void* ctx)` pair |

### 26.2.6 Reverse emitter notes

- VBF to C++20 (profile `idiom`): `struct` entities become `struct`/`class` with `static_assert` on layout; functions become free functions or members when a receiver is declared in DCVBF; `Result[T, E]` becomes `std::expected`-style struct or a tagged struct under profile `strict`.
- Structured control flow: same reloop as C; range-for is produced only from a recognised counted loop (profile `readable`).
- Residuals: `async.*` map to `std::coroutine`-based shim or the `libvetra_rt` future; `chan.*` and `routine.*` need the runtime shim; EH ops map to `try`/`catch` only when the unwind edge set is a single handler per call.
- Not representable: `$vmem` tier pointers (emitted as an opaque `vtr::ptr<T,tier>` shim type), `$const_time` guarantees (audit note), exact traps with registered statuses (emitted as a call to a shim `vtr::trap(code)`).
- Template instances emitted back are plain functions (instances are not re-templated); `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` for a pointer-tier type when the shim is disabled.

### 26.2.7 Security notes

| Rule | Effect for C++ |
| :--- | :--- |
| PGX-1, PGX-2, PGX-3 | no `dlopen`, no `std::system`, no `typeid(...).name()` used as a lookup key; templates are not instantiated from runtime names (only requested specialisations) |
| PGX-6, PGX-7 | compiler spawned from an argument vector; headers read-only; no `#include` from a generated path |
| PGX-8 | template instantiation depth (900) and instance count (4096) bounded by the block limits |
| PGX-9 | `ffi_direct` C++ runs unisolated; `std::terminate` from an escaped exception is the documented outcome, use `$isolate: process` |
| PGX-10 | no `boost::archive`/`cereal` style deserialisation of untrusted bytes inside a block; stored data goes through the value container |
| PGX-11 | static initialisers with side effects run only in the block init phase and only for allow-listed translation units |
| forbidden | `std::system`, `std::getenv` values used as code, `reinterpret_cast` outside `$unsafe`, `operator new` replacement, `setjmp` |

### 26.2.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| clang++/g++ missing | `ERR_TRANSLATE_FRONTEND_MISSING` | `cpp front end not installed: tried clang++, g++` |
| no C++20 support | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | `front end cannot compile -std=c++20 (concepts probe failed)` |
| unrequested template specialisation | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `template 'sum3' needs an explicit specialisation, e.g. get "sum3<int>"` |
| virtual base class | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `virtual base 'V' is not in the base subset` |
| exception escapes the block | `ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED` | `exception may cross the boundary of 'f'; mark it noexcept` |
| non-standard-layout by value | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `class 'C' is not standard layout; pass a handle` |
| layout disagreement | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` | `layout of 'P' differs from foreign record layout` |
| std ABI reliance | `ERR_TRN_UNREPRESENTABLE` | `std::vector<T> cannot cross as a value` |
| wrong mangled symbol | `ERR_TRN_SYMBOL_NOT_FOUND` | `symbol not found; use extern "C" or an explicit signature` |

### 26.2.9 Test plan

Sample (run on the dev host; `g++ -std=c++20 -O2` and `clang++ -std=c++20 -O2`):

```cpp
#include <cstdio>
#include <cstdint>
template <typename T> T sum3(T a, T b, T c) { return a + b + c; }
extern "C" int32_t sum3_i32(int32_t a, int32_t b, int32_t c) noexcept { return sum3<int32_t>(a, b, c); }
extern "C" double sum3_f64(double a, double b, double c) noexcept { return sum3<double>(a, b, c); }
int main() {
    std::printf("%d %.2f\n", sum3_i32(1, 2, 3), sum3_f64(0.5, 0.25, 0.25));
    return 0;
}
```

Real output from both compilers: `6 1.00`. The symbol listing (`nm`) of the g++ binary shows 2 symbols matching `sum3`, the two requested instances.

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `cpp_template_two_instances` | only `sum3<int32_t>` and `sum3<double>` are lowered | 2 function entities; results `6` and `1.0` |
| `cpp_extern_c_wrapper_required` | `ffi_direct` to a mangled name without wrapper | `ERR_TRN_SYMBOL_NOT_FOUND` |
| `cpp_exception_does_not_cross` | a function that throws, called through a noexcept shim | `Err(ForeignError::Cpp{type_name: "std::runtime_error", what: "boom"})` (expected by reasoning from Section 7.2) |
| `cpp_two_providers_agree` | clang++ and g++ objects agree on the sample | both print `6 1.00` |
| `cpp_virtual_base_refused` | class with a virtual base | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` |

```vetra
$fn:"sum3_cpp"(int32 x) -> int32 {
    $var: int32 r <- 0;
    $lang_block: ($lang <- "cpp", $kind <- "body", $name <- "sum3_blk", $mode <- jit_compile, $capture <- [x], $out <- [r]) {
        auto add3 = [](int a, int b, int c) { return a + b + c; };
        r = add3(x, 2, 3);
    }
    $ret r;
}
```

## 26.3 C# (`$lang: "csharp"`, lang_id 3)

Base version: a managed subset lowered to VBF, in the spirit of a NativeAOT-like closed world: all types and generic instances are known at translation time, no run-time code generation. Front end: `dotnet_sdk` (the `csc` compiler of the .NET SDK, run offline against a pinned reference assembly set). Managed objects that cannot be lowered are reached through GC handles owned by the runtime support (marshal class H).

### 26.3.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `byte`..`long`, `ulong`, `float`, `double`, `bool`, `char` (UTF-16), `nint` | L1 | `char` -> `int` width 16; `decimal` is L2 (`frt_csharp_decimal`) |
| `struct` (value types), `enum`, `readonly struct`, `Span<T>`, `ReadOnlySpan<T>` | L1 | layout `@repr(C)` when `[StructLayout(Sequential)]`, else `@repr(auto)` with source order kept |
| static methods, local functions, expression-bodied members | L1 | one VBF function per method; instance methods get an explicit receiver |
| `class` with fields, constructors, properties, virtual/override | L2 | object = header + fields in `$vmem`; dispatch through a closed vtable (`call.ind`) |
| interfaces, abstract classes | L2 | itable per implementing type; closed world resolves single-implementation calls to direct calls |
| generics over structs and classes | L1 | reified instances created for requested/used type arguments only (closed set) |
| `foreach` over arrays/spans, `for`, `while`, `switch` expressions, pattern matching | L1 | arrays `gep.elem` with `bounds`; patterns become `icmp`/`brif` |
| arithmetic `checked`/`unchecked` | L1 | `checked` -> `add.ovf.s`; `unchecked` -> `add.wrap`; default context follows the build profile |
| `string` (immutable UTF-16) | L2 | managed string object; conversion to UTF-8 `str` at the boundary (class C) |
| `List<T>`, `Dictionary<K,V>`, LINQ over arrays | L2 | allowed from a fixed closed set of library types lowered with the module; LINQ with lambdas only when the delegate target is known |
| exceptions (`throw`, `try`/`catch`/`finally`) | L2 | EH ops (`invoke`, `resume`); `finally` as a cleanup edge; exception values are managed objects |
| `async`/`await`, `Task` | L2 | state machine plus `async.spawn`/`async.await` handles; no thread pool of the CLR |
| `IDisposable`/`using` | L1 | `$defer` equivalent at scope exit |
| reflection, `Activator`, `Type.GetType(string)`, `Assembly.Load*`, `dynamic`, `System.Linq.Expressions` compile | REFUSED | PGX-1, PGX-2, PGX-3; `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| `unsafe` code with pointers, `fixed`, `stackalloc` | L1 under `$unsafe` | bounds assertions preserved; `stackalloc` -> `alloca.n` |
| P/Invoke (`DllImport`) | L0 | only with a literal library name and an entry in the pinned allow-list; resolved at build time |
| `BinaryFormatter`, `DataContractSerializer` on untrusted bytes | REFUSED | PGX-10 |
| full CLR (JIT, AssemblyLoadContext, finalizer thread) | not provided | no CLR is embedded; there is no `vm_bridge` for C# in the base version |

### 26.3.2 Front end

| Item | Value |
| :--- | :--- |
| provider | `dotnet_sdk` (SDK driver `dotnet`, compiler `csc` from the SDK) |
| minimum version | SDK 8.0 or newer, language version `12` |
| probe | `["dotnet", "--list-sdks"]` expected pattern `^[0-9]+\.[0-9]+\.[0-9]+ \[.*\]$`; `["dotnet", "--version"]` pattern `^[0-9]+\.[0-9]+\.[0-9]+$` |
| capabilities probed | compile an empty library with `-langversion:12 -nullable:enable -unsafe` and `-nostdlib` against the pinned reference assemblies; `-deterministic` flag support |
| hash pin | `sha256` of the `csc.dll` and of every reference assembly used (a listing hash); mismatch `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| offline | no NuGet restore: the reference assembly set is a vendored directory, a missing package is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| dev host | not installed on the dev host (no `dotnet`); every behaviour below is expected by reasoning, not run on the dev host |

### 26.3.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | integer widths fixed by the language (`int` = 32 bits); `char` int 16; `bool` int 8 normalised to 0/1; reference types are `ptr<obj, tier 2>` to an object record (type id word + fields) |
| calls/ABI | static/instance direct call -> `call`; virtual/interface -> `call.ind` via type table; delegates -> (function, target) struct; L0 P/Invoke uses the C ABI stubs of Section 4.6 |
| memory model | managed heap objects allocated by `frt_csharp_new` from a `$vmem` arena; arrays carry a length word checked by `bounds`; value types inline; `ref`/`in`/`out` -> `ptr` borrows |
| strings | UTF-16 `string` object; `str` conversion validates surrogates; `Span<char>` over it is class V |
| collections | closed set (`List<T>`, `Dictionary<K,V>`, `T[]`) compiled with the module from a vendored core library; element types reified |
| exceptions/errors | `try` -> `invoke` with unwind edge; exception object type id compared by `icmp`; unhandled at block boundary -> `Err(ForeignError::Managed{type_name, message})` |
| concurrency/async | `async` methods -> state struct plus `async.spawn`; `await` -> `async.await`; `lock` -> `Guarded` ops; `Parallel.For` -> `$par_for` |
| generics/templates | reified: one function entity per closed instantiation; open generics at the boundary REFUSED |
| dynamic dispatch | vtables are module-closed; a call through an object whose type is outside the closed world traps `unreachable` |
| GC/ownership interplay | the collector is the runtime support's region collector (`frt_csharp_gc_*`); roots are shadow-stack slots; objects lent to Vetra are pinned handles (class H) released on `$drop`; no finalizers run at GC time (`$drop` is deterministic for `IDisposable`) |

### 26.3.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_csharp_new` | allocate an object or array in the managed arena | COMPUTE | size bounded, zero-filled |
| `frt_csharp_gc_safepoint` | cooperative collection point at loop back edges and calls | SYNC-GATE | atomic root-set publication; short, bounded |
| `frt_csharp_gc_root` | register/unregister a root slot | COMPUTE | shadow stack |
| `frt_csharp_handle_pin` | create a pinned handle for a managed object lent to Vetra | SYNC-GATE | page-table style pin commit; released by `frt_csharp_handle_free` |
| `frt_csharp_handle_free` | release a handle | COMPUTE | queued if called off the owning worker |
| `frt_csharp_string_to_bytes` | UTF-16 to UTF-8 copy with validation | COMPUTE | class C result |
| `frt_csharp_decimal` | 128-bit decimal arithmetic | COMPUTE | exact rules of .NET `decimal` |
| `frt_csharp_throw` | raise a managed exception value on the unwind path | COMPUTE | feeds `resume` |

### 26.3.5 Marshaling

| Vetra type | C# type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int32`, `int64`, `float64`, `bool` | `int`, `long`, `double`, `bool` | Z | `bool` other than 0/1 rejected in checked mode |
| `Slice[T]` | `Span<T>`/`ReadOnlySpan<T>` | V | borrow bound to the call |
| `str` | `string` | C | UTF-8 <-> UTF-16 copy; lone surrogates are `Err` |
| `$own Buffer[T]` | `T[]` | C | copy at the boundary; zero-copy only when the array is pinned (V) |
| `@repr(C) $struct` | `[StructLayout(Sequential)] struct` | Z | blittable fields only |
| `$cls` | `class` instance | H | pinned handle, release on `$drop` |
| `Result[T, E]` | method with `out`/exception | C | exceptions converted at the shim |
| `$fn` | `delegate` / `Func<>` | H | function-pointer form (`delegate* unmanaged`) is Z |
| `Option[T]` | `T?` | C | tagged struct |
| `$handle[T]` | `Task<T>` | H | completion bridges to `async.await` |

### 26.3.6 Reverse emitter notes

- VBF to C# (profile `idiom`): `int` types map to the C# names; `struct` entities become `struct` with `StructLayout`; functions become `static` methods of a generated class named by the DCVBF module name.
- Structured control flow: reducible CFGs to `if`/`while`/`for`/`switch`; irreducible flow uses a `while (true)` plus `switch` state variable (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget).
- Residuals: `$vmem` tier pointers need the `Vetra.Rt` shim (`ERR_TRANSLATE_EMIT_SHIM_MISSING`); `routine.*`/`chan.*` map to the shim's channel type; `atomic.*` map to `Interlocked`/`Volatile`; `add.ovf.s` -> `checked(...)`.
- Not representable: raw `ptr<T, tier>` outside `unsafe`, `never`-typed exact trap numbers (emitted as `throw new TrapException(code)`), 128-bit integers beyond `Int128` (feature WIDEINT above 128 bits).
- Identifiers that collide with C# keywords get `@` prefixes from the DCVBF name record.

### 26.3.7 Security notes

| Rule | Effect for C# |
| :--- | :--- |
| PGX-1, PGX-2, PGX-3 | `Assembly.Load`, `Type.GetType(string)`, `Activator.CreateInstance(string)`, `Process.Start` with a shell string, `dynamic`, `Expression.Compile` refused |
| PGX-4, PGX-5 | `dotnet_sdk` is the only C# provider; SDK and reference assemblies pinned by hash |
| PGX-6, PGX-7 | `csc` spawned from an argument vector; no NuGet restore, no network, read-only tree |
| PGX-8 | source size, nesting depth (256), generic instantiation count (1024) bounded |
| PGX-10 | `BinaryFormatter`, `NetDataContractSerializer`, `LosFormatter`, `SoapFormatter`, Json.NET `TypeNameHandling.All` refused |
| PGX-11 | static constructors run only in the block init phase; module initialisers of other assemblies do not run |
| sandbox | no CLR is embedded; managed objects live in a `$vmem` arena in the module's own domain; P/Invoke targets only from the allow-list |
| forbidden | `Environment.Exit` in a block, `AppDomain`, `Marshal.GetDelegateForFunctionPointer` from a runtime value, `Unsafe.As` outside `$unsafe` |

### 26.3.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| `dotnet` not found | `ERR_TRANSLATE_FRONTEND_MISSING` | `csharp front end not installed: dotnet_sdk` |
| SDK older than 8.0 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `dotnet SDK X.Y.Z is older than the minimum 8.0` |
| reference assembly absent | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` | `reference assembly 'System.Runtime' not vendored` |
| reflection / `Assembly.Load` | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `construct 'Assembly.Load' is forbidden (no loading by runtime string)` |
| open generic at boundary | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `generic 'List<T>' needs a closed instantiation` |
| `dynamic` | `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` | `dynamic binding cannot be resolved statically` |
| class by value across the boundary | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `reference type 'C' needs a handle` |
| lossy `char` / lone surrogate | `ERR_TRANSLATE_MARSHAL_LOSSY` | `string contains an unpaired surrogate` |
| exception crossing | `ERR_TRN_FOREIGN_EXCEPTION` | `managed exception 'T' bridged to Err` |
| unattached thread callback | `ERR_TRN_CALLBACK_THREAD` | `callback from a thread not attached to Vetra` |

### 26.3.9 Test plan

Sample (not run: `dotnet` is not installed on the dev host; expected by reasoning, not run on the dev host):

```csharp
public static class Sum {
    public static long SumSq(int[] a) {
        long s = 0;
        foreach (var x in a) s += (long)x * x;
        return s;
    }
}
// SumSq(new[] {1, 2, 3, 4, 5}) == 55
```

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `csharp_sum_sq_typed_core` | `SumSq` lowers at L1 with `bounds` on the array walk | `55` (by reasoning) |
| `csharp_checked_overflow_traps` | `checked(int.MaxValue + 1)` lowers to `add.ovf.s` | trap `overflow` (2) |
| `csharp_reflection_refused` | block calls `Type.GetType(name)` | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| `csharp_handle_released_on_drop` | managed object lent to Vetra, dropped | handle count returns to 0 |
| `csharp_missing_frontend` | run on the dev host | `ERR_TRANSLATE_FRONTEND_MISSING` (true on this host) |

```vetra
$fn:"sum_sq_csharp"(&Arr[int32:5] a) -> int64 {
    $var: int64 acc <- 0;
    $lang_block: ($lang <- "csharp", $kind <- "body", $name <- "sum_sq_cs", $mode <- native_transpile, $capture <- [&a], $out <- [acc]) {
        long s = 0;
        foreach (var x in a) { s += (long)x * x; }
        acc = s;
    }
    $ret acc;
}
```

## 26.4 Java (`$lang: "java"`, lang_id 4)

Base version: `javac` produces class files (major version of the installed JDK; 69 on the dev host); the engine reads class-file facts (constant pool, method descriptors, `Code` attributes, stack map frames) one method at a time and lowers the verified bytecode subset to VBF. The JVM (`java_vm`) is used only for the `vm_bridge` mode, never for L1 lowering. Source text is never evaluated; only the bytes produced by the pinned `javac` are consumed.

End-to-end lowering of Java to VBF and DCVBF in the 64-bit word format (design, add-only; the base subset below stays normative, and the points where the design differs are listed there): [`../platform/vdk/translational/java-lowering/0-index.md`](../platform/vdk/translational/java-lowering/0-index.md).

### 26.4.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `int`, `long`, `short`, `byte`, `char`, `boolean`, `float`, `double` | L1 | `char` is an unsigned 16-bit int; `boolean` int 8 normalised |
| static methods, local variables, loops, `switch` (`tableswitch`/`lookupswitch`) | L1 | bytecode basic blocks become VBF blocks; stack slots become SSA values via the stack map frames |
| arithmetic opcodes (`iadd`, `ladd`, `imul`, `lmul`, `idiv`, `ldiv`, shifts) | L1 | Java wraps: `add.wrap`, `mul.wrap`; `idiv` zero divisor -> `ArithmeticException`, lowered as `trap.if` div0 converted at the boundary; `MIN / -1` yields `MIN` (select, no overflow trap); shift counts masked |
| arrays of primitives (`newarray`, `iaload`, `iastore`, `arraylength`) | L1 | array = length word + elements; every access is `bounds` (Java `ArrayIndexOutOfBounds`) |
| objects, fields, instance/virtual/interface calls, `final` and records | L2 | closed-world class set; `invokevirtual` -> `call.ind` over a vtable, devirtualised when a single implementer exists |
| `String` | L2 | immutable object; UTF-16 internally; `str` conversion at the boundary |
| `ArrayList`, `HashMap`, `StringBuilder`, `Math`, `Integer` helpers | L2 | from a vendored closed core-library subset compiled with the module |
| exceptions (`athrow`, exception table, `finally`) | L2 | exception table -> `invoke` unwind edges; checked/unchecked both lowered |
| `synchronized`, `volatile`, `java.util.concurrent.atomic` | L2 | monitor ops -> `Guarded`; volatile -> `atomic.load`/`atomic.store` seqcst |
| threads, `ExecutorService`, `CompletableFuture` | L2 | `$worker_pool` / `$handle[T]` (Section 11) |
| lambdas, `invokedynamic` for lambdas and string concat | L2 | `LambdaMetafactory` and `StringConcatFactory` call sites are recognised by name and lowered statically; every other bootstrap method REFUSED |
| generics | L1 | erased; bridge methods kept; reified only by the erased descriptor |
| reflection, `Class.forName`, `MethodHandles.lookup`, `ClassLoader`, `ServiceLoader` | REFUSED | PGX-2, PGX-3 |
| `Runtime.exec`, `ProcessBuilder` with a shell string, `ObjectInputStream`, JNDI | REFUSED | PGX-6, PGX-10 |
| JNI `native` methods | L0 | only via the C ABI export of the owning library; no JNI bridge (Section 18) |
| full JVM semantics (classloading, GC tuning, JIT) | `vm_bridge` | only through `java_vm`; GC handles are class H |

### 26.4.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `javac` (compiler), `java_vm` (the `java` launcher, `vm_bridge` only) |
| minimum version | JDK 21 (class file major 65) for the base subset |
| probe | `["javac", "-version"]`, pattern `^javac [0-9]+(\.[0-9]+)*$`; `["java", "-version"]`, first line pattern `^openjdk version "[0-9]+(\.[0-9]+)*"` |
| capabilities probed | `javac --release 21 -proc:none -Xlint:none` on an empty class; `javap -c -p` available (class-file reader); `-XDsuppressNotes` flag accepted |
| invocation | `["javac", "-proc:none", "--release", "21", "-d", "<tmp>", "<file>"]` with an explicit environment; annotation processors are never run (PGX-1) |
| hash pin | `sha256` of `javac` launcher, the `jrt` module image listing and the vendored core library; mismatch `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| offline | no Maven/Gradle resolution; classpath is the read-only unit tree plus the vendored subset |
| dev host | `javac 25.0.5.1` and `openjdk version "25.0.5.1" 2026-11-17`; sample below compiled with `javac` and run; `javap -c -p` read for the bytecode facts |

### 26.4.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | primitives as int/float VBF types of the Java width; `boolean` int 8; references `ptr<obj, tier 2>`; arrays = struct { int32 length; elements } |
| calls/ABI | `invokestatic` -> `call`; `invokespecial` -> `call`; `invokevirtual`/`invokeinterface` -> `call.ind` via type table; descriptors come from the constant pool |
| memory model | locals are SSA values; operand stack removed using stack map frames; fields via `gep.field`; array access `bounds` + `gep.elem` |
| strings | `String` object (UTF-16); literals from the constant pool become data blobs; `str` conversion validates surrogates |
| collections | closed vendored subset; element type erased to reference or reified for primitive arrays |
| exceptions/errors | exception table rows -> `invoke` with unwind edge; `athrow` -> `resume`; uncaught at boundary -> `Err(ForeignError::Managed{type_name, message})` |
| concurrency/async | `Thread.start` -> `routine.spawn`; `synchronized` -> guarded section; `Future`/`CompletableFuture` -> `$handle[T]` and `async.await` |
| generics/templates | erasure; no reified generics to lower |
| dynamic dispatch | vtable per class from the closed hierarchy; `instanceof`/`checkcast` compare type ids (`icmp.eq` on the header word) |
| GC/ownership interplay | objects live in a `$vmem` arena collected by `frt_java_gc_*`; `finalize()` is never called; `AutoCloseable` / try-with-resources -> `$defer` at scope exit; objects lent to Vetra are handles (H) |

Real bytecode facts from the dev host (`javap -c -p Sum`, method `sumSq(int[])`): `lconst_0`, `arraylength`, `iaload`, `i2l`, `lmul`, `ladd`, `iinc`, `goto`, `lreturn`, `if_icmpge`. Mapping: `arraylength` -> load of the length word; `iaload` -> `bounds` then `load`; `i2l` -> `sext`; `lmul` -> `mul.wrap`; `ladd` -> `add.wrap`; `if_icmpge` -> `brcmp.sge`-class fused branch (`icmp.sge` + `brif`); `lreturn` -> `ret`.

### 26.4.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_java_new` | allocate object/array in the managed arena | COMPUTE | length checked against the block limit before allocation (MSX-1) |
| `frt_java_gc_safepoint` | cooperative collection point | SYNC-GATE | at back edges and calls; bounded |
| `frt_java_handle_pin` | pin/unpin an object lent to Vetra | SYNC-GATE | released by `frt_java_handle_free` |
| `frt_java_handle_free` | drop a handle | COMPUTE | queued when off the owning worker |
| `frt_java_string_to_bytes` | UTF-16 to UTF-8 with validation | COMPUTE | class C result |
| `frt_java_throw` | create a throwable value on the unwind path | COMPUTE | stack trace is not captured (no stack walking by name) |
| `frt_java_monitor` | monitor enter/exit | ASYNC | parks the routine, never blocks the worker |
| `frt_java_vm_call` | call into a `java_vm` bridge method | ASYNC | `vm_bridge` mode only; arguments marshaled by the tables below |

### 26.4.5 Marshaling

| Vetra type | Java type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int32`, `int64`, `float32`, `float64` | `int`, `long`, `float`, `double` | Z | |
| `uint32` etc. | `int` (reinterpret) | X | unsigned types rejected; use the signed width and convert explicitly |
| `bool` | `boolean` | Z | normalised 0/1 |
| `Slice[int32]` | `int[]` | C | copy; zero-copy is `V` only for a direct `MemorySegment` in `vm_bridge` mode |
| `str` | `String` | C | UTF-8 <-> UTF-16 copy; lone surrogate `ERR_TRANSLATE_MARSHAL_LOSSY` |
| `$cls` | `Object` | H | pinned handle |
| `@repr(C) $struct` | record / `MemorySegment` layout | C | by copy; Panama-style layout only under `vm_bridge` |
| `Result[T, E]` | method + exception | C | exception converted at the shim |
| `$fn` | functional interface | H | via `invokedynamic` site recognised at translation time |
| `$handle[T]` | `CompletableFuture<T>` | H | completion bridges to `async.await` |

### 26.4.6 Reverse emitter notes

- VBF to Java: emits Java source (profile `readable`/`idiom`) compiled by `javac`, or class files directly under profile `compact`; functions become `static` methods of one generated class per module.
- Structured control flow: Java has no `goto`; reducible CFGs become `while`/`for`/`switch`; irreducible flow uses a labelled `while (true)` with a `switch` on a state variable (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget). Labelled `break`/`continue` used for multi-level exits.
- Residuals: unsigned integer ops become `Integer.compareUnsigned`/`Long.divideUnsigned` helpers; `add.ovf.s` -> `Math.addExact`; `$vmem` tier pointers and `async.*` need the generated `VetraRt` shim class (`ERR_TRANSLATE_EMIT_SHIM_MISSING`).
- Not representable: `uint64` as a native type (long plus helpers), vectors (loops), `ptr<T, tier>` (shim object), exact trap numbers (emitted as a `TrapError(code)`).
- Names colliding with Java keywords are renamed from the DCVBF name record.

### 26.4.7 Security notes

| Rule | Effect for Java |
| :--- | :--- |
| PGX-1 | no `ScriptEngine`, `javax.tools.JavaCompiler` at run time, no `MethodHandles` from strings; annotation processors disabled (`-proc:none`) |
| PGX-2, PGX-3 | `Class.forName`, `ClassLoader.loadClass`, `ServiceLoader`, `System.load`, `URLClassLoader` refused |
| PGX-6 | `Runtime.exec(String)` and `ProcessBuilder` with a joined string refused; only argument vectors, and only through capability grants |
| PGX-10 | `ObjectInputStream.readObject`, `XMLDecoder`, `Serializable` gadget chains refused on untrusted bytes; JNDI lookups (`InitialContext.lookup`) refused (Log4Shell class, MSX-6/7) |
| PGX-9 | `vm_bridge` JVM runs in a child process under the same sandbox as other VMs; the SecurityManager is not relied on (deprecated) |
| PGX-11 | `static {}` initialisers run only in the block init phase and only for allow-listed classes |
| forbidden | `sun.misc.Unsafe`, `Runtime.halt`, `System.exit` in a block, `Thread.stop` |

### 26.4.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| `javac` not found | `ERR_TRANSLATE_FRONTEND_MISSING` | `java front end not installed: javac` |
| JDK below 21 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `javac X is older than the minimum 21` |
| `java_vm` needed but absent | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | `vm_bridge requires java_vm (java launcher) which is not installed` |
| unknown bootstrap method | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `invokedynamic bootstrap 'X' is not in the allowed set` |
| reflection / class loading | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `construct 'Class.forName' is forbidden (no loading by runtime string)` |
| serialization | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `ObjectInputStream is forbidden (insecure deserialization)` |
| unsigned type across | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `uint64 has no Java representation; use int64` |
| lone surrogate | `ERR_TRANSLATE_MARSHAL_LOSSY` | `string contains an unpaired surrogate` |
| exception crossing | `ERR_TRN_FOREIGN_EXCEPTION` | `Java exception 'T' bridged to Err` |
| class file not verifiable | `ERR_TRN_BLOCK_TYPE_ERROR` | `stack map frame mismatch at pc N` |

### 26.4.9 Test plan

Sample (run on the dev host: `javac Sum.java`, then `java -cp . Sum`):

```java
public class Sum {
    static long sumSq(int[] a) { long s = 0; for (int x : a) s += (long) x * x; return s; }
    public static void main(String[] args) { System.out.println("sum_sq=" + sumSq(new int[]{1,2,3,4,5})); }
}
```

Real output: `sum_sq=55`. Real `javap -c -p` of `sumSq` listed the opcodes named in Section 26.4.3; class file major version 69.

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `java_sum_sq_typed_core` | `sumSq` lowered from verified bytecode at L1 | `55` |
| `java_array_bounds_traps` | `iaload` index 5 on a length 5 array | trap `oob` (6), converted to `Err` at the boundary |
| `java_idiv_zero_converted` | `idiv` by 0 | trap `div0` (1) mapped to `ArithmeticException` payload |
| `java_min_div_minus_one` | `Integer.MIN_VALUE / -1` | `-2147483648` (select, no trap) (expected by reasoning from the JLS) |
| `java_forname_refused` | block uses `Class.forName(name)` | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| `java_vm_absent_vm_bridge` | `vm_bridge` requested with `java` missing | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` |

```vetra
$fn:"sum_sq_java"(&Arr[int32:5] a) -> int64 {
    $var: int64 acc <- 0;
    $lang_block: ($lang <- "java", $kind <- "body", $name <- "sum_sq_jv", $mode <- native_transpile, $capture <- [&a], $out <- [acc]) {
        long s = 0;
        for (int x : a) { s += (long) x * x; }
        acc = s;
    }
    $ret acc;
}
```

## 26.5 Rust (`$lang: "rust"`, lang_id 5)

Base version: edition 2021 and 2024 as accepted by the pinned `rustc`; lowering takes a MIR-subset (monomorphic, after borrow checking and drop elaboration) for each requested function. Panics abort or are converted at the boundary; unwinding never enters Vetra frames. Crates are bridged through an `extern "C"` shim crate (Section 3.5); trait objects and generics are only lowered for requested instances.

End-to-end lowering of Rust to VBF and DCVBF in the 64-bit word format (design, add-only; the base subset below stays normative, and the points where the design differs are listed there): [`../platform/vdk/translational/rust-lowering/0-index.md`](../platform/vdk/translational/rust-lowering/0-index.md).

### 26.5.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `i8`..`i128`, `u8`..`u128`, `isize`, `usize`, `f32`, `f64`, `bool`, `char` | L1 | `char` -> int 32 (valid scalar value checked on entry); `f16` only when the pinned rustc accepts it |
| `struct`, tuple structs, `enum` (fieldless and payload), `Option`, `Result` | L1 | `#[repr(C)]`/`#[repr(u8)]` read from the layout; default `repr(Rust)` is not relied on across the boundary |
| functions, closures (non-escaping and by value), iterators over slices and ranges | L1 | monomorphised; iterator chains already fused in MIR |
| `&T`, `&mut T`, slices `&[T]`, `&mut [T]`, `str` | L1 | fat pointers (ptr, len); exclusive `&mut` checked at the boundary |
| `match`, `if let`, `loop`, `while`, `for`, `?` | L1 | MIR `SwitchInt`/`Goto` -> `switch`/`br`; `?` already desugared |
| arithmetic | L1 | `debug` profile -> `add.ovf.s` (overflow panics); `release` -> `add.wrap`; explicit `wrapping_*`/`checked_*`/`saturating_*` -> `add.wrap`/`add.ovf`/`add.sat` |
| bounds-checked indexing | L1 | `bounds` + `gep.elem`; out-of-range panics (trap `oob`) |
| `Box`, `Vec`, `String`, `Rc`, `Arc` | L2 | owned handles (H) at the boundary; inside a block allocation goes to `frt_rust_alloc` |
| trait objects (`dyn Trait`) | L2 | vtable (drop, size, align, methods) from MIR; dispatch -> `call.ind` over a verified table |
| generics, trait static dispatch | L1 | requested instances only; an open generic at the boundary is `ERR_TRANSLATE_LOWERING_UNSUPPORTED` |
| `unsafe` blocks, raw pointers, `transmute`, `MaybeUninit` | L1 under `$unsafe` | pointer ops map directly; `transmute` -> `bitcast` of equal width |
| `async fn`, `.await` | L2 | MIR generators lowered to state structs plus `async.*`; executor is the Vetra scheduler, not `tokio` |
| threads (`std::thread`), `Mutex`, `Arc<Atomic*>`, `rayon` | L2 | `routine.spawn`, `Guarded[T]`, `atomic.*`, `$par_for` (Section 11) |
| panics, `catch_unwind` | L2 | `panic = "abort"` at a boundary or `catch_unwind` in the shim -> `Err(ForeignError::RustPanic{message})` |
| proc macros, `build.rs`, `include!` of runtime paths, `extern crate` from the network | REFUSED | front end runs with no network; macros expanded by the pinned rustc only, never at run time |
| `std::fs`, `std::net`, `std::process`, `std::env::var` as code | L0 | allowed only through capabilities; never interpreted as code |

### 26.5.2 Front end

| Item | Value |
| :--- | :--- |
| provider | `rustc` (cargo only for crate dependency vendoring, offline) |
| minimum version | rustc 1.85 (edition 2024 stable) |
| probe | `["rustc", "--version"]`, pattern `^rustc [0-9]+\.[0-9]+\.[0-9]+ \(`; `["rustc", "--print", "target-list"]` must contain the requested triple; `["rustc", "--print", "cfg"]` gives `target_pointer_width` and `target_endian` |
| capabilities probed | `--edition 2024 --crate-type cdylib --emit=metadata,obj` on an empty crate; `-C panic=abort`; `-Z`-flags are never used (stable only) |
| invocation | argument vector with `--remap-path-prefix`, `-C debuginfo=0`, `-C codegen-units=1`, `--emit=mir` for the MIR subset text consumed per function |
| hash pin | `sha256` of `rustc` and of the `libcore`/`libstd` rlib listing of the sysroot; mismatch `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| offline | `cargo --offline --frozen` with a vendored directory; missing crate `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| dev host | `rustc 1.98.1 (48a229cea 2026-09-01)`; target list contains 9 wasm triples (`rustc --print target-list`); sample below built with `rustc --edition 2024 -O` and run |

### 26.5.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | integers by width; `u128` -> `i128` with unsigned ops; `char` int 32; `()` -> `void`; `!` -> `never`; fieldless enum -> int; payload enum -> `struct` { tag, `union` of payloads } using the rustc layout |
| calls/ABI | direct call -> `call`; `extern "C"` L0 uses Section 4.6; Rust ABI is never exposed across the boundary |
| memory model | MIR places -> `alloca` slots in the entry block; moves are copies of the bytes with the source marked dead; borrows are `ptr` values; `bounds` on every slice access |
| strings | `&str` is (ptr, len) UTF-8, class V (zero-copy view; Section 4.2); `String` is H or a C copy at the boundary |
| collections | `Vec<T>` -> `$own Buffer[T]` (ptr, len, cap triple) for trivially copyable `T`; `HashMap` stays foreign (H) |
| exceptions/errors | `Result<T, E>` -> `Result[T, E]` by value inside a block; at a boundary `(status, payload)`; panic -> trap `abort` class converted to `ForeignError::RustPanic` |
| concurrency/async | `thread::spawn` -> `routine.spawn`; `mpsc` channels -> `chan.send`/`chan.recv`; `Send`/`Sync` proofs preserved as borrow facts |
| generics/templates | monomorphised instances named by hashed canonical type arguments; instance set closed at translation time |
| dynamic dispatch | fat pointer (data, vtable); `call.ind` through the vtable slot; `dyn Any` downcasts compare type ids |
| GC/ownership interplay | ownership follows drop elaboration: `Drop::drop` calls become `$drop`; no GC; `Rc`/`Arc` counts stay inside the foreign runtime (H) |

### 26.5.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_rust_alloc` | global allocator entry (alloc, realloc, free) | COMPUTE | backed by `$vmem` tier 2; size bounded |
| `frt_rust_panic` | record a panic message and trigger abort/convert | COMPUTE | message bounded; never unwinds into Vetra |
| `frt_rust_catch` | `catch_unwind` boundary frame | COMPUTE | returns status plus message handle |
| `frt_rust_drop_glue` | run drop glue for a type id | COMPUTE | table-driven, no lookup by name |
| `frt_rust_future_poll` | poll a generator state struct | ASYNC | wakes through `$intr_cycle`; no `tokio` |
| `frt_rust_arc_retain` | retain/release an `Arc` handle | COMPUTE | class H bookkeeping |

### 26.5.5 Marshaling

| Vetra type | Rust type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int8`..`int128`, `uint8`..`uint128`, `float32`, `float64` | `i8`..`i128`, `u8`..`u128`, `f32`, `f64` | Z | `i128` alignment read from the layout |
| `bool` | `bool` | Z | values other than 0/1 rejected |
| `Slice[T]` | `&[T]` | V | (ptr, len); `&mut [T]` needs `$mut_ref` exclusive |
| `str` | `&str` | V | UTF-8 validated when entering Rust |
| `str` owned | `String` | C | copy; or H handle |
| `@repr(C) $struct` | `#[repr(C)] struct` | Z | layout cross-checked |
| `$enum` fieldless | `#[repr(u8)] enum` | Z | incoming unknown tags checked |
| payload enum | `#[repr(C, u8)] enum` | Z | niche layouts (`Option<&T>`) mapped by the documented niche rule or X |
| `$own Buffer[T]` | `Vec<T>` | C | ptr/len/cap triple into `$vmem`; `Vec` internals not relied on |
| `$cls` | `Box<dyn Trait>` / `Arc<T>` | H | opaque owned handle |
| `$fn` | `extern "C" fn` | Z | closures as `(fn, ctx)` pair |

### 26.5.6 Reverse emitter notes

- VBF to Rust (profile `idiom`): a crate (`Cargo.toml` plus `src/lib.rs`); `struct` entities become `#[repr(C)] struct`; functions become `pub extern "C" fn` where exported, plain `fn` otherwise; integer ops use `wrapping_*`, `checked_*` (`add.ovf` -> `checked_add(...).unwrap_or_else(trap)`), `saturating_*`.
- Structured control flow: reducible CFGs -> `loop`/`while`/`match`; irreducible flow -> `loop { match state { ... } }`; labelled `break 'outer` for multi-exit. `ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget.
- Residuals: raw `ptr<T, tier>` access needs `unsafe` blocks (profile `strict` emits one per access with a comment); `$vmem` tiers, `async.*`, `chan.*` map to the `vetra_rt` shim crate; exact traps -> `vetra_rt::trap(code)`.
- Not representable: `$const_time` guarantee (audit note), VBF `vec`/`svec` beyond `core::simd` stable types (emitted as arrays), `handle` types without the shim.
- Keyword collisions use raw identifiers (`r#type`) from the DCVBF name record.

### 26.5.7 Security notes

| Rule | Effect for Rust |
| :--- | :--- |
| PGX-1, PGX-3 | no `libloading`, `dlopen`, `Command::new("sh -c ...")`; `include!`/`env!` of runtime values impossible |
| PGX-5 | rustc and crates (vendored) pinned by hash; `Cargo.lock` hashes verified |
| PGX-6 | `std::process::Command` only with an argument vector and an explicit environment, and only through a capability |
| PGX-7 | `build.rs` and proc macros are refused in L1 blocks (they run arbitrary code at build time); vendored crates with a build script need an explicit allow-list entry and run with no network |
| PGX-10 | `serde` formats with type tags that instantiate arbitrary types, `bincode` on untrusted bytes without limits refused unless a size limit is set (MSX-1) |
| PGX-9 | `unsafe` code outside `$unsafe` is a diagnostic; foreign Rust runs unisolated in `ffi_direct`/`jit_compile` |
| panics | abort at the boundary; `catch_unwind` only in the generated shim (never across Vetra frames) |
| forbidden | `std::mem::transmute` to function pointers from data, `std::env::set_var` as code, `Box::leak` in a loop (limit) |

### 26.5.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| `rustc` missing | `ERR_TRANSLATE_FRONTEND_MISSING` | `rust front end not installed: rustc` |
| rustc older than 1.85 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `rustc X is older than the minimum 1.85` |
| triple absent from target list | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | `rustc cannot target 'T'` |
| proc macro / `build.rs` in a block | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `build-time code execution is not allowed in a block` |
| open generic at the boundary | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `generic 'f<T>' needs an explicit instance` |
| niche-optimised enum by value | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `Option<&T> layout is not mapped; pass a pointer` |
| panic crossing | `ERR_TRN_FOREIGN_EXCEPTION` | `Rust panic bridged to Err(RustPanic)` |
| layout disagreement | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` | `layout of 'S' differs from rustc layout` |
| `async` without executor target | `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN` | `runtime import 'tokio::spawn' is not in the closed import list` |

### 26.5.9 Test plan

Sample (run on the dev host: `rustc --edition 2024 -O -o t t.rs`):

```rust
fn sum_sq(v: &[i32]) -> i64 { v.iter().map(|&x| (x as i64) * (x as i64)).sum() }
fn main() {
    let a = [1, 2, 3, 4, 5];
    println!("sum_sq={}", sum_sq(&a));
    let r = std::panic::catch_unwind(|| { let v: Vec<i32> = vec![]; v[3] });
    println!("panic_caught={}", r.is_err());
}
```

Real output: stdout `sum_sq=55` then `panic_caught=true`; stderr carried `thread 'main' (1989672) panicked at rust/t.rs:5:70:` and `index out of bounds: the len is 0 but the index is 3` (the thread number varies per run).

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `rust_sum_sq_typed_core` | `sum_sq` lowered at L1, fused iterator loop | `55` |
| `rust_index_panic_converted` | out-of-range index in a block | `Err(ForeignError::RustPanic{message: "index out of bounds: the len is 0 but the index is 3"})` |
| `rust_overflow_profile_split` | `i32::MAX + 1` under `$dev` and `$release` | trap `overflow` (2) under `$dev`; wraps to `-2147483648` under `$release` (expected by reasoning from the profile rule) |
| `rust_build_script_refused` | crate with `build.rs` as block dependency | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| `rust_repr_c_layout_agrees` | `#[repr(C)] struct { u8, u32 }` | size 8, align 4, offset 4 (same as the C sample) |

```vetra
$fn:"sum_sq_rust"(&Arr[int32:5] a) -> int64 {
    $var: int64 acc <- 0;
    $lang_block: ($lang <- "rust", $kind <- "body", $name <- "sum_sq_rs", $mode <- native_transpile, $capture <- [&a], $out <- [acc]) {
        acc = a.iter().map(|&x| (x as i64) * (x as i64)).sum();
    }
    $ret acc;
}
```

## 26.6 Go (`$lang: "go"`, lang_id 6)

Base version: Go 1.22 language semantics (per-iteration loop variables, range over integers) as accepted by the pinned `go_tool`. Goroutines lower to `$routine` (or `$micro_routine` when stack depth is bounded), channels to `chan` ops, `select` to `$select`, `defer` to `$defer`, as in Section 11. The Go runtime and scheduler are not embedded; there is no cgo callback path (Section 6.2).

End-to-end lowering of Go to VBF and DCVBF (design, add-only; the base subset below stays normative): [`../platform/vdk/translational/go-lowering/0-index.md`](../platform/vdk/translational/go-lowering/0-index.md).

### 26.6.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `int`, `int8`..`int64`, `uint*`, `uintptr`, `float32/64`, `bool`, `rune`, `byte` | L1 | `int` is 64 bits on the 64-bit targets (target property); arithmetic wraps (`add.wrap`); division by zero traps `div0`; `MIN / -1` yields `MIN` (select) |
| `string` | L1 | immutable (ptr, len) UTF-8 bytes; indexing is byte indexing; `for range` decodes runes (Section 15.1 item 3 difference); conversion `[]byte(s)` is a copy |
| arrays, slices (ptr, len, cap), `append`, `copy`, `len`, `cap` | L1 | slice header = struct of three words; every index `bounds`; `append` growth via `frt_go_grow` |
| `struct`, embedding, methods (value and pointer receivers) | L1 | embedding flattens fields; methods get an explicit receiver |
| `map[K]V` | L2 | open-addressing table of the runtime support; iteration order is randomised in Go and deterministic here (documented difference) |
| interfaces (non-empty and `any`), type switches, type assertions | L2 | (type id, data) pair; method sets resolved in a closed world; `call.ind` through an itab |
| `go f(x)` | L1 | `routine.spawn` (micro routine if depth is statically bounded) |
| `chan T` (buffered, unbuffered), `close`, `range ch`, `select`, `<-` | L1 | `$chan[T, cap: N]`, zero cap = rendezvous; `chan.send`/`chan.recv`; `select` -> `$select` |
| `sync.WaitGroup`, `sync.Mutex`, `RWMutex`, `Once`, `sync/atomic` | L1 | `RoutineWaitGroup`, `Guarded[T]`, `atomic.*` |
| `context.Context` | L2 | `CancelToken` plus timer-wheel deadline |
| `defer`, `panic`, `recover` | L2 | `$defer`; `panic` -> trap `abort` class; `recover` only inside a deferred function -> shim frame |
| generics (type parameters) | L1 | monomorphised for requested/used instances (closed set) |
| closures | L1 | captured variables as an environment struct |
| `reflect`, `unsafe.Pointer` conversions, `plugin`, `go:linkname`, `go:generate` | REFUSED | `unsafe` only under `$unsafe`; PGX-2, PGX-3 |
| `os/exec`, `net`, `os`, `syscall` | L0 | capability-gated; never interpreted as code |
| `cgo` | not provided | the Go side is not embedded; C is reached by `$lang: "c"` |
| `encoding/gob`, `html/template` parse of runtime text, `text/template` | REFUSED | PGX-1, PGX-10 |

### 26.6.2 Front end

| Item | Value |
| :--- | :--- |
| provider | `go_tool` (the `go` command with its `compile`/`vet` tools) |
| minimum version | go1.22 |
| probe | `["go", "version"]`, expected pattern `^go version go1\.[0-9]+(\.[0-9]+)? [a-z0-9]+/[a-z0-9]+$` |
| capabilities probed | `["go", "env", "GOOS", "GOARCH", "GOFLAGS", "CGO_ENABLED"]` (CGO forced off); `["go", "list", "-e", "-json", "<pkg>"]` on the unit; `go vet` available for the type check |
| invocation | `["go", "build", "-gcflags=-S", "-trimpath", "-o", "<tmp>"]` with `GOFLAGS=-mod=vendor`, `GOPROXY=off`, `GOTOOLCHAIN=local`, `CGO_ENABLED=0` set explicitly; declarations read from `go/parser`-class JSON of `go list` |
| hash pin | `sha256` of the `go` binary and of `GOROOT/pkg/tool` listing; mismatch `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| offline | `GOPROXY=off`, vendored modules only; missing module `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| dev host | `go version go1.26.8 linux/amd64`; sample below run with `go run` |

### 26.6.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | `int` -> int 64 (target property); `string` -> struct { ptr<int8>, intptr }; slice -> struct { ptr, intptr len, intptr cap }; interface -> struct { type id, ptr } |
| calls/ABI | direct -> `call`; method values and closures -> (function, env) struct; interface methods -> `call.ind` via itab; L0 export through `//export` is refused (cgo) |
| memory model | escape analysis result (`-gcflags=-m` class output) decides stack (`alloca`) versus `$vmem` allocation; all indexing `bounds`; nil pointer dereference -> `trap.if` null |
| strings | byte-indexed UTF-8; `string(rune)` encodes; `[]rune(s)` decodes with replacement char for invalid bytes (Go semantics kept, MARSHAL_LOSSY only at the Vetra boundary) |
| collections | slices native; `map` through `frt_go_map_*`; no generic `container/*` beyond what the closed set contains |
| exceptions/errors | `error` interface values returned normally -> `Result[T, ForeignError::Go]` when the last result is `error`; `panic` -> trap `abort`, `recover` converts to `Err` at a boundary |
| concurrency/async | `go` -> `~> $routine` (or `$micro_routine`, 128 to 512 bytes stack when bounded); channels -> `$chan[T, cap: N]` (lock-free ring in `$vmem`); `select` -> fair randomised poll; mutexes ASYNC (park, never block a worker) |
| generics/templates | monomorphised; constraint interfaces resolved at translation time |
| dynamic dispatch | itab per (interface, type) pair from the closed world; empty interface carries a type id compared with `icmp.eq` |
| GC/ownership interplay | Go GC replaced by the runtime support arena collector (`frt_go_gc_*`) or by region allocation where escape analysis proves lifetime; no finalizers; values lent to Vetra are pinned handles (H) |

### 26.6.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_go_grow` | slice growth for `append` | COMPUTE | growth bounded by block limit (MSX-1, MSX-2 on `len + n`) |
| `frt_go_map_get` | map lookup (also `set`, `delete`) | COMPUTE | hash seed fixed per run for reproducibility |
| `frt_go_chan_make` | create a channel with capacity | COMPUTE | capacity bounded; lowers to `$chan` allocation in `$vmem` |
| `frt_go_select` | multi-way select over channel ops | ASYNC | fair poll; parks the routine |
| `frt_go_gc_safepoint` | cooperative collection point | SYNC-GATE | only when the arena collector is used |
| `frt_go_panic` | raise a Go panic value | COMPUTE | feeds the `$defer`/`recover` shim |
| `frt_go_waitgroup` | WaitGroup add/done/wait | ASYNC | `RoutineWaitGroup` |
| `frt_go_context_deadline` | deadline timer on the timer wheel | ASYNC | `CancelToken` integration |

### 26.6.5 Marshaling

| Vetra type | Go type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int8`..`int64`, `uint8`..`uint64`, `float32/64`, `bool` | same-width Go types | Z | `int`/`uint` mapped to the 64-bit width of the target |
| `Slice[T]` | `[]T` | V | header rebuilt from (ptr, len); capacity = len; retaining after the call is rejected |
| `str` | `string` | V | bytes borrowed; UTF-8 validity checked on conversion to `str` |
| `Arr[T:N]` | `[N]T` | Z | same bytes |
| `@repr(C) $struct` | `struct` | Z | Go field order and alignment; layout read from `go tool compile` output; mismatch X |
| `$chan[T, cap: N]` | `chan T` | H | channel handle owned by the routine runtime |
| `$handle[T]` | goroutine result via channel | H | result delivered on a one-slot channel |
| `Result[T, E]` | `(T, error)` | C | error converted at the shim to `ForeignError::Go{message}` |
| `$fn` | `func` value | H | function handle plus environment; no cgo |
| `Option[T]` | `*T` / `(T, bool)` | C | nil pointer = `None` |

### 26.6.6 Reverse emitter notes

- VBF to Go (profile `idiom`): a package with one file per module; functions become package-level functions; `struct` entities become `struct` types in declaration order; integer ops use explicit conversions; `add.ovf` -> helper `addExact`.
- Structured control flow: Go has `goto` and labelled `break`/`continue`: reducible CFGs use `for`/`switch`; irreducible flow uses `for { switch state { ... } }` or `goto` under profile `compact` (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget).
- Residuals: `routine.spawn` -> `go`, `chan.send`/`chan.recv` -> `ch <- v` / `<-ch`, `routine.yield` -> `runtime.Gosched()`; `$vmem` tier pointers, `stmac.step` and `async.*` need the `vetrart` package shim (`ERR_TRANSLATE_EMIT_SHIM_MISSING`).
- Not representable: `ptr<T, tier>` (shim type `vetrart.Ptr[T]`), `unreachable` with registered status (emitted as `panic(vetrart.Trap(code))`), SIMD vectors (loops), unsigned 128-bit integers (pairs).
- Names starting with a lowercase letter are package-private; exported functions are capitalised by the DCVBF export flag.

### 26.6.7 Security notes

| Rule | Effect for Go |
| :--- | :--- |
| PGX-1, PGX-2 | no `plugin.Open`, no `reflect.Value.Call` on runtime names, no `text/template` execution of runtime text, no `go:linkname` |
| PGX-3, PGX-4 | `plugin` and `syscall.Exec` of runtime strings refused; the only Go provider is `go_tool` |
| PGX-5, PGX-7 | `GOPROXY=off`, vendored modules hashed (`go.sum` verified), no network, `GOTOOLCHAIN=local` so no toolchain download |
| PGX-6 | `exec.Command` only with an argument vector and capability; `exec.Command("sh", "-c", s)` is refused as shell-string construction |
| PGX-10 | `encoding/gob`, `encoding/json` into `interface{}` with type switches that construct arbitrary types: gob refused, json allowed with schema types only |
| PGX-9 | no embedded Go runtime; goroutines are Vetra routines inside the module's domain; `unsafe` only under `$unsafe` |
| data races | the Vetra borrow checker is applied to captured variables; an unsynchronised shared write across `go` statements is `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` |
| forbidden | `os/exec` shell strings, `net/http/pprof`, `runtime/debug.SetGCPercent` abuse, `unsafe.Pointer` arithmetic outside `$unsafe` |

### 26.6.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| `go` missing | `ERR_TRANSLATE_FRONTEND_MISSING` | `go front end not installed: go_tool` |
| go older than 1.22 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `go1.X is older than the minimum go1.22` |
| module not vendored | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` | `module 'm' not vendored (GOPROXY=off)` |
| `reflect` / `plugin` | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `package 'reflect' is not in the base subset` |
| cgo import | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `import "C" is not provided; use $lang "c"` |
| racy capture | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` | `variable 'x' written by two routines without synchronisation` |
| channel element not representable | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `chan of interface type cannot cross the boundary` |
| map iteration order relied upon | `ERR_TRANSLATE_NONDETERMINISTIC` | `Go map order is randomised; sort the keys` |
| goroutine panic uncaught | `ERR_TRN_FOREIGN_EXCEPTION` | `Go panic bridged to Err(Go)` |

### 26.6.9 Test plan

Sample (run on the dev host: `go run t.go`, go1.26.8; two workers read jobs 1..4 from a buffered channel and send squares to a results channel):

```go
package main

import (
	"fmt"
	"sync"
)

func main() {
	jobs := make(chan int, 4)
	res := make(chan int, 4)
	var wg sync.WaitGroup
	for w := 0; w < 2; w++ {
		wg.Add(1)
		go func() { defer wg.Done(); for j := range jobs { res <- j * j } }()
	}
	for i := 1; i <= 4; i++ { jobs <- i }
	close(jobs)
	wg.Wait()
	close(res)
	s := 0
	for r := range res { s += r }
	fmt.Println("sum_sq=", s)
}
```

Real output: `sum_sq= 30` (1+4+9+16; note the space after `=` from `Println`).

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `go_worker_pool_lowered` | two `go` statements become two `routine.spawn`, two channels with capacity 4 | `sum_sq= 30` |
| `go_chan_rendezvous` | `make(chan int)` lowers to zero capacity rendezvous | send parks until recv (no OS block) |
| `go_select_fair` | `select` over two ready channels is fair over many rounds | both served within 10 percent (expected by reasoning from the poll rule) |
| `go_defer_lifo` | three deferred calls | run in reverse order, also on panic |
| `go_cgo_not_provided` | `import "C"` in a block | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` |
| `go_map_order_flagged` | `range` over a map used for output order | `ERR_TRANSLATE_NONDETERMINISTIC` |

```vetra
$fn:"sum_sq_go"(int32 n) -> int64 {
    $var: int64 total <- 0;
    $lang_block: ($lang <- "go", $kind <- "body", $name <- "sum_sq_go_blk", $mode <- native_transpile, $capture <- [n], $out <- [total]) {
        ch := make(chan int64, n)
        for i := int64(1); i <= int64(n); i++ { ch <- i * i }
        close(ch)
        for v := range ch { total += v }
    }
    $ret total;
}
```

## 26.7 JavaScript (`$lang: "js"`, lang_id 7)

Base version: an ES2023 subset executed through node (V8) as provider. A statically typeable subset (typed locals, numeric loops, typed arrays, arrays and Maps of known element types, plain classes with a fixed shape) lowers to L1/L2 VBF. Everything else is REFUSED or kept as an L3 sealed_payload (section 21, section 23). The id `js` is PENDING CONVENTION R15-POLY-01 (registry rule of section 24).

End-to-end lowering of JavaScript to VBF and DCVBF (design, add-only; the base subset below stays normative): [`../platform/vdk/translational/javascript-and-typescript-lowering/0-index.md`](../platform/vdk/translational/javascript-and-typescript-lowering/0-index.md).

### 26.7.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `let`, `const`, block scope, TDZ | L1 | typed from `$in` signatures (FTYP) or inferred; a read in the dead zone is a trap `trap.if` |
| `var`, function-scoped hoisting | L1 | only when hoisting is trivial (declared before first use); else REFUSED |
| `number` | L1 | always `float` kind f64; a variable proven integer-valued and in range may use an `int` (checked, `add.ovf.s`) |
| `BigInt` | L2 | `int1k` through `frt_js_bigint_*`; mixing with `number` is a TypeError value (section 7) |
| `string`, template literals | L2 | UTF-16 code unit semantics kept (`length` counts units); tagged templates REFUSED |
| `Array` of one element type | L2 | growable, `frt_js_array_*`; holes and mixed element types REFUSED |
| `Float64Array`, `Int32Array`, other typed arrays | L1 | `array`/slice of the element type, bounds checked (`bounds`) |
| `Map`, `Set` of known key and value types | L2 | SwissTable-backed, insertion order kept; key `NaN`/`-0` rules by SameValueZero |
| object literal with fixed keys | L1 | becomes a `struct` (no name in VBF, DCVBF keeps names); computed keys REFUSED |
| `class` (fields, methods, static, single `extends`) | L2 | vtable for overridden methods; private `#x` fields are struct fields |
| functions, arrows, closures, default and rest params | L1/L2 | closure = environment `struct` + `fn` pointer; rest of known element type |
| destructuring, spread of known arrays | L1/L2 | element count known at translation time or checked |
| `for`, `while`, `for of` over array/typed array/Map | L1 | `for in` REFUSED (enumerates names, PGX-2) |
| `try`/`catch`/`finally`, `throw` | L2 | errors are values (section 7.1); `finally` lowered to cleanup edges |
| generators `function*` | L2 | state machine, one `$struct` per state (engine rule) |
| `async`/`await` | L2 | `$handle[T]`; the loop is the engine scheduler; thenable duck typing REFUSED |
| ESM `import` of a fused name | L1 | static specifier only; resolved at translation time |
| `import()`, `require`, `eval`, `new Function`, `with`, `Proxy`, `Reflect`, `arguments` | REFUSED | PGX-1, PGX-3, PGX-2 |
| `RegExp`, `Date`, `Intl`, `JSON.stringify` of arbitrary graphs | L3 | sealed_payload run by V8; `JSON.parse` with a schema from FTYP is L2 `frt_js_json_decode`, no reviver |
| getters/setters, `Object.defineProperty`, prototype mutation | REFUSED | dynamic shape |
| `console.log`, `Math.random`, `Date.now` | L2 | bound to Vetra stdout and capability sources (`$cap`) |

L3 is allowed only when the block states `$mode: vm_bridge`; with `native_transpile` the same construct is `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` (no silent mode change, section 3.1).

### 26.7.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `node` (V8); no other JavaScript provider in the closed table (section 24) |
| Minimum version | v20.0.0 (ES2023 complete: `findLast`, `toSorted`, hashbang) |
| Probe vector | `["node", "--version"]` expects `^v[0-9]+\.[0-9]+\.[0-9]+$`; `["node", "--v8-options"]` must list `--harmony`; capability probe of syntax uses `["node", "--check", "<probe_file>"]` |
| Parser | a pinned helper script from the toolchain tree, run as `["node", "<helper>", "<block_file>"]`; it parses and emits declaration records, it never calls the block |
| Capabilities probed | ES2023 syntax (a pinned corpus file passes `--check`), `BigInt`, typed arrays, `Intl` present or absent (absent makes `Intl` blocks `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING`) |
| Pin policy | binary hash of the node executable and helper hash in the pin file (PGX-5); mismatch is `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| Offline | no network; `NODE_OPTIONS` cleared; no `node_modules` resolution (PGX-7); missing artifact `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | node v24.21.0 present on the dev host (probe prints `v24.21.0`) |

### 26.7.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | `number` -> `float` f64, `boolean` -> `int` width 1, `string` -> struct (ptr, len) of UTF-16 units, `bigint` -> `int1k`, object shapes -> `struct`, `undefined`/`null` -> a tag of an `Option` struct; `typeof null` is `"object"` kept by `frt_js_typeof` |
| Calls and ABI | every function gets an FTYP signature; a call between fused functions is `call X L`; arity mismatch is a translation error, not `undefined` padding |
| Memory model | no shared mutable captured state without an environment `struct`; typed arrays map to `$vmem` `array` with `gep.elem` + `bounds`; no out-of-bounds read returns `undefined`, it returns the `undefined` tag only for `Array`, never for typed arrays (trap) |
| Numerics | `/` is `fdiv`; `%` follows the dividend (`srem` for proven ints, `frt_js_fmod` otherwise); `Math.trunc` is a float-to-int convert with range check; `\|0` is `frt_js_to_int_wrap` (modulo 2^32); `2 ** 53 + 1` stays a double (`9007199254740992`) |
| Strings | immutable; concatenation `frt_js_string_concat`; indexing by code unit; conversion to Vetra `str` validates surrogates (lone surrogate is `ERR_TRANSLATE_MARSHAL_LOSSY`) |
| Collections | `Array.prototype.sort` without comparator is a string-order sort (`[10, 9, 1]` sorts to `1,10,9`, real node output) via `frt_js_sort_default`; with comparator it is a stable merge sort |
| Exceptions | `throw v` -> `Err` edge carrying a tagged value; uncaught reaches the block boundary as `Err(ForeignError::Js{type_name, message})` |
| Concurrency | single-threaded: one isolate = one affinity-pinned worker (section 6.2); `await` parks the Vetra routine; no `SharedArrayBuffer` in base (REFUSED) |
| Generics | none in JavaScript; specialisation is by the FTYP types of the requested signature |
| Dynamic dispatch | method call on a class with overrides -> vtable load; call on a value of unknown shape REFUSED (PGX-2) |
| GC/ownership | L1/L2 values are owned by `$vmem` scopes (no GC in lowered code); L3 payload objects stay inside V8 and cross as H handles with `frt_js_handle_retain`/`release` |

### 26.7.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_js_bigint_op` | add/sub/mul/div/shift on `int1k` | COMPUTE | size bounded (PGX-8) |
| `frt_js_string_concat` | UTF-16 concat | COMPUTE | overflow of length is a status |
| `frt_js_string_index` | code unit and code point access | COMPUTE | |
| `frt_js_array_grow` | amortised push/splice | COMPUTE | growth capped by block limit |
| `frt_js_sort_default` | default (string order) sort | COMPUTE | stable |
| `frt_js_fmod` | `%` on doubles | COMPUTE | |
| `frt_js_to_int_wrap` | ToInt32/ToUint32 | COMPUTE | |
| `frt_js_floor_div` | emission shim: integer floor division | COMPUTE | reverse emitter only |
| `frt_js_typeof` | `typeof` tag text | COMPUTE | |
| `frt_js_json_decode` | schema-driven decode | COMPUTE | schema from FTYP, no reviver, depth bounded |
| `frt_js_console_write` | console output | ASYNC | goes to the stdout capability |
| `frt_js_payload_enter` | enter a sealed payload by index | ASYNC | wraps op pay.run; isolate handoff, caller parks |
| `frt_js_handle_retain`, `frt_js_handle_release` | H handle counts | COMPUTE | release off-thread is queued (section 4.5 rule 4 analogue) |

### 26.7.5 Marshaling

| Vetra type | JavaScript type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `float64` | `number` | Z | same IEEE bits; NaN payload not preserved |
| `int32`, `uint32` | `number` | C | exact; larger ints are X except through `bigint` |
| `int64`, `uint64` | `bigint` | C | exact; `number` target is `ERR_TRANSLATE_MARSHAL_LOSSY` above 2^53 |
| `bool` | `boolean` | Z | |
| `str` | `string` | C | UTF-8 to UTF-16 copy; lone surrogates rejected on the way back |
| `Slice[float64]`, `Arr[float32:N]` | `Float64Array`, `Float32Array` | V | borrowed view over `$vmem`, detached when the call ends |
| `Slice[uint8]` | `Uint8Array`, `ArrayBuffer` | V | pinned for the call (`PinGuard`) |
| `struct` of scalars | object literal of fixed shape | C | field by field copy; extra keys are X |
| opaque V8 object | any | H | retained handle |
| `$fn` pointer | function | X | callbacks only through a declared `$export` of the same fused unit |

### 26.7.6 Reverse emitter notes

- Target ES2023 module text. VBF `int` arithmetic is emitted with `BigInt` for widths above 53 bits unless the profile is `compact`, then `Math.imul` and `>>> 0` idioms for 32-bit wrap (`add.wrap`).
- Structured control flow: loops and `if` from the structured tables (doc 34); irreducible regions use a labelled `switch` dispatch loop (`EMIT_RELOOP_FAILED` if the loop dispatcher exceeds the profile limit).
- `sdiv.fl`/`srem.fl` have no operator: emitted as `Math.floor(a / b)` for doubles, shim `frt_js_floor_div` for integers (emission shim, FRIT).
- Residuals: `$vmem` tiers, `$stmac`, atomics on non-`SharedArrayBuffer`, 128-bit-and-wider ints beyond `BigInt` limits are shims or `ERR_TRANSLATE_EMIT_UNREPRESENTABLE`.
- Profiles: `readable` keeps DCVBF names, one statement per line; `idiom` uses `for of`, arrows, `const`; `compact` uses short generated names and bit idioms; `strict` forbids shims (`EMIT_SHIM_MISSING` instead).
- Not representable: raw pointers, `$unsafe` casts, `$const_time` (the JIT of V8 may branch on secrets; re-audit note only).

### 26.7.7 Security notes

- PGX-1 (`eval`, `Function`, `setTimeout(string)`, `import()` of data), PGX-3 (`require(var)`), PGX-2 (`for in`, `obj[name]` with runtime name, `Reflect`) are REFUSED at lowering; JSON keys such as `__proto__`, `constructor`, `then` are ordinary Map keys (MSX-11, MSX-12).
- PGX-6: node is started from an argument vector with explicit environment and `--disallow-code-generation-from-strings`, `--no-experimental-fetch`, no permission to the network; PGX-7 on the parser helper.
- PGX-9: L3 payloads run in a V8 isolate in a helper process (`$isolate: process`) with no ambient authority (no `fs`, `child_process`, `net` modules exposed); V8 flags pinned.
- PGX-10: no `v8.deserialize` or structured clone of untrusted bytes; PGX-11: module top level runs only in the block init phase of allow-listed fused modules.
- Forbidden APIs: `Function`, `eval`, `vm`, `child_process`, `worker_threads` code strings, `process.binding`.

### 26.7.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `node` not found | ERR_TRANSLATE_FRONTEND_MISSING | javascript front end `node` not found on the pinned path |
| node older than v20 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | node `<v>` is below the minimum v20.0.0 |
| `eval` or `new Function` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| `for in`, dynamic key | ERR_TRANSLATE_LOWERING_FORBIDDEN | lookup by runtime name is forbidden (PGX-2) |
| object of unknown shape, mixed array | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | value has no static type; use `$mode: vm_bridge` |
| `number` to `int64` above 2^53 | ERR_TRANSLATE_MARSHAL_LOSSY | `number` cannot hold the value exactly |
| lone surrogate in `str` | ERR_TRANSLATE_MARSHAL_LOSSY | string is not valid UTF-16 for UTF-8 conversion |
| payload bytes differ from pinned hash | ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH | sealed payload hash does not match the section |
| block syntax error | ERR_TRN_BLOCK_TYPE_ERROR | javascript syntax error at `<line>:<col>` |

### 26.7.9 Test plan

Host: node v24.21.0. Sample run under `/root/.tmp/langb/` (file `js_sum.js`, `js_dyn.js`).

Test `js_numeric_semantics_match_host`:

```javascript
function sumSquares(n) {
  let s = 0;
  for (let i = 1; i <= n; i++) { s += i * i; }
  return s;
}
const a = new Float64Array([1.5, 2.5, 3.0]);
let t = 0; for (let i = 0; i < a.length; i++) t += a[i];
console.log(sumSquares(10), t, 7 / 2, Math.trunc(-7 / 2), -7 % 3, 2 ** 53 + 1, (0.1 + 0.2).toString());
console.log([1, 2, 3].map((x) => x * 2).join(","), typeof null, [10, 9, 1].sort().join(","));
```

Real host output: `385 7 3.5 -3 -1 9007199254740992 0.30000000000000004` then `2,4,6 object 1,10,9`. The lowered L1/L2 program must print identical text (the doubles, `%` sign, default sort order, `typeof null`).

Test `js_utf_units_and_samevaluezero_match_host` (`js_dyn.js`): real host output `object 1 true 4 3` then `1 true false false true` (`"a<emoji>b".length` is 4 units, spread gives 3 code points, `0 === -0` true, `Object.is(0, -0)` false, `NaN === NaN` false, `[NaN].includes(NaN)` true).

Test `js_fused_decl_block_lowers_to_typed_core` (shape of section 14.1; parser checked):

```vetra
$lang_block: ($lang <- "js", $kind <- decl, $name <- "js_math", $mode <- native_transpile, $export <- [sum_squares]) {
    function sum_squares(n) {
        let s = 0;
        for (let i = 1; i <= n; i++) { s += i * i; }
        return s;
    }
}
$fn:"total"(int32 n) -> int32 {
    $ret js_math.sum_squares(n);
}
```

Expected: `total(10)` is 385; the verifier finds only L1 ops (no `pay.run`, no `frt_js_*` import); a body block with captures:

```vetra
$fn:"scale_sum"(&mut Arr[float64:3] buf) -> float64 {
    $var: float64 acc <- 0.0;
    $lang_block: ($lang <- "js", $kind <- body, $name <- "js_body", $mode <- native_transpile, $capture <- [&buf], $out <- [acc]) {
        let t = 0;
        for (let i = 0; i < buf.length; i++) { t += buf[i]; }
        acc = t;
    }
    $ret acc;
}
```

Expected for `buf = [1.5, 2.5, 3.0]`: `7` (matches host `t`); expected by reasoning for the Vetra side.

Test `js_eval_block_is_refused`: block text `eval("1+1")` under `native_transpile` yields `ERR_TRANSLATE_LOWERING_FORBIDDEN` naming PGX-1 and the foreign span; expected by design, not run (engine not built).

Test `js_regexp_requires_payload_mode`: a `RegExp` literal under `native_transpile` is `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`; under `vm_bridge` it becomes one FPAY entry run by `pay.run`, hash checked before first use (`PAYLOAD_HASH_MISMATCH` when one byte is flipped). Expected by design.

## 26.8 TypeScript (`$lang: "ts"`, lang_id 8)

Base version: type erasure to the JavaScript subset of section 26.7 plus the declared types, which are fed into FTYP (the foreign type section of the PGLM/FTYP family, doc 32). The provider is `tsc`, which is not installed on the dev host; the erased JavaScript is then lowered exactly as a `js` block. TypeScript types are a compile-time contract only: the lowering trusts a declared type only where the checker proved it and re-checks it at every marshaling boundary. The id `ts` is PENDING CONVENTION R15-POLY-01.

End-to-end lowering of TypeScript to VBF and DCVBF (design, add-only): [`../platform/vdk/translational/javascript-and-typescript-lowering/6-typescript.md`](../platform/vdk/translational/javascript-and-typescript-lowering/6-typescript.md).

### 26.8.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| everything in the JavaScript base subset (section 26.7.1) | as there | after erasure; levels inherited |
| type annotations on locals, params, returns | L1 | become FTYP entries; `number` is f64, `bigint` is `int1k`, `boolean`, `string` as in JavaScript |
| `interface`, `type` alias of object shape | L1 | becomes a `struct` (field order = declaration order, recorded in FTYP) |
| literal unions of numbers or strings, `enum` (non-const, numeric) | L1 | numeric `enum` -> `int`; string unions -> small tag + table in DATA |
| tuples, readonly arrays | L1/L2 | fixed-length tuple -> `struct`; `readonly` -> shared borrow |
| generics on functions and classes | L1 | monomorphised for requested signatures only (section 3.5 rule) |
| optional `?` and `\| undefined`, `\| null` | L1 | `Option` struct; strict null checks required (`strictNullChecks` is part of the pinned config) |
| `as const`, `satisfies`, `readonly`, `unknown` narrowing by `typeof` | L1 | erased or compile-time narrowing |
| `class` with parameter properties, `implements`, `abstract` | L2 | as JavaScript classes; `abstract` has no instance |
| `declare` ambient declarations, `.d.ts` | L0 | `abi_stub` through a declared FTYP signature; no body lowered |
| `any` | REFUSED | no static type; `unknown` is allowed only when narrowed in the same function |
| type assertions `x as T` that narrow without proof | L2 | allowed with a runtime check `frt_ts_assert_shape`; `as any`, `<any>` REFUSED |
| decorators, namespaces with merged declarations, `const enum` cross-file inlining | REFUSED | dynamic or whole-program semantics |
| conditional/mapped/template-literal types | L1 | erased; only the instantiated result type reaches FTYP; unresolved type parameters are REFUSED |
| JSX/TSX | REFUSED | reaches only through the `html` language (section 26.9) |
| `import type`, `export type` | L1 | erased; value imports are static specifiers as in JavaScript |

### 26.8.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `tsc` (TypeScript compiler), run with `node` as its runtime; closed provider table entry (section 24) |
| Minimum version | 5.0.0 (decorator-metadata and `satisfies` stable; `verbatimModuleSyntax`) |
| Probe vector | `["tsc", "--version"]` expects `^Version [0-9]+\.[0-9]+\.[0-9]+$`; `["tsc", "--help", "--all"]` must list `--strict`, `--noEmit`, `--target`, `--declaration` |
| Run vector | `["tsc", "--target", "ES2023", "--module", "ESNext", "--strict", "--noImplicitAny", "--removeComments", "--declaration", "--outDir", "<scratch>", "<block_file>"]`; the emitted `.js` and `.d.ts` feed section 26.7 and FTYP |
| Capabilities probed | target `ES2023`, `strict`, `declaration`, `isolatedModules` accepted |
| Pin policy | hash of the `tsc` entry script and of the `lib.*.d.ts` set it uses (PGX-5); `typescript` must come from the pinned tool tree, never from the unit tree |
| Offline | no `@types` fetch (PGX-7); only the pinned default libs; a missing `.d.ts` is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | not installed on the dev host (`tsc` absent); a build there reports `ERR_TRANSLATE_FRONTEND_MISSING`; the JavaScript half (node v24.21.0) is present |

### 26.8.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | FTYP from checker output: `number` -> f64, a `number` annotated through a `$in` int type of the Vetra signature -> that `int`; structural object types -> `struct`; unions of literals -> `int` tag |
| Calls and ABI | exported functions require explicit parameter and return annotations (inference at an export is `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`) |
| Memory model | as JavaScript; `readonly` and `Readonly<T>` select shared borrow in FTYP and forbid stores in the lowered body |
| Strings | as JavaScript (UTF-16 units); string literal unions are compared by tag, not by text |
| Collections | `Array<T>` with a known `T` -> L2 array; `Record<string, T>` -> Map L2 (string keys inert, MSX-11); `Set<T>`, `Map<K, V>` as JavaScript |
| Exceptions | as JavaScript; `catch (e: unknown)` yields a tagged value; typed `throws` is not part of TypeScript |
| Concurrency | `async`/`await`, `Promise<T>` -> `$handle[T]`; `Promise.all` of a fixed array -> join of handles |
| Generics | monomorphised per requested instantiation, instances named by FTYP type ids (no names in plain VBF); unbounded recursion of type instantiation is bounded by block limits (PGX-8) |
| Dynamic dispatch | interface method call on a value whose class set is closed in the unit -> vtable switch; open set REFUSED |
| GC/ownership | as JavaScript; erased types never change ownership, a `readonly` borrow is the only ownership information used |
| Erasure rule | the lowering uses the types the checker accepted; a diagnostic of `tsc` (code `TS` plus number) is forwarded as a note and any error aborts (`ERR_TRN_BLOCK_TYPE_ERROR`), never "emit anyway" |

### 26.8.4 Runtime-support imports

TypeScript adds a few closed names; all others come from section 26.7.4 (`frt_js_*`).

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_ts_assert_shape` | check a narrowed value against its FTYP struct | COMPUTE | traps with the type id and path |
| `frt_ts_enum_name` | numeric `enum` reverse mapping (value to member text) | COMPUTE | table in DATA, closed |
| `frt_ts_tag_of` | literal union tag from text | COMPUTE | unknown text is an error value |
| `frt_ts_record_get` | `Record<string, T>` read | COMPUTE | key is data, never a member name |
| `frt_js_payload_enter` | residual payload entry (shared) | ASYNC | only when the block is `vm_bridge` |

### 26.8.5 Marshaling

| Vetra type | TypeScript type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `float64` | `number` | Z | as JavaScript |
| `int32` | `number` (declared `int32` brand in the `.d.ts`) | C | range checked on entry |
| `int64`, `uint64` | `bigint` | C | exact |
| `str` | `string` | C | as JavaScript |
| `struct` | `interface` / type alias with the same fields | C | exact field set; extra or missing fields are X (excess property rule is enforced at run time) |
| `Slice[float64]` | `Float64Array` | V | borrowed view |
| `Option[T]` | `T \| undefined` | C | `null` only if the declared type includes it |
| numeric enum | `enum` | C | unknown incoming value is `Err` (checked conversion, section 4.4) |
| `$handle[T]` | `Promise<T>` | H | settled once; double settle is an error |
| untyped `any` | `any` | X | rejected |

### 26.8.6 Reverse emitter notes

- Emit `.ts` text with explicit types from VBF types and DCVBF names: `int` of width up to 32 -> `number` with a `// int32` brand comment (profile `readable`) or `bigint` for 64 bits; `struct` -> `interface`; the generated declaration file `.d.ts` is the companion output (section 9.3 of this document lists `.wasm` + `.d.ts` bindings).
- Structured control flow and shims as in section 26.7.6; `sdiv.fl` -> `Math.floor(a / b)`.
- Residual: `$vmem` tiers and `$stmac` need shims; unions with several scalar members need a tagged form; raw pointers and `$unsafe` are not representable (`EMIT_UNREPRESENTABLE`).
- `strict` profile emits `"strict": true` assumptions only; `compact` omits annotations except where required by exports.
- A round trip (`.ts` to VBF to `.ts`) is checked by tokens of the exported signatures only (`EMIT_ROUNDTRIP_FAILED` on mismatch).

### 26.8.7 Security notes

- Same PGX set as JavaScript (PGX-1, PGX-2, PGX-3). The compiler itself (`tsc`) runs under PGX-6 and PGX-7: argument vector only, no network, read-only unit tree, no plugins (`--plugins`, language service plugins are refused), no `paths` mapping that leaves the tree.
- PGX-5: the TypeScript version and its default library set are pinned by hash; a project `tsconfig` found in the unit tree is not read, the pinned flags above are the only configuration.
- Types are not a security boundary: every boundary value is re-validated (`frt_ts_assert_shape`); `as` never skips that check at an export.
- Forbidden: `any` at exports, `// @ts-ignore` and `@ts-expect-error` (they hide checker errors; refused with `ERR_TRN_BLOCK_TYPE_ERROR`), triple-slash `reference path`, `require` through `import x = require()`.

### 26.8.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `tsc` absent | ERR_TRANSLATE_FRONTEND_MISSING | typescript front end `tsc` not found; install the pinned toolchain |
| `tsc` below 5.0.0 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | tsc `<v>` is below the minimum 5.0.0 |
| checker error | ERR_TRN_BLOCK_TYPE_ERROR | typescript error `<code>` at `<line>:<col>`: `<text>` |
| `any` at an export | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | exported signature needs a precise type |
| `@ts-ignore` | ERR_TRN_BLOCK_TYPE_ERROR | checker suppression comments are not allowed |
| decorator or namespace merge | ERR_TRANSLATE_LOWERING_UNSUPPORTED | construct not in the typescript base subset |
| excess property at boundary | ERR_TRANSLATE_MARSHAL_UNSUPPORTED | object has fields not declared in the struct |
| unresolved generic | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | type parameter has no requested instantiation |

### 26.8.9 Test plan

Host: `tsc` is not installed on the dev host, so every expected value below is derived by reasoning and not run on the dev host. The erased JavaScript is run by node v24.21.0 in test `ts_erased_body_matches_js_host`.

Test `ts_decl_and_body_block_lower` (parser checked):

```vetra
$lang_block: ($lang <- "ts", $kind <- decl, $name <- "ts_geom", $mode <- native_transpile, $export <- [area]) {
    interface Rect { w: number; h: number }
    function area(r: Rect): number { return r.w * r.h; }
}
$fn:"rect_area"(float64 w, float64 h) -> float64 {
    $var: float64 out <- 0.0;
    $lang_block: ($lang <- "ts", $kind <- body, $name <- "ts_call", $capture <- [w, h], $out <- [out]) {
        out = area({ w: w, h: h });
    }
    $ret out;
}
```

Expected by reasoning: `rect_area(3.0, 4.5)` is `13.5`; FTYP holds struct `Rect` with two f64 fields; the erased JavaScript has no `interface` text.

Test `ts_erasure_output_is_plain_js` (expected by reasoning): input `function add(a: number, b: number): number { return a + b; }` erases to `function add(a, b) { return a + b; }` and FTYP records `fn(f64, f64) -> f64`.

Test `ts_erased_body_matches_js_host`: the erased JavaScript below is run with node v24.21.0 (real run, file `js_sum.js` family); the TypeScript source has the same body with annotations.

```typescript
function sumSquares(n: number): number {
  let s: number = 0;
  for (let i = 1; i <= n; i++) { s += i * i; }
  return s;
}
console.log(sumSquares(10), 7 / 2, -7 % 3);
```

Expected: `385 3.5 -1` (the values of the real node run in test `js_numeric_semantics_match_host`, section 26.7.9, for the same expressions).

Test `ts_any_export_is_refused`: `export function f(x: any): number { return x; }` gives `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` at the export; expected by reasoning.

Test `ts_ignore_comment_is_refused`: a block whose line is preceded by `// @ts-ignore` gives `ERR_TRN_BLOCK_TYPE_ERROR` (suppressions refused); expected by reasoning.

Test `ts_excess_property_is_rejected_at_boundary`: marshaling `{ w: 1, h: 2, extra: 3 }` into struct `Rect` yields `ERR_TRANSLATE_MARSHAL_UNSUPPORTED`; expected by reasoning.

## 26.9 HTML (`$lang: "html"`, lang_id 9)

Base version: a DOM-less structural template form. Elements, attributes and text are lowered to a constant tree stored in DATA, plus generated emit/serialize functions that read that tree. There is no browser, no DOM object model, no event loop and no script execution; the provider is `builtin_markup`, built into the Vetra toolchain (section 24). A `script` element is accepted only when its text is a JavaScript block of the same fused unit (section 26.7). The id `html` is PENDING CONVENTION R15-POLY-01.

### 26.9.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| elements with explicit start and end tags, void elements | L1 | tag name interned in a closed table (HTML living standard names) or kept as a custom-element name string in DATA |
| attributes (name, value) | L1 | names from the closed global/element table or `data-*` / `aria-*`; value is inert text |
| text nodes, character references (`&amp;`, `&#x41;`) | L1 | decoded at translation, stored as UTF-8; unknown named reference is REFUSED |
| comments | L1 | kept in the tree only with profile `readable`; dropped by default (not part of the semantic form) |
| doctype | L1 | recorded as a flag in the root record |
| whitespace-only text between block elements | L1 | collapsed by the HTML whitespace rule only when `$flags` has `collapse`; default keeps bytes |
| implied end tags (`<p>` closed by next block), implied `html/head/body` | REFUSED | structural form requires explicit nesting (`ERR_TRANSLATE_BLOCK_SYNTAX`) |
| `<style>` element | L1 | its text is a `css` block of the same fused unit (section 26.10), stored as a rule table reference |
| `<script>` element, inline text | L1/L2 | text is handed to the `js` front end as a decl block of the same fused unit and lowered by section 26.7; `src=`, `type=importmap`, `async`/`defer` loading REFUSED |
| event-handler attributes (`onclick=` etc.), `javascript:` URLs | REFUSED | evaluation of a string as code (PGX-1) |
| `<iframe>`, `<object>`, `<embed>`, `<link rel=...>`, `<base>`, `<meta http-equiv=refresh>` | REFUSED | ambient fetch or navigation (PGX-3, PGX-7) |
| `<template>`, `<slot>`, shadow DOM | REFUSED | needs a live DOM |
| form controls | L1 | structural nodes only; submission is not modelled |
| tree queries `find_by_id`, `child_count`, `attr`, `text_of` | L1 | generated functions over the constant tree |
| serialization `render` | L2 | HTML5 serialization algorithm (escaping of `& < > "` and nbsp), `frt_html_escape` |
| dynamic insertion of content | L2 | through exported emit functions with typed `str` arguments (escaped), never by string concatenation into markup |
| quirks mode, error recovery of malformed markup | REFUSED | well-formed input only |

### 26.9.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `builtin_markup` (HTML and CSS are built in); no external tool, no network |
| Version | the toolchain version string (the provider has no separate binary); minimum is the first toolchain that ships the HTML grammar table of the pinned standard snapshot |
| Probe vector | `["vetrac", "provider", "probe", "builtin_markup"]` expects `^builtin_markup [0-9]+\.[0-9]+\.[0-9]+ html=[0-9]{4}-[0-9]{2}-[0-9]{2}$` (spelling of the probe subcommand is PENDING, section 24) |
| Capabilities probed | grammar snapshot date, entity table size, limits (max nodes, max depth) |
| Pin policy | the HTML grammar and entity tables are hashed (PGX-5); a toolchain with a different table hash changes the translation cache key |
| Offline | always offline; no entity or schema download |
| Host example | no host tool is needed (built in); there is no HTML executable to run, so expected values below are derived by reasoning, not run on the dev host |

### 26.9.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | node record `struct { kind u8, tag u16, first_attr u32, attr_count u16, first_child u32, child_count u32, text_off u32, text_len u32 }`; node ids are `int` indexes |
| Calls and ABI | exported functions: `render() -> str`, `node_count() -> int32`, `find_by_id(str) -> Option[int32]`, `attr(int32, str) -> Option[str]`, `text_of(int32) -> str`; FTYP lists them |
| Memory model | the tree is a constant DATA blob (section 6 of doc 4), read-only, referenced by `gaddr`; access is `gep.elem` + `bounds` |
| Strings | UTF-8 text pool in DATA; attribute values and text are slices into it; no copy until `render` |
| Collections | attributes are an array sorted by source order (kept, order is observable in serialization); `class` is one value (not split) |
| Exceptions | no exceptions; lookups return `Option`; an index out of range is a trap |
| Concurrency | pure functions over immutable data: COMPUTE, safe to call from any routine |
| Generics | none |
| Dynamic dispatch | none; the embedded `script` block is an ordinary `js` block with its own `call X L` entries |
| GC/ownership | no foreign objects; returned `str` from `render` is owned by the caller (`C`), tree reads are borrows |
| Emit tables | the serializer is driven by a table of void elements and escaping classes in DATA (EMHT, doc 32), so the engine adds no per-tag code |

### 26.9.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_html_escape` | escape text or attribute value | COMPUTE | table driven, output bound checked |
| `frt_html_serialize_node` | serialize one subtree to a buffer | COMPUTE | iterative with an explicit stack, depth limit (PGX-8) |
| `frt_html_find_id` | first node with an `id` attribute | COMPUTE | linear scan or the generated id table |
| `frt_html_text_collect` | concatenated descendant text | COMPUTE | |
| `frt_html_void_table` | closed void-element table | COMPUTE | constant, shared |

### 26.9.5 Marshaling

| Vetra type | HTML form | Class | Rule |
| :--- | :--- | :-: | :--- |
| `str` (document) | serialized markup text | C | produced by `render`; escaping always applied |
| `str` (content hole) | text node | C | argument to an emit function; escaped, never parsed as markup |
| `int32` node id | node reference | Z | index into the tree; stable for the unit |
| `Option[str]` | attribute value | C | absent attribute is `None` |
| `Slice[uint8]` | raw bytes | X | HTML is text; bytes must be valid UTF-8 first |
| DOM object, `Element`, `Document` | none | X | no DOM exists |
| `$fn` handler | `on*` attribute | X | handlers are wired in Vetra code, not in markup |

### 26.9.6 Reverse emitter notes

- VBF to HTML is defined for the node-tree form only: a function that builds a node tree in DATA and a `render` over it is emitted as HTML text for the constant part; computed content becomes a documented placeholder comment list (`readable`) or `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` (`strict`).
- Control flow is not representable in HTML. Loops and branches in the VBF body are residual constructs: the emitter refuses them unless a `js` companion block is emitted for the `script` element (section 26.7.6), in which case the HTML carries only the structure.
- Names come from DCVBF (`id` and `class` values are data, preserved verbatim); shims: none (no runtime in the output).
- Profiles: `readable` indents two spaces and keeps comments; `idiom` uses lower-case tags and double-quoted attributes; `compact` removes inter-element whitespace and optional quotes where the standard allows; `strict` forbids anything but the structural form.
- Not representable: arithmetic, `$vmem`, pointers, any VBF op outside the tree builders.

### 26.9.7 Security notes

- PGX-1: no event-handler attributes, no `javascript:` URL, no inline style expression; PGX-3 and PGX-7: no `src`, `href` fetch, no `iframe`, no `link`/`base`; navigation attributes are inert strings.
- Injection: content holes are escaped at serialization (the same rule as MSX-6: text is inert, never rescanned); `render` never re-parses its own output.
- PGX-8: limits on nodes, depth, attribute count, text bytes and entity expansion per block; a numeric character reference above `10FFFF` or a surrogate is rejected.
- PGX-10 and PGX-11 do not apply (no deserialization, no import). A `script` element's JavaScript falls under section 26.7.7 with no ambient authority (no DOM objects exist for it to reach).
- Forbidden: parsing with the HTML error-recovery algorithm of a browser (it would accept malformed input differently from other parsers).

### 26.9.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| missing end tag, implied element | ERR_TRANSLATE_BLOCK_SYNTAX | explicit end tag required for `<tag>` at `<line>:<col>` |
| unknown named character reference | ERR_TRANSLATE_BLOCK_SYNTAX | unknown character reference `&name;` |
| `on*` attribute or `javascript:` URL | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| `iframe`, `link`, `base`, `src` on `script` | ERR_TRANSLATE_LOWERING_FORBIDDEN | element or attribute causes ambient loading |
| `template`, `slot` | ERR_TRANSLATE_LOWERING_UNSUPPORTED | construct not in the html base subset |
| `script` text outside the js subset | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | embedded script is not lowerable (see the js diagnostics) |
| node or depth limit | ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED | block exceeds `<limit>` |
| bytes marshaled as HTML | ERR_TRANSLATE_MARSHAL_UNSUPPORTED | markup content must be UTF-8 text |
| control flow emitted to HTML | ERR_TRANSLATE_EMIT_UNREPRESENTABLE | HTML cannot express computation |

### 26.9.9 Test plan

No HTML tool exists to run; all expected values are derived by reasoning, not run on the dev host.

Test `html_tree_lowers_and_serializes` (parser checked):

```vetra
$lang_block: ($lang <- "html", $kind <- decl, $name <- "page_tpl", $mode <- native_transpile, $export <- [render, node_count]) {
    <section id="card" class="box"><h1>Title</h1><p>Hello &amp; welcome</p></section>
}
$fn:"page_text"() -> str {
    $ret page_tpl.render();
}
$fn:"page_nodes"() -> int32 {
    $ret page_tpl.node_count();
}
```

Expected: `page_nodes()` is 6 (elements `section`, `h1`, `p` plus text nodes `Title`, `Hello & welcome`; plus the root record counted as node 0); `page_text()` is `<section id="card" class="box"><h1>Title</h1><p>Hello &amp; welcome</p></section>` (attribute order kept, `&amp;` re-escaped on output).

Test `html_script_is_a_js_block` (parser checked; the script text is lowered by section 26.7):

```vetra
$lang_block: ($lang <- "html", $kind <- decl, $name <- "page_js", $mode <- native_transpile, $export <- [render]) {
    <button id="go">Go</button>
    <script>
    function on_go(n) { return n + 1; }
    </script>
}
```

Expected: a js decl block named after `page_js` is created in the same fused unit and exports `on_go`; the verifier finds no `pay.run`. Expected by reasoning.

Test `html_escape_is_total`: a `str` hole `"<b>&\""` passed to an emit function serializes as `&lt;b&gt;&amp;&quot;` inside an attribute value and `&lt;b&gt;&amp;"` in text. Expected by reasoning.

Test `html_event_attribute_is_refused`: `<a onclick="f()">x</a>` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN`; expected by reasoning.

Test `html_implied_end_tag_is_refused`: `<p>one<p>two` gives `ERR_TRANSLATE_BLOCK_SYNTAX`; expected by reasoning.

Test `html_roundtrip_is_stable`: serialize(parse(serialize(parse(x)))) equals serialize(parse(x)) for the section sample; expected by reasoning.

## 26.10 CSS (`$lang: "css"`, lang_id 10)

Base version: declarative rule tables. Style rules are lowered to constant tables in DATA (selector programs, specificity, declarations in source order) and the cascade is a runtime-support resolver that answers "which value does property P have on node N" for the node tree of an `html` block (section 26.9). The provider is `builtin_markup`. There is no layout, no paint, no animation and no network fetch. The id `css` is PENDING CONVENTION R15-POLY-01.

### 26.10.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| style rule with selector list and declaration block | L1 | one table row per (selector, declaration set); source order index kept for the cascade |
| type, class, id, universal selectors | L1 | compiled to a selector program (match ops over a node record) |
| attribute selectors `[a]`, `[a=v]`, `[a~=v]`, `[a^=v]`, `[a$=v]`, `[a*=v]` | L1 | value compare on inert text |
| combinators: descendant, child `>`, adjacent `+`, general `~` | L1 | program with bounded back-tracking (depth limit, PGX-8) |
| pseudo-classes `:first-child`, `:last-child`, `:nth-child(an+b)`, `:not(simple)`, `:empty`, `:root` | L1 | structural, computed from the tree |
| pseudo-classes of state (`:hover`, `:focus`, `:visited`) and pseudo-elements | REFUSED | need user state and a rendering tree |
| specificity (a, b, c) | L1 | packed into one `int` per selector; `:not` takes the argument specificity |
| `!important`, origin order, source order | L1 | cascade key is (important, specificity, order); one author origin in base |
| value kinds: number, length (`px`, `em`, `rem`, `%`), color (named, `#rgb`, `#rrggbb`, `rgb()`), keyword, string | L1 | typed value cell; colors become `uint32` RGBA |
| shorthand properties (`margin`, `padding`, `border`, `font`) | L1 | expanded at translation to longhands by a closed table |
| inheritance and `inherit`, `initial` | L2 | inherited-property table; walks the parent chain in `frt_css_resolve` |
| custom properties and `var()` | L2 | resolved with cycle check (a cycle is the guaranteed-invalid value); no `@property` |
| `calc()` of lengths of the same unit | L2 | constant folded when units agree; mixed units resolved against supplied context values |
| `@media`, `@supports`, `@container`, `@layer`, nesting | REFUSED | need an environment or extend the cascade (not in base) |
| `@import`, `url()`, `@font-face`, `image-set()` | REFUSED | ambient fetch (PGX-3, PGX-7) |
| `@keyframes`, `transition`, `animation` | REFUSED | time-based, no runtime in base |
| `expression()`, `behavior`, `-moz-binding`, `@charset` tricks | REFUSED | PGX-1 (legacy script in style) |
| layout, paint, box tree, hit testing | REFUSED | not a rendering engine |

### 26.10.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `builtin_markup`, shared with `html`; no external tool and no network |
| Version | toolchain version; the CSS grammar snapshot is part of the probe |
| Probe vector | `["vetrac", "provider", "probe", "builtin_markup"]` expects `css=` followed by a snapshot date (spelling PENDING, section 24) |
| Capabilities probed | selector level (4 subset), property table size, color table, limits (rules, selectors per rule, depth) |
| Pin policy | property table, shorthand table, color table and grammar hashed (PGX-5); part of the translation cache key |
| Offline | always offline |
| Host example | built in, no host executable to run; expected results below are derived by reasoning, not run on the dev host |

### 26.10.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | rule row `struct { sel_off u32, sel_len u16, spec u32, order u32, decl_off u32, decl_count u16 }`; declaration `struct { prop u16, important u8, vkind u8, v0 u64 }`; property ids come from the closed property table |
| Calls and ABI | exports: `resolve(int32 node, str prop) -> Option[str]`, `resolve_color(int32 node, str prop) -> Option[uint32]`, `resolve_length(int32 node, str prop, float64 em) -> Option[float64]`; FTYP lists them |
| Memory model | all tables are read-only DATA, referenced by `gaddr`; selector programs are byte arrays interpreted by `frt_css_match` |
| Strings | property and keyword names are interned ids (no names in plain VBF; DCVBF keeps them); values are typed cells, text only for strings and url-free identifiers |
| Collections | rules in source order; an index by (last compound type/class/id) is generated for fast candidate selection, the order key is not changed by the index |
| Exceptions | none; unknown property in input is a translation warning and the declaration is dropped as the standard says only when profile `lenient` is set, otherwise `ERR_TRANSLATE_BLOCK_SYNTAX` |
| Concurrency | pure functions, COMPUTE |
| Generics | none |
| Dynamic dispatch | none: matching is table driven |
| GC/ownership | none; returned `str` is owned by the caller (C) |
| Cascade | for node N and property P: collect rows whose selector matches N and which declare P; the winner has the greatest `(important, spec, order)`; if none, inherited property takes the parent's computed value, else the initial value from the property table |

### 26.10.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_css_match` | run a selector program on a node | COMPUTE | bounded steps per call |
| `frt_css_specificity` | combine (a, b, c) into one `int` | COMPUTE | each of a, b, c saturates at 255 |
| `frt_css_resolve` | cascade + inheritance for one property | COMPUTE | the resolver of this section |
| `frt_css_var_expand` | `var()` substitution with cycle check | COMPUTE | expansion size bounded (MSX-15 style) |
| `frt_css_calc_eval` | evaluate a `calc()` tree against context | COMPUTE | overflow is a status |
| `frt_css_color_parse` | color text to RGBA | COMPUTE | closed color table |
| `frt_css_value_text` | serialize a value cell to text | COMPUTE | shortest round-trip number text |

### 26.10.5 Marshaling

| Vetra type | CSS form | Class | Rule |
| :--- | :--- | :-: | :--- |
| `str` | property name, keyword, value text | C | name is an input to a table lookup, never a member name (PGX-2) |
| `uint32` | color | Z | `0xRRGGBBAA` |
| `float64` | number or length in px | Z | unit conversion happens inside the resolver |
| `Option[str]` | computed value | C | `None` when the property is unset and not inherited |
| `int32` | node id | Z | from the html tree of the same unit |
| stylesheet text | rule table | X | a stylesheet is only accepted as a block, not as a runtime `str` |
| `Slice[uint8]` | any | X | |

### 26.10.6 Reverse emitter notes

- VBF to CSS is defined for the rule-table form: a recognized rule table in DATA (the FRIT/EMHT shape, doc 32) is emitted as a stylesheet in source order with longhands re-folded into shorthands only under profile `idiom`.
- Computation (the resolver, `calc` evaluation, `var()` expansion) is residual: the emitter outputs the declarations and shims none; code outside table shapes is `ERR_TRANSLATE_EMIT_UNREPRESENTABLE`.
- Structured control flow does not exist in CSS; the relooper is not used (`EMIT_RELOOP_FAILED` is never produced).
- Profiles: `readable` one declaration per line; `idiom` shorthands and short hex colors; `compact` no whitespace; `strict` only longhands and full colors.
- Not representable: any VBF function body, pointers, `$vmem`, selectors with state pseudo-classes (they cannot exist in the table anyway).

### 26.10.7 Security notes

- PGX-1: no `expression()`, no `behavior`, no script in values; PGX-3 and PGX-7: no `@import`, no `url()` of any scheme, no font loading; a `url(` token is refused, not fetched.
- PGX-2: property names are table lookups; a name not in the closed table is an error or a dropped declaration by profile, never a runtime lookup by name.
- PGX-8: bounded rule count, selector length, nesting of `:not`, `var()` expansion size and `calc` depth; a `var()` bomb (`--a` references `--b` twice, doubling per level) is stopped by the expansion bound (the same rule as MSX-15/MSX-16).
- Timing side channels of `:visited` are removed by not implementing the state pseudo-class.
- Forbidden: parsing text found in data as a stylesheet at run time (no `CSSStyleSheet.replace` analogue), because a stylesheet is code-like input that selects behavior.

### 26.10.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| syntax error in a rule | ERR_TRANSLATE_BLOCK_SYNTAX | css syntax error at `<line>:<col>` |
| unknown property (strict profile) | ERR_TRANSLATE_BLOCK_SYNTAX | unknown css property `<name>` |
| `@import`, `url()` | ERR_TRANSLATE_LOWERING_FORBIDDEN | ambient loading is forbidden in css blocks |
| `expression()` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| `@media`, `@supports`, nesting | ERR_TRANSLATE_LOWERING_UNSUPPORTED | at-rule or construct not in the css base subset |
| state pseudo-class or pseudo-element | ERR_TRANSLATE_LOWERING_UNSUPPORTED | selector needs a rendering or user-state model |
| `var()` cycle | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | custom property cycle yields the invalid value |
| rule, selector or expansion limit | ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED | css block exceeds `<limit>` |
| non-table stylesheet at run time | ERR_TRANSLATE_MARSHAL_UNSUPPORTED | stylesheet text must be a block |

### 26.10.9 Test plan

No CSS tool exists on the host; all expected values are derived by reasoning, not run on the dev host.

Test `css_cascade_specificity_and_order` (parser checked; the node ids come from the html sample of section 26.9.9):

```vetra
$lang_block: ($lang <- "css", $kind <- decl, $name <- "theme", $mode <- native_transpile, $export <- [resolve]) {
    .box { color: red; margin: 4px }
    #card.box { color: blue }
    p { margin: 0 !important }
    section > p { margin: 8px }
}
$fn:"card_color"(int32 node) -> str {
    $ret theme.resolve(node, "color");
}
```

Expected, for the tree `<section id="card" class="box"><h1>Title</h1><p>Hello</p></section>`: `resolve(section, "color")` is `blue` (specificity (1,1,0) beats (0,1,0)); `resolve(section, "margin")` is `4px`; `resolve(p, "margin")` is `0` (the `!important` rule beats the more specific `section > p` rule, specificity (0,0,2)); `resolve(h1, "color")` is `blue` because `color` is inherited and the parent value is used.

Test `css_specificity_packing`: selectors `#a .b c` and `.b .b .b` have specificity (1,1,1) and (0,3,0); the packed ints compare as 1,1,1 greater than 0,3,0. Expected by reasoning (ids outweigh any number of classes up to the 255 saturation, which is the documented bound).

Test `css_inheritance_and_inherit_keyword`: `p { color: inherit }` under `section { color: green }` yields `green` on `p`; `margin` is not inherited and yields the initial `0` when no rule sets it. Expected by reasoning.

Test `css_var_cycle_is_invalid`: `a { --x: var(--y); --y: var(--x); color: var(--x) }` has no `color` value (guaranteed-invalid, so the property is unset) and a translation warning `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` in strict profile. Expected by reasoning.

Test `css_import_is_refused`: `@import url(x.css);` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN`. Expected by reasoning.

Test `css_color_parse_table`: `#f00`, `#ff0000`, `rgb(255, 0, 0)`, `red` all produce `0xFF0000FF`. Expected by reasoning.

Test `css_roundtrip_table_to_text`: emit(parse(sheet)) with profile `readable` re-parses to the identical table (DATA hash equal). Expected by reasoning.

## 26.11 WebAssembly (`$lang: "wasm"`, lang_id 11)

Base version: WebAssembly core 2.0 (MVP plus sign-extension, non-trapping float-to-int, multi-value, reference types basics, bulk memory, fixed-width SIMD) in text (`wat`) and binary (`.wasm`) form. A module is lowered op by op into VBF; structured control flow (`block`, `loop`, `if`, `br`, `br_if`, `br_table`) becomes VBF blocks and edges. Linear memory is a bounded `$vmem` region; imports are capability-gated. Untrusted modules can alternatively run under `vm_bridge` with `wasmtime` (Section 3.4).

### 26.11.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `i32`, `i64`, `f32`, `f64`, `v128` | L1 | `v128` -> `vec` of 16 bytes (`i8` x 16 or the lane type the op names) |
| numeric ops (`i32.add`, `i64.mul`, `f64.sqrt`, ...) | L1 | `i32.add` -> `add.wrap`; `i32.div_s` -> `sdiv` (traps `div0`, `overflow` exactly as wasm); `rem_s` -> `srem`; shifts mask the count (`shl.def` after `and`); `f32.min/max` NaN rules via select sequences |
| conversions, `trunc_sat`, `reinterpret` | L1 | `i32.trunc_f64_s` -> `fptosi` (traps); `trunc_sat` -> `fptosi.sat`; `reinterpret` -> `bitcast` |
| locals, globals (mutable and immutable) | L1 | locals SSA; mutable globals are `$vmem` slots (`load`/`store`) |
| `block`, `loop`, `if`/`else`, `br`, `br_if`, `br_table`, `return` | L1 | blocks with typed results become edge arguments; `br_table` -> `switch` with default |
| `call`, `call_indirect` | L1 | `call_indirect` = table bounds check + signature check (`trap.if`) then `call.ind`; a null or mistyped entry traps `unreachable` class |
| linear memory `load`/`store` (all widths), `memory.size`, `memory.grow`, bulk `memory.copy`/`fill` | L1 | effective address = base + u32 index + offset computed in 64 bits; `bounds` against the current size; `memory.grow` via `frt_wasm_memory_grow`; copy -> `memmove` |
| tables, `ref.null`, `ref.func`, `externref` | L2 | funcref table of function entity ids; `externref` is an opaque handle (H) |
| exports (functions, memory, globals) | L1 | become module exports with FTYP signatures |
| imports (functions, memory, globals) | L0/L2 | host functions only through declared capabilities (below); no ambient authority |
| WASI preview 1 functions | L2 | capability-mapped (`fd_write`, `clock_time_get`, `random_get`, `args_get`, `proc_exit`); each requires an explicit `$cap` entry |
| threads and atomics (shared memory) | L2 | `atomic.*` ops on a shared region; `wait`/`notify` -> park ops; off by default |
| exception handling proposal, GC proposal, component model | not in base | `ERR_TRANSLATE_LOWERING_UNSUPPORTED`; component model is an extension (Section 27) |
| memory64, relaxed SIMD, tail calls | L1 behind capability bits | memory64 uses `intptr`; tail calls -> `tailcall`; relaxed SIMD has a deterministic profile only |
| custom sections `name`, DWARF | metadata | feed DCVBF names; never executed |

### 26.11.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `wasmtime` (validation, text-to-binary conversion, `vm_bridge`), `wasm_ld` (link C/Rust objects into a module), `wasm_opt` (optional size/speed pass, off by default) |
| binary modules | parsed and validated by the engine's own reader per function; no provider is needed to lower a `.wasm` binary |
| minimum version | wasmtime 24 or newer; wasm-ld from LLVM 18 or newer; wasm-opt version 117 or newer |
| probe | `["wasmtime", "--version"]`, pattern `^wasmtime [0-9]+\.[0-9]+\.[0-9]+`; `["wasm-ld", "--version"]`, pattern `^LLD [0-9]+\.[0-9]+\.[0-9]+`; `["wasm-opt", "--version"]`, pattern `^wasm-opt version [0-9]+` |
| capabilities probed | `wasmtime wast` or `compile` on an empty module for the feature flags (simd, bulk-memory, reference-types, threads, memory64); recorded as capability bits in the unit |
| hash pin | `sha256` of each tool binary and of each input `.wasm` (Section 24, PGX-5); a module with a different hash than the pin is `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` |
| offline | no module download; `.wasm` bytes come from the read-only unit tree |
| dev host | wasmtime, wasm-ld and wasm-opt are not installed on the dev host; `rustc --print target-list` lists 9 wasm triples, but no wasm-ld or sysroot is available to link; clang can target wasm32 only when a sysroot is present (real result: `stdio.h` not found without it) |

### 26.11.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | `i32` -> int 32, `i64` -> int 64, `f32`/`f64` -> float kinds 2/3, `v128` -> `vec`; `funcref` -> function entity id (int 32 index into the table), `externref` -> opaque handle |
| calls/ABI | wasm functions become VBF functions with the wasm signature (multi-value results -> struct); imports are IMP_FUNC entities bound only to capability grants |
| memory model | one linear memory = one `$vmem` region (`vmem.alloc`) with byte size `pages * 65536`; every access: 64-bit effective address, `bounds` against the current size (never removed, MSX-1), then `load`/`store` with alignment hint only; out-of-range traps `oob` (6) |
| strings | none; text is bytes in linear memory; (ptr, len) pairs cross the boundary as class V views into the region |
| collections | tables of funcref/externref; typed element checks on `call_indirect` |
| exceptions/errors | traps map 1:1 to VBF traps: unreachable -> `unreachable`, div by zero -> `div0`, int overflow -> `overflow`, OOB -> `oob`, stack exhaustion and fuel -> trap reason of the VVM table; at the boundary -> `Err(ForeignError::WasmTrap{kind, backtrace})` |
| concurrency/async | no threads by default; with the threads capability shared memory + `atomic.*`; `memory.atomic.wait32` parks the routine (ASYNC) |
| generics/templates | none |
| dynamic dispatch | `call_indirect` only, through the verified table; the table is module-owned and its entries are function ids, never raw addresses |
| GC/ownership interplay | no GC (the GC proposal is out of base); the linear memory is owned by the module instance and freed when the instance is dropped; `externref` handles are retained/released through `frt_wasm_ref_retain` |

Capability sandbox: every import resolves to an entry of the unit's `$cap` list (for example `clock_none`, `fd_stdout`, `random_seed_fixed`); an import without a grant fails verification (`ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION`); memory size, table size, call depth and fuel are bounded by the `$cap` limits (PGX-8, PGX-9).

### 26.11.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_wasm_memory_grow` | grow linear memory within the capability limit | ASYNC | returns the old page count or -1 as wasm; commits through `vmem.migrate`/realloc |
| `frt_wasm_table_grow` | grow a table | COMPUTE | bounded |
| `frt_wasm_fuel_check` | decrement fuel at loop back edges and calls | COMPUTE | traps when exhausted; deterministic accounting |
| `frt_wasm_host_call` | call a granted host function | ASYNC | argument types checked against the import signature |
| `frt_wasm_ref_retain` | retain/release an `externref` handle | COMPUTE | class H bookkeeping |
| `frt_wasm_wasi_dispatch` | WASI preview 1 entry for granted functions only | ASYNC | unknown function number is `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN` |

### 26.11.5 Marshaling

| Vetra type | wasm type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int32`, `uint32` | `i32` | Z | signedness lives in the ops |
| `int64`, `uint64` | `i64` | Z | |
| `float32`, `float64` | `f32`, `f64` | Z | NaN payloads canonicalised under the deterministic profile |
| `$vec[uint8, 16]` | `v128` | Z | |
| `Slice[T]` / `str` | (i32 ptr, i32 len) into linear memory | V | view bound to the call; the pointer is an offset into the region, bounds-checked |
| `$own Buffer[T]` | memory region copy | C | copy into guest memory through the module's allocator export |
| `Arr[T:N]` | N elements in linear memory | C | copy; zero-copy only when the Vetra array is the memory region itself |
| `$struct` | fields laid out by the guest ABI | C | layout from the module's exported size/offset functions or the DCVBF layout record |
| `$fn` | table index | H | funcref index in the module's table |
| `Result[T, E]` | (status i32, payload) | C | trap -> `Err(WasmTrap)` |
| `bool` | `i32` | Z | only 0 and 1 accepted |

### 26.11.6 Reverse emitter notes

- VBF to wasm (profile `compact` or `strict`): emits a binary module (and `wat` under profile `readable`); VBF integer types of widths 32 and 64 map directly; narrower widths are masked or sign-extended after each op; widths above 64 are lowered to pair arithmetic; `float` kinds 2 and 3 only (f16/bf16/f80/f128 -> `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` unless a soft-float shim is enabled).
- Structured control flow: VBF's CFG is re-looped into `block`/`loop`/`if`/`br_table` with the stackifier algorithm; irreducible flow uses a `loop` + `br_table` state dispatcher (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget).
- Residuals: `ptr<T, tier>` become 32-bit (or 64-bit under memory64) offsets into one region (tiers other than 2 need an import-based shim); `async.*`, `chan.*`, `routine.*` map to imported host functions of the `vetra_rt` import module; `atomic.*` need the threads feature.
- Not representable: 256-bit pointers, multiple address spaces beyond one memory, VBF `svec`, exact trap numbers beyond the six wasm trap kinds (collapsed, noted in a custom section).
- Imports/exports named by DCVBF name records; collisions get a numeric-free suffix from the name record.

### 26.11.7 Security notes

| Rule | Effect for WebAssembly |
| :--- | :--- |
| PGX-1, PGX-3 | no `WebAssembly.compile(string)` style evaluation; modules are loaded only from pinned bytes; `dlopen`-like instantiation by runtime name is refused |
| PGX-5 | each `.wasm` is pinned by hash (the payload hash of FPAY when sealed) and verified before instantiation |
| PGX-8 | module size, function count, locals count, memory pages, table size, call depth, fuel are all bounded; a decoder consumes exactly the bytes given (MSX-4) |
| PGX-9 | capability sandbox is the base design: memory and tables owned by the instance, no ambient file/network/clock/random; `$isolate: wasm` is this same mode |
| PGX-11 | the start function runs only in the block init phase; imports it calls need grants |
| determinism | NaN canonicalisation, no relaxed SIMD, fixed fuel accounting; clocks and random are granted capabilities only |
| untrusted code | prefer `vm_bridge` with `wasmtime` or the L1 lowering with `bounds` on every access; both keep the guest inside its region |
| forbidden | imports named `env.eval`, host functions that take a code pointer from guest memory without table indirection, shared memory without the threads capability |

### 26.11.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| wasmtime missing for text/`vm_bridge` | `ERR_TRANSLATE_FRONTEND_MISSING` | `wasm front end not installed: wasmtime` |
| wasm-ld missing for a link step | `ERR_TRANSLATE_FRONTEND_MISSING` | `wasm_ld not installed; cannot link object files into a module` |
| feature not enabled | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | `module uses 'threads' but the unit does not grant it` |
| unsupported proposal | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `exception-handling proposal is not in the base subset` |
| import without grant | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` | `import 'wasi_snapshot_preview1.fd_write' has no capability grant` |
| module hash differs | `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` | `wasm module does not match its pinned sha256` |
| limit exceeded | `ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED` | `module declares N memory pages; limit is M` |
| runtime trap at the boundary | `ERR_TRN_FOREIGN_CRASH` | `wasm trap: out of bounds memory access` (as `Err(WasmTrap)`) |
| reverse emit of f80 | `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` | `float80 has no wasm type; enable soft float` |

### 26.11.9 Test plan

Sample (not run: wasmtime is not installed on the dev host; expected by reasoning, not run on the dev host):

```wat
(module
  (func $add (export "add") (param i32 i32) (result i32)
    local.get 0
    local.get 1
    i32.add)
  (func $div (export "div") (param i32 i32) (result i32)
    local.get 0
    local.get 1
    i32.div_s))
```

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `wasm_add_typed_core` | `add(2, 3)` lowered to `add.wrap` | `5` (by reasoning) |
| `wasm_div_by_zero_traps` | `div(1, 0)` | trap `div0` (1), `Err(WasmTrap{kind: div0})` |
| `wasm_div_overflow_traps` | `div(-2147483648, -1)` | trap `overflow` (2) |
| `wasm_oob_load_traps` | load at the last byte plus one of a one-page memory | trap `oob` (6) |
| `wasm_import_needs_grant` | module imports `fd_write` with an empty `$cap` list | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` |
| `wasm_missing_wasmtime` | run on the dev host | `ERR_TRANSLATE_FRONTEND_MISSING` for text input (true on this host) |

```vetra
$lang_block: ($lang <- "wasm", $kind <- decl, $name <- "wasm_add", $mode <- native_transpile, $cap <- [], $export <- [add]) {
    (module
      (func $add (export "add") (param i32 i32) (result i32)
        local.get 0
        local.get 1
        i32.add))
}
$fn:"call_add"() -> int32 {
    $ret wasm_add.add(2, 3);
}
```

## 26.12 Python (`$lang: "python"`, lang_id 12)

Base version: a CPython 3.12+ subset. Typed functions, locals with inferable types, numeric loops, lists/dicts/sets/tuples of known element types, comprehensions, generators as state machines and dunders per section 4.3 lower to L1/L2 VBF. Dynamic constructs are REFUSED or kept as an L3 sealed_payload that CPython runs by index (section 21, section 23). `python` is an existing registry language; this section narrows what the base accepts, the descriptor forms of sections 3.1 and 3.4 stay valid.

End-to-end lowering of Python to VBF and DCVBF in the 64-bit word format (design, add-only; the base subset below stays normative, and the points where the design refines it are listed there): [`../platform/vdk/translational/python-lowering/0-index.md`](../platform/vdk/translational/python-lowering/0-index.md).

### 26.12.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| annotated functions (PEP 484/526), inferable locals | L1 | types from annotations or inference; an unannotated parameter at an export is `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` |
| `int` | L1/L2 | `int64` with overflow check (`add.ovf.s`); `int1k` only where annotated `int1k`; overflow is `Err`/`$panic` per profile (section 3.1) |
| `float`, `complex`, `bool` | L1 | f64, `cmplx-float64`, width-1 int; `True + True` is 2 |
| `/` `//` `%` `**` | L1/L2 | `/` fdiv; `//` is `sdiv.fl`; `%` is `srem.fl` (sign follows divisor); `**` with int operands via `frt_py_int_pow` |
| `str`, f-strings with static pieces | L2 | code point semantics (`len("a<emoji>b")` is 3), UTF-8 storage with an index table; `bytes`/`bytearray` L1 |
| `list[T]`, `tuple[...]`, `dict[K, V]`, `set[T]` | L2 | one element type; dict keeps insertion order; `list(d)` yields keys in insertion order |
| comprehensions (list, dict, set, generator expression) | L1/L2 | scalar loop with an accumulator; their own scope |
| `for`, `while`, `range`, `enumerate`, `zip`, `sorted`, `sum`, `min`, `max`, `len` | L1/L2 | closed builtin table |
| generators (`yield`), `yield from` | L2 | state machine, one `$struct` per state |
| `async def`, `await` | L2 | `$handle[T]` via the bridge-owned loop; only awaiting handles and fused functions |
| classes with `__init__`, methods, properties, single inheritance | L2 | dunders to hooks per the map of section 4.3 (`$init`, `$drop`, `$repr`, `$str`, `$eq`, `$cmp`, `$hash`, `$len`, `$iter`, `$next`, `$call`, `$enter`, `$exit`, `$add`); never emitted as `__xxx__` |
| `dataclasses`, `enum`, `typing`, `collections`, `functools`, `itertools`, `contextlib` | L2 | lowered per section 13 to `$std::*` |
| `try`/`except`/`finally`/`raise`, `with` | L2 | errors are values (section 7); `with` -> `$with` |
| `__getattr__`, `__setattr__`, `__getattribute__`, metaclasses, `__new__` returning another type | REFUSED | not translatable (section 4.3) |
| `eval`, `exec`, `compile`, `getattr(obj, name)`, `setattr`, `globals()`, `locals()`, `vars()` | REFUSED | PGX-1, PGX-2 |
| `import` of an allow-listed fused name; `importlib`, `__import__`, `import_module` | L1 / REFUSED | static import only; dynamic import PGX-3 |
| `pickle`, `marshal`, `shelve`, `yaml.load` | REFUSED | PGX-10 |
| `*args`/`**kwargs` forwarding of unknown arity | REFUSED | section 3.1 limit |
| monkeypatching, `__dict__` writes, `sys.modules` edits | REFUSED | dynamic shape |
| `open`, `print`, `input`, `time`, `random` | L2 | bound to capabilities (`$cap`); `random` needs an explicit seeded generator type |
| numpy, pandas, any C-extension module | L3 | only with `$mode: vm_bridge`; sealed payload plus DLPack/buffer marshaling (section 5) |

### 26.12.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `python3` (CPython); the tree consumed one declaration at a time from `ast` |
| Minimum version | 3.12.0 (PEP 695 `type` aliases and generics, PEP 684 per-interpreter GIL) |
| Probe vector | `["python3", "--version"]` expects `^Python 3\.(1[2-9]\|[2-9][0-9])\.[0-9]+$`; capabilities by `["python3", "-I", "<probe_file>"]` where the pinned probe file prints `sys.version_info`, `sys.flags.gil` presence and whether `ast` and `tokenize` import |
| Parser run | `["python3", "-I", "-S", "<helper_file>", "<block_file>"]`; the helper calls `ast.parse` only, never `compile`/`exec` on the block |
| Capabilities probed | version tuple, free-threaded build flag (`$gil: disable` needs it), `sys.maxsize` (8 bytes expected) |
| Pin policy | interpreter hash, helper hash and stdlib tree hash in the pin file (PGX-5); `PYTHONPATH`, `PYTHONSTARTUP`, `PYTHONHOME` unset (`-I` also ignores them) |
| Offline | no `pip`, no network (PGX-7); `site` disabled with `-S`; missing wheel is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | python3 3.14.4 on the dev host (probe prints `Python 3.14.4`); `["python3", "-I", "-c", ...]` is not used by the engine (a string program), only by this author to record host output |

### 26.12.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | FTYP from annotations; `int` -> `int` width 64 (checked), `str` -> (ptr, len) UTF-8 with code point table, `list[T]` -> (ptr, len, cap) struct, `dict[K, V]` -> SwissTable struct, `tuple` -> `struct`, `None` -> `Option` tag |
| Calls and ABI | positional and keyword arguments resolved at translation time against the signature (keyword names are static); default values are evaluated once at definition and stored in DATA when constant, else REFUSED |
| Memory model | locals in SSA or `alloca`; objects owned by `$vmem` scopes; `del` drops deterministically; `__del__` -> `$drop` at scope end, not at GC time (section 4.3) |
| Numerics | `-7 // 2` is `-4` (`sdiv.fl`); `-7 % 3` is `2` (`srem.fl`); `7 / 2` is `3.5`; `2 ** 70` needs `int1k` (annotation) else `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` for overflow-prone `**`; `round(2.5)` is `2` (half to even) via `frt_py_round` |
| Strings | immutable; `len` counts code points; slicing by code point index; comparison by code point order |
| Collections | `sorted(d)` of keys is stable; `list(d)` keeps insertion order; `x % 2 == 0` filters by value; `[i for i in range(3) if i]` is `[1, 2]` |
| Exceptions | `raise` -> `Err` edge with type name and message; `KeyboardInterrupt`, `SystemExit` map to cancellation and exit, never swallowed (section 7.2); `except` clauses match by static class only |
| Concurrency | no GIL in `native_transpile`; `$gil` applies only to `vm_bridge` payload calls (`hold`, `scoped_release`, `disable`, section 6.1); `asyncio.gather` -> join set |
| Generics | PEP 695 generics and `TypeVar` monomorphised per requested instantiation; `Protocol` -> `$trait` |
| Dynamic dispatch | method call on a class with subclasses in the unit -> vtable; duck typing on unknown classes REFUSED |
| GC/ownership | lowered code has no refcounts; L3 payload objects are H handles with `Py_INCREF` held while the handle exists, dropped values queued for release under the GIL (section 4.5 rule 4) |

### 26.12.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_py_int_pow` | checked integer `**` and `pow(a, b, m)` | COMPUTE | exponent bound (PGX-8) |
| `frt_py_round` | round half to even, `ndigits` | COMPUTE | |
| `frt_py_divmod` | floor `divmod` pair | COMPUTE | uses `sdiv.fl`, `srem.fl` |
| `frt_py_str_index` | code point index and slice | COMPUTE | index table built lazily |
| `frt_py_list_grow` | amortised append/extend | COMPUTE | growth capped |
| `frt_py_dict_op` | insert/lookup/delete, insertion order | COMPUTE | keys hashed by static type (no `__hash__` lookup by name) |
| `frt_py_sort_stable` | stable sort with key table | COMPUTE | `key=` must be a fused function |
| `frt_py_repr_float` | shortest round-trip float text | COMPUTE | `0.1 + 0.2` prints `0.30000000000000004` |
| `frt_py_print_write` | print to stdout capability | ASYNC | |
| `frt_py_wrap_signed` | emission shim: wrap to a signed width | COMPUTE | reverse emitter only |
| `frt_py_trunc_div` | emission shim: truncating division | COMPUTE | reverse emitter only |
| `frt_py_gil_gate` | GIL state transition for payload calls | SYNC-GATE | bounded, never held across `await` (section 17.7) |
| `frt_py_payload_enter` | enter a sealed payload by index | ASYNC | wraps op `pay.run`; the call is on the foreign-call ring |
| `frt_py_handle_retain`, `frt_py_handle_release` | H handle counts | COMPUTE | release queued off-GIL |

### 26.12.5 Marshaling

| Vetra type | Python type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int64`, `int32` | `int` | C | unboxing from `PyLongObject`; out of range is `Err` |
| `int1k` | `int` | C | exact |
| `float64` | `float` | C | |
| `cmplx-float64` | `complex` | C | |
| `bool` | `bool` | Z | other values rejected in checked mode |
| `str` | `str` | V/C | borrowed UTF-8 view for compact ASCII/UTF-8 strings (cached UTF-8 copy once), else copy |
| `Slice[uint8]`, `$buf[uint8]` | `bytes`, `bytearray`, `memoryview` | V | PEP 3118 buffer; exporter resize locked while viewed (section 5.3) |
| `Arr[float32:N]` | NumPy array, DLPack capsule | Z | DLPack (section 5.1), C-contiguous or strided in elements |
| `list[T]` of scalars | `list` | C | element by element |
| `dict[K, V]` | `dict` | C | insertion order preserved |
| `struct` | dataclass | C | fields by position |
| `$iter[T]` | generator | H | pull handle |
| any object | `PyObject*` | H | retained handle |

### 26.12.6 Reverse emitter notes

- Emit Python 3.12 text: functions with annotations from VBF types; `int` ops with explicit wrap masks where the VBF op is `add.wrap` (Python ints do not wrap): `(a + b) & MASK` with sign fix, shim `frt_py_wrap_signed` in profile `strict`.
- Structured control flow: `while True` with `break`/`continue` and a state variable for irreducible regions (doc 34); `sdiv` (truncating) needs a shim since `//` floors: `frt_py_trunc_div`; `sdiv.fl` -> `//`; `srem.fl` -> `%`.
- Residuals: `$vmem` tiers, atomics, fixed-width floats other than f64 (`f16`, `bf16`, f80, f128 need `numpy` or are `EMIT_UNREPRESENTABLE`), raw pointers.
- Dunders: Vetra hooks are emitted as `__init__`, `__repr__` etc. only in the emitted Python text, which is the target language; the Vetra side never contains `__xxx__` (section 4 note).
- `$const_time` conversion carries the re-audit note (section 9.2 style). A wheel plus `.pyi` stubs is the companion output (section 9.2).
- Profiles: `readable` keeps DCVBF names and docstrings from recovery records; `idiom` uses comprehensions and `enumerate`; `compact` short names; `strict` no shims.

### 26.12.7 Security notes

- PGX-1 (`eval`, `exec`, `compile`, `ast.literal_eval` of data used as code), PGX-2 (`getattr`, `globals`), PGX-3 (`__import__`, `importlib`), PGX-10 (`pickle`, `marshal`, `shelve`, `yaml.load`, `torch.load` without weights only) are refused at lowering. Dict keys such as `__proto__`, `__class__`, `__init__` are ordinary keys (MSX-11).
- Payload note: the L3 payload is a code object compiled at build time by the pinned interpreter, stored in FPAY and loaded only after its hash matches; this is a load of own, hash-verified bytes, never of untrusted bytes, so PGX-10 is not weakened.
- PGX-6: interpreter started from an argument vector, `-I -S`, explicit environment (`PYTHONHASHSEED` fixed for determinism, `PYTHONDONTWRITEBYTECODE` set), no shell; PGX-7 on the parser helper.
- PGX-9: payloads run in a helper process (`$isolate: process`) or sub-interpreter (proposed) with no network, no file access beyond granted capabilities; `ctypes`, `subprocess`, `os.system`, `socket` unavailable in the payload runtime.
- PGX-11: module top-level code runs only in the block init phase of allow-listed fused modules; `.pth` files and `sitecustomize` are not read.

### 26.12.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `python3` missing | ERR_TRANSLATE_FRONTEND_MISSING | python front end `python3` not found on the pinned path |
| below 3.12 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | python `<v>` is below the minimum 3.12.0 |
| two runtimes in one process | ERR_TRN_RUNTIME_VERSION | conflicting python runtime versions in one process |
| `eval`/`exec`/`compile` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| `getattr` with runtime name | ERR_TRANSLATE_LOWERING_FORBIDDEN | lookup by runtime name is forbidden (PGX-2) |
| `pickle` use | ERR_TRANSLATE_LOWERING_FORBIDDEN | insecure deserialization is forbidden (PGX-10) |
| `__getattr__`, metaclass | ERR_TRN_UNREPRESENTABLE | dynamic attribute hooks are not translatable; use `$mode: vm_bridge` |
| unannotated export | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | exported function needs parameter and return types |
| int overflow in checked mode | ERR_TRN_FOREIGN_EXCEPTION | OverflowError: value does not fit the declared width |
| payload hash mismatch | ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH | sealed payload hash does not match the section |

### 26.12.9 Test plan

Host: python3 3.14.4 (runs of `/root/.tmp/langb/py_sum.py`, `py_more.py`, `py_eval.py`).

Test `py_numeric_and_generator_semantics_match_host`:

```python
def sum_squares(n: int) -> int:
    return sum(i * i for i in range(1, n + 1))

def evens(xs: list[int]) -> list[int]:
    return [x for x in xs if x % 2 == 0]

def gen(n: int):
    for i in range(n):
        yield i * 2

print(sum_squares(10), evens([1, 2, 3, 4]), list(gen(4)))
print(7 / 2, 7 // 2, -7 // 2, -7 % 3, 2 ** 70, 0.1 + 0.2, 5 // -2, 5 % -2)
```

Real host output: `385 [2, 4] [0, 2, 4, 6]` then `3.5 3 -4 2 1180591620717411303424 0.30000000000000004 -3 -1`. The lowered program must print the same text; `2 ** 70` needs an `int1k` annotation in the lowered form.

Test `py_str_dict_round_semantics_match_host` (`py_more.py`): real host output `3 33333333333333333333 13 2 4 (-4, 1) 0.3333333333333333` then `['b', 'a'] ['a', 'b'] [1, 2] 2` (code point length 3, `round(2.5)` 2 and `round(3.5)` 4, `divmod(-7, 2)` is `(-4, 1)`, dict insertion order, `True + True` is 2).

Test `py_fused_decl_block_lowers_to_typed_core` (parser checked):

```vetra
$lang_block: ($lang <- "python", $kind <- decl, $name <- "py_num", $mode <- native_transpile, $export <- [sum_squares]) {
    def sum_squares(n: int) -> int:
        return sum(i * i for i in range(1, n + 1))
}
$fn:"total"(int64 n) -> int64 {
    $ret py_num.sum_squares(n);
}
```

Expected: `total(10)` is 385; the generator expression is a scalar loop (no state machine needed, it is consumed in place). Body block with captures:

```vetra
$fn:"floor_pair"(int64 a, int64 b) -> int64 {
    $var: int64 q <- 0;
    $lang_block: ($lang <- "python", $kind <- body, $name <- "py_floor", $mode <- native_transpile, $capture <- [a, b], $out <- [q]) {
        q = a // b
    }
    $ret q;
}
```

Expected by reasoning (matches host `-7 // 2`): `floor_pair(-7, 2)` is `-4`, lowered to `sdiv.fl`; `floor_pair(1, 0)` traps `div0` and surfaces as `Err(ZeroDivisionError)`.

Test `py_eval_is_refused` (`py_eval.py`, host parse real: `ast.parse` gives `Module` with 2 statements, `(3, 14)`): the program `x = 1` / `print(eval("x+1"))` parses fine on the host but lowering gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` naming PGX-1; the refusal is expected by design (engine not built).

Test `py_dunder_getattr_is_untranslatable`: a class with `__getattr__` gives `ERR_TRN_UNREPRESENTABLE` with the hint to use `vm_bridge`; expected by design.

Test `py_pickle_is_refused`: `import pickle` followed by `pickle.loads(b)` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-10); expected by design.

## 26.13 R (`$lang: "r"`, lang_id 13)

Base version: the vector and data.frame core of R with exact NA semantics. Typed vectors (logical, integer, double, character), recycling, 1-based indexing, factor-free data.frames with typed columns and the closed set of vectorised functions lower to L1/L2 VBF; non-standard evaluation, environments and metaprogramming are REFUSED, and residual constructs are L3 sealed_payload run by `Rscript`'s runtime through `pay.run` (section 21, section 23). The provider is `rscript`, which is not installed on the dev host. The id `r` is PENDING CONVENTION R15-POLY-01.

### 26.13.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| atomic vectors `logical`, `integer`, `double`, `character` | L1/L2 | (ptr, len) struct plus NA encoding below; length 0 allowed; no names attribute in L1 |
| `NA`, `NA_integer_`, `NA_real_`, `NA_character_`, `NaN`, `Inf` | L1 | integer NA = minimum `int32`; logical NA = same sentinel in a 32-bit cell; double NA = NaN with payload 1954 (`0x7FF00000000007A2`), distinct from `NaN` |
| arithmetic, comparison, logic with recycling | L1/L2 | NA propagates (`NA > 1` is NA, `NA & FALSE` is FALSE, `NA \| TRUE` is TRUE); recycling by length rule, warning value when not a multiple |
| `%%`, `%/%` | L1 | `-7 %% 3` is 2 (`srem.fl`), `5 %/% -2` is -3 (`sdiv.fl`); on doubles via `frt_r_fmod_floor` |
| integer overflow | L1 | checked add/sub/mul; overflow gives NA with a warning value, not a trap |
| indexing `x[i]`, `x[-i]`, `x[lgl]`, `x[[i]]`, assignment forms | L2 | 1-based, negative exclusion, logical mask (NA index gives NA); out of range read gives NA, `[[` out of range is an error |
| `seq_len`, `seq_along`, `:`, `rep`, `c`, `rev`, `sort`, `order`, `which`, `any`, `all`, `ifelse` | L2 | `1:0` is `c(1, 0)`; closed vectorised table |
| `sum`, `prod`, `mean`, `min`, `max`, `var`, `sd`, `cumsum`, `round` with `na.rm` | L2 | `sum(c(1, NA, 3))` is NA, with `na.rm = TRUE` it is 4; `round` half to even |
| `matrix` (numeric, dim known) and `%*%`, `t` | L2 | column-major, `array` of f64 |
| `data.frame` with typed columns, `$`, `[[ "col" ]]` with a literal or schema name, `nrow`, `ncol`, `head` | L2 | stringsAsFactors false; columns are vectors; no row names beyond the integer index |
| `function`, closures over locals, `if`, `for`, `while`, `repeat`, `break`, `next`, `return` | L1 | lexical scope; no `<<-` across environments except the block's own captured cells |
| `Recall`, recursion | L1 | depth bound (PGX-8) |
| `tryCatch`, `stop`, `warning`, `stopifnot` | L2 | conditions as values; `finally` as cleanup edges; warnings collected into the result struct |
| `paste`, `paste0`, `nchar`, `substr`, `toupper`, `sprintf` with static format | L2 | code point semantics |
| `apply` family with a fused function (`sapply`, `vapply`, `lapply`, `Map`) | L2 | `vapply` needs the declared result type; `sapply` simplification rules REFUSED |
| S4, R5 Reference classes, S3 dispatch by runtime class | REFUSED | dynamic dispatch on attributes (PGX-2); a fixed `UseMethod` on a closed class set is L2 |
| `eval`, `parse(text=)`, `quote`, `substitute`, `bquote`, `deparse`, formula objects, `with`, `within`, `local` over NSE | REFUSED | PGX-1 (`eval`, `parse(text=)`), NSE has no static type |
| `get`, `assign`, `exists`, `mget`, `environment()`, `sys.call`, `match.call`, `do.call` with a string | REFUSED | PGX-2 |
| `library(x)`, `require`, `loadNamespace`, `source`, `attach` | REFUSED | PGX-3 and PGX-11 |
| `readRDS`, `load`, `unserialize`, `saveRDS` of untrusted bytes | REFUSED | PGX-10 |
| `system`, `system2`, `Sys.setenv`, `.Call`, `.C`, `dyn.load` | REFUSED | PGX-3, PGX-6 |
| `lm`, `glm`, `ggplot`, any package function | L3 | only with `$mode: vm_bridge`; sealed payload with column-oriented Arrow/buffer marshaling |

### 26.13.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `rscript` (R 4 `Rscript`); the closed provider table spells it `rscript` |
| Minimum version | 4.3.0 (native pipe `\|>`, lambda `\(x)`) |
| Probe vector | `["Rscript", "--version"]`; R prints on standard error: `^Rscript \(R\) version 4\.[0-9]+\.[0-9]+` (the engine reads both streams); capabilities by `["Rscript", "--vanilla", "<probe_file>"]` printing `.Machine$integer.max`, `.Machine$double.eps` and the ALTREP flag |
| Parser run | `["Rscript", "--vanilla", "--no-echo", "<helper_file>", "<block_file>"]`; the helper uses `parse(file = , keep.source = FALSE)` and walks language objects, it never calls `eval` on the block |
| Capabilities probed | `integer.max` is 2147483647, 64-bit doubles, UTF-8 locale available (`l10n_info`), ALTREP present |
| Pin policy | `Rscript` binary hash, helper hash, base library tree hash (PGX-5); `R_HOME`, `R_LIBS`, `R_PROFILE`, `R_ENVIRON` set by the engine, user `.Rprofile`/`.Renviron` never read (`--vanilla`) |
| Offline | no CRAN access (PGX-7); installed library tree is the pinned one; missing package is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | `Rscript` is not installed on the dev host; a build there reports `ERR_TRANSLATE_FRONTEND_MISSING` |

### 26.13.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | `logical` -> `int` width 32 (0, 1, NA sentinel), `integer` -> `int` width 32, `double` -> `float` f64, `character` -> string table struct, vector -> `struct { ptr, len }`, `data.frame` -> `struct` of column vectors plus `nrow` |
| Calls and ABI | R arguments are lazily evaluated; the base evaluates arguments eagerly and refuses functions whose body uses `missing`, `substitute` or `match.arg` on non-literals (`LOWERING_TOO_DYNAMIC`); named and positional matching is static |
| Memory model | vectors are value-semantic (copy on modify): lowered as unique ownership with an explicit copy when two names are live (R rule preserved); `[<-` on a shared vector copies first |
| Numerics | NA propagation implemented as select on the sentinel (`icmp.eq` + `select`) around each op; double NA payload kept through arithmetic only where hardware preserves it, otherwise `frt_r_na_real` is re-applied; `NaN` and NA are distinguished by payload |
| Strings | UTF-8 with code point counts; `NA_character_` is a null entry in the string table |
| Collections | no lists in base except fixed-shape `list` of named scalars (-> `struct`); ragged lists REFUSED; `NULL` is the empty vector |
| Exceptions | `stop(msg)` -> `Err(ForeignError::R{type_name, message})`; `warning` appended to the warning list (observable output) |
| Concurrency | none in base; `parallel` and futures REFUSED; the payload runtime is single-threaded per process |
| Generics | none; S3 generics on a closed class set are tables |
| Dynamic dispatch | closed `UseMethod` table only |
| GC/ownership | lowered values are `$vmem` owned; L3 payload objects (`SEXP`) are H handles pinned with `R_PreserveObject`, released with `R_ReleaseObject` through the release queue |

### 26.13.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_r_na_real` | build the R double NA value | COMPUTE | payload 1954 |
| `frt_r_is_na_real` | test NA (not NaN) | COMPUTE | bit test |
| `frt_r_int_arith` | checked integer op with NA on overflow | COMPUTE | returns value plus warning flag |
| `frt_r_fmod_floor` | `%%` and `%/%` for doubles | COMPUTE | |
| `frt_r_recycle` | recycling loop helper with length rule | COMPUTE | length product bounded (PGX-8) |
| `frt_r_vec_index` | `[`/`[[` read and write | COMPUTE | NA index rules |
| `frt_r_sum_narm` | `sum`, `mean` etc. with `na.rm` | COMPUTE | pairwise accumulation order fixed, long double accumulator emulated |
| `frt_r_sort_order` | `sort`/`order` with NA last | COMPUTE | stable, radix for small ints |
| `frt_r_df_column` | column lookup by schema name | COMPUTE | key is looked up in the FTYP column table only |
| `frt_r_paste` | `paste`/`paste0` | COMPUTE | NA becomes the text `NA` |
| `frt_r_warning_push` | record a warning value | COMPUTE | list bounded |
| `frt_r_payload_enter` | enter a sealed payload by index | ASYNC | wraps `pay.run` |
| `frt_r_handle_retain`, `frt_r_handle_release` | H handle counts | COMPUTE | |

### 26.13.5 Marshaling

| Vetra type | R type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `Slice[float64]` | `double` vector | Z | same bytes, NA payload preserved; ALTREP vectors need materialising (C) |
| `Slice[int32]` | `integer` vector | Z | `INT_MIN` is NA |
| `Slice[int32]` | `logical` vector | Z | 0, 1, `INT_MIN`; other values X |
| `Option[float64]` | `double` scalar | C | `None` is NA |
| `Slice[str]` | `character` vector | C | NA entries are `None` |
| `int64`, `uint64` | any | X | no 64-bit integer type; only through `double` when exact (`MARSHAL_LOSSY` otherwise) |
| `struct` of column slices | `data.frame` | C | equal column lengths required; row names dropped |
| `Arr[float64:R, C]` | `matrix` | V | column-major; row-major Vetra arrays need a transposed view |
| `$buf` columns | Arrow arrays | V | Arrow C data interface (section 5.2) |
| `SEXP` | any | H | preserved object |
| `$fn` pointer | `function` | X | |

### 26.13.6 Reverse emitter notes

- Emit R 4.3 text from VBF function bodies: scalars as length-1 vectors, loops as `for`/`while`, `ifelse` for `select` on vectors. Vectorisation is not recovered; the emitted code is correct but scalar-looped (`strict` profile), `idiom` recognises counted loops over a slice and emits vector ops where the table allows.
- Integer ops: `add.wrap` has no R form (overflow gives NA): emitted through `bitwAnd` idioms for 32-bit or `EMIT_UNREPRESENTABLE`; `sdiv.fl`/`srem.fl` map to `%/%` and `%%`; truncating `sdiv` needs a shim.
- Structured control flow: `repeat` + `break` and a state variable for irreducible regions (doc 34).
- Residuals: 64-bit integers, `f16`, `bf16`, pointers, `$vmem` tiers, atomics are shims or `ERR_TRANSLATE_EMIT_UNREPRESENTABLE`.
- Names come from DCVBF; R-reserved words and names with a leading dot are suffixed with an underscore and the rename is a recovery record (`EMIT_NAME_COLLISION` if the result collides).
- Profiles: `readable`, `idiom`, `compact`, `strict` as in section 25; `compact` uses the native pipe.

### 26.13.7 Security notes

- PGX-1: `eval(parse(text = ))`, `evalq`, `source`, `sys.source` of data; `body<-` and `formals<-` on runtime values; REFUSED. PGX-2: `get`, `assign`, `do.call("name")`, `match.fun(name)`. PGX-3: `library(var)`, `loadNamespace(var)`, `dyn.load`, `.Call`.
- PGX-10: `readRDS`, `load`, `unserialize`, `readRDS` of any store image are refused on untrusted bytes (R serialization can carry closures and environments, which run code on use); data exchange uses typed vectors, Arrow or CSV with a declared schema.
- PGX-6: `Rscript` started from an argument vector with an explicit environment and `--vanilla`; `system` and `pipe()` unavailable. PGX-9: payloads run in a helper process with no network, no file access beyond granted capabilities, `options(warn = 1)` fixed.
- PGX-11: `.onLoad` hooks run only for allow-listed packages in the block init phase.
- Column names such as `__proto__` or `then` are ordinary schema names (MSX-11); a runtime string never indexes an environment.

### 26.13.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `Rscript` missing | ERR_TRANSLATE_FRONTEND_MISSING | r front end `Rscript` not found; install the pinned toolchain |
| below 4.3.0 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | R `<v>` is below the minimum 4.3.0 |
| `eval`, `parse(text=)` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| `get`, `assign`, `do.call` with name | ERR_TRANSLATE_LOWERING_FORBIDDEN | lookup by runtime name is forbidden (PGX-2) |
| `library(x)` | ERR_TRANSLATE_LOWERING_FORBIDDEN | dynamic loading is forbidden (PGX-3); use a fused import |
| `readRDS` of untrusted bytes | ERR_TRANSLATE_LOWERING_FORBIDDEN | insecure deserialization is forbidden (PGX-10) |
| NSE (`substitute`, formula) | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | non-standard evaluation has no static type |
| ragged list, S4 class | ERR_TRANSLATE_LOWERING_UNSUPPORTED | construct not in the r base subset |
| 64-bit integer marshaled | ERR_TRANSLATE_MARSHAL_UNSUPPORTED | R has no 64-bit integer type |
| double to int outside 2^53 | ERR_TRANSLATE_MARSHAL_LOSSY | value is not exactly representable |
| `stop()` in payload | ERR_TRN_FOREIGN_EXCEPTION | R error `<message>` |

### 26.13.9 Test plan

`Rscript` is not installed on the dev host; every expected value below is derived by hand from the R language definition and marked "expected by reasoning, not run on the dev host".

Test `r_na_propagation_and_na_rm`:

```r
x <- c(1, NA, 3)
print(sum(x))
print(sum(x, na.rm = TRUE))
print(mean(x, na.rm = TRUE))
print(NA > 1)
print(NA & FALSE)
print(NA | TRUE)
print(is.na(NaN))
print(is.nan(NA_real_))
```

Expected by reasoning, not run on the dev host: `[1] NA`, `[1] 4`, `[1] 2`, `[1] NA`, `[1] FALSE`, `[1] TRUE`, `[1] TRUE`, `[1] FALSE`. The lowered program must distinguish NA (payload 1954) from NaN: `is.nan(NA_real_)` is FALSE.

Test `r_recycling_and_floor_ops`:

```r
print(c(1, 2, 3, 4) + c(10, 20))
print(-7 %% 3)
print(5 %/% -2)
print(1:0)
print(.Machine$integer.max + 1L)
```

Expected by reasoning, not run on the dev host: `[1] 11 22 13 24`, `[1] 2`, `[1] -3`, `[1] 1 0`, `[1] NA` (with the warning value "NAs produced by integer overflow").

Test `r_fused_decl_block_lowers` (parser checked):

```vetra
$lang_block: ($lang <- "r", $kind <- decl, $name <- "r_stats", $mode <- native_transpile, $export <- [mean_na]) {
    mean_na <- function(x) { sum(x, na.rm = TRUE) / sum(!is.na(x)) }
}
$fn:"avg"(Slice[float64] xs) -> float64 {
    $ret r_stats.mean_na(xs);
}
```

Expected by reasoning: `avg([1.0, NA, 3.0])` is `2.0` (NA in a `Slice[float64]` is the payload-1954 NaN); `avg([])` is `NaN` (0/0); the lowered code uses `frt_r_sum_narm` and `frt_r_is_na_real`.

Test `r_index_semantics`: with `x <- c(10, 20, 30)`: `x[2]` is 20, `x[-1]` is `20 30`, `x[5]` is `NA`, `x[c(TRUE, FALSE)]` is `10 30` (recycled mask), `x[[5]]` is an error `subscript out of bounds`. Expected by reasoning, not run on the dev host.

Test `r_eval_is_refused`: `eval(parse(text = "1+1"))` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` naming PGX-1; expected by design.

Test `r_readrds_is_refused`: `readRDS(path)` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-10); expected by design.

Test `r_dataframe_column_schema_lookup`: `df[["price"]]` on a data.frame whose FTYP columns are `price` and `qty` returns the price vector; `df[["missing"]]` is `NULL` (the empty vector) and `df[, "missing"]` is the error `undefined columns selected`; expected by reasoning, not run on the dev host.

## 26.14 Ruby (`$lang: "ruby"`, lang_id 14)

Base version: a blocks-and-procs subset of Ruby 3.3. Methods and blocks with statically known receivers, Integer/Float arithmetic with Ruby's floor semantics, Arrays, Hashes and Strings of known element types and the Enumerable core lower to L1/L2 VBF. Open classes, `method_missing`, runtime-name sends and `eval` are REFUSED; residual code is L3 sealed_payload run by the pinned Ruby VM through `pay.run` (section 21, section 23). The provider is `ruby`, which is not installed on the dev host. The id `ruby` is PENDING CONVENTION R15-POLY-01. Ruby carries no static types: types come from the Vetra-side signature (`$in`/`$out`, FTYP) and from local inference, so an export without them is refused.

End-to-end lowering of Ruby to VBF and DCVBF (design, add-only; the base subset below stays normative): [`../platform/vdk/translational/ruby-lowering/0-index.md`](../platform/vdk/translational/ruby-lowering/0-index.md).

### 26.14.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `Integer` | L1/L2 | `int64` checked; arbitrary precision (`2 ** 70` is 1180591620717411303424) needs the `int1k` signature type, else overflow-prone `**` is refused |
| `Float`, `true`/`false`, `nil` | L1 | f64; `nil` is the `Option` none tag; only `nil` and `false` are falsy |
| `/` `%` `divmod` `fdiv` `**` | L1/L2 | integer `/` floors (`-7 / 2` is -4, `sdiv.fl`); `%` follows the divisor (`-7 % 3` is 2, `srem.fl`); `fdiv` is float division |
| `Float#round` | L2 | half away from zero (`2.5.round` is 3, `-2.5.round` is -3), differs from Python and R |
| `String` (mutable), `Symbol`, string interpolation with typed pieces | L2 | UTF-8, character semantics; symbols interned to ids; encodings other than UTF-8/binary REFUSED |
| `Array` of one element type, `Range` | L2 | growable; `Range` as a loop bound or `step` value |
| `Hash` with known key/value types | L2 | insertion ordered; default value only as a constant; default proc REFUSED |
| methods with positional, optional, keyword and rest params | L1/L2 | keyword names are static; `**opts` of unknown keys REFUSED |
| blocks, `yield`, `block_given?`, `&block` params | L1/L2 | block becomes an inlined body or a closure struct; `yield` to a statically known block is inlined |
| `proc`, `lambda`, `->(x) {}`, `Proc#call`, `.()` | L2 | closure struct; `lambda` checks arity, `proc` pads and drops; non-local `return` from a proc that escapes its method is REFUSED |
| `Enumerable` on Array/Hash/Range (`map`, `select`, `reject`, `reduce`, `sum`, `each_with_index`, `sort_by`, `min_by`, `zip`, `each_slice`) | L2 | fused loops where the block is known; the closed method table |
| `Enumerator` (external `next`), `Fiber` | L2 | state machine, one `$struct` per state |
| `class`, `module`, `attr_accessor`, `initialize`, `include`, single inheritance, `super` | L2 | struct plus vtable; `include` of a module of the unit copies its methods; `to_s`, `inspect`, `==`, `<=>`, `hash`, `each` map to hooks (`$str`, `$repr`, `$eq`, `$cmp`, `$hash`, `$iter`) |
| `begin`/`rescue`/`ensure`/`raise`, `retry` | L2 | errors are values (section 7); rescue matches a static class list |
| `case`/`when`, `case`/`in` (pattern matching on arrays, hashes of known shape) | L2 | decision tree |
| `Comparable`, `Struct`, `Data.define` | L2 | to `struct` and hooks |
| `eval`, `instance_eval(string)`, `class_eval(string)`, `binding`, `ERB` | REFUSED | PGX-1 |
| `send`, `public_send`, `__send__`, `method(name)`, `define_method`, `const_get`, `instance_variable_get`, `method_missing`, `respond_to_missing?` | REFUSED | PGX-2 |
| `require`, `require_relative`, `load`, `autoload`, `Kernel#open` | REFUSED | PGX-3; a fused import replaces them |
| `Marshal.load`, `YAML.load`, `Psych.unsafe_load`, `ObjectSpace._id2ref` | REFUSED | PGX-10 |
| backticks, `%x`, `system`, `exec`, `spawn`, `IO.popen` | REFUSED | PGX-6 |
| reopening core classes, refinements, singleton methods on instances, `Module#prepend` | REFUSED | dynamic shape |
| `Thread`, `Mutex`, `Ractor`, `Queue` | REFUSED | base is single-fiber; concurrency goes through Vetra `$routine` outside the block |
| `Regexp`, `Time`, `Kernel#rand`, `Date`, `Set` of mixed types | L3 | sealed payload with `vm_bridge`; `rand` needs a seeded generator capability |

### 26.14.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `ruby` (CRuby/MRI) |
| Minimum version | 3.3.0 (`Data`, pattern matching stable, `Array#sum` etc.) |
| Probe vector | `["ruby", "--version"]` expects `^ruby 3\.[0-9]+\.[0-9]+`; capabilities by `["ruby", "--disable-gems", "<probe_file>"]` printing `RUBY_VERSION`, `RUBY_PLATFORM`, the Integer and Float sizes and whether `Ripper` is loadable |
| Parser run | `["ruby", "--disable-gems", "--disable-did_you_mean", "<helper_file>", "<block_file>"]`; the helper calls `Ripper.sexp` only, it never `eval`s or `require`s the block |
| Payload compile | at build time `["ruby", "--disable-gems", "<compile_helper>", "<block_file>"]` writes `RubyVM::InstructionSequence#to_binary` bytes, tied to the exact interpreter build |
| Capabilities probed | version, platform triple, `Ripper` and instruction-sequence binary support, Integer width 64-bit fixnum |
| Pin policy | interpreter hash, helpers hash, standard library tree hash (PGX-5); `RUBYOPT`, `RUBYLIB`, `GEM_HOME` unset or fixed; bundler never run |
| Offline | no gem install, no network (PGX-7); missing gem is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | `ruby` is not installed on the dev host; a build there reports `ERR_TRANSLATE_FRONTEND_MISSING` |

### 26.14.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | `Integer` -> `int` 64 (checked) or `int1k`, `Float` -> f64, `String` -> (ptr, len) UTF-8 with char index table, `Symbol` -> `int` id into a DATA symbol table, `Array[T]` -> (ptr, len, cap), `Hash[K, V]` -> SwissTable plus insertion log, `nil` -> `Option` tag, object -> `struct` |
| Calls and ABI | method dispatch resolved statically to the class table of the unit; arity and keyword checked at translation; implicit return of the last expression made explicit |
| Memory model | objects owned by `$vmem` scopes; `dup`/`clone` explicit copies; strings are mutable so aliasing of a `String` needs a unique owner or a copy (`frozen_string_literal` assumed true for literals) |
| Numerics | Integer `/` and `%` floor, `Integer#fdiv` float, `**` negative exponent gives `Rational` (REFUSED in base); `Float#round` half away from zero via `frt_rb_float_round`; `0.1 + 0.2` prints `0.30000000000000004` (shortest round trip) |
| Strings | character indexing by code point; `+` copies, `<<` mutates in place; comparison by byte order |
| Collections | `Hash` iteration in insertion order; `Array#sort` is unstable in MRI (quick sort), lowered as stable (an allowed refinement, recorded); `sort_by` stable |
| Exceptions | `raise` -> `Err` edge carrying class id and message; `ensure` -> cleanup edge; `retry` re-enters the begin region; `Interrupt`, `SystemExit` not swallowed (section 7.2 analogue) |
| Concurrency | blocks run on the caller; `Fiber`/`Enumerator#next` are state machines; no threads or Ractors; GVL not exposed |
| Generics | none; specialisation by FTYP types of the requested signature |
| Dynamic dispatch | closed class table, vtable on subclass sets; `respond_to?` against a literal symbol is a static answer; open dispatch REFUSED |
| GC/ownership | lowered code has no GC; L3 objects (`VALUE`) are H handles registered as GC roots while held (`rb_gc_register_address` class), released through the queue |

### 26.14.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_rb_int_pow` | `**` with `int1k` result | COMPUTE | exponent bound (PGX-8) |
| `frt_rb_float_round` | `round` half away from zero, digits | COMPUTE | |
| `frt_rb_divmod` | floor `divmod` | COMPUTE | uses `sdiv.fl`, `srem.fl` |
| `frt_rb_str_index` | character index and slice | COMPUTE | |
| `frt_rb_str_append` | in-place `<<` with growth | COMPUTE | cap bounded |
| `frt_rb_hash_op` | insert/lookup/delete with insertion log | COMPUTE | keys hashed by static type |
| `frt_rb_sort_stable` | stable sort/sort_by | COMPUTE | |
| `frt_rb_symbol_text` | symbol id to text | COMPUTE | table in DATA, closed |
| `frt_rb_block_call` | call a closure struct | COMPUTE | arity checked for lambdas |
| `frt_rb_inspect` | `inspect` text of base values | COMPUTE | `[1, 2, 3]`, `{a: 1}` formats of Ruby 3.3 |
| `frt_rb_puts_write` | `puts`/`print` to stdout capability | ASYNC | |
| `frt_rb_payload_enter` | enter a sealed payload by index | ASYNC | wraps `pay.run` |
| `frt_rb_handle_retain`, `frt_rb_handle_release` | H handle counts | COMPUTE | |

### 26.14.5 Marshaling

| Vetra type | Ruby type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int64`, `int32` | `Integer` | C | out of range of the Vetra type is `Err` |
| `int1k` | `Integer` | C | exact |
| `float64` | `Float` | C | |
| `bool` | `true`/`false` | Z | `nil` is X for `bool` |
| `Option[T]` | `T` or `nil` | C | |
| `str` | `String` | C | UTF-8 only; invalid encoding is `Err` |
| `Slice[int64]`, `Slice[float64]` | `Array` of `Integer`/`Float` | C | element by element; `Fiddle::Pointer`-style views not provided |
| `Slice[uint8]` | `String` (binary) | C | copy; no zero-copy view in base |
| `struct` | `Struct`/`Data` | C | positional fields |
| symbol | `Symbol` | C | via the closed symbol table; `to_sym` of data is REFUSED |
| any object | `VALUE` | H | rooted handle |
| `$fn` pointer | `Proc` | X | closures only inside the fused unit |

### 26.14.6 Reverse emitter notes

- Emit Ruby 3.3 text; VBF `int` ops become Integer ops (no wrap): `add.wrap` is emitted with a mask and sign fix through shim `frt_rb_wrap_signed`; `sdiv.fl` -> `/`, `srem.fl` -> `%`; truncating `sdiv` needs shim `frt_rb_trunc_div`.
- Structured control flow: `loop do ... break` with a state variable for irreducible regions (doc 34); counted loops as `each` over a `Range` in profile `idiom`.
- Residuals: `$vmem`, atomics, fixed-width floats other than f64, pointers (`EMIT_UNREPRESENTABLE`); VBF functions become methods of a generated module `module_function` so no global state is created.
- Blocks: a VBF closure struct with a known call site is emitted as a block, otherwise as `lambda`.
- Names from DCVBF are mapped to snake_case method names; constants and class names get an upper-case first letter (collision is `EMIT_NAME_COLLISION`).
- Profiles: `readable`, `idiom`, `compact`, `strict`; `strict` adds `# frozen_string_literal: true` and forbids shims.

### 26.14.7 Security notes

- PGX-1 (`eval`, `instance_eval`/`class_eval` with a string, `ERB`), PGX-2 (`send`, `const_get`, `define_method`, `method_missing`), PGX-3 (`require`, `load`, `autoload`), PGX-10 (`Marshal.load`, `YAML.load`, `Psych.unsafe_load`) are refused at lowering. A hash key `:__send__` or `"constructor"` is an ordinary key (MSX-11).
- Payload note: the instruction-sequence binary of a sealed payload is loaded only after its hash matches the FPAY entry and the pinned interpreter build matches; loading such binary from untrusted bytes would be unsafe and is never done.
- PGX-6: process started from an argument vector with explicit environment; no shell, backticks, `system`. PGX-9: payload runtime in a helper process with no `File`, `IO.popen`, `Socket` authority except granted capabilities.
- PGX-11: file top level runs only in the block init phase; `RUBYOPT` and `-r` preloads are not honoured.
- Forbidden APIs: `Kernel#open` with a leading pipe, `ObjectSpace`, `TracePoint` on foreign frames, `Module#const_missing` hooks.

### 26.14.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `ruby` missing | ERR_TRANSLATE_FRONTEND_MISSING | ruby front end `ruby` not found on the pinned path |
| below 3.3.0 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | ruby `<v>` is below the minimum 3.3.0 |
| `eval`, string `instance_eval` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| `send` with runtime name | ERR_TRANSLATE_LOWERING_FORBIDDEN | lookup by runtime name is forbidden (PGX-2) |
| `require` of a variable | ERR_TRANSLATE_LOWERING_FORBIDDEN | dynamic loading is forbidden (PGX-3) |
| `Marshal.load` | ERR_TRANSLATE_LOWERING_FORBIDDEN | insecure deserialization is forbidden (PGX-10) |
| `method_missing`, reopened core class | ERR_TRN_UNREPRESENTABLE | open-class dynamics are not translatable; use `$mode: vm_bridge` |
| escaping proc with `return` | ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED | non-local return from an escaping proc |
| untyped export | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | exported method needs Vetra-side types |
| `nil` into `bool` | ERR_TRANSLATE_MARSHAL_UNSUPPORTED | nil cannot be marshaled as bool |
| `Rational` result | ERR_TRANSLATE_LOWERING_UNSUPPORTED | construct not in the ruby base subset |

### 26.14.9 Test plan

`ruby` is not installed on the dev host; every expected value is derived by hand from the Ruby language definition and marked "expected by reasoning, not run on the dev host".

Test `ruby_integer_float_semantics`:

```ruby
puts(-7 / 2)
puts(-7 % 3)
p(10.divmod(3))
p((-7).divmod(2))
puts(7.fdiv(2))
puts(2 ** 70)
puts(2.5.round)
puts(3.5.round)
puts((-2.5).round)
puts(0.1 + 0.2)
```

Expected by reasoning, not run on the dev host: `-4`, `2`, `[3, 1]`, `[-4, 1]`, `3.5`, `1180591620717411303424`, `3`, `4`, `-3`, `0.30000000000000004`. The lowered form needs `int1k` for `2 ** 70` and uses `sdiv.fl`/`srem.fl` for `/`, `%`; `round` differs from the Python result for `2.5` (Python gives 2).

Test `ruby_blocks_procs_and_enumerable`:

```ruby
xs = [1, 2, 3]
puts xs.map { |x| x * 2 }.sum
sq = ->(x) { x * x }
puts sq.(4)
def twice
  yield
  yield
end
n = 0
twice { n += 5 }
puts n
```

Expected by reasoning, not run on the dev host: `12`, `16`, `10`. `twice` with a statically known block is inlined; the lambda is a closure struct.

Test `ruby_fused_decl_block_lowers` (parser checked):

```vetra
$lang_block: ($lang <- "ruby", $kind <- decl, $name <- "rb_list", $mode <- native_transpile, $export <- [doubled_sum]) {
    def doubled_sum(xs)
      xs.map { |x| x * 2 }.sum
    end
}
$fn:"dsum"(Slice[int64] xs) -> int64 {
    $ret rb_list.doubled_sum(xs);
}
```

Expected by reasoning: `dsum([1, 2, 3])` is `12`; the `map`/`sum` pair fuses to one loop with `add.ovf.s`.

Test `ruby_hash_insertion_order_and_symbols`: `h = {b: 2, a: 1}; p h; p h.keys; p h.sort.to_h` prints `{b: 2, a: 1}` (Ruby 3.4 style; Ruby 3.3 prints `{:b=>2, :a=>1}`), `[:b, :a]`, `{a: 1, b: 2}` or the 3.3 spelling; the pinned inspect format is recorded in the pin file and `frt_rb_inspect` follows the pinned version. Expected by reasoning, not run on the dev host.

Test `ruby_eval_is_refused`: `eval("1 + 1")` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-1); expected by design.

Test `ruby_send_runtime_name_is_refused`: `obj.send(name)` with a variable gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-2); `obj.send(:size)` with a literal symbol is rewritten to a direct call; expected by design.

Test `ruby_marshal_load_is_refused`: `Marshal.load(bytes)` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-10); expected by design.

## 26.15 Perl (`$lang: "perl"`, lang_id 15)

Base version: a scalar/array/hash subset of Perl 5.36+ with the context rules (scalar versus list) made explicit. Subroutines with statically known context, `my` variables of scalar/array/hash kind, string/number duality with the exact conversion rules, regular loops and `sort`/`map`/`grep` with fused blocks lower to L1/L2 VBF. Typeglobs, string `eval`, `local`-based dynamic scoping and tie are REFUSED; residual code is L3 sealed_payload run by the pinned `perl` through `pay.run` (section 21, section 23). The id `perl` is PENDING CONVENTION R15-POLY-01.

### 26.15.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| scalars `my $x` with a stable kind (integer, number, string) | L1 | kind from signature or inference; IV is `int64`, NV is f64 |
| scalars used with more than one kind (string read as number) | L2 | tagged cell `struct { tag, payload }`; `frt_pl_str_to_num` applies the Perl rule (`"10"+"5"` is 15, `"abc"` is 0 with a warning value, `"10abc"` is 10) |
| `my @a`, `my %h`, element access `$a[0]`, `$h{k}`, slices | L2 | arrays of one cell kind; hashes with string keys; `$#a`; negative index; `exists`, `delete`, `defined` |
| context: scalar and list, `wantarray` | L1/L2 | each expression is typed with its context at translation (table in 26.15.3); a subroutine whose `wantarray` value is not statically known is called in the context of its call site |
| `my $n = @a;` and `my ($f) = @a;` | L1 | array in scalar context is its length; list assignment takes the first element |
| operators `+ - * / % ** . x == != < > <=> eq ne lt gt cmp && \|\| // ! ?:` | L1/L2 | `/` is float division; `%` result has the sign of the right operand (`-7 % 3` is 2); `.` and `x` string ops; `int` truncates toward zero |
| `if/elsif/else`, `unless`, `while`, `until`, `for`, `foreach`, `last`, `next`, `redo` of the same loop | L1 | labels allowed on loops of the same sub |
| `sub` with `@_` unpacked by `my (...) = @_;` or signatures | L1/L2 | `@_` aliasing of arguments is not modelled (copy); a sub that assigns through `$_[0]` is REFUSED |
| `return`, implicit last value | L1 | in the call-site context |
| `sort { $a <=> $b }`, `map { }`, `grep { }`, `reverse`, `join`, `split` with a literal pattern string, `keys`, `values`, `each`, `scalar`, `push`, `pop`, `shift`, `unshift`, `splice` | L2 | closed builtin table; `sort` is stable by merge sort; `reverse` in scalar context reverses characters (`scalar(reverse("abc"))` is `cba`) |
| string ops `length`, `substr`, `index`, `uc`, `lc`, `sprintf` with static format | L2 | character semantics under `use utf8`, bytes otherwise (a block states one) |
| `die`, `warn`, `eval { }` block form, `$@` | L2 | errors as values; `eval { }` (block, not string) is a try region; `$SIG{__DIE__}` REFUSED |
| `my` closures (anonymous subs capturing `my` variables) | L2 | closure struct; `local` REFUSED |
| references `\@a`, `\%h`, `\&f`, `$$r`, `@$r`, `->[ ]`, `->{ }` | L2 | typed by the referent kind; `ref($x)` against a literal class name is static; ref arithmetic REFUSED |
| packages, `bless`, method calls `->method`, `@ISA`/`use parent` | L2 | closed class table of the unit; `can`/`isa` against literals static; `AUTOLOAD`, `DESTROY` as `$drop` only when static |
| regular expressions (`=~`, `s///`, `tr///`) | L3 | sealed payload; a literal `tr///` with static ranges is L2 |
| `eval "string"`, `eval $code`, `s///e` with a string, `do FILE`, `require $var`, `use` of a runtime module, `*glob = ...`, `local`, `tie`, `AUTOLOAD`, `symbolic refs (&$name)`, `no strict 'refs'` | REFUSED | PGX-1, PGX-2, PGX-3 |
| `Storable::thaw`, `retrieve`, `Data::Dumper` + `eval`, `YAML::Load` of untrusted | REFUSED | PGX-10 |
| `system`, backticks, `exec`, `open` with pipe, `qx` | REFUSED | PGX-6 |
| `BEGIN`, `CHECK`, `INIT`, `END` blocks, source filters | REFUSED | PGX-11; they run at parse time (see 26.15.9) |
| `print`, `printf`, `say`, `<STDIN>`, `time`, `rand` | L2 | bound to capabilities; `rand` needs a seeded generator |
| formats, `pos`, `study`, `$&` | REFUSED | global match state |

### 26.15.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `perl` |
| Minimum version | 5.36.0 (`use v5.36`: signatures, `say`, strict by default) |
| Probe vector | `["perl", "-v"]` expects `^This is perl 5, version [0-9]+, subversion [0-9]+ \(v5\.[0-9]+\.[0-9]+\)`; configuration probes `["perl", "-V:ivsize"]` expects `^ivsize='8';$`, `["perl", "-V:nvsize"]` expects `^nvsize='8';$`, `["perl", "-V:useithreads"]` |
| Parser | Perl cannot be parsed statically in general; the base front end is a builtin lexer/parser for the subset above that runs inside the toolchain and never starts `perl` on unvetted text |
| Check run | after the subset parser accepts the block, `["perl", "-c", "<block_file>"]` may run as a second opinion inside the sandbox; `-c` executes `BEGIN` and `use`, which is why the subset parser refuses them first (real record in 26.15.9) |
| Capabilities probed | IV and NV sizes (8 bytes), `useithreads` (a threaded build is allowed, threads are not used), `use utf8` support |
| Pin policy | interpreter hash, core library tree hash, `@INC` fixed to the pinned tree (`-I` list explicit, `.` never in `@INC`) (PGX-5); `PERL5LIB`, `PERL5OPT`, `PERLIO` unset |
| Offline | no CPAN, no network (PGX-7); missing module is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | perl v5.40.1 present on the dev host (real: `This is perl 5, version 40, subversion 1 (v5.40.1) built for x86_64-linux-gnu-thread-multi`; `ivsize='8';`, `nvsize='8';`, `useithreads='define';`) |

### 26.15.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | integer scalar -> `int` 64, number -> f64, string -> (ptr, len), tagged scalar -> `struct { tag u8, payload u64 }`, array -> (ptr, len, cap), hash -> SwissTable plus insertion log (Perl order is unspecified; the lowered order is insertion, `keys` of tests are sorted), reference -> typed `ptr` |
| Context table | `my $n = @a` scalar: length; `my ($f) = @a` list: first element; `my @b = @a` list: copy; `print @a` list; `print scalar(@a)` scalar; `return @a` in scalar context yields the length; `return (1,2,3)` in scalar context yields the last element `3` (comma operator); `my $c = keys %h` scalar: count |
| Calls and ABI | argument list flattened into one list; the lowering passes a count and a typed vector; subs get a hidden context parameter (`void`, scalar, list) only when `wantarray` is used |
| Memory model | variables are owned by `$vmem` scopes; copy on assignment (values are not aliased except `foreach` aliasing, which is modelled for arrays by index) |
| Numerics | `/` always float; integers stay IV while exact, overflow promotes to NV in Perl and traps `overflow` in the lowering unless `use bigint` (REFUSED), recorded as `ERR_TRANSLATE_LOWERING_UNSUPPORTED` at the first provable overflow, else a trap; `**` float; `%` with integer operands is `srem.fl` (sign of the right operand) |
| Strings | `.` concatenation; `x` repetition; numeric string compare `==` versus `eq` kept distinct (no inference of one from the other); `"abc" . 5 + 3` parses as `("abc" . 5) + 3` (equal precedence, left-assoc) giving `3` with a warning value |
| Collections | hash in list context flattens to key/value pairs; `exists $h{z}` does not autovivify; `$h{x}++` on a missing key creates it as 1 |
| Exceptions | `die` -> `Err` edge with a message string or a blessed object; `eval { }` sets `$@` as a value in a result cell; `warn` goes to the warning list |
| Concurrency | none in base: `threads`, `fork`, `Coro` REFUSED; the payload runtime is one interpreter per process |
| Generics | none |
| Dynamic dispatch | method call on a blessed class of the unit -> vtable; `$obj->$name()` REFUSED (PGX-2) |
| GC/ownership | lowered values have no refcounts; L3 payload values (`SV*`) are H handles with an explicit refcount increment while held and decrement through the release queue |

### 26.15.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_pl_str_to_num` | string to IV/NV with Perl rules | COMPUTE | returns value plus warning flag |
| `frt_pl_num_to_str` | number to shortest text (`%.15g` rule) | COMPUTE | `3.5`, `0.1 + 0.2` prints `0.3` |
| `frt_pl_scalar_op` | binary op on tagged scalars | COMPUTE | dispatch on tags only |
| `frt_pl_array_grow` | push/unshift/splice growth | COMPUTE | capped |
| `frt_pl_hash_op` | insert/lookup/delete with insertion log | COMPUTE | keys are strings; no tie |
| `frt_pl_sort_stable` | sort with a fused comparator | COMPUTE | comparator must be a fused block |
| `frt_pl_join`, `frt_pl_split_literal` | join and split on a literal separator | COMPUTE | limits on piece count |
| `frt_pl_reverse_string` | scalar-context `reverse` | COMPUTE | by character |
| `frt_pl_warn_push` | record a warning | COMPUTE | bounded list |
| `frt_pl_print_write` | print/say to stdout capability | ASYNC | |
| `frt_pl_payload_enter` | enter a sealed payload by index | ASYNC | wraps `pay.run` |
| `frt_pl_handle_retain`, `frt_pl_handle_release` | H handle counts | COMPUTE | |

### 26.15.5 Marshaling

| Vetra type | Perl type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int64`, `int32` | IV | C | exact; `uint64` above `2^63 - 1` needs UV and is X unless the signature says `uint64` |
| `float64` | NV | C | |
| `bool` | `1` or `""` (empty string) | C | false is the empty string, not 0; both read back as `bool` |
| `str` | string (UTF-8 flagged under `use utf8`) | C | invalid UTF-8 is `Err`; embedded NUL allowed |
| `Slice[int64]` | `@array` of IV | C | element by element |
| `Slice[uint8]` | byte string | C | copy; no zero-copy view in base |
| `Map[str, T]` | `%hash` | C | keys are strings |
| `struct` | hash reference with fixed keys | C | exact key set |
| `Option[T]` | `undef` or `T` | C | `undef` is `None` |
| any `SV*` | any | H | retained |
| `$fn` pointer | code reference | X | closures only inside the fused unit |

### 26.15.6 Reverse emitter notes

- Emit Perl 5.36 text with `use v5.36;` (strict, warnings). VBF `int` ops are IV ops; `add.wrap` needs a mask idiom (`& 0xFFFFFFFF` and sign fix) through shim `frt_pl_wrap_signed`; `sdiv.fl` is `POSIX::floor($a / $b)` for doubles and an integer-exact shim for 64-bit; `srem.fl` is `%` (Perl `%` already follows the right operand); truncating `sdiv` is `int($a / $b)` only for operands below 2^53, else a shim.
- Structured control flow: `while (1) { ... last; }` plus a state scalar for irreducible regions (doc 34); labels for nested loop exits.
- Context: every emitted call sets context explicitly (`scalar(...)` or list assignment) so the emitted text does not depend on its caller; returns of multiple values use array references.
- Residuals: `$vmem` tiers, atomics, 128-bit ints, f16/bf16/f80/f128, pointers (`EMIT_UNREPRESENTABLE` or `frt_pl_*` shims).
- Names from DCVBF, sanitised to `[A-Za-z_][A-Za-z0-9_]*`; a collision is `EMIT_NAME_COLLISION`.
- Profiles: `readable`, `idiom` (`map`/`grep`), `compact`, `strict` (no shims, only the explicit-context form).

### 26.15.7 Security notes

- PGX-1: `eval EXPR` (string), `s///ee`, `do FILE`, `require` of a computed name, `-e` strings at the front end are refused. PGX-2: `&$name`, `*{$name}`, `$obj->$method`, symbolic references (`no strict 'refs'`), `UNIVERSAL::can` with a runtime name. PGX-3: `require $var`, `use lib` of data, `DynaLoader`, `XSLoader` for a runtime library.
- PGX-10: `Storable::thaw`/`retrieve`/`fd_retrieve`, `Data::Dumper` output evaluated, `YAML::Load`, `Sereal` with objects, are refused on untrusted bytes; data exchange uses typed vectors or JSON with a schema.
- PGX-11: `BEGIN`, `CHECK`, `INIT`, `END` blocks and source filters run code at parse time; `perl -c` executes them, so no unvetted text is ever passed to `perl -c`. Module top-level code runs only in the block init phase of allow-listed modules.
- PGX-6: interpreter started from an argument vector with explicit environment (`PERL5LIB`, `PERL5OPT` unset, `-T` taint mode on payload input), no shell, backticks, `system`. PGX-9: payload runs in a helper process with no `open` of pipes and no sockets except granted capabilities.
- Hash keys such as `__proto__`, `constructor`, `then` are ordinary string keys (MSX-11); hash-flooding is bounded by the pinned randomised hash of the payload runtime and by limits on key count (PGX-8).

### 26.15.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `perl` missing | ERR_TRANSLATE_FRONTEND_MISSING | perl front end `perl` not found on the pinned path |
| below 5.36.0 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | perl `<v>` is below the minimum 5.36.0 |
| string `eval`, `s///ee` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of a string as code is forbidden (PGX-1) |
| symbolic reference, `$obj->$m` | ERR_TRANSLATE_LOWERING_FORBIDDEN | lookup by runtime name is forbidden (PGX-2) |
| `require $var` | ERR_TRANSLATE_LOWERING_FORBIDDEN | dynamic loading is forbidden (PGX-3) |
| `Storable::thaw` | ERR_TRANSLATE_LOWERING_FORBIDDEN | insecure deserialization is forbidden (PGX-10) |
| `BEGIN`, source filter | ERR_TRANSLATE_LOWERING_FORBIDDEN | parse-time execution is forbidden (PGX-11) |
| typeglob, `local`, `tie` | ERR_TRN_UNREPRESENTABLE | dynamic scoping construct is not translatable; use `$mode: vm_bridge` |
| context of `wantarray` unknown | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | call context is not statically known |
| `$_[0]` assignment | ERR_TRANSLATE_LOWERING_UNSUPPORTED | argument aliasing is not modelled |
| `uint64` above `2^63 - 1` | ERR_TRANSLATE_MARSHAL_LOSSY | value does not fit IV |
| `die` in payload | ERR_TRN_FOREIGN_EXCEPTION | perl error `<message>` |

### 26.15.9 Test plan

Host: perl v5.40.1 (runs under `/root/.tmp/langb/`: `pl_ctx.pl`, `pl_more.pl`, `pl_begin.pl`).

Test `perl_context_rules_match_host` (`pl_ctx.pl`):

```perl
use strict; use warnings;
my @a = (10, 20, 30);
my $n = @a;
my ($f) = @a;
my %h = (a => 1, b => 2);
my $cnt = keys %h;
my @s = sort { $a <=> $b } (3, 1, 2);
print "$n $f $cnt @s\n";
print 7 / 2, " ", int(-7 / 2), " ", -7 % 3, " ", 2 ** 10, "\n";
my $str = "abc" . 5 + 3;
print "$str\n";
```

Real host output (standard output): `3 10 2 1 2 3`, then `3.5 -3 2 1024`, then `3`; standard error carries the warning `Argument "abc5" isn't numeric in addition (+) at pl_ctx.pl line 10.` The lowered program must produce the same three lines, and the warning appears in the warning list of the result.

Test `perl_reverse_and_hash_semantics_match_host` (`pl_more.pl`): real host output `2 15 105 cba 3,2,1 abcabc 2` then `x=1,y=2 undef ne` (`$#a` is 2, `"10" + "5"` is 15, `"10" . "5"` is `105`, scalar `reverse` reverses characters, list `reverse` reverses the list, `x` repeats, `(1,2,3)[1]` is 2, `$h{x}++` creates the key, `exists` does not autovivify).

Test `perl_check_runs_begin_blocks_so_it_is_not_a_vetting_step` (`pl_begin.pl` with `BEGIN { print "begin ran\n" }`): real host output of `perl -c`: `begin ran` and `pl_begin.pl syntax OK`. This records why the engine refuses `BEGIN` before any `perl -c` (PGX-11) and gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` for that block.

Test `perl_fused_decl_block_lowers` (parser checked):

```vetra
$lang_block: ($lang <- "perl", $kind <- decl, $name <- "pl_ctx", $mode <- native_transpile, $export <- [count_items]) {
    sub count_items { my @a = @_; my $n = @a; return $n; }
}
$fn:"count"(Slice[int64] xs) -> int64 {
    $ret pl_ctx.count_items(xs);
}
```

Expected by reasoning (matches the host rule `my $n = @a`): `count([5, 6, 7])` is 3. Body block with captures:

```vetra
$fn:"first_of"(Slice[int64] xs) -> int64 {
    $var: int64 f <- 0;
    $lang_block: ($lang <- "perl", $kind <- body, $name <- "pl_first", $mode <- native_transpile, $capture <- [xs], $out <- [f]) {
        my ($x) = @xs;
        $f = $x;
    }
    $ret f;
}
```

Expected by reasoning (matches host `my ($f) = @a`): `first_of([10, 20, 30])` is `10`; `first_of([])` is `0` because list assignment from an empty list leaves `$x` undefined and the `$out` cast of `undef` to `int64` is the zero with a warning value.

Test `perl_string_eval_is_refused`: `my $v = eval "1+1";` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-1); expected by design.

Test `perl_symbolic_reference_is_refused`: `no strict 'refs'; &$name();` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-2); expected by design.

Test `perl_thaw_is_refused`: `Storable::thaw($bytes)` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-10); expected by design.

## 26.16 Zig (`$lang: "zig"`, lang_id 16)

Base version: the Zig release accepted by the pinned `zig` provider (minimum 0.13). The front end is the `zig` compiler itself: `comptime` is evaluated by Zig, never by Vetra, so only the monomorphic, comptime-free residue reaches lowering. The preferred path uses the C backend (`-ofmt=c`) of the pinned compiler, which yields C that the Section 26.1 front end then lowers; where a build of `zig` lacks the C backend the LLVM-free path is not available and the engine falls back to the object path at L0 (no silent mode change; Section 3.1).

### 26.16.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `u8`..`u64`, `i8`..`i64`, `usize`, `isize`, `f32`, `f64`, `bool`, `void`, `noreturn` | L1 | arbitrary-width ints (`u3`, `i24`) -> VBF `int` of that width; `u128`/`i128` need WIDEINT only above 128 |
| `extern struct`, `packed struct`, plain `struct` | L1 | `extern struct` -> `@repr(C)`; `packed struct` -> `@repr(packed)` with bit offsets; plain struct layout is read from Zig (auto layout is not relied on across the boundary) |
| `enum(uN)`, tagged `union(enum)`, `error` sets, optionals `?T` | L1 | enum -> int; tagged union -> struct { tag, union }; optional pointer = nullable `ptr`; error union -> `Result[T, E]` |
| slices `[]T`, arrays `[N]T`, sentinel slices `[:0]const u8`, many-item pointers `[*]T` | L1 | slice = (ptr, len) with `bounds`; sentinel check on entry (class V) |
| functions, `inline` functions, `export fn`, `extern fn` | L1 / L0 | `export fn` is the unit's entry surface; `extern fn` is L0 |
| `comptime` blocks, `comptime` parameters, `@typeInfo`, `@Type`, `@field` | front end | evaluated by Zig; a function with a runtime-dependent `comptime` parameter is `ERR_TRANSLATE_LOWERING_UNSUPPORTED` |
| `while`, `for`, `switch`, `break` with values, labelled blocks, `defer`, `errdefer` | L1 | `defer` -> `$defer`; `errdefer` -> cleanup edge on the error path |
| error handling `try`, `catch`, `orelse` | L1 | `Result` ops; error codes are the global error set numbers fixed per unit |
| integer overflow | L1 | default safe modes trap (`add.ovf.s`); `+%` wrapping -> `add.wrap`; `+|` saturating -> `add.sat`; `ReleaseFast` follows the build profile |
| allocators (`std.mem.Allocator`), `std.ArrayList`, `std.HashMap` | L2 | allocator = `frt_zig_alloc` (arena or general over `$vmem`); containers compiled with the module from the pinned std |
| SIMD `@Vector(N, T)` | L1 | `vec` of power-of-two lanes; reductions -> `vec.reduce` |
| async/await | not provided | removed from current Zig; `ERR_TRANSLATE_LOWERING_UNSUPPORTED` |
| inline assembly | L3 | sealed payload, target ISA only, under `$unsafe` |
| `@cImport`, `@embedFile` runtime paths, `@import` of runtime strings | REFUSED | imports are literals resolved at build time against the read-only tree (PGX-3, PGX-7) |
| `std.process.Child`, `std.os`, `std.fs` | L0 | capability-gated; shell strings refused |

### 26.16.2 Front end

| Item | Value |
| :--- | :--- |
| provider | `zig` (single binary: compiler, `cc`, `build-lib`) |
| minimum version | 0.13.0 |
| probe | `["zig", "version"]`, expected pattern `^[0-9]+\.[0-9]+\.[0-9]+(-dev\.[0-9]+\+[0-9a-f]+)?$` |
| capabilities probed | `["zig", "targets"]` JSON lists the requested triple; `["zig", "build-obj", "-ofmt=c", "--help"]` accepted (C backend present); `-fno-llvm` support recorded |
| invocation | `["zig", "build-obj", "-ofmt=c", "-O", "ReleaseSafe", "--cache-dir", "<tmp>", "--global-cache-dir", "<tmp>", "<file>"]` with an explicit environment (`ZIG_GLOBAL_CACHE_DIR`, `ZIG_LOCAL_CACHE_DIR` set to the unit cache) |
| hash pin | `sha256` of the `zig` binary and of its bundled `lib/std` tree listing; mismatch `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` |
| offline | no package fetch (`build.zig.zon` dependencies must be vendored with hashes); missing dependency `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| dev host | not installed on the dev host (no `zig` on PATH); every behaviour below is expected by reasoning, not run on the dev host |

### 26.16.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | exact-width ints; `usize` -> `intptr`; `void` -> `void`; `noreturn` -> `never`; `?T` for pointers -> nullable `ptr`, otherwise struct { i1, T }; error union -> `Result` struct { status, payload } |
| calls/ABI | default Zig calling convention is internal (L1 direct `call`); `callconv(.C)` and `export fn` use the C ABI of Section 4.6 and are the L0 surface |
| memory model | `load`/`store`; slices and many-item pointers with `bounds` on every indexed access (`ReleaseSafe` and `Debug`); `ReleaseFast` removes only checks that Zig itself removed (the VBF profile still keeps `bounds`, Section 18.11.1) |
| strings | `[]const u8` (ptr, len) UTF-8, class V; sentinel strings checked for the terminator; Zig strings are bytes (no validity guarantee), UTF-8 validated at the `str` boundary |
| collections | std containers compiled with the module; `ArrayList(T)` -> struct { ptr, len, cap, allocator } |
| exceptions/errors | no exceptions; error unions are values; `unreachable` -> VBF `unreachable`; `@panic` -> trap `abort` class; panics at a boundary -> `Err(ForeignError::Zig{message})` |
| concurrency/async | `std.Thread`, `std.atomic.Value` -> `routine.spawn` and `atomic.*`; no language async |
| generics/templates | `comptime` type parameters: one function entity per instance, instances created by Zig before lowering |
| dynamic dispatch | function pointers and `std.mem.Allocator` vtables -> `call.ind` through verified tables; no inheritance |
| GC/ownership interplay | no GC; allocator ownership is explicit: memory from `frt_zig_alloc` is `$vmem`-backed and freed through the same allocator; borrowed slices are V; returned allocations adopted as `$own Buffer[T]` (class C) |

### 26.16.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_zig_alloc` | `std.mem.Allocator` backend (alloc, resize, free) | COMPUTE | `$vmem` tier 2; size bounded, zero-fill policy per profile |
| `frt_zig_panic` | `@panic` handler | COMPUTE | message bounded; abort class trap |
| `frt_zig_error_name` | map an error number to its unit-local name table entry | COMPUTE | table lookup by number, never by runtime string (PGX-2) |
| `frt_zig_thread_spawn` | spawn a `std.Thread` as a routine | ASYNC | joins through `async.await` |
| `frt_zig_bitint_wide` | operations for ints above 128 bits | COMPUTE | multi-limb |

### 26.16.5 Marshaling

| Vetra type | Zig type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int8`..`int64`, `uint8`..`uint64`, `float32`, `float64` | `i8`..`i64`, `u8`..`u64`, `f32`, `f64` | Z | |
| `bool` | `bool` | Z | |
| `usize` / `isize` | `usize` / `isize` | Z | |
| `Slice[T]` | `[]T` / `[]const T` | V | (ptr, len); `$mut_ref` needed for `[]T` |
| `str` | `[]const u8` | V | bytes; UTF-8 checked on entry to `str` |
| `@repr(C) $struct` | `extern struct` | Z | layout cross-checked against Zig's own |
| `$enum` | `enum(uN)` | Z | unknown values checked |
| `Option[$own Box[T]]` | `?*T` | Z | null pointer optimisation |
| `Result[T, E]` | `E!T` | C | converted at the export shim: (status, payload) |
| `$opaque: Foo` | `*anyopaque` / opaque type | H | handle with explicit finalizer |

### 26.16.6 Reverse emitter notes

- VBF to Zig (profile `idiom`): a file of `pub fn` and `export fn`; `struct` entities become `extern struct` (C layout) or `packed struct` as the `layout` byte says; integer ops: `add.wrap` -> `+%`, `add.ovf.s` -> `@addWithOverflow` plus trap, `add.sat` -> `+|`.
- Structured control flow: Zig has `while`, labelled blocks and `switch`; reducible CFGs map directly; irreducible flow uses `while (true) switch (state)` (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget). `goto` does not exist and is never emitted.
- Residuals: `async.*`, `chan.*`, `routine.*` need the `vetra_rt` Zig module shim (`ERR_TRANSLATE_EMIT_SHIM_MISSING`); `$vmem` tier pointers become an opaque `vtr.Ptr(T, tier)` type.
- Not representable: C-style `setjmp`, VBF `svec`, 256-bit pointers, exact trap numbers (emitted as `@panic` with a code string from the name record).
- Identifiers colliding with Zig keywords use `@"name"` quoting from the DCVBF name record.

### 26.16.7 Security notes

| Rule | Effect for Zig |
| :--- | :--- |
| PGX-1, PGX-2 | no runtime evaluation: `comptime` runs inside the pinned compiler with no I/O and a fixed branch quota (`@setEvalBranchQuota` capped, PGX-8); `@field`/`@typeInfo` by comptime-known names only |
| PGX-3 | `std.DynLib.open`, `@import` with a runtime string refused |
| PGX-5, PGX-7 | `zig` and its `lib/std` pinned by hash; package manager fetch disabled; no network; global cache redirected into the unit tree |
| PGX-6 | `std.process.Child` only with an argument vector, explicit environment and capability |
| PGX-8 | comptime branch quota, source size, nesting depth bounded |
| PGX-9 | `ReleaseFast` unchecked code in `jit_compile` runs unisolated; use `ReleaseSafe` (default) or `$isolate: process` |
| MSX | bounds checks are kept in lowered code regardless of the Zig optimisation mode |
| forbidden | `@ptrFromInt` from data outside `$unsafe`, `std.os.system` shell strings, `@cImport` of runtime-generated headers, inline assembly outside `$unsafe` |

### 26.16.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| `zig` missing | `ERR_TRANSLATE_FRONTEND_MISSING` | `zig front end not installed: zig` |
| version below 0.13 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `zig X is older than the minimum 0.13.0` |
| C backend absent | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | `zig build lacks -ofmt=c; only L0 object linking is possible` |
| runtime `comptime` parameter | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `comptime parameter 'T' needs a known type at translation time` |
| `async` | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `async functions are not provided` |
| `@cImport`/runtime import | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `@import of a runtime string is forbidden` |
| layout disagreement | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` | `layout of 'S' differs from Zig layout` |
| non-extern struct by value | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `struct 'S' needs extern layout to cross` |
| panic crossing | `ERR_TRN_FOREIGN_EXCEPTION` | `Zig panic bridged to Err(Zig)` |

### 26.16.9 Test plan

Sample (not run: zig is not installed on the dev host; expected by reasoning, not run on the dev host):

```zig
export fn popcount64(x: u64) u32 { return @popCount(x); }
const table_len = blk: { var n: usize = 0; var i: usize = 1; while (i < 100) : (i *= 2) n += 1; break :blk n; };
export fn table_size() usize { return table_len; }
```

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `zig_popcount_typed_core` | `popcount64(255)` lowered to `popcnt` | `8` (by reasoning) |
| `zig_comptime_folded_by_zig` | `table_size()`: powers of two below 100 are 1,2,4,8,16,32,64 | `7` (by reasoning); the loop is evaluated by Zig, VBF holds a constant |
| `zig_slice_bounds_kept` | index equal to length on a `[]u8` | trap `oob` (6) in every optimisation mode |
| `zig_missing_front_end` | run on the dev host | `ERR_TRANSLATE_FRONTEND_MISSING` (true on this host) |
| `zig_async_not_provided` | block with an `async` call | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` |

```vetra
$lang_block: ($lang <- "zig", $kind <- decl, $name <- "zig_bits", $mode <- native_transpile, $export <- [popcount64]) {
    export fn popcount64(x: u64) u32 { return @popCount(x); }
}
$fn:"bits_of"(uint64 v) -> uint32 {
    $ret zig_bits.popcount64(v);
}
```

## 26.17 Julia (`$lang: "julia"`, lang_id 17)

Base version: type-stable Julia functions lowered through multiple-dispatch specialisation for the requested signatures. A function is translated for the concrete argument types asked for (FTYP), the front end's own type inference decides every intermediate type, and a call whose inferred type is not concrete is REFUSED or an L3 sealed_payload (section 21, section 23). Julia has wrapping integers, 1-based arrays and distinct `div`/`fld`/`mod`/`rem`; these are kept exactly. The provider is `julia_vm`, which is not installed on the dev host. `julia` is an existing registry language; this section narrows the base.

### 26.17.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| concrete numeric types `Int8` .. `Int128`, `UInt8` .. `UInt128`, `Float16/32/64`, `Bool`, `Complex{Float64}` | L1 | same widths; integer arithmetic wraps (`add.wrap`), not traps: `typemax(Int64) + 1` is `typemin(Int64)`, `Int8(127) + Int8(1)` is `-128` |
| `BigInt`, `Rational`, `BigFloat` | L3 | sealed payload with `vm_bridge` only |
| `/` `div` `fld` `cld` `mod` `rem`(`%`) `^` | L1 | `7 / 2` is `3.5`; `div(-7, 2)` is -3 (`sdiv`); `fld(-7, 2)` is -4 (`sdiv.fl`); `mod(-7, 3)` is 2 (`srem.fl`); `-7 % 3` is -1 (`srem`); `2^70` wraps to 0 (`frt_jl_pow_int`) |
| `Float64` math (`sqrt`, `exp`, `sin`, `abs`, `round`, `floor`, `isnan`) | L1/L2 | `sqrt(-1.0)` throws `DomainError` (value); `round(2.5)` is `2.0` (half to even) |
| functions with `::T` annotations or inferable types, multiple methods of one function | L1/L2 | each requested signature is one specialisation; method choice by concrete types is static |
| closed `Union{A, B}` argument or result | L2 | tag plus switch (`frt_jl_union_switch`); open `Any` or abstract-typed field REFUSED |
| `struct` (immutable), `mutable struct` with concrete field types | L1/L2 | immutable of bits fields is a `struct` value; mutable is an owned heap `struct` |
| parametric types `Vector{T}`, `Pair{K, V}`, user `struct Foo{T}` | L1/L2 | instantiated for requested `T` only |
| `Vector{T}`, `Matrix{T}`, `Array{T, N}` with concrete `T`, `UnitRange`, `StepRange` | L2 | contiguous, column-major, 1-based; `push!` growth; ranges are loop bounds, `1:0` is empty |
| broadcasting `.+`, `f.(x)`, `@.`, comprehensions, `map`, `sum`, `reduce` with a known function | L2 | fused loops by the broadcast plan, shapes checked |
| `Dict{K, V}`, `Set{T}`, `Tuple`, `NamedTuple` of concrete types | L2 | `Dict` iteration order is unspecified in Julia; lowered as insertion order, tests sort keys |
| `String` (UTF-8, byte indexed), `Char`, `string(...)`, `*` concatenation, interpolation of typed pieces | L2 | `length(s)` counts characters, `sizeof(s)` bytes; indexing inside a character is `StringIndexError` (value) |
| `Symbol` | L2 | interned id from a closed table; `Symbol(runtime string)` REFUSED |
| `if`, `while`, `for`, `break`, `continue`, `return`, `begin`, `let`, short-circuit `&&` `\|\|` | L1 | |
| `try`/`catch`/`finally`, `throw`, `error`, typed exceptions | L2 | errors are values (section 7); `catch e` binds a value, rethrow explicit |
| closures and `do` blocks capturing locals | L2 | environment struct; captured variable that is reassigned is boxed (Julia rule), only if type-stable |
| `@inbounds`, `@simd`, `@views`, `@.`, `@assert`, `@inline`, `@noinline`, `@__FILE__` | L1 | closed macro list; `@inbounds` is ignored in `$dev` and honoured only where the compiler proves bounds in `$release` (never removes a safety check, memory-safety 18.11 `MSX-1`) |
| user-defined macros, `@eval`, `@generated`, `eval`, `Core.eval`, `include`, `include_string`, `Meta.parse` + eval | REFUSED | PGX-1 (macros run code at expansion) |
| `getfield(x, name)`, `getproperty` overloads, `invokelatest`, `Base.invoke` with runtime types, `methods`, `which` | REFUSED | PGX-2 |
| `using`/`import` of a runtime name, `Base.require`, `Pkg`, `Libdl.dlopen`, `ccall` with a runtime library | REFUSED | PGX-3 |
| `Serialization.deserialize`, `JLD2` of untrusted bytes | REFUSED | PGX-10 |
| `run`, backticks, `Cmd`, `open(pipeline)` | REFUSED | PGX-6 |
| `Threads.@spawn`, `Threads.@threads`, `Task`, `Channel`, `@async`, `Distributed` | REFUSED | base is single task; concurrency stays in Vetra `$routine` outside the block |
| `Base.@kwdef`, keyword arguments with static names | L1 | static keywords only |
| `rand`, `time`, `println`, file IO | L2 | capabilities; `rand` needs an explicit `MersenneTwister(seed)`-class generator type from the closed list |

### 26.17.2 Front end

| Item | Value |
| :--- | :--- |
| Provider | `julia_vm` (the `julia` executable and `libjulia`) |
| Minimum version | 1.10.0 (long-term-support line; `--compile=min`, stable pkgimages) |
| Probe vector | `["julia", "--version"]` expects `^julia version 1\.[0-9]+\.[0-9]+`; capabilities by `["julia", "--startup-file=no", "--history-file=no", "<probe_file>"]` printing `VERSION`, `Sys.WORD_SIZE`, `Sys.ARCH`, `Base.JLOptions().check_bounds` and the CPU target name |
| Parse run | `["julia", "--startup-file=no", "--history-file=no", "--compile=min", "<helper_file>", "<block_file>"]`; the helper uses `Meta.parseall` and screens the tree (no user macros, no top-level calls, no `using` outside the allow-list) |
| Inference run | after the screen, the helper defines only the screened `function`, `struct` and `const` forms in an isolated module and reads `Base.code_typed` for each requested signature; definitions have no side effects because every other top-level statement was refused; the result is the typed IR consumed one function at a time |
| Payload compile | at build time `["julia", "--startup-file=no", "--output-ji", "<out>", "<compile_helper>", "<block_file>"]` writes a package image tied to the exact version and a pinned `JULIA_CPU_TARGET` |
| Capabilities probed | version, `Sys.WORD_SIZE` (64 expected), inference available, check-bounds default, pkgimage support |
| Pin policy | executable hash, `libjulia` hash, sysimage hash, helper hash and the `Project.toml`/`Manifest.toml` content hash of the pinned environment (PGX-5); `JULIA_LOAD_PATH`, `JULIA_DEPOT_PATH`, `JULIA_PROJECT` set by the engine to the pinned tree |
| Offline | no `Pkg` network access, no registry (PGX-7); missing package is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| Host example | `julia` is not installed on the dev host; a build there reports `ERR_TRANSLATE_FRONTEND_MISSING` |

### 26.17.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| Types | each concrete Julia type maps to a VBF `int`/`float`/`struct`/`array`; `Bool` -> `int` width 8 (0/1); `Union{T, Nothing}` -> `Option`; `Tuple{A, B}` of bits -> `struct`; `Nothing` -> `void`; type ids come from FTYP |
| Calls and ABI | one VBF function per (function, concrete signature); `call X L`; the specialisation key is the tuple of FTYP type ids; two requests with the same key share one function (canonical order, doc 9) |
| Multiple dispatch | method selection happens at translation on concrete types (the front end's inference, `code_typed`); ambiguity is `MethodError` at translation (`BLOCK_TYPE_ERROR`); runtime dispatch only over a closed `Union` as a switch |
| Memory model | bits values in registers, arrays in `$vmem` with `gep.elem` + `bounds` (1-based index minus one); a mutable struct is an owned allocation; no aliasing assumptions beyond Julia's own (views alias, copies do not) |
| Numerics | integer ops wrap; `^` on integers by square-and-multiply modulo 2^N (`2^70` is 0 for `Int64`); float ops IEEE with `fastmath` only from `@fastmath` (forbidden for `$const_time`); `round` half to even; `Int(2.5)` throws `InexactError` (value) |
| Strings | UTF-8 bytes; index is a byte index; `s[i]` where `i` is not a character start is `StringIndexError`; `Char` -> `uint32` |
| Collections | `Vector{T}` -> (ptr, len, cap); `Matrix{T}` -> (ptr, rows, cols) column-major; `push!` via `frt_jl_array_grow`; `Dict` via `frt_jl_dict_op` |
| Exceptions | `throw(e)` -> `Err` edge with type name and message; `BoundsError`, `DomainError`, `InexactError`, `DivideError`, `StringIndexError` are values; `@inbounds` never removes the checked path unless proved |
| Concurrency | none lowered; calls from foreign threads need `jl_adopt_thread` (section 6.2); the payload runtime keeps `libjulia`'s scheduler (`JULIA_NUM_THREADS` fixed to 1 in base) |
| Generics | parametric methods instantiated per requested type arguments; unbounded instantiation is limited by block limits (PGX-8) |
| Dynamic dispatch | closed `Union` switch or a vtable over a closed abstract-type subtree of the unit; open dispatch REFUSED |
| GC/ownership | lowered code owns its values in `$vmem`; L3 `jl_value_t*` objects are H handles kept alive by a GC root (`GC.@preserve` class) and released through the release queue (section 3.4) |

### 26.17.4 Runtime-support imports

| Name | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_jl_pow_int` | wrapping integer power | COMPUTE | loop bounded by the exponent bit length |
| `frt_jl_round_even` | `round` half to even, digits | COMPUTE | |
| `frt_jl_div_rem_set` | `div`, `fld`, `cld`, `mod`, `rem` with `DivideError` | COMPUTE | uses `sdiv`, `sdiv.fl`, `srem`, `srem.fl` |
| `frt_jl_bounds_error` | build a `BoundsError` value | COMPUTE | carries index and length |
| `frt_jl_string_index` | byte index with character-start check | COMPUTE | `StringIndexError` value |
| `frt_jl_array_grow` | `push!`/`append!`/`resize!` growth | COMPUTE | capped |
| `frt_jl_dict_op` | insert/lookup/delete with insertion log | COMPUTE | keys hashed by static type |
| `frt_jl_broadcast_plan` | shape check and fused-loop plan | COMPUTE | mismatch is `DimensionMismatch` value |
| `frt_jl_union_switch` | tag switch over a closed union | COMPUTE | table in DATA |
| `frt_jl_show_float` | shortest round-trip float text | COMPUTE | `0.1 + 0.2` prints `0.30000000000000004` |
| `frt_jl_print_write` | `println`/`print` to stdout capability | ASYNC | |
| `frt_jl_payload_enter` | enter a sealed payload by index | ASYNC | wraps `pay.run`; task adoption via `jl_adopt_thread` |
| `frt_jl_handle_retain`, `frt_jl_handle_release` | H handle counts | COMPUTE | |

### 26.17.5 Marshaling

| Vetra type | Julia type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int8` .. `int64`, `uint8` .. `uint64`, `float32`, `float64`, `bool` | same names | Z | isbits, register pass |
| `cmplx-float64` | `Complex{Float64}` | Z | two f64 |
| `Slice[float64]`, `Slice[int64]` | `Vector{Float64}`, `Vector{Int64}` | V | contiguous memory, borrowed for the call; the array is rooted (`GC.@preserve`) |
| `Arr[float64:R, C]` | `Matrix{Float64}` | Z | column-major; a row-major Vetra array is a transposed view |
| `struct` of bits fields | isbits `struct` | Z | layout read from `fieldoffset`, never recomputed (section 4.3) |
| `str` | `String` | V | UTF-8 bytes borrowed; invalid UTF-8 allowed by Julia, rejected on the way to `str` |
| `Option[T]` | `Union{T, Nothing}` | C | |
| `Map[K, V]` | `Dict{K, V}` | C | copy |
| `int128`, `uint128` | `Int128`, `UInt128` | Z | alignment 16 read from layout |
| `BigInt`, abstract type, `Any`, `Symbol` | any | X/H | `BigInt` and objects as H handles through payload; `Any` and `Symbol` X |
| `$fn` pointer | `Function` | X | |

### 26.17.6 Reverse emitter notes

- Emit Julia 1.10 text: each VBF function becomes a method with explicit `::T` annotations from FTYP types, so inference reproduces the VBF types; integer ops map directly (wrapping is Julia's default, `add.ovf.s` -> `Base.checked_add`/`Base.Checked`), `sdiv` -> `div`, `sdiv.fl` -> `fld`, `srem` -> `rem`, `srem.fl` -> `mod`; no shims are needed for these.
- Structured control flow: `while true ... break` with a state variable for irreducible regions (doc 34); counted loops as `for i in 1:n` in profile `idiom` with the 0-based VBF index adjusted by one.
- Arrays: VBF `gep.elem` with `bounds` becomes `a[i + 1]`; `unsafe_load`/`pointer` forms only in profile `strict` under an `$unsafe` marker comment.
- Residuals: `$vmem` tiers, atomics on non-`Threads.Atomic`, f80/f128/bf16 (`BigFloat`/`Float128` packages not assumed), raw pointers, `$stmac` (shim struct per state) -> `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` where no shim exists.
- Names from DCVBF, `snake_case` kept; a Julia keyword name gets an underscore suffix (collision is `EMIT_NAME_COLLISION`).
- Profiles: `readable`, `idiom` (broadcasts, comprehensions), `compact`, `strict` (explicit annotations everywhere, no macros).

### 26.17.7 Security notes

- PGX-1: macros run code at expansion, so user macros, `@eval`, `@generated`, `eval`, `Core.eval`, `include`, `include_string`, `Meta.parse` followed by evaluation are refused. PGX-2: `getfield` with a runtime symbol, `invokelatest`, `methods`, `Symbol(str)` as a lookup key. PGX-3: `using`/`import` of a computed name, `Base.require`, `Libdl.dlopen`, `ccall` with a runtime library (a literal library name of an allow-listed foreign import goes through the `c` language, not here). PGX-10: `Serialization.deserialize` and `JLD2`/`BSON` object loading of untrusted bytes.
- PGX-11: package `__init__` and top-level side effects run only in the block init phase of allow-listed packages; precompilation hooks are not honoured at run time.
- PGX-6: `julia` is started from an argument vector with explicit environment, `--startup-file=no`, no shell; `run` and backticks unavailable. PGX-7 for `Pkg`.
- PGX-9: payload runtime in a helper process (`$isolate: process`) with no network, no file authority beyond granted capabilities, `--check-bounds=yes`, `JULIA_NUM_THREADS=1`.
- Unchecked-memory APIs (`unsafe_load`, `unsafe_store!`, `pointer_from_objref`, `@inbounds` on unproved indices) are refused outside `$unsafe`, consistent with memory-safety 18.11 rule `MSX-1` (an index or length from data is compared with the real size first).
- Dictionary keys such as `__proto__` and `then` are ordinary keys (MSX-11); `Dict` growth is bounded by block limits.

### 26.17.8 Diagnostics

| Situation | Code | Message text |
| :--- | :--- | :--- |
| `julia` missing | ERR_TRANSLATE_FRONTEND_MISSING | julia front end `julia` not found on the pinned path |
| below 1.10.0 | ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED | julia `<v>` is below the minimum 1.10.0 |
| user macro, `eval`, `include` | ERR_TRANSLATE_LOWERING_FORBIDDEN | evaluation of code at expansion or from a string is forbidden (PGX-1) |
| `getfield` with runtime symbol | ERR_TRANSLATE_LOWERING_FORBIDDEN | lookup by runtime name is forbidden (PGX-2) |
| `ccall`/`using` with runtime name | ERR_TRANSLATE_LOWERING_FORBIDDEN | dynamic loading is forbidden (PGX-3) |
| `deserialize` of untrusted bytes | ERR_TRANSLATE_LOWERING_FORBIDDEN | insecure deserialization is forbidden (PGX-10) |
| inferred type not concrete | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | result type of `<call>` is `Any`; add annotations or use `$mode: vm_bridge` |
| abstract-typed field or `Any` argument | ERR_TRANSLATE_LOWERING_TOO_DYNAMIC | value has no concrete type |
| ambiguous method | ERR_TRN_BLOCK_TYPE_ERROR | MethodError: ambiguous methods for `<signature>` |
| `Threads.@spawn` | ERR_TRANSLATE_LOWERING_UNSUPPORTED | construct not in the julia base subset |
| `BigInt` marshaled | ERR_TRANSLATE_MARSHAL_UNSUPPORTED | `BigInt` has no fixed layout; use a handle |
| exception in payload | ERR_TRN_FOREIGN_EXCEPTION | julia exception `<type>`: `<message>` |
| payload image CPU target differs | ERR_TRANSLATE_CACHE_KEY_MISMATCH | package image target does not match the pinned CPU target |

### 26.17.9 Test plan

`julia` is not installed on the dev host; every expected value is derived by hand from the Julia language definition and marked "expected by reasoning, not run on the dev host".

Test `julia_integer_division_and_wrapping`:

```julia
println(7 / 2)
println(div(-7, 2))
println(fld(-7, 2))
println(mod(-7, 3))
println(-7 % 3)
println(2^70)
println(typemax(Int64) + 1)
println(Int8(127) + Int8(1))
println(round(2.5))
println(0.1 + 0.2)
```

Expected by reasoning, not run on the dev host: `3.5`, `-3`, `-4`, `2`, `-1`, `0`, `-9223372036854775808`, `-128`, `2.0`, `0.30000000000000004`. The lowering uses `sdiv`, `sdiv.fl`, `srem.fl`, `srem` and `add.wrap`; `2^70` is `0` through `frt_jl_pow_int` (wrapping), unlike Python and Ruby.

Test `julia_type_stable_specialisation_per_signature`:

```julia
function dot_self(x::Vector{Float64})::Float64
    s = 0.0
    for v in x
        s += v * v
    end
    return s
end
println(dot_self([1.0, 2.0, 3.0]))
```

Expected by reasoning: `14.0`. One VBF function exists for the signature `(Vector{Float64}) -> Float64`; requesting `Vector{Int64}` would create a second specialisation only if a method accepts it (here `MethodError` at translation).

Test `julia_fused_decl_block_lowers` (parser checked):

```vetra
$lang_block: ($lang <- "julia", $kind <- decl, $name <- "jl_num", $mode <- native_transpile, $export <- [dot_self]) {
    function dot_self(x::Vector{Float64})::Float64
        s = 0.0
        for v in x
            s += v * v
        end
        return s
    end
}
$fn:"norm_sq"(Slice[float64] xs) -> float64 {
    $ret jl_num.dot_self(xs);
}
```

Expected by reasoning: `norm_sq([3.0, 4.0])` is `25.0`; the loop is L1 only (no `frt_jl_*` import); an empty slice gives `0.0`.

Test `julia_broadcast_and_ranges`: `[1, 2, 3] .* 2` is `[2, 4, 6]`, `sum([1, 2, 3])` is `6`, `length(1:0)` is `0`, `sum(Float64[])` is `0.0`; expected by reasoning, not run on the dev host.

Test `julia_string_is_byte_indexed`: for `s = "a\u00e9"` (the second character, e with acute accent, takes two bytes), `length(s)` is 2, `sizeof(s)` is 3, `s[2]` is that second character, `s[3]` throws `StringIndexError`; expected by reasoning, not run on the dev host.

Test `julia_any_result_is_refused`: a function returning `x > 0 ? 1 : "no"` has inferred type `Union{Int64, String}`, which is a closed union and lowers with a tag switch, while one returning an `Any`-typed field gives `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`; expected by design.

Test `julia_user_macro_is_refused`: `macro twice(e) ... end` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-1); expected by design.

Test `julia_getfield_runtime_symbol_is_refused`: `getfield(p, name)` with a variable `name` gives `ERR_TRANSLATE_LOWERING_FORBIDDEN` (PGX-2), while `getfield(p, :x)` with a literal symbol is rewritten to a direct field access; expected by design.

## 26.18 Fortran (`$lang: "fortran"`, lang_id 18)

Base version: Fortran 2008 core with free-form source and the commonly used 2018 additions (`do concurrent`, `error stop`, coarray-free). Front ends: `gfortran` (primary) and `flang` (second provider). Arrays are column-major and are described by an array descriptor typed `farray_f` in section FTYP; `intent(in)`, `intent(out)` and `intent(inout)` map to shared borrow, exclusive output borrow and exclusive mutable borrow. Everything not in the subset stays at L0 (bind(C)) or L3.

### 26.18.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `integer(kind=1,2,4,8)`, `real(kind=4,8)`, `logical`, `complex`, `character(len=n)` | L1 | kinds map to int 8/16/32/64, float 2/3, `cmplx_float32`/`cmplx_float64`; `real(16)` -> `float128` (FLOATX); `logical` int 8 normalised to 0/1 |
| `program`, `module`, `subroutine`, `function`, `contains` | L1 | modules become namespaces; each procedure one VBF function; pass-by-reference becomes explicit pointer parameters |
| `intent(in)`, `intent(out)`, `intent(inout)`, `value` | L1 | `in` -> `&` borrow, `out` -> `$mut_ref` write-only (verified definite assignment), `inout` -> `$mut_ref`; `value` -> by value |
| fixed-shape and assumed-shape arrays, `allocatable` arrays, `pointer` arrays | L1 | descriptor `farray_f` (base, rank, per-dimension lower bound, extent, stride in elements, element type); column-major |
| array expressions, `where`, `forall`, `do concurrent`, `reshape`, `sum`, `matmul`, `transpose` | L1 | elementwise loops with `bounds`; `matmul` -> loop nest or a BLAS call at L0 if `$flags` request it; `do concurrent` -> `$par_for` when the independence clause holds |
| `do`, `if`, `select case`, `exit`, `cycle`, labelled loops | L1 | structured control flow; `goto` and computed `goto` kept as CFG edges |
| derived types, `type(...)`, type-bound procedures (non-polymorphic) | L1 | `struct` with `layout` 1 when `bind(C)`, otherwise declaration order with Fortran sequence rules recorded |
| `class(...)` polymorphism, `extends`, `select type` | L2 | type id header word; `call.ind` through a table; deferred bindings REFUSED unless the closed world resolves them |
| `character` strings (fixed length, blank padded), concatenation, `trim`, `len` | L1 | (ptr, len) with blank padding rules kept; assignment pads or truncates |
| intrinsic functions (`abs`, `sqrt`, `mod`, `modulo`, `sign`, `iand`, `ishft`, `popcnt`) | L1 | `mod` -> `srem`, `modulo` -> `srem.fl`; `**` integer power by repeated multiplication |
| `read`/`write`/`open`/`close` formatted I/O | L2 | only the listed file units granted by capability; format strings are literals only (PGX-1) |
| `common`, `equivalence`, `entry`, `assign`, arithmetic `if`, `data` | L1/L3 | `common` and `equivalence` lower to overlaid globals; legacy forms accepted at L1 when statically resolvable, else L3 |
| coarrays, `co_sum`, teams, `sync all` | REFUSED | `ERR_TRANSLATE_LOWERING_UNSUPPORTED`; image model not provided |
| OpenMP/OpenACC directives | ignored or REFUSED | ignored unless `$flags` carry `-fopenmp`; then `$par_for` for simple loops, else L3 |
| `execute_command_line`, `get_environment_variable` as code, `call system` | REFUSED | PGX-6; `ERR_TRANSLATE_LOWERING_FORBIDDEN` |

### 26.18.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `gfortran` (primary), `flang` (second) |
| minimum version | gfortran 13.1, flang 18.1; `-std=f2018` mandatory, `-ffree-form` default, `-fimplicit-none` enforced by the engine |
| probe | `["gfortran", "--version"]`, pattern `^GNU Fortran \(.*\) [0-9]+\.[0-9]+\.[0-9]+`; `["flang", "--version"]`, pattern `(flang|clang) version [0-9]+\.[0-9]+\.[0-9]+` |
| capabilities probed | `["gfortran", "-std=f2018", "-fsyntax-only", "-x", "f95", "-"]` on an empty program; `-fdump-fortran-original` available (declaration dump read per procedure); `-fc-prototypes` for the `bind(C)` surface; target triple via `-dumpmachine` |
| invocation | `["gfortran", "-std=f2018", "-fimplicit-none", "-ffree-form", "-O2", "-c", "-fno-underscoring"]` with an explicit environment; `-fno-underscoring` is not used when the pinned ABI requires trailing underscore names (recorded in FRIT) |
| hash pin | `sha256` of `gfortran` and of the `libgfortran` module files (`.mod`) used; module files are tool-version specific and part of the cache key |
| offline | `.mod` files come from the read-only tree or the vendored set; a missing module is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` |
| dev host | not installed on the dev host (no `gfortran` and no `flang`); every behaviour below is expected by reasoning, not run on the dev host |

### 26.18.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | kinds -> VBF int/float; `logical(4)` int 32 with 0/1; `complex(8)` -> struct of two f64 (`cmplx_float64` at the marshal layer); `character(len=n)` -> array of int 8 plus blank padding rule; derived type -> `struct` |
| calls/ABI | by default every argument is passed by reference (hidden pointer) and hidden length arguments follow for `character` (Fortran calling convention of the pinned compiler, read from the FRIT row); `value` and `bind(C)` use the C ABI of Section 4.6 |
| memory model | arrays: `farray_f` descriptor in FTYP; element address = base + sum over dimensions of (index - lower bound) * stride, computed with `mul.ovf` and `add.ovf`; `bounds` on every subscript (the descriptor extent); column-major means the first subscript has stride 1 |
| strings | fixed-length blank-padded byte arrays; `str` marshaling trims or rejects per the rule in 26.18.5; `trim` returns a (ptr, len) view |
| collections | arrays only (plus derived types); no container library |
| exceptions/errors | no exceptions; `stop` -> trap `abort` class with exit code; `error stop` -> trap with status; I/O `iostat=` and `err=` produce `Result` status; `allocate stat=` likewise |
| concurrency/async | `do concurrent` -> `$par_for` (independence proven by the compiler, else sequential); OpenMP only through `$flags`; coarrays not provided |
| generics/templates | none (generic interfaces resolve to specific procedures at compile time) |
| dynamic dispatch | `class(T)` calls -> `call.ind` over the type table; non-polymorphic calls direct |
| GC/ownership interplay | no GC; `allocatable` arrays own their storage (freed at scope exit, `$drop`); `pointer` arrays are borrows with a `target` check; storage returned to Vetra adopted as `$own Buffer[T]` (class C) |

### 26.18.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_fortran_array_alloc` | allocate an `allocatable` array and fill its descriptor | COMPUTE | extents multiplied with overflow checks (MSX-2), bounded by block limit |
| `frt_fortran_array_section` | build a descriptor for a section `a(1:n:2, :)` | COMPUTE | strides and extents computed, `bounds` against the parent |
| `frt_fortran_array_pack` | copy a non-contiguous section into contiguous storage for L0 calls | COMPUTE | `intent(out)` copies back (copy-in/copy-out) |
| `frt_fortran_string_assign` | assignment with blank padding or truncation | COMPUTE | |
| `frt_fortran_stop` | `stop` / `error stop` handling | COMPUTE | converts to abort trap carrying the code |
| `frt_fortran_io_unit` | formatted I/O on a granted unit | ASYNC | format must be a literal; unit must be granted by `$cap` |

### 26.18.5 Marshaling

| Vetra type | Fortran type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int8`..`int64` | `integer(kind=1,2,4,8)` | Z | no unsigned integers: `uint*` rejected (X) unless the declared width is used with explicit bit ops |
| `float32`, `float64`, `float128` | `real(4)`, `real(8)`, `real(16)` | Z | |
| `cmplx_float32`, `cmplx_float64` | `complex(4)`, `complex(8)` | Z | two reals, same layout |
| `bool` | `logical(1)` / `logical(4)` | Z | only 0 and 1 accepted; other values rejected in checked mode |
| `Arr[T:R, C]` (row-major) | `T :: a(R, C)` | V | column-major vs row-major: an `Arr` with a column-major `StridedView` is Z; a row-major `Arr` is passed as a transposed view (strides swapped, no copy); if the callee needs contiguity, C (copy) |
| `Slice[T]` | `T, dimension(:), intent(in)` | V | `farray_f` descriptor with rank 1 stride 1 |
| `str` | `character(len=*)` | V | (ptr, len) hidden length; blank padding not added on view; fixed-length `character(n)` out is C |
| `@repr(C) $struct` | `type, bind(C)` | Z | layout cross-checked against `-fc-prototypes` |
| `intent(in)` / `intent(out)` / `intent(inout)` | borrow kinds | V | `&`, `$mut_ref` write-only, `$mut_ref`; `out` read before write is rejected |
| `$fn` | `procedure(...), bind(C)` | Z | function pointer; internal procedures X |

### 26.18.6 Reverse emitter notes

- VBF to Fortran 2018 (profile `idiom`): a `module` per VBF module with `contains` procedures; `struct` entities become `type, bind(C)` types; integer types get `kind` constants from `iso_fortran_env`; unsigned operations become helper functions (Fortran has no unsigned ints).
- Arrays: VBF row-major `array` types are emitted with reversed index order (`a(c, r)`) so memory layout is preserved without copying; a DCVBF record keeps the original order for names.
- Structured control flow: `do while`, `do`, `if`/`else if`, `select case`, `exit`/`cycle` with construct names for multi-level exits; irreducible flow uses `do` + `select case (state)` (`ERR_TRANSLATE_EMIT_RELOOP_FAILED` over budget). Fortran labels with `goto` only under profile `compact`.
- Residuals: pointers into tiers and `async.*`/`chan.*`/`routine.*` need the `vetra_rt` module shim (`ERR_TRANSLATE_EMIT_SHIM_MISSING`); exact trap numbers -> `error stop` with a code.
- Not representable: unsigned integers (shim), 256-bit pointers, `never`-typed values, VBF `svec`, the `handle` type without the shim; names longer than 63 characters are shortened via the DCVBF name record (collisions `ERR_TRANSLATE_EMIT_NAME_COLLISION`).
- Fortran is case-insensitive: emitted names are lower case snake_case; two names differing only by case collide.

### 26.18.7 Security notes

| Rule | Effect for Fortran |
| :--- | :--- |
| PGX-1 | `call system`, `execute_command_line`, internal `read` of a runtime string as a format specifier (`write(fmt, *)` building a format at run time) refused; formats must be literals |
| PGX-2, PGX-3 | `dlopen` via `bind(C)` to `dlsym` refused; no loading by runtime name |
| PGX-6 | no process spawn except through an argument-vector capability |
| PGX-7, PGX-8 | `.mod` and `include` files read-only from the unit tree; `include` depth (32), array rank (15) and extent products bounded |
| MSX-1, MSX-2 | descriptor extents and strides come from the engine, never from foreign bytes; `extent * stride * element size` checked for overflow before any copy |
| PGX-9 | `ffi_direct` Fortran runs unisolated; assumed-size arrays (`a(*)`) carry no length and are L0 only, with the length passed explicitly |
| forbidden | `equivalence` that overlays arrays of different element types outside `$unsafe`, assumed-size arrays in L1, `transfer` of arbitrary bytes to a pointer type, `c_f_pointer` from an integer outside `$unsafe` |

### 26.18.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| gfortran/flang missing | `ERR_TRANSLATE_FRONTEND_MISSING` | `fortran front end not installed: tried gfortran, flang` |
| version below minimum | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `gfortran X is older than the minimum 13.1` |
| `.mod` missing | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` | `module file 'm.mod' not found in the read-only tree` |
| coarray or team | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `coarrays are not provided` |
| `execute_command_line` | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `construct 'execute_command_line' is forbidden (no shell strings)` |
| assumed-size array in L1 | `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` | `assumed-size array 'a(*)' has no extent; pass the length` |
| array order mismatch needs copy | `ERR_TRANSLATE_MARSHAL_LOSSY` | `row-major array passed to column-major callee copied` (warning, copy class C) |
| `intent(out)` read before write | `ERR_TRN_BORROW_VIOLATION` | `dummy argument 'r' is intent(out) and read before assignment` |
| unsigned integer | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | `uint64 has no Fortran type` |
| dynamic format string | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `format must be a literal` |

### 26.18.9 Test plan

Sample (not run: gfortran is not installed on the dev host; expected by reasoning, not run on the dev host):

```fortran
subroutine sum_sq(a, n, r)
  implicit none
  integer, intent(in) :: n
  integer, intent(in) :: a(n)
  integer(8), intent(out) :: r
  integer :: i
  r = 0_8
  do i = 1, n
    r = r + int(a(i), 8) * int(a(i), 8)
  end do
end subroutine sum_sq
! with a = [1,2,3,4,5], n = 5: r = 55
! with b(2,3) = reshape([1,2,3,4,5,6], [2,3]): b(1,2) = 3 (column-major)
```

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `fortran_sum_sq_intent_borrows` | `a` as `&` borrow, `r` as write-only `$mut_ref` | `55` (by reasoning) |
| `fortran_column_major_descriptor` | `b(2,3)` from `reshape` lowered through `farray_f` | `b(1,2) = 3`, stride of dimension 1 is 1, of dimension 2 is 2 |
| `fortran_row_major_view_no_copy` | row-major `Arr[int32:2, 3]` passed as a transposed view | same bytes, strides swapped, no copy |
| `fortran_out_read_rejected` | `intent(out)` argument read before assignment | `ERR_TRN_BORROW_VIOLATION` |
| `fortran_bounds_trap` | `a(6)` on a 5-element array | trap `oob` (6) |
| `fortran_missing_front_end` | run on the dev host | `ERR_TRANSLATE_FRONTEND_MISSING` (true on this host) |

```vetra
$fn:"sum_sq_fortran"(&Arr[int32:5] a) -> int64 {
    $var: int64 acc <- 0;
    $lang_block: ($lang <- "fortran", $kind <- "body", $name <- "sum_sq_f", $mode <- native_transpile, $capture <- [&a], $out <- [acc]) {
        integer :: i
        acc = 0_8
        do i = 1, 5
          acc = acc + int(a(i), 8) * int(a(i), 8)
        end do
    }
    $ret acc;
}
```


---

# 27. EXTENDED SUPPORT (LATER)

> **EXTENDED SUPPORT (LATER) - placeholder.** Languages beyond the 18 of Part 26 (examples that the owner may choose: Kotlin, Scala, Swift, Dart, PHP, Lua, Haskell, OCaml, Elixir, SQL dialects, shader languages, GPU languages such as CUDA, Triton and OpenCL C, assembly dialects, Objective-C, Pascal, Ada, COBOL) are **explicitly later**. Nothing in this part is implemented or scheduled; the older proposals of Section 14.2 (`go`, `cuda`, `triton`, `asm`, `js`/`ts`, `r`, `sql`) are reclassified: `go`, `js`, `ts`, `r` moved to base (Part 26); `cuda`, `triton`, `asm`, `sql` stay proposed and use the procedure below. The procedure makes adding a language **mechanical**: a language is added by supplying data and a conformance set, not by changing the engine.

> **Add-only note (2026-11-21, owner decision).** The GPU languages named in this placeholder (CUDA, Triton, OpenCL C, shader languages) are **no longer later**: they are base languages with `lang_id` 19 to 32 (Parts 31 to 39). The proposals `cuda`, `triton` of Section 14.2 are **superseded** by those parts; `asm` stays proposed except the AMD and PTX assembly forms that Part 33 covers; `sql` stays proposed. Mojo and Futhark remain extension candidates (Section 31.4). The extension procedure below is unchanged and applies to them.

## 27.1 What a new language must provide

| # | Deliverable | Content | Checked by |
| :-: | :--- | :--- | :--- |
| 1 | registry entry | `$lang` string (snake_case), `lang_id` in `19..63` (claimed in the registry table of VBF 32 Section 2.1), dialect words, file extensions, comment prefix for host-file markers, fence tag | table check in the doc validator |
| 2 | provider row(s) | row(s) in the closed provider table (Part 24.2): name, languages served, role, probe argument vector (no string program), version pattern and minimum, executable names, `tool_id` in `23..127` | presence tests (Section 24.9 set instantiated for the language) |
| 3 | front end probe | capability probes (standard flag, target, pinned probe **file**), expected outputs | `V3` of Section 24.4 |
| 4 | lowering table | the nine-part section of Part 26 (`26.k.1` to `26.k.9`): base subset with levels L0 to L3 and REFUSED rows, VBF mapping by topic, closed runtime-support names `frt_<lang>_<name>` with exec classes | section completeness check (all nine headings, all tables) |
| 5 | marshaling rules | the Vetra type to language type table with classes Z/V/C/H/X for every Vetra type of Section 21.5 | conformance set item 3 |
| 6 | `FTYP` mapping | which `fkind` rows its types use; any new `fkind` needs a VBF revision (add-only, VBF 32 Section 4) | verifier `V19.13` to `V19.16` |
| 7 | DCVBF items | language items `0x20` and up of `RFRC` (Part 23.4) | DCVBF check 18 |
| 8 | emission table | `.vemt` file (VBF 34 Section 2): type, operation, control flow, naming, profile, idiom, residual rows; shim set | table verification (VBF 34 Section 8) |
| 9 | exploit-class review | which PGX rules bite, the forbidden API list (PGX-1 to PGX-3, PGX-10), the sandbox form | review checklist of Part 24.8 |
| 10 | conformance set | the language rows of Section 28.2 (a minimum of 12 programs: scalars, control flow, strings, collections, errors, concurrency or its refusal, a boundary marshal round trip, a presence failure, a forbidden construct, a determinism run, a recovery recompile, an emission round trip) with expected results | `vetra translate --conformance <lang>` |

## 27.2 Extension procedure

1. **Claim**: propose `lang_id` and provider rows (owner decision, recorded as an `R15-POLY-nn` id in the pending list of the VBF set).
2. **Write the section** from the template of Part 26 (a draft is accepted only complete).
3. **Add data**: provider row, lowering table, marshaling table, `.vemt`, construct items; none of them requires an engine code change if the language fits an existing **lowering family** of Part 23.2 (C-like, managed, systems, dynamic, markup, assembly-like, array-semantics); a language that needs a new `FTYP` kind, a new runtime-support domain model or a new VBF operation needs a VBF revision first (add-only).
4. **Conformance**: all rows of Section 28.2 pass on a host that has the provider; hosts without it mark the rows "expected by reasoning" and the language stays `experimental`.
5. **Registration**: errors reuse `PolyglotError`; only a language-specific code needs a new row in the band (Section 28.5); the support level moves `experimental` -> `base` by owner decision.
6. **Refusals stay**: an extended language gets no exception from PGX-1 to PGX-11 or from the presence rule.

If any deliverable is missing the engine reports `ERR_TRANSLATE_EXTENSION_INCOMPLETE` naming it and the language stays unavailable (never partially enabled).

---

# 28. COVERAGE MATRIX, CONFORMANCE, GLOSSARY AND ERROR CODES

## 28.1 Coverage matrix (language x feature)

Legend: `Y` supported in the base; `S` supported for a subset (see Section 26.k.1); `L3` only as a sealed payload under `vm_bridge`; `-` refused or not applicable. Columns: **front end** probe in the table; **A to D** modes (Section 3); **Lower** = lowering to VBF at L1/L2; **Fused** = usable in a fused unit; **Emit** = emission target; **Recov** = DCVBF records; **Sandbox** = class 3 or 4 isolation possible; **Async**; **Exc** = exceptions inside the block; **Gen** = generics/templates.

| Language | FE probe | A | B | C | D | Lower | Fused | Emit | Recov | Sandbox | Async | Exc | Gen |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| C | Y | Y | Y | Y | - | Y | Y | Y | Y | Y (wasm/process) | S (atomics, threads) | - | - |
| C++ | Y | S | Y | Y | - | S | Y | Y | Y | Y | S | S | S (instances) |
| C# | Y | Y | - | - | Y | S | Y | Y | Y | Y | S | Y | S |
| Java | Y | Y | - | - | Y | S | Y | Y | Y | Y | S | Y | S (erasure) |
| Rust | Y | Y | Y | Y | - | S | Y | Y | Y | Y | S | S (panic as trap) | S |
| Go | Y | Y | - | Y | - | S | Y | Y | Y | Y | Y | S | S |
| JavaScript | Y | S | - | - | Y | S | Y | Y | Y | Y | S | S | - |
| TypeScript | Y | S | - | - | Y | S | Y | Y | Y | Y | S | S | - (erased) |
| HTML | Y | Y | - | - | - | S (const tree) | Y | data only | Y | n/a | - | - | - |
| CSS | Y | Y | - | - | - | S (tables) | Y | data only | Y | n/a | - | - | - |
| WebAssembly | Y | Y | - | - | Y | Y | Y | Y (text) | Y | Y (native) | S | S | - |
| Python | Y | S | - | - | Y | S | Y | Y | Y | Y | S | S | S |
| R | Y | S | - | - | Y | S | Y | Y | Y | Y | - | S | - |
| Ruby | Y | S | - | - | Y | S | Y | Y | Y | Y | S | S | - |
| Perl | Y | S | - | - | Y | S | Y | Y | Y | Y | - | S | - |
| Zig | Y | Y | Y | - | - | S | Y | Y | Y | Y | S | S (error unions) | S |
| Julia | Y | S | - | - | Y | S | Y | Y | Y | Y | S | S | S |
| Fortran | Y | Y | Y | Y | - | S | Y | Y | Y | Y | - | - | - |

Summary: 18 languages; 22 provider rows; native transpile is available for all 18 (as a subset for the dynamic and managed languages and for C++); on the dev host 10 languages are usable (C, C++, Java, Rust, Go, JavaScript, Python, Perl with installed tools, HTML and CSS with the built-in provider) and 8 (C#, TypeScript, WebAssembly, R, Ruby, Zig, Julia, Fortran) report `ERR_TRANSLATE_FRONTEND_MISSING`; no language reaches reflection or eval.

**Add-only note (GPU languages, 2026-11-21).** The matrix above covers the 18 CPU-side base languages. The 14 GPU base languages of Part 31 (`cuda`, `ptx`, `sass`, `hip`, `amdgcn`, `opencl_c`, `sycl`, `spirv`, `glsl_compute`, `wgsl`, `msl`, `hlsl`, `triton`, `rust_gpu`; `lang_id` 19 to 32) extend it to **32 base languages and 51 provider rows**; their coverage (roles, modes, emit, sandbox) is in the matrix of Section 31.3 and the language sections of Part 33. On the dev host no GPU language is usable end to end; the compile-only conformance rows for `cuda`, `hip`, `amdgcn`, `opencl_c` and `spirv` run through the host's `clang` (Section 32.3).

## 28.2 Conformance set

All tests are named without digits or hyphens; programs live in the language sections (26.k.9) and in the files referenced below. The set is run for every language whose provider is present; a language whose provider is absent runs only the presence rows.

| Group | Tests | Content | Expected |
| :--- | :--- | :--- | :--- |
| Presence | the nine rows of Section 24.9 and `presence_<lang>_missing_error` per absent language | error and diagnostic form | Section 24.9 |
| Fusion syntax | `fusion_brace_block_parses`, `fusion_fence_unterminated`, `fusion_block_name_duplicate`, `fusion_property_invalid_for_kind`, `fusion_unbound_capture`, `fusion_export_collision`, `fusion_nesting_denied`, `fusion_import_cycle` | Section 21.2 to 21.8 | the named error or acceptance |
| Marshaling | `marshal_matrix_complete` (every cell of Section 21.5 has a rule), `marshal_int64_to_javascript_bigint`, `marshal_str_to_java_utf16`, `marshal_fortran_column_major_view`, `marshal_lossy_needs_cast` | Section 21.5 | per cell |
| Ordering | `order_body_blocks_in_statement_order`, `order_init_phase_topological`, `order_outs_written_at_block_end` | Section 21.6 | per rule |
| Pipeline | `pipeline_vbf_path_and_interpreter_agree`, `pipeline_tiered_and_native_agree`, `pipeline_direct_refused_for_native_transpile`, `pipeline_cache_key_changes_with_pin`, `pipeline_cache_reuse_same_block`, `pipeline_deterministic_twice` | Part 22 | identical results and hashes |
| Lowering | per language, from 26.k.9 (for example `lower_c_dot_product`, `lower_java_sum_squares`, `lower_rust_panic_converted`, `lower_python_floor_division`, `lower_go_worker_pool`, `lower_wasm_double`) | Part 23 | values recorded in the sections (host runs are real; the others by reasoning) |
| Refusals | `forbid_python_eval`, `forbid_js_function_constructor`, `forbid_java_class_for_name`, `forbid_ruby_send_computed`, `forbid_perl_string_eval`, `forbid_r_parse_eval`, `forbid_c_dlopen_runtime_string`, `forbid_go_plugin_open`, `forbid_pickle_input` | PGX-1 to PGX-3, PGX-10 | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| Format | `vbf_pglm_roundtrip`, `vbf_ftyp_roundtrip`, `vbf_frit_unknown_rt_id_refused`, `vbf_fpay_hash_mismatch_refused`, `vbf_verifier_check_nineteen_negative_cases` (one per rule `V19.01` to `V19.36`), `dcvbf_rfbl_hash_binding`, `dcvbf_rfmp_span_resolution`, `dcvbf_foreign_recompile_with_tool`, `dcvbf_foreign_recompile_tool_absent` | VBF 32, DCVBF 24 | per rule |
| Emission | `emit_example_to_javascript` (VBF 33 Section 6, run with node: `61`), `emit_relooper_irreducible_dispatch_loop`, `emit_idiom_requires_records`, `emit_residual_refused_strict`, `emit_shim_semantics_vectors`, `emit_profile_levels_behave_equal`, `emit_name_collision` | Part 25 | per row |
| Security | `security_front_end_no_network`, `security_probe_no_string_program`, `security_env_cc_ignored`, `security_block_text_limit`, `security_payload_run_by_index_only` | Part 24.8 | per rule |

The doc-block check of the front end corpus covers the `vetra` blocks of Parts 21 to 30 and the language sections (`vetra/tests/platform/vdk/frontend/corpus.sh`, doc-block step); the fence-form examples are `vetra_fence` and are not parsed until the front end accepts `$fence` (Section 21.1).

## 28.3 Glossary of new terms

| Term | Definition |
| :--- | :--- |
| fused unit | a Vetra unit containing foreign blocks (Part 21) |
| foreign block (block) | one foreign-language text region with properties; kinds `decl`, `body`, `expr`, `host` |
| fusion namespace | `<block name>.<symbol>`: where a block's exports live in the unit |
| fence form | block delimited by a tag line instead of braces (proposed) |
| host-file form | foreign file with Vetra parts marked by comment markers (proposed) |
| lowering level (L0 to L3) | `abi_stub`, `typed_core`, `runtime_assisted`, `sealed_payload` (Section 23.1) |
| residual construct (lowering) | a foreign construct kept at L3 as a sealed payload |
| residual construct (emission) | a VBF construct with no row and no shim in the target table |
| sealed payload | build-time precompiled foreign artifact stored hash-addressed in `FPAY`, run only by `pay.run` index |
| runtime-support import | closed native import `frt_<lang>_<name>` of a language's support namespace; described by `FRIT` |
| foreign domain | runtime attachment scope entered by `frt.enter` (thread attach, GIL state, handle scope) |
| marshal class | Z zero-copy, V borrowed view, C copy, H opaque handle, X rejected |
| polyglot manifest (`PGLM`) | core section: languages, tool pins, blocks of a module |
| foreign type descriptor (`FTYP`) | core section: marshaling facts for a `TYPS` entry |
| emission hint (`EMHT`) | non-core advisory section for readable emission |
| closed provider table | compiled-in table of the only tools the engine may run (Part 24.2) |
| pin / pin file | exact version and hash record per language provider (`translate.pins`) |
| presence rule | no front end present, no translation: a defined error, never a fallback |
| probe | fixed argument-vector run that reports a tool's version and capabilities |
| pivot | the VBF stage between foreign code and compiled code; `--pivot=direct` skips it for eligible blocks |
| direct path | `code -> compiled code -> executed code` without VBF (jit_compile/ffi_direct blocks only) |
| emission table (`.vemt`) | per-target data mapping VBF to source templates |
| emission profile | `compact`, `readable`, `idiom`, `strict`, `lenient` |
| lowering shim | target-language function implementing a VBF semantic the target lacks |
| prelude | the emitted block of shims |
| dispatch loop | emitted `while`/`switch` form for irreducible regions |
| result-value form | error convention without exceptions: calls return `fresult` and are checked |
| idiom skeleton | template reproducing an original source construct from `RFRC` |
| `PGX-n` | exploit-class rules of this engine (Part 24.8) |
| boundary depth | number of nested cross-block calls (limit 8) |
| isolation class | 0 `in_domain` to 4 `wasm` (Section 21.7) |
| GPU terms (add-only) | the glossary of Section 39.2 (GPU language, F1/F2/F3, kernel, `GPUM`, device payload, fat module, `dev_*`, lockstep unit, `$jit` policy, `GPX-n`, `GpuTranslateError`) |

## 28.4 Error code table

Existing `TranslateError` (Section 16.3, band `E9880..E9899`, 18 of 20 used) is unchanged. The new enum `PolyglotError` carries **39** variants in the band claimed in Section 28.5 (`E1-1000..E1-1079`: code = `E1-<offset>`). Variants are listed with their offset and the Part that raises them.

| Code | Variant | Raised by | Condition |
| :-: | :--- | :-: | :--- |
| `E1-1000` | `ERR_TRANSLATE_FRONTEND_MISSING` | 24 | no provider found for the language (never falls back) |
| `E1-1001` | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | 24 | found, outside the pinned range or below the minimum |
| `E1-1002` | `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` | 24 | executable hash differs from the pin |
| `E1-1003` | `ERR_TRANSLATE_FRONTEND_PROBE_FAILED` | 24 | probe spawn failure, timeout, garbage output |
| `E1-1004` | `ERR_TRANSLATE_FRONTEND_CAPABILITY_MISSING` | 24 | tool lacks a needed capability (standard, target) |
| `E1-1005` | `ERR_TRANSLATE_PROVIDER_NOT_IN_TABLE` | 24 | provider name or `tool_id` outside the closed table |
| `E1-1006` | `ERR_TRANSLATE_PIN_FILE_INVALID` | 24 | malformed pin file or release build without exact pin |
| `E1-1007` | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` | 24 | vendored artifact missing while offline |
| `E1-1008` | `ERR_TRANSLATE_BLOCK_SYNTAX` | 21 | invalid block header, property or kind |
| `E1-1009` | `ERR_TRANSLATE_BLOCK_NAME_DUPLICATE` | 21 | two blocks with one name |
| `E1-1010` | `ERR_TRANSLATE_BLOCK_FENCE_UNTERMINATED` | 21 | fence tag line never found |
| `E1-1011` | `ERR_TRANSLATE_BLOCK_SCOPE_VIOLATION` | 21 | unbound capture, unexported symbol, name collision, overlapping block ranges |
| `E1-1012` | `ERR_TRANSLATE_BLOCK_CYCLE` | 21 | `$import` cycle or boundary call cycle through native bodies |
| `E1-1013` | `ERR_TRANSLATE_BLOCK_NESTING_DENIED` | 21 | textual nesting or depth above 8 |
| `E1-1014` | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` | 21 | pointer across class 3 or 4, lowered isolation |
| `E1-1015` | `ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED` | 21 | block count, text size or decoding bound exceeded |
| `E1-1016` | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` | 21 | type pair has no rule (class X) |
| `E1-1017` | `ERR_TRANSLATE_MARSHAL_LOSSY` | 21 | lossy conversion without cast |
| `E1-1018` | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | 23 | construct outside the base subset |
| `E1-1019` | `ERR_TRANSLATE_LOWERING_FORBIDDEN` | 23 | exploit-class construct (eval, reflection by name, dynamic load, unsafe deserialization) |
| `E1-1020` | `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN` | 23 | `frt_` name or `rt_id` not in the closed table |
| `E1-1021` | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` | 23 | foreign layout disagrees with the lowered type |
| `E1-1022` | `ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED` | 23 | exception construct cannot be encoded (unbalanced `frt.enter`/`leave`, misplaced pad use) |
| `E1-1023` | `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` | 23 | needs L3 but the mode or policy forbids it |
| `E1-1024` | `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` | 23 | `FPAY` bytes or range inconsistent with hash |
| `E1-1025` | `ERR_TRANSLATE_LINK_SYMBOL_CONFLICT` | 22 | duplicate strong symbol across blocks |
| `E1-1026` | `ERR_TRANSLATE_LINK_ABI_MISMATCH` | 22 | pins, dialects or ABIs disagree across modules |
| `E1-1027` | `ERR_TRANSLATE_PIPELINE_MODE_CONFLICT` | 22 | mode, pivot or exec mode impossible for the unit |
| `E1-1028` | `ERR_TRANSLATE_CACHE_KEY_MISMATCH` | 22 | cache entry key does not recompute |
| `E1-1029` | `ERR_TRANSLATE_NONDETERMINISTIC` | 22 | two builds differ |
| `E1-1030` | `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN` | 25 | emission target not in the closed set |
| `E1-1031` | `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` | 25 | residual construct refused |
| `E1-1032` | `ERR_TRANSLATE_EMIT_RELOOP_FAILED` | 25 | region above `reloop_limit` |
| `E1-1033` | `ERR_TRANSLATE_EMIT_SHIM_MISSING` | 25 | table row needs an absent shim |
| `E1-1034` | `ERR_TRANSLATE_EMIT_PROFILE_INVALID` | 25 | profile invalid for target, or table failed verification |
| `E1-1035` | `ERR_TRANSLATE_EMIT_ROUNDTRIP_FAILED` | 25 | requested round-trip level not met |
| `E1-1036` | `ERR_TRANSLATE_EMIT_NAME_COLLISION` | 25 | unresolvable name collision |
| `E1-1037` | `ERR_TRANSLATE_RECOVERY_ABSENT` | 25 | idiom mode without DCVBF records |
| `E1-1038` | `ERR_TRANSLATE_EXTENSION_INCOMPLETE` | 27 | extended language missing a deliverable |
| `E1-1039` | `ERR_TRANSLATE_SANDBOX_REQUIRED` | 21, 24 | untrusted policy needs class 3 or 4 |

Offsets `E1-1040..E1-1079` stay free for variants (slot width rule: `max(20, ceil(2 x 39 / 10) x 10)` = 80). Verifier failures of the new VBF sections surface as `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with these variants as cause; DCVBF failures reuse `DcvbfError` entries (the `E7680..E7699` band is full).

**Add-only note (GPU languages, 2026-11-21).** The 20 variants `ERR_TRANSLATE_GPU_*` of Part 38.3 live in the separate enum `GpuTranslateError` (`E1-1100..E1-1139`) and are **not** part of the table above. The count above (39) and the table (`E1-1000` to `E1-1039`, 40 rows) disagree by one: flagged as OQ-G3, not changed here.

## 28.5 Error band claim

| Item | Value |
| :--- | :--- |
| enum | `PolyglotError` (underlying `uint64`, namespace 1) |
| band | `@error_band("E1-1000..E1-1079")` (80 codes, 39 used) |
| why this band | the domain block `E9700`-`E9899` of the engines is full (`TranslateError` `E9880..E9899` has 18 of 20 used); the classic reserved space `E15000`-`E18999` is kept for core-std growth; a new enum may not widen a full band (registry Section 8.1), so it takes a slot in namespace `1`, whose low range `E1-1`..`E1-99999` is reserved for standard libraries that do not fit the classic space (registry Section 8.5.5 rule 2); the slot is the first free 100-aligned block of that range (no `E1-<small>` slot is allocated yet) |
| relation to `TranslateError` | independent band; `ERR_TRN_TOOLCHAIN_MISSING` (`E9881`) stays for descriptor imports with `ERR_TRANSLATE_FRONTEND_MISSING` as cause; `ERR_TRN_SANDBOX_VIOLATION` stays for runtime capability violations |
| optional overflow of `TranslateError` | `overflow: "E1-988000000..E1-988000019"` is declared (the mirror of `E9880`, registry Section 8.5.6) for future `TranslateError` variants |
| registration | **docs only**: no change to `vetra/platform/vre/registry/err.vrg` or any code; the claim is recorded as an add-only note at the end of [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) |
| pending id | R15-POLY-08: the registry owner confirms the slot |
| GPU enum (add-only) | `GpuTranslateError`, `@error_band("E1-1100..E1-1139")` (40 codes, 20 used, Section 38.3): a second enum because the 20 GPU variants cannot widen `PolyglotError` under the slot width rule; pending id R15-POLY-11 |

## 28.6 Pending convention ids introduced

| Id | Subject |
| :-: | :--- |
| R15-POLY-01 | `$lang` ids `csharp`, `java`, `go`, `js`, `ts`, `html`, `css`, `r`, `ruby`, `perl`, `fortran` in the conventions registry |
| R15-POLY-02 | VBF section kinds 17 to 20 and 45, feature bit 18, opcodes `1F0` to `1F4` |
| R15-POLY-03 | DCVBF text segments `S9` to `S13` |
| R15-POLY-04 | foreign construct code space of `RFRC` |
| R15-POLY-05 | `DCVM` `section_count` limit raised from 13 to 20 |
| R15-POLY-06 | fence, host-file and multi-language-file forms in the front end grammar; `$lang_block` property set |
| R15-POLY-07 | provider probe spelling for `builtin_markup`; `vetra translate` subcommands |
| R15-POLY-08 | `PolyglotError` band slot |
| R15-POLY-09 | `lang_id` 19 to 32 and `tool_id` 23 to 51 for the GPU languages (Part 31, 32) |
| R15-POLY-10 | VBF kind 21 `GPUM`, feature bit 19 `GPUX`, `FPAY` kinds 8 to 15, `FTYP` kinds 16 and 17, `PGLM` flag bit 3, `role` values 7 and 8, namespace `0x47505501`, rules `V19.37` to `V19.44` (Section 38.2) |
| R15-POLY-11 | `GpuTranslateError` band `E1-1100..E1-1139` (Section 38.3) |

---

# 29. CROSS-REFERENCES (PARTS 21 TO 30)

| Topic | Document |
| :--- | :--- |
| VBF new sections, ops, verifier rules | [`../platform/vbf/32-polyglot-sections-and-foreign-lowering.md`](../platform/vbf/32-polyglot-sections-and-foreign-lowering.md) |
| worked example (C and Python block, VBF text, JavaScript emission) | [`../platform/vbf/33-polyglot-worked-example.md`](../platform/vbf/33-polyglot-worked-example.md) |
| emission tables, relooper, shims | [`../platform/vbf/34-emission-tables-and-structured-control-flow.md`](../platform/vbf/34-emission-tables-and-structured-control-flow.md) |
| DCVBF foreign records and example | [`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md), [`../platform/dcvbf/25-polyglot-recovery-worked-example.md`](../platform/dcvbf/25-polyglot-recovery-worked-example.md) |
| VBF container, sections, features, verifier | [`../platform/vbf/3-container-header-and-section-table.md`](../platform/vbf/3-container-header-and-section-table.md), [`../platform/vbf/13-verifier-rules-and-errors.md`](../platform/vbf/13-verifier-rules-and-errors.md), [`../platform/vbf/17-textual-form-vbfs.md`](../platform/vbf/17-textual-form-vbfs.md), [`../platform/vbf/16-libraries-modules-and-linking.md`](../platform/vbf/16-libraries-modules-and-linking.md) |
| DCVBF recovery set | [`../platform/dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../platform/dcvbf/2-relation-to-vbf-and-extension-mechanism.md), [`../platform/dcvbf/22-alternative-source-forms.md`](../platform/dcvbf/22-alternative-source-forms.md), [`../platform/dcvbf/23-instantiation-provenance-and-class-descriptors.md`](../platform/dcvbf/23-instantiation-provenance-and-class-descriptors.md) |
| execution modes of VBF | [`../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md`](../platform/vvm/37-vbf-executor-execution-modes-and-tiering.md) |
| front end doc-block classification | [`../platform/vdk/19-frontend-conformance-classification.md`](../platform/vdk/19-frontend-conformance-classification.md) |
| unified value container (bounds, canonical rules) | [`../conventions/unified-value-container-format.md`](../conventions/unified-value-container-format.md) |
| exploit-class rules | [`memory-safety.md`](memory-safety.md) Section 18.11 |
| error registry and the band claim | [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md), `platform/vre/10-error-registry-vrg-format.md` |
| foreign standard libraries (ledger) | [`../std/ledger`](../std/ledger) (Section 18.8 also: `ledgers/engines__translational-engine.md`) |
| imports and descriptors | [`../conventions/imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3 |
| execution classes, foreign-call ring | [`execution-engine.md`](execution-engine.md) |
| compilation engine (VIR, VBF streaming) | [`compilation-engine.md`](compilation-engine.md) |
| GPU languages, device targets, memory and scheduling (Parts 31 to 39) | [`../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md), [`../platform/vvm/30-unified-compute-and-memory-backend-targets.md`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) to [`../platform/vvm/35-unified-compute-and-memory-gaps.md`](../platform/vvm/35-unified-compute-and-memory-gaps.md), [`../platform/vvm/40-neural-large-model-class.md`](../platform/vvm/40-neural-large-model-class.md) Section 8 |
| GPU addenda to VBF and DCVBF | [`../platform/vbf/32-polyglot-sections-and-foreign-lowering.md`](../platform/vbf/32-polyglot-sections-and-foreign-lowering.md) Section 15, [`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md) Section 11 |

`std/net/directory_services` is unrelated to this part.

---

# 30. IMPLEMENTATION BACKLOG (NOTHING IS IMPLEMENTED BY THIS DOCUMENT)

Added after the documentation is complete. Modules are proposed under `vetra/platform/vdk/translational/` (the module path of the addendum above) and the VBF/DCVBF trees; none exists yet. Order is dependency order; each item lists its tests.

| # | Item | Module (proposed) | Depends on | Tests |
| :-: | :--- | :--- | :-: | :--- |
| 1 | closed provider table, probe runner, pin file parser, discovery, presence errors, diagnostics | `translational/provider` | none | Section 24.9 set |
| 2 | block splitter (brace form; then fence, host-file, multi-language file), property validation, scope/namespace resolution, init order, isolation classes | `translational/fusion` | front end grammar change (R15-POLY-06) | fusion syntax group |
| 3 | VBF section codecs: `PGLM`, `FTYP`, `FRIT`, `FPAY`, `EMHT`, feature `POLY`, ops `frt.enter`/`frt.leave`/`pay.run`/`exc.class`/`frt.poll`, text form declarations | `vbf/polyglot` | none (format) | `vbf_*` rows |
| 4 | verifier check 19 (`V19.01` to `V19.36`) with negative cases | `vbf/verifier` | 3 | `vbf_verifier_check_nineteen_negative_cases` |
| 5 | boundary stub generator and marshaling tables (Z/V/C/H/X), `FTYP` builder | `translational/marshal` | 3 | marshaling group; ABI corpus of Section 18.6 |
| 6 | C front end (clang provider) to VBF at L1/L0, then C++ instances | `translational/frontend_c` | 1, 3, 5 | C and C++ rows of Section 28.2 |
| 7 | Rust, Zig, Go, Fortran front ends | `translational/frontend_systems`, `frontend_fortran` | 6 | per-language rows |
| 8 | wasm reader and lowering (op by op), capability sandbox | `translational/frontend_wasm` | 3, 5 | wasm rows |
| 9 | dynamic-language front ends: Python, JavaScript, TypeScript, Ruby, Perl, R, Julia (typed subset lowering, L3 payload builder, vetting tables) | `translational/frontend_dynamic` | 3, 5 | dynamic rows, refusal group |
| 10 | managed-language front ends: Java, C# (class-file and IL readers, managed arena runtime support) | `translational/frontend_managed` | 3, 5 | managed rows |
| 11 | markup front ends: HTML, CSS (constant trees, cascade resolver) | `translational/frontend_markup` | 3 | markup rows |
| 12 | runtime-support libraries `frt_<lang>_<name>` per language (closed tables compiled into the engine) | `translational/runtime_support` | 3 | per-language rows |
| 13 | link passes P5 (type unification, import resolution, stub inlining, manifest merge) and the unit pipeline P0 to P8 with cache keys and determinism check | `translational/pipeline` | 2 to 12 | pipeline group |
| 14 | CLI: `vetra translate` (`--pivot`, `--recover`, `--offline`, `--untrusted`, `--pin-update`, `--verify-determinism`, `--conformance`) and flags of the exec-mode launcher | `cli` | 13 | CLI tests |
| 15 | DCVBF writers/readers `RFBL`, `RFMP`, `RFNM`, `RFRC`, text segments, check 18 rows `VR-20` to `VR-26`, recompile check | `dcvbf/foreign` | 3, 6 | `dcvbf_*` rows |
| 16 | emission: `.vemt` loader and verifier, template expander, relooper, shim collector, profiles; tables for JavaScript, Python, C, Rust, Go, wasm text first, then the rest | `translational/emit`, `translational/emit_tables` | 3 | emission group |
| 17 | idiom-preserving emission and round-trip levels using DCVBF | `translational/emit` | 15, 16 | emission group |
| 18 | extension procedure checker (`ERR_TRANSLATE_EXTENSION_INCOMPLETE`) | `translational/extension` | 1, 16 | Section 27 checks |
| 19 | rigorous end-to-end suite across all groups (after the implementation items) | `tests/platform/vdk/translational` | all | whole Section 28.2 |
| 20 | GPU provider rows `23` to `51`, library-provider probe (`vetrac provider probe`), `lib_roots` and `arch` pin keys, GPU presence errors (Part 32) | `translational/provider` (extension) | 1 | `presence_gpu_*` set of Section 38.6 |
| 21 | VBF GPU codecs: `GPUM` (kind 21), `fdevptr`/`fdevview`, `FPAY` kinds 8 to 15, `PGLM` flag, feature `GPUX`; verifier `V19.37` to `V19.44` with negative cases (Section 38.2) | `vbf/gpu` | 3, 4 | `vbf_gpum_roundtrip`, `vbf_verifier_check_gpu_negative_cases` |
| 22 | closed device intrinsic table (`dev_*`) and the launch marshaling (extent triples, kernel parameter classes) (Sections 33.0, 37.2) | `translational/gpu/marshal_launch` | 5, 21 | `launch_args_are_extent_triples`, marshaling rows |
| 23 | virtual-ISA reader (own parser; L1 subset, L3 sealing of tensor-core and async-copy instructions) with the real clang PTX corpus (Section 33.2) | `translational/gpu/reader_virtual_isa` | 21 | `ptx_reader_accepts_clang_output` |
| 24 | portable-IR word reader and writer (SPIR-V kernel and shader flavours, structured-flow check) and `spirv_val` integration (Section 33.8) | `translational/gpu/reader_portable_ir` | 21 | `spirv_*` rows |
| 25 | virtual-ISA emitter (F1): lowest version and target rule, deterministic text (Section 33.2.6, 34.5) | `translational/gpu/emit_virtual_isa` | 16, 21, 22 | `ptx_emit_vector_add_text`, `emit_ptx_version_minimum_rule` |
| 26 | machine-code emitter for the AMD family (text form and code object), assembler round trip through the pinned compiler driver (Section 33.5) | `translational/gpu/emit_machine_code` | 20, 21, 22 | `amdgcn_assemble_roundtrip` |
| 27 | portable-IR emitter for both flavours with the relooper for the shader flavour (Section 33.8.6) | `translational/gpu/emit_portable_ir` | 16, 24 | `emit_relooper_shader_flavour`, `spirv_deterministic_ids` |
| 28 | shader-text readers and emitters (WGSL, MSL, HLSL, GLSL export) (Sections 33.9 to 33.12) | `translational/gpu/reader_shader_text`, `translational/gpu/emit_shader_text` | 16, 24 | `wgsl_*`, `msl_*`, `hlsl_*`, `glsl_compute_*` rows |
| 29 | device-source front ends (F2/F3): CUDA C++, HIP, OpenCL C through pinned compilers, plus the export emitters (Sections 33.1, 33.4, 33.6) | `translational/gpu/frontend_device_cpp`, `translational/gpu/emit_device_source` | 6, 20, 21, 23 | `cuda_*`, `hip_*`, `opencl_c_*` rows |
| 30 | Triton-subset front end (own Python-subset reader), Rust device flows (route b), SYCL front end (Sections 33.7, 33.13, 33.14) | `translational/gpu/frontend_tile_python`, `translational/gpu/frontend_device_rust`, `translational/gpu/frontend_single_source` | 7, 9, 29 | `triton_*`, `rust_gpu_*`, `sycl_*` rows |
| 31 | device-layer load and launch path: sealed-module attach, JIT policy, fat-module selection, completion to `$intr`, no blocking waits (Part 35) | `platform/vvm/executor` (device layer, `frt_*` imports) | 21, 22, vvm 33 `__pipeline__` | `gpu_launch_completion_interrupt`, `gpu_module_load_refused_wrong_arch` |
| 32 | device memory commands to the APIs (`MAP`, `UNMAP` + zeroize, `HINT`, peer copy, secret and managed-memory rules) (Parts 34.3, 36) | `platform/vvm/executor/device_memory` | 31 | memory and scheduling group of Section 39.1 |
| 33 | determinism-mode scanner and the exact integer kernels per target with the CPU oracle (Section 37.5) | `translational/gpu/numerics_mode` | 23, 24, 25 to 27 | `numerics_mode_scanner_flags_approx`, `exact_integer_dot_limbs_equal_cpu` |
| 34 | DCVBF writers/readers for the GPU items `0x20` to `0x27` and the recompile check for GPU blocks (Section 38.4) | `dcvbf/foreign` (extension) | 15, 21 | `dcvbf_gpu_items_roundtrip` |
| 35 | GPU conformance suite and doc-block checks; the G and M classes run in the final rigorous pass on one device per vendor class (Section 39.1) | `tests/platform/vdk/translational/gpu` | 20 to 34 | whole Section 39.1 |

Rules for the build (per the project policy): implement items with small tests first, run the rigorous end-to-end suite at the end; no foreign tool is vendored by the engine; every provider interaction goes through item 1; every new numeric error code is registered in the registry only when the band slot of Section 28.5 is confirmed.

## 30.1 Open questions for the owner

1. Confirm the surface keyword: keep `$lang_block` with `$kind` (this document) or introduce a separate `$foreign` keyword.
2. Confirm the fence tag alphabet (`[A-Z_]{3,32}`) and the host-file marker spelling.
3. Confirm the VBF kind numbers 17 to 20 and 45, feature bit 18, opcodes `1F0` to `1F4`, and DCVBF kinds 68 to 71 with bits 4096 to 32768.
4. Confirm the `PolyglotError` slot `E1-1000..E1-1079` (or give a classic slot).
5. Confirm the Java `vm_bridge` (`java_vm`) and C# `dotnet_sdk` providers, which this document admits although Section 18.1 says "no JVM bridge".
6. Release builds require exact pins (policy 0 or 2): confirm.
7. HTML and CSS as base languages with the built-in provider only: confirm they are not emission targets for code.
8. `DCVM` `section_count` limit (13 to 20) and text segments `S9` to `S13`.
9. Whether `--pivot=direct` should exist at all (it loses VBF, DCVBF and cross-ISA re-materialisation).
10. GPU languages (Parts 31 to 39): the owner questions OQ-G1 to OQ-G18 are listed in Section 38.8 (numbers, VBF/DCVBF items, error enum, atomic scope operand, licensing, SASS, WebGPU exception, Mojo/Futhark, DXIL, experimental providers, run-time compile, jit default, certification).


---

# 31. GPU LANGUAGES AS BASE LANGUAGES (OWNER DECISION 2026-11-21)

> **ADD-ONLY PART (Parts 31 to 39).** Nothing above is rewritten. Where this part contradicts older text (Part 14.2 "`cuda`, `triton`, `asm` stay proposed", Part 27 "GPU languages ... explicitly later", Section 3.5 and 8.4 `cuda` as a descriptor-only language), **this part governs** and the older rows stay valid for descriptor imports. Status **DESIGN**: nothing is implemented; the dev host has no GPU, so every result marked "expected by reasoning" was **not run**; results marked "real" were run on the dev host on 2026-11-21 (Section 32.3).

## 31.1 The decision and why

**Owner decision (2026-11-21):** the GPU coding languages are **primary (base) languages** of the translational engine, with the same standing as the 18 CPU-side languages of Part 26: each has a registry entry, provider rows, a nine-part language section, marshaling rules, an emission table, error codes and conformance tests.

Reason (owner): a GPU accepts instructions only in a small set of languages and virtual or native ISAs: CUDA C++, PTX and (read-only) SASS for NVIDIA; HIP and AMD GCN/CDNA/RDNA machine code for AMD; OpenCL C, SYCL and SPIR-V (Level Zero, Xe) for Intel and others; Vulkan GLSL and SPIR-V compute; WGSL (WebGPU); Metal Shading Language (Apple); HLSL/DXIL (DirectX); Rust through rust-gpu (SPIR-V) and cuda-oxide or the `nvptx64`/`amdgcn` rustc targets (PTX, AMDGCN); Triton as a Python kernel source. **Vetra code and Vetra commands therefore must be translated into those languages (and into PTX and the other ISAs) to send instructions to the GPU.** Only with that translation can one unified CPU/GPU usage and one `$vmem` across host and device memory exist ([`../platform/vvm/30-unified-compute-and-memory-backend-targets.md`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) to `35`).

## 31.2 Two roles, three flows

Every GPU language can play two roles; the matrix of Section 31.3 states which roles each one has.

| Role | Meaning | Parts |
| :--- | :--- | :--- |
| **source** | foreign device code (and its host side where the language has one) is read, checked and lowered to VBF/DCVBF like any foreign block (Parts 21 to 23); the kernel becomes a Vetra function with the device marker (VBF 14 Section 5, bit `KERNEL`, R14-VBF2-13 PENDING) or a sealed device payload (`FPAY`, level L3) | 33, 38 |
| **target** | Vetra kernels and Vetra commands are emitted as that language or ISA (Part 25 emission tables, `.vemt`) and finalised by the pinned provider or by the vendor driver | 34, 35 |

| Flow | Path | Providers needed | Class |
| :--- | :--- | :--- | :--- |
| **F1 own emission** | VBF kernel -> Vetra's own back end (`gpu_ptx_spirv`, GCN emitter, SPIR-V word writer, [`../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) intro note) -> PTX text / HSACO / SPIR-V words -> vendor driver JIT | **none at build time** (the vendor driver at load time) | the assembly-rooted path; no foreign compiler, no LLVM |
| **F2 provider path** | foreign GPU source -> pinned provider (`nvcc`, `nvrtc`, `hipcc`, `clang`, `glslang`, `dxc`, `naga`, `xcrun metal`, ...) -> device module (PTX, cubin, HSACO, SPIR-V, DXIL, metallib, WGSL) kept as `FPAY` payload (L3) | the provider rows of Part 32 | presence rule applies in full |
| **F3 source lowering** | foreign GPU source -> own front end -> VBF L1/L2 -> F1 | the provider as front end only where the language needs one (preprocessor, templates) | same as Part 23 |

F1 is the **default for Vetra-originated code**; F2 is used when a unit contains foreign GPU source whose constructs F3 cannot lower (L3). Neither flow may silently replace the other: a missing provider is `ERR_TRANSLATE_FRONTEND_MISSING` (Part 24), never a switch to F1, and a missing F1 table for a target is `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN`, never a switch to F2 (the presence rule of Section 24.1 extended: **no flow fallback**).

## 31.3 Matrix of GPU languages (continues the matrix of Section 26.0)

`lang_id` values `19` to `32` are claimed from the reserved range `19..63` (VBF 32 Section 2.1, **PENDING CONVENTION R15-POLY-09**). Roles: S source, T target, I inspect only (no lowering, no emission). Modes as in Section 26.0; mode D (`vm_bridge`) is **not offered** for any GPU language (a device module is never run inside a foreign VM). `native_transpile` (A) for a GPU language means F3 (own lowering); `jit_compile` (B) means F2 (provider builds the device module at build time, loaded by the driver); `ffi_direct` (C) means host-side driver API calls only (module load, launch) through the `$extern` bridge.

| # | Language | `$lang` | `lang_id` | Roles | Providers (Part 32.2) | Modes | Default | Dev host |
| :-: | :--- | :--- | :-: | :-: | :--- | :-: | :-: | :--- |
| 19 | CUDA C++ | `cuda` | 19 | S, T | nvcc, nvrtc, clang, cuda_driver | A, B, C | B | clang device-only compile real (nvptx64 target); nvcc, nvrtc, ptxas, driver absent |
| 20 | PTX | `ptx` | 20 | S, T | ptxas (optional verify and cubin), cuda_driver (module load); the PTX reader is the engine's own (no other PTX assembler exists) | A, B, C | A | no ptxas, no driver |
| 21 | SASS | `sass` | 21 | I | cuobjdump, nvdisasm | inspect only | - | absent |
| 22 | HIP / ROCm | `hip` | 22 | S, T | hipcc, clang, hip_runtime | A, B, C | B | clang amdgcn target real; hipcc and ROCm absent |
| 23 | AMD GCN/CDNA/RDNA assembly | `amdgcn` | 23 | S, T | clang (assembler), hip_runtime | A, B, C | A | clang assembles real (gfx942) |
| 24 | OpenCL C | `opencl_c` | 24 | S, T | clang, llvm_spirv, opencl_icd | A, B, C | B | clang to SPIR-V real; ICD loader absent |
| 25 | SYCL | `sycl` | 25 | S | icpx, clang, ocloc, level_zero_loader, opencl_icd | A (subset), B | B | not installed |
| 26 | SPIR-V (kernel and shader flavours; Level Zero, Xe) | `spirv` | 26 | S, T | spirv_as, spirv_val, spirv_dis, spirv_opt, level_zero_loader, ocloc | A, B, C | A | tools absent; clang writes SPIR-V (real) |
| 27 | Vulkan GLSL compute | `glsl_compute` | 27 | S, T | glslang, spirv_val, vulkan_loader | A, B, C | B | tools absent; `libvulkan` files present, no GPU |
| 28 | WGSL (WebGPU) | `wgsl` | 28 | S, T | naga, tint, webgpu_impl | A, B, C | A | not installed |
| 29 | Metal Shading Language | `msl` | 29 | S, T | metal_tool, metallib_tool, metal_framework | A, B, C | B | not available on Linux |
| 30 | HLSL / DXIL | `hlsl` | 30 | S, T | dxc, spirv_val, vulkan_loader | A, B, C | B | not installed |
| 31 | Triton-style Python kernels | `triton` | 31 | S | triton_compiler, python3 | A, B | A | Triton not installed |
| 32 | Rust GPU flows | `rust_gpu` | 32 | S | rustc, rust_gpu_backend, cuda_oxide | A (subset), B | B | rustc 1.98.1 lists the `nvptx64` and `amdgcn` targets (real); GPU backends and nightly absent |

Dialect defaults: CUDA C++ `cuda_cpp17`, PTX the lowest `.version` that covers the used instructions (VBF emitter rule of the bootstrap document Section 1.1), HIP `hip_cpp17`, OpenCL C `opencl_c_30` (language) over device versions 1.2 to 3.1, SPIR-V `spirv_14` (1.4 is what clang writes for OpenCL, real), GLSL `glsl_450` with `vulkan_13` environment, WGSL the W3C CR snapshot named in the pin, MSL `msl_4`, HLSL shader model `sm_66` default (6.9 supported when the pin says so), Triton the pinned package version, Rust GPU nightly named by the pin.

## 31.4 Why these are primary, and Mojo and Futhark are not

| Candidate | Judgement | Reason |
| :--- | :--- | :--- |
| CUDA C++, PTX, HIP, OpenCL C, SPIR-V, GLSL, WGSL, MSL, HLSL | primary | each is the **entry language of a driver or runtime** that no other language can replace |
| SASS | primary as `I` (inspect) | no vendor assembler exists; an unofficial assembler is **forbidden** (33.3) |
| AMD machine assembly | primary | the AMD GPU accepts HSACO machine code; the LLVM assembler is the standard route (same ISA the bootstrap document emits directly) |
| SYCL | primary as source | single-source C++ over several backends; needed to read existing oneAPI code; **never an emission target** (its output is C++ plus a runtime model that the engine would not control) |
| Triton | primary as source | the dominant Python kernel dialect; source only |
| Rust GPU flows | primary as source | Rust is a base language (26.5); the two GPU flows add device entry rules only |
| **Mojo** | **not primary** | it reaches the GPU only through its own MAX/compiler stack that lowers to PTX, AMDGCN or Metal: those outputs are already reachable through the primary languages; its GPU API moved between packages in recent releases (research note, Section 38.8), so the surface is not stable enough to be a base contract. Candidate for Part 27 (extended), as a CPU/GPU language, on owner request |
| **Futhark** | **not primary** | it is a functional array language whose compiler **produces C, CUDA, OpenCL, HIP or ISPC source**: it is reachable as a producer through `c`, `cuda`, `hip` and `opencl_c` without a section of its own. (No source was found in this session's searches; the judgement rests on the language's documented design, to be confirmed.) Extended-support candidate |

## 31.5 Relation to the existing GPU documents

| Document | Relation |
| :--- | :--- |
| bootstrap GPU spec | its F1 emitters (PTX text, HSACO, SPIR-V words) are the **targets** of Part 34; its statement "no `nvcc` is needed" stays true for F1; this part adds F2/F3 for foreign source; its `$vmem` tier mapping (Section 4.5) is extended in Part 36; its launch contract (Section 4.1) is reused in Part 35 |
| vvm 30 to 35 | the **device targets** (`nvidia_ptx`, `nvidia_sass`, `amd_gcn`, `amd_rdna`, `amd_cdna`, `intel_gpu_spirv`, `apple_agx_metal`) of vvm 30 Section 4 each get the language(s) of Section 31.6; commands `LAUNCH`, `COPY`, `FENCE`, `MAP`, `HINT`, `COMPILE` of vvm 33 Section 4 are what Part 35 translates |
| memory-safety | `$vmem` tiers (six, canonical) and ownership rules; Part 36 |
| tensor engine | tile shapes and numerics tables of vvm 30 Section 6 stay the source for kernel shapes |
| `.vgr` (std graphs) | a `.vgr` graph is stored as INODE arrays (CSR link arrays, struct columns); on a device the arrays are **extents** (vvm 31) of ordinary dtype; no GPU-specific format exists, and a graph kernel is an ordinary kernel over those extents; no `.vgr` change is needed |

## 31.6 Target to language map (which language serves which vvm target)

| vvm 30 target | Primary emission | Provider-path languages (F2/F3 sources accepted) | Module container |
| :--- | :--- | :--- | :--- |
| `nvidia_ptx` | PTX text (F1) | cuda, ptx, triton, rust_gpu (ptx flow), opencl_c via SPIR-V is **not** accepted by the NVIDIA driver and is refused | PTX, cubin, fatbin |
| `nvidia_sass` | none: cubin only through `ptxas` (F2); SASS is inspect-only | - | cubin |
| `amd_gcn`, `amd_rdna`, `amd_cdna` | HSACO machine code (F1) | hip, amdgcn, opencl_c (through clang amdgcn), triton (AMD backend), rust_gpu (amdgcn target) | HSACO |
| `intel_gpu_spirv` | SPIR-V words, kernel flavour (F1) | sycl, opencl_c, spirv | SPIR-V, zebin |
| Vulkan row (`amd_rdna` on Windows, any Vulkan device) | SPIR-V words, shader flavour (F1) | glsl_compute, hlsl (dxc `-spirv`), wgsl (naga/tint to SPIR-V), rust_gpu (spirv flow) | SPIR-V |
| `apple_agx_metal` | MSL source then `metallib` (F2: Apple's compiler is the only producer of the final `metallib`) | msl, hlsl (Apple's shader converter is **not** a provider in this version), wgsl via MSL emission | metallib |
| WebGPU (browser or native wgpu/Dawn) | WGSL text (F1) | wgsl | WGSL text |
| DirectX 12 (Windows) | HLSL text then DXIL via `dxc` (F2) | hlsl | DXIL container |

An unsupported pair (for example a SPIR-V kernel module sent to an NVIDIA device) is `ERR_TRANSLATE_GPU_ARCH_UNSUPPORTED` at build time and `ERR_UC_ABI_MISMATCH` (`E9928`) if it reaches the scheduler.

---

# 32. PROVIDER ROWS, PROBING AND DEV-HOST FINDINGS FOR THE GPU LANGUAGES

This part extends the closed provider table of Section 24.2 (**add-only**; rows `1` to `22` are unchanged, `clang` row `1` additionally serves `cuda`, `hip`, `opencl_c`, `amdgcn` and `spirv` output, see 32.2). All rules of Part 24 hold: the table is compiled in, probes are argument vectors without string programs (PGX-1), no `PATH` lookup, hash pins, no network, no fallback.

## 32.1 Two kinds of provider

| Kind | Examples | Discovery | Probe | Hash pin |
| :--- | :--- | :--- | :--- | :--- |
| **tool** (executable) | `nvcc`, `ptxas`, `hipcc`, `glslang`, `dxc`, `spirv_val`, `naga`, `xcrun metal` | `tool_roots` of Section 24.3 | the row's argument vector (version) | `sha256` of the executable |
| **runtime library** | `cuda_driver` (`libcuda.so.1`, `nvcuda.dll`), `nvrtc`, `hip_runtime`, `level_zero_loader`, `opencl_icd`, `vulkan_loader`, `webgpu_impl`, `metal_framework` | `lib_roots` (new pin-file key: absolute directories; default the standard library directories of the install layout; `LD_LIBRARY_PATH`, `DYLD_*` and `PATH` are **not** consulted) | the toolchain's own `["vetrac", "provider", "probe", "<provider>"]` (spelling PENDING R15-POLY-07, as for `builtin_markup`): it opens the library **by the fixed file names of the row**, reads its version query function and exits; the unit never names a library | `sha256` of the library file |

A runtime library provider has `role` `2` (runtime). It is loaded **only by the VVM device layer** (`__pipeline__` device discovery, vvm 30 Section 5), at start or at the first use, **by the static name of the row**, never through a name or path supplied by a unit, a block or the environment (PGX-3). A graphics or compute driver is a vendor component of the operating system image and its hash cannot normally be pinned per release: for drivers the pin policy is `1` (version range only) and the **module** that runs on it is the pinned artifact (its `FPAY` hash, and the sealing of vvm 33 Section 8, `E9905`/`E9906`).

## 32.2 Provider rows `23` to `51`

Rows are numbered in the closed table; `tool_id` values `52` to `127` stay reserved. Host status is for the dev host of 2026-11-21 (Section 32.3). Version patterns are the shapes the vendors document; the exact banner text is verified when the row is implemented (marked "expected").

| `tool_id` | Provider | Languages | Role | Probe argument vector (version) | Version pattern (expected) | Minimum | Host status |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 23 | `nvcc` | cuda | front end, compiler | `["nvcc", "--version"]` | `Cuda compilation tools, release 13.x, V13.x.x` | 12.0 | not installed |
| 24 | `nvrtc` | cuda, ptx | library: NVIDIA runtime compiler (**build-time use only**, 32.4) | `["vetrac", "provider", "probe", "nvrtc"]` | `nvrtc=<major>.<minor>` | 12.0 | not installed |
| 25 | `ptxas` | ptx, cuda | assembler: PTX to cubin, verifier of PTX | `["ptxas", "--version"]` | `Cuda compilation tools, release 13.x, V13.x.x` | 12.0 | not installed (clang's CUDA driver fails when it tries to start it, 32.3) |
| 26 | `cuobjdump` | sass, ptx, cuda | inspector (fatbin/cubin listing, SASS and PTX dump) | `["cuobjdump", "--version"]` | `Cuda compilation tools, release ...` | 12.0 | not installed |
| 27 | `nvdisasm` | sass | inspector (SASS disassembler) | `["nvdisasm", "--version"]` | `Cuda compilation tools, release ...` | 12.0 | not installed |
| 28 | `cuda_driver` | cuda, ptx | runtime library: CUDA driver API (`libcuda.so.1`, `nvcuda.dll`) | `["vetrac", "provider", "probe", "cuda_driver"]` | `cuda_driver=<api version>` (`cuDriverGetVersion` value, 12000 means 12.0) | 12000 | absent |
| 29 | `hipcc` | hip | front end, compiler driver | `["hipcc", "--version"]` | `HIP version: 7.x.x` followed by the clang banner | 6.0 | not installed |
| 30 | `hip_runtime` | hip, amdgcn | runtime library: HIP runtime and HSA (`libamdhip64.so`, `libhsa-runtime64.so`) | `["vetrac", "provider", "probe", "hip_runtime"]` | `hip_runtime=<major>.<minor>` | 6.0 | absent |
| 31 | `icpx` | sycl | front end, compiler (Intel DPC++/C++) | `["icpx", "--version"]` | `Intel(R) oneAPI DPC++/C++ Compiler 20xx.x.x` | 2024.0 | not installed |
| 32 | `level_zero_loader` | spirv, sycl | runtime library: oneAPI Level Zero loader (`libze_loader.so.1`) | `["vetrac", "provider", "probe", "level_zero_loader"]` | `level_zero=<major>.<minor>` | 1.9 | absent |
| 33 | `opencl_icd` | opencl_c, spirv, sycl | runtime library: OpenCL ICD loader (`libOpenCL.so.1`) | `["vetrac", "provider", "probe", "opencl_icd"]` | `opencl_icd=<major>.<minor>` | 1.2 (3.0 for SPIR-V ingestion: OpenCL 2.1 or later) | absent |
| 34 | `glslang` | glsl_compute | front end (GLSL to SPIR-V) | `["glslangValidator", "--version"]` | `Glslang Version: <build>` plus `SPIR-V Version 0x00010600` | 11.0 | not installed |
| 35 | `spirv_as` | spirv | assembler (text to words) | `["spirv-as", "--version"]` | `SPIRV-Tools v20xx.x` | 2022.1 | not installed |
| 36 | `spirv_val` | spirv, glsl_compute, hlsl, wgsl, opencl_c | validator (mandatory for every SPIR-V module before sealing) | `["spirv-val", "--version"]` | `SPIRV-Tools v20xx.x` | 2022.1 | not installed |
| 37 | `spirv_dis` | spirv | inspector (words to text) | `["spirv-dis", "--version"]` | `SPIRV-Tools v20xx.x` | 2022.1 | not installed |
| 38 | `spirv_opt` | spirv | optimiser (optional, **off by default**: a transformation pass changes bytes, hence the hash) | `["spirv-opt", "--version"]` | `SPIRV-Tools v20xx.x` | 2022.1 | not installed |
| 39 | `naga` | wgsl, glsl_compute, spirv | front end, translator (WGSL, GLSL, SPIR-V, MSL, HLSL) | `["naga", "--version"]` | `naga <major>.<minor>.<patch>` | 0.14 (table minimum; pin sets the real one) | not installed |
| 40 | `tint` | wgsl | front end, translator (WGSL to SPIR-V, MSL, HLSL) | `["tint", "--version"]` | `tint <build>` | pinned build | not installed |
| 41 | `dxc` | hlsl | front end, compiler (DXIL, SPIR-V) | `["dxc", "--version"]` | `dxcompiler: 1.x.xxxx` (release names such as `1.9.2602`) | 1.8 | not installed |
| 42 | `metal_tool` | msl | front end, compiler (MSL to AIR) | `["xcrun", "-sdk", "macosx", "metal", "--version"]` | `Apple metal version <build>` | the SDK that supports the pinned `$dialect` | not available (Linux host) |
| 43 | `metallib_tool` | msl | linker (AIR to `metallib`) | `["xcrun", "-sdk", "macosx", "metallib", "--version"]` | `Apple metallib version <build>` | same as 42 | not available |
| 44 | `metal_framework` | msl | runtime: Metal framework (macOS, iOS), built into the OS | `["vetrac", "provider", "probe", "metal_framework"]` | `metal_gpu_family=<name>` | Apple GPU family 7 | not available |
| 45 | `vulkan_loader` | glsl_compute, spirv, hlsl, wgsl | runtime library: Vulkan loader (`libvulkan.so.1`, `vulkan-1.dll`) | `["vetrac", "provider", "probe", "vulkan_loader"]` | `vulkan_api=<major>.<minor>.<patch>` | 1.1 (1.3 for subgroup and memory-model features of Part 36) | loader file present (`libvulkan.so.1.4.341`), no compute-capable device |
| 46 | `webgpu_impl` | wgsl | runtime library: native WebGPU implementation (wgpu-native or Dawn) | `["vetrac", "provider", "probe", "webgpu_impl"]` | `webgpu_impl=<name> <version>` | pinned | absent |
| 47 | `llvm_spirv` | opencl_c, spirv | translator (LLVM bitcode to SPIR-V; optional second path next to clang's native SPIR-V back end) | `["llvm-spirv", "--version"]` | `LLVM/SPIR-V Translator Version: <n>` | 17 | not installed |
| 48 | `ocloc` | spirv, sycl, opencl_c | compiler: Intel offline compiler (SPIR-V to native Xe binary, AOT) | `["ocloc", "--version"]` | `Intel(R) Graphics Compute Runtime ... ocloc <version>` | pinned | not installed |
| 49 | `triton_compiler` | triton | front end, compiler (Python package) | `["python3", "<pinned probe file>"]` (the probe **file** imports the package and prints its version, PGX-1) | `triton=<major>.<minor>.<patch>` | 3.0 | not installed |
| 50 | `rust_gpu_backend` | rust_gpu | front end: rustc codegen backend to SPIR-V (`rustc_codegen_spirv` through `spirv-builder`), **vendored** crate | `["vetrac", "provider", "probe", "rust_gpu_backend"]` | `rust_gpu=<crate version>; rustc=<pinned nightly>` | pinned | absent |
| 51 | `cuda_oxide` | rust_gpu | front end: Rust to PTX rustc backend (NVIDIA research project), **vendored** | `["vetrac", "provider", "probe", "cuda_oxide"]` | `cuda_oxide=<version>; rustc=<pinned nightly>; llvm=<pinned>` | pinned (experimental) | absent |

Rules added to Section 24.2 for these rows: (1) **a row serves only the languages it lists**; `clang` (row `1`) serves `cuda` (device-only and host+device), `hip`, `opencl_c`, `amdgcn` through its capability bits (32.3 probes), never `ptx` assembling (no such path exists), never `msl`, `hlsl`, `wgsl`, `glsl_compute` (it has no front end for them); (2) `nvcc` and `hipcc` are **drivers** that start other programs (`cicc`, `ptxas`, `fatbinary`, `clang`, a host compiler): the engine **never** lets a driver search for them; it passes explicit paths of the pinned provider rows (`--compiler-bindir`, `--cuda-path`, `--rocm-path`, `-ccbin` pointing into the unit's pinned tool bundle) so that presence of `ptxas` is checked by the engine (`ERR_TRANSLATE_FRONTEND_MISSING` naming `ptxas`), not discovered as a spawn failure of the driver (host finding 4 below shows the driver's own failure form); (3) NVIDIA and Apple toolchains carry licenses that restrict redistribution: the engine **never vendors them** (Part 30 rule: no foreign tool is vendored); a tool bundle for air-gapped hosts (Section 24.7) holds only what the owner is licensed to copy; (4) a provider that is a Python package or a vendored crate has its hash pinned over the package/crate archive.

Pin file examples (add-only to Section 24.5):

```text
lang cuda        provider nvcc        names nvcc        version >=12.4  policy 1
lang cuda        provider clang       names clang       version 21.1.8  sha256 89de05502b264b9959ba5499c56e2573b285f27b36b61edee21cbe92c1419e19 policy 2
lang ptx         provider ptxas       names ptxas       version >=12.4  policy 1
lang cuda        provider cuda_driver                   version >=12000 policy 1
lang spirv       provider spirv_val   names spirv-val   version >=2022.1 policy 1
lang rust_gpu    provider rust_gpu_backend vendor vendor/rust sha256 <archive hash> policy 2
arch cuda        sm_80 sm_90 sm_100
arch hip         gfx90a gfx942 gfx950
```

The new key `arch` lists the device architectures the unit is built for (`sm_*`, `gfx*`, `xe_*`, `apple_*`, `spirv_<version>`, `wgsl`, `dxil_<sm>`); it is part of the cache key (Section 35.6) and of `GPUM` (38.2). A build for an architecture outside the pin's `arch` row is `ERR_TRANSLATE_GPU_PIN_ARCH`.

## 32.3 Dev-host findings (real runs on 2026-11-21)

The dev host is a KVM-guest VPS: its only display device is a QEMU standard VGA (`1234:1111`), it has no `/dev/nvidia*`, no render node and no compute driver. Nothing below ran on a GPU. **Everything in this section was produced by the host's `clang 21.1.8` (Ubuntu) compiling to GPU targets without any GPU SDK, and by file listings.** Scratch files were written to a scratch directory outside the repository and deleted.

| # | Command (shape) | Real result |
| :-: | :--- | :--- |
| 1 | `clang -print-targets` | lists `nvptx`, `nvptx64`, `spirv`, `spirv32`, `spirv64` and `amdgcn` (listed as "AMD GCN GPUs"): the capability bits `gpu_target_nvptx64`, `gpu_target_spirv64`, `gpu_target_amdgcn` are **true** |
| 2 | `clang --target=nvptx64-nvidia-cuda -O2 -S k.c` (plain C function) | output header `Generated by LLVM NVPTX Back-End`, `.version 4.2`, `.target sm_30`, `.address_size 64`; the function is `.visible .func` (a device function, **not** `.entry`) with `.param .b64` parameters |
| 3 | same with `-march=sm_80`, `sm_90`, `sm_100` | `.version 7.0 / .target sm_80`; `.version 7.8 / .target sm_90`; `.version 8.6 / .target sm_100` (the clang minimum per target; the bootstrap document Section 1.1 table is the owner of the version map: an NVIDIA release-note cross-check of `sm_100` against `8.6` versus `8.7` is an open item, Section 38.8) |
| 4 | `clang -x cuda --cuda-device-only --cuda-gpu-arch=sm_80 -nocudainc -nocudalib -S k.cu` with `__global__` defined as `__attribute__((global))` and the `__nvvm_read_ptx_sreg_*` builtins | `.visible .entry _Z4vaddPfPKfi(.param .u64 .ptr .align 1 ..., .param .u64 .ptr .align 1 ..., .param .u32 ...)` and `mov.u32 %r2, %ctaid.x; mov.u32 %r3, %ntid.x; ... mov.u32 %r5, %tid.x;` (spilled to a local depot at `-O0`; real) |
| 5 | `clang -x cuda --cuda-gpu-arch=sm_80 -nocudainc -nocudalib -c k.cu` (host plus device) | **fails**: `clang: error: unable to execute command: posix_spawn failed: No such file or directory` then `clang: error: ptxas command failed with exit code 1`: the presence rule case; the engine reports `ERR_TRANSLATE_FRONTEND_MISSING` naming `ptxas` (tool_id 25) and does **not** fall back to emitting PTX only |
| 6 | `clang --target=amdgcn-amd-amdhsa -mcpu=gfx942 -nogpulib -O2 -S hk.c` (kernel marked `__attribute__((amdgpu_kernel))`, `__builtin_amdgcn_workitem_id_x`) | header `.amdgcn_target "amdgcn-amd-amdhsa--gfx942"`; `global_load_dword v1, v0, s[2:3]`, `global_load_dword v2, v0, s[0:1]`, `v_add_f32_e32 v1, v1, v2`, `global_store_dword v0, v1, s[0:1]`; metadata `.amdhsa_next_free_vgpr 3`, `.value_kind: global_buffer`; plain `-S` of a C function without `-mcpu` defaults to `gfx700` and writes `.amdhsa_code_object_version 6` |
| 7 | `clang --target=amdgcn-amd-amdhsa -mcpu=gfx942 -nogpulib -c hk.c` then the same with `-x assembler -c hk.s` | both write `ELF 64-bit LSB relocatable, AMD GPU architecture version 1` (`file`): the **assemble round trip** (text to object) works with no ROCm |
| 8 | `clang --target=spirv64 -x cl -cl-std=CL2.0 -O2 -c k.cl` and the same with `-cl-std=CL3.0` | a 1048-byte SPIR-V module for the first; header words `07230203 00010400 002b0015 00000040 00000000`: magic `0x07230203`, **version 1.4** (`0x00010400`), generator `0x002b0015` (the LLVM SPIR-V back end), bound `0x40`; `strings` shows the import `OpenCL.std`: this is the **kernel flavour** (OpenCL memory model); the CL3.0 build has the same version word |
| 9 | `rustc --print target-list` (330 entries) | contains `nvptx64-nvidia-cuda` and `amdgcn-amd-amdhsa`; the installed toolchains are `stable` and `1.98` (no nightly, `-Zbuild-std` not available): building device crates is **expected by reasoning to fail with the presence error for the pinned nightly**, not run |
| 10 | tool listing | **absent**: `nvcc`, `ptxas`, `cuobjdump`, `nvdisasm`, `hipcc`, `glslangValidator`, `glslc`, `dxc`, `naga`, `tint`, `spirv-as`, `spirv-val`, `spirv-dis`, `spirv-opt`, `llvm-spirv`, `llc`, `ocloc`, `clinfo`, `vulkaninfo`, `xcrun`; Python modules `triton`, `numpy` absent |
| 11 | library listing | `libvulkan.so.1` (file name `libvulkan.so.1.4.341`) and the Mesa ICD libraries (`libvulkan_lvp.so` software rasteriser, `_intel`, `_radeon`, `_nouveau`, `_virtio`, `_asahi`, `_gfxstream`) are **present as files**; `libcuda`, `libOpenCL`, `libamdhip64`, `libze_loader` are absent. The software ICD `lvp` could run Vulkan compute on the CPU; it was **not probed** (no `vulkaninfo`) and the engine treats it as a device only if `__pipeline__` discovery lists it |

Consequences for the presence report (add-only to the test `presence_host_toolchains`, Part 38): `clang` serves `cuda` device-only, `hip`/`amdgcn` device-only, `opencl_c` to SPIR-V, `spirv` writing; **no GPU language is usable end to end on this host** (no provider chain completes: `cuda` needs `ptxas` or the driver; `hip` needs a HIP runtime to run; `opencl_c` and `spirv` need an ICD or driver to run); compile-only conformance rows for `cuda`, `hip`, `amdgcn`, `opencl_c`, `spirv` (written by clang) are **runnable** here, all others are "expected by reasoning".

## 32.4 What the runtime-compiler row means (PGX rule)

`nvrtc` (and `clBuildProgram`-style online compilers, `vkCreateShaderModule` from GLSL, `MTLDevice.makeLibrary(source:)`) compile **source text at run time**: that is evaluation of a string as code (PGX-1). The engine uses them **only at build time** (the source is a block of the unit, hashed, compiled by a pinned provider, stored as `FPAY`); no function of the runtime-support tables accepts source text. The device layer accepts only **modules that arrive as sealed payloads** (vvm 33 Section 8). The scheduler's `COMPILE` command (vvm 33 op `0x0B`) lowers a **VBF body with F1 emitters** (or a pinned provider if the policy allows run-time providers: default **no**); it never takes text from user data.

---

# 33. BASE GPU LANGUAGE SUPPORT (ONE SECTION PER LANGUAGE)

The 14 sections below follow the template of Part 26 (`33.k.1` base subset, `.2` front end, `.3` lowering to VBF, `.4` runtime-support imports, `.5` marshaling, `.6` reverse emitter notes, `.7` security notes, `.8` diagnostics, `.9` test plan). Section numbers `33.1` to `33.14` follow the order of the matrix of Section 31.3 except that `33.k` is `lang_id - 18`. Error names are those of Section 38.3. "Real" means run on the dev host (Section 32.3); "expected" means by reasoning, not run.

## 33.0 Rules common to all GPU languages

| Topic | Rule |
| :--- | :--- |
| device entry | a **kernel** is a function with the VBF device marker (`KERNEL` bit of the `ENTY` `ext` word, VBF 14 Section 5, R14-VBF2-13 PENDING) and a row in `GPUM` (Section 38.2); until the bit is assigned, a kernel exists only as an `FPAY` payload plus its `GPUM` row (level L3) |
| device function | lowered at L1 like any function; **forbidden in device code** (all languages): exceptions (`invoke`, pads), unbounded recursion (a static call depth bound is required, default 8, `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN`), indirect calls to host functions, `vmem.*` operations (the host does memory management, Part 36), `async.*`, `chan.*`, `routine.*`, dynamic allocation (`malloc` in a kernel) unless the block says `$dev_heap: true` (and then only on rows with the capability), `setjmp`/`longjmp`, printing (`printf` in a kernel only under `$dev`) |
| address spaces | a pointer is `ptr<T, tier 1>` plus an `FTYP` `fdevptr` row (Section 38.2) naming the space: `generic`, `global`, `shared`, `local`, `constant`, `param`; a pointer **never crosses** spaces without the explicit cast table of the language; a mismatch is `ERR_TRANSLATE_GPU_ADDRESS_SPACE` |
| thread and block ids, barriers, shuffles, votes, atomics scopes | every language builtin maps to the **common device intrinsic set** `dev_*` of Section 37.2 (closed table); language sections list only the spelling |
| integers and floats | Section 37.5 numerics rules; signed overflow is `add.wrap` in `$release` (no undefined behaviour is carried), as for C |
| host side | a language that has a host part (CUDA C++, HIP, OpenCL C host API, SYCL, Metal, Vulkan) is lowered as a **host block** whose driver calls are runtime-support imports `frt_<lang>_*` (all exec class ASYNC or SYNC-GATE, Part 35); the host part is optional: a unit may contain only the device part and let Vetra generate the host side (Part 34) |
| levels | L0 abi stub (kernel signature only), L1 typed core (arithmetic, control flow, memory, atomics, barriers), L2 runtime assisted (cooperative groups, async copy, matrix-core helpers by name), L3 sealed payload (asm, tensor-core intrinsics, TMA, unsupported language features) |
| flows | F1/F2/F3 of Section 31.2; no flow fallback |
| device-specific operations without VBF analogue (matrix-core `mma`, TMA, `tcgen05`, `wgmma`, `mfma`, `dpas`, `simdgroup_matrix`) | L2 through the tile helper functions of the tensor engine (vvm 30 Section 6 shape tables) when the shape is in the table; otherwise L3 payload with the architecture recorded |

## 33.1 CUDA C++ (`$lang: "cuda"`, lang_id 19)

Base version: CUDA C++ over the C++ subset of Section 26.2 for **device code**, C++17 default, C++20 where the pinned provider accepts it. Front ends: `clang` (row 1, device-only and host+device, needs a CUDA installation for headers/libdevice) and `nvcc` (row 23); `nvrtc` (row 24) for build-time compile of a device-only block. The documented CUDA feature set is NVIDIA's CUDA Programming Guide and PTX ISA (Section 38.7).

### 33.1.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `__global__` kernels, `__device__` functions, `__host__ __device__` | L1 | kernel return type must be `void`; `__global__` template instances are separate kernels |
| memory spaces `__shared__` (static, and dynamic `extern __shared__`), `__constant__`, `__device__` variables, `__managed__` | L1 | spaces per 33.0; `__managed__` variables only on rows with the managed capability (Part 36) |
| built-ins `threadIdx`, `blockIdx`, `blockDim`, `gridDim`, `warpSize` | L1 | `dev_thread_idx` etc.; `warpSize` is a **constant of the target row** (32 on NVIDIA), never a runtime value |
| `__syncthreads`, `__syncwarp`, `__threadfence_block/_threadfence/_threadfence_system` | L1 | `dev_barrier`, `dev_fence` with scope block/warp/device/system |
| `__shfl_sync` family, `__ballot_sync`, `__any_sync`, `__all_sync`, `__activemask` | L1 | `dev_shfl`, `dev_vote`; the mask argument is mandatory (no legacy non-sync forms) |
| atomics `atomicAdd/Sub/Min/Max/Exch/CAS/And/Or/Xor/Inc/Dec`, `cuda::atomic_ref` with scope | L1 | `atomic.*` with scope operand (open item OQ-G4, Section 38.8); float add on 32-bit and 64-bit by capability |
| `__launch_bounds__`, `__restrict__`, `__grid_constant__`, `__maxnreg__` | L1 | recorded in `GPUM` (max threads, min blocks, registers) |
| cooperative groups (`this_thread_block`, `tiled_partition`, `grid_group::sync`) | L2 | `grid_group::sync` needs the cooperative launch capability |
| `cp.async`/`memcpy_async`, `cuda::barrier`/`pipeline`, `wmma`, tensor-core `mma` helpers | L2/L3 | L2 where the tensor-engine shape table covers the tile; otherwise L3 |
| dynamic parallelism (`<<<>>>` inside a kernel) | REFUSED | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` (a device-initiated launch bypasses the `__pipeline__` ring and the scheduler); opt-in `$dev_launch: true` is **not offered** in this version |
| virtual functions, RTTI, exceptions, `thread_local`, `new`/`delete` in device code | REFUSED | same error (objects with virtuals are allowed only if constructed in device code; not offered) |
| inline PTX (`asm("...")`) | L3 | literal strings only, under `$unsafe`; vetted by the PTX reader of 33.2 (no runtime string) |
| texture/surface objects, graphics interop, `printf`, `assert` in a kernel | REFUSED / `$dev` only | `assert` becomes `trap.if` |
| host code (`cudaMalloc`, `<<<>>>` launch syntax, streams, events, graphs) | host block | each runtime call is a `frt_cuda_*` import (33.1.4); `<<<grid, block, shmem, stream>>>` is the launch of 33.1.3 |

### 33.1.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `clang` (row 1) with `-x cuda --cuda-gpu-arch=sm_NN --cuda-path=<pinned>`; `nvcc` (row 23) with explicit `-ccbin`; `nvrtc` (row 24, device-only strings at build time); closed table |
| minimum | nvcc 12.0, nvrtc 12.0, clang 17 (table rows); PTX ISA of the pin |
| probe 1 | `["nvcc", "--version"]`; clang: the `-print-targets` probe of 32.3 item 1 (`gpu_target_nvptx64`) |
| probe 2 | capability `cuda_sm_<NN>` for every architecture in the pin `arch` row: an `nvcc --list-gpu-arch`/`--list-gpu-code` style probe on the pinned bundle (expected) or `clang --cuda-device-only --cuda-gpu-arch=sm_NN -S` on the pinned probe file (**real** for `sm_80`: item 4 of 32.3, needs `-nocudainc -nocudalib` on this host) |
| probe 3 | `["ptxas", "--version"]` (row 25) when a cubin payload is requested |
| hash pin | per provider; the CUDA toolkit libraries (`libdevice`) and headers are a **header set** (`role` 6) with their own hash (`ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` if absent) |
| offline | no fetch; the CUDA toolkit is a vendored header/library bundle on the tool roots |
| dev host | **absent** (no nvcc, nvrtc, ptxas, libdevice, CUDA headers); clang can compile **device-only** when the builtin shims of 32.3 item 4 are supplied, which a unit does not do: a CUDA block on this host reports `ERR_TRANSLATE_FRONTEND_MISSING` (CUDA headers or `ptxas`), never a partial build |

### 33.1.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| types | `int`/`unsigned` 32, `long long` 64, `float`, `double`, `__half` (f16), `__nv_bfloat16` (bf16 as `int16` bit pattern with conversion ops, VBF has no bf16 type), `float2/4`, `int4` as `vec` of the element type; `dim3` as `struct{u32,u32,u32}` |
| kernels | `__global__ f(args)` -> kernel function plus `GPUM` row (name hash, param count, shared bytes static, `launch_bounds`) |
| launch `k<<<g,b,s,st>>>(args)` | host-side `call` of `frt_cuda_launch(kernel_index, grid[3], block[3], shared_bytes, stream, args...)` which builds a `LAUNCH` packet (vvm 33 op `0x02`); arguments that are device pointers become `(extent_id, version, access)` triples, never raw `CUdeviceptr` values (Part 36) |
| memory model | per Part 36 tables; `volatile` is a volatile memory flag; `__ldg`/`__ldcg` are cache hints (`dev_cache_hint`) |
| exceptions/errors | none; `cudaError_t` returns of host calls become `fresult` (Section 7.1 conventions) |
| concurrency | streams and events are `H` handles; `cudaStreamSynchronize` is **not** exposed: completion is an `$intr` plus `$handle` (bootstrap document Section 4.3); a block that calls it blocking is refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`) |
| templates | instantiation by the front end; each instance an `INST` row (feature `GENI`) |
| dynamic dispatch | none in device code |
| GC/ownership | device allocations are `$vmem` extents (Part 36); `cudaMalloc` returned memory is adopted as an extent owned by the block's task |

### 33.1.4 Runtime-support imports

| Import | Purpose | Exec class | Notes |
| :--- | :--- | :-: | :--- |
| `frt_cuda_module_attach` | attach a sealed PTX/cubin payload as a module | ASYNC | by `FPAY` index only; load is vvm `COMPILE`/`VERIFY` |
| `frt_cuda_launch` | commit a kernel launch | SYNC-GATE then ASYNC | validate descriptor, ring slot commit (vvm 33) |
| `frt_cuda_stream_create`, `frt_cuda_stream_wait_event`, `frt_cuda_event_record` | stream and event handles | ASYNC | maps to scheduler lanes and fences (vvm 32) |
| `frt_cuda_copy_async` | `cudaMemcpyAsync` equivalent | ASYNC | `COPY` packet with kind h2d/d2h/d2d/peer |
| `frt_cuda_prefetch`, `frt_cuda_advise` | `cuMemPrefetchAsync`, `cuMemAdvise` equivalents | ASYNC | `HINT` packet (vvm 33 op `0x0A`) |
| `frt_cuda_host_func` | `cuLaunchHostFunc` equivalent | ASYNC | completion becomes `$intr` |
| `frt_cuda_attr_query` | device attribute read (`cuDeviceGetAttribute`) | COMPUTE | from the capability descriptor, no driver call at use time |
| `frt_cuda_graph_capture` | stream capture to a graph | ASYNC | optional, capability `graph` |

### 33.1.5 Marshaling

| Vetra type | CUDA C++ type | Class | Rule |
| :--- | :--- | :-: | :--- |
| `int32/uint32/int64/float32/float64/bool` | same | Z | kernel parameter by value (limit 4096 bytes; 32764 bytes on CUDA 12.1 and later for Volta+: the row `param_bytes` of `BackendCaps` decides) |
| device pointer / `Slice[T]` | `T*` in global space | V | an extent triple at the launch layer; the kernel sees the address the launch packet materialises (never visible to user code, vvm 31 Section 1) |
| `@repr(C) $struct` | `struct` | Z | by value in the parameter buffer, alignment from the foreign layout; vector types need 8 or 16 alignment |
| `float16`/`bfloat16` | `__half`/`__nv_bfloat16` | Z | 16-bit patterns |
| `$opaque` handles (streams, events) | `cudaStream_t`, `cudaEvent_t` | H | owned by the device layer |
| host `str`, collections | - | X | rejected across the launch boundary (no heap on device) |

### 33.1.6 Reverse emitter notes (Vetra to CUDA C++)

- Kernel emission: a Vetra kernel becomes `extern "C" __global__ void <name>(params)` with the global index `blockIdx.x * blockDim.x + threadIdx.x` (and y/z) or a grid-stride loop (profile `readable`); the `$par_for` chunk size becomes the loop step.
- Arithmetic: wrap arithmetic on signed types is emitted through unsigned casts (CUDA C++ signed overflow is undefined); `fma` is emitted as `fmaf` explicitly and contraction is turned off (`--fmad=false` / `-ffp-contract=off`) in `reproducible` and `exact` modes.
- `ct.select`, `mem.wipe` are not representable on a GPU in a constant-time guarantee (no such property exists): emitted only with the audit note and refused in `strict`.
- Host side: Vetra commands (Part 34.3) become runtime API or driver API calls (`cuLaunchKernel` for a loaded module); `libvetra_rt` is not required on the device.
- Residual: `vmem.*`, `async.*`, `chan.*` (refused on the device); `i128` (shim over two `unsigned long long`).

### 33.1.7 Security notes

| Rule | Effect for CUDA C++ |
| :--- | :--- |
| PGX-1 | no NVRTC or `cuModuleLoadData` of a runtime string (32.4); inline PTX only as a literal |
| PGX-2, PGX-3 | `cuModuleGetFunction(name)` with a runtime string, `cuModuleLoad(path)`, `dlopen` of `libcuda` by a unit: refused; kernel handles come from the static `GPUM` index |
| PGX-6, PGX-7 | `nvcc` is started with an argument vector and an explicit environment (`CUDA_PATH`, `CUDA_HOME`, `NVCC_*` are inert strings), a read-only unit tree |
| PGX-8 | block text, template instantiation depth, PTX output size bounded |
| device memory safety | the GPU has **no hardware bounds trap** on global memory: the L1 lowering inserts `bounds`/`trap.if` where the extent is known; sanitizer runs are test oracles only |
| information leaks | shared and local memory are uninitialised on entry: the emitter zero-fills shared arrays that are read before written when `$zero_on_free` policy is on; secret-tagged extents never enter managed memory (Part 36) |
| forbidden APIs | dynamic parallelism, device `malloc` (unless `$dev_heap`), `printf` in release, `cudaDeviceSynchronize` blocking, `asm volatile` with a computed string |

### 33.1.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| no nvcc/clang/nvrtc | `ERR_TRANSLATE_FRONTEND_MISSING` | `cuda front end not installed: tried nvcc, clang` |
| `ptxas` missing for cubin or verify | `ERR_TRANSLATE_FRONTEND_MISSING` | `ptxas not installed (tool_id 25)` (real form on the host: 32.3 item 5) |
| `sm_NN` not in pin `arch` | `ERR_TRANSLATE_GPU_PIN_ARCH` | `sm_90 is not listed in the pin arch row` |
| `sm_NN` unknown to the provider | `ERR_TRANSLATE_GPU_ARCH_UNSUPPORTED` | `nvcc 12.0 cannot target sm_100` |
| dynamic parallelism, recursion over bound, exceptions | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` | `construct 'device launch' cannot be lowered` |
| kernel returns non-void, bad template kernel | `ERR_TRANSLATE_GPU_KERNEL_SIGNATURE` | `kernel 'f' must return void` |
| registers or shared memory above the row limit | `ERR_TRANSLATE_GPU_RESOURCE_LIMIT` | `static shared memory 233472 B exceeds 232448 B for sm_90` |
| pointer space mismatch | `ERR_TRANSLATE_GPU_ADDRESS_SPACE` | `shared pointer passed where global is required` |
| runtime string module load | `ERR_TRANSLATE_GPU_RUNTIME_COMPILE_REFUSED` | `module bytes must come from FPAY` |
| compile error in a block | `ERR_TRN_BLOCK_TYPE_ERROR` | provider message with the foreign span |

### 33.1.9 Test plan

Real (compile-only, clang device-only, Section 32.3 item 4): the vector-add kernel yields `.entry` with `%ctaid.x`, `%ntid.x`, `%tid.x`. Everything else expected by reasoning.

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `cuda_vector_add_entry_emitted` | device-only compile of the sample kernel for `sm_80` | PTX has `.visible .entry`, `.target sm_80`, `.version 7.0` or higher (real with clang on the host, shims required) |
| `cuda_ptxas_absent_error` | cubin requested, `ptxas` missing | `ERR_TRANSLATE_FRONTEND_MISSING` naming `ptxas` (real condition on the host) |
| `cuda_no_flow_fallback` | block built with `nvcc` pin, `nvcc` hidden, `clang` present, no `clang` in the pin | `ERR_TRANSLATE_FRONTEND_MISSING` (clang not tried) |
| `cuda_dynamic_parallelism_refused` | kernel launching a kernel | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` |
| `cuda_launch_by_extent` | launch packet args for a device pointer | `(extent_id, version, access)` triples, no raw address |
| `cuda_runtime_string_module_refused` | `cuModuleLoadData` of a computed string | `ERR_TRANSLATE_GPU_RUNTIME_COMPILE_REFUSED` |
| `cuda_float_contract_off_reproducible` | `reproducible` build of `a*b+c` | explicit `fma` or separate mul/add per the recorded rule, no `fma.rn` contraction by the provider (needs `nvcc`, expected) |
| `cuda_roundtrip_vetra_to_cuda_to_vbf` | emit Vetra kernel as CUDA C++, lower it again | equal behaviour on the VBF interpreter oracle (expected) |

## 33.2 PTX (`$lang: "ptx"`, lang_id 20)

PTX is NVIDIA's **virtual ISA**: text, unlimited virtual registers, forward compatible, finalised to SASS by the driver JIT or by `ptxas` (the PTX ISA documentation; the current ISA version at the time of the research notes is **9.5** per the CUDA features archive, Section 38.7). It is the **primary emission target of F1** for NVIDIA and a source language (read by the engine's own PTX reader).

### 33.2.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| directives `.version`, `.target sm_NN[a\|f]`, `.address_size 64`, `.visible`/`.extern`/`.weak`, `.entry`, `.func` | L0/L1 | `.version` is the **lowest that covers the instructions used** (emitter rule); `.target` with the `a` suffix (architecture specific) or `f` (family specific) is recorded in `GPUM` and is **not forward compatible** (bootstrap document Section 1.1) |
| state spaces `.reg`, `.sreg`, `.const`, `.global`, `.local`, `.param`, `.shared::cta`, `.shared::cluster`, `.tex` (legacy), `.tensormap` | L1 | map to the spaces of 33.0 (`.shared::cluster` and `.tensormap` need capability bits) |
| arithmetic, logic, shift, compare, select, convert (`cvt` with rounding and saturation modifiers), `fma`, `mad`, `min`/`max`, `abs`, `popc`, `clz`, `bfe`/`bfi`, `prmt`, `lop3` | L1 | all rows of the VBF integer and float families (VBF 6, 29) |
| `ld`/`st` with cache operators (`.ca`, `.cg`, `.cs`, `.lu`, `.cv`, `.wb`, `.wt`), `ld.volatile`, `ld.acquire`, `st.release`, `atom`, `red`, `fence`, `membar` | L1 | scope `.cta`/`.cluster`/`.gpu`/`.sys` into `dev_fence`; cache operators into `dev_cache_hint` |
| control: `bra`, predicated instructions `@p`, `@!p`, `ret`, `exit`, `call` | L1 | CFG; predication lowers to `select` or a branch |
| `bar.sync`, `bar.warp.sync`, `barrier.cluster`, `shfl.sync`, `vote.sync`, `match.sync`, `activemask`, `redux.sync` | L1 | `dev_barrier`, `dev_shfl`, `dev_vote` |
| `mma.sync`, `ldmatrix`, `cp.async` (+ groups), `mbarrier.*`, `wgmma.*`, `tcgen05.*`, `cp.async.bulk.tensor` (TMA), `setmaxnreg`, `elect.sync`, `griddepcontrol` | L2/L3 | `mma.sync` family L2 where the tensor-engine shape is in the table; `wgmma`, `tcgen05`, TMA, `mbarrier` are **L3** (sealed payload; verified by `ptxas`) |
| `texture`/`surface` instructions, graphics-only instructions, `brx.idx` with computed tables, `alloca`/`stacksave` dynamic stack | REFUSED/L3 | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` |
| `.pragma`, `.loc`, `.file`, `.section` debug | front end | debug sections become `DBGL`-style rows; `.pragma "nounroll"` kept as a hint |

### 33.2.2 Front end

| Item | Value |
| :--- | :--- |
| provider | **the engine's own PTX reader** (a table-driven parser, Section 34.2; no external PTX assembler exists); `ptxas` (row 25) is an **optional verifier and cubin producer** (presence rule applies when requested: `$verify: ptxas`, or when a cubin is a required output) |
| minimum | PTX ISA 7.0 readable; `ptxas` 12.0 |
| probe | `["ptxas", "--version"]`; capability `ptx_isa_<major><minor>` from the pinned probe file `ptxas -arch=sm_NN -c probe.ptx` (a PTX **file**, never `-c` text) |
| rule | a PTX `.version` above the pin's `ptx_max` is `ERR_TRANSLATE_GPU_ISA_VERSION_UNSUPPORTED`; an unknown instruction is `ERR_TRANSLATE_LOWERING_UNSUPPORTED`; PTX text is accepted only as a literal or file (PGX-1) |
| dev host | the reader is the engine's: runnable; `ptxas` absent (32.3); **real**: clang produces valid PTX text for `sm_80`, `sm_90`, `sm_100` that the reader must accept (conformance corpus, Section 39) |

### 33.2.3 Lowering to VBF

| Topic | Rule |
| :--- | :--- |
| registers | `.reg` virtual registers become SSA values, block parameters at joins; types `.b8..b64`, `.u*`, `.s*`, `.f16`, `.bf16`, `.f32`, `.f64`, `.pred` map to VBF `int`/`float`/`bool` (bit-typed `.bN` registers are `intN`) |
| predication | `@p instr` -> `select` for pure instructions, a conditional block for effects |
| special registers | `%tid`, `%ntid`, `%ctaid`, `%nctaid`, `%laneid`, `%warpid` -> `dev_thread_idx` etc.; `%clock`, `%globaltimer` -> `dev_clock` (COMPUTE, non-deterministic: refused in `reproducible`/`exact`) |
| params | `.param` of a kernel -> function parameters; by-value structs per `.align` and size |
| memory | `ld`/`st` per space; `atom`/`red` -> `atomic.*` with scope; `fence` per scope; `bar` -> `dev_barrier` |
| control | `bra`/labels -> CFG edges; irreducible flow is legal in VBF |
| tensor and async-copy instructions | L3 sealed payload keeps the PTX text as is; the kernel is callable by `pay.run` index only |
| determinism | integer instructions are exact; float instructions carry their rounding modifier (`.rn` default for add, mul, fma) into the VBF float semantics; `.approx` and `.ftz` variants are recorded and **refused in `exact`/`reproducible`** (`ERR_TRANSLATE_GPU_NUMERICS_MODE`) |

### 33.2.4 Runtime-support imports

`frt_ptx_module_attach` (ASYNC; the driver JIT path: the module is passed to the driver with a JIT option list from a fixed table: optimisation level, target architecture, max registers, **no** user strings), `frt_ptx_function_index` (COMPUTE; static index to function), `frt_ptx_jit_log_read` (COMPUTE; bounded 16 KiB log), plus the `frt_cuda_*` launch imports of 33.1.4 (PTX shares the CUDA driver layer).

### 33.2.5 Marshaling

Kernel `.param` list = the CUDA marshaling of 33.1.5 (by value, extents as pointers). A `.param` `.ptr` with `.align` annotation gives the `fdevptr` space and alignment; mismatch of size or alignment between the `GPUM` row and the PTX `.param` list is `ERR_TRANSLATE_GPU_KERNEL_SIGNATURE`.

### 33.2.6 Reverse emitter notes (Vetra to PTX; the primary target)

- Emission is **F1**: VBF -> block graph -> structured or unstructured (PTX has `bra`, so **no relooper is needed**; irreducible regions stay as branches) -> text from the `.vemt` table of the `ptx` target; no LLVM; the output is deterministic.
- The emitter writes the lowest `.version` and the lowest `.target` that cover the instructions used, then **raises the target only to the pinned `arch` list** (one module per architecture, or one `compute_NN` PTX plus per-arch cubins, Section 35.4).
- Register allocation: the emitter uses virtual registers (unlimited); `ptxas`/JIT allocate; the emitter reports **estimated pressure** to `GPUM` (`regs_est`) for the scheduler, labelled ESTIMATE.
- Shared memory: static `.shared .align N .b8 name[size]`; dynamic via `extern .shared`; TMA-aligned tiles (1024-byte alignment for 128-byte swizzle) per the bootstrap document Section 1.3.
- Memory model: acquire/release accesses and scoped fences are emitted from the memory flags (Part 36); `membar.gl` is **not** emitted (legacy alias of `fence.sc.gpu`).
- Not representable: VBF handle types, exceptions, `vmem.*` (refused earlier at 33.0).

### 33.2.7 Security notes

| Rule | Effect for PTX |
| :--- | :--- |
| PGX-1 | the PTX reader parses text from a file/literal only; `ptxas` is spawned from a vector (`ptxas -arch=sm_NN -o x.cubin x.ptx`), no shell |
| PGX-5 | emitted PTX and cubin are hashed (`FPAY`); `ptxas` version and hash enter the cache key |
| module integrity | the device layer loads **sealed** modules only (vvm 33 Section 8, `E9905`, `E9906`) |
| JIT | the driver JIT is a trusted vendor component; policy `$jit: deny` forces a cubin payload for the exact architecture (`ERR_TRANSLATE_GPU_JIT_DENIED` if none) |
| resource bounds | PGX-8 plus `max_registers`, `shared_bytes`, `param_bytes` limits per row checked before emission |

### 33.2.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| `.version` above the pin | `ERR_TRANSLATE_GPU_ISA_VERSION_UNSUPPORTED` | `ptx .version 9.5 exceeds pin ptx_max 8.8` |
| `.target` not in pin `arch` | `ERR_TRANSLATE_GPU_PIN_ARCH` | `target sm_100a not listed in the pin arch row` |
| instruction needs `a`/`f` feature the target lacks | `ERR_TRANSLATE_GPU_CAPABILITY_BIT` | `wgmma needs sm_90a` |
| `ptxas` verify failed | `ERR_TRANSLATE_GPU_MODULE_VERIFY` | ptxas message, escaped, first 256 bytes |
| driver refuses module (JIT error, arch mismatch) | `ERR_TRANSLATE_GPU_MODULE_LOAD` (run time: `E9907` `ERR_UC_COMPILE_FAILED` at the scheduler) | `driver rejected module: no kernel image for sm_80` |
| unknown instruction, texture, computed `brx.idx` | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` / `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` | instruction name and line |

### 33.2.9 Test plan

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `ptx_reader_accepts_clang_output` | feed the three host-generated PTX files (`sm_80` `.version 7.0`, `sm_90` `7.8`, `sm_100` `8.6`) | all lower at L1, function `vadd` present (real inputs, reader runnable) |
| `ptx_version_minimum_rule` | emit a kernel with only integer instructions for `sm_80` | `.version 7.0` (rule; compare with real clang `7.0`) |
| `ptx_emit_vector_add_text` | Vetra vector add -> PTX | contains `ld.global.f32`, `add.f32`, `st.global.f32`, `mov.u32 %rN, %tid.x`; equality with the golden text (expected; the golden is produced by the emitter and independently checked against clang's output structurally) |
| `ptx_wgmma_is_sealed` | a PTX file with `wgmma.mma_async` | level L3 payload, callable by `pay.run` only |
| `ptx_approx_refused_exact` | `rcp.approx.f32` under `exact` | `ERR_TRANSLATE_GPU_NUMERICS_MODE` |
| `ptx_jit_deny_policy` | `$jit: deny`, no cubin for the device arch | `ERR_TRANSLATE_GPU_JIT_DENIED` |
| `ptx_ptxas_verify_absent` | `$verify: ptxas`, ptxas missing | `ERR_TRANSLATE_FRONTEND_MISSING` |

## 33.3 SASS (`$lang: "sass"`, lang_id 21)

SASS is NVIDIA's undocumented native assembly, different per architecture. There is **no NVIDIA assembler**, and community assemblers are reverse-engineered tools that this engine will not use. SASS is therefore **inspect only**: the engine can disassemble a cubin that `ptxas` produced and report facts, never assemble, lower or emit SASS.

### 33.3.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `cuobjdump -sass`, `nvdisasm` output of a cubin | inspect | parsed as **data**: per function instruction histogram, register count, spill (`STL`/`LDL`) count, shared bytes, barrier use; no execution, no lowering |
| selection check (`HMMA`, `LDGSTS`, `UTMALDG`, `SYNCS`, ...) | inspect | the verification matrix of the bootstrap document Section 1.1 (proof that the intended instruction was selected) |
| SASS as input to lowering, as an emission target, as inline asm | REFUSED | `ERR_TRANSLATE_GPU_SASS_ASSEMBLER_FORBIDDEN` |
| vvm target `nvidia_sass` (AOT SASS emission) | REFUSED in this version | vvm 35 gap UC-08 stays open; cubin only through `ptxas` (F2) |

### 33.3.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `cuobjdump` (26), `nvdisasm` (27) |
| probe | `["cuobjdump", "--version"]`, `["nvdisasm", "--version"]` |
| dev host | absent: `$lang_block ($lang <- "sass", $kind <- "inspect")` reports `ERR_TRANSLATE_FRONTEND_MISSING` |

### 33.3.3 to 33.3.6

| Part | Rule |
| :--- | :--- |
| 33.3.3 lowering | none: the block yields a `$struct` report (`SassReport`: arch, per-function counters, text hash); no VBF function is created |
| 33.3.4 runtime imports | none (build-time tool run only) |
| 33.3.5 marshaling | the report is a `$struct` of integers and strings (class C) |
| 33.3.6 reverse emitter | no emitter: `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN` for `sass` |

### 33.3.7 Security notes

PGX-1 (tool output parsed with a fixed grammar, bounded 4 MiB); PGX-7 (tools run sandboxed, read-only view); a cubin is data, never executed by the engine; **no reverse-engineered assembler or patcher is invoked** (forbidden by policy, a test checks that no such provider exists in the closed table).

### 33.3.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| any assemble/lower/emit request | `ERR_TRANSLATE_GPU_SASS_ASSEMBLER_FORBIDDEN` | `sass is inspect-only: no vendor assembler exists` |
| inspector missing | `ERR_TRANSLATE_FRONTEND_MISSING` | `cuobjdump/nvdisasm not installed` |
| report text does not match the fixed grammar | `ERR_TRANSLATE_FRONTEND_PROBE_FAILED` | first 256 bytes |

### 33.3.9 Test plan

`sass_inspect_report_fields` (needs the tools, expected), `sass_assemble_refused` (immediate), `sass_provider_table_has_no_assembler` (table check, runnable), `sass_missing_inspector_error` (runnable, the host case).

## 33.4 HIP / ROCm (`$lang: "hip"`, lang_id 22)

HIP is AMD's CUDA-like C++ dialect over ROCm (Section 38.7). Device code compiles to **HSACO** (an ELF code object) for `gfx*` targets. ROCm release streams in the research notes: 7.x with the TheRock build system from 7.14, with `gfx942` (MI300X/MI325X/MI300A) and `gfx950` (MI350/MI355) listed as supported Instinct targets.

### 33.4.1 Base subset

Same constructs as 33.1.1 with HIP spellings, plus: wavefront size is **per target** (64 on GCN/CDNA, 32 or 64 on RDNA); `warpSize` is a constant of the row; LDS (shared) 64 KiB per workgroup (CDNA; larger on `gfx950`, from the row); `__shfl*` without sync masks; `__builtin_amdgcn_*` intrinsics (L3 unless in the `dev_*` set); `hipLaunchKernelGGL` and `<<<>>>`; `hipcub`/`rocprim` libraries are **library code**, not part of the subset (header library, translated like any C++); inline GCN asm (L3). Refused as in CUDA: device launch, exceptions, RTTI, recursion beyond the bound, `new`/`delete`, texture objects.

### 33.4.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `hipcc` (row 29) and `clang` (row 1, `--target=amdgcn-amd-amdhsa -mcpu=gfxNNN`, **real** on the host for device-only, 32.3 items 6 and 7) |
| minimum | hipcc 6.0; clang 17 |
| probes | `["hipcc", "--version"]`; capability `gpu_target_amdgcn` (real true); `hip_gfx_<NNN>` per pin `arch` through `clang -mcpu=gfxNNN --target=amdgcn-amd-amdhsa -S` on the pinned probe file (real for `gfx942`, `gfx700`) |
| device libraries | ROCm device libraries (`ocml`, `ockl`, `oclc_*`: math functions, wave helpers) are a header/bitcode set (`role` 6); without them clang is run with `-nogpulib` and **math library calls are unavailable** (the host case): a block using `sinf` then reports `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING`, never a silent substitute |
| dev host | device-only clang compile **real**; `hipcc`, ROCm runtime, device libraries absent |

### 33.4.3 Lowering to VBF

Same as 33.1.3 with: `hipLaunchKernelGGL(k, grid, block, shmem, stream, args)` and `<<<>>>` become `frt_hip_launch`; the kernel carries `amdgpu_kernel` calling convention which is recorded as the `KERNEL` marker and an `GPUM` row with wave size, `max_flat_workgroup_size`, VGPR/SGPR counts after finalisation (when a code object is produced), LDS bytes; kernel argument segment layout (`kernarg`) from the code object metadata (`.value_kind: global_buffer`, `by_value`, `hidden_*`) is parsed from the real metadata (32.3 item 6 shows `global_buffer`).

### 33.4.4 Runtime-support imports

`frt_hip_module_attach` (ASYNC; HSACO payload by index), `frt_hip_launch` (SYNC-GATE then ASYNC: HSA AQL packet commit, bootstrap document Section 2.4), `frt_hip_stream_*`, `frt_hip_event_*` (ASYNC), `frt_hip_copy_async` (ASYNC), `frt_hip_prefetch`, `frt_hip_advise` (ASYNC, `HINT`), `frt_hip_host_func` (ASYNC), `frt_hip_attr_query` (COMPUTE).

### 33.4.5 Marshaling

As 33.1.5 (kernel arguments by value in the kernarg buffer, alignment per ABI; `hipDeviceptr_t` as extent triple at launch). `bfloat16` is `hip_bfloat16`/`__bf16` bit pattern. FP8 types: **two** type tags `fp8_e4m3` and `fp8_e4m3fnuz` on AMD CDNA3 (bootstrap document Section 4.2); marshaling between them is class X without an explicit conversion function.

### 33.4.6 Reverse emitter notes (Vetra to HIP)

HIP C++ emission is the CUDA emission with renamed intrinsics (a table, `.vemt` row set `hip`): `blockIdx.x * blockDim.x + threadIdx.x` is identical; shuffles take no mask; `__syncthreads` unchanged; `fma` contraction control `-ffp-contract=off` in `reproducible`/`exact`; unsafe float atomics are **off** (`-munsafe-fp-atomics` is never set, so float atomic add on non-coherent memory fails instead of silently losing updates: capability bit decides). F1 emission for AMD (preferred) goes **directly to HSACO machine code** (GCN emitter of the bootstrap document), not through HIP source.

### 33.4.7 Security notes

PGX rules as 33.1.7; `hipModuleLoadData` of a runtime string refused; `hipcc` started from an argument vector with `ROCM_PATH`, `HIP_PATH`, `HIP_PLATFORM` as inert strings; HSACO is checked against the pinned `arch` list before load (`ERR_TRANSLATE_GPU_PAYLOAD_ARCH_MISMATCH`): an HSACO for `gfx90a` does not load on `gfx942`.

### 33.4.8 Diagnostics

| Situation | Code | Message |
| :--- | :--- | :--- |
| no hipcc/clang | `ERR_TRANSLATE_FRONTEND_MISSING` | `hip front end not installed: tried hipcc, clang` |
| `gfx` not in pin | `ERR_TRANSLATE_GPU_PIN_ARCH` | `gfx950 not listed in the pin arch row` |
| device library missing | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` | `rocm device libraries (ocml) not found` |
| code object arch differs from device | `ERR_TRANSLATE_GPU_PAYLOAD_ARCH_MISMATCH` | `hsaco for gfx90a, device is gfx942` |
| wave size assumption violated (`warpSize` literal 32 on a wave64 target) | `ERR_TRANSLATE_GPU_CAPABILITY_BIT` | `kernel requires wave32; target gfx942 is wave64` |

### 33.4.9 Test plan

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `hip_amdgcn_device_only_compile` | kernel with `amdgpu_kernel` for `gfx942`, `-nogpulib` | assembly has `global_load_dword`, `v_add_f32_e32`, `global_store_dword`, `.amdgcn_target "amdgcn-amd-amdhsa--gfx942"` (**real**) |
| `hip_code_object_is_elf` | same, to an object | `ELF 64-bit LSB relocatable, AMD GPU architecture version 1` (**real**) |
| `hip_math_without_device_library` | `sinf` in a block, no ocml | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` (expected) |
| `hip_arch_mismatch_payload` | load `gfx90a` payload on `gfx942` | `ERR_TRANSLATE_GPU_PAYLOAD_ARCH_MISMATCH` (expected) |
| `hip_wave_size_constant` | `warpSize` on `gfx942` | constant 64 in VBF (expected) |

## 33.5 AMD GCN, CDNA and RDNA assembly (`$lang: "amdgcn"`, lang_id 23)

Textual machine assembly for AMD GPUs, assembled by LLVM's assembler into an ELF code object (`gfx700`, `gfx900`, `gfx90a`, `gfx942`, `gfx950`, `gfx1030`, `gfx11xx`, `gfx12xx` as accepted by the pinned clang). It is the **text form of the F1 AMD target** (the bootstrap document emits machine code directly; this language lets a unit read and write the assembly form, and lets tests read what the GCN emitter wrote).

| Part | Rule |
| :--- | :--- |
| 33.5.1 base subset | scalar (`s_*`) and vector (`v_*`) ALU, memory (`global_*`, `buffer_*`, `ds_*` LDS, `flat_*`), control (`s_cbranch_*`, `s_branch`, `s_endpgm`, `s_waitcnt`), `s_barrier`, matrix `v_mfma_*` (CDNA) and `v_wmma_*` (RDNA3) as **L3 payload**; assembler directives for the `.amdhsa_*` kernel descriptor and metadata; L1 lowering covers the integer/float ALU, memory and branch subset; wave size is explicit (`.amdhsa_wavefront_size32`) |
| 33.5.2 front end | `clang` (row 1, `-x assembler --target=amdgcn-amd-amdhsa -mcpu=gfxNNN -c`): **real** on the host, text to ELF object (32.3 item 7); no ROCm needed; the reader of the engine parses the text for L1 lowering |
| 33.5.3 lowering | SGPR/VGPR to SSA per lane-uniformity (an SGPR value is wave-uniform: recorded as a `uniform` fact; `exec` mask handling is **not** lowered at L1: divergent control flow written with explicit `exec` manipulation is L3); `s_waitcnt` is dropped at L1 (the memory ordering is carried by VBF memory flags) and regenerated by the emitter |
| 33.5.4 runtime imports | the `frt_hip_*` loader imports (the same HSA runtime) |
| 33.5.5 marshaling | kernarg segment per the `.amdhsa_*` descriptor and metadata (`.value_kind`, offsets, sizes) |
| 33.5.6 reverse emitter | the GCN emitter (F1) is the primary producer; text form for tests/readable output; the `.amdhsa_next_free_vgpr/sgpr`, `.amdhsa_group_segment_fixed_size`, `.amdhsa_user_sgpr_*` directives are emitted from `GPUM` |
| 33.5.7 security | the assembler is spawned from a vector; `.incbin`/`.include` refused (file reads outside the unit tree, PGX-7); instruction encodings checked against the target's ISA table; no raw `.byte`/`.long` instruction words outside `$unsafe` (L3) |
| 33.5.8 diagnostics | `ERR_TRANSLATE_GPU_ARCH_UNSUPPORTED` (`-mcpu` unknown), `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (instruction not in the target ISA: `v_mfma` on `gfx1030`), `ERR_TRN_BLOCK_TYPE_ERROR` (assembler error with span), `ERR_TRANSLATE_GPU_MODULE_VERIFY` (descriptor/metadata inconsistent) |
| 33.5.9 tests | `amdgcn_assemble_roundtrip` (the emitted `.s` of 32.3 item 6 assembles to ELF: **real**); `amdgcn_wrong_mcpu_instruction` (`v_mfma_f32_32x32x8f16` for `gfx1030` -> capability error; expected); `amdgcn_emit_equals_clang_semantics` (emitter output for vector add and clang's output give equal results on the VBF oracle: expected, needs a device for execution) |

## 33.6 OpenCL C (`$lang: "opencl_c"`, lang_id 24)

OpenCL C is the kernel language of OpenCL. Language versions 1.2, 2.0 and 3.0 (3.0 makes most 2.x features optional); the platform specification reached **3.1 in May 2026** (SPIR-V kernel ingestion required, subgroups and integer dot products core: research note, Section 38.7). The engine uses the **offline** path only: OpenCL C is compiled to SPIR-V at build time and loaded with `clCreateProgramWithIL`; online `clBuildProgram(source)` is a runtime string compile and is refused (32.4).

### 33.6.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `__kernel` functions, ordinary functions, `static` | L1 | kernel returns `void`; no recursion, no function pointers, no variadics (language rules), |
| address spaces `__global`, `__local`, `__constant`, `__private`, `__generic` (2.0+) | L1 | spaces of 33.0; `__generic` pointers allowed only where the target has the capability; a cast between spaces is explicit |
| work-item built-ins `get_global_id/local_id/group_id/global_size/local_size/num_groups`, `get_work_dim` | L1 | `dev_thread_idx` etc.; 64-bit `size_t` |
| `barrier(CLK_LOCAL_MEM_FENCE \| CLK_GLOBAL_MEM_FENCE)`, `work_group_barrier`, `mem_fence`, `atomic_work_item_fence` with scope | L1 | `dev_barrier`, `dev_fence` |
| atomics (C11 style `atomic_*` 2.0+, legacy `atom_*`/`atomic_add` 1.x) | L1 | scope `work_group`, `device`, `all_svm_devices`; 64-bit by extension capability |
| work-group and sub-group functions (`work_group_reduce_*`, `sub_group_*` incl. shuffles, ballot) | L2 | capability bits (subgroup functions core in 3.1) |
| vector types `float4` ..., `half`, built-in math (`native_*`, `half_*` variants) | L1 | `native_*` and `half_*` are **approximate**: refused in `exact`/`reproducible` |
| images, samplers, pipes, device-side `enqueue_kernel`, blocks | REFUSED | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` (device enqueue bypasses the scheduler) |
| `printf` in a kernel | `$dev` only | |
| inline SPIR-V / assembly | not part of the language | use `spirv` (33.8) |

### 33.6.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `clang` (row 1: `-x cl -cl-std=CL3.0`, `--target=spirv64`: **real**, 32.3 item 8); `llvm_spirv` (row 47) as the optional translator path from `--target=spir64` bitcode |
| minimum | clang 17; OpenCL C 1.2 as the floor of the dialect words |
| probes | `gpu_target_spirv64` (real true); `-cl-std=CL2.0` and `CL3.0` accepted (**real**, both write version word `0x00010400`) |
| validation | every module goes through `spirv_val` (row 36) before sealing (absent on the dev host: `ERR_TRANSLATE_FRONTEND_MISSING` for the validate step; the compile itself ran) |
| dev host | compile to SPIR-V **real** (1048-byte module, kernel flavour, SPIR-V 1.4); no ICD loader (`libOpenCL`), no device |

### 33.6.3 Lowering to VBF

OpenCL C is a C-like language (family of 23.2.1): types and control flow as 26.1.3; address spaces to `fdevptr`; `__kernel` to the kernel marker and a `GPUM` row (reqd work-group size attribute `reqd_work_group_size`, `vec_type_hint`); built-ins to `dev_*`; `float`/`half`/`double` (`double` only with the capability); `size_t` is 64-bit on `spirv64`. Host API calls (`clEnqueueNDRangeKernel`, `clCreateBuffer`, `clSetKernelArg`) are `frt_opencl_*` imports (33.6.4): `clSetKernelArg` by index becomes the `LAUNCH` argument list.

### 33.6.4 Runtime-support imports

`frt_opencl_program_attach` (ASYNC; SPIR-V or native-binary payload by index: `clCreateProgramWithIL`/`WithBinary`), `frt_opencl_launch` (SYNC-GATE then ASYNC), `frt_opencl_queue_*`, `frt_opencl_event_*` (ASYNC), `frt_opencl_copy_async` (ASYNC), `frt_opencl_svm_prefetch` (ASYNC; `clEnqueueSVMMigrateMem`, `HINT`), `frt_opencl_attr_query` (COMPUTE).

### 33.6.5 Marshaling

`cl_int`/`cl_uint`/`cl_long`/`cl_float`/`cl_double`: Z; `cl_mem` buffer or SVM pointer: an extent at the launch layer (SVM coarse-grain buffers or fine-grain system SVM only on rows with the capability; plain `cl_mem` buffers when no SVM); `cl_*` vector types: `vec` with the OpenCL alignment (a 3-vector occupies 4 elements: layout rule recorded in `FTYP`); structs by value only if `__attribute__((packed))`-free and layout from clang; `cl_sampler`/images: X.

### 33.6.6 Reverse emitter notes (Vetra to OpenCL C)

Emit `__kernel void name(__global T* a, ...)` with `get_global_id(0)`; structured control flow via the relooper (OpenCL C has no `goto` guarantee across all compilers: structured output is the default profile); `fma()` explicit; `-cl-mad-enable`, `-cl-fast-relaxed-math`, `-cl-unsafe-math-optimizations` are **never** passed (they change results); `-cl-fp32-correctly-rounded-divide-sqrt` is passed in `reproducible`/`exact` when the device reports the capability; `-cl-denorms-are-zero` never. F1 emission for Intel is SPIR-V directly (33.8), so OpenCL C text emission is a **readable/export** target, not required for execution.

### 33.6.7 Security notes

PGX-1: no `clBuildProgram`/`clCompileProgram` with runtime source, no `clCreateProgramWithSource`; PGX-3: ICD loader opened by the device layer by static name, `OCL_ICD_VENDORS`, `OPENCL_VENDOR_PATH` and `OCL_ICD_FILENAMES` environment names are inert strings; PGX-8: kernel text and `#include` depth bounded; the SPIR-V module is validated and hash-sealed; device memory has no bounds checks: `bounds` inserted at L1.

### 33.6.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (clang), `ERR_TRANSLATE_GPU_ISA_VERSION_UNSUPPORTED` (SPIR-V version above the device's or the pin's `spirv_max`), `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` (images, pipes, device enqueue), `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (fp64, int64 atomics, subgroups, SVM fine-grain absent), `ERR_TRANSLATE_GPU_MODULE_VERIFY` (`spirv-val` failure), `ERR_TRANSLATE_GPU_RUNTIME_COMPILE_REFUSED`.

### 33.6.9 Test plan

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `opencl_c_compiles_to_spirv` | the sample `vadd` kernel with `clang --target=spirv64 -x cl` | module starts `0x07230203`, version word `0x00010400`, imports `OpenCL.std` (**real**) |
| `opencl_c_standard_flags_accepted` | `-cl-std=CL2.0` and `CL3.0` | both succeed (**real**) |
| `opencl_c_validate_step_absent` | `spirv_val` absent | `ERR_TRANSLATE_FRONTEND_MISSING` naming `spirv_val` (condition real) |
| `opencl_c_online_build_refused` | block that calls `clBuildProgram` with computed text | `ERR_TRANSLATE_GPU_RUNTIME_COMPILE_REFUSED` |
| `opencl_c_native_math_refused_exact` | `native_sin` under `exact` | `ERR_TRANSLATE_GPU_NUMERICS_MODE` |
| `opencl_c_roundtrip_via_vbf` | lower the SPIR-V kernel of the host run to VBF and run on the interpreter for 4 elements | element-wise sum (expected) |

## 33.7 SYCL (`$lang: "sycl"`, lang_id 25)

SYCL 2020 (Revision 10 published April 2025: research note) is single-source C++17 for heterogeneous devices. **Role: source only.** SYCL is not an emission target: its output is C++ plus a runtime object model (queues, buffers, accessors) that would hide memory management from `$vmem`.

### 33.7.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `sycl::queue`, `submit`, `handler::parallel_for` with `range`/`nd_range`, `single_task` | host block | each kernel lambda becomes a kernel (L1); the queue is a handle (`H`), its in-order property maps to one scheduler lane |
| **USM** (`malloc_device`, `malloc_host`, `malloc_shared`) | host block | `device` -> `$tier1_vram` extent, `host` -> pinned `$tier2_dram`, `shared` -> managed row only (Part 36) |
| buffers and accessors, `host_accessor` | **REFUSED as owner of memory** | the buffer runtime allocates, migrates and frees on its own: conflicts with `$vmem` ownership; a unit may use them only as a **view over an existing extent** (class V, no allocation); otherwise `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` |
| device code: C++ subset of 26.2 without exceptions, RTTI, virtuals, recursion, function pointers, dynamic allocation, `thread_local` | L1 | the SYCL device-code restrictions of the specification are a subset of this list |
| `sycl::nd_item`, `group_barrier`, `sub_group` operations, group algorithms (`reduce_over_group`, `joint_*`), `atomic_ref` with scope and order | L1/L2 | `dev_*` |
| `sycl::vec`, `half`, `marray`, `bfloat16` extension, joint matrix extension | L1/L2/L3 | matrix extension L3 |
| specialization constants, kernel bundles, online-compile (`kernel_bundle` from source) | specialisation constants L2 (folded at build time); source bundles REFUSED | PGX-1 |
| images, `sycl::stream`, host tasks, interop with CUDA/HIP/Level Zero handles | REFUSED / `$dev` | |

### 33.7.2 Front end

Providers: `icpx` (row 31, `-fsycl -fsycl-device-only` or full); `clang` (row 1) when the pinned build includes SYCL support (a capability bit `clang_sycl`; the dev host's clang 21.1.8 prints its version but **no SYCL compile was run**: the bit is unknown and treated as false until a pinned probe file compiles). Device targets by `-fsycl-targets`: `spir64` (JIT through the Level Zero/OpenCL driver), `nvptx64-nvidia-cuda`, `amdgcn-amd-amdhsa`, AOT `intel_gpu_*` through `ocloc` (row 48). Minimum `icpx` 2024.0. Dev host: absent (`ERR_TRANSLATE_FRONTEND_MISSING`).

### 33.7.3 Lowering to VBF

The front end produces **device IR** per kernel plus host code; the engine lowers the kernel lambda body like OpenCL C/CUDA device code (C++ instances: `INST` rows); lambda captures become kernel arguments (marshaled by 33.7.5); the host `submit`/`parallel_for` becomes `frt_sycl_launch` (builds the `LAUNCH` packet). The device module the provider produced (SPIR-V for `spir64`, PTX or HSACO for the other targets) is kept as `FPAY` when the kernel stays L3, or discarded when the kernel lowered at L1 (then F1 re-emits for every target).

### 33.7.4 Runtime-support imports

`frt_sycl_queue_create` (ASYNC), `frt_sycl_launch` (SYNC-GATE then ASYNC), `frt_sycl_usm_alloc`/`frt_sycl_usm_free` (ASYNC, extents), `frt_sycl_event_wait_then` (ASYNC, completion becomes `$intr`; `event::wait()` blocking is refused), `frt_sycl_prefetch`, `frt_sycl_mem_advise` (ASYNC, `HINT`), `frt_sycl_attr_query` (COMPUTE).

### 33.7.5 Marshaling

Lambda captures: trivially copyable values Z (size limit of the row's `param_bytes`); USM pointers V (extent triple at launch); accessors X unless `view` form; `sycl::range`/`id` as `struct{u64...}`; `sycl::half` as 16-bit pattern; non-trivially-copyable captures X.

### 33.7.6 Reverse emitter notes

None: `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN` for `sycl` (documented: use `cuda`, `hip`, `opencl_c` or `spirv` targets; a SYCL program is re-expressed through F1, not emitted back).

### 33.7.7 Security notes

PGX-1 (no online `kernel_bundle`/source compile), PGX-3 (SYCL runtime loads backend plugins `libpi_*`/`libur_*` by name: the device layer only loads the closed provider rows; `ONEAPI_DEVICE_SELECTOR`, `SYCL_*` environment is inert), PGX-6, PGX-8; the SYCL runtime library is **not** linked into units (the engine's device layer plays that role).

### 33.7.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (icpx/clang), `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` (buffer ownership, `sycl::stream`), `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` (virtuals, recursion, exceptions in kernels), `ERR_TRANSLATE_GPU_ARCH_UNSUPPORTED` (`-fsycl-targets` value outside the pin), `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN`.

### 33.7.9 Test plan

All expected by reasoning (no provider on the host): `sycl_usm_vector_add_lowers` (kernel lambda lowers at L1, one kernel, USM pointers become extents), `sycl_buffer_owner_refused`, `sycl_presence_missing_error` (**real**: the error form on this host), `sycl_no_emission_target`, `sycl_blocking_wait_refused`.

## 33.8 SPIR-V (`$lang: "spirv"`, lang_id 26) for Level Zero, Xe and Vulkan

SPIR-V is Khronos' binary IR for compute and graphics. The engine treats it as **two flavours** selected by `$dialect`: `kernel` (capability `Kernel`, Physical addressing, OpenCL memory model, execution model `Kernel`; consumed by OpenCL and Intel Level Zero) and `shader` (capability `Shader`, Logical or PhysicalStorageBuffer addressing, Vulkan memory model, execution model `GLCompute`; consumed by Vulkan). The research notes list SPIR-V 1.6 revision 7 (March 2026) as the latest specification update; Level Zero consumes SPIR-V through `zeModuleCreate` with format IL (JIT by the vendor graphics compiler) or a native binary (AOT with `ocloc`). **Real** (32.3 item 8): the host's clang writes a **kernel-flavour SPIR-V 1.4** module.

### 33.8.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| module header (magic, version `1.0..1.6`, generator, bound), capabilities, extensions (`OpExtension`), extended instruction sets (`OpExtInstImport "OpenCL.std"`, `GLSL.std.450`), `OpMemoryModel`, `OpEntryPoint`, `OpExecutionMode` | L0/L1 | version, capability and extension lists are recorded in `GPUM` and checked against the pin's `spirv_max` and the device capability set |
| types, constants, `OpVariable` per storage class (`CrossWorkgroup`, `Workgroup`, `Function`, `UniformConstant`, `StorageBuffer`, `Uniform`, `PushConstant`, `PhysicalStorageBuffer`, `Generic`) | L1 | storage class = address space of 33.0 |
| arithmetic, bit, conversion, composite, comparison, `OpSelect`, `OpPhi`, `OpBranch*`, `OpSwitch`, `OpLoopMerge`, `OpSelectionMerge`, `OpReturn`, `OpKill` (graphics only: refused) | L1 | structured control flow is **mandatory** in the shader flavour (merge instructions): the reader checks it; the kernel flavour allows unstructured CFG |
| `OpLoad`/`OpStore` with memory access operands (`Volatile`, `Aligned`, `Nontemporal`, `MakePointerAvailable`, `MakePointerVisible`), `OpAtomic*` with scope and semantics, `OpMemoryBarrier`, `OpControlBarrier` | L1 | semantics bits (Acquire/Release/AcquireRelease/SequentiallyConsistent plus storage class bits) into `dev_fence`/`dev_barrier`; **no scope operand is dropped** |
| built-in variables (`GlobalInvocationId`, `LocalInvocationId`, `WorkgroupId`, `NumWorkgroups`, `WorkgroupSize`, `SubgroupSize`, `SubgroupLocalInvocationId`) | L1 | `dev_*` |
| group and subgroup instructions (`OpGroupNonUniform*`, `OpGroup*` kernel flavour) | L1/L2 | capability bits (`GroupNonUniform*`) |
| cooperative matrix (`SPV_KHR_cooperative_matrix`), Intel subgroup matrix extensions, ray tracing, mesh/task shading, image and sampler operations | L3/REFUSED | cooperative matrix L3 payload; graphics operations REFUSED (`ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED`) |
| `OpSource`, `OpName`, `OpLine`, `NonSemantic.Shader.DebugInfo` | debug | names are **not** kept in VBF (names live in DCVBF, `RFNM`) |

### 33.8.2 Front end

| Item | Value |
| :--- | :--- |
| providers | the engine's own SPIR-V **word reader/writer** (binary and the assembler text form, Section 34.2); `spirv_as` (35) / `spirv_dis` (37) for text round trips, **`spirv_val` (36) mandatory validator** before sealing; `spirv_opt` (38) off by default |
| minimum | SPIRV-Tools 2022.1; SPIR-V 1.0 readable up to the pin's `spirv_max` |
| probe | `["spirv-val", "--version"]`; capability check of the module (`OpCapability` list) against the **device** at load time (vvm capability descriptor, `E9902`) |
| validation rule | a module that fails `spirv_val` is never sealed (`ERR_TRANSLATE_GPU_MODULE_VERIFY`); on a host without `spirv_val` the build of a SPIR-V payload reports `ERR_TRANSLATE_FRONTEND_MISSING` (the writer alone is not trusted to certify its own output) |
| dev host | the engine's reader and writer runnable; clang's module of 32.3 item 8 is a **real input** for the reader; `spirv-tools` absent |

### 33.8.3 Lowering to VBF

SPIR-V is SSA: `OpPhi` -> block parameters; `OpLoopMerge`/`OpSelectionMerge` are structure hints (dropped after verification; the emitter regenerates them from the relooper); types map directly; `OpExtInst` of `OpenCL.std` (`fma`, `sqrt`, `native_*`, ...) and `GLSL.std.450` map to the VBF float operation set when exactly specified and to **approximate-marked** operations otherwise (refused in `exact`/`reproducible`); entry point + execution modes (`LocalSize`, `LocalSizeHint`, `SubgroupSize`) -> `GPUM` row; descriptor-set/binding decorations (shader flavour) -> `GPUM` binding table; `OpDecorate` `Alignment`, `NoAliasINTEL`, `Restrict` -> noalias assertions.

### 33.8.4 Runtime-support imports

Level Zero: `frt_spirv_ze_module_attach` (ASYNC; `zeModuleCreate`, IL or native by payload index), `frt_spirv_ze_launch` (SYNC-GATE then ASYNC; `zeCommandListAppendLaunchKernel` on an immediate list), `frt_spirv_ze_event_*` (ASYNC), `frt_spirv_ze_copy_async` (ASYNC), `frt_spirv_ze_prefetch`, `frt_spirv_ze_advise` (ASYNC, `HINT`). Vulkan (shader flavour): `frt_spirv_vk_module_attach` (ASYNC; shader module + compute pipeline from the **payload** with a fixed pipeline description), `frt_spirv_vk_dispatch` (SYNC-GATE then ASYNC; `vkCmdDispatch` in a pre-recorded or per-launch command buffer, timeline semaphore signalled), `frt_spirv_vk_barrier` (ASYNC, pipeline barrier built from the `FENCE` packet), `frt_spirv_vk_copy_async` (ASYNC). `frt_spirv_attr_query` (COMPUTE).

### 33.8.5 Marshaling

Kernel flavour: arguments by value (`OpFunctionParameter`) or pointers in `CrossWorkgroup`/`Workgroup`; layout from the Kernel ABI (OpenCL ABI, `Alignment`); Level Zero passes arguments by `zeKernelSetArgumentValue`, which the engine fills from the launch packet. Shader flavour: **push constants** (small, by value, limit from the row) and **storage buffers** bound by descriptor (extent -> buffer binding) or by physical storage buffer address when the capability bit `buffer_device_address` is set; std430/std140 layout rules for struct members (class Z only when the Vetra `@repr(C)` layout equals std430; otherwise class C with an emitted pack function).

### 33.8.6 Reverse emitter notes (Vetra to SPIR-V; F1 target for Intel and Vulkan)

- Words are written by the engine's writer in canonical order (capabilities, extensions, ext-inst imports, memory model, entry points, execution modes, debug, annotations, types/constants/globals, functions); IDs are assigned deterministically in first-use order, so the module bytes are reproducible.
- Control flow: kernel flavour keeps the CFG (no relooper, `OpBranchConditional`); **shader flavour requires structured control flow**: the relooper of VBF 34 Section 4 runs and emits merge blocks (irreducible regions: dispatch loop form).
- `i64`/`f64`/`i16`/`f16` need the corresponding `OpCapability` (`Int64`, `Float64`, `Int16`, `Float16`); the emitter adds capabilities from the instructions used and the module is refused if the device lacks one (`E9902`).
- Atomics: float atomics need `AtomicFloat32AddEXT` and friends: capability bit.
- Optional second path to Vetra-visible results: the module is validated with `spirv_val` and may be disassembled (`spirv_dis`) for the readable profile.

### 33.8.7 Security notes

PGX-5/PGX-7: `spirv_val` and the reader are the **gate**: a module that fails validation or exceeds limits (module size 64 MiB, id bound `2^22`, instruction count) is rejected before the driver sees it (driver compilers have a history of crashes on malformed input: the driver is not a validator); `OpExtension` names outside the closed per-device allow-list are refused; `OpExtInstImport` of an unknown set refused; the engine never passes a SPIR-V module composed at run time from user data (PGX-1: modules arrive only as sealed payloads).

### 33.8.8 Diagnostics

`ERR_TRANSLATE_GPU_MODULE_VERIFY` (validator message), `ERR_TRANSLATE_GPU_ISA_VERSION_UNSUPPORTED` (SPIR-V version above pin or device), `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (`Int64`, `Float64`, `GroupNonUniformShuffle`, cooperative matrix), `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` (graphics instructions), `ERR_TRANSLATE_GPU_MEMORY_MODEL` (Vulkan memory model capability missing for an acquire/release request), `ERR_TRANSLATE_FRONTEND_MISSING` (`spirv_val`).

### 33.8.9 Test plan

| Test id | What it checks | Expected |
| :--- | :--- | :--- |
| `spirv_reader_header_of_clang_module` | read the 1048-byte module of 32.3 item 8 | magic `0x07230203`, version 1.4, generator `0x002b0015`, bound `0x40`, ext-inst import `OpenCL.std` (**real input**) |
| `spirv_writer_roundtrip_bytes` | read then write the same module | identical bytes (canonical order is the reference only if clang's order is canonical; otherwise equal semantic hash) |
| `spirv_kernel_vs_shader_flavour_flags` | module with `Kernel` vs `Shader` capability | flavour recognised; mixing refused |
| `spirv_validator_absent_error` | seal a module with no `spirv_val` | `ERR_TRANSLATE_FRONTEND_MISSING` (condition real) |
| `spirv_shader_needs_structured_flow` | emit a Vetra function with irreducible flow, shader flavour | dispatch-loop form, structured (expected) |
| `spirv_capability_gate` | module needing `Int64` on a device without it | `E9902` at load; `ERR_TRANSLATE_GPU_CAPABILITY_BIT` at build when the row is known |
| `spirv_deterministic_ids` | two builds of one kernel | equal hashes |

## 33.9 Vulkan GLSL compute (`$lang: "glsl_compute"`, lang_id 27)

GLSL compute shaders for Vulkan (`#version 450` or newer with the Vulkan environment: **Vulkan 1.4** is the current API version in the research notes), compiled to SPIR-V shader flavour by glslang. Compute only: graphics stages are outside the base.

### 33.9.1 Base subset

`#version 450`/`460` with `layout(local_size_x=..., local_size_y=..., local_size_z=...) in;` and specialisation constants (`layout(constant_id=N)`); `layout(std430, binding=B, set=S) buffer` storage blocks, `uniform` blocks, `shared` variables, `push_constant` blocks; built-ins `gl_GlobalInvocationID`, `gl_LocalInvocationID`, `gl_WorkGroupID`, `gl_NumWorkGroups`, `gl_WorkGroupSize`, `gl_LocalInvocationIndex`; `barrier()`, `memoryBarrier()`, `memoryBarrierBuffer()`, `memoryBarrierShared()`, `groupMemoryBarrier()`; atomics (`atomicAdd` ... on `uint`/`int`, `atomicCompSwap`, 64-bit and float by extension capability); subgroup operations by `GL_KHR_shader_subgroup_basic/vote/ballot/arithmetic/shuffle` (L1/L2 with capability); explicit-width types (`GL_EXT_shader_explicit_arithmetic_types`), buffer references (`GL_EXT_buffer_reference`, physical addresses); Vulkan memory model (`GL_KHR_memory_scope_semantics`). Refused: all graphics stages, images/samplers (except none), `discard`, `gl_*` graphics built-ins, runtime `#include` of paths from user data.

### 33.9.2 Front end

Provider: `glslang` (row 34, `-V --target-env vulkan1.3 -S comp`); validator `spirv_val` (36) mandatory; the alternative `naga` (39, GLSL front end) only if the pin lists it. Minimum glslang 11.0. Dev host: absent. Capability probe: pinned probe file `probe.comp` compiled to SPIR-V and validated.

### 33.9.3 Lowering to VBF

Lowered through the SPIR-V module that glslang writes (F3 on SPIR-V, 33.8.3) with GLSL-specific facts recorded: std430 layouts (FTYP `fstruct` with `layout_src` 0 foreign layout), `shared` size (`GPUM`), `local_size` as the launch requirement (workgroup size is **fixed by the shader**, the `LAUNCH` block dimension must equal it or the kernel uses specialisation constants: mismatch `ERR_TRANSLATE_GPU_LAUNCH_CONFIG`).

### 33.9.4 to 33.9.6

| Part | Rule |
| :--- | :--- |
| 33.9.4 runtime imports | the Vulkan imports of 33.8.4 (`frt_spirv_vk_*`) |
| 33.9.5 marshaling | as 33.8.5 shader flavour (std430 buffers, push constants, specialisation constants as launch-time scalars folded into the pipeline key) |
| 33.9.6 reverse emitter | GLSL text is an **export profile** from the SPIR-V shader flavour emitter (readable output through the `emit` table `glsl_compute`); execution always uses SPIR-V (F1), because GLSL has no driver-side consumer in Vulkan |

### 33.9.7 Security notes

PGX-1 (no run-time `vkCreateShaderModule` from GLSL text; modules from payloads only), robust buffer access: Vulkan optionally guarantees bounds-checked buffer access (`robustBufferAccess`/`robustness2`): the engine **requests** it when the device offers it and still emits `bounds` at L1 (defense in depth); `VK_LAYER_*` and `VK_ICD_FILENAMES` environment names are inert strings; Mesa software ICDs are drivers like any other (they run untrusted-but-sealed modules, never a way to run text).

### 33.9.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (glslang, spirv_val), `ERR_TRN_BLOCK_TYPE_ERROR` (glslang message), `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` (graphics stage), `ERR_TRANSLATE_GPU_LAUNCH_CONFIG` (local size mismatch), `ERR_TRANSLATE_GPU_RESOURCE_LIMIT` (shared > `maxComputeSharedMemorySize`, invocations > `maxComputeWorkGroupInvocations`), `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (subgroup op, 64-bit atomic).

### 33.9.9 Test plan

`glsl_compute_presence_missing_error` (real condition), `glsl_compute_vector_add_to_spirv_shader_flavour` (expected: capability `Shader`, execution model `GLCompute`, `LocalSize` from the layout), `glsl_compute_local_size_mismatch` (expected), `glsl_compute_graphics_stage_refused` (immediate), `glsl_compute_runtime_text_refused` (immediate).

## 33.10 WGSL (`$lang: "wgsl"`, lang_id 28)

WGSL is the WebGPU shading language (W3C GPU for the Web working group; **Candidate Recommendation Draft** published 14 July 2025 and republished several times in 2025: research note). Implementations: Tint (Dawn, Chromium) and Naga (wgpu, Firefox, Deno). Compute stage only.

### 33.10.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `@compute @workgroup_size(x, y, z) fn main(@builtin(global_invocation_id) gid: vec3<u32>, ...)` | L1 | built-ins `global_invocation_id`, `local_invocation_id`, `workgroup_id`, `num_workgroups`, `local_invocation_index`; `subgroup_*` built-ins only with `enable subgroups;` |
| `var<storage, read>`, `var<storage, read_write>`, `var<uniform>`, `var<workgroup>`, `var<private>`, `var<function>`, `override` constants | L1 | address spaces of 33.0; `override` folded at pipeline creation = build time constant |
| scalar types `bool`, `i32`, `u32`, `f32`, `f16` (with `enable f16;`); `vecN`, `matCxR`, arrays (runtime-sized only as the last storage member), structs | L1 | **no 64-bit integers or floats** in the base language: Vetra `int64`/`float64` need shims (class C emulation) or are refused (class X) |
| `atomic<i32>`, `atomic<u32>`: `atomicAdd/Sub/Max/Min/And/Or/Xor/Exchange/CompareExchangeWeak/Load/Store` | L1 | **relaxed memory order only**: acquire/release requests are `ERR_TRANSLATE_GPU_MEMORY_MODEL`; no float atomics, no 64-bit atomics |
| `workgroupBarrier()`, `storageBarrier()`, `textureBarrier()` (refused) | L1 | `dev_barrier` block scope; **no device-scope or system-scope fence exists**: a kernel needing a global fence must split into two dispatches (Part 37) |
| control flow `if`, `loop`, `for`, `while`, `switch`, `break`, `continue`, `return`, `discard` (fragment: refused) | L1 | structured only; no `goto`; **loops must be able to terminate in practice**: uniformity analysis rules for barriers (barriers only in uniform control flow, enforced by the implementation) |
| functions, no recursion, no pointers except restricted `ptr<>` parameters | L1 | |
| built-in math (`fma`, `sqrt`, `pow`, ...), `dot`, `pack/unpack`, subgroup and quad ops (extension) | L1/L2 | WGSL gives **accuracy bounds, not exact rounding** for most float functions: float kernels are `fast` mode only (37.5) |
| textures, samplers, fragment/vertex stages, `@builtin(position)` | REFUSED | `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` |

### 33.10.2 Front end

Providers: `naga` (row 39: WGSL front end, validation, back ends SPIR-V, MSL, HLSL, GLSL) and `tint` (row 40); the pin selects one (they are two providers of one language: no automatic switch). WebGPU default limits from the specification are used when the device reports none: `maxComputeWorkgroupSizeX/Y` 256, `maxComputeWorkgroupSizeZ` 64, `maxComputeInvocationsPerWorkgroup` 256, `maxComputeWorkgroupStorageSize` 16384 bytes, `maxStorageBufferBindingSize` 128 MiB (the engine reads the **actual** device limits from the capability descriptor; the defaults are only the portable floor, as listed in the specification). Dev host: absent (`ERR_TRANSLATE_FRONTEND_MISSING`).

### 33.10.3 Lowering to VBF

Own WGSL reader (table-driven, the language is small and has no preprocessor) producing VBF at L1 after validation by the provider; `override` values are build-time constants (folded; unresolved override at pipeline creation is a launch-time scalar constant in the pipeline key); address-space and binding facts into `GPUM`; workgroup size fixed by the attribute (as 33.9.3). Robustness: WGSL implementations **guarantee** that out-of-bounds buffer accesses are clamped or return zero (robust access): the VBF lowering still inserts `bounds` and the emitted WGSL also keeps explicit index checks in `strict` profile because robust behaviour hides the error (a wrong result instead of a trap).

### 33.10.4 to 33.10.6

| Part | Rule |
| :--- | :--- |
| 33.10.4 runtime imports | `frt_wgsl_module_attach` (ASYNC; shader module + compute pipeline from a payload), `frt_wgsl_dispatch` (SYNC-GATE then ASYNC; `dispatchWorkgroups` in a command encoder, queue submit), `frt_wgsl_buffer_map` (ASYNC; `mapAsync`: completion is an `$intr`, `mapSync` does not exist in WebGPU), `frt_wgsl_copy_async` (ASYNC), `frt_wgsl_attr_query` (COMPUTE) |
| 33.10.5 marshaling | storage buffers hold arrays/structs with WGSL layout rules (`@align`, `@size`: std430-like; vec3 alignment 16): class Z only when layouts agree, else C with emitted pack; uniform values and `override`s as launch-time scalars; `i32`/`u32`/`f32`/`f16` Z; `int64`, `float64` C (emulated as `vec2<u32>` pairs) or X |
| 33.10.6 reverse emitter | **F1 target** for the Web and for wgpu/Dawn natively: Vetra kernel -> WGSL text (relooper, structured output; emulated 64-bit integer arithmetic through `u32` pair shims with carry; `fma` explicit); the text is then compiled by the **implementation at pipeline creation**, which is run-time compile of text: the engine allows this **only** because WebGPU has no binary shader format: the WGSL payload is sealed (hash-checked) and compiled by the WebGPU implementation, a trusted vendor-like component (the one explicit exception to 32.4, recorded as policy `$webgpu_text_module: allowed` in the target row) |

### 33.10.7 Security notes

The browser-side threat model is not the engine's: WebGPU assumes untrusted shader text and sandboxes it; the engine nevertheless seals the text and rejects modifications; `enable` extensions used (`f16`, `subgroups`, `dual_source_blending`...) are checked against an allow-list (`f16`, `subgroups`); no `requires` of unknown features.

### 33.10.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (naga/tint), `ERR_TRANSLATE_GPU_MEMORY_MODEL` (acquire/release, device scope), `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` (texture, fragment), `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (f16/subgroups not offered), `ERR_TRANSLATE_GPU_RESOURCE_LIMIT` (workgroup storage 16 KiB floor exceeded vs the device limit), `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` (64-bit without shim).

### 33.10.9 Test plan

`wgsl_presence_missing_error` (real condition), `wgsl_atomic_acquire_refused` (immediate), `wgsl_int64_shim_add` (expected: emulated `u64` addition of `0xFFFFFFFF + 1` gives `0x100000000` through the pair shim: arithmetic checked by an independent oracle), `wgsl_barrier_device_scope_refused` (immediate), `wgsl_vector_add_text_emitted` (expected structure: `@compute @workgroup_size(64)`, `var<storage, read_write>`, `global_invocation_id`), `wgsl_float_exact_mode_refused` (immediate).

## 33.11 Metal Shading Language (`$lang: "msl"`, lang_id 29)

MSL is Apple's C++-based shading language (specification **version 4.1 dated 2026-06-04**, version 4 dated 2025-10-23: research note). Source is compiled to AIR by `xcrun metal` and linked into a `metallib` by `xcrun metallib`; Metal 4 adds a new compilation API. **Apple toolchains exist only on macOS**; the metallib is the only artifact the Apple GPU driver accepts, so MSL is the one language where the final device module can **only** come from Apple's compiler (flow F2, never a pure F1 module): F1 here means *emitting MSL text* and then using the provider.

### 33.11.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `kernel void f(device T* a [[buffer(0)]], constant U& p [[buffer(1)]], uint tid [[thread_position_in_grid]], ...)` | L1 | attributes `thread_position_in_grid`, `thread_position_in_threadgroup`, `threadgroup_position_in_grid`, `threads_per_threadgroup`, `threadgroups_per_grid`, `thread_index_in_threadgroup`, `thread_index_in_simdgroup`, `simdgroup_index_in_threadgroup` -> `dev_*` |
| address spaces `device`, `constant`, `threadgroup`, `thread` (and `threadgroup_imageblock`, `ray_data`, `object_data`: refused) | L1 | spaces of 33.0 |
| C++ subset (templates, `constexpr`, `struct`, `enum class`; no recursion, no exceptions, no RTTI, no virtual, no `new`/`delete`, no function pointers in the base, no `goto` into scope) | L1 | |
| `threadgroup_barrier(mem_flags::...)`, `simdgroup_barrier`, `atomic_thread_fence(mem_flags, memory_order, thread_scope)` | L1 | `dev_barrier`, `dev_fence`; `mem_device`, `mem_threadgroup`, `mem_texture` flags |
| atomics `atomic_int/uint/bool`, `atomic<T>` with `memory_order_relaxed` (stronger orders as the specification permits per type) | L1 | float and 64-bit atomics: **capability bits per GPU family** (check the specification table of the pinned MSL version before enabling); acquire/release outside the supported set is `ERR_TRANSLATE_GPU_MEMORY_MODEL` |
| SIMD-group functions (`simd_sum`, `simd_shuffle`, `simd_ballot`, `simd_broadcast`, prefix ops), quad functions | L1/L2 | SIMD width **32 on Apple GPUs** (row constant) |
| `simdgroup_matrix`, Metal 4 tensor operations | L2/L3 | tensor-engine shapes where covered; else L3 |
| `half`, `bfloat` (Metal 3.1+), `short`, `ushort`, `long`/`ulong` 64-bit integers (no `double`) | L1 | **`double` does not exist** in MSL: Vetra `float64` is class X on Metal (or an emitted double-single shim, refused in `exact`) |
| textures, samplers, render and mesh stages, ray tracing, function tables, visible functions, argument buffers beyond plain pointers/structs | REFUSED | `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` |
| math functions (`metal::fast::*`, `metal::precise::*`, `metal::*`) | L1 | `fast::` and the default fast-math mode are **approximate**: refused in `exact`/`reproducible`; `precise::` accepted |

### 33.11.2 Front end

| Item | Value |
| :--- | :--- |
| providers | `metal_tool` (row 42: `xcrun -sdk macosx metal -c -std=<msl dialect> -o x.air x.metal`), `metallib_tool` (row 43), runtime `metal_framework` (row 44); the engine's own MSL reader for L1 lowering |
| math mode | the engine passes the math-mode option explicitly in every build (MSL's compiler is documented to default to fast math; `-fno-fast-math` or the Metal math-mode option of the pinned SDK is **always** passed in `reproducible`/`exact`; exact spelling per the pinned SDK) |
| probes | version vectors of rows 42/43; capability `msl_<dialect>` and Apple GPU family bits from the framework probe |
| dev host | **not available** (no macOS, no Xcode tools; the license also forbids using the SDK elsewhere): `ERR_TRANSLATE_FRONTEND_MISSING` |

### 33.11.3 Lowering to VBF

C++-like (23.2.1 family) plus attribute-driven kernel signature: each `[[buffer(N)]]` parameter becomes a binding in `GPUM` (argument table index); `constant U&` parameters are launch-time by-value structs; `thread_position_in_grid` etc. to `dev_*`; `threadgroup` arrays to shared allocations (static size in `GPUM`; the **dynamic threadgroup memory** length is a launch parameter `setThreadgroupMemoryLength`); `simdgroup_matrix` L2.

### 33.11.4 Runtime-support imports

`frt_msl_library_attach` (ASYNC; metallib payload by index: `newLibraryWithData`), `frt_msl_dispatch` (SYNC-GATE then ASYNC; `dispatchThreadgroups`/`dispatchThreads` in a compute command encoder, command buffer commit), `frt_msl_event_*` (ASYNC; `MTLSharedEvent` signal/wait, completion handler becomes `$intr`), `frt_msl_copy_async` (ASYNC; blit encoder), `frt_msl_residency` (ASYNC; residency set add/commit: `HINT`), `frt_msl_attr_query` (COMPUTE).

### 33.11.5 Marshaling

Scalars Z; `float2/3/4`, `int*`, `uint*`: alignment 8/16 (a 3-vector is 16 bytes aligned, **size 16**: layout recorded in `FTYP`); `half`/`bfloat` 16-bit patterns; buffers: extent at launch -> `MTLBuffer` offset+length binding (the device never gets a raw address except through argument buffers with `gpuAddress`, refused in this version); structs by value only for `constant` parameters, layout from the MSL compiler; `double`, images, samplers: X.

### 33.11.6 Reverse emitter notes (Vetra to MSL)

Emit `kernel void name(device T* a [[buffer(0)]], ..., uint3 gid [[thread_position_in_grid]])`; structured control flow (relooper); `fma` explicit; `precise::` math forced for float functions in `reproducible`/`exact`; 64-bit integer ops native (`ulong`), `float64` refused; integer `rne_shr`-style exact kernels use plain shifts and adds. MSL text is compiled by Apple's tool at **build time**: iOS forbids JIT, so the device layer on iOS loads **only** pre-built metallibs (vvm 35 gap UC-12 stays open for signing).

### 33.11.7 Security notes

PGX-1 (no `makeLibrary(source:)` with runtime text; build-time compile only); PGX-6 (`xcrun` from an argument vector, `SDKROOT`, `DEVELOPER_DIR` inert); metallib payload hash-pinned and checked; Apple's GPU drivers enforce memory protection per process but no per-access bounds: `bounds` at L1.

### 33.11.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (`xcrun metal`), `ERR_TRANSLATE_GPU_MEMORY_MODEL`, `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (float atomics, `bfloat`, `simdgroup_matrix` on an older family), `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` (textures, render), `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` (`float64`), `ERR_TRANSLATE_GPU_NUMERICS_MODE` (fast math in `exact`).

### 33.11.9 Test plan

All expected (no macOS): `msl_presence_missing_error` (**real** form on Linux), `msl_vector_add_text_emitted` (expected structure: `kernel void`, `[[buffer(0)]]`, `[[thread_position_in_grid]]`), `msl_float64_refused`, `msl_fast_math_refused_exact`, `msl_ios_no_runtime_source`.

## 33.12 HLSL and DXIL (`$lang: "hlsl"`, lang_id 30)

HLSL is Microsoft's shader language; compiled by the DirectX Shader Compiler (`dxc`) to **DXIL** (D3D12) or SPIR-V (`-spirv`, Vulkan). **Shader Model 6.9** reached retail with DXC 1.9.2602 (February 2026: long vectors up to 1024 elements, among others) and Microsoft announced that Shader Model 7.0 will adopt SPIR-V as interchange format (research notes): the DXIL path is therefore a **watch item** (Section 38.8). Compute shaders only.

### 33.12.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `[numthreads(x,y,z)] void main(uint3 dtid : SV_DispatchThreadID, uint3 gtid : SV_GroupThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)` | L1 | `dev_*` |
| resources `RWStructuredBuffer<T>`, `StructuredBuffer<T>`, `RWByteAddressBuffer`, `ByteAddressBuffer`, `cbuffer`/`ConstantBuffer<T>`, `groupshared` | L1 | registers `u#`, `t#`, `b#` and spaces to `GPUM` bindings |
| scalar and vector types `int`, `uint`, `float`, `half`, `min16*` (precision hints: treated as the full type unless `$min_precision`), `int64_t`/`uint64_t`/`double` (SM 6.0+ with capability), `vector<T, N>` (long vectors SM 6.9) | L1 | |
| `GroupMemoryBarrierWithGroupSync()`, `GroupMemoryBarrier()`, `DeviceMemoryBarrier[WithGroupSync]()`, `AllMemoryBarrier[WithGroupSync]()` | L1 | `dev_barrier`, `dev_fence` (group and device scope) |
| `InterlockedAdd/And/Or/Xor/Min/Max/Exchange/CompareExchange` (32-bit; 64-bit SM 6.6) | L1 | float atomics limited (`InterlockedAddFloat` on SM 6.x capability) |
| wave intrinsics (`WaveGetLaneIndex`, `WaveGetLaneCount`, `WaveActiveSum/Min/Max/AllTrue/AnyTrue/BitOr`, `WaveReadLaneAt`, `WavePrefixSum`, `WaveActiveBallot`, quad ops), `[WaveSize(N)]` (SM 6.6) | L1/L2 | wave width is a **target constant** or the range from the capability descriptor |
| `precise` qualifier, strictness options | L1 | `precise` is required on floating-point expressions in `reproducible`/`exact` kernels; the emitter sets it everywhere (or `-Gis`) |
| wave matrix, cooperative vectors (preview features), DXR, mesh/amplification, textures, samplers, graphics stages | L3 preview / REFUSED | |
| `#include`, macros | front end | against the read-only unit tree |

### 33.12.2 Front end

Provider `dxc` (row 41; minimum 1.8; the pin names the release, for example 1.9.2602): `dxc -T cs_6_6 -E main -Fo x.dxil x.hlsl` for DXIL, `dxc -T cs_6_6 -spirv -fspv-target-env=vulkan1.3 -Fo x.spv x.hlsl` for SPIR-V. **DXIL must be validated and signed by Microsoft's validator (`dxil.dll`, Windows) before D3D12 accepts it**: on Linux `dxc` writes unsigned DXIL, so the DXIL payload can only be *built* on Windows hosts or hosts with the validator in the pinned bundle (`ERR_TRANSLATE_FRONTEND_MISSING` naming `dxil validator` otherwise). SPIR-V output goes through `spirv_val` (33.8.2). Dev host: absent.

### 33.12.3 Lowering to VBF

Via the DXC SPIR-V output (F3 on SPIR-V, shader flavour, 33.8.3) when the pin selects the SPIR-V route; direct DXIL lowering (LLVM-3.7-bitcode-based IR in a container) is **not implemented in the base** (a DXIL reader is an open item, Section 38.8): the DXIL route is F2 only (DXIL kept as an `FPAY` payload, level L3), launched by D3D12 on Windows through `frt_hlsl_*`.

### 33.12.4 Runtime-support imports

`frt_hlsl_pso_attach` (ASYNC; DXIL payload -> compute pipeline state), `frt_hlsl_dispatch` (SYNC-GATE then ASYNC; `Dispatch` in a command list, `ExecuteCommandLists`, fence signal), `frt_hlsl_fence_*` (ASYNC; `ID3D12Fence` completion becomes `$intr`), `frt_hlsl_copy_async` (ASYNC; copy queue), `frt_hlsl_residency` (ASYNC; `MakeResident`/`Evict`: `HINT`), `frt_hlsl_attr_query` (COMPUTE). The SPIR-V route uses the Vulkan imports (33.8.4).

### 33.12.5 Marshaling

Constant buffers: 16-byte register packing rules (a `float3` followed by a `float` packs into one register; members never straddle a 16-byte boundary): `@repr(C)` layouts are class Z only when equal, else C with an emitted pack function; structured buffers use the element stride of the HLSL type; `bool` is 32-bit in buffers; `half` 16-bit with native 16-bit types enabled (`-enable-16bit-types`); resources: extents -> UAV/SRV views (`$vmem` extent plus offset and element count).

### 33.12.6 Reverse emitter notes (Vetra to HLSL)

Emit `[numthreads(64,1,1)] void main(uint3 id : SV_DispatchThreadID)` over `RWStructuredBuffer<T>`; structured control flow; `precise` on every float temporary in strict numerics modes; `mad`/`fma` explicit; `asuint`/`asfloat` bit casts; the text is compiled by `dxc` at build time. **HLSL is an export and compile-through target**: for Vulkan the emitted SPIR-V of F1 is preferred over HLSL text; HLSL text exists for Windows/DirectX where DXIL is the only accepted module.

### 33.12.7 Security notes

PGX-1 (no runtime `D3DCompile`/`dxcompiler` of text; build-time only), PGX-3 (the DXC library is a provider row, not loaded by units; `dxil.dll` only through the pinned bundle), validated-and-signed DXIL is itself an integrity check that the engine keeps (it does **not** bypass it with developer mode flags); D3D12 debug layers off in release.

### 33.12.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (`dxc`, validator), `ERR_TRANSLATE_GPU_ISA_VERSION_UNSUPPORTED` (shader model above the pin or the device), `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` (graphics stage, textures), `ERR_TRANSLATE_GPU_CAPABILITY_BIT` (64-bit atomics, wave ops, long vectors), `ERR_TRANSLATE_GPU_NUMERICS_MODE` (missing `precise`), `ERR_TRANSLATE_GPU_MODULE_VERIFY` (validator failure).

### 33.12.9 Test plan

Expected (no `dxc`): `hlsl_presence_missing_error` (**real** form), `hlsl_cbuffer_packing_float3_float` (rule test on the emitted layout: offsets 0 and 12), `hlsl_spirv_route_uses_validator`, `hlsl_dxil_unsigned_refused_for_d3d12`, `hlsl_precise_required_exact`, `hlsl_vector_add_text_emitted`.

## 33.13 Triton-style Python kernels (`$lang: "triton"`, lang_id 31)

Triton is a Python-embedded language for **block-level** GPU kernels (`@triton.jit`; the compiler lowers Python AST to Triton IR, then Triton GPU IR, then LLVM IR, then PTX for NVIDIA or AMDGCN for AMD: research note; release line 3.x). **Role: source only.** The engine reads the kernel with its own front end (a Python subset of 26.12 plus the `tl` namespace) and lowers it to VBF (mode A); mode B uses the Triton compiler package as a provider to produce PTX/AMDGCN/cubin at build time.

### 33.13.1 Base subset

| Construct | Level | Note |
| :--- | :-: | :--- |
| `@triton.jit def k(ptr, n, BLOCK: tl.constexpr, ...)` with typed pointer and scalar arguments | L1 | `tl.constexpr` values are build-time constants (kernel instances per value set, `INST` rows) |
| `tl.program_id(axis)`, `tl.num_programs(axis)`, `tl.arange(a, b)` (power-of-two extent), block tensors of fixed shape | L1/L2 | a **program** is one thread block; there is **no thread id in the language**: the lowering chooses the thread mapping using the tile annotations (`tile_m`, `tile_n`, `tile_k`, vvm 30 Section 6) |
| `tl.load(ptr + offs, mask=m, other=v)`, `tl.store(ptr + offs, x, mask=m)`, pointer arithmetic on block pointers | L1 | masks become predicated `ld`/`st`; out-of-bounds with mask is defined (no access) |
| elementwise math (`tl.exp`, `tl.log`, `tl.sqrt`, `tl.sin`, ...), `tl.where`, comparison, casts (`.to(tl.float16)`) | L1 | math functions use the **target libdevice/ocml**: approximate by default: `exact`/`reproducible` need the `precise` variants or refuse (Part 37) |
| reductions `tl.sum`, `tl.max`, `tl.min`, `tl.argmax`, `tl.reduce`, scans `tl.cumsum`, `tl.associative_scan` | L2 | the **reduction tree is fixed by the lowering** (shape from the tile annotation) so that `reproducible` holds; float `tl.sum` order differs from the Triton compiler's: results are compared by tolerance across providers, never bitwise |
| `tl.dot(a, b, acc)` | L2/L3 | the tensor-engine tile helper (matrix cores) for shapes in the table; L3 payload otherwise |
| atomics `tl.atomic_add/max/min/cas/xchg` | L1 | |
| `tl.static_range`, `tl.constexpr` control flow, Python `for` over `range` with dynamic bounds, `if` | L1 | |
| Python features: classes, closures, containers, exceptions, `print` (device `tl.device_print`: `$dev` only), `import` beyond `triton`/`triton.language` | REFUSED | `ERR_TRANSLATE_LOWERING_FORBIDDEN` / `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` |
| launch `k[(grid,)](args, num_warps=.., num_stages=..)`, autotuning (`@triton.autotune`), heuristics | host side | launch becomes a `LAUNCH` with `grid` = program count; `num_warps`/`num_stages` are tuning hints in `GPUM`; **autotune at run time is the scheduler's profile-guided tuning** (vvm 32 Section 6), not Triton's |

### 33.13.2 Front end

Mode A: the engine's own Python-subset reader (no external tool; the language table of 26.12 narrowed to the `tl` subset). Mode B: `triton_compiler` (row 49) run **at build time** through `python3` (row 9) from a pinned driver **file**, in `$isolate: process` (the package executes Python code on import and compile: it is sandboxed like a foreign runtime, PGX-9), extracting the target text/binary (the compiled-kernel object exposes the stage outputs such as `ttir`, `ttgir`, `llir`, `ptx`, `cubin`: names confirmed against the pinned version) into `FPAY`. Minimum Triton 3.0. Dev host: Triton absent; mode A is runnable on the host for front-end and lowering tests (no device).

### 33.13.3 Lowering to VBF

Each program instance is a kernel launched over `grid` programs. A block tensor expression is lowered to **per-thread element loops** over the chosen layout: each tile element has a deterministic owner thread (row-major distribution over `num_warps * warp_size` threads); masks to predicated memory; reductions to a three-level tree (in-thread sequential, in-warp shuffle tree, cross-warp through shared memory) with the fixed shape recorded in `GPUM`; `tl.dot` to the tile helper with fragments in registers. Different providers choose different layouts, so **bit equality between mode A and mode B results is not promised for float reductions** (it is for integer kernels).

### 33.13.4 Runtime-support imports

The launch imports of the target (`frt_cuda_*` for PTX payloads, `frt_hip_*` for HSACO) plus `frt_triton_meta_read` (COMPUTE; reads the compiled-kernel metadata record kept in `GPUM`: shared bytes, `num_warps`, cluster dims).

### 33.13.5 Marshaling

Pointer arguments: typed device pointers (V, extent triples); scalars Z; `tl.constexpr` values are not arguments (compile-time); tensor-valued arguments do not exist; `tl.float16`/`bfloat16` pointers elementwise 16-bit patterns; `tl.float8e4nv`/`e5` types follow the fp8 tag rules (33.4.5).

### 33.13.6 Reverse emitter notes

None: Triton is source only (`ERR_TRANSLATE_EMIT_TARGET_UNKNOWN`); the equivalent emission is PTX/HSACO/SPIR-V by F1.

### 33.13.7 Security notes

PGX-1: the Triton driver file is a pinned file, never a string; a Python function **object** is never accepted at run time (Triton's usual JIT-on-first-call is a runtime compile: refused; `triton.compile` runs at build time only); PGX-10 (no pickle caches: Triton's on-disk cache of compiled kernels is **not** used, the engine's cache of Section 1.3 replaces it); cubin/PTX payload hashing as 33.2.7.

### 33.13.8 Diagnostics

`ERR_TRANSLATE_FRONTEND_MISSING` (`triton_compiler` or `python3`, mode B), `ERR_TRANSLATE_LOWERING_UNSUPPORTED` (Python construct outside the subset), `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` (non-power-of-two `arange`, dynamic shapes), `ERR_TRANSLATE_GPU_NUMERICS_MODE` (approximate math in strict modes), `ERR_TRANSLATE_SANDBOX_REQUIRED` (`E1-1039`, existing: mode B without `$isolate: process`).

### 33.13.9 Test plan

`triton_mode_a_vector_add_lowers` (runnable on the host front end: one kernel, one `tl.load`, one `tl.store`, mask predicated; no device), `triton_reduction_tree_shape_fixed` (the tree shape recorded in `GPUM`), `triton_mode_b_presence_missing_error` (**real** form), `triton_runtime_jit_refused`, `triton_integer_kernel_equal_across_modes` (expected), `triton_float_sum_tolerance_only` (expected).

## 33.14 Rust GPU flows (`$lang: "rust_gpu"`, lang_id 32)

Rust is a base language (26.5). `rust_gpu` adds the **device entry rules** of four flows, selected by `$dialect`. **Role: source only.** Maturity is honest: rust-gpu is a rustc codegen backend (`rustc_codegen_spirv`, used through `spirv-builder`, crate versions up to 0.9.0 in the research notes) built with a pinned nightly; **cuda-oxide** (NVIDIA research, version 0.1 in May 2026) is explicitly **experimental/alpha** (pipeline Rust MIR -> Pliron IR -> LLVM IR -> PTX, pinned nightly and custom LLVM); the `nvptx64-nvidia-cuda` and `amdgcn-amd-amdhsa` rustc targets are listed by the host's `rustc 1.98.1` (**real**, 32.3 item 9) but need nightly features and `-Zbuild-std`.

| `$dialect` | Flow | Output | Kernel entry (as of the research; the pin names the exact nightly) | Provider rows |
| :--- | :--- | :--- | :--- | :--- |
| `spirv_rust_gpu` | rust-gpu | SPIR-V shader flavour (Vulkan) | `#[spirv(compute(threads(64)))] pub fn main_cs(#[spirv(global_invocation_id)] id: UVec3, #[spirv(storage_buffer, descriptor_set = 0, binding = 0)] data: &mut [f32])` | `rustc` (4), `rust_gpu_backend` (50), `spirv_val` (36) |
| `ptx_cuda_oxide` | cuda-oxide | PTX | the project's kernel attribute (spelling PENDING: experimental API, Section 38.8) | `rustc` (4), `cuda_oxide` (51) |
| `ptx_rustc_target` | rustc `nvptx64-nvidia-cuda` | PTX | `pub unsafe extern "ptx-kernel" fn k(...)` with `#![no_std]` and `core::arch::nvptx` thread intrinsics, `-C target-cpu=sm_NN`, `-Zbuild-std=core` | `rustc` (4, nightly) |
| `amdgcn_rustc_target` | rustc `amdgcn-amd-amdhsa` | AMDGCN code object | an `amdgpu-kernel` ABI function, `-C target-cpu=gfxNNN`, `-Zbuild-std=core` (tier 3 target) | `rustc` (4, nightly) |

### 33.14.1 Base subset

`#![no_std]` Rust: scalars, `struct`, `enum` without payload tricks, arrays, slices, `unsafe` raw pointers, generics and traits (monomorphised), `const fn`, `core::` numerics (`wrapping_*`, `checked_*`, `saturating_*`, `core::arch` intrinsics of the target), `core::sync::atomic` (with the target's atomics), loops, `match`; **refused**: `alloc` and `std` (no heap on the device), panics with formatting (a panic is a trap: `core::panic` handler is `trap`), dynamic dispatch (`dyn`), recursion beyond the bound, `async`, threads, floating-point `std` functions that need `libm` (no libm on device: `core::intrinsics`-level `sqrtf32` etc. only), `static mut` shared without the spaces of the flow (`#[spirv(workgroup)]` for rust-gpu). Levels: L1 for arithmetic/control/memory, L2 for matrix helpers, L3 for flows that leave the subset.

### 33.14.2 to 33.14.9 (condensed; the nine parts)

| Part | Rule |
| :--- | :--- |
| 33.14.2 front end | `rustc` (row 4) with the **pinned nightly** named in `translate.pins` (`rustc +nightly` selection is a rustup proxy convention that the engine does not use: the pin names the **executable path of the pinned toolchain**); backend crates are **vendored** (rows 50, 51, hash pinned; `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` if absent); the device crate is compiled with `--target` of the flow and `-Zbuild-std=core` using the vendored `core` source; probe: `["rustc", "--version", "--verbose"]` parsed plus `rustc --print target-list` contains the flow's target (**real** for the two rustc targets on the host); dev host: **cannot build** (no nightly): `ERR_TRANSLATE_FRONTEND_MISSING` naming the pinned nightly |
| 33.14.3 lowering | **two routes**: (a) the provider produces SPIR-V/PTX/AMDGCN and the result is an `FPAY` payload (F2, L3) with the kernel signature recovered from the attributes; (b) the Rust front end of 26.5 lowers the device crate to VBF L1 (the `no_std` subset is already within the Rust base) with `#[spirv(..)]`/`extern "ptx-kernel"` entry rules turning the entry into a kernel, then F1 emits any target: route (b) is preferred because it removes the experimental backends |
| 33.14.4 runtime imports | the target's launch imports (`frt_spirv_vk_*`, `frt_cuda_*`, `frt_hip_*`); none specific |
| 33.14.5 marshaling | as the target language (shader flavour: std430/storage buffer rules of 33.8.5; PTX: 33.1.5; AMDGCN: 33.4.5); Rust `&mut [f32]` slices become (extent, length) pairs; `repr(C)` structs only |
| 33.14.6 reverse emitter | none (Rust device code is source only; Vetra emits Rust through the host Rust emitter of 26.5 for the CPU side) |
| 33.14.7 security | PGX-1/PGX-8 plus: `build.rs` and proc macros of the device crate execute code at build time: **refused** (`ERR_TRANSLATE_LOWERING_FORBIDDEN`) unless vendored and listed in the pin; no network, no `cargo` registry; the backends are experimental: payloads from them are hash-sealed and carry a `provider experimental` flag in `PGLM` (policy: release builds may refuse experimental providers) |
| 33.14.8 diagnostics | `ERR_TRANSLATE_FRONTEND_MISSING` (nightly, backend), `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING` (vendored crate or `core` source), `ERR_TRANSLATE_GPU_KERNEL_SIGNATURE` (entry attribute malformed), `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` (`alloc`, `dyn`, panic format), `ERR_TRANSLATE_GPU_ARCH_UNSUPPORTED` (`target-cpu` outside the pin) |
| 33.14.9 tests | `rust_gpu_target_list_has_device_targets` (**real**: `nvptx64-nvidia-cuda` and `amdgcn-amd-amdhsa` in `rustc --print target-list`), `rust_gpu_nightly_missing_error` (**real** condition), `rust_gpu_route_b_vector_add_lowers` (host Rust front end to VBF, no provider: runnable once the Rust front end exists), `rust_gpu_alloc_refused`, `rust_gpu_build_script_refused`, `rust_gpu_experimental_flag_in_manifest` |

## 33.15 Not primary: Mojo and Futhark (decision record)

Judgement of Section 31.4: **neither is a base language** in this version. Both stay candidates for Part 27. If the owner promotes one, the extension procedure of Part 27 applies (a complete section of this template, provider rows from `52`, a `lang_id` from `33` upward) and nothing in Parts 31 to 39 changes except additive rows. A Mojo or Futhark program can still run today **through its outputs**: Futhark produces C, CUDA, OpenCL or HIP source (translated by `c`, `cuda`, `opencl_c`, `hip`); Mojo's GPU kernels end as PTX, AMDGCN or Metal that the primary languages accept as sealed payloads.

---

# 34. VETRA TO GPU LANGUAGE EMISSION (KERNELS AND COMMANDS)

This part is the **reverse direction** of Part 25 for GPU targets: how Vetra kernels and Vetra commands become CUDA C++, PTX, HIP/AMDGCN, OpenCL C, SPIR-V, MSL, WGSL, HLSL or GLSL. It adds emission-table rows (Section 25.2) and representability columns (Section 25.8, add-only note at that section).

## 34.1 What is emitted: two artifacts

| Artifact | Content | Produced from | Consumer |
| :--- | :--- | :--- | :--- |
| **K, kernel module** | device code: one module per `(target, architecture)` with the kernels of a unit | VBF kernel functions (marker `KERNEL`, or `GPUM` rows) | the vendor driver or provider, as a sealed payload (`FPAY`) |
| **H, host driver side** | the calls that load modules, allocate, copy, launch, fence and complete | Vetra **commands** (vvm 33 Section 4) | by default **not source at all**: the VVM device layer (`__pipeline__`) performs the API calls; in profile `export_host` the engine **emits a standalone host program** (C source calling the driver API through the same imports) for use outside a VVM |

Rule: the **unified command packets are the contract**; no kernel module carries scheduling decisions, no host source decides placement (`__vetragot__` decides, `__pipeline__` executes, vvm 30 thesis). An emitted host program is a *frozen* execution of a recorded decision log (reproducible mode), never a re-decision.

## 34.2 Emission targets (extend Section 25.2 and the `.vemt` registry)

All tables are compiled-in (closed set), verified before use (VBF 34 Section 8), deterministic, streaming per function. Reader means the engine has its own parser for the language (needed for round trips and for reading provider output).

| Target (`target_lang`) | `lang_id` | Kind | Output form | Needs provider afterwards | Relooper | Reader |
| :--- | :-: | :--- | :--- | :--- | :-: | :-: |
| `ptx` | 20 | **primary F1** | PTX text | driver JIT; `ptxas` optional (verify, cubin) | not needed (`bra`) | yes (33.2) |
| `amdgcn` | 23 | **primary F1** | machine code in HSACO (direct) or assembly text | none (direct); `clang` assembler for the text form | not needed (`s_cbranch`, with `exec` mask management by the emitter) | text yes |
| `spirv` kernel flavour | 26 | **primary F1** (Intel Level Zero, OpenCL) | SPIR-V words | `spirv_val` (mandatory validation); driver JIT; `ocloc` optional AOT | not needed | yes (33.8) |
| `spirv` shader flavour | 26 | **primary F1** (Vulkan) | SPIR-V words | `spirv_val`; driver | **required** (merge instructions) | yes |
| `wgsl` | 28 | **primary F1** (WebGPU) | WGSL text | the WebGPU implementation (compiles text, 33.10.6) | **required** (structured only) | yes |
| `msl` | 29 | primary text (F1 text, F2 finish) | MSL source | `xcrun metal` + `metallib` (build time, macOS) | required | yes |
| `hlsl` | 30 | primary text (F1 text, F2 finish) | HLSL source | `dxc` (DXIL or SPIR-V) | required | yes |
| `cuda` | 19 | export/readable | CUDA C++ | `nvcc`/`clang`/`nvrtc` (build time) | structured by default; `goto` under `compact` | via 33.1 |
| `hip` | 22 | export/readable | HIP C++ | `hipcc`/`clang` | as `cuda` | via 33.4 |
| `opencl_c` | 24 | export/readable | OpenCL C | `clang` to SPIR-V | structured | via 33.6 |
| `glsl_compute` | 27 | export/readable | GLSL compute text | `glslang` | required | via 33.9 |
| `sycl`, `triton`, `rust_gpu`, `sass` | 25, 31, 32, 21 | **no emission** | - | - | - | `ERR_TRANSLATE_EMIT_TARGET_UNKNOWN` |

**Preference order for a device** (decided by the unit's target set, not by availability): the **primary F1** form of the device family (PTX for NVIDIA, HSACO for AMD, SPIR-V for Intel and Vulkan, WGSL for WebGPU, MSL+provider for Apple, HLSL+provider for DirectX). Export forms exist so that a human or another toolchain can read or rebuild the kernel; they are never silently used instead of the primary form.

## 34.3 Vetra commands to the driver APIs

The commands of vvm 33 Section 4 are executed by the device layer; this table gives, per command, the call(s) each API receives. It is the specification of the `frt_<lang>_*` imports of Part 33 and of the optional `export_host` emission. Class: ASYNC unless stated; the ring-slot commit is the SYNC-GATE.

| Command | NVIDIA (CUDA driver) | AMD (HIP/HSA) | Intel (Level Zero) | OpenCL | Vulkan | Metal | D3D12 | WebGPU |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `LAUNCH` (kernel, grid, block, shared bytes, args) | `cuLaunchKernel` / `cuLaunchKernelEx` (cluster dims, attributes) on a stream | `hipModuleLaunchKernel`, or an AQL kernel-dispatch packet (header store-release, doorbell) | `zeCommandListAppendLaunchKernel` after `zeKernelSetGroupSize` and `zeKernelSetArgumentValue` | `clEnqueueNDRangeKernel` after `clSetKernelArg` | `vkCmdBindPipeline` + `vkCmdPushConstants` + `vkCmdDispatch` | `dispatchThreadgroups` on a compute encoder | `Dispatch` on a command list | `dispatchWorkgroups` on a compute pass |
| `COPY` (h2d, d2h, d2d) | `cuMemcpyAsync` / `cuMemcpyHtoDAsync` / `DtoH` / `DtoD` | `hipMemcpyAsync` | `zeCommandListAppendMemoryCopy` | `clEnqueueReadBuffer`/`WriteBuffer`/`CopyBuffer` (non-blocking) | `vkCmdCopyBuffer` | blit encoder `copyFromBuffer` | `CopyBufferRegion` (copy queue) | `copyBufferToBuffer`, `queue.writeBuffer` |
| `COPY` kind peer | `cuMemcpyPeerAsync` (after peer access enabled) | `hipMemcpyPeerAsync` | `zeCommandListAppendMemoryCopy` across devices with `zeDeviceCanAccessPeer` | not standard (vendor extension only) | external memory + semaphores | n/a | n/a | n/a |
| `FENCE` / `EVENT` | `cuEventRecord`, `cuStreamWaitEvent` | `hipEventRecord`, `hipStreamWaitEvent`, HSA signals | `zeCommandListAppendSignalEvent` / `WaitOnEvents` | `clEnqueueMarkerWithWaitList`, events | timeline semaphore, `vkCmdPipelineBarrier2` | `MTLSharedEvent` signal/wait, fences | `ID3D12Fence` | queue ordering and `onSubmittedWorkDone` |
| completion to `$intr` | `cuLaunchHostFunc` or event poller on the foreign-call ring | HSA signal handler / `hipLaunchHostFunc` | event poller | `clSetEventCallback` | timeline-semaphore wait on the foreign-call ring | `addCompletedHandler` | fence event wait on the ring | promise from `mapAsync`/`onSubmittedWorkDone` |
| `MAP` (allocate and map into a device plane) | `cuMemAllocAsync` or `cuMemCreate` + `cuMemMap` + `cuMemSetAccess` (VMM); pinned: `cuMemHostAlloc` | `hipMallocAsync`, VMM `hipMemCreate`; pinned `hipHostMalloc` | `zeMemAllocDevice`/`Host`/`Shared`, `zeVirtualMemReserve`/`Map` | `clCreateBuffer`, SVM alloc | `vkAllocateMemory` + `vkBindBufferMemory` (memory type chosen per tier, Part 36) | `newBufferWithLength` (private/shared) | `CreateCommittedResource` / heaps | `createBuffer` |
| `UNMAP` (+ zeroize) | `cuMemFreeAsync` after a zero-fill (`cuMemsetD8Async`) when `zeroize=1` | same pattern | same | same | `vkFreeMemory` after clear | release after fill | release after clear | `destroy` after clear |
| `HINT` (prefetch, evict_ok, access_once, pin, cold) | `cuMemPrefetchAsync`, `cuMemAdvise` (managed rows only) | `hipMemPrefetchAsync`, `hipMemAdvise` | `zeCommandListAppendMemoryPrefetch`, `zeCommandListAppendMemAdvise` | `clEnqueueSVMMigrateMem` | none (explicit residency only) | residency sets | `MakeResident`/`Evict` | none |
| `COMPILE` | **Vetra emitter** (F1) -> PTX -> `cuModuleLoadDataEx` (JIT options from a fixed table) | emitter -> HSACO -> `hipModuleLoadData` | emitter -> SPIR-V -> `zeModuleCreate` (IL) | emitter -> SPIR-V -> `clCreateProgramWithIL` | emitter -> SPIR-V -> `vkCreateShaderModule` + pipeline | needs the Apple toolchain (build time) | needs `dxc` + signed DXIL | emitter -> WGSL -> `createShaderModule` |
| `VERIFY` | seal check + optional `ptxas` verify at build | seal check + ELF/metadata check | seal check + `spirv_val` | seal check + `spirv_val` | seal check + `spirv_val` | seal check | seal check + DXIL signature | seal check |
| `QUERY`, `CANCEL` | `cuEventQuery`; cooperative cancel flag in a device-visible word (kernels poll `frt.poll`-style; **no kernel preemption is assumed**, vvm gap UC-09) | same | same | same | same | same | same | same |

`SUBMIT`, `RESIZE_POOL`, `NOP` have no driver call (scheduler-internal). A command that has no equivalent on an API (for example peer copy on Metal) is **rejected at placement** (`E9902` capability), never emulated silently.

## 34.4 Kernel selection and the index-space rule (`$par_for`, pipelines)

| Vetra construct | Kernel form | Rule |
| :--- | :--- | :--- |
| `$par_for: ($idx in 0..n; $chunk <- c) { body }` with independent iterations | **1-D kernel**, one thread per index when `n <= grid_max * block`, else a grid-stride loop; block size `B` chosen by the scheduler from the capability descriptor (default `min(256, max_threads)`; `$chunk` is a **hint** for items per thread, default 1); guard `if ($idx < n)` | the body must be free of cross-iteration dependences (the compiler's loop analysis writes the `data_parallel` class bit, vvm 32 Section 1); otherwise the loop stays on the CPU; a `$par_for` with a dependence **and** `@place(gpu, strict)` is `E9921` |
| nested `$par_for` (2-D, 3-D) | 2-D/3-D grid and block (`GPUM` dims) | at most 3 levels; deeper levels flatten into loops inside the thread |
| reduction (`+`, `min`, `max`, `and`, `or`, `xor` over a `$par_for`) | block-level tree reduction + cross-block second pass (or atomics in `fast` mode) | `reproducible`: fixed tree shape from VBF; `exact`: integer reductions only (Part 37) |
| `$pl` pipeline stages | one kernel per stage in one stream (lane), fences between stages as dependencies; fusion of adjacent elementwise stages (vvm 32 Section 1) | stage boundaries are `FENCE` packets, never a device-side global barrier |
| tensor-engine op (`matmul`, `attention`) | tile kernel from the `shape.tbl` row of the target (vvm 30 Section 6) using matrix-core instructions (`mma`, `mfma`, `wmma`, `dpas`, `simdgroup_matrix`) | shapes outside the table fall back to the scalar kernel of the same op (not a CPU fallback) |
| `@place(gpu)` function with a data-dependent early exit | allowed (`return` in a thread) | barriers must not be under divergent control (`ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` for barrier under a non-uniform condition when provable) |

## 34.5 Worked example: one Vetra kernel, nine emissions

```vetra_fence
$fn: vadd(&$arr[f32] a, &$arr[f32] b, $mut_ref $arr[f32] out) {
    $par_for: ($i in 0..out.len(); $chunk <- 256) {
        out[$i] <- a[$i] + b[$i];
    }
}
```

(Fence tag `vetra_fence`: the example is not parsed by the doc-block check because the kernel placement syntax is pending, OQ-G6.) With `@place(gpu)` the compiler writes `class = data_parallel, elementwise`, the scheduler picks a target, F1 emits. **PTX** (profile `readable`, expected by reasoning; the structure agrees with the real clang output of 32.3 items 2 to 4: `mov.u32 %ctaid.x`, `%ntid.x`, `%tid.x`, `ld.param`, `.entry`):

```ptx
.version 7.0
.target sm_80
.address_size 64
.visible .entry vadd(
    .param .u64 out_ptr, .param .u64 a_ptr, .param .u64 b_ptr, .param .u32 n)
{
    .reg .pred %p<2>;
    .reg .b32  %r<6>;
    .reg .f32  %f<4>;
    .reg .b64  %rd<11>;
    ld.param.u64 %rd1, [out_ptr];
    ld.param.u64 %rd2, [a_ptr];
    ld.param.u64 %rd3, [b_ptr];
    ld.param.u32 %r1,  [n];
    mov.u32 %r2, %ctaid.x;
    mov.u32 %r3, %ntid.x;
    mov.u32 %r4, %tid.x;
    mad.lo.s32 %r5, %r2, %r3, %r4;          // global index
    setp.ge.u32 %p1, %r5, %r1;
    @%p1 bra DONE;                          // guard
    cvta.to.global.u64 %rd4, %rd1;
    cvta.to.global.u64 %rd5, %rd2;
    cvta.to.global.u64 %rd6, %rd3;
    mul.wide.u32 %rd7, %r5, 4;
    add.s64 %rd8,  %rd5, %rd7;
    add.s64 %rd9,  %rd6, %rd7;
    add.s64 %rd10, %rd4, %rd7;
    ld.global.f32 %f1, [%rd8];
    ld.global.f32 %f2, [%rd9];
    add.f32 %f3, %f1, %f2;                  // IEEE add, round to nearest even: exact mode safe
    st.global.f32 [%rd10], %f3;
DONE:
    ret;
}
```

| Target | Emitted kernel (expected unless marked) | Notes |
| :--- | :--- | :--- |
| CUDA C++ | `extern "C" __global__ void vadd(float* out, const float* a, const float* b, unsigned n){ unsigned i = blockIdx.x * blockDim.x + threadIdx.x; if (i < n) out[i] = a[i] + b[i]; }` | `-fmad=false` irrelevant here (no multiply) |
| HIP C++ | the same text with `#include <hip/hip_runtime.h>` | same indices |
| AMDGCN (`gfx942`) | `global_load_dword`, `global_load_dword`, `v_add_f32_e32`, `global_store_dword` after an `s_load_dwordx4` kernarg load (and `v_lshlrev_b32 v0, 2, v0` for the byte offset) and before `s_endpgm` | **real** structure from clang for the 2-pointer variant (32.3 item 6) |
| OpenCL C | `__kernel void vadd(__global float* out, __global const float* a, __global const float* b, uint n){ size_t i = get_global_id(0); if (i < n) out[i] = a[i] + b[i]; }` | compiles to SPIR-V 1.4 with clang (**real** for the 2-pointer form, 32.3 item 8) |
| SPIR-V kernel flavour | `OpCapability Addresses`, `OpCapability Kernel`, `OpMemoryModel Physical64 OpenCL`, `OpEntryPoint Kernel %vadd "vadd"`, `OpLoad`/`OpFAdd`/`OpStore` on `CrossWorkgroup` pointers, `GlobalInvocationId` | structure only, not validated (`spirv_val` absent) |
| WGSL | `@group(0) @binding(0) var<storage, read_write> out: array<f32>; @group(0) @binding(1) var<storage, read> a: array<f32>; @group(0) @binding(2) var<storage, read> b: array<f32>; struct P { n: u32 }; @group(0) @binding(3) var<uniform> p: P; @compute @workgroup_size(256) fn vadd(@builtin(global_invocation_id) g: vec3<u32>) { if (g.x < p.n) { out[g.x] = a[g.x] + b[g.x]; } }` | WebGPU default `maxComputeInvocationsPerWorkgroup` 256 allows `workgroup_size(256)` |
| MSL | `kernel void vadd(device float* out [[buffer(0)]], device const float* a [[buffer(1)]], device const float* b [[buffer(2)]], constant uint& n [[buffer(3)]], uint i [[thread_position_in_grid]]){ if (i < n) out[i] = a[i] + b[i]; }` | `dispatchThreads` handles non-multiple sizes; the guard stays for `dispatchThreadgroups` |
| HLSL | `[numthreads(256,1,1)] void vadd(uint3 id : SV_DispatchThreadID){ if (id.x < n) out[id.x] = a[id.x] + b[id.x]; }` over `RWStructuredBuffer<float>`/`StructuredBuffer<float>` and a `cbuffer` for `n` | compiled by `dxc` |

The bit-exactness statement: IEEE binary32 addition rounded to nearest even gives bit-identical results on every listed target for finite and infinite inputs (NaN payloads are not promised, Section 37.5); the kernel is therefore valid in `reproducible` mode on any device model and in `exact` mode as well (no fused or approximate operation).

## 34.6 Representability additions (add-only to Section 25.8)

GPU target columns, cells as in Section 25.8 (`ok`, `shim`, `res`, `n/a`):

| VBF construct | PTX | AMDGCN | SPIR-V kernel | SPIR-V shader | WGSL | MSL | HLSL | CUDA/HIP C++ | OpenCL C |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| ints up to 32 bit, wrap/ovf/sat | ok / shim / shim | ok / shim / shim | ok / shim / shim | ok / shim / shim | ok (wrap) / shim / shim | ok / shim / shim | ok / shim / shim | ok / shim / shim | ok / shim / shim |
| `i64` | ok | ok | ok (`Int64`) | ok (`Int64`) | shim (u32 pair) | ok | ok (SM 6.0, capability) | ok | ok (capability) |
| `i128` | shim | shim | shim | shim | shim | shim | shim | shim | shim |
| `f16`, `bf16` | ok / ok (`sm_80+`) | ok / capability | ok (`Float16`) / shim | ok / shim | ok (`enable f16`) / shim | ok / ok (Metal 3.1+) | ok / shim | ok / ok | ok (ext) / shim |
| `f64` | ok | ok | ok (`Float64`) | ok | **res** | **res** | ok (capability) | ok | ok (capability) |
| `f80`, `f128` | res | res | res | res | res | res | res | res | res |
| raw pointers, `gep`, `ptrtoint` | ok (spaces) | ok | ok (`Addresses`) | PhysicalStorageBuffer only | res (no pointers) | ok (spaces) | res | ok | ok |
| atomics, fences (scoped) | ok | ok | ok | ok | relaxed only, block fence | ok (relaxed + subset) | ok (SM 6.x) | ok | ok |
| exceptions (`invoke`) | res | res | res | res | res | res | res | res | res |
| tail calls, recursion | res (bounded call depth only) | res | res | res | res | res | res | res | res |
| `async.*`, `routine.*`, `chan.*` | res | res | res | res | res | res | res | res | res |
| `vmem.*` tiers | res (host side) | res | res | res | res | res | res | res | res |
| `ct.select`, `mem.wipe` | res | res | res | res | res | res | res | res | res |
| vectors (`vec`) | ok (`.v2/.v4` ld/st, scalarised math) | ok | ok | ok | ok (`vecN`) | ok | ok | ok | ok |
| irreducible control flow | `bra` | branches | CFG | dispatch loop | dispatch loop | dispatch loop | dispatch loop | dispatch loop or `goto` | dispatch loop |

---

# 35. THE COMPILE, LOAD, LAUNCH AND DRIVER PATH

## 35.1 Build-time pipelines per target

Every pipeline ends in a **sealed device module** (an `FPAY` payload plus its `GPUM` row). Steps marked P are provider runs (presence rule, argument vectors, pins); steps marked E are the engine's own.

| Target / language | Steps | Output | Providers |
| :--- | :--- | :--- | :--- |
| NVIDIA from Vetra (F1) | E: VBF -> PTX text (lowest `.version`/`.target`); optional P: `ptxas -arch=sm_NN` verify/cubin | PTX (+ cubin per arch) | none; `ptxas` optional |
| NVIDIA from CUDA C++ (F2) | P: `nvcc -ptx -arch=compute_NN` (PTX) and/or `nvcc -cubin -arch=sm_NN` (or `-fatbin` for several), or `nvrtc` (device-only block: create program, compile, read PTX/CUBIN); or P: `clang -x cuda --cuda-device-only --cuda-gpu-arch=sm_NN -S` (PTX) | PTX, cubin, fatbin | `nvcc` or `nvrtc` or `clang`; `ptxas` for cubin |
| NVIDIA from Rust, Triton | P: rust flows (33.14) / Triton (33.13 mode B) produce PTX; or E (route b / mode A) then F1 | PTX | per row |
| AMD from Vetra (F1) | E: VBF -> GCN machine code -> HSACO (ELF, code object version of the pin, kernel descriptor and metadata) | HSACO | none |
| AMD from HIP / amdgcn (F2) | P: `hipcc --offload-arch=gfxNNN` (device-only output) or `clang --target=amdgcn-amd-amdhsa -mcpu=gfxNNN -c` (**real** for device-only, 32.3); the assembler form `-x assembler` (**real**) | HSACO ELF object (**real** `ELF ... AMD GPU architecture version 1`) | `hipcc` or `clang` |
| Intel and OpenCL from Vetra (F1) | E: VBF -> SPIR-V kernel flavour; P: `spirv_val`; optional P: `ocloc` (AOT) | SPIR-V (+ native zebin) | `spirv_val` (mandatory), `ocloc` optional |
| OpenCL C, SYCL (F2) | P: `clang --target=spirv64 -x cl` (**real** compile; validation step absent) or `llvm-spirv` path; `icpx -fsycl` | SPIR-V | per row |
| Vulkan from Vetra (F1) | E: VBF -> SPIR-V shader flavour (structured); P: `spirv_val` | SPIR-V | `spirv_val` |
| Vulkan from GLSL, HLSL, WGSL (F2/F3) | P: `glslang -V` / `dxc -spirv` / `naga`/`tint`; then `spirv_val` | SPIR-V | per row |
| WebGPU from Vetra (F1) | E: VBF -> WGSL text; P (optional validation): `naga`/`tint` validate | WGSL text | optional validator |
| Apple (F1 text, F2 finish) | E: VBF -> MSL text; P: `xcrun metal -c` then `xcrun metallib` | metallib | `metal_tool`, `metallib_tool` (macOS only) |
| DirectX (F1 text, F2 finish) | E: VBF -> HLSL text; P: `dxc -T cs_6_x` (+ validator signing on Windows) | DXIL container | `dxc`, validator |

## 35.2 Load and launch sequence (reuses the cross-vendor contract of the bootstrap document Section 4.1)

| Step | What happens | Class |
| :--- | :--- | :--- |
| 1 discovery | `__pipeline__` probes the device set and fills the `BackendCaps` of each device (vvm 30 Section 5): `isa_level` (sm number, gfx number, Xe generation, Apple family, shader model), flags (peer access, fp16, bf16, fp8, int8, tensor cores, atomics64, virtual memory, jit_ok, preempt, ecc), limits (`max_threads`, `shared_bytes`, `param_bytes`, wave width) | ASYNC (start only) |
| 2 selection | the loader chooses, per kernel, the module keyed `(function_hash, target_id, isa_level)`; precedence: exact native module for the device, else the portable module (PTX at a lower `compute_NN`, SPIR-V, WGSL, MSL needs native metallib), else `COMPILE` (F1 emitter) | SYNC-GATE (table lookup) |
| 3 verify and seal | `VERIFY` checks the sealing trailer and signature (`E9905`, `E9906`), pin of the producing provider, arch list, hash of the payload | ASYNC |
| 4 load | `COMPILE`/module load calls of Section 34.3 (`cuModuleLoadDataEx` with JIT options from the fixed table, `hipModuleLoadData`, `zeModuleCreate`, `clCreateProgramWithIL`, `vkCreateShaderModule` + `vkCreateComputePipelines`, `newLibraryWithData`, `CreateComputePipelineState`, `createShaderModule` + `createComputePipeline`); a refusal by the driver is `ERR_TRANSLATE_GPU_MODULE_LOAD` at build/probe and `E9907` at run time | ASYNC |
| 5 kernel handle | `cuModuleGetFunction`/`hipModuleGetFunction`/`zeKernelCreate`/`clCreateKernel`: **the name is a compile-time constant from `GPUM`** (PGX-2), the handle is cached in the module table | ASYNC |
| 6 validate launch | grid/block limits, shared bytes, parameter bytes, capability bits, version of every argument extent (`E9908`, `E9920`) | SYNC-GATE |
| 7 commit | the `LAUNCH` packet is committed to the ring slot; the driver call is made by the device layer's worker for that device | SYNC-GATE |
| 8 execute | stream/queue order; device runs | ASYNC |
| 9 completion | host function or event poller on the foreign-call ring; `status`, timestamps, counters in the completion packet; `$intr` raised, `$handle` resolved | ASYNC |

## 35.3 JIT policy

| Policy (`$jit`, a build property and a device-layer setting) | Meaning |
| :--- | :--- |
| `allow` (default for development) | portable modules (PTX, SPIR-V) are finalised by the driver on first use |
| `prefer_aot` | the build produces native modules for the pin's `arch` list; portable modules stay as fallback payloads |
| `deny` (release, `iOS`, hardened) | only native modules for the exact device; missing -> `ERR_TRANSLATE_GPU_JIT_DENIED` at build (when the arch is known) or `E9902` at run time |

PTX is forward compatible (the driver JIT finalises it for newer architectures); a cubin is compatible only within its major architecture family, and `a`/`f` targets are not forward compatible (bootstrap document Section 1.1). SPIR-V is always finalised by the vendor compiler (Level Zero, OpenCL, Vulkan); WGSL by the WebGPU implementation; MSL/DXIL are final only after the vendor tool. Driver-side binary caches (for example `CUDA_CACHE_*`, `MESA_SHADER_CACHE_*`, `VK_*`) are **inert environment strings** for the engine (MSX-7): it neither sets nor trusts them; the engine's cache is the one of Section 35.6.

## 35.4 Multi-architecture modules (fat modules)

| Rule | Text |
| :--- | :--- |
| content | one **portable** payload (lowest PTX, SPIR-V, WGSL) plus per-architecture native payloads listed by the pin `arch` row; stored as several `FPAY` rows sharing one `GPUM` kernel row (`arch` list in `GPUM`) |
| selection | exact `isa_level` match first; for NVIDIA a cubin of the same major family with `sm_x <= device` (never the reverse); PTX if the `.target` is not above the device; else `COMPILE` or refusal |
| `a`/`f` suffix | an `sm_90a` payload loads only on `sm_90a`-class hardware: recorded as `arch_exact` |
| size | `FPAY` limits of VBF 32 Section 12 (2^26 bytes per payload, 2^28 total); a fat module over the limit is split into several VBF modules (`ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED`) |

## 35.5 Streams, events, completion and the interrupt cycle

| Vetra concept | Realisation |
| :--- | :--- |
| `$tc` lane `$p0`, `$p1`, `$p2` (vvm 32) | one stream/queue per lane per device (`cuStreamCreate` with priorities, HSA queues, Level Zero immediate command lists, Vulkan queue families, Metal command queues): priorities map to lane order |
| `FENCE`, dependency edges | stream wait on event; a fence between two queues = event record + wait; cross-device fences use timeline semaphores or shared events (only where the API allows; else the dependency is mediated by the host `__pipeline__` completion) |
| completion | an asynchronous callback or a poller on the **foreign-call ring** (Section 17.1): the callback does the minimum (pushes the completion packet, `q_done`) and the Ring-0 `__pipeline__` bottom half performs the `$intr`; the interrupt cycle of the engine is therefore identical for CPU and GPU work items (`__pipeline__` slot commit = the only SYNC-GATE besides the launch descriptor check) |
| blocking waits | `cuStreamSynchronize`, `cuCtxSynchronize`, `hipDeviceSynchronize`, `clFinish`, `vkQueueWaitIdle`, `[commandBuffer waitUntilCompleted]`, `ID3D12Fence` blocking waits: **never** called from a Ring-0 thread or a worker; refused in blocks; a unit that needs the value awaits the `$handle` |
| cancellation | cooperative (vvm 33 Section 7): a device-visible cancel word polled by long kernels at a safe point; since most GPUs cannot preempt, `E9909`/`E9910` cannot interrupt a running kernel: the 50 ms slice rule needs a measured per-device limit (vvm gap UC-09, unchanged) |

## 35.6 Cache keys (add-only to Section 22.8 and 1.3)

The key of a GPU module entry is the SHA-256 over: the block or kernel text hash (or the VBF function hash), `lang_id`, `$dialect`, the **target and architecture list**, the emission profile and numerics mode (`fast`/`reproducible`/`exact`) and the `fmad`/`ftz`/contraction flags, the pin digest of every provider used (including `ptxas`, `spirv_val`, `ocloc`), the `.vemt` table hash of the target, the `GPUM` limits (max registers, launch bounds, dynamic shared bytes policy) and the engine release. The driver and its JIT version are **not** in the key (the key names the artifact, not its later finalisation); the device layer's own native-binary cache keys additionally include `isa_level` and the driver version string reported by the provider row, so a driver update invalidates native results, never the sealed portable payload.

## 35.7 Errors along the path

Translation-time failures are `PolyglotError` (Section 38.3). Run-time failures are `UnifiedComputeError` (vvm 33 Section 10). The mapping when both apply (the same event seen at build and at run time):

| Event | Build / probe | Run time |
| :--- | :--- | :--- |
| provider missing | `ERR_TRANSLATE_FRONTEND_MISSING` | not applicable (no provider at run time unless the policy allows run-time `COMPILE` with a pinned provider: then `E9907`) |
| architecture not supported by a module | `ERR_TRANSLATE_GPU_PAYLOAD_ARCH_MISMATCH` | `E9902`/`E9928` |
| driver rejects the module | `ERR_TRANSLATE_GPU_MODULE_LOAD` | `E9907` |
| launch configuration invalid | `ERR_TRANSLATE_GPU_LAUNCH_CONFIG` | `E9908` |
| device capability bit missing | `ERR_TRANSLATE_GPU_CAPABILITY_BIT` | `E9902` |
| device memory exhausted | - | `E9904` |
| device lost | - | `E9903` |
| module unsigned or tampered | - | `E9905`, `E9906` |
| a GPU-language kernel with **no** matching module and no emitter | `ERR_TRANSLATE_GPU_FLOW_FALLBACK_REFUSED` | `E9921` (no placement) |

## 35.8 Fallback: what the scheduler may do and what the engine may not

vvm 32 Section 9 allows **placement** fallbacks (device absent, lowered body missing, OOM) and reports them with `E9926`. This part keeps them and adds three **translation** rules so that the presence rule stays intact:

1. A Vetra function that exists as VBF always has the portable body; if no device module can be built or loaded, the scheduler may run it on the CPU rows (as vvm 32 Section 9 says) and reports `E9926`. The **translational engine** never produces that CPU body from foreign GPU text by itself unless the block carries `$cpu_ok: true` (the kernel lowered at L1 to VBF, which can run on the CPU interpreter or JIT).
2. A kernel that exists only as a **sealed L3 payload** (hand-written PTX with `wgmma`, MSL with `simdgroup_matrix`, a vendor intrinsic) has **no CPU body**: with no matching device it is `E9921`, never a silent CPU run and never an emulation.
3. No provider substitution: a CUDA block pinned to `nvcc` is not rebuilt with `clang`, a HIP block is not rebuilt as CUDA, a SPIR-V kernel is not retargeted to PTX (`ERR_TRANSLATE_GPU_FLOW_FALLBACK_REFUSED`).

---

# 36. DEVICE MEMORY MODEL MAPPING TO `$vmem`

The memory design is [`../platform/vvm/31-unified-compute-and-memory-model.md`](../platform/vvm/31-unified-compute-and-memory-model.md) (one address plane, extents, replicas, residency owner, MSI-like directory in `__vetragot__`) over the six canonical tiers of [`memory-safety.md`](memory-safety.md) (`$tier0_cache` .. `$tier5_storage`). This part states how each GPU language's memory objects correspond to them. **No GPU language object is ever a `$vmem` owner by itself**: user code holds only the logical `$vmem` index; device pointers exist inside sealed launch packets (vvm 31 Section 1).

## 36.1 Address spaces and tiers

| Vetra space (33.0) | `$vmem` tier | CUDA / PTX | HIP / AMDGCN | OpenCL C | SPIR-V storage class | WGSL | MSL | HLSL | Triton |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `global` | `$tier1_vram` (per device ordinal; aliases `$tier2_dram` on unified rows) | `__device__` / `.global` | global (`global_*`) | `__global` | `CrossWorkgroup` (kernel), `StorageBuffer`/`PhysicalStorageBuffer` (shader) | `var<storage>` | `device` | `RWStructuredBuffer`, `RWByteAddressBuffer` | pointer arguments |
| `shared` | `$tier0_cache` (explicit scratchpad: shared memory / LDS / SLM / threadgroup memory) | `__shared__` / `.shared::cta` (`.shared::cluster` distributed) | `__shared__` (LDS, `ds_*`) | `__local` | `Workgroup` | `var<workgroup>` | `threadgroup` | `groupshared` | implicit (compiler-managed) |
| `local` (private) | `$tier0_cache` (registers) spilling to `$tier1_vram` (local memory) | `.reg`, `.local` | VGPR/SGPR, scratch | `__private` | `Function`, `Private` | `var<private>`, `var<function>` | `thread` | locals | implicit |
| `constant` | read-only `$tier1_vram` (constant cache) | `__constant__` / `.const` (64 KiB limit class) | constant (`s_load`), `__constant__` | `__constant` | `UniformConstant`, `Uniform` | `var<uniform>` | `constant` | `cbuffer` | scalar arguments |
| `param` | launch packet argument words | `.param` | kernarg segment | kernel arguments | function parameters / push constants | uniforms/override | `[[buffer]]`/by-value constants | root constants | arguments |
| `generic` | none (a cast space) | generic pointers (`cvta`) | flat | `__generic` | `Generic` | none | none | none | none |
| pinned host | `$tier2_dram` marked `pinned` | `cuMemHostAlloc` | `hipHostMalloc` | `CL_MEM_ALLOC_HOST_PTR`, SVM | host-visible+coherent memory types | mapped buffers | `storageModeShared` | upload/readback heaps | n/a |

The tier **numbers do not change** (memory-safety Section 1.3: six canonical tiers; GPU "VRAM" is `$tier1_vram`, GPU shared/L2 is `$tier0_cache`); `$tier1_vram` is per device ordinal (`$tier1_vram.0`, `.1`, vvm 31 Section 2).

## 36.2 Unified, managed, pinned, peer, virtual and migrated memory

| Mechanism | API forms | Vetra rule |
| :--- | :--- | :--- |
| host pinned (page-locked, device mapped) | `cuMemHostAlloc`, `hipHostMalloc`, `zeMemAllocHost`, Vulkan `HOST_VISIBLE|HOST_COHERENT`, Metal shared | the **staging pool** of `$tier2_dram` marked `pinned` (vvm 31 Section 2); DMA and zero-copy reads at link speed; allocated in bulk by `MAP`, never per launch |
| unified / managed (one pointer, driver migrates pages) | `cuMemAllocManaged`/`__managed__`, `hipMallocManaged`, `zeMemAllocShared`, SYCL `malloc_shared`, OpenCL fine-grain SVM, Metal shared on unified memory | allowed **only on rows whose descriptor says `unified_managed` or `unified`**; the default is **driver migration off** (vvm 31 Section 9: residency is authoritative in `__vetragot__`); `HINT` uses `cuMemAdvise`/`cuMemPrefetchAsync` and the Level Zero/HIP equivalents only as *hints consistent with the directory*; **page-fault driven migration is never relied on for correctness or for secret data** |
| unified hardware (Apple silicon, MI300-class APU, GH200-class) | one physical pool | `$tier1_vram` aliases `$tier2_dram`; the protocol collapses to ownership tokens plus cache maintenance (vvm 31 Section 3 rule d): no copies |
| peer-to-peer | `cuCtxEnablePeerAccess`/`cuDeviceCanAccessPeer`, `cuMemcpyPeerAsync`; HIP equivalents; Level Zero `zeDeviceCanAccessPeer` | `peer_access` flag of `BackendCaps`; `COPY kind peer`; no flag -> staged through `$tier2_dram` (two copies) and the placement cost model prices it (vvm 32 Section 2) |
| virtual memory management (reserve/map/set access) | `cuMemCreate`/`cuMemMap`/`cuMemSetAccess`, `hipMemCreate`, `zeVirtualMem*`, Vulkan sparse | `virtual_memory` capability bit; used for `$vmem` growable extents and for compression frames; a mapping is released only with `UNMAP` (+ zeroize) |
| page migration between tiers (memory-safety `page_migrate`) | `COPY` + the DMA/copy engine (`async_copy_engine` bit) | source stays authoritative until the completing fence (vvm 31 Section 3 rule b) |
| GPUDirect Storage / RDMA | vendor APIs (cuFile, `hsa_amd_*`) | `$tier5_storage` DMA into `$tier1_vram`, bounded by the rules of the bootstrap document Section 4.5 and Section 1.8; capability-gated |
| device-to-device over network | not a GPU-language feature | swarm/dcompute engine rows (vvm gap UC-15) |

## 36.3 Ownership, coherence and the language views

| Rule | Text |
| :--- | :--- |
| views, not owners | a kernel parameter of pointer type is a **view** of an extent with an access mode (read, write, read-write) and a version; two writable views of overlapping ranges are rejected before launch (`E9917`); a kernel that assumes `restrict` aliasing gets it only when the packet proves disjointness |
| residency check | a launch whose argument extents are not in a state that permits the access on that device (vvm 31 Section 2 table) is `E9916`; the scheduler issues the `COPY`/`MAP` first (async dependencies) |
| language-owned allocations | `cudaMalloc`, `malloc_device`, `clCreateBuffer`, `MTLBuffer`, `createBuffer` made by foreign host code are **adopted** into `$vmem` extents at block exit (as `malloc` memory is adopted in 26.1.3) or the block is refused; SYCL buffers and accessors never own (33.7.1) |
| zero on free | extents allocated with `$zero_on_free` are zero-filled before release: on the device by a fill kernel/`cuMemsetD8Async`-class call before `cuMemFreeAsync` (the zeroize job of `UNMAP`, `E9925` on failure) |
| secret material | secret-tagged extents (memory-safety Section 1.3.1 permission matrix) are **never** placed in managed/unified memory that migrates, never in `$tier4_zram`, never in driver-visible shared host caches without the secure region rule; on GPUs they may live in `$tier1_vram` only where the target row has the secure-region capability, else the placement is refused (`E9902` or `E9921`); registers and shared memory are cleared by the kernel epilogue the emitter adds for `$secret` parameters (a `dev_clear_shared` step) because the hardware does not zero shared memory between blocks |
| alignment and size | device allocation alignment is the larger of the type alignment and the row's `page_bytes`/`tile_bytes`; vector loads need natural alignment (a 16-byte `ld.global.v4` on a 4-byte-aligned pointer faults or mis-reads): the emitter checks alignment from `FTYP`/`fdevptr` and degrades to scalar accesses; TMA, `cp.async.bulk` and swizzled tiles need the alignments of the bootstrap document Section 1.3 |

## 36.4 Memory consistency: fences, scopes and ordering

The VBF memory flags (acquire, release, acq_rel, seq_cst, volatile, scope) are mapped per target. The **scope operand** is carried by the extension of the VBF atomic/fence flags that this part proposes (open question OQ-G4, Section 38.8: VBF 27 has the orderings; the explicit scope byte is not yet assigned). Scopes: `thread`, `warp` (subgroup), `block` (workgroup), `cluster`, `device`, `system` (host and all devices).

| Vetra scope | PTX | CUDA C++ | HIP / AMDGCN | OpenCL C | SPIR-V (`Scope`) | MSL | HLSL | WGSL |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| warp/subgroup | `.cta` with `bar.warp.sync` | `__syncwarp` | wave `s_waitcnt` + implicit | `sub_group_barrier` | `Subgroup` | `simdgroup_barrier` | `WaveActive*` (implicit) | subgroup ops (extension) |
| block | `fence.acq_rel.cta`, `bar.sync` | `__threadfence_block`, `__syncthreads` | `__builtin_amdgcn_fence(..., "workgroup")`, `s_barrier` | `mem_fence(CLK_LOCAL_MEM_FENCE)`, `barrier` | `Workgroup` | `threadgroup_barrier(mem_flags::mem_threadgroup)` | `GroupMemoryBarrierWithGroupSync` | `workgroupBarrier()` |
| cluster | `fence.acq_rel.cluster`, `barrier.cluster` | `cluster.sync()` (cooperative groups) | none (capability absent) | none | none | none | none | none |
| device | `fence.acq_rel.gpu` / `fence.sc.gpu` (legacy alias `membar.gl`) | `__threadfence` | `fence ... "agent"` | `atomic_work_item_fence(..., memory_scope_device)` | `Device` (Vulkan memory model) | `atomic_thread_fence(mem_flags::mem_device, ..., thread_scope_device)` | `DeviceMemoryBarrier` | **none** (split the dispatch) |
| system | `fence.acq_rel.sys` / `fence.sc.sys` | `__threadfence_system` | `fence ... "system"` | `memory_scope_all_svm_devices` | `CrossDevice` | thread_scope_system where supported | `AllMemoryBarrier` (+ UAV barriers) | none |

Rules: (1) a language that cannot express a requested (order, scope) pair refuses with `ERR_TRANSLATE_GPU_MEMORY_MODEL` (WGSL acquire/release, a device-scope fence in WGSL, cluster scope off NVIDIA `sm_90+`); **no silent strengthening or weakening** except strengthening to a documented superset where the table says so (a block barrier also fences shared memory); (2) acquire/release loads and stores need the target's native forms where present (`ld.acquire`, `st.release` in PTX); otherwise a fence pair is emitted and the form is marked `fence_pair` in `GPUM`; (3) a **proxy fence** (`fence.proxy.async`) is required between generic-proxy shared writes and asynchronous copy/TMA/`wgmma` reads (bootstrap document Section 1.2): the emitter inserts it, a hand-written PTX payload is checked by the PTX reader for its absence (`ERR_TRANSLATE_GPU_MEMORY_MODEL`); (4) the host-device fence of the coherence protocol (vvm 31 Section 3) is **the stream/event order**, not an in-kernel fence.

## 36.5 Atomics

| Operation class | PTX/CUDA | HIP/AMDGCN | OpenCL C | SPIR-V | WGSL | MSL | HLSL | Rule |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 32-bit integer add/min/max/and/or/xor/exch/cas | yes | yes | yes | yes | yes (`i32`, `u32`, relaxed) | yes | yes | all targets: `atomic.*` |
| 64-bit integer | yes (capability) | yes | extension (`cl_khr_int64_*atomics`) | `Int64Atomics` capability | **no** | capability by family (check spec table) | SM 6.6 | `atomics64` capability bit (vvm 30 Section 5 bit 8) |
| float32 add | yes | yes (hardware by arch; the unsafe-fp-atomics option is **never** set) | extension | `AtomicFloat32AddEXT` capability | **no** | by family (check spec table) | SM 6.x capability | allowed in `fast` only; **not** in `reproducible`/`exact` (order dependent rounding) |
| float64 add | yes (`sm_60+`) | by arch | extension | `AtomicFloat64AddEXT` | **no** | **no** | capability | same |
| integer add as a reduction | yes | yes | yes | yes | yes | yes | yes | **order independent**: allowed in `exact` mode (integer addition is associative, vvm 40 Section 8) |
| `cas` loops | yes | yes | yes | yes | `atomicCompareExchangeWeak` | yes | yes | a CAS loop result is order dependent when used for a float: same rule as float add |

## 36.6 Cache control

| Hint (`dev_cache_hint`) | PTX | AMDGCN | SPIR-V | CUDA C++ | Others |
| :--- | :--- | :--- | :--- | :--- | :--- |
| cache at all levels / global only / streaming / last use | `ld.global.ca` / `.cg` / `.cs` / `.lu`; `st.global.wb` / `.cg` / `.cs` / `.wt` | cache-policy bits on `global_load`/`global_store` (`glc`, `slc`, `dlc` on older generations, `th`/`scope` fields on `gfx12`) | memory access `Nontemporal`, `Volatile` | `__ldcg`, `__ldcs`, `__ldlu`, `__stcg`, `__stcs`, `__stwt` | OpenCL, WGSL, MSL, HLSL: no portable control (hint ignored and recorded `unsupported_hint`, never an error unless `strict`) |
| prefetch | `prefetch.global.L1/L2`, `cp.async` family | `s_prefetch` family where present | none | `__prefetch_*` family | none |
| L2 persistence / eviction priority | `createpolicy.fractional.L2::evict_first`, `.L2::cache_hint` operands | none | none | access policy window (runtime API attribute) | none |
| uncached/volatile | `ld.volatile`, `ld.relaxed.sys` | `glc slc` / system scope | `Volatile` | `volatile` | `volatile` (OpenCL/MSL) |

Rule: cache hints are **performance hints that never change results**; a hint that would change visibility semantics (volatile, system scope) is a memory flag (Section 36.4), not a cache hint.

## 36.7 Bounds and robustness

GPUs have no portable hardware bounds trap on global memory. Vetra's rule (memory-safety MSX family): the **VBF lowering inserts `bounds`/`trap.if`** for accesses through extents with a known length (L1), the launch layer rejects argument ranges outside an extent (`E9918`), and robust-access modes of the APIs (Vulkan `robustBufferAccess`/`robustness2`, WebGPU's guaranteed clamping) are **additional** and requested when available. Out-of-bounds in a sealed L3 payload cannot be checked by the engine: the payload runs with the device's protection domain only, and its kernel row records `bounds_unchecked` (policy may refuse such payloads in `--untrusted` builds: `ERR_TRANSLATE_SANDBOX_REQUIRED`).

---

# 37. EXECUTION MODEL, SCHEDULING HOOK AND NUMERICS

## 37.1 Execution hierarchy mapping

| Level | CUDA/PTX | HIP/AMD | OpenCL | SPIR-V | WGSL | MSL | HLSL | Triton | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| thread | thread | work-item (lane) | work-item | invocation | invocation | thread | thread | (hidden) | one `$par_for` index (default) |
| lockstep unit | warp (32) | wavefront (64 on GCN/CDNA; 32 or 64 on RDNA) | sub-group (device defined) | subgroup | subgroup (extension) | SIMD-group (32 on Apple GPUs) | wave (device defined, range) | (hidden) | `$warp` scope |
| block | CTA (thread block, up to 1024 threads) | work-group | work-group | workgroup | workgroup | threadgroup | thread group | program | `$block` scope |
| cluster | cluster (`sm_90+`, distributed shared memory) | none | none | none | none | none | none | cluster dims metadata | `$cluster` scope (capability) |
| grid | grid | grid | NDRange | dispatch | dispatch | grid of threadgroups | dispatch | launch grid | `$global`: **kernel boundary** |

The lockstep unit width is a **constant of the target row** (`lanes_per_unit` of `BackendCaps`, vvm 30 Section 5), never a runtime value in emitted code; code that bakes `32` (a CUDA habit) onto a 64-wide target is `ERR_TRANSLATE_GPU_CAPABILITY_BIT`.

## 37.2 The common device intrinsic set `dev_*` (closed table)

Every language builtin of Part 33 maps to one of these; they are COMPUTE-class natives of the **GPU domain** (device code only), namespace id `0x47505501` (**PENDING R15-POLY-10**; not in the range `0x46525401..3F` of the per-language namespaces, so no clash). `rt_id` values are the ordinals below (closed, compiled in).

| `rt_id` | Name | Signature | Maps (examples) |
| :-: | :--- | :--- | :--- |
| 1 | `dev_thread_idx` | `(axis u8) -> u32` | `threadIdx.x`, `%tid.x`, `get_local_id`, `LocalInvocationId`, `thread_position_in_threadgroup` |
| 2 | `dev_block_idx` | `(axis) -> u32` | `blockIdx`, `%ctaid`, `get_group_id`, `WorkgroupId`, `threadgroup_position_in_grid`, `SV_GroupID` |
| 3 | `dev_block_dim` | `(axis) -> u32` | `blockDim`, `%ntid`, `get_local_size`, `WorkgroupSize`, `threads_per_threadgroup` |
| 4 | `dev_grid_dim` | `(axis) -> u32` | `gridDim`, `%nctaid`, `get_num_groups`, `NumWorkgroups` |
| 5 | `dev_global_idx` | `(axis) -> u32/u64` | derived: `blockIdx*blockDim+threadIdx`, `get_global_id`, `GlobalInvocationId`, `SV_DispatchThreadID`; width follows the target |
| 6 | `dev_lane_id` | `() -> u32` | `%laneid`, `thread_index_in_simdgroup`, `SubgroupLocalInvocationId`, `WaveGetLaneIndex` |
| 7 | `dev_barrier` | `(scope u8)` | `bar.sync`, `__syncthreads`, `s_barrier`, `barrier`, `OpControlBarrier`, `workgroupBarrier`, `threadgroup_barrier` |
| 8 | `dev_fence` | `(scope u8, order u8)` | Section 36.4 |
| 9 | `dev_shfl` | `(kind u8, value, lane/delta, width)` | `shfl.sync`, `__shfl_*`, `sub_group_*`, `OpGroupNonUniformShuffle*`, `simd_shuffle*`, `WaveReadLaneAt` |
| 10 | `dev_vote` | `(kind u8, pred) -> u32/bool` | `vote.sync`, `__ballot_sync`, `sub_group_ballot`, `OpGroupNonUniformBallot`, `simd_ballot`, `WaveActiveBallot` |
| 11 | `dev_reduce` | `(op u8, scope u8, value)` | `redux.sync`, `__reduce_*_sync`, `work_group_reduce_*`, `OpGroupNonUniform*Arithmetic`, `simd_sum`, `WaveActiveSum` |
| 12 | `dev_cache_hint` | `(kind u8)` | Section 36.6 |
| 13 | `dev_clock` | `() -> u64` | `%clock64`, `clock64()`, `s_memtime`: **non-deterministic**, refused in `reproducible`/`exact` |
| 14 | `dev_trap` | `(reason u8)` | `trap`, `__trap()`, `s_trap`, `OpKill`-free abort path |
| 15 | `dev_tile_mma` | `(shape id, a, b, c)` | the matrix-core helper (`mma.sync`, `v_mfma_*`, `v_wmma_*`, `dpas`, `simdgroup_multiply_accumulate`): shape ids from vvm 30 Section 6 `shape.tbl` |
| 16 | `dev_clear_shared` | `(bytes)` | epilogue clearing for secret parameters (36.3) |

Atomic operations are VBF `atomic.*` operations (feature `ATOMIC`), not `dev_*` entries; their scope operand is OQ-G4.

## 37.3 Mapping to Vetra parallel constructs and the interrupt cycle

| Vetra | GPU realisation |
| :--- | :--- |
| `$par_for` | kernel over the index space (34.4) |
| `$routine`, `$worker_pool` (host) | host-side only; they **submit** kernels; no GPU thread is a routine |
| `$pl` pipeline | kernels per stage in one lane (stream); stage buffers are extents with versions (vvm 31 Section 7) |
| `$stmac` state machines | host side; a device kernel is a **leaf** of a state (one transition = one launch) |
| `__pipeline__` ring | launch commit; the GPU command ring (GPFIFO, AQL queue, command list) is **behind** the Ring-0 ring, not exposed; the Ring-0 slot commit is the only SYNC-GATE |
| interrupt cycle (`$intr`) | device completion -> completion packet -> `q_done` -> bottom half -> `$intr` -> `$handle` resolved (Section 35.5) |
| cooperative groups / grid-wide sync | `$global` barrier = **kernel boundary** by default; a grid-wide sync **inside** a kernel (`grid_group::sync`, cooperative launch) is allowed only with the cooperative-launch capability and a co-residency check at launch (all blocks must be resident: grid size <= occupancy limit); otherwise `ERR_TRANSLATE_GPU_LAUNCH_CONFIG` |
| persistent kernels, device-side queues | not in this version (a kernel that polls a queue forever defeats cancellation and the 50 ms slice rule): `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` |
| warp specialisation, producer/consumer warps (`mbarrier`, TMA) | L3 payload or the tile helpers; never expressed through VBF L1 |

Barrier correctness rule (language independent): a barrier may be reached only by **all threads of its scope** (block barrier: every thread of the block; subgroup operations: every active thread named by the mask); the emitter refuses a barrier under a condition it cannot prove uniform (`ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN`), because divergent barriers are undefined on several targets and hang on others.

## 37.4 The unified scheduling hook (vvm 30 to 35)

A GPU-language block or a Vetra `$par_for` becomes one `WorkNode` of kind `kernel` (vvm 32 Section 1). The hook has five points; each uses an existing field and **invents no packet**.

| Point | Field / command | Rule |
| :--- | :--- | :--- |
| declare | `GPUM` row (Section 38.2) | name hash, module payload indices per `(target_id, isa_level)`, launch bounds, shared bytes, binding table, numerics mode, `cpu_ok`, `bounds_unchecked`, class bits |
| classify | `class` annotation bits (`data_parallel`, `compute_bound`, `matmul`, ...) | written by the compiler for Vetra code; for a foreign kernel taken from `GPUM` (`class` may be declared in the block property `$class`) |
| place | `hint` `@place(gpu|cpu|any|device=n)` (strict form `E9921`) and the feasibility filter (vvm 32 Section 4 step 2: capability flags, memory fit, determinism mode, **sealed kernel present or compilable**) | a kernel is *feasible* on a device iff `GPUM` lists a payload for its target and architecture or an F1 emitter can build one from a VBF body (a sealed L3 payload without a match is **infeasible**, never emulated) |
| lower | `COMPILE` (vvm 33 op `0x0B`) | runs the F1 emitter (and optional pinned providers only if the build policy allows them at run time: default no, Section 32.4) |
| execute | `LAUNCH` with extent triples; `FENCE`, `COPY` as needed | exactly the packets of vvm 33 Section 4 |

Cross-target contract (vvm 30 Section 6): one portable body per function and one lowered body per `(function_hash, target_id, isa_level)`; for a foreign GPU kernel the **sealed payload is the lowered body** and the portable body exists only if the kernel lowered at L1 (`cpu_ok`). DCVBF keeps the portable body and the foreign text records (Part 38.2), so any target can be re-materialised later (VBF 15).

## 37.5 Numerics and determinism

The three modes of vvm 32 Section 11 are `fast` (default), `reproducible` and `exact`. Rules for GPU languages (a build property `$determinism`, default `fast`; PENDING syntax UC-04 unchanged):

| Topic | `fast` | `reproducible` | `exact` |
| :--- | :--- | :--- | :--- |
| scope | any legal order | bit-identical on the **same device model** and driver family | bit-identical on **any** device and equal to the CPU reference kernel |
| allowed numeric types | all | all | **integers only** on the normative path (the rule of vvm 40: "the normative numerics are integer only"; no hardware floating point) |
| float contraction (`fma` formation) | allowed | **off**: `nvcc --fmad=false`, `clang -ffp-contract=off`, OpenCL `-cl-mad-enable` unset, `precise` in HLSL, MSL precise math mode; `fma` only where the source writes it | n/a |
| approximate instructions (`.approx`, `rcp.approx`, `native_*`, `__sinf`, `__expf`, `fast::`, `half_*`, `rsqrt`-class, MSL default fast math) | allowed | **refused** (`ERR_TRANSLATE_GPU_NUMERICS_MODE`) | refused |
| flush to zero (`.ftz`, `-ftz`, `-cl-denorms-are-zero`, `-fgpu-flush-denormals-to-zero`) | allowed | refused unless the row says the device has no denormal support and the mode records `ftz_forced` | n/a |
| division, square root | any | IEEE-compliant forms (`div.rn`, `sqrt.rn`; `-prec-div=true -prec-sqrt=true` class options; OpenCL `-cl-fp32-correctly-rounded-divide-sqrt`) | n/a |
| transcendental library functions (`sin`, `exp`, `log`, `pow`) | vendor library (`libdevice`, `ocml`, `OpenCL.std`, Metal precise) | **only** with the pinned library version recorded; results are **not** bit-comparable across vendors | refused (integer kernels do not use them) |
| float atomics | allowed | **refused** (order dependent) | refused |
| reductions | any tree, atomics allowed | **fixed tree** from VBF (shape independent of thread count and grid), no float atomics, fixed tile shapes and grid, fixed placement from the decision log, single stream order for dependent items | integer reduction: any order is bit-identical (associativity), so atomics are allowed for integer add; the accumulator width is enough for the proven bound (vvm 40 Section 8: `i128` accumulator for the default weights: on a GPU **two or more 64-bit limbs with explicit carry** or four 32-bit limbs, never a float accumulator) |
| NaN | payload not preserved; canonical quiet NaN on conversion between targets | same | not produced |
| denormals, signed zeros | per IEEE where the device supports | same | not relevant |
| cross-vendor float equality | **never promised**; golden tests use ULP or relative tolerance (bootstrap document Section 4.2) | not promised across vendors (promised on one device model) | exact integers only |

Exact integer kernels (the vvm 40 class): the integer sum of products `acc = sum W[o][i] * a_i` is computed by integer multiply-add in `i32`/`i64` limbs per thread, then summed by an integer tree or integer atomics; the **shift-round step** `rne_shr` is implemented with shifts, adds and masks (no float); results equal the CPU reference bit for bit on every target in the table. WGSL (no 64-bit), Metal (no `double` but `ulong` exists) and all other targets can host these kernels; limb emulation on WGSL uses the `u32` pair shims of 33.10. The `exact` GPU kernel is **certified** by running the conformance corpus of vvm 40 Section 14 against each target row (open: UC-10 certification stays an owner item).

Mode violation detection: the emitter checks every instruction against the mode before emission (`ERR_TRANSLATE_GPU_NUMERICS_MODE` with the instruction and target); at run time a mode that the device cannot honour is `E9922` (vvm 33). A hand-written payload (L3) in `reproducible`/`exact` mode is scanned by the PTX/SPIR-V/AMDGCN reader for forbidden instructions; unscannable payloads (MSL/DXIL binaries) carry the mode declared by the block and are **not** accepted in `exact` mode.

---

# 38. VBF AND DCVBF ITEMS, ERROR CODES, SECURITY, SOURCES AND OPEN QUESTIONS

## 38.1 Number allocation and clash check (add-only; nothing existing is renumbered)

| Item | Value claimed | Free before? | Evidence of the check |
| :--- | :--- | :-: | :--- |
| `lang_id` | `19` to `32` (GPU languages, Section 31.3) | yes (`19..63` reserved for extended languages, VBF 32 Section 2.1) | no other document assigns `19..63` (searched the `docs/` tree); `33..63` stay reserved |
| `tool_id` | `23` to `51` (Section 32.2) | yes (`23..127` reserved, VBF 32 Section 2.2) | none assigned elsewhere; `52..127` stay reserved |
| native namespace ids | `0x46525400 + lang_id` for 19..32 = `0x46525413..0x46525420` | yes (inside the reserved `0x46525401..0x4652543F`) | by construction |
| native namespace of the common device intrinsics | `0x47505501` | yes | the prefix `0x4750` (`GP`) is not used by VBF 32 or the vvm set |
| VBF section kind | `21` `GPUM` (core, required with `GPUX`) | yes (kinds `21..30` are "reserved core, assigned by later minors", VBF 3 Section 5) | kinds `17..20` PGLM..FPAY, `31..47` assigned elsewhere; `22..30` stay reserved |
| VBF required feature bit | `19` `GPUX` (device payloads and device sections present) | yes (bits `19..31` reserved, VBF 3 Section 7.2) | bit `18` is `POLY`; `GPUX` **implies `POLY`** (both bits are set together: the manifest is `PGLM`) |
| VBF extension opcodes | **none claimed**. The range `1E9..1FF` is "free (assigned to this family by later minors)" in the math document (VBF 29) and `1F0..1F4` were already taken by VBF 32 for `POLY`: this part avoids a third claimant. Device work is expressed by `NATIVE` imports (`frt_*`, `dev_*`) and the existing operation set | - | opcode table check |
| `FPAY` kinds | `8` ptx text, `9` cubin, `10` spirv words, `11` hsaco, `12` msl source, `13` metallib, `14` dxil container, `15` wgsl text | yes (kinds `0..7` used, `u8` field) | VBF 32 Section 6 |
| `FTYP` `fkind` | `16` `fdevptr`, `17` `fdevview` | yes (`1..15` used) | VBF 32 Section 4 |
| `PGLM` flags | bit `3` `HAS_GPU` | yes (bits `3..7` zero) | VBF 32 Section 3 |
| verifier rules | `V19.37` to `V19.44` | yes (check 19 has `V19.01..V19.36`) | VBF 32 Section 11 |
| DCVBF kinds, bits, text segments | **none**: GPU languages reuse `RFBL` (68), `RFMP` (69), `RFNM` (70), `RFRC` (71) and bits `4096..32768` | - | no clash possible |
| DCVBF construct codes | `lang_id` high byte `0x13..0x20` with items `0x20..0x27` | yes (language items `0x20+` are per language, DCVBF 24 Section 8) | no existing language uses `lang_id` 19 to 32 |
| error enum and band | `GpuTranslateError`, `E1-1100..E1-1139` (Section 38.3) | yes (slot of `PolyglotError` is `E1-1000..E1-1079`; the first free 100-aligned block is `E1-1100`) | Section 28.5 slot rule |

Pending convention ids introduced (add-only to Section 28.6): **R15-POLY-09** (`lang_id` 19..32, `tool_id` 23..51), **R15-POLY-10** (VBF kind 21 `GPUM`, feature `GPUX`, `FPAY` kinds 8..15, `fkind` 16 and 17, `PGLM` flag bit 3, namespace `0x47505501`, rules `V19.37..V19.44`), **R15-POLY-11** (`GpuTranslateError` band).

## 38.2 The `GPUM` section (kind 21), `fdevptr` and `fdevview`, device payload rows

**`GPUM` (kind 21)**, core, required when `GPUX` is set, exactly one per module, requires `PGLM`. Payload (all `ULEB` unless a width is given):

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `version` | `u8` | `1` |
| `nkernels` | `ULEB` | 1 to `2^16` |
| kernel rows | strictly ascending by `uid` | below |

Kernel row: `uid` (delta coded; an entity of kind function in a `PGLM` block range, at least level L0 `abi_stub`: **a payload-only kernel still has an entity** whose signature is its stub); `kflags` `u16` (bit 0 `CPU_OK` the kernel also exists as a lowered VBF body, bit 1 `BOUNDS_UNCHECKED`, bit 2 `COOP_LAUNCH`, bit 3 `USES_CLUSTER`, bit 4 `SECRET_PARAMS`, bit 5 `DYN_SHARED`, bits 6 to 15 zero); `numerics` `u8` (`0` fast, `1` reproducible, `2` exact); `class_bits` (the annotation bits of vvm 32 Section 1); `rank` `u8` (1 to 3); `block_hint` 3 values (0 = any); `reqd_block` `u8` (1 = the block size is fixed by the source); `shared_static`; `max_regs` (0 none); `min_blocks`; `nparams` (at most 255); parameter rows: `kind` `u8` (`0` scalar, `1` view read, `2` view write, `3` view read-write, `4` by-value struct), `type_id`, `space` `u8`, `align`; `nbind` and binding rows (`set`, `binding`, `param index`) for the shader flavour; `npay` (at most 16) and payload rows: `fpay_index`, `target_id` (the `BackendTargetId` of vvm 30 Section 1, `0` portable), `isa_level` (sm number, gfx number, Xe generation, shader model times ten, SPIR-V version code, `0` portable), `arch_exact` `u8`, `fmt` `u8` (the `FPAY` kind), `isa_ver` `u16` (PTX `.version` major times ten plus minor, SPIR-V version word high half, or zero).

**`FTYP` `fkind` 16 `fdevptr`:** `space` `u8` (`0` generic, `1` global, `2` shared, `3` local, `4` constant, `5` param), `elem` (type id), `align`, `access` `u8` (`0` read-write, `1` read-only, `2` write-only); lowers to `ptr` tier `1` (spaces `2`/`3`: tier `0`). **`fkind` 17 `fdevview`:** `elem`, `rank` `u8` (1 to 3), `layout` `u8` (`0` contiguous, `1` strided); lowers to `struct { u64 extent_id, u64 offset, u64 length }` (the view the launch layer turns into an extent triple).

**Verifier rules `V19.37` to `V19.44`** (each failure is `ERR_INTERP_BYTECODE_VERIFY` with a `GpuTranslateError` cause where one exists):

| Rule | Check | Cause |
| :--- | :--- | :--- |
| V19.37 | `GPUX` declared iff kind 21 present or an `FPAY` kind 8..15 present or `fkind` 16/17 used; `GPUX` requires `POLY` | - |
| V19.38 | `GPUM` rows ascending; every `uid` is a function entity inside a `PGLM` block; `npay <= 16`; `rank` in 1..3; reserved `kflags` bits zero | - |
| V19.39 | every `fpay_index` is below the `FPAY` row count; the `FPAY` row has `kind = fmt` in 8..15 and `lang_id` in 19..32; `target_id` and `isa_level` are consistent with `fmt` (PTX payload: NVIDIA target; SPIR-V: Intel/Vulkan rows; HSACO: AMD rows; metallib: Apple; wgsl: WebGPU; dxil: DirectX) | `ERR_TRANSLATE_GPU_PAYLOAD_ARCH_MISMATCH` |
| V19.40 | parameter rows match the entity's function type (count, scalar types, view kinds map to `fdevptr`/`fdevview`) | `ERR_TRANSLATE_GPU_KERNEL_SIGNATURE` |
| V19.41 | a kernel function body (when lowered at L1) contains no `vmem.*`, `async.*`, `chan.*`, `routine.*`, `invoke`, indirect call to a non-device function, and calls only functions reachable inside the device call-depth bound (8) | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` |
| V19.42 | `dev_*` imports (namespace `0x47505501`) occur only in functions reachable from a kernel; `rt_id` in 1..16 | `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN` |
| V19.43 | `numerics` consistent: `exact` kernels have no float operation in their body and no `FPAY` row whose bytes the engine cannot scan (`fmt` 9, 13, 14) | `ERR_TRANSLATE_GPU_NUMERICS_MODE` |
| V19.44 | pointer parameters have an `fdevptr` row; no pointer crosses a space without a cast operation; `BOUNDS_UNCHECKED` is set iff the kernel has an L3 payload and no L1 body | `ERR_TRANSLATE_GPU_ADDRESS_SPACE` |

Limits (add-only to VBF 32 Section 12): kernels per module `2^16`; parameters per kernel 255; payloads per kernel 16; `GPUM` size `2^26`; `FPAY` limits unchanged (the `2^26` per payload and `2^28` total apply to device payloads too).

**`PGLM` language and block rows** for GPU languages: `dialect` `u16` per Section 31.3 words (PTX: `.version` major times ten plus minor; SPIR-V: version word high half times 256 plus low; others: the pinned standard code); `npins` rows use the `role` registry (`0` front end, `1` compiler, `2` runtime, `3` linker, `4` assembler, `5` standard library, `6` header set) with GPU additions in the rows: `ptxas` role `4`, `spirv_val` role `0` (validator, recorded as front end role for lack of a role value: add-only `role 7` **validator** and `role 8` **inspector** are claimed here as part of R15-POLY-10).

## 38.3 Error codes (add-only to Section 28.4): the enum `GpuTranslateError`

The `PolyglotError` slot rule (Section 28.4, `max(20, ceil(2 x N / 10) x 10)` for `N` variants) is already at its limit with the 39/40 existing variants, so **widening `PolyglotError` with 20 more variants would break the rule**. The 20 variants of this part therefore form a **second enum** `GpuTranslateError` (underlying `uint64`, namespace 1) in the next free 100-aligned block: `@error_band("E1-1100..E1-1139")` (width `max(20, ceil(2 x 20 / 10) x 10)` = 40; 20 used; offsets `E1-1120..E1-1139` free). Docs only, no registry or code change (as Section 28.5); pending id R15-POLY-11. Existing `PolyglotError` rows used by this part stay as they are (`ERR_TRANSLATE_FRONTEND_MISSING` and the other presence rows, `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING`, `ERR_TRANSLATE_LOWERING_*`, `ERR_TRANSLATE_MARSHAL_*`, `ERR_TRANSLATE_EMIT_*`, `ERR_TRANSLATE_SANDBOX_REQUIRED`, `ERR_TRN_BLOCK_TYPE_ERROR`).

| Code | Variant | Raised by | Condition |
| :-: | :--- | :-: | :--- |
| `E1-1100` | `ERR_TRANSLATE_GPU_ARCH_UNSUPPORTED` | 32, 33 | the pinned provider or the engine cannot target the requested architecture |
| `E1-1101` | `ERR_TRANSLATE_GPU_PIN_ARCH` | 32 | architecture not in the pin `arch` row |
| `E1-1102` | `ERR_TRANSLATE_GPU_ISA_VERSION_UNSUPPORTED` | 33 | PTX `.version`, SPIR-V version, shader model or MSL version above the pin or device |
| `E1-1103` | `ERR_TRANSLATE_GPU_KERNEL_SIGNATURE` | 33, 38 | kernel entry signature not representable or disagreeing with `GPUM` |
| `E1-1104` | `ERR_TRANSLATE_GPU_ADDRESS_SPACE` | 33, 36 | pointer space mismatch or illegal cast |
| `E1-1105` | `ERR_TRANSLATE_GPU_CONSTRUCT_FORBIDDEN` | 33, 37 | construct not allowed in device code (device launch, recursion, exceptions, divergent barrier, persistent kernel) |
| `E1-1106` | `ERR_TRANSLATE_GPU_RESOURCE_LIMIT` | 33 | registers, shared bytes, parameter bytes, workgroup size or grid above the row limit |
| `E1-1107` | `ERR_TRANSLATE_GPU_MODULE_VERIFY` | 33, 35 | `spirv_val`, `ptxas`, the DXIL validator or the engine's reader rejected a module |
| `E1-1108` | `ERR_TRANSLATE_GPU_MODULE_LOAD` | 35 | the driver refused the module at probe/test load |
| `E1-1109` | `ERR_TRANSLATE_GPU_SASS_ASSEMBLER_FORBIDDEN` | 33.3 | assemble, lower or emit of SASS requested |
| `E1-1110` | `ERR_TRANSLATE_GPU_NUMERICS_MODE` | 33, 37 | instruction or option not allowed in the declared determinism mode |
| `E1-1111` | `ERR_TRANSLATE_GPU_MEMORY_MODEL` | 33, 36 | (order, scope) pair not expressible in the language, or a missing proxy fence |
| `E1-1112` | `ERR_TRANSLATE_GPU_HOST_DEVICE_SPLIT` | 33 | single-source host/device cut ambiguous or a device function reaching host-only state |
| `E1-1113` | `ERR_TRANSLATE_GPU_LAUNCH_CONFIG` | 33, 37 | block or grid conflicts with a fixed source requirement or a cooperative-launch limit |
| `E1-1114` | `ERR_TRANSLATE_GPU_PAYLOAD_ARCH_MISMATCH` | 33, 38 | payload target does not match the architecture or the device |
| `E1-1115` | `ERR_TRANSLATE_GPU_FLOW_FALLBACK_REFUSED` | 31, 35 | a flow or provider substitution was requested or would be needed |
| `E1-1116` | `ERR_TRANSLATE_GPU_SOURCE_MODEL_UNSUPPORTED` | 33 | graphics stages, textures, buffer-owner models, device-side enqueue |
| `E1-1117` | `ERR_TRANSLATE_GPU_JIT_DENIED` | 35 | `$jit: deny` and no native module for the architecture |
| `E1-1118` | `ERR_TRANSLATE_GPU_RUNTIME_COMPILE_REFUSED` | 32.4, 33 | source text compiled at run time (NVRTC, `clBuildProgram`, `makeLibrary`, `vkCreateShaderModule` from text) |
| `E1-1119` | `ERR_TRANSLATE_GPU_CAPABILITY_BIT` | 33, 35 | a feature the module needs (cluster, wave size, `a`/`f` target, int64/float64 atomics, fp8) is absent from the target row |

Relation to the run-time bands (Section 35.7): `UnifiedComputeError` (`E9900..E9979`, PENDING UC-02) keeps launch, device-lost, OOM, signature and determinism faults; this enum is the **translation and build time** side. Verifier failures surface as `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with the variant above as cause (as Section 28.4 says for `PolyglotError`).

## 38.4 DCVBF items (add-only to DCVBF 24 Section 8)

No new DCVBF kind, recovery bit or text segment: GPU blocks are `RFBL` rows of `PGLM` blocks like any foreign block; spans in `RFMP`; spellings in `RFNM`. New per-language construct items for `RFRC` (`u16` code = `lang_id << 8 | item`, items `0x20` and above, DCVBF 24 Section 8), identical item meanings for all of `lang_id` 19 to 32:

| Item | Name | Arguments |
| :-: | :--- | :--- |
| `0x20` | `kernel_qualifier` | text index of the spelling (`__global__`, `kernel`, `__kernel`, `@compute`, `[numthreads]`, `@triton.jit`, `#[spirv(compute)]`, `.entry`) |
| `0x21` | `launch_bounds_text` | text of `__launch_bounds__`, `reqd_work_group_size`, `local_size`, `@workgroup_size`, `numthreads` as written |
| `0x22` | `address_space_spelling` | per parameter: text of the qualifier (`__global`, `device`, `var<storage, read_write>`, `StorageBuffer`) |
| `0x23` | `sync_scope_spelling` | text of the barrier/fence call and scope as written |
| `0x24` | `target_arch_text` | the architecture options as written (`-arch=sm_80`, `--offload-arch=gfx942`, `.target sm_80`, `-fsycl-targets`) |
| `0x25` | `provider_flags` | compile flags used by the provider (text), for the recompile check |
| `0x26` | `intrinsic_spelling` | builtin names used, for idiom-preserving emission |
| `0x27` | `shared_decl_form` | `0` static, `1` dynamic (`extern __shared__`, `threadgroup` argument, override size) |

Recovery rule: the recompile check of DCVBF 24 Section 7 for a GPU block needs the **provider** (presence rule applies; absent: `dcvbf_foreign_recompile_tool_absent`-style refusal); without it recovery returns the stored text and the sealed payload bytes, which never need a tool to be *read*.

## 38.5 Security summary: GPU exploit-class rules `GPX-n` (extend Section 24.8)

| Rule | Statement | Closes |
| :-: | :--- | :--- |
| GPX-1 | no source text is compiled at run time (NVRTC, OpenCL online build, shaderc, `makeLibrary(source:)`, `D3DCompile`); the single recorded exception is WebGPU, which has no binary format (33.10.6), and only for sealed payload text | PGX-1 class |
| GPX-2 | kernels are looked up by **static index** from `GPUM`; no `cuModuleGetFunction`/`zeKernelCreate`/`clCreateKernel` by a runtime string | PGX-2 |
| GPX-3 | device modules arrive only as sealed payloads (`E9905`, `E9906`); no module path or bytes from user data | PGX-3, PGX-5 |
| GPX-4 | **the driver is not a validator**: every module is validated by the engine's reader plus `spirv_val`/`ptxas`/DXIL validator before sealing | driver compiler crash/exploit class |
| GPX-5 | the device intrinsic set is closed (`dev_*`); no device-initiated launch, no device-side dynamic loading, no device `printf` in release | PGX-3 |
| GPX-6 | no stale data: shared/local zeroed for `$secret` parameters, `$zero_on_free` extents zeroized by a device fill before release, secrets never in migrating managed memory or compressed tiers | information-leak class (uninitialised GPU memory) |
| GPX-7 | resource bounds are checked **before** launch (grid, block, shared, registers, parameter bytes, workgroup storage) and kernels carry a run-time budget; since GPUs generally cannot preempt, an untrusted payload runs only in `$isolate: process` with a device time-slice limit (UC-09 measurement open) | PGX-8, denial of service |
| GPX-8 | no unofficial or reverse-engineered assembler, patcher or binary rewriter is a provider (the closed table has none; a test checks it) | PGX-4 |
| GPX-9 | co-tenancy side channels (timing, caches, shared device memory residue): secret workloads need an **exclusive device or partition** (row capability `exclusive`), else placement is refused | cross-tenant leakage |
| GPX-10 | vendor environment variables (`CUDA_*`, `NVCC_*`, `HIP_*`, `ROCM_*`, `HSA_*`, `ZE_*`, `ONEAPI_*`, `SYCL_*`, `OCL_*`, `VK_*`, `MESA_*`, `MTL_*`, `DXC_*`) are inert strings (MSX-7); the device layer sets none and trusts none | PGX-6, MSX-7 |

## 38.6 Presence and conformance additions (add-only to Sections 24.9 and 28.2)

| Test id | Setup | Expected |
| :--- | :--- | :--- |
| `presence_gpu_host_toolchains` | on the dev host | `clang` with `gpu_target_nvptx64`, `gpu_target_spirv64`, `gpu_target_amdgcn` true (**real**); absent: `nvcc`, `ptxas`, `cuobjdump`, `nvdisasm`, `hipcc`, `glslangValidator`, `dxc`, `naga`, `tint`, `spirv-as`, `spirv-val`, `spirv-dis`, `spirv-opt`, `llvm-spirv`, `ocloc`, `xcrun`; absent libraries: `libcuda`, `libOpenCL`, `libamdhip64`, `libze_loader`; `libvulkan` present as a file without a compute device |
| `presence_gpu_missing_provider_errors` | pin names `nvcc`, hidden | `ERR_TRANSLATE_FRONTEND_MISSING` |
| `presence_gpu_no_flow_fallback` | CUDA block pinned to `nvcc`, `nvcc` hidden, F1 table present | `ERR_TRANSLATE_FRONTEND_MISSING` (F1 is not substituted) |
| `presence_gpu_ptxas_spawn_failure_form` | clang CUDA full compile without `ptxas` (**real** on the host) | the engine reports `ERR_TRANSLATE_FRONTEND_MISSING` naming `ptxas`, not the driver's `posix_spawn` text |
| `presence_gpu_library_by_static_name` | pin gives `cuda_driver` a path from a unit | `ERR_TRANSLATE_PIN_FILE_INVALID` (a unit cannot name a library) |
| `presence_gpu_arch_not_in_pin` | build for `sm_100` with pin `sm_80 sm_90` | `ERR_TRANSLATE_GPU_PIN_ARCH` |
| `presence_gpu_sass_has_no_assembler` | scan of the closed table | no provider with role assembler for `sass`; `ptxas` is the only assembler (PTX only) |
| `presence_gpu_env_ignored` | `CUDA_PATH=/tmp/evil`, `HIP_PATH`, `VK_ICD_FILENAMES` set | inert; discovery unchanged |

## 38.7 Sources (plain queries only; no personal data was sent)

Research was done on 2026-11-21 with plain web searches; items marked (local) are the dev-host runs of Section 32.3.

| Topic | Source | What it supplied |
| :--- | :--- | :--- |
| PTX ISA, CUDA releases | NVIDIA CUDA Features Archive (`docs.nvidia.com/cuda/cuda-features-archive/`), CUDA Toolkit 13.4 developer-preview release notes (`docs.nvidia.com/cuda/developer-preview/13.4/cuda-toolkit-release-notes/`), PTX ISA 9.1 and 8.7 PDFs (`docs.nvidia.com/cuda/archive/13.1.1/pdf/ptx_isa_9.1.pdf`, `.../12.8.0/pdf/ptx_isa_8.7.pdf`), LLVM commit adding PTX ISA 8.8 (`lists.llvm.org/pipermail/llvm-commits/Week-of-Mon-20250421/1615281.html`) | PTX ISA 9.5 named as current in the features archive; Blackwell `sm_100`/`sm_101`/`sm_120` arrived with PTX 8.7 and CUDA 12.8; family-specific `sm_100f`/`sm_120f` and `sm_103`/`sm_121` targets |
| CUDA driver API and NVRTC | NVIDIA CUDA Programming Guide, The CUDA Driver API (`docs.nvidia.com/cuda/cuda-programming-guide/03-advanced/driver-api.html`), NVRTC user guide (`docs.nvidia.com/cuda/archive/12.1.0/nvrtc/index.html`) | `cuModuleLoad`/`cuModuleLoadDataEx`/`cuModuleGetFunction`/`cuLaunchKernel`; NVRTC PTX handed to `cuModuleLoadData` |
| ROCm, HIP | ROCm release notes and changelog (`rocm.docs.amd.com/en/latest/release/changelog.html`, Core SDK 7.13 preview notes, Core SDK 10.2.0 notes dated 2026-11-18) | `gfx942` (MI300X/MI325X/MI300A) and `gfx950` (MI350/MI355) supported targets; TheRock build system from 7.14 |
| cuda-oxide | NVIDIA developer page and blog "Introducing CUDA Rust" (`developer.nvidia.com/cuda/rust`), `github.com/NVlabs/cuda-oxide`, Phoronix news on cuda-oxide 0.1 | experimental Rust-to-PTX compiler, version 0.1 (May 2026), pipeline MIR -> Pliron -> LLVM IR -> PTX, pinned nightly and custom LLVM |
| rust-gpu | `rust-gpu.github.io/rust-gpu/book`, `docs.rs/crate/rustc_codegen_spirv` | codegen backend to SPIR-V used through `spirv-builder`; crate versions to 0.9.0 |
| SPIR-V, Vulkan, OpenCL, SYCL | Khronos SPIR-V registry (`registry.khronos.org/SPIR-V/`), Khronos news "OpenCL 3.1 is here" (`khronos.org/news/permalink/opencl-3.1-is-here`), HPCwire on OpenCL 3.1, Khronos SYCL 2020 Revision 9/10 items | SPIR-V 1.6 revision 7 (spec updated 2026-03-12); OpenCL 3.1 (May 2026: SPIR-V ingestion required, subgroups and dot products core); SYCL 2020 Revision 10 (April 2025); Vulkan 1.4 exists |
| Level Zero | `spec.oneapi.io/level-zero/` SPIR-V programming guide, Intel article "Using the oneAPI Level Zero Interface", LLVM offload Level Zero plugin sources | `zeModuleCreate` with IL SPIR-V or native binary; `ocloc` for AOT |
| WGSL, WebGPU | W3C publication notices (`lists.w3.org/Archives/Public/public-review-announce/2025Jul/0007.html`), W3C GPU WG activity 2025, Dawn/Tint (`dawn.googlesource.com/tint/`), naga on docs.rs | WGSL Candidate Recommendation Draft (14 July 2025); implementations Tint and Naga |
| MSL | Apple Metal Shading Language Specification (`developer.apple.com/metal/Metal-Shading-Language-Specification.pdf`), Metal shader converter page, "Using the Metal 4 compilation API" | MSL 4.1 dated 2026-06-04, MSL 4 dated 2025-10-23; `xcrun metal` and `xcrun metallib` flow (secondary source for the commands) |
| HLSL, DXC | Microsoft DirectX blog "Shader Model 6.9 retail and more" (`devblogs.microsoft.com/directx/shader-model-6-9-retail-and-more/`), DXC releases `v1.9.2602` and `v1.9.2607`, DXIL design document in the DXC repository | SM 6.9 retail (Agility SDK 1.619, DXC 1.9.2602, long vectors up to 1024); SM 7.0 announced to adopt SPIR-V |
| Triton | PyTorch blog "Triton kernel compilation stages" (`pytorch.org/blog/triton-kernel-compilation-stages/`), `github.com/triton-lang/triton` and its releases | Python AST -> TTIR -> TTGIR -> LLVM -> PTX/AMDGCN; release line 3.x (3.9.0 listed) |
| Mojo | Modular release notes v26.5 (`docs.modular.com/releases/v26.5/`), Oak Ridge study (arXiv 2509.21039) | Mojo 1.0 in 26.5; GPU APIs moved to the `max` package; basis of the "not primary" judgement |
| Futhark | **no source found** in this session's searches | judgement rests on the documented compile-to-C/CUDA/OpenCL design; to be confirmed |
| dev host | (local) `clang 21.1.8` runs, `rustc --print target-list`, file listings, Section 32.3 | real outputs |
| in-repo | `docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`, `docs/platform/vvm/30` to `35` and `40`, `docs/engines/memory-safety.md`, `docs/platform/vbf/3`, `14`, `27`, `29`, `32`, `34`, `docs/platform/dcvbf/24`, `docs/std/graphs/std-graphs-vgr-format.md` | design inputs |

## 38.8 Open owner questions (add-only to Section 30.1; none is decided by this document)

| Id | Question |
| :-: | :--- |
| OQ-G1 | confirm `lang_id` 19..32 and `tool_id` 23..51 (R15-POLY-09) |
| OQ-G2 | confirm VBF kind 21 `GPUM`, feature bit 19 `GPUX` (implies `POLY`), `FPAY` kinds 8..15, `fkind` 16 and 17, `PGLM` flag bit 3, `role` values 7 and 8, namespace `0x47505501`, rules `V19.37..V19.44` (R15-POLY-10) |
| OQ-G3 | confirm the second error enum `GpuTranslateError` in `E1-1100..E1-1139` instead of widening `PolyglotError` (R15-POLY-11); also note that Section 28.4 counts 39 variants while its table lists `E1-1000` to `E1-1039` (40 rows): the count needs a check |
| OQ-G4 | assign an explicit **scope** operand to VBF atomics and fences (VBF 27 has orderings but no scope byte): required by Section 36.4 |
| OQ-G5 | assign the `KERNEL` bit of the `ENTY` `ext` word (R14-VBF2-13) |
| OQ-G6 | surface syntax of the kernel marker and of `$determinism(...)` (UC-04); this part writes `@place(gpu)` as vvm 32 does and adds no keyword |
| OQ-G7 | license position: NVIDIA (`nvcc`, `ptxas`, `nvrtc`, CUDA headers, `libdevice`), Apple (`xcrun metal`) and Microsoft DXIL validator toolchains are used **only as user-installed providers, never vendored**: confirm |
| OQ-G8 | SASS inspect-only and no `nvidia_sass` AOT emission (vvm UC-08): confirm; forbids any unofficial assembler |
| OQ-G9 | confirm the single WebGPU text-module exception (33.10.6, GPX-1) |
| OQ-G10 | confirm Mojo and Futhark are **not** primary (Section 31.4); promote on request through Part 27 |
| OQ-G11 | own DXIL reader versus DXC-and-SPIR-V only (33.12.3); plan for Shader Model 7 adopting SPIR-V |
| OQ-G12 | cross-check the PTX version map: real clang minimum for `sm_100` is `.version 8.6` (32.3 item 3) while the bootstrap document Section 1.1 attributes `sm_100` to PTX 8.7 |
| OQ-G13 | may experimental providers (cuda-oxide, rust-gpu backend, Triton) be used in release builds (they are flagged `experimental` in `PGLM`) |
| OQ-G14 | run-time `COMPILE` with pinned providers: default **off** here; confirm |
| OQ-G15 | treat a software Vulkan device (Mesa `lvp`) as a device row for testing on hosts without a GPU |
| OQ-G16 | confirm refusal of dynamic parallelism, device-side enqueue and persistent kernels in this version |
| OQ-G17 | default `$jit` policy per platform (`allow` on desktop, `deny` on iOS and hardened builds) |
| OQ-G18 | GPU certification corpus for `exact` kernels per target row (vvm UC-10) and the run-time slice limit (UC-09) |

---

# 39. GPU CONFORMANCE PLAN, GLOSSARY, CROSS-REFERENCES AND BACKLOG DELTA

## 39.1 Test classes and the conformance groups (add-only to Section 28.2)

Test classes (every test id below is named without digits or hyphens): **R** real, runnable on the dev host (no GPU: engine readers/writers/emitters, `clang` device-only compiles, presence errors, file facts); **T** needs a provider that is absent on the dev host (expected by reasoning here; runnable on a host with the tool); **G** needs a physical device (NVIDIA, AMD, Intel, Apple, DirectX, or a software Vulkan device); **M** needs macOS or Windows. Hosts without the needed tool or device mark the row "expected by reasoning" and the language stays `experimental` (Part 27 rule 4); a GPU language moves to `base` status only when its **R and T rows pass on a host with the providers and its G rows pass on one device of each vendor class** (owner decision).

| Group | Tests | Content | Class | Expected |
| :--- | :--- | :--- | :-: | :--- |
| GPU presence | `presence_gpu_*` of Section 38.6 and `presence_<lang>_missing_error` per absent GPU language | error and diagnostic form | R | Section 38.6 |
| Readers | `ptx_reader_accepts_clang_output`, `spirv_reader_header_of_clang_module`, `spirv_writer_roundtrip_bytes`, `amdgcn_assemble_roundtrip`, `wgsl_reader_vector_add`, `glsl_reader_vector_add` | the engine's own readers on real provider output (the three clang PTX files, the clang SPIR-V module, the clang AMDGCN assembly) | R | per 33.k.9 |
| Emission structure | `ptx_emit_vector_add_text`, `emit_vector_add_all_targets_structure` (nine targets of Section 34.5), `emit_relooper_shader_flavour`, `emit_deterministic_twice`, `emit_ptx_version_minimum_rule` | table-driven emission, structure checks against real clang output where it exists | R | structure equal; bytes deterministic |
| Provider device-only compiles | `cuda_vector_add_entry_emitted`, `hip_amdgcn_device_only_compile`, `hip_code_object_is_elf`, `opencl_c_compiles_to_spirv`, `opencl_c_standard_flags_accepted` | the real findings of Section 32.3 (clang only) | R | per Section 32.3 |
| Refusals | `cuda_dynamic_parallelism_refused`, `cuda_runtime_string_module_refused`, `opencl_c_online_build_refused`, `ptx_approx_refused_exact`, `opencl_c_native_math_refused_exact`, `wgsl_atomic_acquire_refused`, `wgsl_barrier_device_scope_refused`, `sass_assemble_refused`, `sass_provider_table_has_no_assembler`, `msl_float64_refused`, `triton_runtime_jit_refused`, `rust_gpu_alloc_refused`, `rust_gpu_build_script_refused`, `glsl_compute_graphics_stage_refused` | PGX/GPX rules and language limits | R | `ERR_TRANSLATE_GPU_*` or `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| Provider path | `cuda_no_flow_fallback`, `cuda_ptxas_absent_error`, `opencl_c_validate_step_absent`, `spirv_validator_absent_error` | presence rule on GPU providers | R | `ERR_TRANSLATE_FRONTEND_MISSING` |
| Provider runs | `cuda_float_contract_off_reproducible`, `hip_math_without_device_library`, `glsl_compute_vector_add_to_spirv_shader_flavour`, `hlsl_cbuffer_packing_float3_float`, `wgsl_vector_add_text_emitted`, `msl_vector_add_text_emitted` | the pinned providers on a host that has them | T / M | expected by reasoning |
| Format | `vbf_gpum_roundtrip`, `vbf_fdevptr_roundtrip`, `vbf_fpay_device_kinds_roundtrip`, `vbf_verifier_check_gpu_negative_cases` (one per rule `V19.37` to `V19.44`), `dcvbf_gpu_items_roundtrip` | Section 38.2 and 38.4 | R | per rule |
| Memory and scheduling | `launch_args_are_extent_triples`, `secret_extent_refused_on_managed_row`, `zero_on_free_issues_device_fill`, `peer_copy_without_flag_staged`, `kernel_infeasible_without_payload_e9921`, `sealed_payload_no_cpu_body`, `fallback_taken_warning_e9926` | Parts 35 and 36, vvm 32 and 33 packets (simulated device layer) | R | per rule |
| Numerics | `numerics_mode_scanner_flags_approx`, `exact_integer_dot_limbs_equal_cpu` (the integer kernel run on the VBF interpreter oracle, then on devices), `reproducible_tree_shape_fixed`, `float_add_bit_identical_across_targets` | Section 37.5 | R (oracle), G (devices) | oracle equal; device bit-equal |
| Device end to end | `gpu_vector_add_each_vendor`, `gpu_reduce_reproducible_twice`, `gpu_launch_completion_interrupt`, `gpu_module_load_refused_wrong_arch`, `gpu_peer_copy`, `gpu_secret_zeroize` | real launches (unified scheduler, bootstrap-document launch contract) | G / M | per row; run in the final rigorous pass |

Fast-build policy (project rule): items are built with **small real tests first**; the G and M rows belong to the final rigorous end-to-end pass.

## 39.2 Glossary (add-only to Section 28.3)

| Term | Definition |
| :--- | :--- |
| GPU language | one of the 14 base languages `lang_id` 19 to 32 (Section 31.3) |
| source / target / inspect role | what the engine does with a GPU language: read it, emit it, or only read reports from it |
| F1 / F2 / F3 | own emission; provider path; own source lowering (Section 31.2) |
| no flow fallback | rule: a missing provider never switches to another flow, provider, language or architecture |
| kernel | a device entry function (VBF marker `KERNEL` and a `GPUM` row) |
| `GPUM` | VBF section kind 21: kernel table (signature, launch bounds, numerics mode, payloads per target and architecture) |
| device payload | an `FPAY` row of kind 8 to 15 holding PTX, cubin, SPIR-V, HSACO, MSL source, metallib, DXIL or WGSL |
| fat module | one portable payload plus per-architecture native payloads for one kernel (Section 35.4) |
| `dev_*` | the closed device intrinsic set (Section 37.2) |
| `fdevptr`, `fdevview` | `FTYP` kinds for device pointers (with space) and for extent views |
| address space | `generic`, `global`, `shared`, `local`, `constant`, `param` (33.0) |
| lockstep unit | warp, wavefront, subgroup, SIMD-group, wave: width is a target-row constant |
| kernel flavour / shader flavour | the two SPIR-V dialects (OpenCL memory model vs Vulkan memory model) |
| `$jit` policy | `allow`, `prefer_aot`, `deny` (Section 35.3) |
| library provider | a provider that is a runtime library (driver, ICD, loader), probed through `vetrac provider probe` and loaded only by the device layer (Section 32.1) |
| `GPX-n` | GPU exploit-class rules (Section 38.5) |
| inspect-only | SASS status: disassembly reports as data, no assembler (Section 33.3) |
| `GpuTranslateError` | the translation-time error enum of GPU languages, band `E1-1100..E1-1139` (Section 38.3) |

## 39.3 Cross-references of Parts 31 to 39

| Topic | Document |
| :--- | :--- |
| GPU architectures, PTX/GCN/Xe facts, launch contract, `$vmem` tier mapping on GPUs | [`../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) |
| backend targets, capability descriptor, lowering tables, tile shapes | [`../platform/vvm/30-unified-compute-and-memory-backend-targets.md`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) |
| unified memory model (extents, residency, coherence) | [`../platform/vvm/31-unified-compute-and-memory-model.md`](../platform/vvm/31-unified-compute-and-memory-model.md) |
| unified scheduler (work items, placement, fallback, determinism modes) | [`../platform/vvm/32-unified-compute-and-memory-scheduler.md`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) |
| command packets, queues, security, `UnifiedComputeError` | [`../platform/vvm/33-unified-compute-and-memory-command-routing.md`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) |
| worked example and gaps (UC-01 to UC-17) | [`../platform/vvm/34-unified-compute-and-memory-worked-example.md`](../platform/vvm/34-unified-compute-and-memory-worked-example.md), [`../platform/vvm/35-unified-compute-and-memory-gaps.md`](../platform/vvm/35-unified-compute-and-memory-gaps.md) |
| exact integer numerics (the determinism contract) | [`../platform/vvm/40-neural-large-model-class.md`](../platform/vvm/40-neural-large-model-class.md) Section 8 and 14 |
| `$vmem` tiers and exploit classes | [`memory-safety.md`](memory-safety.md) Section 1.3, 18.11 |
| VBF polyglot sections (GPU addendum, Section 15 of that file) | [`../platform/vbf/32-polyglot-sections-and-foreign-lowering.md`](../platform/vbf/32-polyglot-sections-and-foreign-lowering.md) |
| DCVBF foreign records (GPU addendum, Section 11 of that file) | [`../platform/dcvbf/24-foreign-recovery-records.md`](../platform/dcvbf/24-foreign-recovery-records.md) |
| graph file format (device arrays are ordinary extents) | [`../std/graphs/std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md) |
| tensor engine | [`tensor-engine.md`](tensor-engine.md) |
