# END-TO-END EXHAUSTIVE CONTAINERS & CONSTANTS SPECIFICATION

- **NOTE**: This specification is the canonical, standalone master reference covering **every constant construct, literal, compile-time invariant, boolean/numeric/hardware/system constant, and every container primitive, collection, hardware buffer, allocator, smart pointer, concurrent channel, and pipeline structure** across the entire language and standard library.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac` / `$statemachine`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Container lifecycle mutations strictly follow the `$` vs. `@` invariant: use **`$`** when constructing a container for the first time, **`@`** for in-place modifications (`.add`, `.chg`, `.rm`), and **`$@`** for Python-style decorator wrapping/upgrading.
- **NOTE (round 2)**: constant-expression rules and diagnostics are in Section 1.6, literal typing in Section 2.7, exact numeric limits and the full math-constant catalog in Sections 3.7-3.9, and the cross-cutting execution-class / allocation / concurrency / error matrix for every container family in Section 5.1. Operation-level container APIs live in the sibling documents named there; `$vmem` has exactly six tiers (aliases are listed in Section 3.3).

## Table of Contents

- [PART I — EXHAUSTIVE CONSTANTS REFERENCE](#part-i--exhaustive-constants-reference)
- [1. CONSTANT DECLARATION FORMS, MUTABILITY & EVALUATION MODEL](#1-constant-declaration-forms-mutability--evaluation-model)
  - [1.1 Compile-Time Constants (`$const`)](#11-compile-time-constants-const)
  - [1.2 Contextual Static & Immutable Qualifiers (`$static`)](#12-contextual-static--immutable-qualifiers-static)
  - [1.3 Scoped Constant Enumerations & Bitflags (`$enum`)](#13-scoped-constant-enumerations--bitflags-enum)
  - [1.4 Immutable Constant Containers & Collections](#14-immutable-constant-containers--collections)
  - [1.5 Compile-Time Evaluation (`$comptime` & `$cmplreval`)](#15-compile-time-evaluation-comptime--cmplreval)
  - [1.6 Constant-Expression Rules, Evaluation Order & Diagnostics](#16-constant-expression-rules-evaluation-order--diagnostics)
  - [1.7 Constant Forms Across Languages](#17-constant-forms-across-languages)
- [2. LITERAL CONSTANTS, BOOLEAN DTYPE, TYPE SUFFIXES & ESCAPE SEQUENCES](#2-literal-constants-boolean-dtype-type-suffixes--escape-sequences)
  - [2.1 Boolean Data Type (`bool` / `$bool`) & Logical Constants](#21-boolean-data-type-bool--bool--logical-constants)
  - [2.2 Integer Literals (`int4`–`int8k`, `uint4`–`uint16k`)](#22-integer-literals-int4int8k-uint4uint16k)
  - [2.3 Floating-Point & Micro-Float Literals](#23-floating-point--micro-float-literals)
  - [2.4 Complex Number Literals (`cmplx-*`)](#24-complex-number-literals-cmplx-)
  - [2.5 Character, String, Void & Algebraic Sentinel Constants](#25-character-string-void--algebraic-sentinel-constants)
  - [2.6 Complete Escape Characters & Format Specifiers (All 17 Escapes + 9 Canonical Formatters)](#26-complete-escape-characters--format-specifiers-all-17-escapes--9-canonical-formatters)
  - [2.7 Literal Lexing Rules, Typing & Range Checking](#27-literal-lexing-rules-typing--range-checking)
- [3. COMPLETE CATALOG OF BUILT-IN, HARDWARE & STANDARD LIBRARY CONSTANTS](#3-complete-catalog-of-built-in-hardware--standard-library-constants)
  - [3.1 Universal Mathematical & IEEE-754 Floating-Point Constants](#31-universal-mathematical--ieee-754-floating-point-constants)
  - [3.2 Complete Scalar & Boolean Type Bounds Matrix](#32-complete-scalar--boolean-type-bounds-matrix)
  - [3.3 Unified Memory (`$vmem`), Cache, Page & Hash Table Metadata Constants](#33-unified-memory-vmem-cache-page--hash-table-metadata-constants)
  - [3.4 Routine Tier, Traffic Controller (`$tc`), Pipeline & Profiler Constants](#34-routine-tier-traffic-controller-tc-pipeline--profiler-constants)
  - [3.5 Hardware ISA, Register, Firmware & Virtualization Constants](#35-hardware-isa-register-firmware--virtualization-constants)
  - [3.6 Compiler, Build Profiles, `@cfg` Predicates & Diagnostic Codes](#36-compiler-build-profiles-cfg-predicates--diagnostic-codes)
  - [3.7 Integer & Floating-Point Limits (the `T::MIN` / `T::MAX` Family)](#37-integer--floating-point-limits-the-tmin--tmax-family)
  - [3.8 Mathematical Constants (Full Catalog)](#38-mathematical-constants-full-catalog)
  - [3.9 IEEE-754 Environment Constants (`$fenv`)](#39-ieee-754-environment-constants-fenv)
- [4. CONSTANT SIDE-CHANNEL SECURITY & MODULE EXPORTS](#4-constant-side-channel-security--module-exports)
  - [4.1 Constant-Time Execution & Secure Memory (`$const_time`, `$std::crypto`)](#41-constant-time-execution--secure-memory-const_time-stdcrypto)
  - [4.2 Exporting Constants & Enums (`$export`)](#42-exporting-constants--enums-export)
- [PART II — EXHAUSTIVE CONTAINERS REFERENCE](#part-ii--exhaustive-containers-reference)
- [5. MASTER LANGUAGE CONTAINER TAXONOMY](#5-master-language-container-taxonomy)
  - [5.1 Master Container Matrix: Execution Class, Allocation, Concurrency & Errors](#51-master-container-matrix-execution-class-allocation-concurrency--errors)
- [6. HARDWARE REGISTER & STREAMING BUFFER CONTAINERS](#6-hardware-register--streaming-buffer-containers)
  - [6.1 Registers (`$reg` / `REG[size]`)](#61-registers-reg--regsize)
  - [6.2 Streaming Buffers (`$buf` / `BUF[topology:dtype:size]`) — All 9 Formal Topologies](#62-streaming-buffers-buf--buftopologydtypesize--all-9-formal-topologies)
  - [6.3 Page-Locked DMA Buffer (`PageLockedBuffer` — `$std::mem::dma`)](#63-page-locked-dma-buffer-pagelockedbuffer--stdmemdma)
- [6A. PARAMETRIC DIFFERENTIABLE TRAINING CONTAINERS (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)](#6a-parametric-differentiable-training-containers-param-pbuf-preg-plist-pdict-pshard-pslice-parray-ppl--parampipeline)
  - [6A.1 Strict Parametric-Only Gradient, `$ppl` Static-Coercion & Updation Invariants](#6a1-strict-parametric-only-gradient-ppl-static-coercion--updation-invariants)
- [7. CONTIGUOUS ARRAYS, TENSORS, PADDED ARRAYS & SIMD CONTAINERS](#7-contiguous-arrays-tensors-padded-arrays--simd-containers)
  - [7.1 Fixed, Multi-Dimensional & Prefix-Scan Arrays (`$arr` / `Arr[dtype:dims...]`)](#71-fixed-multi-dimensional--prefix-scan-arrays-arr--arrdtypedims)
  - [7.2 Inline Stack-to-Heap `SmallVec[T, N]`](#72-inline-stack-to-heap-smallvect-n)
  - [7.3 False-Sharing-Free `$padded_array[T, align: 64]` & `CachePaddedWorkerSlotArray[T]`](#73-false-sharing-free-padded_arrayt-align-64--cachepaddedworkerslotarrayt)
  - [7.4 Explicit SIMD Vector & Boolean Predicate Mask Containers (`$std::simd`)](#74-explicit-simd-vector--boolean-predicate-mask-containers-stdsimd)
  - [7.5 Accelerator & Polyglot Tensor Containers (`Mat4x4`, `Tensor`, `$dlpack_ptr`)](#75-accelerator--polyglot-tensor-containers-mat4x4-tensor-dlpack_ptr)
  - [7.6 First-Class Mathematical Containers (`$vec`, `$mat`, `$tensor`, `$poly`)](#76-first-class-mathematical-containers-vec-mat-tensor-poly)
- [8. HIGH-LEVEL BUILT-IN & STANDARD COLLECTIONS (`$std::collections` / `$std::container`)](#8-high-level-built-in--standard-collections-stdcollections--stdcontainer)
  - [8.1 Built-In Language Collection Primitives](#81-built-in-language-collection-primitives)
  - [8.2 Standard Library Container Classes (`$std::collections` / `$std::hash`)](#82-standard-library-container-classes-stdcollections--stdhash)
  - [8.3 Collection Operation Matrix & Migration Table](#83-collection-operation-matrix--migration-table)
- [9. CONCURRENCY, ROUTINE FRAMES, WORK-STEALING, CHANNELS & PIPELINE CONTAINERS](#9-concurrency-routine-frames-work-stealing-channels--pipeline-containers)
  - [9.1 Blocking-Looking Concurrency APIs: Execution Class, Ordering & Failure Semantics](#91-blocking-looking-concurrency-apis-execution-class-ordering--failure-semantics)
- [10. MEMORY ALLOCATORS, VIRTUAL PAGES, SMART POINTERS & OWNERSHIP CONTAINERS](#10-memory-allocators-virtual-pages-smart-pointers--ownership-containers)
  - [10.1 Unified Virtual Memory & Page Containers (`$vmem`, `page`, `vpage`, `$tny-ptr`)](#101-unified-virtual-memory--page-containers-vmem-page-vpage-tny-ptr)
  - [10.2 Deterministic Custom Allocators (`$std::mem::alloc`)](#102-deterministic-custom-allocators-stdmemalloc)
  - [10.3 Smart Pointers, Atomics & Borrow-Checked Wrappers (`$std::mem::smart`, `$borrow_checker`)](#103-smart-pointers-atomics--borrow-checked-wrappers-stdmemsmart-borrow_checker)
  - [10.4 Allocator & Smart-Pointer Semantics: API, Alignment, Failure & Tier Rules](#104-allocator--smart-pointer-semantics-api-alignment-failure--tier-rules)
- [11. COMPOSITE STRUCTS, CLASSES, ALGEBRAIC WRAPPERS, RESOURCE & OS CONTAINERS](#11-composite-structs-classes-algebraic-wrappers-resource--os-containers)
  - [11.1 Composite Code & Behavioral Containers](#111-composite-code--behavioral-containers)
  - [11.2 Algebraic Sum-Type Wrapper Containers (`error-handling-and-diagnostics.md`)](#112-algebraic-sum-type-wrapper-containers-error-handling-and-diagnosticsmd)
  - [11.3 Hardware Architectural Resource Containers vs. OS Virtualization Containers](#113-hardware-architectural-resource-containers-vs-os-virtualization-containers)
  - [11.4 `Option` / `Result` Operation Matrix, Layout & Migration](#114-option--result-operation-matrix-layout--migration)
- [12. CONTAINER MUTATION (`$` vs `@`), `$@` DECORATION & `$export` MECHANICS](#12-container-mutation--vs---decoration--export-mechanics)
  - [12.1 Creation (`$`) vs. In-Place Modification (`@`), Overloading & Namespacing](#121-creation--vs-in-place-modification--overloading--namespacing)
  - [12.2 Decorating & Upgrading Any Container via `$@` (`$std::routines` & `$std::decorators`)](#122-decorating--upgrading-any-container-via--stdroutines--stddecorators)
  - [12.3 Exporting Containers Across Modules (`$export`)](#123-exporting-containers-across-modules-export)
  - [12.4 `$@` Container Decoration: Composition Rules & Guarantees](#124--container-decoration-composition-rules--guarantees)
- [13. FORMAL LIFECYCLE STATE MACHINES (`$stmac`) & END-TO-END WORKED EXAMPLE](#13-formal-lifecycle-state-machines-stmac--end-to-end-worked-example)
  - [13.1 FSM 1 — Compile-Time Constant Evaluation & Folding (`const_comptime_eval_fsm`)](#131-fsm-1--compile-time-constant-evaluation--folding-const_comptime_eval_fsm)
  - [13.2 FSM 2 — Unified Container Memory Tier & Borrow Lifecycle (`container_tier_lifecycle_fsm`)](#132-fsm-2--unified-container-memory-tier--borrow-lifecycle-container_tier_lifecycle_fsm)
  - [13.3 Complete End-to-End Integration Program](#133-complete-end-to-end-integration-program)
  - [13.4 Hardware-Constrained Container Rehash & SIMD Compaction Pipeline (`$pl`)](#134-hardware-constrained-container-rehash--simd-compaction-pipeline-pl)
- [14. CROSS-LANGUAGE COMPARISON, EDGE CASES, TESTING & CROSS-LINKS](#14-cross-language-comparison-edge-cases-testing--cross-links)
  - [14.1 Cross-Language Constants & Compile-Time Evaluation Comparison](#141-cross-language-constants--compile-time-evaluation-comparison)
  - [14.2 Edge Cases & Evaluation Guarantees](#142-edge-cases--evaluation-guarantees)
  - [14.3 Performance, Testing & Verification](#143-performance-testing--verification)
  - [14.4 Cross-Links](#144-cross-links)

---

# PART I — EXHAUSTIVE CONSTANTS REFERENCE


---

# 1. CONSTANT DECLARATION FORMS, MUTABILITY & EVALUATION MODEL

Vetra enforces strict compile-time immutability, deterministic memory placement, and zero-cost folding across five complementary constant declaration forms.

## 1.1 Compile-Time Constants (`$const`)
- **`$const`**: Declares an immutable, compile-time evaluated binding.
- Supports both colon-typed (`$const: <type> <NAME> <- <expr>;`) and type-qualified (`$const: <type>:<NAME> <- <expr>;`) syntaxes.
- **Memory & Instruction Lowering**:
  - Scalar/boolean/register-sized `$const` values fold directly into ISA instruction immediates (`MOV`, `CMP`, `VPBROADCAST`) with **zero memory fetch**.
  - Aggregate `$const` structures and lookup tables are placed in read-only segment **`.rodata`** mapped to hardware-cached `$vmem.$tier0_cache` (or GPU `constant_cache` SRAM) with write-protect MMU bits (`$wx_enforcement`, read-only).
  - Reassignment or obtaining a mutable borrow (`$mut_ref` / `&mut`) to any `$const` produces an immediate static compiler error.

```vetra
# 1. Typed and colon-delimited $const declarations
$const: f64 PI_CONST <- 3.14159265358979323846;
$const: float64:PI_VAL <- pi;
$const: float64:E_VAL  <- e;
$const: u32 MAX_CONNECTIONS <- 65535;
$const: bool STRICT_BORROW_MODE <- true;
$const: $bool FEATURE_GPU_ASYNC <- $true;

# 2. Constant generics & array dimension sizing (comptime fold)
$const: u32 WARP_LANES <- 32;
$const: u32 TILE_SIZE  <- WARP_LANES * 4;     # Folded to 128 at compile time
Arr[float32:TILE_SIZE] static_tile_buffer;
```

## 1.2 Contextual Static & Immutable Qualifiers (`$static`)
The **`$static`** keyword governs immutability and storage duration according to declaration scope:

| Declaration Scope | Syntax | Mutability & Lifetime | Physical Placement |
| :--- | :--- | :--- | :--- |
| **Local / Module Variable** | `$static $var: <T> name <- val;` | **Strictly Immutable** after initialization; lives for the entire program lifetime (static storage duration) | `.rodata` / `$vmem.$tier0_cache` |
| **Class Attribute (Read-Only)** | `$static $const $attr: name: T = val;` | Shared across all instances; immutable | `.rodata` |
| **Class Attribute (Shared State)** | `$static $attr: name: T = val;` | Shared globally across all class instances; mutable via Class namespace | `$vmem.$tier0_cache` / `$tier2_dram` |
| **Class Method (Static)** | `$static $method: "fn"(...) -> R` | No `$cslf` instance reference; invoked directly via `ClassName.fn(...)` | `.text` / L1 I-cache |

```vetra
$cls: ($name <- "HardwareCalibrator") {
    $static $const $attr: REFERENCE_HZ: u64 = 100_000_000;
    $static $attr: call_counter: uint64 = 0;

    $static $method: "clamp"(float64 val, float64 min_val, float64 max_val) -> float64 {
        HardwareCalibrator.call_counter++;
        if (val < min_val) { $ret min_val; }
        if (val > max_val) { $ret max_val; }
        $ret val;
    }
}

# Static immutable binding at module/local scope
$static $var: uint32 BOOT_MAGIC <- 0xCAFE_BABE;
```

## 1.3 Scoped Constant Enumerations & Bitflags (`$enum`)
- **`$enum`**: Defines a closed, strongly-typed namespace of compile-time integral constants or algebraic tagged variants.
- **Automatic Width Inference**: When no explicit base type is specified, the compiler selects the smallest unsigned integer type covering all variants (`uint8`, `uint16`, `uint32`, `uint64`).
- **Explicit Underlying Widths & Values**: Specifying `: uint8`, `: uint16`, `: uint32`, or `: uint64` guarantees ABI layout and hardware register alignment.

```vetra
# 1. Scoped sequential / explicit enum
$enum: MachineState : uint8 {
    IDLE         = 0,
    INITIALIZING = 1,
    PROCESSING   = 2,
    PAUSED       = 3,
    ERROR        = 255
}

# 2. Arrow-assignment enum style ($std / HTTP status codes)
# classification enum — exempt from @error_band (registry §8.13)
$enum: HttpStatus : uint16 {
    Ok            <- 200,
    NotFound      <- 404,
    InternalError <- 500
}

# 3. Bitmask flag enum supporting hardware register algebra (|, &, ^, ~)
$enum: HardwareFlags : uint16 {
    NONE         = 0x0000,
    INTERRUPT_EN = 0x0001,
    DMA_EN       = 0x0002,
    PARITY_EVEN  = 0x0004,
    TURBO_MODE   = 0x0008
}

$const: HardwareFlags ACTIVE_REG_CFG <- HardwareFlags::INTERRUPT_EN | HardwareFlags::DMA_EN;
```

## 1.4 Immutable Constant Containers & Collections
Any collection declared with **`$const:`**, **`$static`**, or inside a read-only `$export` schema is lowered into immutable `.rodata` descriptors in `$vmem`:

```vetra
$const: $list[string] DEFAULT_CIPHERS <- ["AES256-GCM", "ChaCha20-Poly1305"];
$const: $tuple[i32, string, bool] SYSTEM_INFO <- (1, "RegistrarNode", true);
$const: $dict[string, i32] DEFAULT_LIMITS <- { "port": 8080, "threads": 16 };
$const: $set[string] TRUSTED_LOOPBACK <- { "localhost", "127.0.0.1", "::1" };
$const: Arr[float32:4] IDENTITY_SCALE <- [1.0, 1.0, 1.0, 1.0];
```

## 1.5 Compile-Time Evaluation (`$comptime` & `$cmplreval`)
- Pure expressions depending solely on `$const`, `$enum`, literals, or `@inline(always)` pure functions are folded at AST/IR level during compilation (`$comptime`), eliminating runtime branches, loops, and allocations.
- Compile-time assertions fail the build before object code emission if invariants break.

```vetra
$comptime $fn:"pow2_ceil"(u32 x) -> u32 {
    $var: u32 p <- 1;
    while (p < x) { p <- p <&s 1; }
    $ret p;
}

$const: u32 RING_CAPACITY <- $cmplreval pow2_ceil(1000);   # Resolved at compile time to 1024
```

## 1.6 Constant-Expression Rules, Evaluation Order & Diagnostics

A *constant expression* is evaluated by the compiler (`$comptime`) and its value is part of the program image. The rules below are normative.

| Rule | Statement |
| :--- | :--- |
| Permitted operands | literals; other `$const`/`$static $const` bindings; `$enum` members; `$sizeof(T)` / `$alignof(T)`; `$cmplreval` calls of `$comptime $fn` and `@inline(always)` pure functions; `@cfg` predicates; arithmetic, bitwise, comparison, shift, `?:`-style `if` expressions, indexing and field access on constant aggregates |
| Forbidden operands | `$var`/mutable globals, `$atomic`, `$reg`/`$buf` hardware state, any `$io`/`$sys` call, allocation (`alloc`, `$vmem` allocation, growable `$list`/`$dict` construction other than a constant literal), `$async`/`await`, `$ptr` arithmetic on non-constant addresses, floating-point operations whose result depends on the runtime `$fenv` rounding mode |
| Evaluation order | binding order in the source does **not** matter inside one module: constants form a dependency DAG evaluated topologically; a cycle is a compile error (`ERR_CONST_CYCLE`, listing the cycle) |
| Type | the declared type is mandatory (`$const: <type> NAME`), the initializer must be exactly representable in it: a literal outside the range of the type is rejected (`ERR_CONST_OVERFLOW`); a float literal is rounded to nearest-even (IEEE-754 `roundTiesToEven`) into the destination width, never silently narrowed from a wider typed constant (use an explicit cast) |
| Integer arithmetic | exact in the destination width: signed/unsigned overflow in a constant expression is a compile error, never wraparound (use `wrapping_*` / `checked_*` policy functions of the overflow-policy matrix in [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 2.5 for explicit behaviour) |
| Floating arithmetic | evaluated with the **target's** IEEE-754 semantics in round-to-nearest-even and without FMA contraction, so a folded constant is bit-identical to the same expression run at run time under `$fenv: ($round <- FE_TONEAREST)` |
| Division | `/` is true division and `//` floor division (Section 2.4 of the notations reference); `//` or `%` by constant integer zero is `ERR_CONST_DIV_ZERO`; floating division by zero folds to `inf`/`nan` per IEEE |
| Step budget | `$comptime`/`$cmplreval` evaluation is bounded by a step budget (default `1_000_000` abstract-machine steps, `64 MiB` of compile-time heap, recursion depth `1024`); exceeding it is `ERR_CONST_STEP_LIMIT`; the budget is raised per build profile (`realtime` and `size_opt` keep the default) |
| Purity | `$comptime $fn` bodies may use `$var` locals, loops and recursion but no side effects; the evaluator is the same as the run-time semantics (one semantic definition, two executors), so constant folding can never change observable behaviour |
| Determinism | results never depend on the host that compiles (host `float` is emulated in soft-float when the target semantics differ, so cross-compiles are reproducible) |

> **PENDING CONVENTION (R2-A2-13)**: the diagnostics named above (`ERR_CONST_CYCLE`, `ERR_CONST_OVERFLOW`, `ERR_CONST_DIV_ZERO`, `ERR_CONST_STEP_LIMIT`, `ERR_CONST_NOT_CONSTANT` for a forbidden operand, `ERR_CONST_MUTATION` for write/mutable-borrow of a `$const`) have no numeric registry slot yet. They are symbolic names only; the proposal is one error enum with its own `@error_band` in a free compile-time sub-slot allocated by the registry owner. The existing sentinel codes (`E1042` implicit narrowing, `E1000`-range type mismatch) apply in the meantime.

**Dependency example (order independence, step budget, `$cmplreval`).**

```vetra
$const: u32 FRAME_BYTES   <- TILE_SIZE * $sizeof(float32);          # uses TILE_SIZE declared later in the file
$const: u32 TILE_SIZE     <- WARP_LANES * 4;                         # 128
$const: u32 WARP_LANES    <- 32;
$const: u32 FRAME_PAGES   <- (FRAME_BYTES + 4095) // 4096;           # floor division folded: 1

$comptime $fn:"crc32_table_entry"(u32 n) -> u32 {
    $var: u32 c <- n;
    for (k in 0..8) {
        if ((c & 1) == 1) { c <- 0xEDB88320 ^ (c >> 1); } else { c <- c >> 1; }
    }
    $ret c;
}

# 256-entry table computed at build time, stored in .rodata (1 KiB), zero start-up cost
$const: Arr[u32:256] CRC32_TABLE <- $cmplreval $arr_from_fn(256, crc32_table_entry);
```

> **PENDING CONVENTION (R2-A2-14)**: `$arr_from_fn(n, f)` (build a constant array from a `$comptime` function) is a proposed `$cmplreval`-time helper; the conventions define `$cmplreval` for scalar results only.

## 1.7 Constant Forms Across Languages

| Intent | Vetra | C23 | C++23 | Java 21 | Python 3.13 | Rust 2024 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| immutable named value, folded | `$const: T N <- e` | `constexpr T N = e;` (C23), `enum { N = e }`, `#define N e` | `constexpr T N = e;` | `static final T N = e;` (compile-time constant for primitives/`String`) | `N: Final = e` (convention only) | `const N: T = e;` |
| must be evaluated at compile time or fail | `$const` (always) | `constexpr` | `consteval` function / `constinit` var | n/a | n/a | `const { ... }` block, `const fn` call in const context |
| function usable at compile and run time | `$comptime $fn` / `@inline(always)` pure | `constexpr` function (C23 is variables only) | `constexpr` function | n/a | n/a | `const fn` |
| call forced at compile time | `$cmplreval f(x)` | n/a | `consteval` / `std::integral_constant<...>` | n/a | n/a | `const { f(x) }` |
| single fixed address | `$static $var` | `static` object | `static` / `inline` variable | `static` field | module attribute | `static` (and `static mut`: not provided) |
| compile-time assertion | `$comptime` + `assert` on constants (fails the build) | `static_assert` | `static_assert` | n/a (annotation processors) | n/a | `const { assert!(..) }` |
| read-only table | `$const: Arr[...]` -> `.rodata` | `static const T t[] = {...}` | `constexpr std::array` | `static final int[]` (mutable contents!) | `tuple`, `frozenset` | `static T: [U; N]` |
| constant aggregate | `$const: $tuple/$list/$dict/$set` | `constexpr struct` | `constexpr` struct / `std::tuple` | `List.of`, `Map.of`, `record` | `tuple`, `frozenset`, `MappingProxyType` | `const` struct / array, `phf` (crate) |
| lazily initialised once | `$static` + `OnceCell[T]` (std) | `static` + `pthread_once` | function-local `static` | holder idiom | module import | `OnceLock`, `LazyLock` |
| bit-flag set | `$enum` flag enum with `\|`, `&`, `^`, `~` | `enum` + macros | `enum class` + operator overloads, `std::bitset` | `EnumSet`, `BitSet` | `enum.Flag` / `IntFlag` | `bitflags!` (crate) |

---

# 2. LITERAL CONSTANTS, BOOLEAN DTYPE, TYPE SUFFIXES & ESCAPE SEQUENCES

## 2.1 Boolean Data Type (`bool` / `$bool`) & Logical Constants
The boolean data type (**`bool`** / **`$bool`**) is a first-class scalar, predicate, and register-bit data type in Vetra.

### 2.1.a Canonical Boolean Constants & Aliases
| Token / Alias | Semantic Value | Canonical Bit Encoding | Notes |
| :--- | :---: | :--- | :--- |
| `true` / `$true` / `TRUE` | Logical Truth | `0x01` (1 byte) / `1` (1 bit packed) | Canonical truth constant |
| `false` / `$false` / `FALSE` | Logical Falsehood | `0x00` (1 byte) / `0` (1 bit packed) | Canonical falsehood constant |

### 2.1.b Storage & Hardware Lowering of `bool` / `$bool`
1. **Standard ABI Memory Representation (`1 byte` / `8 bits`)**:
   - Standalone `bool` variables, `$struct` fields, `$tuple` members, `$list[bool]`, and `$const: bool` occupy **1 byte** (`0x00` = `false`, `0x01` = `true`), strictly valid only for those two canonical bit patterns (`$ubsan` traps invalid non-`0/1` FFI bit patterns).
2. **1-Bit Hardware Predicate & Mask Packing**:
   - Inside SIMD mask types (`$std::simd::mask` — `m32x16`, `m64x8`), hardware opmasks (`k0-k7` AVX-512, `P0-P15` ARM SVE), dense bitsets (`$set`), `REG[1]` / register bit slices (`r_control[0]`), and bit-packed containers, each `bool` occupies **1 single bit** (`0` or `1`).
3. **Thread-Safe Atomic Boolean (`$atomic[bool]` / `AtomicBool`)**:
   - Hardware lock-free 1-byte atomic state flag supporting `load`, `store`, `swap`, and `compare_exchange` under `MemoryOrder` (`Relaxed`, `Acquire`, `Release`, `AcqRel`, `SeqCst`).

### 2.1.c Boolean Operators & Similarity (`==`) vs. Exact Identity (`===`)
| Operator | Operation | Behavior on `bool` / `$bool` |
| :--- | :--- | :--- |
| `!` | Logical NOT | Inverts truth value (`!true === false`) |
| `&&` | Logical Short-Circuit AND | Evaluates right operand only if left is `true` |
| `\|\|` | Logical Short-Circuit OR | Evaluates right operand only if left is `false` |
| `^^` | Logical Exclusive OR (XOR) | Returns `true` iff operands have opposite truth values |
| `==` | Approximate / Coercive Equality | Compares truthiness (`1 == true` evaluates `true`; `0 == false` evaluates `true`) |
| `===` | Exact Bitwise & Type Identity | Strict match on both `bool` type and bit value (`1 === true` is `false`; `true === $true` is `true`) |

```vetra
# Boolean declarations across scalar, $const, $atomic, bit-slice, and containers
$const: bool ENABLE_CHECKS <- true;
$var: $bool is_ready <- $false;
$var: $atomic[bool] shutdown_flag <- false;

# Register single-bit boolean extraction & assignment
REG[32] r_status;
r_status[0] = true;                  # Sets bit 0 to 1
$var: bool irq_pending <- r_status[0];

# Strict identity vs truthiness
bool same_truth = (1 == true);       # true (coercive)
bool same_type  = (1 === true);      # false (int32 !== bool)
bool xor_gate   = is_ready ^^ ENABLE_CHECKS;

# Boolean collections & SIMD predicate masks
$const: Arr[bool:4] LANE_ENABLES <- [true, true, false, true];
m32x16 simd_pred_mask <- m32x16::from_bools(LANE_ENABLES);
```

## 2.2 Integer Literals (`int4`–`int8k`, `uint4`–`uint16k`)
| Literal Form | Prefix / Syntax | Base | Example |
| :--- | :--- | :---: | :--- |
| Decimal | None (`[0-9_]+`) | 10 | `500_000`, `-45` |
| Hexadecimal | `0x` / `0X` | 16 | `0xCAFE_BABE`, `0x1FFFF...FFF` |
| Binary | `0b` / `0B` | 2 | `0b1101`, `0b1010_0011` |
| Octal | `0o` / `0O` | 8 | `0o755`, `0o644` |

## 2.3 Floating-Point & Micro-Float Literals
- Standard IEEE-754 decimal and exponent literals: `3.141592653589793`, `1.0e-9`, `2.5E+12`.
- Precision scales seamlessly to destination width (`float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `float32`, `float64`, `float128`, `float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k`).

## 2.4 Complex Number Literals (`cmplx-*`)
- Supports both imaginary unit suffixes **`i`** (mathematical) and **`j`** (engineering), as well as quoted complex literals **`c'...'`**.
- Accessors: `.re` (real constant/component), `.im` (imaginary constant/component), `.mag()`, `.arg()`, `.conj()`.

```vetra
cmplx-float64 z1 <- 50.0 + 10.5j;
cmplx-float32 z2 <- 1.0 - 0.707i;
cmplx-float32 z3 <- c'4.0+3.0j';
cmplx-int16   z4 <- 12 + 8i;
```

## 2.5 Character, String, Void & Algebraic Sentinel Constants
| Literal / Constant | Type | Description | Example |
| :--- | :--- | :--- | :--- |
| ASCII / UTF-8 char | `char8` / `utf-8` | 8-bit single-byte unit (`0x00..0xFF`) | `'A'` |
| UTF-16 char | `char16` / `utf-16` | 16-bit code unit (`0x0000..0xFFFF`) | `'Ω'` |
| UTF-32 scalar | `char32` / `utf-32` | 32-bit Unicode scalar (`0x00000000..0x0010FFFF`) | `'🚀'` |
| UTF-8 fat slice | `str` | `{ $data_ptr, $length, $capacity, $encoding }` | `"Registrar"` |
| Void / Null Ptr | `$void` | Empty function return OR untyped `*void` / `&$void` | `-> $void` |
| Empty Option | `None` / `Some(val)` | Algebraic absence/presence variants of `Option[T]` | `$ret None;` |
| Result Variants | `Ok(val)` / `Err(e)` | Algebraic success/failure variants of `Result[T, E]` | `$ret Ok(42);` |

## 2.6 Complete Escape Characters & Format Specifiers (All 17 Escapes + 9 Canonical Formatters)

### 2.6.a The 9 Core Layout & Typed Interpolation Constants
| Sequence | Name | Category | Meaning & Runtime Translation |
| :---: | :--- | :--- | :--- |
| `\n` | Newline / Line Feed | Layout | ASCII `0x0A` (`LF`) |
| `\S` | Explicit Space-Bar | Layout | ASCII `0x20` (`SPACE`, non-collapsing in parsers/regex) |
| `\t` | Horizontal Tab | Layout | ASCII `0x09` (`HT`, 4-col tab stop) |
| `\d` | Signed Int Format | Typed Specifier | Formats `int4`–`int8k` in `format()` |
| `\f` | Float Format | Typed Specifier | Formats `float4`–`float16k` in `format()` |
| `\c` | Character Format | Typed Specifier | Formats `char8`/`char16`/`char32` |
| `\s` | String Format | Typed Specifier | Formats `str` UTF-8 slice |
| `\u` | Unsigned Int Format | Typed Specifier | Formats `uint4`–`uint16k` |
| `\j` | Complex Format | Typed Specifier | Formats `cmplx-*` ($a + bj$) |

### 2.6.b Full 17-Sequence Control, Literal & Regex Character Class Constants
In addition to `\n`, `\t`, `\S`, `\s`, `\d`, `\f`, the lexer recognizes:
`\r` (`0x0D` CR), `\b` (`0x08` BS), `\v` (`0x0B` VT), `\a` (`0x07` BEL), `\\` (literal `\`), `\'` (literal `'`), `\"` (literal `"`), `\0` (`0x00` NUL), `\D` (non-digit), `\w` (word `[a-zA-Z0-9_]`), and `\W` (non-word).

## 2.7 Literal Lexing Rules, Typing & Range Checking

| Aspect | Rule | Diagnostic |
| :--- | :--- | :--- |
| Digit separator | `_` may appear between any two digits of the same group (`1_000_000`, `0xCAFE_BABE`, `0b1010_0011`, `1_0.2_5e1_0`); not leading, trailing, doubled, or adjacent to the radix prefix / `.` / `e` | lexical error (`E0001`-range) |
| Radix prefixes | `0x`/`0X`, `0b`/`0B`, `0o`/`0O` (case-insensitive prefix, hex digits case-insensitive); there is **no** C-style leading-zero octal: `0755` is a decimal literal `755` | `WARN` lint `leading_zero_decimal` (the C reading is a common porting bug) |
| Imaginary suffix | `i`/`j` only on decimal integer or float literals (`1i`, `2.5j`); not on `0x`/`0b`/`0o` | lexical error, see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 1.4 |
| Negative literals | `-5` is unary minus applied to `5`; the constant folder special-cases `-(2^(W-1))` so `-128` is a valid `int8` and `-9223372036854775808` a valid `int64` (as in Rust; C/C++ spell `INT_MIN` as `-2147483647 - 1`) | out of range -> `ERR_CONST_OVERFLOW` |
| Range check | an integer literal must fit the destination type exactly: `256` to `uint8`, `-1` to `uint32`, `128` to `int8` are compile errors; there is no implicit wrap | `ERR_CONST_OVERFLOW` (symbolic, Section 1.6) |
| Contextual typing | an unsuffixed integer literal adopts the type required by its context (declaration type, parameter type, other operand); with no context it is `int32` when it fits and otherwise the narrowest signed type that holds it | |
| Float literal | decimal digits with optional `.` and exponent (`1e-9`, `2.5E+12`, `3.`, `.5` is not valid: a digit must precede `.`); correctly rounded (round-to-nearest-even) to the destination width: the compiler converts the exact decimal value, never through an intermediate `float64` unless the destination is `float64` or narrower than it requires | `ERR_CONST_OVERFLOW` when the magnitude exceeds the format maximum (e.g. `1e39` to `float32`); underflow rounds to subnormal/zero silently |
| Float to int | no implicit conversion: `$const: i32 X <- 3.0` is a type error; use `as` | `E1000`-range |
| Bool | only `true`/`false` (and `$true`/`$false`/`TRUE`/`FALSE`); no integer-to-`bool` implicit conversion in `$const` initialisers (the coercive `==` of Section 2.1 applies to comparisons only) | `E1000`-range |
| Char literal | `'A'` is one Unicode scalar value: type `char32` unless the destination is `char8`/`char16` and the scalar fits | out of range for the destination -> `ERR_CONST_OVERFLOW` |
| String literal | `"..."` is a `str` fat slice over UTF-8 in `.rodata` (`{ $data_ptr, $length, $capacity, $encoding }`, capacity = length for a literal, so any growth reallocates); adjacent literals are **not** concatenated implicitly | |
| Complex literal | `a + bi` / `a + bj` / `c'a+bj'` build a `cmplx-*` of the destination component type; component range checks apply independently to `re` and `im` | |

> **PENDING CONVENTION (R2-A2-15)**: (1) the leading-zero decimal rule and the `leading_zero_decimal` lint, (2) the exact default type of an unconstrained integer literal, (3) the `.5` / `3.` float spellings are not fixed by the conventions; the forms above are the proposal. The `u` suffix seen in examples (`128u`, `16u`) denotes `usize`; a general width suffix set (`1u8`, `5i64`, `2.5f32`) is not defined.

**Worked example (range checks and exactness).**

```vetra
$const: int8   MIN_I8   <- -128;                    # ok: folded negative literal
$const: uint8  MAX_U8   <- 255;
$const: uint64 BIG      <- 0xFFFF_FFFF_FFFF_FFFF;   # 2^64 - 1
$const: float32 F32_ONE_TENTH <- 0.1;               # rounded once, directly to float32: 0x3DCCCCCD = 0.100000001490116...
$const: float64 F64_ONE_TENTH <- 0.1;               # 0x3FB999999999999A = 0.1000000000000000055511151231257827...
# $const: uint8 BAD <- 256;                          # ERR_CONST_OVERFLOW (does not fit uint8)
# $const: float32 BAD2 <- 1e39;                      # ERR_CONST_OVERFLOW (exceeds 3.4028235e38)

$test: "literal_exactness" {
    assert_eq(F32_ONE_TENTH as float64, 0.10000000149011612);      # float32(0.1) widened exactly
    assert_true(F64_ONE_TENTH != (F32_ONE_TENTH as float64));
    assert_eq(MIN_I8 as int32, -128);
    assert_eq(BIG, 18446744073709551615);
}
```

---

# 3. COMPLETE CATALOG OF BUILT-IN, HARDWARE & STANDARD LIBRARY CONSTANTS

## 3.1 Universal Mathematical & IEEE-754 Floating-Point Constants
Available directly in expressions (auto-scaling up to `float16k`) and exported via **`$std::math`** (`$std::math::scalar`):

| Constant Identifier | Namespace / Scope | Mathematical Value / Semantics | Precision Scaling |
| :--- | :--- | :--- | :--- |
| `pi` / `$std::math::PI` | Global built-in & `$std::math` | Archimedes' constant $\pi \approx 3.14159265358979323846\dots$ | Scales `float16` $\rightarrow$ `float16k` |
| `tau` | Global built-in | Full turn $2\pi \approx 6.28318530717958647692\dots$ | Scales `float16` $\rightarrow$ `float16k` |
| `e` / `$std::math::E` | Global built-in & `$std::math` | Euler's number $e \approx 2.71828182845904523536\dots$ | Scales `float16` $\rightarrow$ `float16k` |
| `phi` | Global built-in | Golden ratio $\frac{1+\sqrt{5}}{2} \approx 1.61803398874989484820\dots$ | Scales `float16` $\rightarrow$ `float16k` |
| `i` / `j` | Global complex unit | Imaginary unit $\sqrt{-1}$ | Complex literal & Cartesian ops |
| `inf` / `-inf` | Global IEEE-754 built-in | Positive / negative floating-point infinity | Matches target float width |
| `nan` | Global IEEE-754 built-in | Quiet Not-a-Number (`===` compares bitwise, `==` yields `false`) | Trap on `inf`/`nan` via `intr(0x05)` |

## 3.2 Complete Scalar & Boolean Type Bounds Matrix

| Data Type Family | Specific Widths / Variants | Bit Width | Range / Format Layout | Primary Usage Domain |
| :--- | :--- | :---: | :--- | :--- |
| **Boolean** | `bool` / `$bool` | 8b (ABI) / 1b (Mask) | `false` (`0x00`) / `true` (`0x01`) | Conditionals, predicates, flags, masks |
| **Signed Int (Small)** | `int4`, `int8`, `int16`, `int32`/`int`, `int64`/`long` | 4–64 | Two's complement: `[-8..7]` up to `[-2^63..2^63-1]` | Packed weights, counters, IDs |
| **Signed Int (Wide)** | `int128`, `int256`, `int512`, `int1k`, `int2k`, `int4k`, `int8k` | 128–8192 | `[-2^(W-1) .. 2^(W-1)-1]` | UUIDs, crypto, AVX-512, big-int |
| **Unsigned Int** | `uint4`, `uint8`, `uint16`, `uint32`/`uint`, `uint64`/`ulong` | 4–64 | `[0 .. 2^W - 1]` | Bytes, ports, addresses, lengths |
| **Unsigned Int (Wide)** | `uint128`, `uint256`, `uint512`, `uint1k..uint16k` | 128–16384 | `[0 .. 2^W - 1]` | `$vmem` addresses, hashes, post-quantum lattices |
| **Micro-Floats** | `float4-2e1m`, `float8-3e4m`, `float8-4e3m` | 4 / 8 | `1s+2e(bias 1)+1m`, `1s+3e(bias 3)+4m`, `1s+4e(bias 7)+3m` | AI activations, gradients, INT/FP4 quantization |
| **IEEE & Wide Floats** | `float16`, `float32`/`float`, `float64`/`double`, `float128`, `float256..float16k` | 16–16384 | IEEE 754 binary & multi-limb scientific floats | General compute, DSP, high-precision physics |
| **Characters & Strings** | `char8`/`utf-8`, `char16`/`utf-16`, `char32`/`utf-32`, `str` | 8 / 16 / 32 / fat | `0x00..0xFF`, `0x0000..0xFFFF`, `0x00000000..0x0010FFFF` | UTF streams, BMP, full Unicode scalars |
| **Complex** | `cmplx-int*`, `cmplx-uint*`, `cmplx-float*` | $2 \times W$ | Paired `(re, im)` scalar components | RF/FFT phasors, quantum & signal pipelines |

## 3.3 Unified Memory (`$vmem`), Cache, Page & Hash Table Metadata Constants

| Constant / Symbol | Value / Encoding | Category & Subsystem |
| :--- | :--- | :--- |
| `$vmem.$address_format` | `256` bits (`uint256`) | Global planetary-scale address bus width |
| `$address_mode` presets | `compact_64` (default, 8B), `medium_128` (16B), `extended_256` (32B) | Active pointer width in registers & structs |
| `$vmem` Tiers (`0`–`5`, **six** canonical tiers) | `$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage` (sub-class aliases: see the tier alias table below) | Memory hierarchy tier bindings |
| Hardware Cache Line | `64` bytes (`@align(64)`) | False-sharing & DMA alignment quantum |
| Page & Hugepage Sizes | `4 KB` (`4096` B), `2 MB`, `1 GB` | MMU physical `page` & virtual `vpage` sizes |
| Memory Protection Consts | `PAGE_NOACCESS`, `PROT_NONE`, `read`, `write`, `cached` | MMU / W^X / sandbox page flags |
| `SwissTableControlByte` | `0x80` = `EMPTY`, `0xFE` = `DELETED`, `0x00..0x7F` = top 7 H2 hash bits | 16-slot parallel SIMD probing at `87.5%` load factor |
| `$tny-ptr` Widths | `8`-bit / `16`-bit base-relative offset | Zero-64B-pointer overhead in `$micro_frame` & SRAM |
| `MemoryOrder` Constants | `Relaxed`, `Acquire`, `Release`, `AcqRel`, `SeqCst` | `$std::sync::atomic` hardware fence strength |

### `$vmem` Six-Tier Model and Tier Alias Table

`$vmem` has exactly **six** canonical tiers. Any other `$tier<N>_<name>` spelling in the docs is an *alias* or *sub-class* of one of these six and resolves to that tier's descriptor (it never creates a seventh tier):

| Tier | Canonical name | Hardware class | Notes |
| :-: | :--- | :--- | :--- |
| **0** | `$tier0_cache` | CPU/GPU/MPU caches (L1/L2/L3, shared memory, SRAM scratchpads) | Lowest latency (`<1 ns`-`10 ns`) |
| **1** | `$tier1_vram` | GPU memory (HBM / GDDR) | Tensor/`$param` home |
| **2** | `$tier2_dram` | Host RAM (DDR) | Default placement |
| **3** | `$tier3_cxl` | CXL-pooled coherent far memory | Also the attachment point for remote/pooled memory: RDMA or network-fabric memory is reached as a tier-3 pool, or as a remote `$vmem` fabric extension addressed by the Fabric/Node fields of the 256-bit pointer (see [`memory-safety.md`](../engines/memory-safety.md)); it is not a seventh tier |
| **4** | `$tier4_zram` | Storage-backed / compressed RAM ("storage converted to RAM", e.g. zram/zswap pools) | Compressed paging pool |
| **5** | `$tier5_storage` | NVMe / disk / persistent arrays | Direct-I/O backing tier |

| Alias / sub-class | Resolves to | Meaning |
| :--- | :-: | :--- |
| `$tier1_hbm` | `$tier1_vram` | HBM-only flavour of GPU memory |
| `$tier1_sram` | `$tier0_cache` (on-die) or `$tier1_vram` (GPU SRAM region) | On-chip SRAM scratch; resolved by the active device (SRAM next to a GPU SM is cache-class, tier 0) |
| `$tier1_secure_sram` | `$tier1_vram` (secure region) with `mlock`/zeroize-on-drop semantics | Hardware-isolated secret region for keys/passwords; `$const_time` access only |
| `$tier1_gpucache` | `$tier0_cache` | GPU L1/L2/shared cache |
| `$tier2_ram` | `$tier2_dram` | Short alias for host RAM |
| `$tier3_gpuram` | `$tier1_vram` | Legacy spelling for GPU RAM, deprecated: use `$tier1_vram` |
| `$tier3_nvme` | `$tier5_storage` | Legacy spelling for NVMe, deprecated: use `$tier5_storage` |
| `$tier4_net` | `$tier3_cxl` (network-fabric pool) | Remote/RDMA memory as a fabric extension |
| `$tier0_ram` | `$tier2_dram` | Legacy spelling, deprecated |

Aliases carry no distinct tier number: `$vmem.page_migrate` and `__vmem_tiers__` index only tiers `0`-`5`. The older "five-tier" model (LLC / HBM-DRAM / NVMe / distributed RDMA) is superseded by this six-tier model.

## 3.4 Routine Tier, Traffic Controller (`$tc`), Pipeline & Profiler Constants

| Constant / Bound | Value / Range | Subsystem |
| :--- | :--- | :--- |
| Routine Stack / Frame Footprints | `$routine_frame`: `2 KB–8 KB`; `$micro_frame`: `128 B–512 B`; `$nano_reg_ctx`: `64 B`; `$pico_routine`: `0 B` stack (opmask) | H-T-W-R routine-scale scheduler (`$std::routines`; four compute scales, not memory tiers) |
| `$tc` Priority Lanes | `$p0` (critical nano bypass), `$p1` (netpoller/I/O events), `$p2` (bulk workers) | `$traffic_controller` ingress rings |
| Hysteresis Watermarks | `$high_watermark_pct` (default `85`), `$low_watermark_pct` (default `30`) | `$tc` backpressure stall/resume bounds |
| Profiler Budget Guards (`$std::profiler`) | `$warmup_iterations`, `$trigger_iterations`, `$max_allowable_jitter_cycles`, `$high_watermark`, `ComplexityClass` (`O(1)`..`O(n!)`) | Sub-sampling Big-O extrapolation & leak audit |

## 3.5 Hardware ISA, Register, Firmware & Virtualization Constants

- **Vector & General-Purpose Register Constants**: `xmm0..xmm15` (128b), `ymm0..ymm15` (256b), `zmm0..zmm31` (512b), `q0..q31` (ARM NEON), `k0..k7` (AVX-512 opmasks), `P0..P15` (ARM SVE predicates), `rax..r15`, `rsp`, `rbp`, `rip`, `rflags`, `CR0`, `XCR0`, `DBGBCR0..DBGBCR15`, `VBAR_EL1`, `TPIDR_EL0`, `MPIDR`.
- **Firmware & ACPI Constants (`$std::firmware`)**: `MemoryRegionType`, `SystemPowerState` (`S0` working, `S3` suspend/resume, `S5` soft-off).
- **Kernel & Sandbox Constants (`$std::kernel`, `$lib::virt::*`)**: Linux namespace flags (`CLONE_NEWPID = 0x20000000`, `CLONE_NEWNET = 0x40000000`, `CLONE_NEWNS = 0x00020000`, `CLONE_NEWUSER = 0x10000000`, `CLONE_NEWIPC = 0x08000000`, `CLONE_NEWUTS = 0x04000000`, `CLONE_NEWCGROUP = 0x02000000`), POSIX capabilities (`CAP_NET_ADMIN`, `CAP_RAWIO`, `CAP_SYS_ADMIN`, `PR_CAPBSET_DROP`), `SeccompAction` (`SECCOMP_RET_ERRNO`), `SPI/GPIO` modes (`SpiMode`, `GpioDirection`, `GpioPull`, `GpioEdge`).

## 3.6 Compiler, Build Profiles, `@cfg` Predicates & Diagnostic Codes

- **Standard Build Profiles**: `dev` (`-O0`, DWARF v5, `unwind`, `$asan`), `release` (`-O3`, full LTO, stripped/PDB, `unwind`), `realtime` (`-O3` deterministic, `abort`, `$zero_allocation: true`), `size_opt` (`-Oz`, aggressive DCE, `abort`).
- **`@cfg` Compile-Time Constants**:
  - `target_arch`: `"x86_64"`, `"aarch64"`, `"nvptx64"`, `"wasm32"`
  - `target_os`: `"linux"`, `"windows"`, `"macos"`, `"none"` (bare-metal)
  - `profile`: `"dev"`, `"release"`, `"realtime"`, `"size_opt"`
  - `feature`: declared keys from `registrar.pkg.yml` (e.g., `"gpu_accel"`)
- **Module, Import & Runtime Status Constants**:
  - `ERR_MOD_001`..`ERR_MOD_501`, `E_FORBIDDEN_DUNDER_EXPORT`, `E_IMPORT_NOT_FOUND`, `E_SYMBOL_NOT_EXPORTED`, `W_EXPORT_PRIVATE`, `W_EXPORT_PRIVATE_SYMBOL`, `W_SHADOWED_IMPORT`, `W_UNUSED_IMPORT`, `STATUS_OK`, `STATUS_ERR`.

## 3.7 Integer & Floating-Point Limits (the `T::MIN` / `T::MAX` Family)

Associated constants are written `T::NAME` (the form used throughout the std documents, e.g. `u64::MAX`, `i32::MAX` in [`std-math-library.md`](../std/math/std-math-library.md)) and are `$const`. Their values are fixed by the type width, never by the target.

> **PENDING CONVENTION (R2-A2-16)**: `T::MIN`, `T::MAX`, `T::BITS`, `T::EPSILON`, ... spelled as associated constants of the primitive types are used by the std documents but not defined in `docs/conventions/`; the C-style global names (`INT32_MAX`, `DBL_EPSILON`, `FLT_RADIX`, ... in [`std-clib-library.md`](../std/core/std-clib-library.md)) are the defined alternative.

**Integers** (`BITS` = width; signed `MIN = -2^(BITS-1)`, `MAX = 2^(BITS-1) - 1`; unsigned `MIN = 0`, `MAX = 2^BITS - 1`):

| Type | `BITS` | `MIN` | `MAX` | C `<stdint.h>` / Java / Rust analogue |
| :--- | :-: | :--- | :--- | :--- |
| `int4` / `uint4` | 4 | `-8` / `0` | `7` / `15` | (none; `_BitInt(4)` in C23) |
| `int8` / `uint8` | 8 | `-128` / `0` | `127` / `255` | `INT8_MIN`..`UINT8_MAX`, `Byte.MIN_VALUE`, `i8::MIN` |
| `int16` / `uint16` | 16 | `-32768` / `0` | `32767` / `65535` | `INT16_MAX`, `Short.MAX_VALUE`, `i16::MAX` |
| `int32` / `uint32` | 32 | `-2147483648` / `0` | `2147483647` / `4294967295` | `INT32_MAX`, `Integer.MAX_VALUE`, `i32::MAX` |
| `int64` / `uint64` | 64 | `-9223372036854775808` / `0` | `9223372036854775807` / `18446744073709551615` | `INT64_MAX`, `Long.MAX_VALUE`, `i64::MAX` |
| `int128` / `uint128` | 128 | `-170141183460469231731687303715884105728` / `0` | `170141183460469231731687303715884105727` / `340282366920938463463374607431768211455` | `__int128`, `i128::MAX` |
| `int256` .. `int8k`, `uint256` .. `uint16k` | 256 .. 8192 / 16384 | `-2^(W-1)` / `0` | `2^(W-1) - 1` / `2^W - 1` | `BigInteger` (heap) / `_BitInt(N)` |
| `usize` / `isize` | pointer width of the active `$address_mode` (`64` for `compact_64`; `128`/`256` for `medium_128`/`extended_256`) | per width | per width | `size_t`, `usize::MAX` |

**Floating point** (IEEE-754 binary interchange formats; `EPSILON` = distance from `1.0` to the next representable value `= 2^(1 - MANT_DIG)`; `MIN_POSITIVE` = smallest normal; `TRUE_MIN` = smallest subnormal; `DIG` = decimal digits that survive a decimal -> binary -> decimal round trip; `MAX_DIGITS10` = digits needed to round-trip binary -> decimal -> binary):

| Constant | `float16` | `bfloat16` | `float32` | `float64` | `float128` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `BITS` (sign/exp/mant) | 16 (1/5/10) | 16 (1/8/7) | 32 (1/8/23) | 64 (1/11/52) | 128 (1/15/112) |
| `MANT_DIG` (incl. implicit bit) | 11 | 8 | 24 | 53 | 113 |
| `RADIX` | 2 | 2 | 2 | 2 | 2 |
| `EPSILON` | `2^-10 = 9.765625e-4` | `2^-7 = 7.8125e-3` | `2^-23 = 1.1920929e-7` | `2^-52 = 2.220446049250313e-16` | `2^-112 = 1.9259299443872359e-34` |
| `MAX` | `65504` | `3.3895314e38` | `3.4028235e38` | `1.7976931348623157e308` | `1.1897314953572317e4932` |
| `MIN` (lowest = `-MAX`) | `-65504` | `-3.3895314e38` | `-3.4028235e38` | `-1.7976931348623157e308` | `-1.1897314953572317e4932` |
| `MIN_POSITIVE` | `2^-14 = 6.103515625e-5` | `2^-126 = 1.1754944e-38` | `2^-126 = 1.1754944e-38` | `2^-1022 = 2.2250738585072014e-308` | `2^-16382 = 3.3621031431120935e-4932` |
| `TRUE_MIN` (subnormal) | `2^-24 = 5.9604645e-8` | `2^-133 = 9.1835496e-41` | `2^-149 = 1.4012985e-45` | `2^-1074 = 4.9406564584124654e-324` | `2^-16494 = 6.4751751194380251e-4966` |
| `MAX_EXP` / `MIN_EXP` | 16 / -13 | 128 / -125 | 128 / -125 | 1024 / -1021 | 16384 / -16381 |
| `DIG` | 3 | 2 | 6 | 15 | 33 |
| `MAX_DIGITS10` | 5 | 4 | 9 | 17 | 36 |

Values for `float256` and wider follow the IEEE-754 interchange rule: exponent bits `= round(4 * log2(k)) - 13` for `k >= 128` multiples of 32 (`float256`: 19 exponent bits, 236 stored fraction bits, `MANT_DIG = 237`, `EPSILON = 2^-236`); the `1k`..`16k` formats are multi-limb extended precision and expose the same constants with `MANT_DIG = BITS - EXP_BITS`.

**Micro-floats** (AI/quantisation formats; `1` sign bit each; special-value encoding noted):

| Type | Layout | Bias | `MAX` finite | `MIN_POSITIVE` | Specials |
| :--- | :--- | :-: | :--- | :--- | :--- |
| `float4-2e1m` (E2M1) | 1 / 2 / 1 | 1 | `6.0` | `1.0` | no `inf`/`nan`; values `{0, 0.5, 1, 1.5, 2, 3, 4, 6}` |
| `float8-4e3m` (E4M3) | 1 / 4 / 3 | 7 | `448` (OCP "FN" encoding: no `inf`, exponent=15 mantissa=7 is `nan`) | `2^-6 = 0.015625` | one `nan` pattern per sign |
| `float8-3e4m` (E3M4) | 1 / 3 / 4 | 3 | `15.5` (all-ones exponent reserved for `inf`/`nan`: `2^3 * (1 + 15/16)`) | `2^-2 = 0.25` | IEEE-like: `inf` and `nan` encoded by the all-ones exponent |

> **RESOLVED (R2 audit, datatypes §1.8.1)**: both encoding styles are intentional and each row is internally consistent (`float8-4e3m` = OCP FN style, `float8-3e4m` = IEEE style); the text below is retained as the original rationale. **(was PENDING R2-A2-17)**: the micro-float table is aligned with the normative format table of [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Section 1.8.1, which uses an OCP-FN encoding for `float8-4e3m` (no infinity, `MAX = 448`) but an IEEE-like encoding for `float8-3e4m` (`MAX = 15.5`). The mixed encoding styles are inconsistent (an IEEE-like E4M3 would have `MAX = 240`; an FN-style E3M4 `MAX = 30`) and the conventions do not state a rule; `bfloat16` has no named scalar type yet (R2-A6-07) and is listed here as the format `float16-8e7m` that the naming pattern implies.

**Worked example (limits and exactness).**

```vetra
$test: "limits_and_epsilon" {
    assert_eq(uint8::MAX as int32 + 1, 256);
    assert_eq(int32::MIN, -2147483648);
    assert_eq(uint64::MAX, 18446744073709551615);
    assert_eq(float64::EPSILON, 2.220446049250313e-16);
    assert_eq(1.0 + float64::EPSILON / 2.0, 1.0);              # half-epsilon rounds to even: 1.0
    assert_true(1.0 + float64::EPSILON != 1.0);
    assert_eq(float32::MAX * 2.0, inf as float32);              # overflow -> +inf under round-to-nearest
    assert_true(float64::TRUE_MIN > 0.0 && float64::TRUE_MIN / 2.0 == 0.0);   # gradual underflow ends at 2^-1074
    assert_true(!(nan == nan));                                 # == is false for NaN
    assert_true(nan === nan);                                   # === is bitwise: identical payload and sign compare identical
}
```

## 3.8 Mathematical Constants (Full Catalog)

`pi`, `tau`, `e`, `phi` are global built-ins (Section 3.1); the others are `$std::math` constants named in upper case. Values to 21 significant digits; each scales to the destination float width (correctly rounded; for `float16k` the value is computed to 16384 bits).

| Vetra name | Value | C `<math.h>` | C++ `<numbers>` | Java `Math`/other | Python `math` | Rust `consts` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `pi` | `3.14159265358979323846` | `M_PI` | `pi` | `Math.PI` | `math.pi` | `PI` |
| `tau` (2 pi) | `6.28318530717958647692` | n/a | n/a | n/a | `math.tau` | `TAU` |
| `PI_2` (pi/2) | `1.57079632679489661923` | `M_PI_2` | n/a | n/a | n/a | `FRAC_PI_2` |
| `PI_4` (pi/4) | `0.785398163397448309616` | `M_PI_4` | n/a | n/a | n/a | `FRAC_PI_4` |
| `FRAC_1_PI` (1/pi) | `0.318309886183790671538` | `M_1_PI` | `inv_pi` | n/a | n/a | `FRAC_1_PI` |
| `FRAC_2_PI` (2/pi) | `0.636619772367581343076` | `M_2_PI` | n/a | n/a | n/a | `FRAC_2_PI` |
| `FRAC_1_SQRT_PI` | `0.564189583547756286948` | n/a | `inv_sqrtpi` | n/a | n/a | n/a |
| `FRAC_2_SQRT_PI` | `1.12837916709551257390` | `M_2_SQRTPI` | n/a | n/a | n/a | `FRAC_2_SQRT_PI` |
| `e` | `2.71828182845904523536` | `M_E` | `e` | `Math.E` | `math.e` | `E` |
| `LOG2_E` | `1.44269504088896340736` | `M_LOG2E` | `log2e` | n/a | n/a | `LOG2_E` |
| `LOG10_E` | `0.434294481903251827651` | `M_LOG10E` | `log10e` | n/a | n/a | `LOG10_E` |
| `LN_2` | `0.693147180559945309417` | `M_LN2` | `ln2` | n/a | n/a | `LN_2` |
| `LN_10` | `2.30258509299404568402` | `M_LN10` | `ln10` | n/a | n/a | `LN_10` |
| `LOG2_10` | `3.32192809488736234787` | n/a | n/a | n/a | n/a | `LOG2_10` |
| `LOG10_2` | `0.301029995663981195214` | n/a | n/a | n/a | n/a | `LOG10_2` |
| `SQRT_2` | `1.41421356237309504880` | `M_SQRT2` | `sqrt2` | n/a | n/a | `SQRT_2` |
| `FRAC_1_SQRT_2` | `0.707106781186547524401` | `M_SQRT1_2` | n/a | n/a | n/a | `FRAC_1_SQRT_2` |
| `SQRT_3` | `1.73205080756887729353` | n/a | `sqrt3` | n/a | n/a | n/a |
| `FRAC_1_SQRT_3` | `0.577350269189625764509` | n/a | `inv_sqrt3` | n/a | n/a | n/a |
| `EULER_GAMMA` | `0.577215664901532860607` | n/a | `egamma` | n/a | n/a | `EGAMMA` (nightly) |
| `phi` (golden ratio) | `1.61803398874989484820` | n/a | `phi` | n/a | n/a | `PHI` (nightly) |

Special values: `inf`, `-inf`, `nan` (quiet). `nan` carries a payload (`MANT_DIG - 2` free bits); `===` compares bit patterns including the payload and sign, `==` is always `false` for `nan`. Signed zero: `-0.0 == 0.0` is `true`, `-0.0 === 0.0` is `false`, `1.0 / -0.0 == -inf`.

## 3.9 IEEE-754 Environment Constants (`$fenv`)

| Constant | Meaning | C `<fenv.h>` | x86-64 | ARM64 |
| :--- | :--- | :--- | :--- | :--- |
| `FE_TONEAREST` | round to nearest, ties to even (default) | `FE_TONEAREST` | MXCSR RC=`00` | FPCR RMode=`00` |
| `FE_DOWNWARD` | toward `-inf` | `FE_DOWNWARD` | RC=`01` | RMode=`10` |
| `FE_UPWARD` | toward `+inf` | `FE_UPWARD` | RC=`10` | RMode=`01` |
| `FE_TOWARDZERO` | truncate | `FE_TOWARDZERO` | RC=`11` | RMode=`11` |
| `FE_INVALID` | invalid operation (`0/0`, `inf - inf`, `sqrt(-1)`) -> `nan` | `FE_INVALID` | MXCSR bit 0 | FPSR IOC |
| `FE_DIVBYZERO` | finite / 0 -> `inf` | `FE_DIVBYZERO` | bit 2 | DZC |
| `FE_OVERFLOW` | result too large -> `inf` or `MAX` | `FE_OVERFLOW` | bit 3 | OFC |
| `FE_UNDERFLOW` | tiny and inexact result | `FE_UNDERFLOW` | bit 4 | UFC |
| `FE_INEXACT` | rounding occurred | `FE_INEXACT` | bit 5 | IXC |

The rounding constants are those of the `$fenv: ($round <- ...)` directive ([`directives-and-build-profiles.md`](directives-and-build-profiles.md)); the flag constants are read through `$std::numerics` ([`std-numerics-library.md`](../std/math/std-numerics-library.md)). Trapping of `inf`/`nan` (`intr(0x05)` in the table of Section 3.1) is **off** by default and enabled per scope.

---

# 4. CONSTANT SIDE-CHANNEL SECURITY & MODULE EXPORTS

## 4.1 Constant-Time Execution & Secure Memory (`$const_time`, `$std::crypto`)
- Secret constants (keys, nonces, HMAC secrets) stored in `$tier1_secure_sram` / `mlock` pages must be compared exclusively via `$std::crypto::constant_time_compare` or functions annotated with `$const_time` to guarantee zero data-dependent branch timing or cache side channels.

## 4.2 Exporting Constants & Enums (`$export`)
- `$const` exports only immutable compile-time constants; `$var` exports both `$const` and mutable module globals; `$enum` exports scoped constant sets and bitflags; `$export:$all{$const, $enum}` exports all constants and enums in the namespace.

```vetra
$export: {
    $const: { PI_CONST, MAX_CONNECTIONS, STRICT_BORROW_MODE, RING_CAPACITY },
    $enum:  { MachineState, HttpStatus, HardwareFlags },
    $list:  { DEFAULT_CIPHERS },
    $tuple: { SYSTEM_INFO },
    $dict:  { DEFAULT_LIMITS },
    $set:   { TRUSTED_LOOPBACK }
}
```

---

# PART II — EXHAUSTIVE CONTAINERS REFERENCE

---

# 5. MASTER LANGUAGE CONTAINER TAXONOMY

Every storage, structural, concurrent, memory, functional, isolation, and differentiable parametric container in Vetra falls into one of **8 unified tiers**:

| Tier | Family | All Container Constructs / Types | Backing Layout | Default `$vmem` Tier | Thread Safety |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **1** | **Hardware Registers & Buffers** | `$reg` / `REG[size]`, `$buf` / `BUF[topo:T:N]` (**9** topologies: `SISO`, `SIPO`, `PIPO`, `PISO`, `LILO`, `LIFO`, `FIFO`, `FILO`, `Universal`), `PageLockedBuffer` | Silicon reg file / circular hardware buffer / DMA pinned RAM | CPU Regs / `$tier0_cache` / `$tier2_dram` | Manual (`en`/`dis-en intr`) or DMA atomic |
| **2** | **Contiguous Arrays, Tensors & SIMD** | `$arr` / `Arr[T:d...]`, `Mat4x4`, `Tensor`, `$dlpack_ptr`, `SmallVec[T,N]`, `$padded_array` / `CachePaddedWorkerArray` / `CachePaddedWorkerSlotArray`, `f32x4..f64x8`, `m32x16`/`m64x8`, `SimdWarpRoutineBatch` | Dense strided slab / inline stack + DRAM / `@align(64)` / ZMM reg | `$tier0_cache` / `$tier1_vram` / `$tier2_dram` | Borrow-checked / Disjoint lanes |
| **3** | **Built-In Dynamic & Node Collections** | `$list`, `$tuple`, `$dict`, `$set` (bitset/hash), `$ll` / `$linked_list` (64B unrolled chunks), `$queue`, `$tree`, `$ht` / `$hash_table`, `$counter` | Dynamic slice / inline struct / Robin Hood SIMD table / clocked reg | `$tier2_dram` / `$tier0_cache` | Borrow-checked / Atomic `$queue` |
| **4** | **Standard Collections (`$std::collections` / `$std::graphics`)** | `Vector[T]`, `SmallVec[T,N]`, `Deque[T]`, `HashMap[K,V]`, `BTreeMap[K,V]`, `HashSet[T]`, `BTreeSet[T]`, `BinaryHeap[T]` (4-ary), `ConcurrentHashMap[K,V]`, `LockFreeQueue[T]`, `RingBuffer[T]`, `MpmcRingBuffer[T]`, `BloomFilter`, `FrameBufferHdr`, `BvhTree`, `PacketMbvh8`, `IndexedMesh` | SwissTable 16B SIMD / 64B B-Tree nodes / Michael-Scott / Vyukov ring / SAH BVH slab & RGBA16F framebuffer | `$tier2_dram` / `$tier1_vram` | `Concurrent*` / `LockFree*` / `Ring*` are wait/lock-free |
| **5** | **Concurrency, Routines & Pipeline Containers** | `$routine_frame`, `$micro_frame`, `$nano_reg_ctx`, `MicroFrameSlabArena`, `$chan[T]`, `UnbufferedChannel`/`UnbufferedRendezvousChan`, `BoundedChannel`/`BoundedMpmcChanRing`, `PriorityChannel`/`PriorityTieredChan`, `$chan_ring`/`LockFreeChannelRing`, `$deque[work_steal]`/`ChaseLevWorkStealingDeque`, `$worker_pool`/`HyperthreadWorkerPool`, `$latch`/`StageLatchBuffer`, `$rob`/`SuperscalarReorderBuffer`, `BulkTaskScatterBuffer`, `SelectMultiplexer`, `RoutineWaitGroup` | Split stack / 128B `$struct` slab / Vyukov seq ring / Chase-Lev circular array / clocked double-latch / circular ROB | `$tier0_cache` / `$tier1_vram` / `$tier2_dram` | Wait-free / Lock-free CAS / Single-owner |
| **6** | **Memory, Allocators, Smart Ptrs & Ownership** | `$vmem` (6 tiers), `$page`, `$vpage`, `$tny-ptr`, `ArenaAllocator`, `SlabAllocator`, `BuddyAllocator`, `PoolAllocator`, `StackAllocator`, `Unique[T]`, `Shared[T]`, `Weak[T]`, `Pinned[T]`, `$atomic[T]`/`AtomicU64`/`AtomicBool`, `$own`, `$ref`, `$mut_ref` | Arena / slab free-list / power-of-2 buddy / atomic RC block / MMU page table | `$tier0_cache`–`$tier5_storage` | `Shared` & `$atomic` lock-free; `$own`/`$mut_ref` exclusive |
| **7** | **Composite, Algebraic, Decorator & System Containers** | `$struct`, `$cls`/`$obj`, `$pl`, `$stmac`, `$dec` (`ContainerWrapperSpec`, `ContainerBehaviorWrapper`), `Result[T,E]`, `Option[T]`, `Promise[T]`, `$pu`/`$mem`/`$store`, `$lib::virt::container` (`ContainerConfig`, `NamespaceMask`, `MountEntry`, `UidMapping`, cgroups, enclaves) | Aligned record / tagged union / AST wrapper / OS kernel namespace | Stack / `$vmem` / Kernel | Per-type borrow / OS isolation |
| **8** | **Parametric Differentiable Training Containers (`$std::dl`)** | `$param` / `PARAM[T:d...]`, `$pbuf` / `PBUF[T:d...]`, `$preg` / `PREG[T:d...]`, `$plist` / `PLIST[T]`, `$pdict` / `PDICT[K,T]`, `$pshard` / `PSHARD[mesh:T:d...]`, `$pslice` / `PSLICE[T:idx]`, `$parray` / `PARRAY[T:steps:d...]`, `$ppl` / `$parampipeline` / `PARAMPPL[stages:sched:mb]` | Autograd tape leaves / persistent buffers / `$tier0_cache`+`$tier1_vram` SRAM grad & moment slots / trackable lists & dicts / sharded `DTensor` / `IndexedSlices` / loop `TensorArray` / static-coerced differentiable model pipeline | `$tier1_vram` / `$tier0_cache` / `$tier2_dram` | Exclusive `$param`/`$preg` grad-tape tracked; Collective/Sharded sync on `$pshard`; `$ppl` forces all non-parametric containers `$static` so zero gradients cut off |

## 5.1 Master Container Matrix: Execution Class, Allocation, Concurrency & Errors

The eight families of the taxonomy share one set of cross-cutting rules; this matrix is the single place where they are stated. Operation-level signatures live in the owning documents ([`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Sections 4-7, [`collections-and-data-structures.md`](collections-and-data-structures.md), [`std-data-structures-library.md`](../std/core/std-data-structures-library.md), [`std-mem-library.md`](../std/core/std-mem-library.md), [`std-sync-library.md`](../std/core/std-sync-library.md)).

| Family / container | Allocation (where / when) | Growth | Operation execution class | Failure surface | Upstream equivalents |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `$reg` / `REG[N]` | register file or `$tier0_cache` slot; static | none | inline (single instruction or short sequence); `en`/`dis` interrupt enable is **SYNC-GATE** (top-half ISR ack class) | width mismatch / bit index `>= N` compile error | C bit-fields, `uint64_t` + masks; C++ `std::bitset`; Rust `bitflags`; Java `BitSet` |
| `$buf` / `BUF[topo:T:N]` | `N * $sizeof(T)` in `$tier2_dram` (or `@tier_hint(sram)` -> `$tier0_cache`), 64-byte aligned; at declaration | none (fixed `N`; `@buf.chg` re-capacities) | `push`/`pop` inline wait-free; `clock`/`trigger` on a device-bound buffer ASYNC (`$intr`) | full/empty per overflow policy; `Err(BufBusy)` on PISO reload | C ring buffers, `boost::circular_buffer`, Java `ArrayBlockingQueue`, Rust `heapless::spsc::Queue` |
| `PageLockedBuffer` | pinned physical frames (`$tier2_dram`, 4 KiB or 2 MiB pages); at creation | none | creation ASYNC (page pinning may fault); `get_bus_address` inline | pin limit exceeded -> `ERR_COL_104`-class allocation failure | CUDA `cudaHostAlloc`, Linux `mlock`+`MAP_HUGETLB`, DPDK mbuf pools |
| `$arr` / `Arr[T:dims]` | stack, static, or `$vmem` slab by size (stack up to 64 KiB by default, else `$tier2_dram`); at declaration | none | inline; large bulk ops (`+++`, reductions) ASYNC when device-resident | OOB index trap (`E0401`) | C arrays, C++ `std::array`, Rust `[T; N]`, `ndarray` |
| `SmallVec[T, N]` | inline `N` slots, then `$tier2_dram` | geometric x2 | inline; spill allocation is ASYNC-safe (non-blocking allocator) | `ERR_COL_103` capacity overflow, `ERR_COL_104` allocation failed | Rust `smallvec`, LLVM `SmallVector`, Boost `small_vector` |
| `$list` | contiguous in `$tier2_dram` | geometric x1.5-x2, amortised `O(1)` push | inline | `ERR_COL_101` (index), `ERR_COL_103`, `ERR_COL_104` | Python `list`, Java `ArrayList`, C++ `std::vector`, Rust `Vec` |
| `$tuple` | stack / enclosing struct | none (fixed arity) | inline | none at run time (arity is static) | Python `tuple`, C++ `std::tuple`, Rust tuples, Java `record` |
| `$dict` / `HashMap[K,V]` | SwissTable groups of 16 control bytes + slots in `$tier2_dram` | resize at 87.5% load factor, rehash is incremental (ASYNC background migration, formal FSM in std-collections Section 6) | inline lookup; resize ASYNC | `ERR_COL_105` seed fault, `ERR_COL_107` structural mutation under borrow | Python `dict`, Java `HashMap`, C++ `unordered_map`, Rust `HashMap`/`hashbrown`, Abseil `flat_hash_map` |
| `$set` | hash set (same table) or dense bitset for integer domains `<= 2^20` | as `$dict` / fixed | inline | as `$dict` | Python `set`, Java `HashSet`/`BitSet`, C++ `unordered_set`/`bitset` |
| `$ll` / `$linked_list` | 64-byte unrolled chunks | per chunk | inline | iterator invalidation `ERR_COL_107` | C++ `std::list`/`forward_list`, Java `LinkedList`, Rust `LinkedList` |
| `$queue` | ring (`$tier2_dram`) | none for bounded; segment chain for unbounded | enqueue/dequeue inline lock-free; blocking-looking `dequeue` on empty is ASYNC (parks the `$routine`) | `ERR_COL_108` full (bounded), `ChannelError::Closed` | Java `ConcurrentLinkedQueue`/`BlockingQueue`, C++ `std::queue`, Rust `crossbeam::queue` |
| `$tree` / `BTreeMap` | 64-byte-node B-Tree | node split | inline | `ERR_COL_106` invalid range | Java `TreeMap`, C++ `std::map`, Rust `BTreeMap` |
| `$ht` / `$hash_table` | open addressing + 1-byte tags | resize | inline | as `$dict` | Abseil, `hashbrown`, Robin Hood tables |
| `$chan[T]`, `Bounded*`, `Priority*` | ring in `$vmem` | none (capacity fixed at creation) | `send`/`recv` that would block are **ASYNC** (park the routine, never an OS thread); `try_send`/`try_recv` inline | `ChannelError` (`Closed`, `Full`, `Empty`, `Disconnected`, `Poisoned`) | Go channels, Rust `crossbeam-channel`/`tokio::mpsc`, Java `BlockingQueue`, Python `queue.Queue` |
| `$deque[work_steal]` | circular array (power-of-two capacity) | doubling (owner only) | owner push/pop inline wait-free; steal lock-free | `ERR_COL_102` capacity not power of two | Chase-Lev (Rust `crossbeam-deque`, Go runtime, Java `ForkJoinPool`) |
| `$rob`, `$latch` | `$tier0_cache` | none | inline (clocked) | flush on mispredict | CPU microarchitecture structures |
| `ArenaAllocator`, `SlabAllocator`, ... | backing region from `$vmem` | chunk chain | alloc inline `O(1)`; chunk acquisition ASYNC | `ERR_COL_104` | Rust `bumpalo`, C++ `std::pmr::monotonic_buffer_resource`, jemalloc/tcmalloc, Linux slab |
| `Unique`/`Shared`/`Weak`/`Pinned` | pointee in `$tier2_dram` (or any tier via allocator) | n/a | inline; `Shared` count updates are atomic RMW | `ERR_MEM_007` refcount overflow | Rust `Box`/`Arc`/`Weak`/`Pin`, C++ `unique_ptr`/`shared_ptr`/`weak_ptr` |
| `Result`/`Option` | inline tagged union | none | inline | n/a | Rust `Result`/`Option`, C++ `std::expected`/`optional`, Java `Optional` |
| `$param` family | `$tier1_vram`/`$tier0_cache` per placement | per `@pbuf.chg` | `$ppl` kernels ASYNC | `E6001`-`E6007` | `torch.nn.Parameter`, `tf.Variable` |

Rules common to the whole table: (1) no container operation in this document is a SYNC-GATE except the interrupt-enable controls of `$reg`/`$buf` and the explicit durability/zeroisation operations of the allocator/secure-memory section; (2) every allocation failure is reported through `Result` (`ERR_COL_104`) or, for infallible-looking constructors, as a `$panic` under `abort` / unwinding under `unwind` profile (never undefined behaviour); (3) a container never frees memory that a live view/borrow still references (borrow checker, `ERR_COL_107` for the dynamic case); (4) a container that crosses a `$vmem` tier boundary does so only through an explicit `to_tier`/`@tier_hint`, and the move is ASYNC.

---

# 6. HARDWARE REGISTER & STREAMING BUFFER CONTAINERS

## 6.1 Registers (`$reg` / `REG[size]`)
- **Fixed-Width Silicon Registers**: `REG[8]`, `REG[16]`, `REG[32]`, `REG[64]`, `REG[128]`, `REG[256]`, `REG[512]`, `REG[1024]`, `REG[2048]`, `REG[4096]`, `REG[8192]` (plus `$reg[Universal:N]`).
- **Boolean Bit Access & Sub-Field Slicing**: `reg[bit]` returns or assigns a 1-bit `bool` flag; `reg[msb:lsb]` extracts an integer slice.
- **ISA Shift & Rotate Primitives**:
  - Statements: `LS reg, k;` (left shift), `RS reg, k;` (right shift), `LR reg, k;` (circular left rotate), `RR reg, k;` (circular right rotate).
  - Operators: `<&s`, `>&s`, `<&r`, `>&r`.

```vetra
REG[64] r_control;
$reg[Universal:32]: $shift_reg;

r_control[0] = true;                 # Enable bit (1-bit bool)
r_control[1] = false;                # Disable interrupt flag
REG[4] mode_bits = r_control[7:4];   # Extract 4-bit nibble slice

LS r_control, 4;
r_control = r_control <&r 8;
```

## 6.2 Streaming Buffers (`$buf` / `BUF[topology:dtype:size]`) — All 9 Formal Topologies
Every buffer container operates either asynchronously on events or synchronously on hardware **`clock`** / **`trigger`** edges, and supports whole-element shifts/rotations (**`<<&s`**, **`>>&s`**, **`<<&r`**, **`>>&r`**):

| # | Topology | Full Name | Insertion / Drain Discipline | Primary Hardware & Runtime Role |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **`SISO`** | Serial In Serial Out | 1 item in per tick, 1 item out after $N$ stages | Synchronous delay line, pipeline stage |
| **2** | **`SIPO`** | Serial In Parallel Out | Loaded serially 1-by-1, read in parallel across full width | UART/SPI deserializers, serial ingress capture |
| **3** | **`PIPO`** | Parallel In Parallel Out | Full width loaded & read simultaneously in 1 cycle | Bus staging register, latch barrier |
| **4** | **`PISO`** | Parallel In Serial Out | Bulk parallel load in 1 cycle, drained serially | Network serializers, TX shift transmitters |
| **5** | **`LILO`** | Last In Last Out | Tail-anchored sequential preservation | Ordered log draining, tail-locked streams |
| **6** | **`LIFO`** | Last In First Out | Most recent element written exits first | Hardware call stacks, undo frames, DFS |
| **7** | **`FIFO`** | First In First Out | Earliest element written exits first | Decoupled Rx/Tx rings, packet queues |
| **8** | **`FILO`** | First In Last Out | Bottom element retained until all newer items drain | Scoped stack frames, nested transactions |
| **9** | **`Universal`** | Bidirectional Universal | Runtime-switchable SISO/SIPO/PIPO/PISO + left/right shift/rotate | General SIMD staging, protocol adapters |

```vetra fragment
BUF[SISO:float32:64]  delay_line;
BUF[SIPO:uint8:8]     spi_rx_deser;
BUF[PIPO:bool:32]     lane_valid_latch;
BUF[PISO:uint8:8]     uart_tx_ser;
BUF[LILO:uint64:128]  audit_tail_buf;
BUF[LIFO:int32:256]   hw_eval_stack;
BUF[FIFO:int64:1024]  packet_rx_fifo;
BUF[FILO:uint32:64]   rollback_frames;
BUF[Universal:uint32:32] univ_shifter;

# Element-level buffer shift & rotate
packet_rx_fifo <<&s 2;               # Shift elements left by 2 slots (zero-fill tail)
univ_shifter   >>&r 4;               # Circularly rotate elements right by 4 slots

# Hardware timing signals
clock  delay_line;
trigger uart_tx_ser;
```

## 6.3 Page-Locked DMA Buffer (`PageLockedBuffer` — `$std::mem::dma`)
Pins physical frames in `$vmem.$tier2_dram` (4 KB or 2 MB hugepages) and exposes direct PCIe/NVMe physical bus addresses (`get_bus_address() -> u64`) with zero kernel copy.

---

# 6A. PARAMETRIC DIFFERENTIABLE TRAINING CONTAINERS (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)

Every deep-learning model, Transformer/LLM/MoE topology, autograd tape, distributed parameter shard, and optimizer in [`$std::dl`](../std/ml-dl/std-deep-learning-library.md) uses Vetra's **9-member Parametric Container Family** modeled after Python's **PyTorch** and **TensorFlow / Keras** training containers:

| Container | Typed Bracket Form | PyTorch / TensorFlow Counterpart | Memory Placement & Gradient / Updation Role |
| :--- | :--- | :--- | :--- |
| **`$param`** | `PARAM[dtype:dims...]` | `nn.Parameter` / `UninitializedParameter`; `tf.Variable(trainable=true)` | Learnable parameter container (`requires_grad = true`); auto-registers in `named_parameters()`, receives `.grad` in `$preg`, and updated via `@param.chg` optimizer steps |
| **`$pbuf`** | `PBUF[dtype:dims...]` | `nn.Buffer` / `register_buffer(persistent=...)`; `tf.Variable(trainable=false)` | Stateful parametric buffer (BatchNorm `running_mean`/`running_var`/`num_batches_tracked`, causal masks, RoPE tables, static KV caches, quantization scales, EMA shadows, Keras metrics); synced across `.to()`/DDP and mutated via `@pbuf.chg` |
| **`$preg`** | `PREG[dtype:dims...]` | `GradientTape` intermediates, `ctx.save_for_backward`, `.grad` / `exp_avg` / `exp_avg_sq` / FP32 master shadows | Hardware-bound `$tier0_cache`/`$tier1_vram` SRAM parametric register staging reverse-mode VJP/JVP accumulators, grad-clip/unscaling slots, and optimizer state |
| **`$plist`** | `PLIST[T]` | `nn.ParameterList` / `nn.ModuleList`; TF Trackable `ListWrapper` | Ordered parametric collection recursively registering nested `$param`/`$pbuf`/`Module` leaves (unlike non-parametric `$list`) |
| **`$pdict`** | `PDICT[K, T]` | `nn.ParameterDict` / `nn.ModuleDict` / `param_groups`; TF `_DictWrapper` | Keyed parametric map exposing nested parameters and binding per-group optimizer hyperparameters (`lr`, `weight_decay`, `betas`) |
| **`$pshard`** | `PSHARD[mesh:place:T:dims...]` | `DTensor` / `FSDP FlatParameter`; `MirroredVariable` / `SyncOnReadVariable` / `ShardedVariable` | Distributed/sharded parametric container bound to `DeviceMesh` (`Shard`/`Replicate`/`Partial`) triggering collective gradient all-reduce / reduce-scatter before updation |
| **`$pslice`** | `PSLICE[dtype:idx_dtype]` | `tf.IndexedSlices`; PyTorch sparse `Embedding` / `SparseAdam` / `Adagrad` / `Ftrl` slices | Sparse `(indices, values, dense_shape)` slice container allowing exact sparse gradient computation & row updates without dense allocation (embeddings & MoE token dispatch) |
| **`$parray`** | `PARRAY[dtype:steps:elem_shape]` | `tf.TensorArray`; PyTorch compiled `scan`/`while_loop` differentiable step array | Loop-unroll differentiable sequence array (`dynamic_size`, `clear_after_read`) preserving VJP tape across variable-length RNN/Mamba/Diffusion/ODE loops |
| **`$ppl`** / **`$parampipeline`** | `PARAMPPL[stages:sched:mb]` | `torch.compile(fullgraph=True)` / `PipelineStage` (`GPipe`/`1F1B`/`ZeroBubble`) / `@tf.function(jit_compile=True)` / Keras Functional Graph | Differentiable neural architecture pipeline container for complex models (**LLMs, Transformers, MoE, Diffusion, Multimodal**) compilable from [`$std::flowchart`](../std/core/std-flowchart-library.md); forces all non-parametric captures `$static` so **no gradients are cut off** |

## 6A.1 Strict Parametric-Only Gradient, `$ppl` Static-Coercion & Updation Invariants
- **Compiler & Runtime Gradient Exclusivity (`ERR_NON_PARAMETRIC_GRAD_CONTAINER` / `E6001`)**: Gradients **CAN ONLY** be calculated for backpropagation and parameter/state updation when variables and state belong to the **9 Parametric Training Containers** above (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`/`$parampipeline`). Plain `$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`, and plain structs cannot accumulate leaf `.grad` or participate in `Optimizer.step()` / `GradientTape.watch()`. Any attempt raises **`ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`E6001`, `NonParametricContainerError`)**.
- **`$ppl` / `$parampipeline` Forced-Static Law (`ERR_PPL_NON_STATIC_CONTAINER` / `E6002`)**: When building or training complicated models (LLMs, Transformers, MoE routers/experts, residual multi-branch blocks, or pipeline-parallel stages) inside **`$ppl` / `$parampipeline`**, **every non-parametric container** (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) declared locally or captured via `$pass` is **automatically forced `$static`** (immutable compile-time hyperparameters/shapes/topology metadata). Dynamic mutation of non-parametric containers inside `$ppl` is rejected at compile time with **`ERR_PPL_NON_STATIC_CONTAINER` (`E6002`, `PplStaticViolationError`)**—guaranteeing zero graph breaks, zero tape detachments, and unbroken end-to-end VJP gradient propagation (`ERR_PPL_GRADIENT_PATH_CUT`, `E6003`, `GradientPathCutError` otherwise).
- **Hybrid ML (`$std::ml`) + DL (`$std::dl`) Non-Collision & Lane-Isolation Law (`ERR_PPL_ML_DL_LANE_COLLISION` / `E6004`, `ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `E6005`)**: When combining classical ML pipelines/estimators (`$std::ml::Pipeline`, `ColumnTransformer`, `FeatureUnion`, fitted GBDT/RF/SVM/GMM/PCA) with differentiable DL models (`$std::dl` `Module`, `SwiGLUFFN`, `MixtureOfExpertsLayer`) inside a **`$ppl`** container (such as a Hybrid MoE), the compiler partitions all components into disjoint typed lanes—**`dl::*`** (parametric `$param`/`$pbuf`/`$preg`), **`ml::*`** (pre-fitted, frozen `$static` host SIMD state excluded from `named_parameters()` & optimizer updates), and **`bridge::*`** (`StraightThrough`, `GumbelSoftmaxRouter`, `ParametricLift`, or `FeatureConditionerStopGrad` residual spine)—rejecting overlapping expert/step IDs or `$pdict` keys with **`ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`)** and rejecting unfitted/unfrozen mutable ML `.fit()` calls inside `$ppl` with **`ERR_PPL_UNFROZEN_ML_ESTIMATOR` (`E6005`)**.

| Pipeline Container | Primary Domain | Non-Parametric Captures (`$var`, `$list`, `$dict`, `$arr`, `$queue`) | Autograd / Backprop Support |
| :--- | :--- | :--- | :--- |
| **`$pl` / `$pipeline`** | General systems, ETL, networking, I/O (`std.flowchart`) | Mutable runtime state (`$own`, `$mut_ref`) | Non-differentiable systems execution |
| **`$ppl` / `$parampipeline`** | LLMs, Transformers, MoE, SSM, Diffusion, 1F1B DL (`std.dl` + `std.flowchart`) | **Forced `$static` (immutable config/topology)** | **Full end-to-end continuous VJP/backward across `$param`..`$parray`** |

```vetra
$param:  PARAM[float32:128, 64] proj_w <- init_xavier_uniform([128u, 64u]);
$pbuf:   PBUF[float32:64] ema_shadow { persistent <- true };
$preg:   PREG[float32:128, 64] proj_w_grad_slot;
$plist:  PLIST[$param] layer_weights;
$pdict:  PDICT[str, $param] named_heads;
$pslice: PSLICE[float32:int64] sparse_emb_update;
$parray: PARRAY[float32:32:64] rollout_states { clear_after_read <- true };

# In-place parametric lifecycle mutations follow vetra's $ vs @ rule:
@proj_w.chg(sub_scaled(proj_w_grad_slot, 0.001));
@ema_shadow.chg(lerp(proj_w, 0.999));

# Complex LLM / MoE Transformer wrapped in $ppl so all config containers are forced $static
$ppl: ($name <- "decoder_moe_ppl"; $deps <- [$std::dl, $std::flowchart]) {
    $static $dict[str, usize] moe_cfg <- { "experts": 16u, "top_k": 2u };
    $stage: "attn" <- $fn:"gqa_sdpa_stage"(&$preg[float16] x, &$pbuf[float16] rope_cos);
    $stage: "moe"  <- $fn:"topk_moe_dispatch"(&$preg[float16] h, moe_cfg); # Zero gradient cut-off!
}
```

---

# 7. CONTIGUOUS ARRAYS, TENSORS, PADDED ARRAYS & SIMD CONTAINERS

## 7.1 Fixed, Multi-Dimensional & Prefix-Scan Arrays (`$arr` / `Arr[dtype:dims...]`)
- Contiguous zero-indirection memory layout (row-major for matrices/tensors).
- Supports `bool`, integers, floats, custom micro-floats, `cmplx-*`, and `$struct` elements.
- Supports hardware SIMD prefix sum (`+++ arr`) and prefix difference (`--- arr`).

```vetra
Arr[int32:4] vec_a <- [10, 20, 30, 40];
Arr[int32:4] psum  <- +++ vec_a;     # [10, 30, 60, 100]
Arr[bool:8]  flags <- [true, false, true, false, true, true, false, false];
Arr[float32:4, 4] mat4x4;            # 2D matrix, zero-fill (same as [[0.0; 4]; 4])
Arr[uint8:3, 1080, 1920] frame_rgb;  # 3D image tensor, zero-fill
Arr[uint8:64] key_block <- [0u8; 64];   # repeat literal [value; N]: the canonical way to define an array at its declaration
```

- **Array literals (R3-3, normative)**: `[value; N]` is the canonical declaration-time initialiser (`N` a `$comptime` integer constant; `value` copied `N` times for `Copy` types, produced once per slot by a `$fn` / `$lambda` for non-`Copy` types; `N = 0` allowed; bounded by the target's maximum object size) and `[a, b, c]` is the element list. A bare declaration is the zero-fill repeat. Full rules: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Section 6.7. In a `$const` the same literals are evaluated at compile time (`$const: Arr[u8:256] ZERO_PAGE <- [0u8; 256];`).

## 7.2 Inline Stack-to-Heap `SmallVec[T, N]`
Stores up to `N` elements inline (`$arr[T, N]: inline_buffer`) on the stack with `0` heap allocations, transparently promoting to `$vmem.$tier2_dram` only if length exceeds `N`.

## 7.3 False-Sharing-Free `$padded_array[T, align: 64]` & `CachePaddedWorkerSlotArray[T]`
Forces 64-byte cache-line alignment (`@align(64)`) per element so concurrent hyperthreads/SMT siblings updating per-worker counters or `$nano_routine` slots never trigger MESI cache-line ping-ponging.

## 7.4 Explicit SIMD Vector & Boolean Predicate Mask Containers (`$std::simd`)
| Width / ISA | Vector Containers | Boolean Opmask Predicate Containers | Hardware Mapping |
| :--- | :--- | :--- | :--- |
| **128-bit** (`v128`) | `f32x4`, `i32x4`, `u8x16` | Predicate masks | SSE4.2 / ARM NEON (`q0–q31`) |
| **256-bit** (`v256`) | `f32x8`, `f64x4`, `i64x4` | Predicate masks | AVX2 (`ymm0–ymm15`) |
| **512-bit** (`v512`) | `f32x16`, `i64x8`, `f64x8`, `SimdWarpRoutineBatch` | `m32x16` (`u16` bitmask), `m64x8` (`u8` bitmask) | AVX-512 (`zmm0–zmm31`, `k0–k7`) / ARM SVE (`P0–P15`) |

## 7.5 Accelerator & Polyglot Tensor Containers (`Mat4x4`, `Tensor`, `$dlpack_ptr`)
Zero-copy GPU/AI tensor exchange across `$vmem.$tier1_vram` and foreign runtimes via `$to_dlpack` / `$dlpack_ptr`, `$py_tensor`, and `$torch_nn`.
All tensor containers interoperate natively with the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):
- **Matrix Multiplication**: `C <- A @ B` or `$matmul(A, B)` on matrices and trailing 2 dimensions of $N$-D tensors.
- **Elementwise Multiplication**: `H <- A @* B` or `A * B` or `$elemul(A, B)` with automatic dimension broadcasting.
- **Tensor Product**: `K <- A @@ B` or `$tprod(A, B)` or `$tensorproduct(A, B)` Kronecker rank expansion.
- **Dot Product & Contraction**: `d <- u *@ v` or `$dotprod(u, v)` or `$dotproduct(u, v)`.
- **Eigensolvers**: `$eigval(A)` eigenvalues and `$eigvec(A)` eigenvectors.
- **Virtual Zero-Memory Diagonal Conversion**: `$diagconv(v)` produces higher-dimensional diagonal views with zero physical memory allocation ($\Delta \text{Bytes} = 0$).
- **Einstein Summation**: `$einsum("bij,bjk->bik", A, B)` parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`) and executed through fused micro-kernels.

## 7.6 First-Class Mathematical Containers (`$vec`, `$mat`, `$tensor`, `$poly`)
The language core directly defines four algebraic containers detailed in [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md):
- **Vector Container (`$vec[T, N]` / `$vec[T]`)**: Rank-1 algebraic vector with 64-byte SIMD alignment; supports dot product `*@`, cross product `%*`, dyadic outer product `@@`, Hadamard `@*`, Euclidean/Frobenius norms, and prefix scans `+++`.
- **Matrix Container (`$mat[T, R, C]` / `$mat[T]`)**: Rank-2 algebraic matrix with strided layout; supports matrix multiplication `@`, Hadamard `@*`, Frobenius inner product `*@`, Kronecker `@@`, matrix power `**`, matrix exponential `$expm`, and eigensolvers `$eigval`/`$eigvec`.
- **Tensor Container (`$tensor[T, [Dims...]]` / `$tensor[T, Rank]`)**: Rank-$N$ tensor supporting zero-copy strided views, batch `@`, broadcasting `@*`, contraction `*@`, zero-memory diagonal view `$diagconv`, and Einstein summation `$einsum`.
- **Polynomial Container (`$poly[T, Deg]` / `$poly[T]`)**: Dual-basis algebraic polynomial container backed by coefficient vector `$vec[T, Deg+1]`; supports Cauchy convolution `*`, Euclidean `divmod` (`/`, `%`), GCD `/*`, LCM `*/`, formal calculus `$deriv`/`$integ`, root finding `$roots` via companion matrix `$companion`, and matrix functional calculus $P(A)$.

---

# 8. HIGH-LEVEL BUILT-IN & STANDARD COLLECTIONS (`$std::collections` / `$std::container`)

## 8.1 Built-In Language Collection Primitives

| Primitive | Memory Model & Internal Mechanism | Key Capabilities & Operators | Complexity (Lookup / Insert) |
| :--- | :--- | :--- | :--- |
| **`$list`** | Contiguous growable array in `$vmem` | `.push()`, `.pop()`, slicing `[a:b]`, iteration | $O(1)$ index / Amortized $O(1)$ append |
| **`$tuple`** | Fixed heterogeneous compile-time record | `.0`, `.1` positional fields, `(a, b, c) = tup` destructuring; immutable | $O(1)$ compile-time offset |
| **`$dict`** | Associative key-value registry | Literal `{ "k": v }`, `["k"]`, `.get_or_default(k, def)` | $O(1)$ average |
| **`$set`** | Unique hash set or dense `bool` bitset | Union (`\|`), Intersection (`&`), Difference (`-`), Symm Diff (`^`) | $O(1)$ average |
| **`$ll` / `$linked_list`** | Unrolled 64-byte chunked nodes in `$vmem` | `.push_front()`, `.push_back()`, `.split_at()` ($O(1)$ splice without cache-miss chase) | $O(N)$ search / $O(1)$ splice & ends |
| **`$queue`** | Atomic ring FIFO or priority queue (`$preempt`) | `.enqueue(val, priority <- p)`, `.dequeue()`, `.peek()` | $O(1)$ lock-free CAS |
| **`$tree`** | Hierarchical binary, decision, or B-Tree | `$root`, `$left`, `$right`, `$leaf` structural tree blocks | $O(\log N)$ balanced |
| **`$ht` / `$hash_table`** | Open-addressed Robin Hood + SIMD 1B tags | Configurable `$buckets`, custom `$hash_fn` (e.g., `"murmur3"`), zero pointers | $O(1)$ average |
| **`$counter`** | Hardware/virtual synchronization counter | `$init`, `$step`, `clock`, `trigger`, `.count` | $O(1)$ single cycle |

- **`$tree` / `$graph` storage**: both containers are stored in the binary `.vgr` format ([`../std/graphs/std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md)): struct nodes, struct or dtype edges, root first then breadth first, depth first or search-order levels; in memory they stay in explicit inode form.

## 8.2 Standard Library Container Classes (`$std::collections` / `$std::hash`)
- **`Vector[T]`** & **`SmallVec[T, N]`**: Dynamic heap vector vs. inline stack-first vector.
- **`Deque[T]`**: Circular ring double-ended queue (`push_front`, `push_back`, `pop_front`, `pop_back`, `peek_front`, `peek_back`).
- **`HashMap[K: Hashable + Equatable, V]`** & **`HashSet[T]`**: Google SwissTable architecture with `SwissTableControlByte` (`0x80` Empty, `0xFE` Deleted, `0x00..0x7F` H2) probed 16 slots at a time via AVX2/NEON up to `87.5%` load factor.
- **`BTreeMap[K: Comparable, V]`** & **`BTreeSet[T]`**: Cache-line-sized sorted nodes supporting `range_query(start, end)`, `min_entry()`, and `max_entry()`.
- **`BinaryHeap[T: Comparable]`**: 4-ary branch-free cache-aligned min/max priority queue (`$tier0_cache`).
- **`ConcurrentHashMap[K, V]`**, **`LockFreeQueue[T]`** (Michael-Scott atomic CAS), **`RingBuffer[T]`**, and **`MpmcRingBuffer[T]`** (`$std::sync::lockfree`).
- **`BloomFilter`** (`$std::hash`): Compact probabilistic bitset container (`$set`/bit-packed `bool` vector) for fast membership pre-filtering.

## 8.3 Collection Operation Matrix & Migration Table

Method names below are the Vetra surface; complexity is amortised unless marked worst-case. Errors are the symbolic `ERR_COL_*` ordinals of the std-collections registry (they are names, not registry numbers).

| Operation | `$list` / `Vector[T]` | `$dict` / `HashMap[K,V]` | `$set` / `HashSet[T]` | `Deque[T]` | `BTreeMap[K,V]` | `BinaryHeap[T]` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| construct | `$list[T]` literal `[a, b]`, `.with_capacity(n)` | literal `{ k: v }`, `.with_capacity(n)` | literal `{ a, b }` | `Deque[T].with_capacity(n)` (rounded to power of two) | `BTreeMap[K,V].new()` | `BinaryHeap[T].new()` / `.from(list)` (`O(n)` heapify) |
| insert / push | `.push(x)` `O(1)`; `.insert(i, x)` `O(n)`, `ERR_COL_101` | `d[k] <- v` / `.insert(k, v) -> Option[V]` `O(1)` | `.insert(x) -> bool` `O(1)` | `.push_back/.push_front` `O(1)` | `.insert(k, v)` `O(log n)` | `.push(x)` `O(log n)` |
| lookup | `l[i]` `O(1)` (OOB trap), `.get(i) -> Option[&T]` | `d[k]` (missing key traps), `.get(k) -> Option[&V]`, `.get_or_default(k, def)` `O(1)` | `.contains(x)` `O(1)` | `.peek_front/.peek_back` `O(1)` | `.get(k)`, `.range_query(lo, hi)` `O(log n + m)`, `.min_entry()/.max_entry()` | `.peek()` `O(1)` |
| remove | `.pop() -> Option[T]` `O(1)`; `.remove(i)` `O(n)`; `.swap_remove(i)` `O(1)` | `.remove(k) -> Option[V]` `O(1)` | `.remove(x) -> bool` | `.pop_front/.pop_back -> Option[T]` | `.remove(k)` `O(log n)` | `.pop() -> Option[T]` `O(log n)` |
| iterate | in order, `O(n)` | unspecified but deterministic order per table seed | same | front to back | sorted by key | pop repeatedly (`O(log n)` each) |
| size / capacity | `.len()`, `.capacity()` `O(1)` | same | same | same | `.len()` | `.len()` |
| set algebra | n/a | n/a | `\|`, `&`, `-`, `^` `O(min(n,m))`-`O(n+m)` | n/a | n/a | n/a |
| slice / view | `l[a..b]` `O(1)` borrow | n/a | n/a | `.as_slices()` | `.range(..)` | n/a |
| sort / search | `.sort()` stable `O(n log n)`, `.binary_search(x)` `O(log n)` | n/a | n/a | n/a | inherent | inherent |
| clear | `.clear()` `O(n)` for non-trivially-droppable `T`, `O(1)` otherwise | same | same | same | same | same |
| mutate under iteration | `ERR_COL_107` | `ERR_COL_107` | `ERR_COL_107` | `ERR_COL_107` | `ERR_COL_107` | n/a |

Hash tables seed with a per-table random key (SipHash-1-3 or FoldHash, `ERR_COL_105` if the CSPRNG seed fails) to resist hash-flooding; `HashMap` iteration order may differ between runs (a fixed table seed can be requested for reproducible tests, see [`std-hash-library.md`](../std/core/std-hash-library.md)), and **no program may depend on it**. Floating-point keys need a total-order key because `nan != nan`; hash and equality must agree (`a == b` implies equal hashes).

**Worked example (word frequency with a bounded top-k).**

```vetra
at $env:$path::$default <- "std.collections" get { "HashMap", "BinaryHeap" }

$fn:"top_k_words"(&$list[str] words, usize k) -> $list[(str, u64)] {
    $var: HashMap[str, u64] freq <- HashMap[str, u64].with_capacity(words.len());
    for (w in words) {
        $var: u64 c <- freq.get_or_default(w, 0u64);
        freq.insert(w, c + 1);
    }
    # min-heap of size k keyed by count: keep the k largest
    $var: BinaryHeap[(u64, str)] heap <- BinaryHeap[(u64, str)].new_min();
    for ((word, count) in freq) {
        heap.push((count, word));
        if (heap.len() > k) { heap.pop(); }
    }
    $var: $list[(str, u64)] out <- $list[(str, u64)].with_capacity(heap.len());
    while (heap.len() > 0) { $var: (u64, str) e <- heap.pop().unwrap(); out.push((e.1, e.0)); }
    out.reverse();
    $ret out;
}

$test: "top_k_words_orders_by_count" {
    $var: $list[str] words <- ["a", "b", "a", "c", "a", "b", "d"];
    $var: $list[(str, u64)] top <- top_k_words(words, 2);
    assert_eq(top[0], ("a", 3u64));
    assert_eq(top[1], ("b", 2u64));
}
```

| Intent | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| growable array | `realloc` array | `std::vector<T>` | `ArrayList<T>` | `list` | `Vec<T>` | `$list[T]` / `Vector[T]` |
| inline-small vector | n/a | `boost::small_vector` | n/a | n/a | `smallvec::SmallVec` | `SmallVec[T, N]` |
| deque | n/a | `std::deque` | `ArrayDeque` | `collections.deque` | `VecDeque` | `Deque[T]` |
| hash map | n/a (`uthash`) | `std::unordered_map` | `HashMap` | `dict` | `HashMap` | `$dict` / `HashMap[K,V]` |
| insertion-ordered map | n/a | n/a (`tsl::ordered_map`) | `LinkedHashMap` | `dict` (3.7+) / `OrderedDict` | `indexmap::IndexMap` | `OrderedDict[K,V]` ([`std-data-structures-library.md`](../std/core/std-data-structures-library.md)) |
| sorted map / set | n/a | `std::map` / `std::set` | `TreeMap` / `TreeSet` | `sortedcontainers` | `BTreeMap` / `BTreeSet` | `BTreeMap` / `BTreeSet` |
| priority queue | n/a | `std::priority_queue` | `PriorityQueue` | `heapq` | `BinaryHeap` | `BinaryHeap[T]` |
| bitset | bit ops | `std::bitset` / `vector<bool>` | `BitSet` | `int` bit ops | `bitvec`, `fixedbitset` | `$set` dense / `BitSet[N]` |
| counter / multiset | n/a | `std::multiset`, `unordered_multiset` | `Collectors.counting` | `collections.Counter` | `HashMap<T, usize>` | `Counter[K]` (std-collections) |
| default-valued map | n/a | `operator[]` inserts | `computeIfAbsent` | `defaultdict` | `.entry().or_default()` | `defaultdict[K,V]` / `.get_or_default(k, def)` |
| immutable collections | `const` arrays | `const` / `std::array` | `List.of`, `Map.of` | `tuple`, `frozenset`, `MappingProxyType` | `Box<[T]>`, `Arc<[T]>` | `$const:` containers (Section 1.4) |
| concurrent map | n/a | `tbb::concurrent_hash_map` | `ConcurrentHashMap` | `dict` + lock | `dashmap` | `ConcurrentHashMap[K,V]` |
| lock-free queue | n/a | `boost::lockfree::queue` | `ConcurrentLinkedQueue` | `queue.SimpleQueue` | `crossbeam::queue::SegQueue` | `LockFreeQueue[T]` |
| ChainMap / layered maps | n/a | n/a | n/a | `collections.ChainMap` | n/a | `ChainMap[K,V]` (std-collections) |
| weak-key maps | n/a | n/a | `WeakHashMap` | `weakref.WeakKeyDictionary` | n/a | not provided (no GC; use `Weak[T]` values) |
| identity maps | n/a | pointer-keyed map | `IdentityHashMap` | `id()`-keyed dict | pointer-keyed map | key on `$ptr` value |

---

# 9. CONCURRENCY, ROUTINE FRAMES, WORK-STEALING, CHANNELS & PIPELINE CONTAINERS

Designed for H-T-W-R multi-scale scheduling (`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) and microprocessor pipelines (`none`, `serial`, `parallel`):

1. **Routine Execution Context Containers**:
   - **`$routine_frame`**: `2 KB–8 KB` split stack frame in `$tier2_dram` saving GPR/FPU callee registers and panic landing pads.
   - **`$micro_frame`**: `128 B–512 B` fixed `$struct` continuation in `$tier0_cache`/`$tier1_vram` using 16-bit `$tny-ptr` and allocated in `~5 ns` from **`MicroFrameSlabArena`** (64 KB aligned slabs).
   - **`$nano_reg_ctx`**: `64 B` pure register/1-cache-line descriptor (`0 B` heap).
   - **`$worker_pool` / `HyperthreadWorkerPool`**: Elastic M:N:K runtime container configuring `$hyperthreads`, `$os_threads`, `$routine_cap`, and `$nano_ring_depth`.
2. **Channel & Multiplexer Containers (`$chan[T]`, `$std::sync`, `$std::routines`)**:
   - **`$chan[T, cap: 0]` / `UnbufferedChannel[T]` / `UnbufferedRendezvousChan[T]`**: Direct atomic waiter rendezvous without intermediate buffer (parks `$routine`, never OS `$thread`).
   - **`$chan[T, cap: N]` / `BoundedChannel[T]` / `BoundedMpmcChanRing[T]` / `$chan_ring[T]` / `LockFreeChannelRing[T]`**: Sequence-stamped Vyukov wait-free MPMC ring in `$vmem` with separate 64B cache-line padded `head`/`tail` cursors and `$tc` watermark backpressure.
   - **`PriorityChannel[T]` / `PriorityTieredChan[T]`**: 3-lane `$p0`/`$p1`/`$p2` MPMC rings letting `$nano_routine` bypass bulk tasks.
   - **`SelectMultiplexer`** & **`RoutineWaitGroup`**: Fair randomized poll multiplexer for `$select` and non-blocking cache-padded atomic barrier.
3. **Chase-Lev Work-Stealing Deque (`$deque[work_steal]` / `ChaseLevWorkStealingDeque[T]`)**:
   - **Owner End (Bottom)**: Wait-free LIFO `push_bottom()` / `pop_bottom()` preserving L1/L2 locality.
   - **Thief End (Top)**: Lock-free FIFO `steal_top()` and atomic work-steal operator **`<&>`** (`victim_dq <&> thief_dq`).
4. **Microprocessor Pipeline Latches & Reorder Buffers (`$latch`, `$rob`, `BulkTaskScatterBuffer`)**:
   - **`$latch[STAGE_A_STAGE_B]` / `StageLatchBuffer[S]`**: Clocked/triggered double-buffered inter-stage register container (`IF_ID`, `ID_EX`, `EX_MEM`, `MEM_WB`) holding `$pc`, `$instr_word`, `$pred_taken: bool`, `$valid: bool`, `$bubble_injected: bool`.
   - **`$rob[T, capacity: N]` / `SuperscalarReorderBuffer[T]`**: Circular OOO Reorder Buffer in `$tier0_cache` allocating sequential `rob_idx` at dispatch, allowing OOO completion (`$forward` / `>>|`), committing strictly in-order at `$commit_width`, and instantaneously squashing speculative faults via `$flush_on_mispredict: true`.
   - **`BulkTaskScatterBuffer[T]`**: DMA/NUMA-aligned scatter-gather ring feeding `SIME`/`MIME` `$par_for` loops with zero copy.

```vetra
# Work-stealing deque + channel + reorder buffer instantiation
$own $deque[work_steal, RoutineHandle, cap: 2048] worker_dq;
$var: $chan[Packet, cap: 4096] ingress_ch;
$rob[ExecResult, capacity: 128]: "ooo_commit_rob" {
    $head_idx: atomic[uint32];
    $tail_idx: atomic[uint32];
    $commit_width: 8;
    $flush_on_mispredict: true;
}
```

## 9.1 Blocking-Looking Concurrency APIs: Execution Class, Ordering & Failure Semantics

In Hyper-Async Vetra no container operation blocks an OS thread. Operations that *look* blocking in C/C++/Java/Python/Rust park the calling `$routine` and complete through the scheduler; their execution class is **ASYNC** (they return `$handle[T]`, usually consumed with `await`). Only their non-blocking `try_*` forms are plain inline calls.

| API | Looks like (upstream) | Execution class | Completion | Ordering / progress guarantee | Failure |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `ch.send(x)` | Go `ch <- x`, Rust `Sender::send`, Java `BlockingQueue.put` | ASYNC | slot becomes free (`$intr_cycle` wake) | per-producer FIFO; MPMC ring is sequence-stamped (Vyukov), lock-free | `ChannelError::Closed` / `Poisoned` |
| `ch.try_send(x)` | `try_send`, `offer` | inline | immediate | wait-free on a free slot | `Full` -> `Err`, never parks |
| `ch.recv()` | Go `<-ch`, `Receiver::recv`, `take()` | ASYNC | item available or channel closed | FIFO within a producer | `Closed` after drain, `Disconnected` when every sender dropped |
| `ch.try_recv()` | `try_recv`, `poll` | inline | immediate | wait-free | `Empty` |
| unbuffered `ch.send` | Go unbuffered, `SynchronousQueue` | ASYNC | rendezvous with a receiver | direct hand-off: sender resumes after the receiver took the value | as above |
| `$select { ... }` / `SelectMultiplexer` | Go `select`, `crossbeam::select!` | ASYNC | first ready arm (randomised start index for fairness) | no starvation: each ready arm is chosen with probability `1/k` over repeated polls | arm-specific |
| `wg.wait()` (`RoutineWaitGroup`) | Go `WaitGroup.Wait`, Java `CountDownLatch.await` | ASYNC | counter reaches 0 | cache-padded atomic counter, release/acquire | counter underflow is a `$panic` |
| `dq.push_bottom/pop_bottom` | Chase-Lev owner ops | inline | immediate | wait-free, owner only | `ERR_COL_102` (capacity), grow by doubling (owner) |
| `dq.steal_top()` / `<&>` | Chase-Lev steal | inline | immediate (`Option[T]`; `None` on race or empty) | lock-free: a failed CAS means another thief won | none |
| `queue.dequeue()` on empty | `BlockingQueue.take()`, `Queue.get()` | ASYNC | element arrives | FIFO per priority lane; priority lanes `$p0` > `$p1` > `$p2` | `Closed` |
| `mutex.lock()` (`$std::sync`) | `pthread_mutex_lock`, `synchronized`, `Mutex::lock` | ASYNC (parks the routine) | lock acquired | fair queue (ticket) by default, `try_lock` inline | poison on panic (`Poisoned`) |
| `atomic.compare_exchange` | `std::atomic`, `AtomicU64` | inline (hardware CAS) | immediate | per `MemoryOrder` | returns `Result[T, T]` |
| `$latch`/`$rob` push | pipeline registers | inline (clocked) | next `clock` edge | in-order commit at `$commit_width` | flush on mispredict |
| `Pinned[T]` creation | `Pin::new` | inline | immediate | address stable until drop | none |

**Memory ordering.** `send` is a *release* operation on the slot's sequence stamp and `recv` an *acquire*: everything the sender wrote before `send` is visible to the receiver after `recv`. `Relaxed` is available only through the explicit `$atomic` API. `SeqCst` is the default for `$atomic[T]` operations without an explicit order.

**Backpressure.** Bounded channels expose `$tc` watermark hysteresis: when occupancy exceeds `$high_watermark_pct` (default `85`) senders on the `$p2` lane park until occupancy falls below `$low_watermark_pct` (default `30`); `$p0` (critical nano) bypasses the stall. This prevents thrashing at the full boundary.

**Worked example (pipeline with bounded channels, shutdown and drain).**

```vetra
at $env:$path::$default <- "std.routines" get { "BoundedChannel" }

$async $fn:"producer"($chan[u64, cap: 64] out, u64 n) -> $void {
    for (i in 0..n) {
        await out.send(i);                       # parks the routine when the ring is full
    }
    out.close();                                 # receivers drain remaining items, then see Closed
}

$async $fn:"consumer"($chan[u64, cap: 64] in_ch) -> u64 {
    $var: u64 sum <- 0;
    while (true) {
        $var: Result[u64, ChannelError] r <- await in_ch.recv();
        $match (r) {
            Ok(v) => { sum += v; },
            Err(ChannelError::Closed) => { $ret sum; },
            Err(e) => { $panic(e); }
        }
    }
}

$test: "bounded_channel_delivers_everything_in_order" {
    $var: $chan[u64, cap: 64] ch <- $chan[u64, cap: 64]::new();
    $var: $handle[u64] total <- $spawn consumer(ch);
    await producer(ch, 10_000);
    assert_eq(await total, 49_995_000u64);       # n(n-1)/2 for n = 10_000
}
```

The sum is `10000 * 9999 / 2 = 49,995,000`; with `cap: 64` the producer parks about `10000 / 64` times if the consumer is slower, but no value is lost or reordered.

---

# 10. MEMORY ALLOCATORS, VIRTUAL PAGES, SMART POINTERS & OWNERSHIP CONTAINERS

## 10.1 Unified Virtual Memory & Page Containers (`$vmem`, `page`, `vpage`, `$tny-ptr`)
- **`$vmem`**: Declarative 256-bit universal virtual memory controller (`compact_64` default, `medium_128`, `extended_256`) spanning `$tier0_cache`..`$tier5_storage` with automatic runtime `page_migrate`.
- **`page` & `vpage`**: Physical MMU frame containers (`$base`, `$size`, `$flags`) and two-stage virtual mappings (`$virtual_addr`, `$physical_frame`, `$page_size`: `"4 KB"` / `"2 MB"` / `"1 GB"`, `$permission`).
- **`$tny-ptr` (`tny-ptr`)**: 8-bit or 16-bit base-relative offset pointer eliminating 64-bit pointer bloat in microcontrollers, GPU shared memory, and `$micro_frame` continuations.
- **Direct Allocation / Reclamation Primitives**: `alloc`, `dealloc`, `malloc`, `calloc`, `valloc`, `vdealloc`, `vmalloc`, `vcalloc`, `$gc`, `$dfrag`, `<-=>` / `<=->` / `<==>` (pointer links), and `<&->` / `<-&>` (address-reference bindings).

## 10.2 Deterministic Custom Allocators (`$std::mem::alloc`)
| Allocator Class | Allocation Strategy | Deallocation Strategy | Complexity | Best Use Case |
| :--- | :--- | :--- | :---: | :--- |
| **`ArenaAllocator`** | Monotonic bumping cursor | Bulk $O(1)$ `.reset()` | $O(1)$ | Request/frame scratch allocations |
| **`SlabAllocator[T]`** | Typed fixed-size slot slabs + free-list | $O(1)$ return to free-list | $O(1)$ | Millions of homogeneous `$struct`s |
| **`BuddyAllocator`** | Power-of-2 recursive block splitting | Automatic adjacent twin coalescing | $O(\log N)$ | Variable-size DMA/OS blocks |
| **`PoolAllocator`** | Pre-warmed partitioned chunk pools | $O(1)$ thread-local free-list return | $O(1)$ | Real-time `zero_allocation` pools |
| **`StackAllocator`** | LIFO frame watermark markers | Unwind back to saved offset marker | $O(1)$ | Nested scope buffers |

## 10.3 Smart Pointers, Atomics & Borrow-Checked Wrappers (`$std::mem::smart`, `$borrow_checker`)
- **`Unique[T]`**: Exclusive single-owner heap container with deterministic RAII `$drop` (`into_raw`, `from_raw`, `get`, `get_mut`).
- **`Shared[T]` & `Weak[T]`**: Atomic reference-counted shared container (`clone`, `strong_count`, `downgrade() -> Weak[T]`, `upgrade() -> Option[Shared[T]]`).
- **`Pinned[T]`**: Immovable pinned memory container guaranteeing stable physical/virtual address for async state machines and DMA.
- **`$atomic[T]` / `AtomicU64` / `AtomicBool`**: Hardware cache-coherent (`MESI`/`MOESI`) lock-free scalar/boolean containers.
- **Borrow-Checker Ownership Containers**: **`$own`** (linear single owner), **`$ref(&'a T)`** (shared immutable borrow, arbitrary readers), **`$mut_ref(&'a mut T)`** (exclusive mutable borrow — Aliasing XOR Mutability), and **`$move(...)`** (compile-time ownership transfer invalidating source).

## 10.4 Allocator & Smart-Pointer Semantics: API, Alignment, Failure & Tier Rules

**Allocator contract (`$std::mem::alloc`).** Every allocator implements one interface; allocation requests carry `(size, align)` with `align` a power of two (`<= 4096`, default `$alignof(T)`):

| Operation | Signature | Time | Exec class | Failure |
| :--- | :--- | :---: | :---: | :--- |
| `alloc` | `(usize size, usize align) -> Result[*u8, ERR_COL_104]` | `O(1)` (arena/slab/pool/stack), `O(log N)` (buddy) | inline; refilling a chunk from `$vmem` is ASYNC | out of memory / limit -> `ERR_COL_104` |
| `alloc_zeroed` | same | + `O(size)` (skipped for fresh zero pages) | inline | as above |
| `dealloc` | `(*u8 p, usize size, usize align)` | `O(1)` / `O(log N)` coalesce | inline | double free / foreign pointer is a `$panic` in `$dev`, UB-free trap in `$release` (`$ubsan`) |
| `realloc` | `(*u8 p, usize old, usize new, usize align) -> Result[*u8, ERR_COL_104]` | `O(old)` copy worst case; in place when the block can grow | inline | as above |
| `reset` (arena) / `release_to(marker)` (stack) | `() -> $void` / `(Marker)` | `O(1)` | inline | invalid marker -> `$panic` |
| `usage` | `() -> AllocStats { used, peak, chunks }` | `O(1)` | inline | none |

| Allocator | Internal fragmentation | External fragmentation | Thread model | Worked sizing |
| :--- | :--- | :--- | :--- | :--- |
| `ArenaAllocator` | none (alignment padding only) | none (no individual free) | single owner; per-thread arenas for parallel use | chunk 64 KiB default, doubling to 4 MiB cap |
| `SlabAllocator[T]` | `slot - $sizeof(T)` rounded to alignment | none within a slab | per-thread magazine of 64 slots, global depot with one CAS per magazine exchange | 64 KiB slab holds `65536 / 96 = 682` slots of a 96-byte `T` |
| `BuddyAllocator` | up to 50% (power-of-two rounding), average ~25% | bounded by coalescing | one lock-free free-list per order | min block 4 KiB, max block 1 GiB -> 19 orders |
| `PoolAllocator` | `chunk - request` | none | thread-local free list + remote-free queue | pre-warmed at start; `$zero_allocation` profiles forbid growth |
| `StackAllocator` | alignment padding | none (LIFO) | single owner | marker = `u32` offset |

**Smart pointers.**

| Type | Size | Clone | Drop | Thread-safety | Notes |
| :--- | :-: | :--- | :--- | :--- | :--- |
| `Unique[T]` | 1 pointer (+ allocator handle if non-default) | not cloneable (`.clone_deep()` for `T: Clone`) | runs `$drop` then frees | `Send` if `T: Send` | `into_raw`/`from_raw` transfer ownership explicitly |
| `Shared[T]` | 1 pointer to `{ strong: AtomicU64, weak: AtomicU64, value: T }` | `O(1)` atomic increment | decrement; last strong drops the value, last weak frees the block | `Send + Sync` if `T: Send + Sync` (atomic RC) | count overflow at `u64::MAX / 2` -> `ERR_MEM_007` (checked before increment) |
| `Weak[T]` | 1 pointer | `O(1)` | decrement weak | as `Shared` | `upgrade() -> Option[Shared[T]]` is a CAS loop that fails once `strong == 0` |
| `Pinned[T]` | as the wrapped pointer | n/a | normal | as wrapped | value never moves; required for self-referential async state and DMA targets |
| `$tny-ptr` | 1 or 2 bytes | copy | none | n/a | base-relative; offset out of range -> `ERR_PROC_TINY_PTR_OUT_OF_RANGE` (`E9701`) |

Reference cycles of `Shared[T]` leak (as in Rust `Rc`/`Arc` and C++ `shared_ptr`); break them with `Weak[T]`. There is no tracing garbage collector; `$gc` is the explicit compaction/reclamation request for allocator pools and `$dfrag` the defragmentation request for slabs (both ASYNC background work).

**Tier rules.** The allocator chosen at the declaration site decides the tier: the default allocator uses `$tier2_dram`; `PageLockedBuffer` pins `$tier2_dram`; GPU allocators (arena per stream) use `$tier1_vram`; `$tier5_storage` allocations are mapped files accessed through `O_DIRECT` ASYNC I/O. A pointer carries its tier in the high bits of the 256-bit address (compact_64 mode stores the tier in the page-table entry instead), so `dealloc` always returns memory to the right backend. Secret data uses `$tier1_secure_sram` semantics (alias of the secure region of `$tier1_vram`): `mlock`ed, zeroised on drop in constant time (the one SYNC-GATE of this section).

**Worked example (arena for a request, slab for long-lived nodes).**

```vetra
at $env:$path::$default <- "std.mem.alloc" get { "ArenaAllocator", "SlabAllocator" }

$struct: Node { u64 key; u64 value; $ptr next; }                     # 24 bytes, align 8

$fn:"build_index"(&$list[(u64, u64)] pairs) -> Result[Shared[SlabAllocator[Node]], ERR_COL_104] {
    $var: SlabAllocator[Node] slab <- SlabAllocator[Node].with_slab_bytes(65536)?;
    $var: ArenaAllocator scratch <- ArenaAllocator.new(4096)?;
    for ((k, v) in pairs) {
        $var: *u8 tmp <- scratch.alloc(64, 8)?;                      # temporary formatting buffer, freed in bulk below
        $var: *Node n <- slab.alloc_one()?;
        $set n <- Node { key: k, value: v, next: $null };
    }
    scratch.reset();                                                 # O(1): every tmp released at once
    $ret Ok(Shared[SlabAllocator[Node]].new(slab));
}

$test: "slab_reuses_freed_slots" {
    $var: SlabAllocator[Node] s <- SlabAllocator[Node].with_slab_bytes(4096).unwrap();
    $var: *Node a <- s.alloc_one().unwrap();
    s.free_one(a);
    $var: *Node b <- s.alloc_one().unwrap();
    assert_eq(a, b);                                                 # LIFO free list: the freed slot is reused first
    assert_eq(s.usage().used, 24);
}
```

> **PENDING CONVENTION (R2-A2-18)**: `alloc_one`/`free_one`, `with_slab_bytes`, `AllocStats`, `$set p <- v` (initialise through a raw pointer), `$null` are proposed spellings for the typed-slab API and pointer initialisation; the std-mem and std-memory-resources documents own the final names.

| Intent | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| general allocation | `malloc`/`free` | `new`/`delete`, `std::allocator` | GC heap | GC heap | `Box`, `alloc::alloc` | `Unique[T]`, `alloc`/`dealloc` |
| arena | custom bump | `std::pmr::monotonic_buffer_resource` | n/a | n/a | `bumpalo` | `ArenaAllocator` |
| object pool | custom | `std::pmr::unsynchronized_pool_resource` | object pools | n/a | `typed-arena`, `slab` | `SlabAllocator[T]`, `PoolAllocator` |
| shared ownership | n/a | `std::shared_ptr` | references (GC) | refs (GC) | `Rc`/`Arc` | `Shared[T]` |
| weak reference | n/a | `std::weak_ptr` | `WeakReference` | `weakref.ref` | `rc::Weak` | `Weak[T]` |
| pinning | n/a | n/a (stable addresses by convention) | n/a | n/a | `Pin` | `Pinned[T]` |
| aligned allocation | `aligned_alloc` | `std::aligned_alloc`, `alignas` | n/a | n/a | `Layout::from_size_align` | `alloc(size, align)` / `@align(N)` |
| huge pages | `mmap(MAP_HUGETLB)` | same | `-XX:+UseLargePages` | n/a | `memmap2` | `PageLockedBuffer` 2 MiB |
| GC | Boehm | n/a | JVM collectors | CPython refcount + cyclic GC | n/a | none (explicit `$gc`/`$dfrag` pool maintenance) |

---

# 11. COMPOSITE STRUCTS, CLASSES, ALGEBRAIC WRAPPERS, RESOURCE & OS CONTAINERS

## 11.1 Composite Code & Behavioral Containers
- **`$struct`**: Aligned memory record, hardware register layout, resource descriptor, OR individual state-machine state (`$struct: $state_*`). Supports direct field access, bracket lookup `s["k"]`, metadata reflection (`s.$keys`, `s.$dtypes`), tuple/dict unpacking (`(*vals) = s;`, `{*kvs} = s;`), and inline `.add`/`.chg`/`.rm`.
- **`$cls` / `$obj`**: Object-oriented container composed of structs + methods (`$attr`, `$mtd`/`$method`, `$init`, `$cslf`, `$super`, `$pcls`, `$chcls`, `$idep`, `$iht`), plus `$build` meta-builders and `$assign` initializers.
- **`$pl` / `$pipeline` (Pipeline Container)**: Holds serial (`|>`) or parallel superscalar (`||>`) computation stages, `$latch` boundaries, and `$rob` commit queues. For complicated, branching, cyclic, fault-tolerant, and runtime-switchable topologies—or entire executable programs written graphically—`$pl` / `$pipeline` declares **`$std::flowchart`** (`$deps <- [$std::flowchart]`) as its foundational dependency, compiling `$flowchart` graphs (with inbuilt `$if`/`$for`/`$while`/`$switch`/`$jump`/`$try` and passed-in containers, classes, functions, routines, and `$stmac` state machines) directly into runnable `$pl` / `$pipeline` containers.
- **`$ppl` / `$parampipeline` (Parametric Differentiable Pipeline Container — `$std::dl`)**: Differentiable counterpart to `$pl` built for LLMs, Transformers, Mixture-of-Experts (`MoE`), Mamba/SSM, Diffusion DiTs, and GPipe/1F1B pipeline-parallel training (`$deps <- [$std::dl, $std::flowchart]`). Unlike `$pl`, **`$ppl` forces every non-parametric container inside or passed into it to `$static`** (`ERR_PPL_NON_STATIC_CONTAINER`, `E6002`), ensuring zero graph breaks or gradient cut-offs across forward and reverse-mode VJP passes.
- **`$flowchart` (Executable Flowchart Container — `$std::flowchart`)**: Self-contained executable graph program supporting both 100% isolated Mermaid v11 syntax (`$mermaid`) and collision-free native operators (`->>`, `-?[guard]->>`, `-!>`, `<<-`, `++>>`, `>>++`) that compiles and materializes into either a runnable `$pl` / `$pipeline` container OR a differentiable **`$ppl` / `$parampipeline`** container (`FlowchartMode::ParamPipeline`).
- **`$stmac` / `$statemachine` (State Machine Container)**: Executes any of the **11 computational models** (`finite-state-machines`, `finite-state-automaton`, `mealy-machine`, `moore-machine`, `markov-chain`, `regular-expressions`, plus the 5 continuous/chaotic models) where **every state MUST be an individual `$struct`**.
- **`$dec` (Decorator Container — `$std::decorators`)**: Flat custom decorator containers (`DecoratorSpec`, `ContainerWrapperSpec`, `ContainerBehaviorWrapper`, `dec_from_container`) wrapping functions, classes, structs, state machines, pipelines, routines, or data containers via `$@`.

## 11.2 Algebraic Sum-Type Wrapper Containers (`error-handling-and-diagnostics.md`)
- **`Result[T, E]`**: Safe container holding `Ok(T)` or `Err(E)` with `?` / `$try` monadic propagation.
  - **Canonical spelling**: bracket form only: `Result[T, E]` and `Option[T]`. The angle-bracket forms `Result<T, E>` / `Option<T>` are Rust syntax and are **not valid Vetra** (they appear only in comparison tables).
  - **Arity**: `Result` always takes **two** type arguments; the error type `E` is mandatory (`Result[void, IoError]`, `Result[u32, string]`). A single-argument `Result[T]` is invalid (type error); there is no implicit "default error type". Use `Result[T, string]` for message-only errors or `Result[T, AnyError]` for an erased error. `Option[T]` takes exactly one argument.
- **`Option[T]`**: Non-null absence container holding `Some(T)` or `None`.
- **`Promise[T]`**: Asynchronous completion handle container (`await` / `$async` / `$recover`).

## 11.3 Hardware Architectural Resource Containers vs. OS Virtualization Containers
| Container Class | Domain | Keywords / Structs | Scope Restriction |
| :--- | :--- | :--- | :--- |
| **Hardware Resource Descriptors** | Compute, Memory & Storage binding | **`$pu`**, **`$mem`**, **`$store`** | **Strictly allowed only** inside top-level `$namespace` headers or `$type: $env:$resource` structs |
| **OS Isolation / Linux Containers** | Kernel process & VFS sandboxing (`$lib::virt::container`, `$installed`) | **`ContainerConfig`**, **`NamespaceMask`**, **`UidMapping`**, **`MountEntry`**, cgroups, enclaves, seccomp | Separate ecosystem virtualization containers (not in-memory language collections) |

## 11.4 `Option` / `Result` Operation Matrix, Layout & Migration

| Operation | `Option[T]` | `Result[T, E]` | Cost | Upstream |
| :--- | :--- | :--- | :---: | :--- |
| test | `.is_some()`, `.is_none()` | `.is_ok()`, `.is_err()` | `O(1)` | Rust identical; C++ `has_value()`; Java `isPresent()` |
| extract (checked) | `.unwrap()` (`$panic` on `None`), `.expect(msg)` | `.unwrap()`, `.expect(msg)`, `.unwrap_err()` | `O(1)` | Rust identical |
| extract (default) | `.unwrap_or(d)`, `.unwrap_or_else(f)` | `.unwrap_or(d)`, `.unwrap_or_else(f)` | `O(1)` | Rust; Java `orElse`/`orElseGet`; C++ `value_or` |
| transform | `.map(f)`, `.and_then(f)`, `.filter(p)`, `.zip(o)` | `.map(f)`, `.map_err(f)`, `.and_then(f)`, `.or_else(f)` | `O(1)` + `f` | Rust; Java `map`/`flatMap`; C++23 `and_then`/`transform` |
| convert | `.ok_or(e) -> Result[T, E]` | `.ok() -> Option[T]`, `.err() -> Option[E]` | `O(1)` | Rust identical |
| propagate | `?` inside a fn returning `Option[_]` | `?` / `$try` inside a fn returning `Result[_, E2]` where `E` converts to `E2` | `O(1)` branch | Rust `?`; C++ `TRY` macros; Python exceptions |
| in-place | `.take()`, `.replace(v)`, `.insert(v)` | n/a | `O(1)` | Rust `Option::take` |

Execution class: all of these are inline pure operations. `Result`/`Option` are **never** thrown across `await` boundaries implicitly: an `ASYNC` call returns `$handle[Result[T, E]]`, and `await` yields the `Result` unchanged (propagate with `?` after `await`).

**Layout and niches.** `Option[&T]`, `Option[Unique[T]]`, `Option[Shared[T]]`, `Option[Pinned[T]]` and `Option[$tny-ptr]` use the null/zero niche and have the size of the wrapped pointer (no tag). `Option[bool]` is 1 byte (values `0`, `1`, `2` = `None`). `Option[u32]` is 8 bytes (tag + payload, 4-byte aligned); `Result[T, E]` is `max($sizeof(T), $sizeof(E))` plus a tag, aligned to the larger alignment, except when one side is a zero-sized type (`Result[void, E]`) or a niche exists (`Result[&T, ErrEnum]` with an enum whose discriminants leave a free value). `@repr(C)` disables niche packing. Error enums are stored as their `uint16`/`uint32` discriminant (zero allocation).

> **PENDING CONVENTION (R2-A2-19)**: the relation between `Promise[T]` (the `await`/`$async`/`$recover` completion container of Section 11.2) and the execution-model type `$handle[T]` is not defined in the conventions: they may be one type with two names or distinct producer/consumer halves. This document treats `Promise[T]` as the completion container and `$handle[T]` as what an `ASYNC` API returns; proposed resolution: `Promise[T]` is the producer half, `$handle[T]` the consumer half of one rendezvous cell.

| Intent | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| optional value | nullable pointer, sentinel | `std::optional<T>` | `Optional<T>` | `T \| None` | `Option<T>` | `Option[T]` |
| fallible value | `errno` / out-param / return code | `std::expected<T,E>`, exceptions | checked exceptions | exceptions | `Result<T, E>` | `Result[T, E]` |
| either / sum type | tagged `union` | `std::variant` | sealed interface + `record` | `Union`, dataclasses | `enum` | `$enum` with payload variants |
| future / promise | n/a | `std::future`/`std::promise` | `CompletableFuture<T>` | `asyncio.Future` | `Future` / `oneshot` | `$handle[T]` / `Promise[T]` |

---

# 12. CONTAINER MUTATION (`$` vs `@`), `$@` DECORATION & `$export` MECHANICS

## 12.1 Creation (`$`) vs. In-Place Modification (`@`), Overloading & Namespacing
- **Create once with `$`**: `$list`, `$dict`, `$set`, `$queue`, `$buf`, `$struct`, `$cls`.
- **Mutate schema/capacity/elements in-place with `@`**:
  - `@list: "name".add { ... };` (append / add member)
  - `@buf: "name".chg { $size: 2048; };` (alter metadata/width/capacity)
  - `@dict: "name".rm { "key"; };` (remove member)
- **Versioned Overloading & Namespacing**:

```vetra eol fragment
@namespace: "HighSpeedTelemetry"
$overload <- "0.0.2"                  # or $override:$name <- "0.0.2"
@queue: "priority_rx_queue" {
    $capacity: 16384;
}
```

## 12.2 Decorating & Upgrading Any Container via `$@` (`$std::routines` & `$std::decorators`)
Any plain container (`$arr`, `$buf`, `$list`, `$queue`, `$dict`, `$struct`) can be transparently upgraded into a thread-safe, lock-free, bounded, or profiled container using **`$@`** at declaration or usage sites, or by building custom container decorators with **`dec_from_container`** / **`$dec ... for [Container]`** (`$wrap_container`, `$on_push`, `$on_pop`):

```vetra
at $env:$path::$default <- "std.routines"   get { "BoundedMpmcChanRing", "CachePaddedWorkerSlotArray" }
at $env:$path::$default <- "std.decorators" get { "dec_from_container" }

# Custom flat container decorator guarding capacity & counting bool drop flags
$dec: "BoundedTelemetryQueue"(uint64 max_len <- 2048, bool drop_on_full <- true) for [Container] {
    $var: bool saturated <- false;
    $wrap_container: { $capacity <- max_len; $thread_safe <- true; }
    $on_push(item):  { if ($cslf.len >= max_len && drop_on_full) { saturated = true; $ret Skip; } }
}

# Stacking $@ decorators bottom-up on container declarations
$@ BoundedTelemetryQueue(max_len <- 4096, drop_on_full <- false)
$@ BoundedMpmcChanRing(capacity <- 4096)
$own $queue[TelemetryFrame] ingress_stream <- $queue:new();

$@ CachePaddedWorkerSlotArray(align <- 64)
$own Arr[uint64:64] per_worker_counters;
```

## 12.3 Exporting Containers Across Modules (`$export`)
Every first-class container family maps directly to its corresponding category inside the 22-category `$export` taxonomy:

```vetra
$export: {
    $const:  { MAX_LANES, ZERO_COPY_ENABLED },
    $enum:   { HardwareFlags },
    $reg:    { r_status_master },
    $buf:    { packet_rx_fifo },
    $arr:    { static_tile_buffer },
    $list:   { active_sessions },
    $tuple:  { SYSTEM_INFO },
    $dict:   { DEFAULT_LIMITS },
    $set:    { TRUSTED_LOOPBACK },
    $ht:     { symbol_lookup },
    $queue:  { priority_rx_queue },
    $tree:   { routing_decision_tree },
    $ll:     { kernel_event_chain },
    $struct: { TelemetryFrame },
    $obj:    { HashMap, SmallVec, ChaseLevWorkStealingDeque, SuperscalarReorderBuffer }
}
```

## 12.4 `$@` Container Decoration: Composition Rules & Guarantees

A `$@` stack on a container declaration is applied **bottom-up** (the decorator nearest the declaration wraps first), exactly as for functions. The result is the same container type with additional *capability* attributes; it never changes the element type.

| Decorator | Adds | Requires | Cost | Constraint |
| :--- | :--- | :--- | :--- | :--- |
| `BoundedMpmcChanRing(capacity <- N)` | thread-safe bounded MPMC ring, sequence-stamped slots, `$tc` watermark backpressure | `N` power of two (`ERR_COL_102` otherwise) | 64-byte padded head/tail cursors, one CAS per enqueue/dequeue | not combinable with `$buf` SISO/PISO (single-owner topologies) |
| `CachePaddedWorkerSlotArray(align <- 64)` | one cache line per element (`@align(64)`) | element `<= 64` bytes (larger rounds up to a multiple of 64) | `64/$sizeof(T)` x memory | removes false sharing for per-worker counters |
| `dec_from_container`-built decorators (`BoundedTelemetryQueue`) | `$on_push`/`$on_pop` hooks, `$capacity`, `$thread_safe` flag | `$dec ... for [Container]` target kind | hook cost per operation | hooks must be non-blocking and pure of container mutation (`$ret Skip` drops the item) |
| `stmac_*` / `pl_*` supervisory decorators | supervisor FSM / prebuilt pipeline | target is `$stmac`/`$pl` | per transition | see [`state-machines.md`](state-machines.md) Section 10 |

Rules: (1) decorators compose commutatively only if they add independent capabilities (`CachePaddedWorkerSlotArray` + a telemetry hook); a conflicting pair (two capacity decorators, thread-safe + single-owner topology) is a target-kind/capability mismatch reported at compile time (see the decorator rules in [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)); (2) decoration is resolved at compile time (zero-closure `$dec`), so a decorated container has no more indirection than the hand-written equivalent; (3) the `$` vs `@` rule still holds: `@queue: "name" { $capacity: ... }` mutates a decorated queue and re-applies its decorators to the new shape; (4) a decorated container exported with `$export` exports the decorated type (importers see the capabilities).

---

# 13. FORMAL LIFECYCLE STATE MACHINES (`$stmac`) & END-TO-END WORKED EXAMPLE

- **Strict Invariant**: In every state machine model below, **every individual state is strictly defined as an individual `$struct`**.

## 13.1 FSM 1 — Compile-Time Constant Evaluation & Folding (`const_comptime_eval_fsm`)

```vetra
$struct: $state_const_parsed   { $id: 0; $name: "CONST_AST_PARSED";      $is_bool: bool; }
$struct: $state_const_inferred { $id: 1; $name: "CONST_WIDTH_INFERRED";  $bit_width: uint16; }
$struct: $state_const_folded   { $id: 2; $name: "CONST_COMPTIME_FOLDED"; $imm_eligible: bool; }
$struct: $state_const_rodata   { $id: 3; $name: "CONST_RODATA_PINNED";   $tier: uint8; }
$struct: $state_const_fault    { $id: 4; $name: "CONST_MUTATION_FAULT";  $err_code: uint16; }

$stmac: ($name <- "const_comptime_eval_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_const_parsed;

    $transition: ($from <- &$state_const_parsed, $to <- &$state_const_inferred, $guard <- (dtype_resolved == true)) {
        $current_state <- &$state_const_inferred;
    }
    $transition: ($from <- &$state_const_inferred, $to <- &$state_const_folded, $guard <- (all_operands_pure == true)) {
        $current_state <- &$state_const_folded;
    }
    $transition: ($from <- &$state_const_folded, $to <- &$state_const_rodata, $guard <- (imm_encoded_or_rodata == true)) {
        $current_state <- &$state_const_rodata;
    }
    $transition: ($from <- &$state_const_rodata, $to <- &$state_const_fault, $guard <- (write_or_mut_borrow_attempted == true)) {
        $current_state <- &$state_const_fault;
    }
}
```

## 13.2 FSM 2 — Unified Container Memory Tier & Borrow Lifecycle (`container_tier_lifecycle_fsm`)

```vetra
$struct: $state_ctr_declared    { $id: 0; $name: "CTR_DECLARED_OR_DECORATED"; }
$struct: $state_ctr_placed      { $id: 1; $name: "CTR_VMEM_TIER_PLACED"; $vmem_tier: uint8; }
$struct: $state_ctr_borrowed    { $id: 2; $name: "CTR_ACTIVE_BORROWED";  $mut_active: bool; }
$struct: $state_ctr_migrating   { $id: 3; $name: "CTR_DMA_TIER_MIGRATING"; }
$struct: $state_ctr_reclaimed   { $id: 4; $name: "CTR_DROPPED_DEFRAGGED"; }

$stmac: ($name <- "container_tier_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ctr_declared;

    $transition: ($from <- &$state_ctr_declared, $to <- &$state_ctr_placed, $guard <- (vmem_allocated == true)) {
        $current_state <- &$state_ctr_placed;
    }
    $transition: ($from <- &$state_ctr_placed, $to <- &$state_ctr_borrowed, $guard <- (borrow_checker_passed == true)) {
        $current_state <- &$state_ctr_borrowed;
    }
    $transition: ($from <- &$state_ctr_borrowed, $to <- &$state_ctr_migrating, $guard <- (tier_heatmap_hot == true)) {
        $current_state <- &$state_ctr_migrating;
    }
    $transition: ($from <- &$state_ctr_migrating, $to <- &$state_ctr_placed, $guard <- (dma_migration_complete == true)) {
        $current_state <- &$state_ctr_placed;
    }
    $transition: ($from <- &$state_ctr_borrowed, $to <- &$state_ctr_reclaimed, $guard <- (owner_scope_ended == true)) {
        $current_state <- &$state_ctr_reclaimed;
    }
}
```

## 13.3 Complete End-to-End Integration Program
The following standalone module exercises constants (`$const`, `$static`, `$enum`, `pi`, `bool`/`$bool`), hardware registers & FIFO buffers, arrays, `SmallVec`, `HashMap`, lock-free `$chan`, Chase-Lev `$deque`, `$rob`, `$@` container decoration, and `$export`:

```vetra
at $env:$path::$default <- "std.collections" get { "SmallVec", "HashMap" }
at $env:$path::$default <- "std.routines"    get { "BoundedMpmcChanRing", "ChaseLevWorkStealingDeque" }
at $env:$path::$default <- "std.decorators"  get { "dec_from_container" }
at $env:$path::$default <- "std.profiler"    get { "profile_block" }

# 1. Constants, Boolean Flags & Enumerations
$const: float64:TWO_PI         <- tau;
$const: u32     RING_DEPTH     <- 1024;
$const: bool    ENABLE_BYPASS  <- true;
$static $var: uint32 ENGINE_ID <- 0x0042;

$enum: PipelineFlags : uint8 {
    IDLE   = 0x00,
    ARMED  = 0x01,
    DMA    = 0x02,
    ACTIVE = 0x03
}

# 2. Custom Struct & Decorated Concurrent Containers
$struct: SamplePacket {
    $id: uint32;
    $phase_rad: float64;
    $valid: bool;
}

$@ BoundedMpmcChanRing(capacity <- RING_DEPTH)
$own $queue[SamplePacket] rx_queue <- $queue:new(capacity <- RING_DEPTH);

$own $deque[work_steal, SamplePacket, cap: 512] worker_dq;
$own BUF[FIFO:uint64:64] hw_delay_fifo;
$var: $atomic[bool] pipeline_armed <- false;

# 3. Execution Routine Combining All Containers & Constants
@inline(always)
$fn:"process_telemetry_batch"(Arr[float32:16] samples) -> Result[float64, string] {
    $var: bool is_armed <- pipeline_armed.load(MemoryOrder::Acquire);
    if (!is_armed && ENABLE_BYPASS === true) {
        pipeline_armed.store(true, MemoryOrder::Release);
    }

    $var: SmallVec[float64, 8] scratch <- SmallVec[float64, 8].new();
    $var: HashMap[u32, float64] calibration_lut <- HashMap[u32, float64].with_capacity(64);
    calibration_lut.insert(ENGINE_ID, pi * 0.5);

    # Register bit manipulation + buffer rotation
    REG[16] ctrl_reg;
    ctrl_reg[0] = true;
    hw_delay_fifo >>&r 1;

    $var: Option[&float64] gain_opt <- calibration_lut.get(&ENGINE_ID);
    $var: float64 gain <- gain_opt.unwrap_or(1.0);
    $var: float64 total <- 0.0;

    for (i in 0..16) {
        $var: float64 val <- (samples[i] as float64) * gain * TWO_PI;
        scratch.push(val);
        total += val;
    }

    $var: SamplePacket pkt <- SamplePacket { $id: ENGINE_ID, $phase_rad: total, $valid: ctrl_reg[0] };
    worker_dq.push_bottom(pkt);
    rx_queue.enqueue(pkt, priority <- 0);

    $ret Ok(total);
}

$export: {
    $const:  { TWO_PI, RING_DEPTH, ENABLE_BYPASS },
    $enum:   { PipelineFlags },
    $struct: { SamplePacket, $state_const_parsed, $state_const_inferred, $state_const_folded, $state_const_rodata, $state_const_fault, $state_ctr_declared, $state_ctr_placed, $state_ctr_borrowed, $state_ctr_migrating, $state_ctr_reclaimed },
    $fn:     { process_telemetry_batch },
    $stmac:  { const_comptime_eval_fsm, container_tier_lifecycle_fsm }
}
```

## 13.4 Hardware-Constrained Container Rehash & SIMD Compaction Pipeline (`$pl`)

```vetra
$pl: ($name <- "container_compaction_pipeline"; $threading <- SIME; $pipelining <- serial; $issue_width <- 4) {
    $tc: "container_slab_tc";
    $stage: "IF"  <- $micro_routine:"scan_swiss_ctrl_bytes"() |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"compute_tombstone_mask"() |> $latch[ID_EX];
    $stage: "EX"  <- $pico_routine:"simd_relocate_slots"()    |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"flush_cacheline_slab"()  |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"update_epoch_generation"();
}
```


---

# 14. CROSS-LANGUAGE COMPARISON, EDGE CASES, TESTING & CROSS-LINKS

## 14.1 Cross-Language Constants & Compile-Time Evaluation Comparison

| Concept | Vetra | C (C23) | C++ (C++20/23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Compile-time constant | `$const` | `constexpr` (C23) / `#define` | `constexpr` | `typing.Final` (no enforcement) | `const` | `static final` (primitives/String) |
| Static storage binding | `$static` | `static` | `static` / `constinit` | module global | `static` / `static mut` | `static` |
| Compile-time evaluation | `$comptime` / `$cmplreval` | constant expr | `consteval` / `if consteval` | None | `const fn` / `const { }` | None |
| Scoped enumeration | `$enum: E : uint8` | `enum` (unscoped; C23 fixed underlying type `enum E : uint8_t`) | `enum class E : uint8_t` | `enum.Enum` / `IntEnum` | `enum E` (`#[repr(u8)]`) | `enum E` |
| Bit-flag enumeration | flag `$enum` with `\|` `&` `^` `~` | `enum` + macros | `enum class` + operators / `std::bitset` | `enum.Flag` / `IntFlag` | `bitflags!` | `EnumSet<E>` |
| Numeric literal separators | `_` (e.g., `1_000_000`) | `'` (C23) | `'` | `_` | `_` | `_` |
| Integer limits | `T::MAX`, `INT32_MAX` | `INT_MAX`, `<stdint.h>` | `std::numeric_limits<T>::max()` | `sys.maxsize`, unbounded `int` | `i32::MAX` | `Integer.MAX_VALUE` |
| Float limits | `T::EPSILON`, `DBL_EPSILON` | `DBL_EPSILON` | `std::numeric_limits<double>::epsilon()` | `sys.float_info.epsilon` | `f64::EPSILON` | `Math.ulp(1.0)` |
| Math constants | `pi`, `e`, `tau`, `$std::math::*` | `M_PI` (POSIX) | `std::numbers::pi` | `math.pi` | `std::f64::consts::PI` | `Math.PI` |
| Compile-time array/table | `$const: Arr[...]` + `$cmplreval`; repeat literal `[v; N]` / `[a, b, c]` | `constexpr` array / `{0}` | `constexpr std::array` | none | `const [T; N]` / `[v; N]` | none |
| Static initialization order | module DAG order, no fiasco | undefined across TUs | static-init-order fiasco | import order | lazy (`LazyLock`) | class-init order |
| Hardware register constants | `$reg`, ISA register names | `<intrin.h>`, inline asm | same | `ctypes`/`cffi` | `core::arch`, `volatile` | JNI |
| Container families | Section 5.1 matrix | arrays, `struct` | STL | built-ins + `collections` | `std::collections` | `java.util` |

## 14.2 Edge Cases & Evaluation Guarantees
1. **`$const` vs. `$static` addressability**: `$const` values are folded at compile time and inlined at use sites (no guaranteed unique memory address; `&CONST` may yield different addresses at different sites); `$static` bindings occupy a single fixed slot in `$vmem` (`.rodata` or `.data`) and always have a stable address. Take the address of a `$static`, never of a `$const`, when identity matters.
2. **Literal range & suffix overflow**: assigning an integer literal outside the target bit-width (e.g., `256` to `uint8`) is a compile-time error (`ERR_CONST_OVERFLOW`, `E1000`-range type class); there is never silent wraparound in a constant expression.
3. **`$comptime` resource limits**: compile-time loops/recursion inside `$comptime` / `$cmplreval` are bounded by the compiler's step budget (Section 1.6) to prevent non-terminating compilation (`ERR_CONST_STEP_LIMIT`).
4. **Duplicate `$enum` discriminants**: explicit discriminants in `$enum` must be unique unless the enum is explicitly tagged as an alias/flag mask; an enum whose explicit value does not fit its declared underlying type (`$enum: E : uint8 { A = 256 }`) is an overflow error; an error enum additionally obeys its `@error_band` (out-of-band value = `E1102`).
5. **Constant-time crypto constants**: secrets tagged `$const_time` must never be folded into branch-predictable jump tables or leaked into error messages.
6. **Flag-enum algebra**: `A | B`, `A & B`, `A ^ B` are defined only between members of the same flag enum and yield the enum type; `~A` is the complement **masked to the union of declared bits** (so `~HardwareFlags::NONE == 0x000F` for the example in Section 1.3, never `0xFFFF`); `Flags & mask == mask` tests containment; a value with undeclared bits can only be built through the explicit unchecked constructor and is rejected by `from_bits` (`Option` result).

> **PENDING CONVENTION (R2-A2-20)**: the masked-complement rule for `~` on a flag enum, the `from_bits` constructor and the containment idiom are proposed; the conventions define `|`, `&`, `^`, `~` on flag enums (Section 1.3) without stating the complement's mask or a checked constructor.
7. **NaN constants**: `$const: float64 N <- nan` is legal; `N == N` is `false`, `N === N` is `true`; a `$dict`/`$set` key of NaN is rejected at compile time for constant containers and traps at run time otherwise.
8. **Empty constant containers**: `$const: $list[T] E <- []` is legal and occupies zero bytes of `.rodata` payload (only the descriptor); indexing it is always out of bounds.
9. **Stack vs. heap for `Arr`**: arrays larger than the stack threshold (default 64 KiB) declared as locals are placed in `$tier2_dram` automatically with the same lifetime (no `ERR_*` and no behavioural change), which is observable only through the address.
10. **Container invalidation**: any structural mutation of a container while an iterator/borrow is live is rejected statically when provable and traps with `ERR_COL_107` otherwise; `SmallVec` spill, `$list` growth and `$dict` resize all invalidate every outstanding borrow.
11. **Concurrent containers on cooperative runtime**: `ConcurrentHashMap` iteration is weakly consistent (sees every element present for the whole iteration, may or may not see concurrent inserts); `LockFreeQueue.len()` is advisory.

## 14.3 Performance, Testing & Verification
- **Performance**: constant folding eliminates runtime arithmetic; `.rodata` placement in `$vmem.$tier0_cache` keeps lookup tables hot in L1/L2 (a 1 KiB CRC table is 16 cache lines; 256 `u32` entries); SwissTable lookup is 1 cache line for control bytes + 1 for the slot (2 cache misses worst case); `SmallVec` avoids the allocator for `<= N` elements (typically a 20-100 ns saving per container); a `Vector` push costs ~1-2 ns amortised; an uncontended `Shared` clone is one `lock xadd` (~5-20 ns, ~1 ns on ARM64 LSE with `ldadd`).
- **Testing**: test `$comptime` boundary values (`T::MIN`/`T::MAX` for `int4`..`int8k`, `uint4`..`uint16k`, `float4`..`float16k`), `$enum` bitmask algebra, and `$borrow_checker` immutability on `$static`; property-test containers against a model (a `$list` of operations replayed against a `$dict`/`$list` oracle); run `vetra test --deadlock-check` on every channel/deque pipeline and the `$asan` sanitizer profile on every allocator.

```vetra
$test: "flag_enum_algebra" {
    $var: HardwareFlags both <- HardwareFlags::INTERRUPT_EN | HardwareFlags::DMA_EN;
    assert_eq(both as uint16, 0x0003);
    assert_true((both & HardwareFlags::DMA_EN) == HardwareFlags::DMA_EN);
    assert_eq((~HardwareFlags::NONE) as uint16, 0x000F);               # complement masked to declared bits
    assert_eq((both ^ HardwareFlags::DMA_EN) as uint16, 0x0001);
}

$test: "const_table_and_limits" {
    assert_eq(RING_CAPACITY, 1024u32);                                  # $cmplreval pow2_ceil(1000)
    assert_eq(CRC32_TABLE[1], 0x77073096u32);                           # first nonzero entry of the standard CRC-32 table
    assert_eq(CRC32_TABLE[255], 0x2D02EF8Du32);
}

$bench: "hashmap_insert_lookup_1m"(iterations: 5, warmup: 1) {
    $var: HashMap[u64, u64] m <- HashMap[u64, u64].with_capacity(1_000_000);
    for (i in 0..1_000_000u64) { m.insert(i * 2654435761, i); }
    $var: u64 acc <- 0;
    for (i in 0..1_000_000u64) { acc += m.get(&(i * 2654435761)).unwrap_or(&0); }
    # target: >= 20 M inserts/s and >= 40 M lookups/s per core (Abseil flat_hash_map class)
}
```

## 14.4 Cross-Links
- Collections & data structures: [`collections-and-data-structures.md`](collections-and-data-structures.md)
- Datatypes, buffers & registers: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md)
- Constants, notations & operators (division, overflow policy, imaginary unit): [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
- Directives (`$fenv`, `@align`, `@tier_hint`) and build profiles: [`directives-and-build-profiles.md`](directives-and-build-profiles.md)
- Error registry and `@error_band`: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
- Vector / matrix / tensor / polynomial containers: [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)
- State machines: [`state-machines.md`](state-machines.md)
- Phase-0 engine dunders: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
- Allocation, sync, math std libraries: [`std-mem-library.md`](../std/core/std-mem-library.md), [`std-sync-library.md`](../std/core/std-sync-library.md), [`std-math-library.md`](../std/math/std-math-library.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype layout.** `$cmplx`, `$byte`, `$frac`, `$decimal`, `$str` and `$stack` are specified by [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md) and [`stack-container-and-operations.md`](stack-container-and-operations.md); summary of layout and dynamic allocation rules (empty never allocates, geometric growth, owned vs borrowed, `$vmem` elastic and SoA storage) in `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9. Where this file omits or differs, those files win until the owner decides.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
