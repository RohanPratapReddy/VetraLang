# TRANSLATIONAL ENGINE & POLYGLOT COMPILATION SPECIFICATION

- **NOTE**: This specification defines the architecture, compilation pipelines, foreign function interface (FFI), zero-copy tensor sharing protocols, type-marshaling rules, error mapping, sandboxing, and execution models for Vetra's built-in **Translational Engine** (`$translate: true`). The *import-side syntax and property reference* is normative in [`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 3 (Wave A, authoritative); this document specifies the engine behind it and must not contradict it. Where the older text of this document used different spellings (`$gil: release | acquire | isolate`, `try/except` around foreign calls, `<<<grid, block>>>` launch syntax), the conventions' forms are used below and the old spelling is listed in Section 6.1 / Section 7.1 as a deprecated alias or logged as a gap.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; Python dunders are lowered to Vetra hooks and never emitted as `__xxx__` (Section 4.3).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Execution classes (conventions Section 3.7 of imports-and-exports): a foreign call is `ASYNC` (dedicated `$tc` foreign-call ring, returns `$handle[T]`; the caller parks, the OS worker is not held) unless the bridge function is annotated `@nonblocking` (**PENDING R2-A4-17**), in which case it is a non-parking `COMPUTE` call. The only SYNC-GATEs of this engine are the atomic publication of a patched call-site pointer, the `PinGuard` pin/unpin page-table commit, the GIL state transition, and the foreign-fault trap (Section 10.7).
- **NOTE**: Error enums carry `@error_band(...)`: `TranslateError` is `@error_band("E9880..E9899")` (Section 16; gap `R2-B4-05`).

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
| `collections` & `collections.abc` (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `deque`, ABCs) | `$std::collections::*` & `$std::collections::abc::*` | Backed by `$std::collections` SwissTable/Deque (`std-collections-abc-library.md`) & `$vmem`; ABC dunders lower to `$trait` methods (`iter()`, `next()`, `len()`, `get_item()`) |
| `dataclasses`, `enum`, `functools`, `itertools`, `contextlib`, `abc`, `copy`, `weakref`, `inspect` | `$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, `$std::inspect` | `@dataclass` synthesizes `$init`/`$repr`/`$eq`/`post_init`; `with`/`async with` lowers to `$with` + `$ExitStackFSM`; `@lru_cache` uses `$vmem` O(1) LRU (`std-functional-dataclasses-library.md`) |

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

---

# 15. BIDIRECTIONAL & FOREIGN-TO-FOREIGN CROSS-LANGUAGE CONVERSION (`$std::translate`)

The Translational Engine routes all supported languages through Vetra's unified **VIR (Vetra Intermediate Representation)** hub ([`compilation-engine.md`](compilation-engine.md) Section 3):

$$\text{Source}(\text{Lang A}) \longrightarrow \text{PolyglotAST} \longrightarrow \text{VIR (SSA + } \$vmem \text{ Tiers)} \longrightarrow \text{TargetEmitter} \longrightarrow \text{Source}(\text{Lang B}) \;/\; \text{Binary}$$

## 15.1 Three Cross-Conversion Pathways
1. **Foreign $\rightarrow$ Pure Vetra (`.vtra`)**: Converts Python, C, C++20, Rust, Go, Zig, CUDA, JS/TS, Julia, or R modules into idiomatic `.vtra` (automatically lowering Python `__xxx__` dunders to `$` hooks or `$_`/`_$` anti-dunder rules, synthesizing `$stmac` `$struct: $state_*` machines from enum-driven `match`/`switch` loops where requested, and lowering Go/Rust/CUDA concurrency to `$routine`/`$chan`/`$pl`). Unsupported constructs become `TODO(translate)` comments plus a report entry (`vetra translate --report`); `--strict` makes any such entry an error.
2. **Pure Vetra (`.vtra`) $\rightarrow$ Foreign**: Emits C23/C++20 `.h`/`.cpp`, standalone Rust crate (`Cargo.toml` + `src/lib.rs`), Python C-extension `.whl` + `.pyi` type stubs, Go `cgo` package, CUDA `.cu`/PTX, or `.wasm` + TypeScript `.d.ts` bindings. Vetra features without a foreign analogue (`$vmem` tiers, `$stmac` async controls, `$tc` pipelines, `$const_time` guarantees) are either lowered to a documented runtime shim library (`libvetra_rt`) or rejected with `ERR_TRN_UNREPRESENTABLE` - never silently dropped: in particular `$const_time` functions convert to C/Rust only with a `vetra audit ct` re-verification note, because the foreign compiler may reintroduce secret-dependent branches.
3. **Foreign $\rightarrow$ Foreign (via VIR)**: Cross-converts e.g. `Python -> Rust`, `Python -> C++/CUDA`, `C -> Rust`, `Go -> Rust`, or `CUDA -> SPIR-V` with automated differential equivalence testing. Semantic differences are *reported*, not hidden: integer overflow (Python bignum vs Rust wrapping/panicking), division/modulo sign rules, string indexing (code points vs bytes vs UTF-16 units), evaluation order, float formatting, hash-map iteration order, GC vs RAII destruction timing.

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
| **Vetra Model, Pipeline, Graph & FSM** | `.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm` | Foreign blocks (`python`, `rust`, `cpp`, `cuda`) read `.vts`/`.vtm`/`.vgr` zero-copy via `DLPack` / `$vmem` `mmap`; Python `nn.Module` / `sklearn` objects created in `$lang_block` export directly to `.vts`/`.vtm`/`.vml` without pickle. | [`std-model-format-and-serialization-library.md`](../std/ml-dl/std-model-format-and-serialization-library.md) (`$std::model`) |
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

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Translational output gains a per-target lowering contract: one portable VBF body plus lowered bodies keyed by `(function_hash, target_id, isa_level)`, with target ids `x86_64_*`, `aarch64_*`, `apple_silicon_*`, `nvidia_ptx`, `nvidia_sass`, `amd_gcn`, `amd_rdna`, `amd_cdna`, `google_tpu_xla`, `aws_neuron`, `intel_gpu_spirv` (doc 30 Sections 1 to 6). Cross-ISA re-materialization uses the `COMPILE` command (async, signed output, doc 33 Section 4). Platform-neutral fallback is VBF/`.vmar` (doc 30 Section 8). New module paths: `platform/vdk/translational` and `platform/vdk/backends/<target>`.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
