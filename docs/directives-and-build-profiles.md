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
    ret a + b;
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

