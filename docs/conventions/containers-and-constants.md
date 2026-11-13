# END-TO-END EXHAUSTIVE CONTAINERS & CONSTANTS SPECIFICATION

- **NOTE**: This specification is the canonical, standalone master reference covering **every constant construct, literal, compile-time invariant, boolean/numeric/hardware/system constant, and every container primitive, collection, hardware buffer, allocator, smart pointer, concurrent channel, and pipeline structure** across the entire language and standard library.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac` / `$statemachine`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Container lifecycle mutations strictly follow the `$` vs. `@` invariant: use **`$`** when constructing a container for the first time, **`@`** for in-place modifications (`.add`, `.chg`, `.rm`), and **`$@`** for Python-style decorator wrapping/upgrading.

---

# PART I — EXHAUSTIVE CONSTANTS REFERENCE

---

# 1. CONSTANT DECLARATION FORMS, MUTABILITY & EVALUATION MODEL

Vetra enforces strict compile-time immutability, deterministic memory placement, and zero-cost folding across five complementary constant declaration forms.

## 1. Compile-Time Constants (`$const`)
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

## 2. Contextual Static & Immutable Qualifiers (`$static`)
The **`$static`** keyword governs immutability and storage duration according to declaration scope:

| Declaration Scope | Syntax | Mutability & Lifetime | Physical Placement |
| :--- | :--- | :--- | :--- |
| **Local / Module Variable** | `$static $var: <T> name <- val;` | **Strictly Immutable** after initialization; lives for entire `'static` program lifetime | `.rodata` / `$vmem.$tier0_cache` |
| **Class Attribute (Read-Only)** | `$static $const $attr: name: T = val;` | Shared across all instances; immutable | `.rodata` |
| **Class Attribute (Shared State)** | `$static $attr: name: T = val;` | Shared globally across all class instances; mutable via Class namespace | `$vmem.$tier0_cache` / `$tier2_dram` |
| **Class Method (Static)** | `$static $method: "fn"(...) -> R` | No `$ins` / `$cslf` instance pointer; invoked directly via `ClassName.fn(...)` | `.text` / L1 I-cache |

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

## 3. Scoped Constant Enumerations & Bitflags (`$enum`)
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
@error_band("E13400..E13419", discr: "external")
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

## 4. Immutable Constant Containers & Collections
Any collection declared with **`$const:`**, **`$static`**, or inside a read-only `$export` schema is lowered into immutable `.rodata` descriptors in `$vmem`:

```vetra
$const: $list[string] DEFAULT_CIPHERS <- ["AES256-GCM", "ChaCha20-Poly1305"];
$const: $tuple[i32, string, bool] SYSTEM_INFO <- (1, "RegistrarNode", true);
$const: $dict[string, i32] DEFAULT_LIMITS <- { "port": 8080, "threads": 16 };
$const: $set[string] TRUSTED_LOOPBACK <- { "localhost", "127.0.0.1", "::1" };
$const: Arr[float32:4] IDENTITY_SCALE <- [1.0, 1.0, 1.0, 1.0];
```

## 5. Compile-Time Evaluation (`$comptime` & `$eval`)
- Pure expressions depending solely on `$const`, `$enum`, literals, or `@inline(always)` pure functions are folded at AST/IR level during compilation (`$comptime`), eliminating runtime branches, loops, and allocations.
- Compile-time assertions fail the build before object code emission if invariants break.

```vetra
$comptime $fn:"pow2_ceil"(u32 x) -> u32 {
    $var: u32 p <- 1;
    while (p < x) { p = p <&s 1; }
    $ret p;
}

$const: u32 RING_CAPACITY <- $eval pow2_ceil(1000);   # Resolved at compile time to 1024
```

---

# 2. LITERAL CONSTANTS, BOOLEAN DTYPE, TYPE SUFFIXES & ESCAPE SEQUENCES

## 1. Boolean Data Type (`bool` / `$bool`) & Logical Constants
The boolean data type (**`bool`** / **`$bool`**) is a first-class scalar, predicate, and register-bit data type in Vetra.

### a. Canonical Boolean Constants & Aliases
| Token / Alias | Semantic Value | Canonical Bit Encoding | Notes |
| :--- | :---: | :--- | :--- |
| `true` / `$true` / `TRUE` | Logical Truth | `0x01` (1 byte) / `1` (1 bit packed) | Canonical truth constant |
| `false` / `$false` / `FALSE` | Logical Falsehood | `0x00` (1 byte) / `0` (1 bit packed) | Canonical falsehood constant |

### b. Storage & Hardware Lowering of `bool` / `$bool`
1. **Standard ABI Memory Representation (`1 byte` / `8 bits`)**:
   - Standalone `bool` variables, `$struct` fields, `$tuple` members, `$list[bool]`, and `$const: bool` occupy **1 byte** (`0x00` = `false`, `0x01` = `true`), strictly valid only for those two canonical bit patterns (`$ubsan` traps invalid non-`0/1` FFI bit patterns).
2. **1-Bit Hardware Predicate & Mask Packing**:
   - Inside SIMD mask types (`$std::simd::mask` — `m32x16`, `m64x8`), hardware opmasks (`k0-k7` AVX-512, `P0-P15` ARM SVE), dense bitsets (`$set`), `REG[1]` / register bit slices (`r_control[0]`), and bit-packed containers, each `bool` occupies **1 single bit** (`0` or `1`).
3. **Thread-Safe Atomic Boolean (`$atomic[bool]` / `AtomicBool`)**:
   - Hardware lock-free 1-byte atomic state flag supporting `load`, `store`, `swap`, and `compare_exchange` under `MemoryOrder` (`Relaxed`, `Acquire`, `Release`, `AcqRel`, `SeqCst`).

### c. Boolean Operators & Similarity (`==`) vs. Exact Identity (`===`)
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

## 2. Integer Literals (`int4`–`int8k`, `uint4`–`uint16k`)
| Literal Form | Prefix / Syntax | Base | Example |
| :--- | :--- | :---: | :--- |
| Decimal | None (`[0-9_]+`) | 10 | `500_000`, `-45` |
| Hexadecimal | `0x` / `0X` | 16 | `0xCAFE_BABE`, `0x1FFFF...FFF` |
| Binary | `0b` / `0B` | 2 | `0b1101`, `0b1010_0011` |
| Octal | `0o` / `0O` | 8 | `0o755`, `0o644` |

## 3. Floating-Point & Micro-Float Literals
- Standard IEEE-754 decimal and exponent literals: `3.141592653589793`, `1.0e-9`, `2.5E+12`.
- Precision scales seamlessly to destination width (`float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `float32`, `float64`, `float128`, `float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k`).

## 4. Complex Number Literals (`cmplx-*`)
- Supports both imaginary unit suffixes **`i`** (mathematical) and **`j`** (engineering), as well as quoted complex literals **`c'...'`**.
- Accessors: `.re` (real constant/component), `.im` (imaginary constant/component), `.mag()`, `.arg()`, `.conj()`.

```vetra
cmplx-float64 z1 <- 50.0 + 10.5j;
cmplx-float32 z2 <- 1.0 - 0.707i;
cmplx-float32 z3 <- c'4.0+3.0j';
cmplx-int16   z4 <- 12 + 8i;
```

## 5. Character, String, Void & Algebraic Sentinel Constants
| Literal / Constant | Type | Description | Example |
| :--- | :--- | :--- | :--- |
| ASCII / UTF-8 char | `char8` / `utf-8` | 8-bit single-byte unit (`0x00..0xFF`) | `'A'` |
| UTF-16 char | `char16` / `utf-16` | 16-bit code unit (`0x0000..0xFFFF`) | `'Ω'` |
| UTF-32 scalar | `char32` / `utf-32` | 32-bit Unicode scalar (`0x00000000..0x0010FFFF`) | `'🚀'` |
| UTF-8 fat slice | `str` | `{ $data_ptr, $length, $capacity, $encoding }` | `"Registrar"` |
| Void / Null Ptr | `$void` | Empty function return OR untyped `*void` / `&$void` | `-> $void` |
| Empty Option | `None` / `Some(val)` | Algebraic absence/presence variants of `Option[T]` | `$ret None;` |
| Result Variants | `Ok(val)` / `Err(e)` | Algebraic success/failure variants of `Result[T, E]` | `$ret Ok(42);` |

## 6. Complete Escape Characters & Format Specifiers (All 17 Escapes + 9 Canonical Formatters)

### a. The 9 Core Layout & Typed Interpolation Constants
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

### b. Full 17-Sequence Control, Literal & Regex Character Class Constants
In addition to `\n`, `\t`, `\S`, `\s`, `\d`, `\f`, the lexer recognizes:
`\r` (`0x0D` CR), `\b` (`0x08` BS), `\v` (`0x0B` VT), `\a` (`0x07` BEL), `\\` (literal `\`), `\'` (literal `'`), `\"` (literal `"`), `\0` (`0x00` NUL), `\D` (non-digit), `\w` (word `[a-zA-Z0-9_]`), and `\W` (non-word).

---

# 3. COMPLETE CATALOG OF BUILT-IN, HARDWARE & STANDARD LIBRARY CONSTANTS

## 1. Universal Mathematical & IEEE-754 Floating-Point Constants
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

## 2. Complete Scalar & Boolean Type Bounds Matrix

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

## 3. Unified Memory (`$vmem`), Cache, Page & Hash Table Metadata Constants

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

## 4. Routine Tier, Traffic Controller (`$tc`), Pipeline & Profiler Constants

| Constant / Bound | Value / Range | Subsystem |
| :--- | :--- | :--- |
| Routine Stack / Frame Footprints | `$routine_frame`: `2 KB–8 KB`; `$micro_frame`: `128 B–512 B`; `$nano_reg_ctx`: `64 B`; `$pico_routine`: `0 B` stack (opmask) | 5-tier H-T-W-R scheduler (`$std::routines`) |
| `$tc` Priority Lanes | `$p0` (critical nano bypass), `$p1` (netpoller/I/O events), `$p2` (bulk workers) | `$traffic_controller` ingress rings |
| Hysteresis Watermarks | `$high_watermark_pct` (default `85`), `$low_watermark_pct` (default `30`) | `$tc` backpressure stall/resume bounds |
| Profiler Budget Guards (`$std::profiler`) | `$warmup_iterations`, `$trigger_iterations`, `$max_allowable_jitter_cycles`, `$high_watermark`, `ComplexityClass` (`O(1)`..`O(n!)`) | Sub-sampling Big-O extrapolation & leak audit |

## 5. Hardware ISA, Register, Firmware & Virtualization Constants

- **Vector & General-Purpose Register Constants**: `xmm0..xmm15` (128b), `ymm0..ymm15` (256b), `zmm0..zmm31` (512b), `q0..q31` (ARM NEON), `k0..k7` (AVX-512 opmasks), `P0..P15` (ARM SVE predicates), `rax..r15`, `rsp`, `rbp`, `rip`, `rflags`, `CR0`, `XCR0`, `DBGBCR0..DBGBCR15`, `VBAR_EL1`, `TPIDR_EL0`, `MPIDR`.
- **Firmware & ACPI Constants (`$std::firmware`)**: `MemoryRegionType`, `SystemPowerState` (`S0` working, `S3` suspend/resume, `S5` soft-off).
- **Kernel & Sandbox Constants (`$std::kernel`, `$lib::virt::*`)**: Linux namespace flags (`CLONE_NEWPID = 0x20000000`, `CLONE_NEWNET = 0x40000000`, `CLONE_NEWNS = 0x00020000`, `CLONE_NEWUSER = 0x10000000`, `CLONE_NEWIPC = 0x08000000`, `CLONE_NEWUTS = 0x04000000`, `CLONE_NEWCGROUP = 0x02000000`), POSIX capabilities (`CAP_NET_ADMIN`, `CAP_RAWIO`, `CAP_SYS_ADMIN`, `PR_CAPBSET_DROP`), `SeccompAction` (`SECCOMP_RET_ERRNO`), `SPI/GPIO` modes (`SpiMode`, `GpioDirection`, `GpioPull`, `GpioEdge`).

## 6. Compiler, Build Profiles, `@cfg` Predicates & Diagnostic Codes

- **Standard Build Profiles**: `dev` (`-O0`, DWARF v5, `unwind`, `$asan`), `release` (`-O3`, full LTO, stripped/PDB, `unwind`), `realtime` (`-O3` deterministic, `abort`, `$zero_allocation: true`), `size_opt` (`-Oz`, aggressive DCE, `abort`).
- **`@cfg` Compile-Time Constants**:
  - `target_arch`: `"x86_64"`, `"aarch64"`, `"nvptx64"`, `"wasm32"`
  - `target_os`: `"linux"`, `"windows"`, `"macos"`, `"none"` (bare-metal)
  - `profile`: `"dev"`, `"release"`, `"realtime"`, `"size_opt"`
  - `feature`: declared keys from `registrar.pkg.yml` (e.g., `"gpu_accel"`)
- **Module, Import & Runtime Status Constants**:
  - `ERR_MOD_001`..`ERR_MOD_501`, `E_FORBIDDEN_DUNDER_EXPORT`, `E_IMPORT_NOT_FOUND`, `E_SYMBOL_NOT_EXPORTED`, `W_EXPORT_PRIVATE`, `W_EXPORT_PRIVATE_SYMBOL`, `W_SHADOWED_IMPORT`, `W_UNUSED_IMPORT`, `STATUS_OK`, `STATUS_ERR`.

---

# 4. CONSTANT SIDE-CHANNEL SECURITY & MODULE EXPORTS

## 1. Constant-Time Execution & Secure Memory (`$const_time`, `$std::crypto`)
- Secret constants (keys, nonces, HMAC secrets) stored in `$tier1_secure_sram` / `mlock` pages must be compared exclusively via `$std::crypto::constant_time_compare` or functions annotated with `$const_time` to guarantee zero data-dependent branch timing or cache side channels.

## 2. Exporting Constants & Enums (`$export`)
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
| **2** | **Contiguous Arrays, Tensors & SIMD** | `$arr` / `Arr[T:d...]`, `Mat4x4`, `Tensor`, `$dlpack_ptr`, `SmallVec<T,N>`, `$padded_array` / `CachePaddedWorkerArray` / `CachePaddedWorkerSlotArray`, `f32x4..f64x8`, `m32x16`/`m64x8`, `SimdWarpRoutineBatch` | Dense strided slab / inline stack + DRAM / `@align(64)` / ZMM reg | `$tier0_cache` / `$tier1_vram` / `$tier2_dram` | Borrow-checked / Disjoint lanes |
| **3** | **Built-In Dynamic & Node Collections** | `$list`, `$tuple`, `$dict`, `$set` (bitset/hash), `$ll` / `$linked_list` (64B unrolled chunks), `$queue`, `$tree`, `$ht` / `$hash_table`, `$counter` | Dynamic slice / inline struct / Robin Hood SIMD table / clocked reg | `$tier2_dram` / `$tier0_cache` | Borrow-checked / Atomic `$queue` |
| **4** | **Standard Collections (`$std::collections` / `$std::graphics`)** | `Vector<T>`, `SmallVec<T,N>`, `Deque<T>`, `HashMap<K,V>`, `BTreeMap<K,V>`, `HashSet<T>`, `BTreeSet<T>`, `BinaryHeap<T>` (4-ary), `ConcurrentHashMap<K,V>`, `LockFreeQueue<T>`, `RingBuffer<T>`, `MpmcRingBuffer<T>`, `BloomFilter`, `FrameBufferHdr`, `BvhTree`, `PacketMbvh8`, `IndexedMesh` | SwissTable 16B SIMD / 64B B-Tree nodes / Michael-Scott / Vyukov ring / SAH BVH slab & RGBA16F framebuffer | `$tier2_dram` / `$tier1_vram` | `Concurrent*` / `LockFree*` / `Ring*` are wait/lock-free |
| **5** | **Concurrency, Routines & Pipeline Containers** | `$routine_frame`, `$micro_frame`, `$nano_reg_ctx`, `MicroFrameSlabArena`, `$chan[T]`, `UnbufferedChannel`/`UnbufferedRendezvousChan`, `BoundedChannel`/`BoundedMpmcChanRing`, `PriorityChannel`/`PriorityTieredChan`, `$chan_ring`/`LockFreeChannelRing`, `$deque[work_steal]`/`ChaseLevWorkStealingDeque`, `$worker_pool`/`HyperthreadWorkerPool`, `$latch`/`StageLatchBuffer`, `$rob`/`SuperscalarReorderBuffer`, `BulkTaskScatterBuffer`, `SelectMultiplexer`, `RoutineWaitGroup` | Split stack / 128B `$struct` slab / Vyukov seq ring / Chase-Lev circular array / clocked double-latch / circular ROB | `$tier0_cache` / `$tier1_hbm` / `$tier2_dram` | Wait-free / Lock-free CAS / Single-owner |
| **6** | **Memory, Allocators, Smart Ptrs & Ownership** | `$vmem` (6 tiers), `$page`, `$vpage`, `$tny-ptr`, `ArenaAllocator`, `SlabAllocator`, `BuddyAllocator`, `PoolAllocator`, `StackAllocator`, `Unique<T>`, `Shared<T>`, `Weak<T>`, `Pinned<T>`, `$atomic[T]`/`AtomicU64`/`AtomicBool`, `$own`, `$ref`, `$mut_ref` | Arena / slab free-list / power-of-2 buddy / atomic RC block / MMU page table | `$tier0_cache`–`$tier5_storage` | `Shared` & `$atomic` lock-free; `$own`/`$mut_ref` exclusive |
| **7** | **Composite, Algebraic, Decorator & System Containers** | `$struct`, `$cls`/`$obj`, `$pl`, `$stmac`, `$dec` (`ContainerWrapperSpec`, `ContainerBehaviorWrapper`), `Result[T,E]`, `Option[T]`, `Promise<T>`, `$pu`/`$mem`/`$store`, `$lib::virt::container` (`ContainerConfig`, `NamespaceMask`, `MountEntry`, `UidMapping`, cgroups, enclaves) | Aligned record / tagged union / AST wrapper / OS kernel namespace | Stack / `$vmem` / Kernel | Per-type borrow / OS isolation |
| **8** | **Parametric Differentiable Training Containers (`$std::dl`)** | `$param` / `PARAM[T:d...]`, `$pbuf` / `PBUF[T:d...]`, `$preg` / `PREG[T:d...]`, `$plist` / `PLIST[T]`, `$pdict` / `PDICT[K,T]`, `$pshard` / `PSHARD[mesh:T:d...]`, `$pslice` / `PSLICE[T:idx]`, `$parray` / `PARRAY[T:steps:d...]`, `$ppl` / `$parampipeline` / `PARAMPPL[stages:sched:mb]` | Autograd tape leaves / persistent buffers / `$tier0_cache`+`$tier1_vram` SRAM grad & moment slots / trackable lists & dicts / sharded `DTensor` / `IndexedSlices` / loop `TensorArray` / static-coerced differentiable model pipeline | `$tier1_vram` / `$tier0_cache` / `$tier2_dram` | Exclusive `$param`/`$preg` grad-tape tracked; Collective/Sharded sync on `$pshard`; `$ppl` forces all non-parametric containers `$static` so zero gradients cut off |

---

# 6. HARDWARE REGISTER & STREAMING BUFFER CONTAINERS

## 1. Registers (`$reg` / `REG[size]`)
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

## 2. Streaming Buffers (`$buf` / `BUF[topology:dtype:size]`) — All 9 Formal Topologies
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

```vetra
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

## 3. Page-Locked DMA Buffer (`PageLockedBuffer` — `$std::mem::dma`)
Pins physical frames in `$vmem.$tier2_dram` (4 KB or 2 MB hugepages) and exposes direct PCIe/NVMe physical bus addresses (`get_bus_address() -> u64`) with zero kernel copy.

---

# 6A. PARAMETRIC DIFFERENTIABLE TRAINING CONTAINERS (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)

Every deep-learning model, Transformer/LLM/MoE topology, autograd tape, distributed parameter shard, and optimizer in [`$std::dl`](../std/ml-dl/std-dl-library.md) uses Vetra's **9-member Parametric Container Family** modeled after Python's **PyTorch** and **TensorFlow / Keras** training containers:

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
| **`$ppl`** / **`$parampipeline`** | `PARAMPPL[stages:sched:mb]` | `torch.compile(fullgraph=True)` / `PipelineStage` (`GPipe`/`1F1B`/`ZeroBubble`) / `@tf.function(jit_compile=True)` / Keras Functional Graph | Differentiable neural architecture pipeline container for complex models (**LLMs, Transformers, MoE, Diffusion, Multimodal**) compilable from [`$std::flowchart`](../std/graphics-flow/std-flowchart-library.md); forces all non-parametric captures `$static` so **no gradients are cut off** |

## 1. Strict Parametric-Only Gradient, `$ppl` Static-Coercion & Updation Invariants
- **Compiler & Runtime Gradient Exclusivity (`ERR_NON_PARAMETRIC_GRAD_CONTAINER`)**: Gradients **CAN ONLY** be calculated for backpropagation and parameter/state updation when variables and state belong to the **9 Parametric Training Containers** above (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`/`$parampipeline`). Plain `$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`, and plain structs cannot accumulate leaf `.grad` or participate in `Optimizer.step()` / `GradientTape.watch()`. Any attempt raises **`ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`NonParametricContainerError`)**.
- **`$ppl` / `$parampipeline` Forced-Static Law (`ERR_PPL_NON_STATIC_CONTAINER`)**: When building or training complicated models (LLMs, Transformers, MoE routers/experts, residual multi-branch blocks, or pipeline-parallel stages) inside **`$ppl` / `$parampipeline`**, **every non-parametric container** (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) declared locally or captured via `$pass` is **automatically forced `$static`** (immutable compile-time hyperparameters/shapes/topology metadata). Dynamic mutation of non-parametric containers inside `$ppl` is rejected at compile time with **`ERR_PPL_NON_STATIC_CONTAINER` (`PplStaticViolationError`)**—guaranteeing zero graph breaks, zero tape detachments, and unbroken end-to-end VJP gradient propagation (`GradientPathCutError` otherwise).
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

## 1. Fixed, Multi-Dimensional & Prefix-Scan Arrays (`$arr` / `Arr[dtype:dims...]`)
- Contiguous zero-indirection memory layout (row-major for matrices/tensors).
- Supports `bool`, integers, floats, custom micro-floats, `cmplx-*`, and `$struct` elements.
- Supports hardware SIMD prefix sum (`+++ arr`) and prefix difference (`--- arr`).

```vetra
Arr[int32:4] vec_a <- [10, 20, 30, 40];
Arr[int32:4] psum  <- +++ vec_a;     # [10, 30, 60, 100]
Arr[bool:8]  flags <- [true, false, true, false, true, true, false, false];
Arr[float32:4, 4] mat4x4;            # 2D matrix
Arr[uint8:3, 1080, 1920] frame_rgb;  # 3D image tensor
```

## 2. Inline Stack-to-Heap `SmallVec<T, N>`
Stores up to `N` elements inline (`$arr[T, N]: inline_buffer`) on the stack with `0` heap allocations, transparently promoting to `$vmem.$tier2_dram` only if length exceeds `N`.

## 3. False-Sharing-Free `$padded_array[T, align: 64]` & `CachePaddedWorkerSlotArray[T]`
Forces 64-byte cache-line alignment (`@align(64)`) per element so concurrent hyperthreads/SMT siblings updating per-worker counters or `$nano_routine` slots never trigger MESI cache-line ping-ponging.

## 4. Explicit SIMD Vector & Boolean Predicate Mask Containers (`$std::simd`)
| Width / ISA | Vector Containers | Boolean Opmask Predicate Containers | Hardware Mapping |
| :--- | :--- | :--- | :--- |
| **128-bit** (`v128`) | `f32x4`, `i32x4`, `u8x16` | Predicate masks | SSE4.2 / ARM NEON (`q0–q31`) |
| **256-bit** (`v256`) | `f32x8`, `f64x4`, `i64x4` | Predicate masks | AVX2 (`ymm0–ymm15`) |
| **512-bit** (`v512`) | `f32x16`, `i64x8`, `f64x8`, `SimdWarpRoutineBatch` | `m32x16` (`u16` bitmask), `m64x8` (`u8` bitmask) | AVX-512 (`zmm0–zmm31`, `k0–k7`) / ARM SVE (`P0–P15`) |

## 5. Accelerator & Polyglot Tensor Containers (`Mat4x4`, `Tensor`, `$dlpack_ptr`)
Zero-copy GPU/AI tensor exchange across `$vmem.$tier1_vram` and foreign runtimes via `$to_dlpack` / `$dlpack_ptr`, `$py_tensor`, and `$torch_nn`.
All tensor containers interoperate natively with the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):
- **Matrix Multiplication**: `C <- A @ B` or `$matmul(A, B)` on matrices and trailing 2 dimensions of $N$-D tensors.
- **Elementwise Multiplication**: `H <- A @* B` or `A * B` or `$elemul(A, B)` with automatic dimension broadcasting.
- **Tensor Product**: `K <- A @@ B` or `$tprod(A, B)` or `$tensorproduct(A, B)` Kronecker rank expansion.
- **Dot Product & Contraction**: `d <- u *@ v` or `$dotprod(u, v)` or `$dotproduct(u, v)`.
- **Eigensolvers**: `$eigval(A)` eigenvalues and `$eigvec(A)` eigenvectors.
- **Virtual Zero-Memory Diagonal Conversion**: `$diagconv(v)` produces higher-dimensional diagonal views with zero physical memory allocation ($\Delta \text{Bytes} = 0$).
- **Einstein Summation**: `$einsum("bij,bjk->bik", A, B)` parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`) and executed through fused micro-kernels.

## 6. First-Class Mathematical Containers (`$vec`, `$mat`, `$tensor`, `$poly`)
The language core directly defines four algebraic containers detailed in [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md):
- **Vector Container (`$vec<T, N>` / `$vec<T>`)**: Rank-1 algebraic vector with 64-byte SIMD alignment; supports dot product `*@`, cross product `%*`, dyadic outer product `@@`, Hadamard `@*`, Euclidean/Frobenius norms, and prefix scans `+++`.
- **Matrix Container (`$mat<T, R, C>` / `$mat<T>`)**: Rank-2 algebraic matrix with strided layout; supports matrix multiplication `@`, Hadamard `@*`, Frobenius inner product `*@`, Kronecker `@@`, matrix power `**`, matrix exponential `$expm`, and eigensolvers `$eigval`/`$eigvec`.
- **Tensor Container (`$tensor<T, [Dims...]>` / `$tensor<T, Rank>`)**: Rank-$N$ tensor supporting zero-copy strided views, batch `@`, broadcasting `@*`, contraction `*@`, zero-memory diagonal view `$diagconv`, and Einstein summation `$einsum`.
- **Polynomial Container (`$poly<T, Deg>` / `$poly<T>`)**: Dual-basis algebraic polynomial container backed by coefficient vector `$vec<T, Deg+1>`; supports Cauchy convolution `*`, Euclidean `divmod` (`/`, `%`), GCD `/*`, LCM `*/`, formal calculus `$deriv`/`$integ`, root finding `$roots` via companion matrix `$companion`, and matrix functional calculus $P(A)$.

---

# 8. HIGH-LEVEL BUILT-IN & STANDARD COLLECTIONS (`$std::collections` / `$std::container`)

## 1. Built-In Language Collection Primitives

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

## 2. Standard Library Container Classes (`$std::collections` / `$std::hash`)
- **`Vector<T>`** & **`SmallVec<T, N>`**: Dynamic heap vector vs. inline stack-first vector.
- **`Deque<T>`**: Circular ring double-ended queue (`push_front`, `push_back`, `pop_front`, `pop_back`, `peek_front`, `peek_back`).
- **`HashMap<K: Hashable + Equatable, V>`** & **`HashSet<T>`**: Google SwissTable architecture with `SwissTableControlByte` (`0x80` Empty, `0xFE` Deleted, `0x00..0x7F` H2) probed 16 slots at a time via AVX2/NEON up to `87.5%` load factor.
- **`BTreeMap<K: Comparable, V>`** & **`BTreeSet<T>`**: Cache-line-sized sorted nodes supporting `range_query(start, end)`, `min_entry()`, and `max_entry()`.
- **`BinaryHeap<T: Comparable>`**: 4-ary branch-free cache-aligned min/max priority queue (`$tier0_cache`).
- **`ConcurrentHashMap<K, V>`**, **`LockFreeQueue<T>`** (Michael-Scott atomic CAS), **`RingBuffer<T>`**, and **`MpmcRingBuffer<T>`** (`$std::sync::lockfree`).
- **`BloomFilter`** (`$std::hash`): Compact probabilistic bitset container (`$set`/bit-packed `bool` vector) for fast membership pre-filtering.

---

# 9. CONCURRENCY, ROUTINE FRAMES, WORK-STEALING, CHANNELS & PIPELINE CONTAINERS

Designed for H-T-W-R multi-scale scheduling (`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) and microprocessor pipelines (`none`, `serial`, `parallel`):

1. **Routine Execution Context Containers**:
   - **`$routine_frame`**: `2 KB–8 KB` split stack frame in `$tier2_dram` saving GPR/FPU callee registers and panic landing pads.
   - **`$micro_frame`**: `128 B–512 B` fixed `$struct` continuation in `$tier0_cache`/`$tier1_hbm` using 16-bit `$tny-ptr` and allocated in `~5 ns` from **`MicroFrameSlabArena`** (64 KB aligned slabs).
   - **`$nano_reg_ctx`**: `64 B` pure register/1-cache-line descriptor (`0 B` heap).
   - **`$worker_pool` / `HyperthreadWorkerPool`**: Elastic M:N:K runtime container configuring `$hyperthreads`, `$os_threads`, `$routine_cap`, and `$nano_ring_depth`.
2. **Channel & Multiplexer Containers (`$chan<T>`, `$std::sync`, `$std::routines`)**:
   - **`$chan[T, cap: 0]` / `UnbufferedChannel[T]` / `UnbufferedRendezvousChan[T]`**: Direct atomic waiter rendezvous without intermediate buffer (parks `$routine`, never OS `$thread`).
   - **`$chan[T, cap: N]` / `BoundedChannel[T]` / `BoundedMpmcChanRing[T]` / `$chan_ring<T>` / `LockFreeChannelRing[T]`**: Sequence-stamped Vyukov wait-free MPMC ring in `$vmem` with separate 64B cache-line padded `head`/`tail` cursors and `$tc` watermark backpressure.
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

---

# 10. MEMORY ALLOCATORS, VIRTUAL PAGES, SMART POINTERS & OWNERSHIP CONTAINERS

## 1. Unified Virtual Memory & Page Containers (`$vmem`, `page`, `vpage`, `$tny-ptr`)
- **`$vmem`**: Declarative 256-bit universal virtual memory controller (`compact_64` default, `medium_128`, `extended_256`) spanning `$tier0_cache`..`$tier5_storage` with automatic runtime `page_migrate`.
- **`page` & `vpage`**: Physical MMU frame containers (`$base`, `$size`, `$flags`) and two-stage virtual mappings (`$virtual_addr`, `$physical_frame`, `$page_size`: `"4 KB"` / `"2 MB"` / `"1 GB"`, `$permission`).
- **`$tny-ptr` (`tny-ptr`)**: 8-bit or 16-bit base-relative offset pointer eliminating 64-bit pointer bloat in microcontrollers, GPU shared memory, and `$micro_frame` continuations.
- **Direct Allocation / Reclamation Primitives**: `alloc`, `dealloc`, `malloc`, `calloc`, `valloc`, `vdealloc`, `vmalloc`, `vcalloc`, `$gc`, `$dfrag`, `<-=>` / `<=->` / `<==>` (pointer links), and `<&->` / `<-&>` (address-reference bindings).

## 2. Deterministic Custom Allocators (`$std::mem::alloc`)
| Allocator Class | Allocation Strategy | Deallocation Strategy | Complexity | Best Use Case |
| :--- | :--- | :--- | :---: | :--- |
| **`ArenaAllocator`** | Monotonic bumping cursor | Bulk $O(1)$ `.reset()` | $O(1)$ | Request/frame scratch allocations |
| **`SlabAllocator[T]`** | Typed fixed-size slot slabs + free-list | $O(1)$ return to free-list | $O(1)$ | Millions of homogeneous `$struct`s |
| **`BuddyAllocator`** | Power-of-2 recursive block splitting | Automatic adjacent twin coalescing | $O(\log N)$ | Variable-size DMA/OS blocks |
| **`PoolAllocator`** | Pre-warmed partitioned chunk pools | $O(1)$ thread-local free-list return | $O(1)$ | Real-time `zero_allocation` pools |
| **`StackAllocator`** | LIFO frame watermark markers | Unwind back to saved offset marker | $O(1)$ | Nested scope buffers |

## 3. Smart Pointers, Atomics & Borrow-Checked Wrappers (`$std::mem::smart`, `$borrow_checker`)
- **`Unique[T]`**: Exclusive single-owner heap container with deterministic RAII `$drop` (`into_raw`, `from_raw`, `get`, `get_mut`).
- **`Shared[T]` & `Weak[T]`**: Atomic reference-counted shared container (`clone`, `strong_count`, `downgrade() -> Weak[T]`, `upgrade() -> Option[Shared[T]]`).
- **`Pinned[T]`**: Immovable pinned memory container guaranteeing stable physical/virtual address for async state machines and DMA.
- **`$atomic[T]` / `AtomicU64` / `AtomicBool`**: Hardware cache-coherent (`MESI`/`MOESI`) lock-free scalar/boolean containers.
- **Borrow-Checker Ownership Containers**: **`$own`** (linear single owner), **`$ref(&'a T)`** (shared immutable borrow, arbitrary readers), **`$mut_ref(&'a mut T)`** (exclusive mutable borrow — Aliasing XOR Mutability), and **`$move(...)`** (compile-time ownership transfer invalidating source).

---

# 11. COMPOSITE STRUCTS, CLASSES, ALGEBRAIC WRAPPERS, RESOURCE & OS CONTAINERS

## 1. Composite Code & Behavioral Containers
- **`$struct`**: Aligned memory record, hardware register layout, resource descriptor, OR individual state-machine state (`$struct: $state_*`). Supports direct field access, bracket lookup `s["k"]`, metadata reflection (`s.$keys`, `s.$dtypes`), tuple/dict unpacking (`(*vals) = s;`, `{*kvs} = s;`), and inline `.add`/`.chg`/`.rm`.
- **`$cls` / `$obj`**: Object-oriented container composed of structs + methods (`$attr`, `$mtd`/`$method`, `$init`, `$ins` / `$cslf`, `$super`, `$pcls`, `$chcls`, `$idep`, `$iht`), plus `$build` meta-builders and `$assign` initializers.
- **`$pl` / `$pipeline` (Pipeline Container)**: Holds serial (`|>`) or parallel superscalar (`||>`) computation stages, `$latch` boundaries, and `$rob` commit queues. For complicated, branching, cyclic, fault-tolerant, and runtime-switchable topologies—or entire executable programs written graphically—`$pl` / `$pipeline` declares **`$std::flowchart`** (`$deps <- [$std::flowchart]`) as its foundational dependency, compiling `$flowchart` graphs (with inbuilt `$if`/`$for`/`$while`/`$switch`/`$jump`/`$try` and passed-in containers, classes, functions, routines, and `$stmac` state machines) directly into runnable `$pl` / `$pipeline` containers.
- **`$ppl` / `$parampipeline` (Parametric Differentiable Pipeline Container — `$std::dl`)**: Differentiable counterpart to `$pl` built for LLMs, Transformers, Mixture-of-Experts (`MoE`), Mamba/SSM, Diffusion DiTs, and GPipe/1F1B pipeline-parallel training (`$deps <- [$std::dl, $std::flowchart]`). Unlike `$pl`, **`$ppl` forces every non-parametric container inside or passed into it to `$static`** (`ERR_PPL_NON_STATIC_CONTAINER`), ensuring zero graph breaks or gradient cut-offs across forward and reverse-mode VJP passes.
- **`$flowchart` (Executable Flowchart Container — `$std::flowchart`)**: Self-contained executable graph program supporting both 100% isolated Mermaid v11 syntax (`$mermaid`) and collision-free native operators (`->>`, `-?[guard]->>`, `-!>`, `<<-`, `++>>`, `>>++`) that compiles and materializes into either a runnable `$pl` / `$pipeline` container OR a differentiable **`$ppl` / `$parampipeline`** container (`FlowchartMode::ParamPipeline`).
- **`$stmac` / `$statemachine` (State Machine Container)**: Executes any of the **11 computational models** (`finite-state-machines`, `finite-state-automaton`, `mealy-machine`, `moore-machine`, `markov-chain`, `regular-expressions`, plus the 5 continuous/chaotic models) where **every state MUST be an individual `$struct`**.
- **`$dec` (Decorator Container — `$std::decorators`)**: Flat custom decorator containers (`DecoratorSpec`, `ContainerWrapperSpec`, `ContainerBehaviorWrapper`, `dec_from_container`) wrapping functions, classes, structs, state machines, pipelines, routines, or data containers via `$@`.

## 2. Algebraic Sum-Type Wrapper Containers (`error-handling-and-diagnostics.md`)
- **`Result[T, E]`**: Safe container holding `Ok(T)` or `Err(E)` with `?` / `$try` monadic propagation.
  - **Canonical spelling**: bracket form only: `Result[T, E]` and `Option[T]`. The angle-bracket forms `Result<T, E>` / `Option<T>` are Rust syntax and are **not valid Vetra** (they appear only in comparison tables).
  - **Arity**: `Result` always takes **two** type arguments; the error type `E` is mandatory (`Result[void, IoError]`, `Result[u32, string]`). A single-argument `Result[T]` is invalid (type error); there is no implicit "default error type". Use `Result[T, string]` for message-only errors or `Result[T, AnyError]` for an erased error. `Option[T]` takes exactly one argument.
- **`Option[T]`**: Non-null absence container holding `Some(T)` or `None`.
- **`Promise<T>`**: Asynchronous completion handle container (`await` / `$async` / `$recover`).

## 3. Hardware Architectural Resource Containers vs. OS Virtualization Containers
| Container Class | Domain | Keywords / Structs | Scope Restriction |
| :--- | :--- | :--- | :--- |
| **Hardware Resource Descriptors** | Compute, Memory & Storage binding | **`$pu`**, **`$mem`**, **`$store`** | **Strictly allowed only** inside top-level `$namespace` headers or `$type: $env:$resource` structs |
| **OS Isolation / Linux Containers** | Kernel process & VFS sandboxing (`$lib::virt::container`, `$installed`) | **`ContainerConfig`**, **`NamespaceMask`**, **`UidMapping`**, **`MountEntry`**, cgroups, enclaves, seccomp | Separate ecosystem virtualization containers (not in-memory language collections) |

---

# 12. CONTAINER MUTATION (`$` vs `@`), `$@` DECORATION & `$export` MECHANICS

## 1. Creation (`$`) vs. In-Place Modification (`@`), Overloading & Namespacing
- **Create once with `$`**: `$list`, `$dict`, `$set`, `$queue`, `$buf`, `$struct`, `$cls`.
- **Mutate schema/capacity/elements in-place with `@`**:
  - `@list: "name".add { ... };` (append / add member)
  - `@buf: "name".chg { $size: 2048; };` (alter metadata/width/capacity)
  - `@dict: "name".rm { "key"; };` (remove member)
- **Versioned Overloading & Namespacing**:

```vetra
@namespace: "HighSpeedTelemetry"
$overload <- "0.0.2"                  # or $override:$name <- "0.0.2"
@queue: "priority_rx_queue" {
    $capacity: 16384;
}
```

## 2. Decorating & Upgrading Any Container via `$@` (`$std::routines` & `$std::decorators`)
Any plain container (`$arr`, `$buf`, `$list`, `$queue`, `$dict`, `$struct`) can be transparently upgraded into a thread-safe, lock-free, bounded, or profiled container using **`$@`** at declaration or usage sites, or by building custom container decorators with **`dec_from_container`** / **`$dec ... for [Container]`** (`$wrap_container`, `$on_push`, `$on_pop`):

```vetra
at $env:$path::$default <- "std.routines"   get { "BoundedMpmcChanRing", "CachePaddedWorkerSlotArray" }
at $env:$path::$default <- "std.decorators" get { "dec_from_container" }

# Custom flat container decorator guarding capacity & counting bool drop flags
$dec: "BoundedTelemetryQueue"(uint64 max_len <- 2048, bool drop_on_full <- true) for [Container] {
    $var: bool saturated <- false;
    $wrap_container: { $capacity <- max_len; $thread_safe <- true; }
    $on_push(item):  { if ($self.len >= max_len && drop_on_full) { saturated = true; $ret Skip; } }
}

# Stacking $@ decorators bottom-up on container declarations
$@ BoundedTelemetryQueue(max_len <- 4096, drop_on_full <- false)
$@ BoundedMpmcChanRing(capacity <- 4096)
$own $queue[TelemetryFrame] ingress_stream <- $queue:new();

$@ CachePaddedWorkerSlotArray(align <- 64)
$own Arr[uint64:64] per_worker_counters;
```

## 3. Exporting Containers Across Modules (`$export`)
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

---

# 13. FORMAL LIFECYCLE STATE MACHINES (`$stmac`) & END-TO-END WORKED EXAMPLE

- **Strict Invariant**: In every state machine model below, **every individual state is strictly defined as an individual `$struct`**.

## 1. FSM 1 — Compile-Time Constant Evaluation & Folding (`const_comptime_eval_fsm`)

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

## 2. FSM 2 — Unified Container Memory Tier & Borrow Lifecycle (`container_tier_lifecycle_fsm`)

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

## 3. Complete End-to-End Integration Program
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

## 4. Hardware-Constrained Container Rehash & SIMD Compaction Pipeline (`$pl`)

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

# 14. SUPPLEMENTAL REFERENCE: CROSS-LANGUAGE COMPARISON, EDGE CASES & TESTING

## 1. Cross-Language Constants & Compile-Time Evaluation Comparison

| Concept | Vetra | C (C23) | C++ (C++20/23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Compile-time constant | `$const` | `constexpr` (C23) / `#define` | `constexpr` | `typing.Final` (no enforcement) | `const` | `static final` (primitives/String) |
| Static storage binding | `$static` | `static` | `static` / `constinit` | module global | `static` / `static mut` | `static` |
| Compile-time evaluation | `$comptime` / `$eval` | constant expr | `consteval` / `if consteval` | None | `const fn` / `const { }` | None |
| Scoped enumeration | `$enum: E : uint8` | `enum` (unscoped) | `enum class E : uint8_t` | `enum.Enum` / `IntEnum` | `enum E` | `enum E` |
| Numeric literal separators | `_` (e.g., `1_000_000`) | `'` (C23) | `'` | `_` | `_` | `_` |

## 2. Edge Cases & Evaluation Guarantees
1. **`$const` vs. `$static` Addressability**: `$const` values are folded at compile time and inlined at use sites (no guaranteed unique memory address); `$static` bindings occupy a single fixed slot in `$vmem` (`.rodata` or `.data`) and always have a stable address.
2. **Literal Range & Suffix Overflow**: Assigning an integer literal outside the target bit-width (e.g., `256` to `uint8`) is a compile-time error (`E1000`-range).
3. **`$comptime` Resource Limits**: Compile-time loops/recursion inside `$comptime` / `$eval` are bounded by the compiler's step-limit budget to prevent non-terminating compilation.
4. **Duplicate `$enum` Discriminants**: Explicit discriminants in `$enum` must be unique unless the enum is explicitly tagged as an alias/flag mask.
5. **Constant-Time Crypto Constants**: Secrets tagged `$const_time` must never be folded into branch-predictable jump tables or leaked into error messages.

## 3. Performance, Testing & Cross-Links
- **Performance**: Constant folding eliminates runtime arithmetic; `$rodata` placement in `$vmem.$tier0_cache` keeps lookup tables hot in L1/L2.
- **Testing**: Test `$comptime` boundary values (`MIN`/`MAX` for `int4`..`int8k`, `uint4`..`uint16k`, `float4`..`float16k`), `$enum` bitmask algebra, and `$borrow_checker` immutability on `$static`.
- **Cross-Links**:
  - Collections & data structures: [`collections-and-data-structures.md`](collections-and-data-structures.md)
  - Datatypes, buffers & registers: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md)
  - Phase-0 engine dunders: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
