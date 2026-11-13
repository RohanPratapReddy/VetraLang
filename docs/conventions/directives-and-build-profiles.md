# END-TO-END COMPILER DIRECTIVES, PRAGMAS & BUILD PROFILES SPECIFICATION

- **NOTE**: This specification defines the complete conditional compilation syntax (`@cfg`), optimization pragmas, build profile configurations, target triples, and cross-compilation mechanics of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 compiler-modification `__xxx__` controls (`__comp_opt__`, `__comp_isa__`, `__comp_passes__`, `__comp_pass_schedule__`, etc.) execute *prior* to `@cfg` AST gating per [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. CONDITIONAL COMPILATION DIRECTIVES (@cfg)

The `@cfg` directive controls conditional compilation at the AST level, ensuring that code targeting specific architectures or feature gates is evaluated without dead-code compilation overhead.

## 1. Architectural & OS Gating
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

## 2. Feature-Flag Gating
- Features declared in `registrar.pkg.yml` are toggled via `@cfg`:

```vetra
@cfg(feature = "gpu_accel")
$import: $std::gpu::cuda;
```

---

# 2. OPTIMIZATION PRAGMAS & COMPILER HINTS

Vetra provides fine-grained compiler pragmas directing code generation, inlining decisions, and hardware loop optimizations.

## 1. Inlining Control (@inline)
- `@inline(always)`: Forces the compiler to inline the function at all call sites, eliminating function call overhead.
- `@inline(never)`: Prevents inlining, ensuring the function retains its dedicated stack frame and entry point.

```vetra
@inline(always)
$fn:"fast_matrix_add"(float32 a, float32 b) -> float32 {
    $ret a + b;
}
```

## 2. Loop Unrolling Pragmas (@unroll)
- `@unroll(N)`: Explicitly unrolls a loop $N$ times, exposing instruction-level parallelism to hardware execution units:

```vetra
@unroll(16)
for (int32 i in 0..1024){
    accumulator += sensor_array[i];
}
```

## 3. Branch Probability & Hotness Hints (@hot, @cold)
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

---

# 3. BUILD PROFILES (dev, release, realtime, size_opt)

The compilation engine standardizes 4 built-in profiles tailored for distinct deployment environments.

## 1. Build Profiles Reference Matrix

| Profile Name | Optimization Level | Link-Time Opt (LTO) | Debug Symbols | Panic Strategy | Sanitizers | Target Scenario |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`dev`** | `-O0` | Disabled | DWARF v5 (Full) | `unwind` | AddressSanitizer (`$asan`) | Rapid local iteration, debugging |
| **`release`** | `-O3` (Aggressive) | Full Cross-Module | Stripped / Split PDB | `unwind` | Disabled | High-throughput production services |
| **`realtime`** | `-O3` (Deterministic) | Full | Minimal Line Tables | `abort` | Disabled | Avionics, robotics, cycle-exact hard RT |
| **`size_opt`** | `-Oz` (Min Size) | Aggressive Dead-Code | Stripped | `abort` | Disabled | Embedded microcontrollers, IoT devices |

## 2. Declarative Profile Overrides (registrar.pkg.yml)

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

---

# 4. TARGET TRIPLES & CROSS-COMPILATION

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

## 1. Pipeline & Routine Tier Pragmas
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

---

# 7. CONDITIONAL SYMBOL-EXISTENCE DIRECTIVES (`$iffn`, `$ifcls`, `$ifstruct`, ... & `$endif`)

Complementing `@cfg(...)` architectural/feature gating, Vetra provides a complete C `#ifdef`/`#ifndef`/`#endif`-style **kind-aware symbol-existence conditional compilation family**. Every directive supports both the canonical `$`-prefixed form (`$iffn`, `$ifcls`, `$ifstruct`, ..., `$endif`) and bare/preprocessor keyword aliases (`iffn`, `ifcls`, `ifstruct`, ..., `endif`).

## 1. Exhaustive Symbol-Existence Directive Matrix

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

## 2. Interaction with Worker-1 ($\Delta$-Ahead `__par_dep__`) & Dead-Branch Stripping
1. **Ahead-of-Line Discovery**: When Phase-0 `__par_dep__` is enabled (default `"on"`), Worker 1 scans ahead by $\Delta$ (or completes the current module pass on directive fence hit) so `$iffn(helper_later)` / `$ifcls(DriverImpl)` evaluates to **`true` even if `helper_later` or `DriverImpl` is declared further down in the file**. When `__par_dep__ <- "off"`, only symbols defined strictly *above* the directive evaluate `true`.
2. **Zero AST Leakage in Untaken Branches**: Tokens inside an untaken `$if*` branch are skipped at lexical/pre-AST level after brace/directive matching—referencing missing types/headers inside the disabled branch emits **zero compilation errors**, zero interpreter overhead, and zero binary bloat.

```vetra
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

---

# 8. TENSOR ENGINE OPTIMIZATION DIRECTIVES & HARDWARE TILE GATING

Vetra provides compiler directives and optimization pragmas specifically governing the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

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




---

# 9. LINEAR ALGEBRA & POLYNOMIAL OPTIMIZATION DIRECTIVES (`$vec`, `$mat`, `$tensor`, `$poly`)

Vetra defines build directives and pragmas governing the execution of `$vec`, `$mat`, `$tensor`, and `$poly` operations ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

| Directive / Pragma | Target Construct | Compiler Action & Hardware Dispatch |
| :--- | :--- | :--- |
| **`@simd_align(64)`** | `$vec`, `$mat` | Aligns underlying memory buffers to 64-byte boundaries for AVX-512 and ARM SVE2 streaming load instructions. |
| **`@poly_opt("fft_threshold: 128")`** | `$poly` multiplication (`*`) | Directs the compiler to switch from Karatsuba convolution to FFT/NTT polynomial convolution when degree $\ge 128$. |
| **`@linalg_backend("accelerator")`** | `$mat`, `$solve`, `$eigval` | Routes matrix decompositions (LU, QR, SVD, Cholesky) to hardware matrix accelerator engines or optimized BLAS/LAPACK kernels. |
| **`@tensor_layout("contiguous")`** | `$tensor` slices | Coalesces non-contiguous strided tensor slices into contiguous scratchpad memory prior to compute-intensive contraction passes. |

```vetra
@simd_align(64)
@poly_opt("fft_threshold: 64")
@linalg_backend("accelerator")
$fn:"spectral_signal_analysis"($vec<f64, 1024> signal, $mat<f64, 1024, 1024> kernel_mat) -> $vec<f64, 1024> {
    $var: filtered <- kernel_mat @ signal         # Accelerated matrix-vector product
    $var: p_filt   <- $poly<f64>::from_vec(filtered)
    $var: p_sq     <- p_filt * p_filt             # Dispatches to FFT polynomial convolution
    $ret p_sq.to_vec()
}
```


---

# 10. SUPPLEMENTAL REFERENCE: ATTRIBUTE CATALOG, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. `@cfg` Predicate Keys & Boolean Combinators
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

## 2. Cross-Language Directives, Attributes & Preprocessing Comparison

| Capability | Vetra | C (C23) | C++ (C++20/23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Conditional compilation | `@cfg(...)`, `$iffn`/`$ifdef`..`$endif` | `#ifdef`, `#if` | `#ifdef`, `if constexpr` | `sys.platform` runtime / `TYPE_CHECKING` | `#[cfg(...)]` | None (runtime `if`) |
| Inlining hint | `@inline(always \| never)` | `inline` / `__attribute__` | `inline` / `[[gnu::always_inline]]` | None | `#[inline(always \| never)]` | JIT automatic |
| Hot / cold hints | `@hot`, `@cold` | `__attribute__((hot/cold))` | `[[likely]]` / `[[unlikely]]` | None | `#[cold]` / `likely` | JVM profile |
| Loop unrolling | `@unroll(N)` | `#pragma GCC unroll N` | `#pragma unroll` | None | LLVM auto | JIT automatic |
| Symbol-kind existence | `$iffn`, `$ifcls`, `$ifstruct`, `$ifstmac` | `#ifdef` (macros only) | `requires` / SFINAE | `hasattr` (runtime) | `#[cfg(accessible)]` (unstable) | Reflection |
| Layout / ABI / safety attrs | `@must_use`, `@deprecated`, `@noreturn`, `@repr`, `@align`, `@no_mangle` | `[[nodiscard]]`, `_Alignas`, `[[deprecated]]` | `[[nodiscard]]`, `[[noreturn]]`, `[[deprecated]]`, `alignas` | `@deprecated` (PEP 702) | `#[must_use]`, `#[repr(C)]`, `#[deprecated]`, `#[no_mangle]` | `@Deprecated`, `@SuppressWarnings` |

- **Standard Safety, ABI & Diagnostic Attributes (`DIR-ATTR-001`)**: Vetra recognizes `@deprecated(since, note)`, `@must_use`, `@noreturn` (paired with `-> !`), `@likely` / `@unlikely`, `@repr(C)` / `@repr(packed)` / `@align(N)`, and `@no_mangle` / `@link_name("sym")` on `$fn`, `$struct`, and `$enum` declarations.

## 3. Edge Cases & Diagnostic Rules
1. **Conflicting Pragmas**: Applying both `@inline(always)` and `@inline(never)` on the same `$fn` is a compile-time error (`E0001`–`E0999` range).
2. **Unclosed `$if*` Block**: Missing `$endif` (or `endif`) before EOF or mismatched `$else`/`$elif` fails Phase-0/preprocessor scanning immediately.
3. **`$rtti: false` Enforcement**: In `realtime` and `size_opt` profiles (`$rtti: false`), any dynamic `$typeid(*poly_ref)` or `$dyn_cast` triggers `E1488`; compile-time `$type_traits` and `type_name_of[T]()` remain valid.
4. **Zero-Allocation Enforcement**: Under `$zero_allocation: true`, any call that lowers to dynamic `$vmem` heap allocation (instead of stack, `$rodata`, or pre-allocated arena) fails compilation.
5. **Untaken `@cfg` vs `$if*`**: Tokens inside an untaken `$if*`..`$endif` block are skipped lexically (allowing references to platform-specific types that do not exist on the host); tokens inside `@cfg(...)` must still parse syntactically.

## 4. Platform, Performance & Testing Guidance
- **Cross-Compilation**: Use `vetra build --target=<triple> --profile=<name>`; test all supported triples (`x86_64`, `aarch64`, `nvptx64`) in CI.
- **LTO & Binary Size**: `size_opt` (`-Oz` + full LTO + `$rtti: false` + `-C panic=abort`) minimizes flash/ROM footprint for embedded targets.
- **Testing**: Verify `@cfg` branches with `vetra check --target=...` for each target triple, and test `$iffn`/`$ifcls` with both `__par_dep__ <- "on"` and `__par_dep__ <- "off"`.

## 5. Cross-Links
- Phase-0 `__comp_*__` & `__mk_*__` controls: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
- Build profiles & `.vtramk` integration: [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)
- Diagnostic suppression (`@warn.allow`, `@error.deny`): [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
- Normative `$std::testing` assertions (`assert_eq`, `assert_ne`, `assert_true`, `assert_false`, `assert_close`, `$fail`, `$match`): [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md)

---

# 11. FLOATING-POINT ENVIRONMENT (`$fenv`) & VERIFICATION DIRECTIVES (`$fuzz`, `$kat`)

## 1. Scope-Local IEEE 754 Rounding & Exception Control (`MATH-GAP-2`)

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

## 2. Fuzzing (`$fuzz`) & Known-Answer-Test (`$kat`) Directives (`GAP-SD-03`)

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
- **Missing Vector File**: If `vectors: "path.rsp"` cannot be resolved or fails schema parsing, `vetra test` fails with `ERR_CLI_004` / `E8600`-range file-format diagnostic rather than silently skipping the suite.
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
        Ok(plain) -> $std::testing::assert_eq(plain, rec.bytes("PT"), "CAVP plaintext mismatch"),
        Err(_) -> $std::testing::assert_true(rec.expect_fail(), "Unexpected CAVP failure")
    }
}
```
