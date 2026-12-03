# END-TO-END COMPILER DIRECTIVES, PRAGMAS & BUILD PROFILES SPECIFICATION

- **NOTE**: This specification defines the complete conditional compilation syntax (`@cfg`), optimization pragmas, build profile configurations, target triples, and cross-compilation mechanics of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 compiler-modification `__xxx__` controls (`__comp_opt__`, `__comp_isa__`, `__comp_passes__`, `__comp_pass_schedule__`, etc.) execute *prior* to `@cfg` AST gating per [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

# 0. DIRECTIVES UNDER THE STREAMING PIPELINE

**Decision (default).** Directives (`@cfg`, `$macro`, pragmas, profiles) are evaluated inside the streaming lexer/parser loop ([compilation-engine](../engines/compilation-engine.md) section 0): `@cfg` false regions are skipped at token level and never lowered; macros run on token trees; profile flags map to pipeline switches. Add-only profile keys: `async_compile` [`true`; `false` in the deterministic bootstrap profile], `compile_threads` [cores minus one], `jit_tier` [`auto`], `fn_arena_limit` [`16MiB`], `dcvbf` [`lines`; `full` in debug profile].


## Table of Contents
1. Conditional compilation (`@cfg`): 1.1 arch/OS gating, 1.2 feature gating, 1.3 semantics & applicability, 1.4 C/C++ preprocessor parity map
2. Optimization pragmas: 2.1 `@inline`, 2.2 `@unroll`, 2.3 `@hot`/`@cold`, 2.4 inlining/unrolling/hint semantics, 2.5 attribute parity catalog
3. Build profiles: 3.1 matrix, 3.2 declarative overrides, 3.3 key catalog, 3.4 names/inheritance/overrides, 3.5 panic/overflow/assert semantics, 3.6 language version/edition/build constants, 3.7 sanitizers/debug info/strip, 3.8 reproducible builds, 3.9 migration table
4. Target triples & cross-compilation (4.1 list, 4.2 anatomy, CPU baselines, mechanics)
5. State machine profile gating (`$stmac`)
6. Multi-scale routine scheduling & pipelining directives (6.1 table, 6.2 semantics)
7. Symbol-existence directives (7.1 matrix, 7.2 `__par_dep__` interaction, 7.3 evaluation rules)
8. Tensor engine optimization directives (8.1 table, 8.2 grammar & upstream map)
9. Linear algebra & polynomial directives (9.1 table, 9.2 semantics)
10. Attribute catalog, cross-language comparison & edge cases (10.1 predicate keys, 10.2 comparison, 10.3 edge cases, 10.4 guidance, 10.5 cross-links)
11. Floating-point environment & verification directives (11.1 `$fenv`, 11.2 `$fuzz`/`$kat`, 11.3 FP parity, 11.4 fuzz/kat reference)

---

# 1. CONDITIONAL COMPILATION DIRECTIVES (@cfg)

The `@cfg` directive controls conditional compilation at the AST level, ensuring that code targeting specific architectures or feature gates is evaluated without dead-code compilation overhead.

## 1.1 Architectural & OS Gating
- Gating code paths based on target CPU architecture or operating system:

```vetra
# Compiles only on x86-64 CISC architectures
@cfg(target_arch = "x86_64")
$fn:"execute_avx512_kernel"(Arr[float32:16] data) {
    # Emits native AVX-512 instructions
}

# Compiles only on ARM64 RISC architectures
@cfg(target_arch = "aarch64")
$fn:"execute_sve2_kernel"(Arr[float32:16] data) {
    # Emits native SVE2 instructions
}

# Operating system gating
@cfg(target_os = "linux")
$fn:"bind_io_uring"() {
    setup_io_uring_rings();
}

@cfg(target_os = "windows")
$fn:"bind_iocp"() {
    setup_iocp_ports();
}
```

## 1.2 Feature-Flag Gating
- Features declared in `registrar.pkg.yml` are toggled via `@cfg`:

```vetra
@cfg(feature = "gpu_accel")
$import: $std::gpu::cuda;
```

## 1.3 `@cfg` Semantics: Evaluation Phase, Applicability & Command-Line Control

`@cfg(predicate)` is a **compile-time attribute**, so none of it has a runtime execution class (no `ASYNC`/`SYNC-GATE` question arises: a gated-out item does not exist in the binary).

| Property | Rule |
| :--- | :--- |
| Evaluation phase | after Phase-0 `__comp_*__` engine controls, **before** name resolution and type checking; a false predicate removes the annotated item from the AST (the tokens must still *parse*, see Section 10.3) |
| Applicable to | `$fn`, `$mtd`, `$cls`, `$struct`, `$enum`, `$trait`, `$stmac` declarations; `$import` / `at $env:...` ingestion lines; `$module` declarations of a `vpi.vtra`; `$const` / `$static` / `$var` module items; `$current_state` bindings inside `$stmac` (shown in Section 5); `$test` / `$bench` / `$fuzz` / `$kat` items |
| Applicable to *(proposed)* | struct fields, enum variants, match arms, individual statements and expressions, and conditional attribute application (Rust `#[cfg_attr(pred, attr)]`, `cfg!(...)`): **PENDING R2-A4-06** |
| Duplicate definitions | two mutually exclusive `@cfg` items may define the same name; if both predicates can be true for one target the compiler reports `E0600`-range "duplicate definition" after cfg evaluation |
| Exhaustiveness | the compiler does not prove that some branch is active: if every `@cfg` alternative of a called function is false the call fails name resolution (`E1000`-range unresolved symbol) with a note listing the cfg alternatives |
| Typos | unknown predicate keys/values are warnings under `--check-cfg` (default in `$dev`, `$release` builds): `@cfg(target_os = "linxu")` warns, it does not silently evaluate to false |
| Source of truth | predicates come from the target triple, the active profile, features declared in `registrar.pkg.yml`, and `--cfg name[=value]` on the command line ([`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.3); `vetrac print cfg` lists everything active for a target |

```vetra
@cfg(all(target_arch = "x86_64", target_feature = "avx512f"))
$fn:"dot_f32"(Arr[float32:1024] a, Arr[float32:1024] b) -> float32 {
    # AVX-512 path: 16 lanes per iteration
    $var: float32 acc <- 0.0;
    @unroll(4)
    for ($var: uint32 k in 0..1024) { acc += a[k] * b[k]; }
    $ret acc;
}

@cfg(not(all(target_arch = "x86_64", target_feature = "avx512f")))
$fn:"dot_f32"(Arr[float32:1024] a, Arr[float32:1024] b) -> float32 {
    # portable fallback: identical signature, selected at compile time
    $ret a *@ b;
}

$test: "dot_f32_agrees_with_operator" {
    $var: Arr[float32:1024] x;
    for ($var: uint32 k in 0..1024) { x[k] <- 2.0; }
    $std::testing::assert_eq(dot_f32(x, x), 4096.0);
}
```

### Predicate sources and the C / C++ / Rust / Java / Python map
| Need | Vetra | C / C++ | Rust | Java | Python |
| :--- | :--- | :--- | :--- | :--- | :--- |
| OS / arch / endianness | `target_os`, `target_arch`, `target_endian` | `#if defined(__linux__)`, `__x86_64__`, `__BYTE_ORDER__` | `cfg(target_os = ..)` | `System.getProperty("os.name")` (runtime) | `sys.platform`, `platform.machine()` (runtime) |
| Pointer width | `target_pointer_width` | `UINTPTR_MAX`, `__SIZEOF_POINTER__` | `target_pointer_width` | `sun.arch.data.model` | `sys.maxsize` |
| ISA extension | `target_feature` | `__AVX2__`, `__ARM_FEATURE_SVE2` | `target_feature` | n/a | n/a |
| Libc / ABI environment | `target_env` | `__GLIBC__`, `_MSC_VER` | `target_env` | n/a | n/a |
| Build profile / debug | `profile`, `--cfg test` | `NDEBUG`, `_DEBUG` | `debug_assertions`, `cfg(test)` | `assert` enabled by `-ea` | `__debug__` |
| Package features | `feature` | `-DFEATURE_X` / CMake options | `cfg(feature = "x")` | n/a | extras / `try: import` |
| Family shortcuts (`unix`, `windows`, `wasm`) | **PENDING R2-A4-06** | `__unix__`, `_WIN32` | `cfg(unix)`, `cfg(windows)` | n/a | `os.name` |
| Atomics width, thread-local support, panic strategy as predicates | **PENDING R2-A4-06** | `__GCC_ATOMIC_LLONG_LOCK_FREE` | `target_has_atomic`, `panic` | n/a | n/a |

> **PENDING CONVENTION (R2-A4-06)**: conventions define nine predicate keys (Section 10.1). C/Rust additionally provide family shortcuts, atomic-width/thread-local capability predicates, `cfg_attr`, `cfg!()` expressions and member/statement-level gating. Proposed Vetra forms: `@cfg(family = "unix" | "windows" | "wasm")`, `@cfg(target_has_atomic = "64")`, `@cfg(panic = "abort")`, `@cfg(overflow_checks)`, `@cfg_attr(pred, @inline(always))`, `$cfg(pred)` as a compile-time `bool` expression. See `gaps/A4.md`.

## 1.4 Preprocessor-Parity Map: What Replaces Each C/C++ Directive

Vetra has **no textual preprocessor** (no `#define` token pasting, no include-by-copy). Every capability of the C/C++ preprocessor maps to a typed, scoped construct:

| C / C++ directive or feature | Vetra construct | Notes |
| :--- | :--- | :--- |
| `#include <x>` / `#include "x"` / `import x;` | `$import: ...;` / `at $env:$path ... get ...` ([`imports-and-exports.md`](imports-and-exports.md)) | symbols, not text; no include guards needed |
| `#pragma once`, include guards | not needed | each module is compiled once; cycles are rejected (`ERR_MOD_003`) |
| `#if` / `#elif` / `#else` / `#endif` | `@cfg(...)` (item level) and `$if*` / `$elif` / `$else` / `$endif` (kind-aware, Section 7) | token skipping vs AST removal differs, see Section 10.3 |
| `#ifdef X` / `#ifndef X` | `$ifdef(X)` / `$ifndef(X)` | kind-agnostic existence |
| `defined(X)` inside `#if` | `$ifdef(X)` with `&&` / `||` / `!` composition | |
| `__has_include(<h>)` | `$ifmod(path)` / `$ifpkg(name)` | module/package presence |
| `__has_attribute`, `__has_cpp_attribute` | `$ifdec(sym)` for `$dec` decorators; built-in attributes are fixed by the compiler version | |
| `#define NAME value` (object-like) | `$const: T NAME <- value;` or `$comptime` binding | typed, scoped, exported with `$export` |
| `#define F(x) ...` (function-like) | `@inline(always) $fn` or a generic `$fn` | evaluated with type checking, no double evaluation of arguments |
| `#define` for code generation / X-macros | `$comptime` code generation, `$@derive` plug-ins, `$stmac` templates | hygiene is guaranteed: no accidental capture |
| `#undef` | not provided | shadow with a new binding in an inner scope |
| `#` stringize, `##` paste | `f"..."` strings and `$comptime` identifier synthesis | |
| `#error "msg"` | `$compile_error("msg");` inside an `@cfg` / `$if*` branch | **PENDING R2-A4-10** |
| `#warning "msg"` | `$compile_warning("msg");` | **PENDING R2-A4-10** |
| `static_assert(cond, "m")` (C23/C++) / Rust `const _: () = assert!(..)` | `$static_assert(cond, "m");` | **PENDING R2-A4-10** |
| `__FILE__`, `__LINE__` | `$file`, `$line` ([`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section on legacy dunder replacements) | affected by `--remap-path-prefix` |
| `__DATE__`, `__TIME__` | not provided (non-reproducible); use `SOURCE_DATE_EPOCH`-driven build metadata from `registrar.pkg.yml` | see Section 3.8 reproducibility |
| `#line N "file"` | not provided | generators emit source maps (`.vmap`) instead |
| `#pragma pack`, `__attribute__((packed))` | `@repr(packed)` | |
| `#pragma GCC unroll N`, `#pragma omp simd` | `@unroll(N)`, `@vectorize` ([Section 2.5](#25-attribute-parity-catalog)) | |
| `#pragma omp parallel for` | `$par_for: (...)` ([`conditional,control-and-loops.md`](conditional,control-and-loops.md)) | |
| `#pragma STDC FENV_ACCESS ON` | `$fenv: (...) { ... }` (Section 11) | |
| `#pragma STDC FP_CONTRACT` | `$fenv: ($fma <- on \| off)` is **PENDING R2-A4-11**; the default is *no contraction across statements* (see Section 11.3) | |
| `_Pragma("...")` (macro-generated pragma) | attributes generated by `$@derive` / `$comptime` | |
| `-D NAME=value` on the command line | `--cfg name=value` (predicates) or features declared in `registrar.pkg.yml` | |
| `-U NAME` | not provided | |
| `-include file` forced include | not provided (the `$default` prelude is fixed by the toolchain) | |
| `-M` / `-MMD` dependency files | `vetrac --emit=deps` (`.vdep`) | |

> **PENDING CONVENTION (R2-A4-10)**: the conventions define no compile-time diagnostic directives. C/C++ `#error`, `#warning`, `static_assert`, Rust `compile_error!`/`const _: () = assert!(..)` are mapped above to proposed `$compile_error("msg")`, `$compile_warning("msg")` and `$static_assert(cond, "msg")`, evaluated at `$comptime`, reporting at the directive's span with the registry compile-time diagnostics (`E1000`-range for failed assertions). See `gaps/A4.md`.

---

# 2. OPTIMIZATION PRAGMAS & COMPILER HINTS

Vetra provides fine-grained compiler pragmas directing code generation, inlining decisions, and hardware loop optimizations.

## 2.1 Inlining Control (@inline)
- `@inline(always)`: Forces the compiler to inline the function at all call sites, eliminating function call overhead.
- `@inline(never)`: Prevents inlining, ensuring the function retains its dedicated stack frame and entry point.

```vetra
@inline(always)
$fn:"fast_matrix_add"(float32 a, float32 b) -> float32 {
    $ret a + b;
}
```

## 2.2 Loop Unrolling Pragmas (@unroll)
- `@unroll(N)`: Explicitly unrolls a loop $N$ times, exposing instruction-level parallelism to hardware execution units:

```vetra
@unroll(16)
for (int32 i in 0..1024){
    accumulator += sensor_array[i];
}
```

## 2.3 Branch Probability & Hotness Hints (@hot, @cold)
- `@hot`: Marks functions or basic blocks that execute with extreme frequency, guiding the compiler to place them in contiguous L1 instruction cache lines.
- `@cold`: Marks error-handling or panic-unwinding routines, moving them to cold sections of the binary to avoid polluting the instruction cache.

```vetra
@hot
$fn:"inner_dispatch_loop"() {
    # Optimized for continuous execution in L1 I-cache
}

@cold
$fn:"handle_critical_error_dump"() {
    # Emitted to cold binary section
}
```

## 2.4 Inlining, Unrolling & Hint Semantics

| Attribute | Argument | Effect | Errors / lints | Upstream |
| :--- | :--- | :--- | :--- | :--- |
| `@inline(always)` | none | inline at every call site that is statically resolved; for `$trait` object / indirect calls it is a no-op with a note | recursion: the compiler inlines at most `inline-threshold`-bounded depth and warns for directly recursive `always` functions; `@inline(always)` + `@inline(never)` on one item is an error (Section 10.3 item 1) | `__attribute__((always_inline))`, `#[inline(always)]`, C++ `[[gnu::always_inline]]` |
| `@inline(never)` | none | keep a dedicated frame/entry; also blocks cross-module LTO inlining | same | `noinline`, `#[inline(never)]` |
| `@inline` (bare) | none | hint only: lower the inline-cost threshold; ordinary heuristics decide | none | C `inline`, `#[inline]` |
| `@unroll(N)` | integer literal `1..=256` | unroll `N` times; trip counts that are not multiples of `N` get a scalar epilogue; `N` larger than the known trip count unrolls fully | trip count unknown and `N` too large: warning `unroll_clamped`; `N = 0` is `E1000`-range | `#pragma GCC unroll`, `#pragma unroll`, `#[unroll]` (LLVM `llvm.loop.unroll.count`) |
| `@hot` / `@cold` | none | hot: place in `.text.hot`, optimise for speed; cold: `.text.unlikely`, optimise for size, paths calling a `@cold` `$fn` are predicted not taken | `@hot` + `@cold` on one item is an error | `__attribute__((hot/cold))`, `#[cold]` |
| `@likely` / `@unlikely` | none (on a branch or call) | branch-weight metadata (default 90/10 for `likely`) | applied to a non-branch: warning | `[[likely]]`, `__builtin_expect` |

Rules:
1. Attribute order is irrelevant; stacked attributes (`@routine_tier` + `@tc_priority` + ...) combine as a set. Repeating the same attribute with different arguments is an error unless the attribute is documented as repeatable (`@cfg` is: repeated `@cfg` lines are AND-ed).
2. Attributes on generic items apply to **every** monomorphisation; to vary per instantiation use `@cfg` on a specialised `$fn`.
3. Under `$profile` with `opt_level: 0`, `@inline(always)` is still honoured (it is a correctness-of-intent request, matching GCC/Clang), `@unroll` is honoured only when `$unroll_in_debug: true` (default `false`) to preserve single-step debugging. **PENDING R2-A4-09** names the `$unroll_in_debug` profile key.

## 2.5 Attribute Parity Catalog

Every attribute of the upstream languages that influences code generation or diagnostics is triaged here. `COVERED` means a Vetra form exists in the conventions; `PENDING` means a form is proposed in `gaps/A4.md` (R2-A4-09).

| Concern | C23 / C++23 | Rust | Java / Python | Vetra form |
| :--- | :--- | :--- | :--- | :--- |
| force / forbid inlining | `always_inline` / `noinline` | `#[inline(always\|never)]` | JIT decides | `@inline(always \| never)` COVERED |
| hot/cold, branch weights | `hot`, `cold`, `[[likely]]`, `[[unlikely]]` | `#[cold]`, `likely()` | none | `@hot`, `@cold`, `@likely`, `@unlikely` COVERED |
| deprecation | `[[deprecated("m")]]` | `#[deprecated(since, note)]` | `@Deprecated`, `warnings.deprecated` | `@deprecated(since, note)` COVERED |
| must use result | `[[nodiscard]]` | `#[must_use]` | `@CheckReturnValue` (library) | `@must_use` COVERED |
| no return | `[[noreturn]]`, `_Noreturn` | `-> !` | n/a | `@noreturn` + `-> !` COVERED |
| layout | `alignas`, `__attribute__((packed))` | `#[repr(C\|packed\|align(N))]` | `ctypes.Structure._pack_` | `@repr(C)`, `@repr(packed)`, `@align(N)` COVERED |
| symbol naming | `asm("name")`, `extern "C"` | `#[no_mangle]`, `#[link_name]` | JNI naming | `@no_mangle`, `@link_name("sym")` COVERED |
| diagnostics control | `#pragma GCC diagnostic` | `#[allow]`, `#[warn]`, `#[deny]`, `#[forbid]` | `@SuppressWarnings`, `warnings.filterwarnings` | `@warn.allow(...)`, `@error.deny(...)` ([`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 3.3) COVERED |
| SIMD alignment | `alignas(64)` | `#[repr(align(64))]` | n/a | `@simd_align(64)` COVERED |
| per-function ISA features | `__attribute__((target("avx2")))`, `target_clones` | `#[target_feature(enable = "avx2")]` | n/a | `@target_feature("avx2")` PENDING |
| runtime multiversioning | `target_clones`, ifunc | `multiversion` crate | n/a | `@multiversion(("avx512f"), ("avx2"), ())` PENDING |
| assume / unreachable | `[[assume(c)]]`, `__builtin_unreachable` | `assert_unchecked`, `unreachable_unchecked` | n/a | `@assume(cond)`, `$unreachable` PENDING |
| no-alias pointers | `restrict`, `__restrict__` | `&mut` exclusivity (automatic) | n/a | automatic from borrow rules; `@noalias` only for `$unsafe` raw pointers PENDING |
| pure / const functions | `__attribute__((pure/const))`, `constexpr` | `const fn` | `@functools.cache` (different) | `$comptime` evaluation + automatic purity inference; explicit `@pure` PENDING |
| section / used / weak | `section`, `used`, `weak` | `#[link_section]`, `#[used]`, `#[linkage = "weak"]` | n/a | `@section("name")`, `@used`, `@weak` PENDING |
| vectorize / no-vectorize | `#pragma clang loop vectorize(enable)`, `#pragma omp simd` | `#[rustc_...]` (unstable) | `numpy` ufuncs | `@vectorize`, `@no_vectorize` PENDING |
| thread-local | `thread_local`, `_Thread_local` | `thread_local!` | `threading.local` | `$tls` forms in [`std-sync-library.md`](../std/core/std-sync-library.md) |
| derive / generated impls | n/a | `#[derive(...)]` | `@dataclass`, `@Data` (Lombok) | `$@derive(...)` ([`modules-and-package-manager.md`](modules-and-package-manager.md)) |
| `#[test]` / benchmarks | n/a | `#[test]`, `#[bench]` | `@Test`, `pytest` | `$test:`, `$bench:`, `$fuzz:`, `$kat:` |

> **PENDING CONVENTION (R2-A4-09)**: attributes marked PENDING above are not defined in `docs/conventions/`. Proposed forms are shown in the table; semantics follow the C/Rust originals (`@target_feature` makes the function compile with the listed ISA features and calls from code without the feature require `$unsafe` unless guarded by a runtime `$std::arch::has_feature("avx2")` check; `@multiversion` emits one body per feature set plus an IFUNC-style resolver executed once at load time, a `SYNC-GATE`-free pure code path). See `gaps/A4.md`.

```vetra
@inline(always)
$fn:"fma_f32"(float32 a, float32 b, float32 c) -> float32 {
    $ret $std::math::mul_add(a, b, c);        # single rounding, always inlined into hot loops
}

@hot
@unroll(8)
$fn:"saxpy"(float32 a, Arr[float32:4096] x, Arr[float32:4096] y) -> Arr[float32:4096] {
    $var: Arr[float32:4096] out <- y;
    for ($var: uint32 k in 0..4096) {
        out[k] <- fma_f32(a, x[k], out[k]);
    }
    $ret out;
}

@cold
@noreturn
$fn:"fatal_config_error"(str msg) -> ! {
    $panic(msg);
}

$bench: "saxpy_4096" {
    $var: Arr[float32:4096] x;
    $var: Arr[float32:4096] y;
    for ($var: uint32 k in 0..4096) { x[k] <- 1.0; y[k] <- 2.0; }
    $std::testing::black_box(saxpy(0.5, x, y));   # compiler fence: keeps the call from being optimised away
}
```

---

# 3. BUILD PROFILES (dev, release, realtime, size_opt)

The compilation engine standardizes 4 built-in compile profiles tailored for distinct deployment environments (`dev`, `release`, `realtime`, `size_opt`); `vetra test` additionally runs under the implied `test` profile and the makefile layer adds `$bootstrap` and `$baremetal` (Section 3.4).

## 3.1 Build Profiles Reference Matrix

| Profile Name | Optimization Level | Link-Time Opt (LTO) | Debug Symbols | Panic Strategy | Sanitizers | Target Scenario |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`dev`** | `-O0` | Disabled | DWARF v5 (Full) | `unwind` | AddressSanitizer (`$asan`) | Rapid local iteration, debugging |
| **`release`** | `-O3` (Aggressive) | Full Cross-Module | Stripped / Split PDB | `unwind` | Disabled | High-throughput production services |
| **`realtime`** | `-O3` (Deterministic) | Full | Minimal Line Tables | `abort` | Disabled | Avionics, robotics, cycle-exact hard RT |
| **`size_opt`** | `-Oz` (Min Size) | Aggressive Dead-Code | Stripped | `abort` | Disabled | Embedded microcontrollers, IoT devices |

## 3.2 Declarative Profile Overrides (registrar.pkg.yml)

```vetra
$profile: ($name <- "release"){
    $opt_level: 3;
    $lto: true;
    $vectorize: true;
    $panic: unwind;
    $overflow_checks: false;
}

$profile: ($name <- "realtime"){
    $opt_level: 3;
    $lto: true;
    $deterministic_timing: true;
    $panic: abort;
    $rtti: false;                    # Equivalent to --fno-rtti: strips .rodata TypeInfo/vtable[-1] for zero footprint
    $zero_allocation: true;          # compile error if dynamic heap allocations occur
}
```

### Runtime Type Information (`$rtti` / `--fno-rtti`) Profile Control
- **Enabled by Default (`dev`, `release`)**: `$rtti: true` emits immutable `.rodata` `TypeInfo` descriptors and `vtable[-1]` slots so programs can inspect runtime types via `$typeid(expr)`, `Any::type()`, and checked `$dyn_cast`.
- **Disabled for Bare-Metal (`realtime`, `size_opt`)**: Setting `$rtti: false` (`--fno-rtti`) strips `.rodata` `TypeInfo` metadata cleanly while preserving compile-time `$type_traits` and `type_name_of[T]()`; using dynamic `$typeid(*poly_ref)` or `$dyn_cast` under `$rtti: false` emits compile-time error `[E1488: dynamic RTTI disabled by $rtti: false]`.

### Docstring Retention (`$keep_docs`)
- Docstrings (first-statement `'''...'''` / `"""..."""` literals, see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.2) are exposed as the compile-time attribute `$doc` and through `$std::reflect`.
- `dev` and `test` retain them in the binary; `release`, `realtime` and `size_opt` **strip** the stored strings unless the profile sets `$keep_docs: true` (default `false`). Compile-time `$doc` access is unaffected by stripping.

```vetra
$profile: ($name <- "release"){
    $opt_level: 3;
    $keep_docs: true;                # keep docstrings in the release binary (for runtime help / reflection)
}
```

## 3.3 Profile Key Catalog

Profile keys are the declarative form of the CLI codegen options (`-C key=value`, [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.2): the key is the CLI key with `-` replaced by `_` and a leading `$` (`opt-level` -> `$opt_level`, `codegen-units` -> `$codegen_units`). A key in a `$profile:` block and the same key on the command line follow CLI-over-profile precedence (the command line wins).

| Profile key | Values (default per profile: dev / release / realtime / size_opt) | Meaning | gcc / clang | Cargo `[profile.*]` | Java (javac/jlink/JVM) | Python |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `$opt_level` | `0,1,2,3,s,z` (0 / 3 / 3 / z) | optimisation level | `-O0..-O3,-Os,-Oz` | `opt-level` | JIT tiers (`-XX:TieredStopAtLevel`) | `-O`, `-OO` (assert/doc stripping only) |
| `$lto` | `off,thin,full` or bool (`true` = `full`) (off / full / full / full) | cross-module LTO | `-flto`, `-flto=thin` | `lto` | `jlink --strip-java-debug-attributes` (not LTO) | n/a |
| `$codegen_units` | `1..256` (256 / 16 / 1 / 1) | parallel code-generation units | `-flto-partition` | `codegen-units` | n/a | n/a |
| `$debuginfo` | `0, line-tables-only, 2` (2 / 0 / line-tables-only / 0) | DWARF 5 / CodeView detail | `-g0,-g1,-g` | `debug` | `-g`, `-g:none` | n/a |
| `$strip` | `none, debuginfo, symbols` (none / symbols / debuginfo / symbols) | post-link strip | `strip`, `-s` | `strip` | `jlink --strip-debug` | `strip` for extension modules |
| `$panic` | `unwind, abort` (unwind / unwind / abort / abort) | panic strategy ([`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 2.2) | `-fno-exceptions` | `panic` | n/a | n/a |
| `$overflow_checks` | `true, false` (true / false / false / false) | arithmetic overflow traps | `-ftrapv`, `-fsanitize=signed-integer-overflow` | `overflow-checks` | `Math.*Exact` explicit | n/a (unbounded ints) |
| `$debug_assertions` | `true, false` (true / false / false / false) | `$debug_assert` enabled | `-DNDEBUG` inverse | `debug-assertions` | `-ea` | `__debug__` / `-O` |
| `$rtti` | `true, false` (true / true / false / false) | emit `TypeInfo` / `vtable[-1]` | `-fno-rtti` | n/a | reflection always on | n/a |
| `$keep_docs` | `true, false` (true / false / false / false) | retain docstrings in the binary | n/a | n/a | `-parameters`, `javadoc` separate | `-OO` strips `__doc__` |
| `$zero_allocation` | `true, false` (false / false / true / false) | forbid dynamic `$vmem` allocation in the profile's code | n/a | `#![no_std]` partially | n/a | n/a |
| `$deterministic_timing` | `true, false` (false / false / true / false) | disables data-dependent optimisations (branch-free selects, no speculative devirtualisation) and timing-variable library paths | `-fno-...` partial | n/a | n/a | n/a |
| `$vectorize` | `true, false` (false / true / true / false) | auto-vectorisation | `-ftree-vectorize` | n/a | n/a | n/a |
| `$target_cpu` / `$target_feature` | e.g. `native`, `x86-64-v3`, `+avx512f` (generic) | ISA baseline | `-march`, `-mcpu`, `-mavx512f` | `target-cpu`, `target-feature` | n/a | n/a |
| `$relocation_model` | `pic,pie,static` (pie / pie / static / static) | position independence | `-fPIC`, `-fPIE` | `relocation-model` | n/a | n/a |
| `$inline_threshold` | integer (225 / 275 / 275 / 50, indicative) | inliner cost cap | `-finline-limit` | `inline-threshold` | `-XX:MaxInlineSize` | n/a |
| `$force_frame_pointers` | `true, false` (true / false / false / false) | keep frame-pointer chain for profilers | `-fno-omit-frame-pointer` | `force-frame-pointers` | `-XX:+PreserveFramePointer` | n/a |
| `$sanitize` | list: `address, undefined, thread, memory, leak, vmem, cfi, shadow-stack, hwaddress, memtag` (`[address]` / `[]` / `[]` / `[]`) | instrumentation | `-fsanitize=` | `-Zsanitizer` (nightly) | n/a | n/a |
| `$coverage` | `off, line, branch, mcdc` (off) | `.vprof` counters | `--coverage` | `-C instrument-coverage` | JaCoCo | `coverage.py` |
| `$incremental` | `true, false` (true / false / false / false) | incremental compilation cache in `.cache/` (written by async background I/O, see [`compilation-engine.md`](../engines/compilation-engine.md)) | n/a | `incremental` | n/a | n/a |
| `$unroll_in_debug` | `true, false` (false) | honour `@unroll` at `$opt_level: 0` | | | | |

> **PENDING CONVENTION (R2-A4-07)**: the hyphen-to-underscore key mapping, the `$lto` three-valued form (`true`/`false` as aliases for `full`/`off`), and the keys `$debuginfo`, `$strip`, `$codegen_units`, `$debug_assertions`, `$sanitize`, `$coverage`, `$incremental`, `$target_cpu`, `$target_feature`, `$relocation_model`, `$inline_threshold`, `$force_frame_pointers`, `$unroll_in_debug` are proposed names derived from the CLI `-C` keys; the conventions currently define `$opt_level`, `$lto` (boolean), `$vectorize`, `$panic`, `$overflow_checks`, `$deterministic_timing`, `$rtti`, `$zero_allocation`, `$keep_docs`. See `gaps/A4.md`.

## 3.4 Profile Names, Inheritance & Per-Package Overrides

| Profile | Where defined | Role | Differences from its base |
| :--- | :--- | :--- | :--- |
| `dev` (`$dev`) | built-in (Section 3.1) | edit-compile-debug loop | base of `test` |
| `test` | built-in (implied by `vetra test`; mentioned in Section 3.2 `$keep_docs`) | `$test` / `$fuzz` / `$kat` / `$bench` execution; `--cfg test` active | `dev` + `$debug_assertions` + `$coverage` on request; `$fuzz`/`$kat` retained |
| `release` (`$release`) | built-in | throughput production | |
| `realtime` | built-in | hard real-time, `abort`, no allocation | `release` + `$deterministic_timing` + `$zero_allocation` + `$rtti: false` |
| `size_opt` | built-in | flash-constrained targets | `release` with `$opt_level: z`, `$panic: abort`, `$rtti: false` |
| `$bootstrap` | `.vtramk` ([`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)) | reproducible compiler self-hosting stages: `codegen-units` = 1, deterministic timing, no LTO nondeterminism | selected by `__mk_prof__ <- $bootstrap` |
| `$baremetal` | `.vtramk` | freestanding firmware/kernels | `size_opt`-like, `$zero_allocation`, `$panic: abort`, no `$std` OS layer |
| user-defined | `$profile: ($name <- "x"; $inherits <- "release") { ... }` | custom (`ci`, `fuzz`, `profile-guided`) | **PENDING R2-A4-07**: `$inherits` and `$profile_override` |

Per-package overrides (Cargo `[profile.dev.package."*"]` / `[profile.release.build-override]`): the proposed form is

```vetra
$profile: ($name <- "dev"){
    $opt_level: 0;
    $profile_override: ($package <- "*"){ $opt_level: 2; }              # dependencies optimised even in dev
    $profile_override: ($package <- "vetra-build-tools"; $build <- true){ $opt_level: 3; }   # host build scripts
}
```
Rules: a more specific override wins; `$build_dependencies` are always compiled for the **host** triple with the `$build` override profile ([`modules-and-package-manager.md`](modules-and-package-manager.md)).

## 3.5 Panic Strategy, Overflow & Assertion Semantics per Profile

| Behaviour | `dev` | `release` | `realtime` | `size_opt` |
| :--- | :--- | :--- | :--- | :--- |
| `$panic` | unwinds, runs `$drop`, `$recover` boundaries work | unwinds | **aborts** (no unwinding tables, deterministic latency) | aborts |
| Integer overflow `+ - * ++` | traps (`$panic`) | wraps | wraps | wraps |
| Array/slice index out of range | trap (`E0401`-class index violation) in every profile | trap | trap | trap (never removed) |
| `$debug_assert(cond)` | evaluated | removed | removed | removed |
| explicit `$panic(...)` / `Result` checks | evaluated | evaluated | evaluated | evaluated |
| Division by zero | trap | trap | trap | trap |
| Float exceptions | quiet (IEEE) unless `$fenv` traps requested | quiet | quiet | quiet |
| Stack probes / overflow guard | on | on | on (static stack budget from `--emit-stack-sizes` required) | optional |

Bounds checks and division-by-zero traps are **never** controlled by `$overflow_checks`: removing them requires explicit `$unsafe` unchecked accessors, so a profile switch cannot change memory safety.

## 3.6 Language Version, Edition & Compile-Time Build Constants

These are the compile-time facts a source file can observe about *what is compiling it*. All of them are compile-time values (no runtime execution class).

| Fact | Vetra form | Defined by | C / C++ | Rust | Java | Python |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| package version of the current module | `$version` | module metadata hook ([`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)); value comes from `$version` in `registrar.pkg.yml` | `PROJECT_VERSION` macro via build system | `env!("CARGO_PKG_VERSION")` | `Package.getImplementationVersion()` | `importlib.metadata.version`, `__version__` |
| package / module name | `$package`, `$module`, `$name` | same | n/a / `__FILE__` | `module_path!()`, `env!("CARGO_PKG_NAME")` | `Class.getPackageName()` | `__package__`, `__name__` |
| source file, line | `$file`, `$line` | same (remapped by `--remap-path-prefix`) | `__FILE__`, `__LINE__` | `file!()`, `line!()` | `StackWalker` | `__file__`, `inspect` |
| language edition | `$edition` in `registrar.pkg.yml` (e.g. `"2026"`): selects keyword set, lint defaults and `std` ABI | [`modules-and-package-manager.md`](modules-and-package-manager.md) | `-std=c23`, `__STDC_VERSION__ >= 202311L`; `__cplusplus >= 202302L` | `edition = "2024"` | `--release 21` / `--source` | `sys.version_info >= (3, 13)` |
| minimum toolchain | `$min_vetra` | same (`ERR_PKG_019` when violated) | `cmake_minimum_required` | `rust-version` | `maven-enforcer requireJavaVersion` | `requires-python` |
| active profile / target / feature | `@cfg(profile = ..)`, `@cfg(target_*)`, `@cfg(feature = ..)` | Section 1.3 and Section 10.1 | `NDEBUG`, `__linux__`, `-DFEATURE` | `cfg(...)` | n/a | `sys.platform`, `__debug__` |
| compiler identity / version as a predicate | `@cfg(edition = "2026")`, `@cfg(vetra_version >= "1.0")` | **PENDING R2-A4-15** | `__GNUC__`, `__clang_major__`, `_MSC_VER` | `cfg(version("1.80"))` (unstable) | `Runtime.version()` | `sys.version_info` |
| build timestamp | not provided (non-reproducible) | Section 3.8 | `__DATE__`, `__TIME__` | `env!("SOURCE_DATE_EPOCH")` via build script | `Build-Jdk` manifest | `sysconfig` |

> **PENDING CONVENTION (R2-A4-15)**: the conventions name `$version`, `$edition` and `$min_vetra` but no `@cfg` predicate to branch on language edition or compiler version. Proposed `@cfg(edition = "2026")` and `@cfg(vetra_version >= "1.0")` (SemVer comparison). C offers `__STDC_VERSION__`/`__cplusplus`, Rust `cfg(version(..))` (unstable), Python `sys.version_info`, Java `Runtime.version()`. See `gaps/A4.md`.

Edition rules: an edition changes only *surface* behaviour that is explicitly listed in its release notes (new keywords, tightened lints, new prelude names); it never changes the data layout or the `E####` registry numbers of existing diagnostics. Packages with different editions link together (each crate is compiled under its own edition), exactly as in Rust.

```vetra
$fn:"build_banner"() -> str {
    '''Compile-time constant banner built from module metadata; no runtime lookup.'''
    $ret f"{$package}::{$module} v{$version} ({$file}:{$line})";
}
```

## 3.7 Sanitizers, Debug Information & Strip

| Sanitizer (`$sanitize` entry) | Detects | Overhead (typical) | Tiers / notes |
| :--- | :--- | :--- | :--- |
| `address` (`$asan`) | out-of-bounds, use-after-free on host `$tier2_dram` | 2x time, 2-3x memory | default in `dev`; incompatible with `thread`/`memory` |
| `undefined` (`$ubsan`) | invalid `bool` bit patterns (non `0/1`), misaligned access, invalid shifts, signed overflow beyond `$overflow_checks` | 1.2x | combines with `address` |
| `thread` (`$tsan`) | data races across `$routine` boundaries and OS threads | 5-15x | not with `address`; understands `$atomic` memory orders |
| `memory` (`$msan`) | reads of uninitialised memory | 3x | requires instrumented dependencies |
| `leak` | `$vmem` blocks unreachable at exit | ~0 | part of `address` on Linux |
| `vmem` | tier/ownership violations in `$vmem` (`E8301`-`E8317`) | 1.3x | validates tier tags, allocated-space and checkpoint quota |
| `cfi`, `shadow-stack`, `hwaddress`, `memtag` | control-flow integrity, return-address protection, tagged pointers | 1-10% | hardware-assisted variants need ARMv8.5 MTE / Intel CET |

Debug information: `$debuginfo: 2` emits full DWARF 5 (ELF/Mach-O) or CodeView/PDB (PE); `line-tables-only` is enough for stack traces and sampling profilers; `0` removes it. Split debug info (`.dwo` / `.pdb` next to the binary) is produced when `$strip: debuginfo` is combined with `$debuginfo: 2`, so release binaries stay small while symbolication stays possible (debuggers match the split file by build-id).

## 3.8 Reproducible Builds

A build is reproducible when the same sources, `pkg.lock`, toolchain version, target and profile produce byte-identical artifacts. The compiler guarantees this by: sorting symbol and section order by name hash, normalising paths with `--remap-path-prefix FROM=TO` (which also rewrites `$file`), clamping embedded timestamps to `SOURCE_DATE_EPOCH` when set, and running with `$codegen_units: 1` plus `$incremental: false` in the `$bootstrap` profile. Verification procedure: build twice in clean directories (different absolute paths, different wall-clock time) and compare the SHA-256 of every artifact; any difference is a compiler bug (`E9200`-range toolchain band).

```vetra
$profile: ($name <- "release"){
    $opt_level: 3;
    $lto: "full";
    $codegen_units: 1;           # maximal cross-function optimisation, deterministic partitioning
    $debuginfo: 2;
    $strip: debuginfo;           # split debug info alongside the stripped binary
    $panic: unwind;
    $overflow_checks: false;
    $debug_assertions: false;
}

$profile: ($name <- "ci_fuzz"; $inherits <- "dev"){
    $sanitize: [address, undefined];
    $coverage: branch;
    $overflow_checks: true;
}
```

## 3.9 Upstream Build-Profile Migration Table

| Source setting | Source | Vetra |
| :--- | :--- | :--- |
| `cargo build --release` | Rust | `vetra build --profile=release` |
| `[profile.release] lto = "thin"; codegen-units = 1; panic = "abort"` | Cargo | `$lto: "thin"; $codegen_units: 1; $panic: abort;` |
| `-O2 -DNDEBUG -g` | gcc/clang | `$opt_level: 2; $debug_assertions: false; $debuginfo: 2;` |
| `-fsanitize=address,undefined` | gcc/clang | `$sanitize: [address, undefined];` |
| `-fno-rtti -fno-exceptions` | C++ | `$rtti: false; $panic: abort;` |
| `-Wl,--gc-sections -s` | gcc/clang | `$lto: "full"; $strip: symbols;` (dead-code elimination is part of LTO) |
| `CMAKE_BUILD_TYPE=RelWithDebInfo` | CMake | `$profile: ($name <- "relwithdebinfo"; $inherits <- "release") { $debuginfo: 2; }` |
| `mvn -Pprod`, `-Xlint:all` | Maven/javac | `--profile=release`, `--warn all` |
| `python -O` / `-OO` | CPython | `$debug_assertions: false` / `$keep_docs: false` |
| `__debug__` | Python | `@cfg(debug_assertions)` (pending predicate, R2-A4-06) or `@cfg(profile = "dev")` |

---

# 4. TARGET TRIPLES & CROSS-COMPILATION

## 4.1 Supported Target Triples

The compiler natively supports cross-compiling from any host architecture to any destination target triple:
- `x86_64-unknown-linux-gnu` (Linux CISC)
- `x86_64-pc-windows-msvc` (Windows CISC)
- `aarch64-unknown-linux-gnu` (Linux ARM64 / Neoverse)
- `aarch64-apple-darwin` (macOS Apple Silicon)
- `nvptx64-nvidia-cuda` (NVIDIA GPU PTX)

```vetra
# Compiler invocation for cross-compilation
# vetra build --target=aarch64-unknown-linux-gnu --profile=realtime src/main.vtra
```

## 4.2 Triple Anatomy, CPU Baselines & Cross-Compilation Mechanics

A target triple is `<arch>-<vendor>-<os>[-<env>]`; accelerator and microarchitecture targets use the shortened `<arch>-<runtime>` forms already listed above (`spirv64-vulkan`, `vetra-mpu-v1`).

| Component | Values | `@cfg` predicate it sets | Notes |
| :--- | :--- | :--- | :--- |
| `<arch>` | `x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1` (also the 32-bit forms for embedded) | `target_arch`, `target_pointer_width`, `target_endian` | bootstrap seeds exist for `x86_64` and `aarch64` only ([`docs/vetra/`](../vetra/)); others are produced by the self-hosted compiler |
| `<vendor>` | `unknown`, `pc`, `apple`, `nvidia` | (`target_vendor`, **PENDING R2-A4-06**) | cosmetic except for platform ABIs |
| `<os>` | `linux`, `windows`, `darwin`, `none` (bare-metal), `cuda` | `target_os` | `none` means no `$std` OS layer; `$baremetal` profile |
| `<env>` | `gnu`, `musl`, `msvc` | `target_env` | selects the C ABI / libc for FFI |

Standard CPU baselines for `$target_cpu`:

| x86-64 level | Required features | aarch64 level | Required features |
| :--- | :--- | :--- | :--- |
| `x86-64` (v1) | SSE2 | `armv8.0-a` | NEON, FP |
| `x86-64-v2` | SSE4.2, POPCNT | `armv8.2-a` | FP16, DotProd |
| `x86-64-v3` | AVX2, BMI2, FMA | `armv8.5-a` | MTE, BTI, PAC |
| `x86-64-v4` | AVX-512 F/BW/CD/DQ/VL | `armv9-a` | SVE2 |
| `native` | whatever the build host reports (not reproducible across hosts) | `native` | same |

Cross-compilation rules:
1. `vetra build --target=<triple> --profile=<name>`; the host triple is used for `$build_dependencies`, Phase-0 scripts, `$comptime` evaluation of user code, and proc-macro-like `$@derive` plug-ins; the target triple is used for everything that ends up in the artifact. Constants computed at `$comptime` use **target** sizes and endianness (`size_of[usize]()` is the target's), never the host's.
2. A sysroot (`--sysroot`) supplies the target C library headers/libraries for `@link(...)` FFI; without one, FFI to libc fails at link time with a toolchain diagnostic (`E9200`-range band), not at compile time.
3. Linker selection follows the triple (`ld.lld` for ELF, `link.exe`/`lld-link` for PE, `ld64.lld` for Mach-O), overridable with `-C linker=...`.
4. `@cfg(target_*)` is evaluated against the **target**; code that must run at build time on the host uses the host-only `$build` override profile.
5. Accelerator triples (`nvptx64-nvidia-cuda`, `spirv64-vulkan`) compile only device-side items (accelerator kernels and `$pico_routine` bodies); host/device split compilation embeds the device image in the host object (`fatbin` section) and registers it at load time.
6. `vetrac print target-list`, `target-cpus`, `target-features` enumerate what the installed toolchain supports.

| Upstream concept | Vetra |
| :--- | :--- |
| `rustc --target`, `rustup target add` | `vetra build --target=` (installed targets: `vetrac print target-list`; see [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md)) |
| `clang --target=aarch64-linux-gnu --sysroot=...` | `--target` + `--sysroot` |
| GNU `./configure --host=...` | `--target` (build/host/target are always explicit) |
| Go `GOOS=linux GOARCH=arm64` | `--target=aarch64-unknown-linux-gnu` |
| Zig `zig build -Dtarget=...` | same triple grammar, bundled sysroots are not provided |
| Java `--release N` / `jlink --module-path` | N/A: Vetra binaries are native; the target is a triple, not a JVM release |
| `python -m build --wheel` with cross tags | `--emit=wheel` ([`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)) |

```vetra
@cfg(all(target_arch = "aarch64", target_os = "linux"))
$fn:"cache_line_bytes"() -> uint32 { $ret 64; }

@cfg(all(target_arch = "aarch64", target_os = "darwin"))
$fn:"cache_line_bytes"() -> uint32 { $ret 128; }      # Apple Silicon L1D line

@cfg(target_arch = "x86_64")
$fn:"cache_line_bytes"() -> uint32 { $ret 64; }

$test: "cache_line_is_power_of_two" {
    $var: uint32 n <- cache_line_bytes();
    $std::testing::assert_true($std::math::has_single_bit(n));
}
```

---

# 5. STATE MACHINE PROFILE GATING ($stmac)

State machine implementations can be conditionally specialized across build profiles:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_debug {
    $id: 0;
    $name: "DEBUG_VALIDATION";
    $log_verbose: true;
}

$struct: $state_profiled {
    $id: 1;
    $name: "PROFILED";
    $pmu_counter: uint64;
}

$struct: $state_optimized {
    $id: 2;
    $name: "OPTIMIZED";
}

$struct: $state_realtime_locked {
    $id: 3;
    $name: "REALTIME_LOCKED";
    $wcet_cycles: uint64;
}

$struct: $state_size_minimized {
    $id: 4;
    $name: "SIZE_MINIMIZED";
    $binary_bytes: uint64;
}

$struct: $state_cross_linked {
    $id: 5;
    $name: "CROSS_LINKED";
    $target_triple: str;
}

# Profile-gated state machine driver
$stmac: ($name <- "profile_gated_fsm"; $model <- "finite-state-machines"){
    @cfg(profile = "dev")
    $current_state: &$state_debug;

    @cfg(profile = "release")
    $current_state: &$state_optimized;

    $transition: ($from <- &$state_debug, $to <- &$state_profiled, $guard <- (pmu_attached == true)) {
        $current_state <- &$state_profiled;
    }
    $transition: ($from <- &$state_optimized, $to <- &$state_realtime_locked, $guard <- (rt_mode == true)) {
        $current_state <- &$state_realtime_locked;
    }
    $transition: ($from <- &$state_realtime_locked, $to <- &$state_cross_linked, $guard <- (lto_done == true)) {
        $current_state <- &$state_cross_linked;
    }
}
```

---

# 6. MULTI-SCALE ROUTINE SCHEDULING & MICROPROCESSOR PIPELINING DIRECTIVES

Compile-time pragmas control how functions lower into routine tiers, how loops/DAGs pipeline across execution units, and how `$tc` schedules workers across SMT hyperthreads:

## 6.1 Pipeline & Routine Tier Pragmas
| Directive | Parameters | Effect on Lowering & Runtime Execution |
| :--- | :--- | :--- |
| **`@pipeline`** | `mode = none \| serial \| parallel`, `width = W`, `forwarding = bool` | Selects unpipelined monolithic, `K`-stage serial latched, or `W`-wide superscalar out-of-order `$rob` lowering. |
| **`@routine_tier`** | `language \| micro \| nano \| pico` | Enforces exact frame layout (`2-8 KB` split stack vs. `128-512 B` `$struct` FSM vs. `0 B` GPR/SIMD regs). |
| **`@tc_priority`** | `p0 \| p1 \| p2` | Pins routine dispatch onto `$tc` critical bypass (`$p0`), netpoller/event (`$p1`), or bulk worker (`$p2`) rings. |
| **`@smt_affinity`** | `sibling = bool`, `cluster = id` | Configures `$tc` worker placement and work-stealing locality across SMT hyperthreads on the same physical core. |

```vetra
@routine_tier(nano)
@tc_priority(p0)
@smt_affinity(sibling = true)
@pipeline(mode = parallel, width = 8, forwarding = true)
$nano_routine: "fast_transform_batch"(Arr[float32:1024] in_vec, Arr[float32:1024] out_vec) {
    $par_for: ($i in 0..1024; $tier <- "pico_routine") {
        out_vec[$i] <- (in_vec[$i] * 1.4142135) + 0.5;
    }
}
```

## 6.2 Pragma Semantics, Defaults & Compatibility Matrix

All four pragmas are compile-time; they change *how* ASYNC work is lowered and dispatched, they never make an operation block.

| Pragma | Default when absent | Valid values | Conflicts / diagnostics | Runtime effect |
| :--- | :--- | :--- | :--- | :--- |
| `@pipeline(mode = ...)` | `none` (monolithic) | `none`, `serial`, `parallel` | `width` with `mode = none/serial` is ignored with a warning; `width` must be a power of two in `2..=64` for `parallel` (`E1000`-range otherwise); `forwarding = true` requires `mode != none` | `serial`: `K` latched stages connected by `$latch` boundaries, one item per stage per tick; `parallel`: `W`-wide issue with reservation stations and in-order retirement through `$rob` (reorder-buffer capacity is a `$pl` configuration, see [`std-routines-library.md`](../std/core/std-routines-library.md)) |
| `@routine_tier(...)` | inferred from the declaration keyword (`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) | `language`, `micro`, `nano`, `pico` | tier must match the declaration keyword or be *lower* (a `$routine` may be forced down to `micro` if it fits `128-512 B` of frame; the reverse is an error); `pico` bodies may not allocate (`E_RTN_PICO_ALLOC_FORBIDDEN`, [`std-routines-library.md`](../std/core/std-routines-library.md)) | frame layout: `language` 2-8 KB split stack, `micro` 128-512 B `$struct` state machine, `nano` register-only (`<= 64 B`), `pico` vector-lane registers (0 B stack) |
| `@tc_priority(...)` | `p2` (bulk) | `p0`, `p1`, `p2` | `p0` rings are small (default 256 slots) and rejected for routines that can allocate unbounded memory or take blocking locks (`SYNC-GATE` calls are disallowed in `p0` bodies except the atomic slot commit) | `p0` critical bypass, `p1` netpoller/event, `p2` bulk worker ring; `p0` is never preempted by `p2` work |
| `@smt_affinity(...)` | `sibling = false` | `sibling = bool`, `cluster = id` | `cluster` ids must exist in the `$tc` topology (`ERR_RTN_*` at spawn if not) | `sibling = true` prefers the SMT sibling hyperthread for work stealing, keeping data in the shared L1/L2 |

Order of application: `@cfg` -> `@routine_tier` -> `@pipeline` -> `@tc_priority` -> `@smt_affinity`; the same combination on the same item in a different order is equivalent. These pragmas may also appear on `$pl` and `$stmac` headers (`@tc_priority` on a `$pl` is the default for all its stages; a stage can override it).

Cross-language map: OpenMP `schedule(static|dynamic)` / `num_threads` -> `@pipeline(width = N)` + `@tc_priority`; Rust Rayon `ThreadPoolBuilder::num_threads` -> `$tc` configuration; Java `Thread.setPriority` / `ForkJoinPool` parallelism -> `@tc_priority` / `$tc`; Python `asyncio` task priority (none) -> `@tc_priority`; C++ `std::execution::par_unseq` -> `@pipeline(mode = parallel)`; Linux `sched_setaffinity` / `pthread_setaffinity_np` -> `@smt_affinity`.

```vetra
@routine_tier(micro)
@tc_priority(p1)
@pipeline(mode = serial, forwarding = true)
$micro_routine: "decode_frame"(Arr[uint8:256] raw) -> uint32 {
    '''Serial 4-stage decode; each stage boundary is a $latch, forwarding bypasses read-after-write bubbles.'''
    $ret raw |> parse_header_stage |> verify_crc_stage |> extract_payload_len_stage;
}

@routine_tier(pico)
@tc_priority(p2)
@pipeline(mode = parallel, width = 16, forwarding = false)
$pico_routine: "scale_lane"(Arr[float32:16] lanes, float32 k) -> Arr[float32:16] {
    $ret lanes @* k;          # lane-wise multiply, no frame, no allocation
}
```

---

# 7. CONDITIONAL SYMBOL-EXISTENCE DIRECTIVES (`$iffn`, `$ifcls`, `$ifstruct`, ... & `$endif`)

Complementing `@cfg(...)` architectural/feature gating, Vetra provides a complete C `#ifdef`/`#ifndef`/`#endif`-style **kind-aware symbol-existence conditional compilation family**. Every directive supports both the canonical `$`-prefixed form (`$iffn`, `$ifcls`, `$ifstruct`, ..., `$endif`) and bare/preprocessor keyword aliases (`iffn`, `ifcls`, `ifstruct`, ..., `endif`).

## 7.1 Exhaustive Symbol-Existence Directive Matrix

| Positive Directive (`Exists & Kind Matches`) | Negated Form (`Absent`) | Target Construct Checked in `ConcurrentFwdSymTable` / `$export` |
| :--- | :--- | :--- |
| **`$iffn(sym)`** / `iffn(sym)` | **`$ifnfn(sym)`** | Any callable function (`$fn`), `$async $fn`, or generic function |
| **`$ifroutine(sym)`** / `ifroutine(sym)` | **`$ifnroutine(sym)`** | Multi-scale `$routine`, `$micro_routine`, `$nano_routine`, or `$pico_routine` (specific variants: `$ifmicro_routine`, `$ifnano_routine`, `$ifpico_routine`) |
| **`$ifcls(sym)`** / `ifcls(sym)` | **`$ifncls(sym)`** | Any class or object (`$cls` / `$class` / `$obj`) visible in active or `$namespace` scope |
| **`$ifstruct(sym)`** / `ifstruct(sym)` | **`$ifnstruct(sym)`** | Any `$struct` (including state-machine `$state_*` structs) |
| **`$iftrait(sym)`** / `iftrait(sym)` | **`$ifntrait(sym)`** | Any `$trait` interface contract |
| **`$ifenum(sym)`** / `ifenum(sym)` | **`$ifnenum(sym)`** | Any `$enum` algebraic or flag type |
| **`$ifstmac(sym)`** / `ifstmac(sym)` | **`$ifnstmac(sym)`** | Any state machine (`$stmac` / `$statemachine`) |
| **`$ifvar(sym)`** / `ifvar(sym)` | **`$ifnvar(sym)`** | Any variable binding (`$var` / `let`) in module/local scope |
| **`$ifconst(sym)`** / `ifconst(sym)` | **`$ifnconst(sym)`** | Any compile-time `$const` symbol or enum constant |
| **`$ifstatic(sym)`** / `ifstatic(sym)` | **`$ifnstatic(sym)`** | Any `$static` binding |
| **`$ifdec(sym)`** / `ifdec(sym)` | **`$ifndec(sym)`** | Any `$dec` custom decorator or `$@`-attachable target |
| **`$ifpl(sym)`** / `$ifpipe(sym)` | **`$ifnpl(sym)`** | Any `$pl` / `$pipeline` workflow |
| **`$ifppl(sym)`** / `ifppl(sym)` | **`$ifnppl(sym)`** | Any differentiable `$ppl` / `$parampipeline` |
| **`$ifcl(sym)`** / `$ifrule(sym)` | **`$ifncl(sym)`** | Any `$cl` conditional logic rule table |
| **`$ifbuf`**, **`$ifreg`**, **`$ifarr`**, **`$iflist`**, **`$iftuple`**, **`$ifdict`**, **`$ifset`**, **`$iftree`**, **`$ifgraph`**, **`$ifht`**, **`$ifqueue`**, **`$ifll`** | **`$ifnbuf`** .. **`$ifnll`** | Any named built-in container instance/alias (`$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$tree`, `$graph`, `$ht`, `$queue`, `$ll`) |
| **`$ifparam`**, **`$ifpbuf`**, **`$ifpreg`**, **`$ifplist`**, **`$ifpdict`**, **`$ifpshard`**, **`$ifpslice`**, **`$ifparray`** | **`$ifnparam`** .. **`$ifnparray`** | Any named parametric training container (`$param`..`$parray`) |
| **`$ifmod(sym)`**, **`$ifpkg(sym)`**, **`$ifns(sym)`**, **`$ifexport(sym)`** | **`$ifnmod`** .. **`$ifnexport`** | Loaded module, installed `$pkg`, active `$namespace`, or `$export` symbol |
| **`$ifdef(sym)`** / `ifdef(sym)` | **`$ifndef(sym)`** / `ifndef(sym)` | General kind-agnostic symbol/macro/profile flag existence (strict C `#ifdef`/`#ifndef` parity) |

- **Branch Combinators & Termination**: Every `$if*` block supports optional chained **`$elif <cond_directive>`** (e.g. `$elifcls(BackupEngine)` or `$elif(FEATURE_V2)`), optional **`$else`** (or bare `else`), and MUST close with **`$endif`** (or bare `endif`).
- **Boolean Composition**: Inside `$iffn(...)` / `$ifdef(...)` / `$elif(...)`, boolean `&&`, `||`, `!` compose multiple checks on one guard (e.g. `$ifcls(CudaKernel) && $iffn(launch_cuda_fft)`).

## 7.2 Interaction with Worker-1 ($\Delta$-Ahead `__par_dep__`) & Dead-Branch Stripping
1. **Ahead-of-Line Discovery**: When Phase-0 `__par_dep__` is enabled (default `"on"`), Worker 1 scans ahead by $\Delta$ (or completes the current module pass on directive fence hit) so `$iffn(helper_later)` / `$ifcls(DriverImpl)` evaluates to **`true` even if `helper_later` or `DriverImpl` is declared further down in the file**. When `__par_dep__ <- "off"`, only symbols defined strictly *above* the directive evaluate `true`.
2. **Zero AST Leakage in Untaken Branches**: Tokens inside an untaken `$if*` branch are skipped at lexical/pre-AST level after brace/directive matching—referencing missing types/headers inside the disabled branch emits **zero compilation errors**, zero interpreter overhead, and zero binary bloat.

```vetra eol
# Kind-aware symbol-existence conditional blocks ($iffn, $ifcls, $ifstruct, $elif, $else, $endif)
$iffn(fast_avx512_matmul) {
    $var: bool has_fast_gemm <- true;
} $elifcls(FallbackCpuMatmul) {
    $var: FallbackCpuMatmul fallback <- FallbackCpuMatmul::new();
} $else {
    log("No MatMul backend compiled; running scalar path");
}
$endif

$ifstruct(TelemetryPacketV2)
    $fn:"decode_packet"(TelemetryPacketV2 pkt) -> u64 { $ret pkt.seq_id; }
$else
    $fn:"decode_packet_legacy"(u64 raw_id) -> u64 { $ret raw_id; }
$endif
```

## 7.3 Evaluation Rules, Nesting & Diagnostics for `$if*` Directives

| Topic | Rule |
| :--- | :--- |
| Symbol lookup scope | the directive sees symbols visible at its source position in the module being compiled plus everything reachable through `$import` / `at $env:...` already processed; symbols from modules that have not been loaded yet are invisible (`false`) |
| Order of evaluation | directives are evaluated during the same pass that discovers declarations; with `__par_dep__ <- "on"` (default) the pass defers a directive until its module's declaration scan completes or the Delta-ahead window covers the symbol, so declaration order inside one module does not matter; with `"off"` only earlier declarations count |
| Kind matching | `$iffn(sym)` is `true` only if `sym` exists **and** is a function; a struct named `sym` makes `$iffn(sym)` false and `$ifstruct(sym)` true. `$ifdef(sym)` ignores kind |
| Aliases | `$ifstruct(Alias)` follows `alias` / `as` import renames; the *local* name is what is tested |
| Nesting | blocks nest to any depth; each `$endif` closes the innermost open `$if*`; `$elif` / `$else` after `$else` is an error; branches must be balanced within one module file (a directive block cannot span files) |
| Placement | at module top level, inside `$cls`/`$struct`/`$stmac` bodies (member level) and inside function bodies (statement level); not inside expressions |
| Untaken branch | skipped lexically after brace matching: no name resolution, no type checking, no diagnostics other than lexical errors (`E0812`/`E0813` for unterminated comments/strings are still reported) |
| `@cfg` vs `$if*` | `@cfg` = ISA/OS/profile/feature facts from the build; `$if*` = presence of *source-level symbols*; combine with `&&`/`||`/`!` inside `$ifdef(...)` but never mix an `@cfg` predicate into a `$if*` condition (use nested directives) |
| Diagnostics | unterminated block (`$if*` without `$endif`) and stray `$else` / `$elif` / `$endif`: syntax-band errors `E0600`-`E0800`, reported at the opening directive; unknown directive kind (`$ifwidget`): `E0600`-range "unknown directive" with a did-you-mean list of the matrix in 7.1 |
| Execution class | none (compile-time) |

Parity with the C preprocessor: `$ifdef` / `$ifndef` / `$elif` / `$else` / `$endif` are positionally equivalent to `#ifdef` / `#ifndef` / `#elif` / `#else` / `#endif`; the kind-aware variants have no C equivalent (C++ approximates them with `requires` / SFINAE / `if constexpr (requires { ... })`, Rust with `cfg(accessible)` (unstable), Java/Python with reflection or `hasattr` at runtime).

```vetra
$import: $std::simd;

$ifdef(HAVE_FAST_CRC)
    $fn:"crc32c"(Slice[uint8] data) -> uint32 { $ret fast_crc32c(data); }
$eliffn(table_crc32c)
    $fn:"crc32c"(Slice[uint8] data) -> uint32 { $ret table_crc32c(data); }
$else
    $fn:"crc32c"(Slice[uint8] data) -> uint32 {
        # bitwise reference implementation: always available, constant-time per byte
        $var: uint32 crc <- 0xFFFF_FFFF;
        for ($var: uint32 b in 0..data.len()) {
            crc = crc ^ (data[b] as uint32);
            for ($var: uint8 k in 0..8) {
                crc = (crc & 1) != 0 ? ((crc >&s 1) ^ 0x82F6_3B78) : (crc >&s 1);
            }
        }
        $ret ~crc;
    }
$endif

$test: "crc32c_check_vector" {
    $std::testing::assert_eq(crc32c(b"123456789"), 0xE306_9283);   # CRC-32C catalogue check value
}
```

---

# 8. TENSOR ENGINE OPTIMIZATION DIRECTIVES & HARDWARE TILE GATING

Vetra provides compiler directives and optimization pragmas specifically governing the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

## 8.1 Tensor Directive Table

| Directive / Pragma | Target Operations | Compiler Optimization & Hardware Action |
| :--- | :--- | :--- |
| **`@tensor_opt("fuse_graph")`** | `@`, `@*`, `@@`, `*@` | Fuses elementwise, reduction, and matrix multiplications into monolithic VIR SSA kernels. |
| **`@tensor_opt("cuda_graph")`** | Loop streams | Automatically captures static accelerator kernel launches into non-blocking CUDA graphs. |
| **`@tensor_opt("diagconv_virtual")`**| `$diagconv` | Enforces zero-physical-memory virtual strided view lowering ($\Delta \text{Bytes} = 0$). |
| **`@tensor_opt("einsum_precompile")`**| `$einsum` | Invokes the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`) at compile time to freeze optimal contraction trees. |
| **`@target_tile("tensorcore")`** | GEMM & contractions | Directs `@` and `$einsum` sub-graphs to NVIDIA TensorCore or Intel AMX systolic matrix engines. |

```vetra
@tensor_opt("fuse_graph", "diagconv_virtual", "einsum_precompile")
$fn:"optimized_transformer_block"(Tensor[float32:3] X, Mat[float32] W, Vec[float32] diag_scales) -> Tensor[float32:3] {
    $var: Tensor[float32:3] proj <- X @ W;                           # Fused matrix multiplication
    $var: Mat[float32] S <- $diagconv(diag_scales);                  # Zero-memory virtual diagonal tensor
    $var: Tensor[float32:3] out <- $einsum("bij,bjk->bik", proj, S); # Compile-time regex-parsed einsum
    $ret out;
}
```

## 8.2 Directive Grammar, Conflicts & Upstream Map

| Directive | Argument grammar | Conflicts / diagnostics | Execution class of the lowered work | Upstream analogue |
| :--- | :--- | :--- | :--- | :--- |
| `@tensor_opt("fuse_graph")` | one or more string option names (comma separated or repeated) | unknown option name: `E1000`-range with did-you-mean; fusing across an `$await` boundary is refused with a note (the graph is cut there) | fused kernel runs `ASYNC` on the accelerator stream; host never blocks (`E9006` `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION` if code forces a host sync inside the graph) | XLA fusion, `torch.compile` (Inductor), TVM Relay `FuseOps`, TensorRT layer fusion |
| `@tensor_opt("cuda_graph")` | optional `warmup = N` | dynamic shapes inside the captured region are an error; allocation inside capture must use the graph-private pool | graph launch is a single `ASYNC` submission; replay cost is O(1) launches | CUDA Graphs, `torch.cuda.CUDAGraph`, HIP graphs |
| `@tensor_opt("diagconv_virtual")` | none | forces the zero-byte virtual view; writes through the view promote it (copy-on-write) with warning `diagconv_promoted` | pure | NumPy `np.diag` (copy), PyTorch `torch.diag_embed` (copy) |
| `@tensor_opt("einsum_precompile")` | none | applies only to `$einsum` with literal equations; non-literal equation: warning, runtime planning; parse failure: `E9005` | planning at compile time; execution as `@` | `opt_einsum.contract_path`, `torch.einsum` planner |
| `@target_tile("tensorcore")` | also `"amx"`, `"mfma"`, `"xmx"`, `"sme"` | tile not available for the target triple: falls back with warning `tile_unavailable` (an error under `--deny tile_unavailable`); dtype/shape that the tile cannot take (e.g. `float64` on TensorCore-int8) falls back per-op | `ASYNC` on the accelerator stream or inline AMX/SME instructions on CPU | cuBLAS/CUTLASS tensor cores, oneDNN AMX, ROCm MFMA, Arm SME |

Numerics note: fusion and tile selection may change accumulation order and precision (TF32, FP16 accumulate) compared with the unfused graph; `$deterministic_timing` profiles disable the reassociating options. Tests that compare fused and unfused results use `==` (tolerance), not `===`.

```vetra
@tensor_opt("fuse_graph", "einsum_precompile")
@target_tile("tensorcore")
$fn:"attention_scores"(Tensor[float16:3] Q, Tensor[float16:3] K) -> Tensor[float16:3] {
    '''Q K^T / sqrt(d) with the contraction plan frozen at compile time.'''
    $ret $einsum("bqd,bkd->bqk", Q, K) * (1.0 / 8.0);     # d = 64: scores before the softmax
}
```





---

# 9. LINEAR ALGEBRA & POLYNOMIAL OPTIMIZATION DIRECTIVES (`$vec`, `$mat`, `$tensor`, `$poly`)

Vetra defines build directives and pragmas governing the execution of `$vec`, `$mat`, `$tensor`, and `$poly` operations ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

## 9.1 Linear-Algebra Directive Table

| Directive / Pragma | Target Construct | Compiler Action & Hardware Dispatch |
| :--- | :--- | :--- |
| **`@simd_align(64)`** | `$vec`, `$mat` | Aligns underlying memory buffers to 64-byte boundaries for AVX-512 and ARM SVE2 streaming load instructions. |
| **`@poly_opt("fft_threshold: 128")`** | `$poly` multiplication (`*`) | Directs the compiler to switch from Karatsuba convolution to FFT/NTT polynomial convolution when degree $\ge 128$. |
| **`@linalg_backend("accelerator")`** | `$mat`, `$solve`, `$eigval` | Routes matrix decompositions (LU, QR, SVD, Cholesky) to hardware matrix accelerator engines or optimized BLAS/LAPACK kernels. |
| **`@tensor_layout("contiguous")`** | `$tensor` slices | Coalesces non-contiguous strided tensor slices into contiguous scratchpad memory prior to compute-intensive contraction passes. |

```vetra eol
@simd_align(64)
@poly_opt("fft_threshold: 64")
@linalg_backend("accelerator")
$fn:"spectral_signal_analysis"($vec[f64, 1024] signal, $mat[f64, 1024, 1024] kernel_mat) -> $vec[f64, 1024] {
    $var: filtered <- kernel_mat @ signal         # Accelerated matrix-vector product
    $var: p_filt   <- $poly[f64]::from_vec(filtered)
    $var: p_sq     <- p_filt * p_filt             # Dispatches to FFT polynomial convolution
    $ret p_sq.to_vec()
}
```

## 9.2 Directive Semantics & Upstream Map

| Directive | Semantics | Diagnostics | Upstream analogue |
| :--- | :--- | :--- | :--- |
| `@simd_align(N)` | `N` must be a power of two in `16..=4096`; applies to the allocation of `$vec` / `$mat` buffers and to struct fields of those types; the allocator returns memory in `$tier0_cache`/`$tier2_dram` aligned to `N`; misaligned views created later from this buffer are tracked and take the unaligned load path | `N` not a power of two: `E1000`-range; larger than the page size: `E1000`-range | `alignas(64)`, `std::aligned_alloc`, `#[repr(align(64))]`, NumPy aligned arrays |
| `@poly_opt("fft_threshold: N")` | degree at which `$poly` multiplication switches from schoolbook (below 16) -> Karatsuba (16..N) -> FFT/NTT (>= N); `float` coefficients use complex FFT with error bound $O(\epsilon \log n \cdot \|p\|\|q\|)$; integer/modular coefficients use NTT (exact) | `N < 16`: warning and clamp; unsupported coefficient type for NTT (no suitable prime): falls back to Karatsuba | `numpy.polynomial.polynomial.polymul` (direct), FLINT/NTL `fmpz_poly_mul`, `scipy.signal.fftconvolve` |
| `@linalg_backend("accelerator")` | route decompositions (LU, QR, SVD, Cholesky, eigen) to a device library or the reference kernels; other values: `"reference"` (portable pure-Vetra), `"blas"` (vendor BLAS/LAPACK-compatible), `"auto"` (default) | backend unavailable for the target: falls back with warning; `ERR_MAT_SINGULAR` (`E9104`) and `ERR_MAT_NON_POSITIVE_DEFINITE` (`E9105`) are raised identically by all backends | `cuSOLVER`, `LAPACK` / OpenBLAS / MKL, `torch.linalg`, Eigen backends |
| `@tensor_layout("contiguous")` | copy non-contiguous strided slices into a contiguous scratch tile in `$tier0_cache`/`$tier1_vram` before a contraction; scratch lifetime = the expression; `"strided"` (no copy), `"channels_last"`, `"tiled(N,M)"` other values | tile larger than the scratch budget: spills to `$tier2_dram` with warning `layout_spill` | `np.ascontiguousarray`, `torch.contiguous()`, `memory_format=channels_last` |

Execution class: all four are compile-time hints; the operations they steer are `ASYNC` only when an operand lives in `$tier1_vram`/`$tier3_cxl` and the engine selects an accelerator stream (see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 11.1).

```vetra
@simd_align(64)
@linalg_backend("auto")
$fn:"solve_normal_equations"($mat[f64, 512, 64] X, $vec[f64, 512] y) -> $vec[f64, 64] {
    '''Least squares via the normal equations: (X^T X) w = X^T y. Raises E9104 / E9105 on singular or non positive definite Gram matrices.'''
    $var: gram <- X.T @ X;               # 64 x 64, symmetric positive semi-definite
    $var: rhs  <- X.T @ y;               # 64
    $ret $solve(gram, rhs);              # Cholesky when positive definite, LU otherwise
}
```



---

# 10. ATTRIBUTE CATALOG, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 10.1 `@cfg` Predicate Keys & Boolean Combinators
`@cfg(...)` accepts atomic predicates and nested combinators `all(...)`, `any(...)`, `not(...)`:

| Predicate Key | Example Values | Meaning |
| :--- | :--- | :--- |
| `target_arch` | `"x86_64"`, `"aarch64"`, `"riscv64"`, `"nvptx64"`, `"spirv64"`, `"vetra-mpu-v1"` | Target CPU/GPU/MPU ISA |
| `target_os` | `"linux"`, `"windows"`, `"macos"`, `"none"` (bare-metal) | Target OS |
| `target_env` | `"gnu"`, `"musl"`, `"msvc"`, `""` | Target C/ABI runtime |
| `target_endian` | `"little"`, `"big"` | Byte order |
| `target_pointer_width` | `"32"`, `"64"` | Native pointer bit-width |
| `target_feature` | `"avx512f"`, `"sve2"`, `"neon"`, `"rvv"` | Enabled ISA extension |
| `profile` | `"dev"`, `"release"`, `"realtime"`, `"size_opt"` | Active build profile |
| `feature` | `"gpu_accel"`, ... | Cargo/pkg feature flag in `registrar.pkg.yml` |
| `test` | bare `@cfg(test)` | Active only during `vetra test` |

```vetra
@cfg(all(target_arch = "x86_64", any(target_feature = "avx512f", target_feature = "avx2"), not(profile = "size_opt")))
$fn:"simd_fast_path"(Arr[float32:64] buf) -> float32 {
    $ret buf[0];
}
```

## 10.2 Cross-Language Directives, Attributes & Preprocessing Comparison

| Capability | Vetra | C (C23) | C++ (C++20/23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Conditional compilation | `@cfg(...)`, `$iffn`/`$ifdef`..`$endif` | `#ifdef`, `#if` | `#ifdef`, `if constexpr` | `sys.platform` runtime / `TYPE_CHECKING` | `#[cfg(...)]` | None (runtime `if`) |
| Inlining hint | `@inline(always \| never)` | `inline` / `__attribute__` | `inline` / `[[gnu::always_inline]]` | None | `#[inline(always \| never)]` | JIT automatic |
| Hot / cold hints | `@hot`, `@cold` | `__attribute__((hot/cold))` | `[[likely]]` / `[[unlikely]]` | None | `#[cold]` / `likely` | JVM profile |
| Loop unrolling | `@unroll(N)` | `#pragma GCC unroll N` | `#pragma unroll` | None | LLVM auto | JIT automatic |
| Symbol-kind existence | `$iffn`, `$ifcls`, `$ifstruct`, `$ifstmac` | `#ifdef` (macros only) | `requires` / SFINAE | `hasattr` (runtime) | `#[cfg(accessible)]` (unstable) | Reflection |
| Layout / ABI / safety attrs | `@must_use`, `@deprecated`, `@noreturn`, `@repr`, `@align`, `@no_mangle` | `[[nodiscard]]`, `_Alignas`, `[[deprecated]]` | `[[nodiscard]]`, `[[noreturn]]`, `[[deprecated]]`, `alignas` | `@deprecated` (PEP 702) | `#[must_use]`, `#[repr(C)]`, `#[deprecated]`, `#[no_mangle]` | `@Deprecated`, `@SuppressWarnings` |

- **Standard Safety, ABI & Diagnostic Attributes (`DIR-ATTR-001`)**: Vetra recognizes `@deprecated(since, note)`, `@must_use`, `@noreturn` (paired with `-> !`), `@likely` / `@unlikely`, `@repr(C)` / `@repr(packed)` / `@align(N)`, and `@no_mangle` / `@link_name("sym")` on `$fn`, `$struct`, and `$enum` declarations.

## 10.3 Edge Cases & Diagnostic Rules
1. **Conflicting Pragmas**: Applying both `@inline(always)` and `@inline(never)` on the same `$fn` is a compile-time error (`E0001`–`E0999` range).
2. **Unclosed `$if*` Block**: Missing `$endif` (or `endif`) before EOF or mismatched `$else`/`$elif` fails Phase-0/preprocessor scanning immediately.
3. **`$rtti: false` Enforcement**: In `realtime` and `size_opt` profiles (`$rtti: false`), any dynamic `$typeid(*poly_ref)` or `$dyn_cast` triggers `E1488`; compile-time `$type_traits` and `type_name_of[T]()` remain valid.
4. **Zero-Allocation Enforcement**: Under `$zero_allocation: true`, any call that lowers to dynamic `$vmem` heap allocation (instead of stack, `$rodata`, or pre-allocated arena) fails compilation.
5. **Untaken `@cfg` vs `$if*`**: Tokens inside an untaken `$if*`..`$endif` block are skipped lexically (allowing references to platform-specific types that do not exist on the host); tokens inside `@cfg(...)` must still parse syntactically.
6. **Profile-key typos**: an unknown `$profile` key is a diagnostic naming the nearest valid key (`ERR_CLI_BAD_CODEGEN_OPTION`, [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)); keys are never silently ignored.
7. **Profile versus `@cfg(profile = "...")`**: `@cfg(profile = "x")` is true only for the *active* profile name, not for profiles it inherits from (`@cfg(profile = "dev")` is false in `test`); use `@cfg(test)` for test-only code and an explicit `any(profile = "dev", profile = "test")` otherwise.
8. **Profile and ABI**: changing `$panic` between `unwind` and `abort`, `$rtti`, or `$overflow_checks` changes generated code but never the data layout or exported symbol names; mixing crates compiled with different `$panic` settings links only if the callee's strategy is `abort` or both are `unwind` (otherwise `E9200`-range toolchain diagnostic at link time).
9. **Directive scope**: attributes and `$if*` directives are not inherited by macro-like `$@derive` expansions; the generated items are gated by the attribute on the `$@derive` target itself.
10. **LTO and `@inline(never)`**: `@inline(never)` survives full LTO; `@cold` functions may still be merged by identical-code-folding (ICF) unless `@no_mangle` or address-taken.

## 10.4 Platform, Performance & Testing Guidance
- **Cross-Compilation**: Use `vetra build --target=<triple> --profile=<name>`; test all supported triples (`x86_64`, `aarch64`, `nvptx64`) in CI.
- **LTO & Binary Size**: `size_opt` (`-Oz` + full LTO + `$rtti: false` + `-C panic=abort`) minimizes flash/ROM footprint for embedded targets.
- **Testing**: Verify `@cfg` branches with `vetra check --target=...` for each target triple, and test `$iffn`/`$ifcls` with both `__par_dep__ <- "on"` and `__par_dep__ <- "off"`.

## 10.5 Cross-Links
- Phase-0 `__comp_*__` & `__mk_*__` controls: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
- Build profiles & `.vtramk` integration: [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)
- `@cfg` and attributes apply to `$module` declarations and items of a `vpi.vtra` like to any module item; a `$module` pruned by `@cfg` is not resolved and not an orphan. Directory packages: [`modules-and-package-manager.md`](modules-and-package-manager.md) Section 10
- Diagnostic suppression (`@warn.allow`, `@error.deny`): [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
- Normative `$std::testing` assertions (`assert_eq`, `assert_ne`, `assert_true`, `assert_false`, `assert_close`, `$fail`, `$match`): [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md)

---

# 11. FLOATING-POINT ENVIRONMENT (`$fenv`) & VERIFICATION DIRECTIVES (`$fuzz`, `$kat`)

## 11.1 Scope-Local IEEE 754 Rounding & Exception Control (`MATH-GAP-2`)

By default, all `float32` and `float64` operations execute in IEEE 754 **round-to-nearest-even** (`FE_TONEAREST`) mode. When interval arithmetic, certified numerical bounds, or hardware-accurate rounding control is required, Vetra provides:
1. **Declarative Scope Directive (`$fenv`)**: `$fenv: ($round <- FE_DOWNWARD | FE_UPWARD | FE_TOWARDZERO | FE_TONEAREST) { ... }` sets the hardware rounding mode (MXCSR on x86-64, FPCR on ARM64) for the lexical block and emits a compiler barrier preventing constant-folding or FMA reordering across the boundary.
2. **RAII Guard (`$std::numerics::fenv::RoundingGuard`)**: Programmatic guard that saves the caller's MXCSR/FPCR control word on construction and restores it deterministically in `$drop` (on normal return, `?`, or `$panic` unwind).
3. **Sticky Exception Inspection**: `$std::numerics::fenv::fetestexcept(mask)` and `feclearexcept(mask)` inspect/clear `FE_INVALID`, `FE_DIVBYZERO`, `FE_OVERFLOW`, `FE_UNDERFLOW`, and `FE_INEXACT` per thread.

### Rules & Edge Cases (`MATH-GAP-2`)
- **Thread-Local Isolation**: `$fenv` and `RoundingGuard` mutate only the calling OS thread / `$routine` FPU state; they never leak across `$routine` suspension points (the scheduler saves/restores FPU control words on context switch).
- **Constant-Folding Barrier**: Compile-time `$const` evaluation inside a non-default `$fenv` block is forbidden (`E5000`-range diagnostic) unless evaluated with explicit `FE_TONEAREST`.
- **Nested Scopes**: Nested `$fenv` blocks stack cleanly; exiting the inner block restores the outer block's mode, not the global default.

```vetra
$import: { $std::numerics::fenv; $std::testing; }

$fn:"interval_add"(float64 a, float64 b) -> (float64, float64) {
    $var: float64 lo <- 0.0;
    $var: float64 hi <- 0.0;

    $fenv: ($round <- fenv::FE_DOWNWARD) {
        lo = a + b;
    }
    {
        $var: fenv::RoundingGuard _g <- fenv::RoundingGuard::new(fenv::FE_UPWARD);
        hi = a + b;
    } # _g.$drop() restores FE_TONEAREST here
    $ret (lo, hi);
}
```

## 11.2 Fuzzing (`$fuzz`) & Known-Answer-Test (`$kat`) Directives (`GAP-SD-03`)

Complementing `$test` and `$bench`, Vetra provides two built-in verification directives executed by `vetra fuzz` and `vetra test`:

1. **`$fuzz: "name"(max_len: N) { |Slice[uint8] data| ... }`**:
   - Invokes the coverage-guided libFuzzer/Sanitizer engine (`testing-and-benchmarking.md`) with bounded input length `max_len` (default `4096` bytes if omitted).
   - Enforces `$vmem` leak checking, AddressSanitizer/UBSan bounds checks, and panic isolation per iteration.
   - Crashing or panicking inputs are minimized and persisted to `tests/fuzz/artifacts/<name>/`.
2. **`$kat: "name"(vectors: "path.rsp") { |KatRecord rec| ... }`**:
   - Parses NIST CAVP (`.rsp`), Wycheproof (`.json`), or hex-encoded known-answer test vector files relative to the package root at test time.
   - Streams each `KatRecord` into the body; any assertion failure via `$std::testing` (`assert_eq`, `assert_true`, `assert_close`, `$fail`) reports the exact vector `id` / line number and aborts that test case.

### Rules & Edge Cases (`GAP-SD-03`)
- **Profile Gating**: Both `$fuzz` and `$kat` are stripped from `release`, `realtime`, and `size_opt` binaries unless `--cfg test` is active (zero binary footprint in production).
- **Missing Vector File**: If `vectors: "path.rsp"` cannot be resolved or fails schema parsing, `vetra test` fails with `ERR_CLI_BUILD_FILE_MISSING` / `E8600`-range file-format diagnostic rather than silently skipping the suite.
- **Pure-Vetra Example**:

```vetra
$import: { $std::crypto::aead; $std::testing; }

$fuzz: "aead_decrypt_no_panic"(max_len: 2048) { |Slice[uint8] data|
    $if (data.len() >= 28) {
        $var: Slice[uint8] key <- data[0..16];
        $var: Slice[uint8] nonce <- data[16..28];
        $var: Slice[uint8] ct <- data[28..data.len()];
        $var: _ <- aead::aes_gcm_open(key, nonce, ct);
    }
}

$kat: "nist_cavp_aes128_gcm"(vectors: "tests/vectors/gcmDecrypt128.rsp") { |KatRecord rec|
    $var: Result[Bytes, CryptoError] pt <- aead::aes_gcm_open(
        rec.bytes("Key"), rec.bytes("IV"), rec.bytes("CT")
    );
    $match (pt) {
        Ok(plain) => $std::testing::assert_eq(plain, rec.bytes("PT"), "CAVP plaintext mismatch"),
        Err(_) => $std::testing::assert_true(rec.expect_fail(), "Unexpected CAVP failure")
    }
}
```

## 11.3 Floating-Point Environment: Upstream Parity, Modes & Contraction Rule

### a. Rounding modes and per-ISA control state
| Vetra constant | Meaning | x86-64 | AArch64 | C `<fenv.h>` | Java | Python |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `FE_TONEAREST` | round to nearest, ties to even (default) | MXCSR.RC = 00 (and x87 CW.RC) | FPCR.RMode = 00 | `FE_TONEAREST` | default (`strictfp` is implicit since Java 17) | default; `decimal.ROUND_HALF_EVEN` for decimals |
| `FE_DOWNWARD` | toward $-\infty$ | RC = 01 | RMode = 10 (RM) | `FE_DOWNWARD` | `BigDecimal` only | `decimal.ROUND_FLOOR` |
| `FE_UPWARD` | toward $+\infty$ | RC = 10 | RMode = 01 (RP) | `FE_UPWARD` | `BigDecimal` only | `decimal.ROUND_CEILING` |
| `FE_TOWARDZERO` | truncate | RC = 11 | RMode = 11 (RZ) | `FE_TOWARDZERO` | `BigDecimal` only | `decimal.ROUND_DOWN` |

| Exception flag | Raised by | Sticky bit |
| :--- | :--- | :--- |
| `FE_INVALID` | `0/0`, `inf - inf`, `sqrt(-1)`, signalling NaN operand | MXCSR.IE / FPSR.IOC |
| `FE_DIVBYZERO` | finite non-zero divided by zero, `log(0)` | MXCSR.ZE / FPSR.DZC |
| `FE_OVERFLOW` | finite result too large | MXCSR.OE / FPSR.OFC |
| `FE_UNDERFLOW` | tiny inexact result | MXCSR.UE / FPSR.UFC |
| `FE_INEXACT` | rounded result | MXCSR.PE / FPSR.IXC |

C function map: `fetestexcept` / `feclearexcept` -> `$std::numerics::fenv::fetestexcept` / `feclearexcept` (defined above); `fesetround` + `fegetround` -> the scoped `$fenv: ($round <- ...)` block or `RoundingGuard` (the bare global setter is deliberately not provided: it leaks across calls); `feraiseexcept`, `fegetexceptflag` / `fesetexceptflag`, `fegetenv` / `fesetenv`, `feholdexcept` / `feupdateenv` -> **PENDING R2-A4-11** (proposed: `fenv::raise(mask)`, `fenv::save_flags()` / `restore_flags(saved)`, `fenv::get_env()` / `set_env(env)` as `$unsafe` forms, and `fenv::hold_except() -> HoldGuard` whose drop restores the environment and re-raises pending flags, i.e. `feupdateenv` semantics).

### b. Rules beyond the base specification
1. **Default contraction**: the compiler never fuses `a * b + c` into a fused multiply-add across *separate* statements and does so inside one expression only when the target profile sets `$fma: on` (default `on` for `$release` on FMA-capable targets; `off` for `$deterministic_timing`). `mul_add` is always a single rounding. This is the C `FP_CONTRACT` question answered explicitly; the scoped override `$fenv: ($fma <- off) { ... }` is **PENDING R2-A4-11**.
2. **Flush-to-zero / denormals-are-zero**: not enabled by any profile. Setting MXCSR.FTZ/DAZ or FPCR.FZ changes results for subnormals; it is only available through `$unsafe` `set_env` or the proposed `$fenv: ($ftz <- on)` (**PENDING R2-A4-11**), because it breaks IEEE 754 gradual underflow and `==`-tolerance assumptions.
3. **Vector and GPU lanes**: SIMD operations obey the same rounding control as scalar operations on x86-64 (MXCSR) and AArch64 (FPCR). GPU kernels (`nvptx64`, `spirv64`) fix rounding per instruction (`.rn`, `.rz`, `.rm`, `.rp` PTX modifiers): inside a `$fenv` block the compiler emits the matching instruction suffix; accelerator code cannot read or write a global rounding register.
4. **Constant folding**: `$const` evaluation with a non-default mode is rejected (already stated above); at runtime the optimiser treats `$fenv` entry and exit as barriers that nothing can be hoisted across (including loads of floating-point constants that depend on rounding).
5. **Execution class**: reading/writing the control register is a pure per-thread operation (not a gate); the scheduler saves and restores it on `$routine` switch so one routine's mode never leaks to another. Changing the mode of an in-flight SIMD pipeline stage is rejected inside `$pl` stage bodies (`E1000`-range): set the mode around the whole `$pl` invocation instead.
6. **Interval arithmetic idiom**: lower bound with `FE_DOWNWARD`, upper bound with `FE_UPWARD`, as in the example in Section 11.1; interval container types belong to the math libraries, not to the directive.

Upstream coverage: C `#pragma STDC FENV_ACCESS` (-> scoped `$fenv`), C++ `<cfenv>` (same functions), Java `strictfp` (default, N-A), Python `decimal.localcontext()` (-> `$fenv` for binary floats; decimal types carry their own context in [`std-numerics-library.md`](../std/math/std-numerics-library.md)), Rust (no stable control; `core::arch::x86_64::_MM_SET_ROUNDING_MODE` -> `RoundingGuard`).

> **PENDING CONVENTION (R2-A4-11)**: the `$fenv` directive defines only `$round`. Proposed additions: `$ftz`/`$daz` (flush-to-zero / denormals-are-zero), `$fma` (contraction), `$traps` (unmask hardware exceptions), and the library forms `raise`, `save_flags`/`restore_flags`, `get_env`/`set_env`, `hold_except`. C `<fenv.h>` / `FENV_ACCESS` / `FP_CONTRACT`, Java `strictfp`, Rust (none stable), Python `decimal` contexts are the references. See `gaps/A4.md`.

## 11.4 `$fuzz` / `$kat` Reference Details

### a. Execution model
| Aspect | `$fuzz: "name"(max_len: N)` | `$kat: "name"(vectors: "path")` |
| :--- | :--- | :--- |
| Invoked by | `vetra fuzz` (and `vetra test` for replay of the checked-in corpus) | `vetra test` |
| Execution class | the harness drives the body on worker `$routine`s; each iteration is an `ASYNC` task with its own `$vmem` arena (`$tier2_dram`) that is leak-checked and zeroized (constant-time `SYNC-GATE` wipe) when the iteration ends | one `ASYNC` task per vector; vectors are streamed, never loaded whole |
| Input type | `Slice[uint8] data` (bounded by `max_len`, default `4096`) | `KatRecord` (`id`, `line`, `bytes(name) -> Bytes`, `expect_fail() -> bool`; further accessors **PENDING R2-A4-12**) |
| Determinism | seeded; the same seed and corpus give the same input stream; crash inputs are minimised then stored at `tests/fuzz/artifacts/<name>/` | order of file |
| Failure | panic, sanitizer report, `$vmem` leak, timeout (default 10 s/iteration) | any `$std::testing` assertion failure, reported with `id` and source line |
| Errors | missing/invalid vector file: `ERR_CLI_BUILD_FILE_MISSING` / `E8600`-range file-format diagnostic | same |

### b. Upstream map
| Tool / concept | Vetra |
| :--- | :--- |
| libFuzzer `LLVMFuzzerTestOneInput(const uint8_t*, size_t)` | `$fuzz: "n"(max_len: N) { \|Slice[uint8] data\| ... }` |
| `cargo fuzz`, `arbitrary::Arbitrary` | `$fuzz` + manual decoding of `data`; a structure-aware `Unstructured` helper is **PENDING R2-A4-12** |
| AFL++ persistent mode | harness is persistent by construction |
| Go `testing.F` / `f.Fuzz` | `$fuzz` + seed corpus in `tests/fuzz/corpus/<name>/` |
| Jazzer (Java) | N-A (native binaries); same corpus format |
| Hypothesis / proptest / QuickCheck | property tests with `$test:` and `$std::testing` generators; `$fuzz` for byte-level inputs |
| NIST CAVP `.rsp`, Wycheproof `.json`, RFC test vectors | `$kat` |
| OSS-Fuzz | CI runs `vetra fuzz` per `$fuzz` item with a wall-clock budget |

> **PENDING CONVENTION (R2-A4-12)**: only `rec.bytes(name)`, `rec.expect_fail()`, the vector `id` and line number are defined for `KatRecord`; proposed additional accessors `str(name)`, `u64(name)`, `has(name)`, and a structure-aware input helper `$std::fuzz::Unstructured` (Rust `arbitrary`, Go `testing.F`, libFuzzer `FuzzedDataProvider`). Fuzz flags (`--seed`, time budget, corpus/dictionary paths) belong to the CLI docs. See `gaps/A4.md`.

```vetra
$import: $std::testing;

$fn:"varint_encode"(uint64 v) -> (Arr[uint8:10], uint32) {
    '''LEB128 unsigned varint; returns the buffer and the number of bytes used (1..10).'''
    $var: Arr[uint8:10] out;
    $var: uint32 n <- 0;
    $var: uint64 rest <- v;
    loop {
        $var: uint8 byte <- (rest & 0x7F) as uint8;
        rest = rest >&s 7;
        $if (rest !== 0) {
            out[n] <- byte | 0x80;
            n += 1;
        } $else {
            out[n] <- byte;
            $ret (out, n + 1);
        }
    }
}

$fn:"varint_decode"(Slice[uint8] data) -> Option[(uint64, uint32)] {
    $var: uint64 acc <- 0;
    for ($var: uint32 k in 0..data.len()) {
        $if (k >= 10) { $ret None; }                               # overlong encoding
        acc = acc | (((data[k] & 0x7F) as uint64) <&s (7 * k));
        $if ((data[k] & 0x80) === 0) { $ret Some((acc, k + 1)); }
    }
    $ret None;                                                      # truncated input
}

$fuzz: "varint_roundtrip_and_garbage"(max_len: 16) { |Slice[uint8] data|
    # 1. garbage in: decode must return None or Some, never trap
    $var: Option[(uint64, uint32)] g <- varint_decode(data);

    # 2. valid values round-trip: assemble a u64 from the first 8 input bytes
    $if (data.len() >= 8) {
        $var: uint64 v <- 0;
        for ($var: uint32 k in 0..8) { v = v | ((data[k] as uint64) <&s (8 * k)); }
        $var: (Arr[uint8:10], uint32) enc <- varint_encode(v);
        $std::testing::assert_eq(varint_decode(enc.0[0..enc.1]), Some((v, enc.1)));
    }
}
```

## ADDENDUM (add-only): BARE METAL BYPASS (DESIGN)

Build gate `--bypass=refuse|report|check|shadow|permit` (default `refuse`), level and manifest flags; `$hardened` refuses. No directive, profile or `@cfg` enables it: [`bare-metal-bypass.md`](bare-metal-bypass.md) Section 11, [`../platform/vdk/22-bare-metal-bypass-compilation.md`](../platform/vdk/22-bare-metal-bypass-compilation.md).

## ADDENDUM (add-only): SYNC REGIONS (DESIGN)

Build gate `--sync=honor|report|check|refuse` (default `honor`), ceiling `--sync-max-wait=task|worker|process` (default `task`), `--sync-manifest=` and `--sync-report=`. No directive, profile or `@cfg` sets them: [`sync-regions.md`](sync-regions.md) Section 15, [`../platform/vdk/23-sync-region-compilation.md`](../platform/vdk/23-sync-region-compilation.md).
