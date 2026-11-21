# DATA TYPES, BUFFERS, REGISTERS AND CONTAINERS SPECIFICATION

- **NOTE**: This specification defines all scalar data types, arbitrary-precision integers, custom micro-floats (FP4/FP8), characters, escape sequences, complex numbers, mathematical constants, hardware descriptors (`pu`, `mem`, `store`), registers, the 9 buffer topologies, arrays, high-level containers, pointers, and memory allocators across Vetra.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: All state representations in state machines remain strictly defined as individual `$struct`s.
- **NOTE**: For the unified, exhaustive catalog of **every** container construct, boolean/numeric/system constant, `$@` container decorator, and lifecycle invariant across all libraries, see `containers-and-constants.md`.
- **NOTE (execution class)**: Arithmetic, bit manipulation, register micro-operations, array/container element access and conversions are **pure inline compute** (neither `ASYNC` nor `SYNC-GATE`). Operations that move data between devices or tiers (`dma_copy`, `page_migrate`, `trigger` on I/O-bound buffers, `gc`, `dfrag`, `cohere`) are `ASYNC` and return a `$handle[T]` that completes via `$intr`/`$intr_cycle`. The only `SYNC-GATE` operations in this document are the minimal Vetra-internal/backend gates: page-table/TLB commit (`page`, `vpage`), atomic `__pipeline__` slot commit (`$latch_push`), capability/ECC trap delivery, constant-time zeroization of `$secret` values, and strict durability fences. Each section states the class where it matters.

## Table of Contents

1. [Scalar & Arbitrary-Precision Numeric Data Types](#1-scalar--arbitrary-precision-numeric-data-types)
2. [Characters, Strings & Escape Sequences](#2-characters-strings--escape-sequences)
3. [Hardware Architectural Descriptors (`pu`, `mem`, `store`)](#3-hardware-architectural-descriptors-pu-mem-store)
4. [Registers (`$reg` / `REG[size]`) & Register Micro-Operations](#4-registers-reg--regsize--register-micro-operations)
5. [Buffers (`$buf` / `BUF[type:size]`) & Buffer Topologies](#5-buffers-buf--buftypesize--buffer-topologies)
5A. [Parametric Training Containers](#5a-parametric-training-containers-param-pbuf-preg-plist-pdict-pshard-pslice-parray-ppl--parampipeline)
6. [Arrays (`$arr` / `Arr[dtype:size]`) & Tensor Memory](#6-arrays-arr--arrdtypesize--tensor-memory)
7. [High-Level Data Containers](#7-high-level-data-containers)
8. [Pointers, Virtual Memory & Allocation Primitives](#8-pointers-virtual-memory--allocation-primitives)
9. [Container Modification & Metaprogramming](#9-container-modification--metaprogramming)
10. [Concurrency, DMA Transfers & Hardware Integration](#10-concurrency-dma-transfers--hardware-integration)
11. [Multi-Scale Routine Frames, Channels, Latches & Reorder Buffers](#11-multi-scale-routine-frames-channels-latches--reorder-buffers)
12. [Decorating Containers & Buffers via `$@`](#12-decorating-containers--buffers-via--stdroutines)
12A. [Formal Buffer, Register & Tiered `$vmem` Lifecycle State Machine](#12a-formal-buffer-register--tiered-vmem-lifecycle-state-machine-stmac)
13. [Type Aliases, Nominal Newtypes, Unions, Never Type & Payload Enums](#13-type-aliases-nominal-newtypes-unions-never-type--payload-enums-gap-conv-12-gap-sd-02)
14. [Type Conversions, Memory Layout, Cross-Language Comparison & Edge Cases](#14-type-conversions-memory-layout-cross-language-comparison--edge-cases)

---

# 1. SCALAR & ARBITRARY-PRECISION NUMERIC DATA TYPES

## 1.1. Signed Integer Types (int4 through int8k)

- Signed integers use two's complement binary representation.
- Bounded scalar integers range from 4-bit sub-byte quantities to 8192-bit arbitrary-precision integers:
  - `int4`: Nibble signed integer (Range: -8 to +7). Optimal for packed neural network weights.
  - `int8`: 1-byte signed integer (Range: -128 to +127).
  - `int16`: 2-byte signed integer (Range: -32,768 to +32,767).
  - `int32` / `int`: 4-byte standard signed integer (Range: -2^31 to +2^31 - 1).
  - `int64` / `long`: 8-byte extended integer (Range: -2^63 to +2^63 - 1).
  - `int128`: 16-byte signed integer for high-precision arithmetic and IPv6/UUID representations.
  - `int256`: 32-byte signed integer for cryptographic hashing and elliptic curve operations.
  - `int512`: 64-byte signed integer matching AVX-512 vector lane widths.
  - `int1k` (1024-bit), `int2k` (2048-bit), `int4k` (4096-bit), `int8k` (8192-bit): Massive hardware-accelerated arbitrary-precision integers.

```vetra
# Signed integer declarations
int4 quantized_weight <- -3;
int8 sensor_offset <- -45;
int16 sample_rate <- 44100;
int32 counter <- 100000;
int64 transaction_id <- 9223372036854775807;
int128 ipv6_network <- 0x20010DB885A3000000008A2E03707334;
int256 private_key <- 0x4F3EDD782C10E86756B32F1A9B67C92045A1D3F8E09B7C6D5E4F3A2B1C0D9E8F;
int1k rsa_modulus_chunk <- (int1k)1 <&s 1000;   # 2^1000 built with the scalar shift operator
```

## 1.2. Unsigned Integer Types (uint4 through uint16k)

- Pure positive binary representation without sign bit overhead:
  - `uint4`: Nibble unsigned integer (Range: 0 to 15).
  - `uint8`: 1-byte unsigned integer / raw byte (Range: 0 to 255).
  - `uint16`: 2-byte unsigned integer (Range: 0 to 65,535).
  - `uint32` / `uint`: 4-byte standard unsigned integer (Range: 0 to 4,294,967,295).
  - `uint64` / `ulong`: 8-byte unsigned integer (Range: 0 to 18,446,744,073,709,551,615).
  - `uint128`, `uint256`, `uint512`: Extended unsigned cryptographic values.
  - `uint1k`, `uint2k`, `uint4k`, `uint8k`, `uint16k`: Massive unsigned cryptographic primitives up to 16384 bits for post-quantum key encapsulation.

```vetra
uint4 nibble_mask <- 0b1101;
uint8 raw_byte <- 0xFF;
uint16 tcp_port <- 8080;
uint32 memory_address <- 0xC0000000;
uint64 high_throughput_bytes <- 18446744073709551615;
uint256 block_hash <- 0x000000000019D6689C085AE165831E934FF763AE46A2A6C172B3F1B60A8CE26F;
uint16k post_quantum_lattice <- (uint16k)0xDEADBEEF <&s 16000;
```

## 1.3. Floating-Point Formats & Custom Micro-Floats

- Supports IEEE 754 standards, extended quad/octal floats, and specialized micro-floats designed for deep learning inference and hardware accelerators.

### a. Custom Exponent-Mantissa Micro-Floats (AI & Quantization)

- `float4-2e1m`: 4-bit float composed of 1 sign bit, 2 exponent bits (bias = 1), and 1 mantissa bit.
- `float8-3e4m`: 8-bit FP8 composed of 1 sign bit, 3 exponent bits (bias = 3), and 4 mantissa bits (High Precision Mantissa).
- `float8-4e3m`: 8-bit FP8 composed of 1 sign bit, 4 exponent bits (bias = 7), and 3 mantissa bits (High Dynamic Range).

```vetra
float4-2e1m micro_weight <- 1.5;
float8-3e4m fp8_forward_activation <- 0.75;
float8-4e3m fp8_backward_gradient <- 12.0;
```

### b. Standard and Extended Floating-Point Types

- `float16`: 16-bit half-precision float (1 sign, 5 exponent, 10 mantissa).
- `float32` / `float`: 32-bit single-precision float (1 sign, 8 exponent, 23 mantissa).
- `float64` / `double`: 64-bit double-precision float (1 sign, 11 exponent, 52 mantissa).
- `float128`: 128-bit quadruple-precision float (1 sign, 15 exponent, 112 mantissa).
- `float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k`: Arbitrary-precision scientific floating-point formats.

```vetra
float16 half_scalar <- 3.1406;
float32 single_scalar <- 3.1415927;
float64 double_scalar <- 3.141592653589793;
float128 quad_precision <- 3.14159265358979323846264338327950288;
```

## 1.4. Complex Number Data Types (cmplx) & Notations

- Complex numbers are formed by pairing an underlying real and imaginary component type.
- Formats:
  - Integer-based: `cmplx-int8`, `cmplx-int16`, `cmplx-int32`, `cmplx-int64`, ...
  - Unsigned-based: `cmplx-uint8`, `cmplx-uint16`, `cmplx-uint32`, ...
  - Floating-point: `cmplx-float8`, `cmplx-float16`, `cmplx-float32`, `cmplx-float64`, `cmplx-float128`, ...
- Notations support both engineering `j` and mathematical `i` literals.

```vetra
# Complex number declarations
cmplx-float32 z1 <- 3.5 + 4.2i;
cmplx-float64 z2 <- 10.0 - 5.5j;
cmplx-int16 discrete_phasor <- 12 + 8i;

# Field and method access
real_part = z1.re;                   # 3.5
imag_part = z1.im;                   # 4.2
magnitude = z1.mag();                # sqrt(re^2 + im^2)
phase_angle = z1.arg();              # atan2(im, re)
conjugate = z1.conj();               # 3.5 - 4.2i
```

## 1.5. Universal Mathematical Constants

- Built-in universal constants accessible directly in arithmetic expressions:
  - `pi`: Ratio of circumference to diameter (~ 3.1415926535).
  - `tau`: Full turn constant (2 \* pi ~ 6.2831853071).
  - `e`: Euler's number (~ 2.7182818284).
  - `phi`: Golden ratio (~ 1.6180339887).
  - `inf`: Positive infinity.
  - `nan`: Not-a-Number (floating-point invalid result).

```vetra
circle_area = pi * (radius ** 2);
angular_freq = tau * frequency;
continuous_growth = initial * (e ** (rate * time));
golden_spacing = width * phi;

if (measurement === inf || measurement === nan){
    intr(0x05);                      # floating-point invalid trap
}
```


## 1.6. Memory Layout, Alignment & Endianness of Scalars

| Type | Size (bytes) | Alignment (bytes) | Notes |
| :--- | :---: | :---: | :--- |
| `int4`/`uint4` | `1` standalone (`0.5` packed) | `1` | Two elements per byte inside `Arr[T:N]`/`$buf` (low nibble = even index); a scalar occupies one byte with the upper nibble zero (unsigned) or sign-extended (signed) |
| `int8`/`uint8`, `bool`, `char8` | `1` | `1` | |
| `int16`/`uint16`, `float16`, `char16` | `2` | `2` | |
| `int32`/`uint32`, `float32`, `char32` | `4` | `4` | |
| `int64`/`uint64`, `float64` | `8` | `8` | |
| `int128`/`uint128`, `float128` | `16` | `16` | Two 64-bit limbs; naturally aligned for `ZMM`/`V` loads |
| `int256`/`uint256`/`float256` | `32` | `32` | |
| `int512`/`uint512`/`float512` | `64` | `64` | One cache line |
| `int1k` / `uint1k` / `float1k` | `128` | `64` | Limb arrays, little-endian limb order |
| `int2k` .. `int8k`, `uint2k` .. `uint16k`, `float2k` .. `float16k` | `256` .. `2048` | `64` | |
| `cmplx-T` | `2 * sizeof(T)` | `alignof(T)` | Real part first, then imaginary |
| `tny-ptr` | `1` or `2` | `1` or `2` | Offset width fixed by the arena (Pointers section, §8.2) |
| `$vmem` pointer (`compact_64`) | `8` | `8` | `medium_128` = `16`, `extended_256` = `32` (see `containers-and-constants.md` §3.3) |

- **Endianness**: scalars are stored in the **target's native byte order** (little-endian on x86-64, AArch64 default, RISC-V, GPU; big-endian only on explicitly big-endian targets). Multi-limb integers (`int128`..) keep **little-endian limb order** regardless of byte order; only the bytes inside each 64-bit limb follow native order. Wire formats always use the explicit conversions of Section 1.7.2 (`to_be_bytes`/`from_le_bytes` family).
- **Struct layout** follows declaration order with natural alignment unless `@repr(C)` (C layout), `@repr(packed)` (alignment 1) or `@align(N)` is given; `sizeof`/`alignof` are `$comptime` constants available as `$sizeof(T)`/`$alignof(T)`.

## 1.7. Integer Operation Reference

All operations are **pure inline compute**; `T` ranges over `int4`..`int8k` / `uint4`..`uint16k` unless stated. Wide types (`>= 128` bit) lower to limb loops (or AVX-512/SVE2 wide ops); tag a function `$const_time` to force carry-propagating, branch-free forms for secrets.

### 1.7.1 Overflow Policy (explicit forms available in every profile)

| Family | Signature | Result on overflow | Typical use |
| :--- | :--- | :--- | :--- |
| `checked_*` | `checked_add(a: T, b: T) -> Option[T]` (also `sub`, `mul`, `div`, `rem`, `neg`, `abs`, `pow`, `shl`, `shr`) | `None` | Validating external input |
| `wrapping_*` | `wrapping_add(a, b) -> T` | Two's-complement modulo `2^W` | Hashes, counters, ring indices |
| `saturating_*` | `saturating_add(a, b) -> T` | Clamps to `T::MIN`/`T::MAX` | DSP, quantized weights (`int4`/`int8`) |
| `overflowing_*` | `overflowing_add(a, b) -> (T, bool)` | Wrapped value + overflow flag | Multi-limb arithmetic |
| `carrying_add` / `borrowing_sub` | `carrying_add(a, b, carry: bool) -> (T, bool)` | Full-width add with carry-in/out | Big-integer building block |
| `widening_mul` | `widening_mul(a: T, b: T) -> (T, T)` (low, high) | Never overflows | 128-bit multiply, modular reduction |
| default operators `+ - * ` | | Trap (`$panic` with `E5000`-range arithmetic overflow diagnostic) when `$overflow_checks: true` (`$dev`), wrap in `$release` | |

Division and modulus: `/` follows the division rule of [`operations.md`](operations.md) §2.1 (true division), integer quotients use `//`, which floors toward $-\infty$; `%` takes the sign of the divisor under floor semantics; `div_trunc`/`rem_trunc` give C truncation, `div_euclid`/`rem_euclid` give the always-non-negative Euclidean remainder. `x // 0`, `x % 0` trap; `T::MIN // -1` and `T::MIN % -1` trap under `$overflow_checks` (and have `checked_*` forms).

### 1.7.2 Bit & Numeric Utilities

| Operation | Signature | Notes |
| :--- | :--- | :--- |
| Bit counts | `count_ones`, `count_zeros`, `leading_zeros`, `trailing_zeros`, `leading_ones`, `trailing_ones` (`x: T) -> uint32` | `popcnt`/`lzcnt`/`tzcnt` (x86-64), `cnt`/`clz`/`rbit+clz` (AArch64); `leading_zeros(0) == W` |
| Rotate / reverse | `rotate_left(x, n)`, `rotate_right(x, n)`, `swap_bytes(x)`, `reverse_bits(x)` | `n` taken modulo `W`; same as `<&r`/`>&r` for rotate |
| Bit tests | `bit_get(x, i) -> bool`, `bit_set(x, i)`, `bit_clear(x, i)`, `bit_toggle(x, i)`, `extract(x, lo, len) -> T`, `deposit(x, lo, len, v) -> T` | `i >= W` traps (`checked_bit_*` returns `Option`); `extract`/`deposit` lower to `BEXTR`/`PEXT`/`UBFX` where available |
| Power of two | `is_power_of_two(x)`, `next_power_of_two(x) -> Option[T]`, `prev_power_of_two(x)` | |
| Integer log/root | `ilog2(x)`, `ilog10(x)`, `ilog(x, base)`, `isqrt(x) -> T` | `x == 0` traps (`checked_ilog*` returns `None`) |
| Sign & magnitude | `abs(x)`, `unsigned_abs(x) -> UnsignedOf[T]`, `signum(x) -> T`, `abs_diff(a, b) -> UnsignedOf[T]`, `is_negative(x)` | `abs(T::MIN)` overflows (use `unsigned_abs`) |
| Min / max / clamp | `min(a, b)`, `max(a, b)`, `clamp(x, lo, hi)` | `lo > hi` traps |
| Power | `pow(x, e: uint32) -> T`, `checked_pow` | Exponentiation by squaring, $O(\log e)$; the `**` operator is the same function |
| Division helpers | `div_ceil(a, b)`, `next_multiple_of(a, m)`, `midpoint(a, b)` | `midpoint` never overflows |
| Byte conversion | `to_le_bytes(x) -> Arr[uint8:N]`, `to_be_bytes`, `to_ne_bytes`, `from_le_bytes`, `from_be_bytes`, `from_ne_bytes` | Zero-allocation; the only endianness API for wire formats |
| Number theory | `gcd` (`/*`), `lcm` (`*/`), `mod_pow(b, e, m)`, `mod_inv(a, m) -> Option[T]`, `is_prime(x)` (deterministic Miller-Rabin to `2^64`, probabilistic beyond) | `/*` and `*/` are the operators of [`operations.md`](operations.md) §2.6 |

### 1.7.3 Wide-Integer Notes (`int128`..`int8k`, `uint128`..`uint16k`)
- Multiplication: schoolbook below 16 limbs, Karatsuba to 256 limbs, Toom-3/FFT (`NTT`) above; division by Knuth algorithm D; all $O(\text{limbs}^2)$ or better.
- `$const_time`: add/sub/compare/select are always branch-free; multiplication uses fixed-schedule schoolbook (no Karatsuba) so timing depends only on width.
- Parsing/printing: `int2k::from_str_radix`, `to_str_radix` are $O(n^2)$ below 1000 digits and divide-and-conquer above.
- `int4`/`uint4`: arithmetic is performed in a wider register and re-narrowed with the same overflow policy; packed `Arr[uint4:N]` supports vectorized `saturating_add` (`PADDUSB`-style on nibble lanes).

## 1.8. Floating-Point Operation Reference

All pure inline compute. `F` ranges over `float16`..`float16k` and the micro-floats where noted.

| Operation | Signature | Notes |
| :--- | :--- | :--- |
| Classification | `is_nan`, `is_infinite`, `is_finite`, `is_normal`, `is_subnormal`, `is_sign_negative`, `classify(x) -> FpCategory` | `FpCategory` = `Nan`, `Infinite`, `Zero`, `Subnormal`, `Normal` |
| Bit access | `to_bits(x) -> UIntOf[F]`, `from_bits(b) -> F` | Exact; NaN payload preserved |
| Ordering | `total_cmp(a, b) -> Ordering` (IEEE 754 `totalOrder`), `a <=> b -> Option[Ordering]`, `min`/`max` (NaN-ignoring), `minimum`/`maximum` (NaN-propagating, `-0 < +0`) | `==` is the approximate "similar" comparison of the language; `===` is bitwise |
| Rounding | `floor`, `ceil`, `round` (half away from zero), `round_ties_even`, `trunc`, `fract` | Hardware `roundsd`/`frint*` |
| Fused ops | `mul_add(a, b, c)` (FMA, single rounding), `hypot`, `copysign`, `signum`, `abs`, `next_up`, `next_down`, `ulp(x)` | `mul_add` is guaranteed single-rounded (software fallback is exact) |
| Math functions | `sqrt`, `cbrt`, `exp`, `exp2`, `expm1`, `ln`, `log2`, `log10`, `ln_1p`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `sinh`, `cosh`, `tanh`, `powf`, `powi` | Correctly rounded for `sqrt`; `<= 1 ulp` for the rest in `$release`; bit-reproducible "strict" implementations under `$strict_fp` |
| Rounding mode / flags | `$fenv` : `Nearest` (default), `TowardZero`, `Up`, `Down`; flags `Invalid`, `DivByZero`, `Overflow`, `Underflow`, `Inexact` | Per-thread; `ARM FPCR`/`MXCSR`; restored on task switch |
| Subnormals | `$flush_subnormals(true)` (`FTZ`/`DAZ`) | Off by default; GPU kernels may force on (documented per kernel) |
| Conversions | `as_int_saturating`, `to_int_checked -> Option[I]`, `from_int(i)` | float→int `as` is **saturating** with `NaN → 0` (never UB) |

Exceptional values: `x / 0.0` = `±inf`, `0.0 / 0.0` = `NaN`, `sqrt(-1.0)` = `NaN` (flag `Invalid`); no traps unless the program unmasks them with `$fenv`. NaN payload is preserved by `copysign`, `abs`, `neg` and moves, and is *not* guaranteed through arithmetic (hardware-defined quiet NaN).

### 1.8.1 Micro-Float Value Reference

| Format | Layout | Bias | Max finite | Min normal | Special values |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `float4-2e1m` | `S EE M` | `1` | `6.0` | `1.0` | No `Inf`/`NaN`; representable magnitudes `{0, 0.5, 1, 1.5, 2, 3, 4, 6}` (OCP MXFP4 E2M1) |
| `float8-4e3m` | `S EEEE MMM` | `7` | `448` | `2^-6` | No `Inf`; one `NaN` pattern (`S.1111.111`); matches OCP FP8 E4M3 |
| `float8-3e4m` | `S EEE MMMM` | `3` | `15.5` | `2^-2` | Reserved `NaN`/`Inf` patterns are format-defined: all-ones exponent encodes `Inf` (mantissa 0) / `NaN` |
| `float16` | `S EEEEE MMMMMMMMMM` | `15` | `65504` | `2^-14` | IEEE binary16 |
| `float32` | `S E8 M23` | `127` | `3.4028235e38` | `2^-126` | IEEE binary32 |
| `float64` | `S E11 M52` | `1023` | `1.797693134862315e308` | `2^-1022` | IEEE binary64 |
| `float128` | `S E15 M112` | `16383` | `1.19e4932` | `2^-16382` | IEEE binary128 |

> **Reconciled (R2 audit)**: the two 8-bit rows are two *different* formats, each internally consistent with [`containers-and-constants.md`](containers-and-constants.md) Section 5 and the ML docs: `float8-4e3m` is the OCP *FN-style* E4M3 (all-ones exponent is finite, max `448`; used by `FP8_E4M3FN` in std-quantization), `float8-3e4m` is an *IEEE-style* E3M4 (all-ones exponent reserved for `Inf`/`NaN`, max `15.5`). The `Max finite` column of each row is computed under that row's own special-value rule; no format mixes the two.

Conversion into a micro-float rounds to nearest-even and **saturates** on overflow in `$release` quantization kernels (`$saturate: true`, the default for `float4`/`float8`) or produces the format's `NaN`/`Inf` when `$saturate: false`. Block-scaled (MX-style) groups pair a micro-float lane with a shared `uint8` exponent and live in [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md).

> **PENDING CONVENTION (R2-A6-07)**: bfloat16 and the OCP `E5M2` format are used throughout the ML/DL docs but have no named scalar type in conventions. The existing pattern `floatN-XeYm` implies `float16-8e7m` (bfloat16: bias 127, same range as `float32`) and `float8-5e2m` (E5M2: bias 15, IEEE-style `Inf`/`NaN`). Proposed: adopt those two spellings. See `gaps/A6.md`.

### 1.8.2 Complex Number Operations
`cmplx-T` supports `+ - * /`, `**` (principal branch), unary `-`, `==`/`===`, and the methods `.re`, `.im`, `.mag()`, `.mag2()`, `.arg()`, `.conj()`, `.recip()`, `.norm()`, `from_polar(r, theta)`, `to_polar()`, `.exp()`, `.ln()`, `.sqrt()`, `.sin()`, `.cos()`. Integer complex (`cmplx-int*`) has exact `+ - *`, `conj`, `mag2`; `/` is defined only for `cmplx-float*` (and Gaussian-integer `div_rem` in `$std::math`). Multiplication uses the 4-mul/2-add form by default and the 3-mul Karatsuba form under `$fast_math` only.

> **PENDING CONVENTION (R2-A6-08)**: [`operations.md`](operations.md) §8 lists a type spelled `cmplx32` while this document and `containers-and-constants.md` name complex types by *component* type (`cmplx-float32` = two `float32`). It is unclear whether `cmplx32` means total width 32 bits (2 x `float16`) or is a typo for `cmplx-float32`. Proposed: retire `cmplx32`; the canonical spelling is `cmplx-float16` for a 32-bit complex.

---

# 2. CHARACTERS, STRINGS & ESCAPE SEQUENCES

## 2.1. Character Encodings (char8, char16, char32)

- `char8` / `utf-8`: 1-byte character unit supporting standard ASCII and multi-byte UTF-8 streams.
- `char16` / `utf-16`: 2-byte UTF-16 code unit.
- `char32` / `utf-32`: 4-byte UTF-32 unicode code point representing any valid Unicode scalar value.

```vetra
char8 ascii_char <- 'A';
char16 utf16_char <- 'Ω';
char32 unicode_scalar <- '🚀';
```

## 2.2. String Data Type (str)

- `str`: Dynamically sized, length-prefixed UTF-8 string container.
- Supports indexing, slicing, concatenation (`+`), formatted interpolation, and comparison operators (`==`, `===`).

```vetra
str service_name <- "auth_service_v2";
str log_entry = "[" + service_name + "] " + "Connection established from 10.0.0.1\n";

# Length and slicing
int32 len = service_name.length;     # returns 15
str prefix = service_name[0:4];      # returns "auth"
```

## 2.3. Complete Escape Sequences Reference

- Vetra formally recognizes the following 17 escape characters across strings and regex patterns:

| Escape Sequence | Name / Representation | Operational Meaning                                             |
| :-------------- | :-------------------- | :-------------------------------------------------------------- |
| `\n`            | Line Feed             | Moves cursor to the next line (ASCII 0x0A)                      |
| `\t`            | Horizontal Tab        | Advances cursor to the next horizontal tab stop (ASCII 0x09)    |
| `\r`            | Carriage Return       | Returns cursor to the beginning of the line (ASCII 0x0D)        |
| `\b`            | Backspace             | Moves cursor back one position (ASCII 0x08)                     |
| `\f`            | Form Feed             | Advances printer/terminal to the next page/form (ASCII 0x0C)    |
| `\v`            | Vertical Tab          | Advances cursor to the next vertical tab stop (ASCII 0x0B)      |
| `\a`            | Alert / Bell          | Emits an audio beep or visual bell signal (ASCII 0x07)          |
| `\\`            | Backslash             | Literal backslash character (`\`)                               |
| `\'`            | Single Quote          | Literal single quote character (`'`)                            |
| `\"`            | Double Quote          | Literal double quote character (`"`)                            |
| `\0`            | Null Character        | Zero-byte byte terminator (ASCII 0x00)                          |
| `\s`            | Whitespace            | Matches any whitespace character (` `, `\t`, `\n`, `\r`, `\f`)  |
| `\S`            | Non-Whitespace        | Matches any non-whitespace character                            |
| `\d`            | Digit                 | Matches any decimal digit (`0` through `9`)                     |
| `\D`            | Non-Digit             | Matches any character that is not a decimal digit               |
| `\w`            | Word Character        | Matches alphanumeric characters and underscore (`[a-zA-Z0-9_]`) |
| `\W`            | Non-Word Character    | Matches any character not in `\w`                               |

```vetra
# Control escape usage
fprint("Header Line\n\tSub-Item 1\n\tSub-Item 2\r\n");

# Literal escapes
str file_path <- "C:\\Users\\admin\\dataset.bin";
str quoted_msg <- "He said: \"Ready, Set, Go!\"";

# Regex and character class escapes
if (raw_token =~ "\\d+\\s+\\w+"){
    process_pattern(raw_token);
}
```

## 2.4. Text Types in Context

- `str`, `char8`/`char16`/`char32`, literal forms (`r""`, `f""`, `b""`, `c""`, `'''`), UTF-8 validation, Unicode normalization, collation and the full `str` method surface are specified in [`strings-and-encoding.md`](strings-and-encoding.md); this section defines only the primitive tags.
- `char32` holds Unicode scalar values only (`0..=0xD7FF`, `0xE000..=0x10FFFF`); `str` indexing is by **byte range on code-point boundaries** (`service_name[0:4]` above is the half-open element slice `[0, 4)`), never by code point.
- Escape inventory: the 17 escapes above are the complete set (9 core + 8 control/literal/class). Typed specifiers `\d \f \c \s \u \j` are consumed by `format`/`print`; `\s \S \d \D \w \W` are character classes when consumed by the regex engine (see the dual-role note in [`strings-and-encoding.md`](strings-and-encoding.md) §1.4, `PENDING CONVENTION R2-A6-04`).

---

# 3. HARDWARE ARCHITECTURAL DESCRIPTORS (pu, mem, store)

- **NOTE**: `pu`, `mem`, and `store` are first-class hardware architectural types used to bind execution contexts, memory allocations, and storage tiers. They are declared using `$` prefix (`$pu`, `$mem`, `$store`).

## 3.1. Processing Unit Descriptor ($pu)

- Defines compute execution resources:
  - `type`: Target processor architecture (`"cpu"`, `"gpu"`, `"vcpu"`, `"vgpu"`, `"dsp"`, `"fpga"`).
  - `cores`: Number of physical/compute cores.
  - `threads`: Concurrent execution threads / warp threads.
  - `handles`: Named asynchronous execution queues / handles.

```vetra
$pu: ($name <- "compute_engine_alpha"){
    $type: "gpu";
    $cores: 4096;
    $threads: 8192;
    $handles: ["h_ingest", "h_filter", "h_matrix", "h_egress"];
}
```

## 3.2. Memory Unit Descriptor ($mem)

- Defines memory tiers, hierarchy sizes, bandwidth, and channel widths:

```vetra
$mem: ($name <- "unified_vram"){
    $type: "hbm3";
    $size: "64 GB";
    $bandwidth: "2.4 TB/s";
    $channels: 16;
}
```

## 3.3. Storage Unit Descriptor ($store)

- Defines storage persistence tiers, capacity, and IOPS characteristics:

```vetra
$store: ($name <- "high_speed_tier"){
    $type: "nvme";
    $size: "8 TB";
    $iops: 1600000;
    $mount: "/mnt/fast_nvme";
}
```

## 3.4. Descriptor Field Reference

| Descriptor | Field | Type | Domain / Validation | Default |
| :--- | :--- | :--- | :--- | :--- |
| `$pu` | `$type` | `str` | `"cpu"`, `"gpu"`, `"vcpu"`, `"vgpu"`, `"dsp"`, `"fpga"`, `"mpu"` (matrix/tensor unit), `"npu"` | required |
| `$pu` | `$cores` | `uint32` | `>= 1`; physical cores / SMs / CUs | `1` |
| `$pu` | `$threads` | `uint32` | `>= $cores`; hardware threads (SMT) or resident warps | `$cores` |
| `$pu` | `$handles` | `$list[str]` | unique names; each names an async execution queue | `[]` |
| `$pu` | `$affinity` | `str` | NUMA/socket selector, e.g. `"numa0"` | `"any"` |
| `$mem` | `$type` | `str` | `"ddr5"`, `"ddr4"`, `"hbm2e"`, `"hbm3"`, `"gddr6"`, `"cxl"`, `"zram"`, `"sram"` | required |
| `$mem` | `$size` | `str` | number + unit (`"64 GB"`, `"512 MiB"`); parsed to `uint64` bytes; `0` is invalid | required |
| `$mem` | `$bandwidth` | `str` | informative; used by `$tc` arbitration and the elastic router | `"auto"` |
| `$mem` | `$channels` | `uint32` | `>= 1` | `1` |
| `$mem` | `$tier` | `uint8` | `0..=5` canonical `$vmem` tier the descriptor backs | derived from `$type` |
| `$store` | `$type` | `str` | `"nvme"`, `"ssd"`, `"hdd"`, `"object"`, `"pmem"` | required |
| `$store` | `$size` | `str` | as `$mem.$size` | required |
| `$store` | `$iops` | `uint64` | informative; sets the `$p2` background I/O budget | `0` (unknown) |
| `$store` | `$mount` | `str` | absolute path (hosted) or device id (bare metal) | none |

Rules: a descriptor with an unknown `$type`, a non-positive `$size`, duplicate `$handles`, or `$threads < $cores` is rejected at compile time (`E5000`-range hardware-architecture diagnostic). Descriptors are `$const` declarations (resolved by the `$tc`/execution engine at load); they are **not** allocated storage and have no run-time cost. Binding them to a `$bulk`, `$pl` or `$topology` is described in [`operations.md`](operations.md) §10.

Mapping to the six canonical `$vmem` tiers: `$mem.$type == "sram"` → `$tier0_cache`; `"hbm*"`/`"gddr*"` → `$tier1_vram`; `"ddr*"` → `$tier2_dram`; `"cxl"` → `$tier3_cxl`; `"zram"` → `$tier4_zram`; every `$store` → `$tier5_storage`. Non-canonical spellings (`$tier1_hbm`, `$tier3_nvme`, ...) resolve through the alias table in [`containers-and-constants.md`](containers-and-constants.md) §3.3.

---

# 4. REGISTERS ($reg / REG[size]) & REGISTER MICRO-OPERATIONS

## 4.1. Register Declarations (REG[size])

- Hardware registers represent fast, fixed-width silicon storage cells directly addressable at clock cycles:
- Syntax: `REG[size] <name>;` where `size` denotes bit width (8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192).

```vetra
# Scalar and vector registers
REG[8] r_status;
REG[32] r_accumulator;
REG[64] r_control;
REG[512] r_vector_zmm0;
```

## 4.2. Shift & Rotate Micro-Instructions (LS, RS, LR, RR)

- Low-level instruction-set style operations modifying registers directly:
  - `LS reg, count`: **Left Shift**. Shifts bits left by `count` positions, inserting 0s on the right.
  - `RS reg, count`: **Right Shift**. Shifts bits right by `count` positions, inserting 0s on the left.
  - `LR reg, count`: **Left Rotate**. Circularly rotates bits left; bits shifted out of the MSB re-enter at the LSB.
  - `RR reg, count`: **Right Rotate**. Circularly rotates bits right; bits shifted out of the LSB re-enter at the MSB.

```vetra
LS r_accumulator, 4;                 # Left shift by 4 bits
RS r_status, 1;                      # Right shift by 1 bit
LR r_control, 8;                     # Circular left rotate by 8 bits
RR r_vector_zmm0, 16;                # Circular right rotate by 16 bits
```

## 4.3. Bitwise Shift & Rotate Operators (<&s, >&s, <&r, >&r)

- Dedicated hardware-level operators for inline arithmetic and register manipulation:
  - `<&s`: Bitwise Left Shift operator.
  - `>&s`: Bitwise Right Shift operator.
  - `<&r`: Bitwise Left Rotate operator.
  - `>&r`: Bitwise Right Rotate operator.

```vetra
# Inline bitwise shift/rotate operations
r_accumulator = r_accumulator <&s 2; # Shift accumulator left by 2
r_status = r_status >&s 1;           # Shift status right by 1
r_control = r_control <&r 4;         # Rotate control left by 4
r_control = r_control >&r 4;         # Rotate control right by 4
```

## 4.4. Bit Slicing, Masking, and Testing

- Registers support bit indexing and slicing syntax: `reg[start:end]`.

```vetra
r_control[0] = 1;                    # Set bit 0 (Enable)
r_control[1] = 0;                    # Clear bit 1
REG[4] mode = r_control[7:4];        # Extract 4-bit nibble slice
```

## 4.5. Register Semantics Reference

| Aspect | Rule |
| :--- | :--- |
| Width domain | `REG[N]` with `N` in `{8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192}`; any other width is a compile-time error (`E1000`-range). Registers wider than the target's native GPR/vector width are lowered to limb sequences (value semantics identical) |
| Storage class | Virtual register: the register allocator maps it to a GPR, vector register, `$tier0_cache` slot, or stack spill; `$pinned` forces a named hardware register (`@reg("zmm0")`) |
| Initial value | Zero. Reading an unassigned `REG[N]` yields `0` (never undefined) |
| Bit numbering | Bit `0` is the least-significant bit. Bit-slice `reg[hi:lo]` is **inclusive on both ends, high index first** (`r_control[7:4]` is 4 bits), the hardware convention; element slices of arrays/strings use half-open `a[start:end]`/`a[start..end]`. A reversed bit-slice (`[lo:hi]` with `lo < hi`) is `E1000`-range |
| Slice result width | `hi - lo + 1` bits; assignment to a slice from a wider value truncates (with `$overflow_checks` an assigned value that does not fit traps) |
| Shift/rotate counts | `count >= N` is masked to `count mod N` for rotates and yields `0` for shifts under `$release`; traps under `$overflow_checks` (matches the scalar rule of `constants,notations-and-operators.md` §14.3) |
| Concurrency | A register is private to the executing `$routine`/lane; there is no cross-thread register sharing. Shared hardware registers use `$atomic[...]` or `volatile`-style `$mmio` (see [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md)) |
| Execution class | Pure inline compute (`LS/RS/LR/RR`, slices, bit ops) |

Additional register operations (pure): `r.count_ones()`, `r.parity()`, `r.leading_zeros()`, `r.reverse_bits()`, `r.swap_bytes()`, `r.insert(hi, lo, value)`, `r.extract(hi, lo)`, `r.test(mask)`, `r.set(mask)`, `r.clear(mask)`, `r.toggle(mask)` — each equal to the corresponding integer operation of Section 1 (§1.7.2) over the register's width.

```vetra
# 1. Status/control register with named bit fields
REG[32] r_ctl;
r_ctl.insert(7, 4, 0b1010);            # mode field = bits 7..4
REG[4] mode = r_ctl[7:4];              # 0b1010
r_ctl[0] = 1;                          # enable bit
$if (r_ctl.test(0x1) && mode == 0b1010) {
    r_ctl = r_ctl <&r 8;               # rotate left by one byte
}

# 2. 512-bit register as 8 x uint64 lanes
REG[512] r_vec;
$var: uint64 lane3 = r_vec[255:192];   # bits 255..192
```

---

# 5. BUFFERS ($buf / BUF[type:size]) & BUFFER TOPOLOGIES

## 5.1. The 9 Shift and I/O Buffer Topologies

- Buffers (`$buf` / `BUF[type:size]`) are hardware-oriented streaming data channels.
- Vetra formally supports **9 distinct structural topologies**:

### 1. SISO (Serial In Serial Out)

- Data enters one element at a time on one end and exits one element at a time on the other end.
- Functions as a synchronous hardware delay line or pipeline stage.

### 2. SIPO (Serial In Parallel Out)

- Data enters sequentially item-by-item until the buffer is loaded, after which the entire contents can be read simultaneously across parallel lines.
- Used in serial-to-parallel communications (e.g. UART/SPI deserializers).

### 3. PIPO (Parallel In Parallel Out)

- Entire buffer contents are loaded simultaneously in a single clock cycle and read simultaneously on the output bus.
- Functions as a bus staging register or latch barrier.

### 4. PISO (Parallel In Serial Out)

- Data is loaded in bulk across a parallel bus in one clock cycle, and then shifted out sequentially one element at a time.
- Used in serializers and network transmitters.

### 5. LILO (Last In Last Out)

- The last item written into the buffer is guaranteed to be the last item drained from the buffer. Preserves sequential tail-anchored order.

### 6. LIFO (Last In First Out)

- Operates as a hardware-level stack buffer. The most recently written item is the first to be popped.

### 7. FIFO (First In First Out)

- Operates as a standard decoupled queue streaming buffer. The earliest written item is the first to be dequeued.

### 8. FILO (First In Last Out)

- The first element written into the buffer remains at the bottom until all subsequent items are drained, exiting last.

### 9. Universal

- Bidirectional universal buffer supporting runtime mode switching (serial left/right shifts, parallel load, parallel read, and circular rotations).

```vetra
# Buffer definitions across topologies
BUF[SISO:float32:64] siso_delay_line;
BUF[SIPO:uint8:8] spi_deserializer;
BUF[PIPO:int32:16] bus_latch;
BUF[PISO:uint8:8] uart_serializer;
BUF[FIFO:int64:1024] packet_stream_fifo;
BUF[LIFO:int32:256] hardware_call_stack;
BUF[Universal:uint32:32] universal_shifter;
```

## 5.2. Buffer Shift & Rotate Operators (<<&s, >>&s, <<&r, >>&r)

- Specialized multi-element operators shifting or rotating entire value elements inside a buffer:
  - `<<&s`: **Value Left Shift**. Shifts entire buffer contents left by N elements; rightmost N slots filled with defaults.
  - `>>&s`: **Value Right Shift**. Shifts entire buffer contents right by N elements; leftmost N slots filled with defaults.
  - `<<&r`: **Value Left Rotate**. Circularly rotates elements left across the buffer boundary.
  - `>>&r`: **Value Right Rotate**. Circularly rotates elements right across the buffer boundary.

```vetra fragment
packet_stream_fifo <<&s 1;           # Advance FIFO left by 1 element
universal_shifter >>&s 4;            # Shift universal buffer right by 4 slots
bus_latch <<&r 2;                    # Circularly rotate elements left by 2
bus_latch >>&r 2;                    # Circularly rotate elements right by 2
```

## 5.3. Synchronous Clocking & Triggering (clock, trigger)

- `clock <buf>`: Advances buffer internal pointer or shifts elements by one clock cycle.
- `trigger <buf>`: Forces buffer latching, flush, or event read.

```vetra
clock siso_delay_line;               # advance delay line by 1 tick
trigger uart_serializer;             # trigger serializer transmission
```

## 5.4. Buffer Operation Matrix

Notation: `N` = capacity (elements), `E` = element type. Every buffer exposes `capacity()`, `len()`, `is_empty()`, `is_full()`, `clear()`. Operations below are **pure inline compute** (lock-free, wait-free where stated) except `trigger`/`clock` on buffers bound to a device endpoint, which are `ASYNC` (completion via `$intr`).

| Topology | Write ops | Read ops | Order guarantee | Full / empty behavior | Concurrency class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `SISO` | `push(e)` (shift-in at head) | `pop() -> Option[E]` (shift-out at tail after `N` clocks) | Exactly `N`-clock delay, order preserved | `push` on a primed line displaces the oldest (it is a delay line, never "full") | Single producer, single consumer; wait-free |
| `SIPO` | `push(e)` serial | `read_parallel() -> Arr[E:N]` (valid once `len == N`), `pop_all()` | Position = arrival order | `read_parallel` before fill returns the partial window and sets `valid = false` | SPSC; wait-free |
| `PIPO` | `load_parallel(Arr[E:N])` (atomic, one clock) | `read_parallel() -> Arr[E:N]` | Whole-word atomic update | Never full; each load replaces the content | Single writer; readers see whole words (seqlock or copy-on-write publish) |
| `PISO` | `load_parallel(Arr[E:N])` | `pop() -> Option[E]` serial | Index `0` first | `load_parallel` while not drained returns `Err(BufBusy)` unless `$overwrite_on_load: true` | SPSC; wait-free |
| `FIFO` | `push(e)`, `try_push(e) -> bool`, `push_overwrite(e)` | `pop()`, `try_pop() -> Option[E]`, `peek()` | First in, first out | Full: `try_push` returns `false`, `push` parks the routine (never the OS thread), `push_overwrite` drops the oldest | SPSC wait-free ring; MPMC with `$@BoundedMpmcChanRing` |
| `LIFO` | `push(e)`, `try_push` | `pop()`, `try_pop`, `peek()` | Last in, first out | Overflow: `try_push` false / `$panic` on `push` in `$dev` | Single owner (stack); concurrent use needs `$@` decorator |
| `LILO` | `push(e)` | `pop()` drains oldest-first but the *last written* is the last drained | Tail-anchored sequential order | Same as FIFO | SPSC |
| `FILO` | `push(e)` | `pop()` — first written exits last | Bottom-anchored | Same as LIFO | Single owner |
| `Universal` | `push`, `load_parallel`, shift/rotate operators | `pop`, `read_parallel`, both ends | Runtime mode: `mode(m)` with `m` in `shift_left`, `shift_right`, `parallel_load`, `parallel_read`, `rotate` | Mode-dependent | Single owner; `mode()` change is atomic w.r.t. `clock` |

Buffer shift/rotate operators (`<<&s`, `>>&s`, `<<&r`, `>>&r`) are defined for every topology as a bulk `clock` of `k` ticks in the stated direction; vacated slots take `E::default()` for shifts. Element count `k > N` traps under `$overflow_checks` and is `k mod N` for rotates.

Overflow policy keywords (set at declaration, e.g. `BUF[FIFO:uint8:256] { $ring_overwrite: true }`): `$ring_overwrite` (drop oldest on full), `$block_on_full` (park the routine), `$trap_on_full` (default in `$dev`), `$reject_on_full` (default in `$release`, `try_push` returns `false`). Underflow: `pop()` on empty parks the routine (`$block_on_empty`, default for `FIFO`) or returns `None` for `try_pop`.

Complexity: `push`/`pop`/`peek` $O(1)$; shift/rotate by `k` $O(\min(k, N))$ via pointer rotation for ring-backed topologies (no element copy), $O(N)$ for `Universal` when forced to materialize; `load_parallel`/`read_parallel` $O(N)$ (one `memcpy` or one vector store).

Memory: buffers allocate their `N * sizeof(E)` backing store in `$vmem.$tier2_dram` by default; `@tier_hint(sram)` places it in `$tier0_cache` (hot staging), and `$tier5_storage`-backed buffers are always `FIFO` with `O_DIRECT` spill (`ASYNC` writes). Alignment is `64` bytes (cache line) so that producer/consumer indices of ring buffers live on separate lines (no false sharing).

```vetra
# UART receive path: SIPO deserializer -> FIFO of frames
BUF[SIPO:uint8:8]       spi_deserializer;
BUF[FIFO:uint64:1024]   frame_fifo { $ring_overwrite: false; $block_on_full: true };

$fn:"on_sample_clock"(uint8 bit_byte) -> void {
    spi_deserializer.push(bit_byte);
    $if (spi_deserializer.len() == 8) {
        $var: Arr[uint8:8] word = spi_deserializer.read_parallel();
        $var: uint64 frame = $std::mem::from_le_bytes_u64(word);
        $if (!frame_fifo.try_push(frame)) {
            $std::metrics::counter_inc("rx_frame_dropped");      # reject policy: count, never block the ISR path
        }
        spi_deserializer.clear();
    }
}

$test: "fifo_overwrite_drops_oldest" {
    BUF[FIFO:int32:4] f { $ring_overwrite: true };
    for k in 0..=5 { f.push_overwrite(k); }
    assert_eq(f.pop().unwrap(), 2);          # 0 and 1 were displaced
    assert_eq(f.len(), 3);
}
```

---

# 5A. PARAMETRIC TRAINING CONTAINERS (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)

- **Hard Compile-Time & Runtime Gradient Exclusivity Law**: Gradients for backpropagation and parameter/state updation can **ONLY** be calculated when targets and differentiable state reside inside Vetra's **9 Parametric Training Containers** (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`/`$parampipeline`). Plain containers (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) are **strictly non-parametric**; invoking `.backward()`, `GradientTape.gradient()`, `GradientTape.watch()`, or `Optimizer.step()` on non-parametric containers raises **`ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`E6001`, `NonParametricContainerError`)**.
- **Mandatory `$ppl` Static-Coercion Law (`ERR_PPL_NON_STATIC_CONTAINER`)**: Inside any **`$ppl` / `$parampipeline`** container (used to build LLMs, Transformers, MoE, Mamba/SSM, and pipeline-parallel topologies), **all non-parametric containers** (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) captured via `$pass` or declared locally are **automatically forced `$static`** (immutable compile-time metadata/hyperparameters) so zero graph breaks or tape disconnects cut off gradients; mutating them raises **`ERR_PPL_NON_STATIC_CONTAINER` (`E6002`, `PplStaticViolationError`)**; a severed VJP/tape path is `ERR_PPL_GRADIENT_PATH_CUT` (`E6003`).

| Container Keyword                 | Bracket Form                                                                                                       | PyTorch / TensorFlow Parity                                                                                                                                    | Differentiable / Updation Semantics                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| :-------------------------------- | :----------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`$param`**                      | `PARAM[dtype:dims...]`                                                                                             | `torch.nn.Parameter` / `UninitializedParameter`; `tf.Variable(trainable=true)`                                                                                 | Auto-registered learnable leaf weight; `requires_grad = true` by default; accumulates `.grad` into `$preg` and updated in-place by optimizers (`@param.chg`)                                                                                                                                                                                                                                                                                                         |
| **`$pbuf`**                       | `PBUF[dtype:dims...]`                                                                                              | `torch.nn.Buffer` / `register_buffer(persistent=...)`; `tf.Variable(trainable=false)`                                                                          | Stateful module buffer (BatchNorm `running_mean`/`running_var`/`num_batches_tracked`, RoPE tables, causal masks, EMA shadows, Keras metric accumulators); updated via forward/EMA (`@pbuf.chg`)                                                                                                                                                                                                                                                                      |
| **`$preg`**                       | `PREG[dtype:dims...]`                                                                                              | `GradientTape` intermediates, `ctx.save_for_backward`, `.grad` / `exp_avg` / `exp_avg_sq` / FP32 AMP master weights                                            | `$tier0_cache` / `$tier1_vram` SRAM parametric register staging VJP/JVP accumulators, clipping/unscaling registers, and optimizer moments                                                                                                                                                                                                                                                                                                                            |
| **`$plist`**                      | `PLIST[ElemType]`                                                                                                  | `torch.nn.ParameterList` / `ModuleList`; TF Trackable `ListWrapper`                                                                                            | Ordered indexed parametric sequence recursively exposing nested `$param`/`$pbuf`/`Module` leaves (unlike `$list`, which is non-parametric)                                                                                                                                                                                                                                                                                                                           |
| **`$pdict`**                      | `PDICT[KeyType, ValType]`                                                                                          | `torch.nn.ParameterDict` / `ModuleDict` / Optimizer `param_groups`; TF Trackable `_DictWrapper`                                                                | Keyed associative parametric container preserving leaf discovery and per-group optimizer hyperparameters (`lr`, `weight_decay`)                                                                                                                                                                                                                                                                                                                                      |
| **`$pshard`**                     | `PSHARD[mesh:place:dtype:dims...]`                                                                                 | `torch.distributed.tensor.DTensor` / `FSDP FlatParameter`; `tf.distribute.MirroredVariable` / `ShardedVariable`                                                | Distributed/sharded parameter synced via NCCL/Gloo collective all-reduce / reduce-scatter across `DeviceMesh` ranks                                                                                                                                                                                                                                                                                                                                                  |
| **`$pslice`**                     | `PSLICE[dtype:idx_dtype]`                                                                                          | `tf.IndexedSlices`; PyTorch sparse `Embedding` / `SparseAdam` / `Adagrad` / `Ftrl` slices                                                                      | Sparse `(indices, values, dense_shape)` slice container allowing exact sparse gradient computation & row-wise updates without dense materialization                                                                                                                                                                                                                                                                                                                  |
| **`$parray`**                     | `PARRAY[dtype:steps:elem_shape]`                                                                                   | `tf.TensorArray`; PyTorch compiled `scan`/`while_loop` sequence staging                                                                                        | Differentiable dynamic-step array preserving reverse-mode VJP tape across variable-length RNN, Mamba, diffusion, and Neural-ODE loops                                                                                                                                                                                                                                                                                                                                |
| **`$ppl`** / **`$parampipeline`** | `PARAMPPL[stages:sched:mb]` (`ml_static_slots` + `dl_param_slots` disjoint offset table + `HybridGradPolicy` tags) | `torch.compile(fullgraph=True)` / `PipelineStage` (`GPipe`/`1F1B`/`ZeroBubble`) / `@tf.function(jit_compile=True)` / Keras Functional Graph / Hybrid ML+DL MoE | Differentiable neural architecture pipeline container (LLM, Transformer, MoE, Hybrid ML+DL MoE, SSM, DiT) compilable from [`$std::flowchart`](../std/core/std-flowchart-library.md); forces all non-parametric containers & fitted ML lanes inside `$ppl` to `$static` (`ERR_PPL_NON_STATIC_CONTAINER` / `E6002`) and enforces disjoint `ml::*` vs `dl::*` slots (`ERR_PPL_ML_DL_LANE_COLLISION` / `E6004`, `ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `E6005`) so zero gradients cut off |

```vetra
$param:  PARAM[float32:512, 128] linear_w <- init_kaiming([512u, 128u]);
$pbuf:   PBUF[float32:128] running_var { persistent <- true };
$preg:   PREG[float32:512, 128] linear_w_grad_m1;
$plist:  PLIST[Linear] decoder_blocks;
$pdict:  PDICT[str, $param] lora_adapters;
$pslice: PSLICE[float16:int64] sparse_vocab_grad;
$parray: PARRAY[float32:64:128] hidden_trace { clear_after_read <- true };

# $ppl forces non-parametric config $dict to $static so gradients across MoE + GQA never cut off
$ppl: ($name <- "moe_block_pipeline"; $deps <- [$std::dl, $std::flowchart]) {
    $static $dict[str, usize] cfg <- { "num_experts": 8u, "top_k": 2u };
    $stage: "gqa_attn" <- $fn:"flash_gqa"(&$preg[float16] h, &$pbuf[float16] kv_cache);
    $stage: "moe_ffn"  <- $fn:"sparse_topk_moe"(&$preg[float16] h, cfg); # Continuous backward VJP
}
```

---

# 6. ARRAYS ($arr / Arr[dtype:size]) & TENSOR MEMORY

## 6.1. Fixed-Size & Bounded Arrays

- Syntax: `Arr[dtype:size] <name>;`; with an initialiser `Arr[dtype:size] <name> <- [value; size];` (repeat literal) or `<- [a, b, c];` (element list), Section 6.7.
- Statically allocated contiguous memory buffer guarantee zero heap indirection and zero boundary reallocation overhead.

```vetra
Arr[int32:8] int_vector <- [10, 20, 30, 40, 50, 60, 70, 80];
Arr[float64:1024] audio_samples;                  # zero-fill, same as [0.0; 1024]
Arr[uint8:64] key_block <- [0u8; 64];             # repeat literal: canonical way to define an array at the start (Section 6.7)
```

## 6.2. Multi-Dimensional & Tensor Layouts

- High-performance multi-dimensional array declaration with row-major memory mapping:

```vetra
# 4x4 Transformation matrix
Arr[float32:4, 4] transform_matrix <- [
    [1.0, 0.0, 0.0, 0.0],
    [0.0, 1.0, 0.0, 0.0],
    [0.0, 0.0, 1.0, 0.0],
    [0.0, 0.0, 0.0, 1.0]
];

# 3D Tensor for spatial image processing
Arr[uint8:3, 1080, 1920] video_frame;
```

## 6.3. Cumulative Stream Operators (+++, ---) on Arrays

- `+++`: Cumulative streaming sum across array elements.
- `---`: Cumulative streaming difference across array elements.

```vetra
Arr[int32:4] values <- [10, 20, 30, 40];
cumulative_sum = +++ values;         # returns [10, 30, 60, 100]
cumulative_diff = --- values;        # returns [10, -10, -40, -80]
```

## 6.4. Tensor Algebra, Operators & Zero-Memory Diagonal Conversion ($diagconv, $einsum)

Tensors and multi-dimensional arrays interact directly with the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):
- **Matrix Multiplication**: `C <- A @ B` or `$matmul(A, B)` (evaluated on trailing 2 dimensions of $N$-D tensors).
- **Elementwise Multiplication**: `H <- A @* B` or `A * B` or `$elemul(A, B)` (multidimensional broadcasting).
- **Tensor Product**: `K <- A @@ B` or `$tprod(A, B)` or `$tensorproduct(A, B)` (Kronecker rank sum $\operatorname{rank}(A) + \operatorname{rank}(B)$).
- **Dot Product & Contraction**: `d <- u *@ v` or `$dotprod(u, v)` or `$dotproduct(u, v)`.
- **Eigensolvers**: `$eigval(A)` and `$eigvec(A)` for square matrix spectral decomposition.
- **Virtual Zero-Memory Diagonal Tensors (`$diagconv`)**:
  - Converts an $n$-D tensor $\mathbf{X}$ to an $(n+k)$-D diagonal tensor without allocating additional backing storage ($\Delta \text{Bytes} = 0$).
  - Implemented via the Tensor Engine's virtual strided view mapping: diagonal offsets map directly to the source buffer while off-diagonal elements evaluate branchlessly to zero in hardware.
- **Einstein Summation (`$einsum`)**:
  - Arbitrary index contractions parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`), such as `$einsum("bij,bjk->bik", A, B)`.

## 6.5. First-Class Mathematical Containers (`$vec`, `$mat`, `$tensor`, `$poly`)
The language core defines native mathematical container types ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):
- **`$vec[T, N]` / `$vec[T]`**: Contiguous SIMD-aligned buffer; maps directly to hardware vector registers (AVX-512/NEON/SVE2); supports dot `*@`, cross `%*`, Hadamard `@*`, dyadic outer `@@`, and prefix scans `+++`.
- **`$mat[T, R, C]` / `$mat[T]`**: 2D strided array; supports row-major standard and column-major BLAS views; hardware tile acceleration on AMX/Tensor Cores; supports matrix product `@`, Hadamard `@*`, Frobenius inner `*@`, and decompositions.
- **`$tensor[T, [Dims...]]` / `$tensor[T, Rank]`**: Generalized $N$-D tensor with strided views, broadcasting `@*`, batch `@`, contraction `*@`, zero-memory diagonal view `$diagconv`, and Einstein summation `$einsum`.
- **`$poly[T, Deg]` / `$poly[T]`**: Dual-basis polynomial container backed by coefficient vector `$vec[T, Deg+1]`; supports Cauchy convolution `*`, Euclidean `divmod` (`/`, `%`), GCD `/*`, LCM `*/`, formal calculus `$deriv`/`$integ`, root finding `$roots`, and matrix functional calculus $P(A)$.

## 6.6. Array Operation Reference & Layout

`Arr[T:N]` (`$arr`) is a fixed-length, contiguous, value-semantic array; `N` is a `$comptime` constant (or a constant-generic parameter). Multi-dimensional `Arr[T:d0, d1, ...]` is row-major with strides `stride_k = prod(d_{k+1..})`; the element address is `base + sizeof(T) * sum(i_k * stride_k)`. **Pure inline compute**; element access is bounds-checked in `$dev` and `$release` (`E0401` memory-safety index diagnostic at compile time when provable, `$panic` otherwise); `get(i) -> Option[&T]` is the fallible form and `get_unchecked(i)` is `$unsafe`.

| Operation | Signature | Behavior / Complexity |
| :--- | :--- | :--- |
| Length / shape | `len()`, `shape() -> Arr[uint64:R]`, `rank()`, `strides()`, `is_empty()` | $O(1)$, all compile-time constants for `Arr` |
| Indexing | `a[i]`, `a[i0][i1]`, `a[i..j]` (borrowed sub-slice `&[T]`), `a[i..=j]`, `a[..]` | Slice is zero-copy; out-of-range traps |
| Construction | canonical: repeat literal `[v; N]` (`[0u8; 64]`) and element list `[a, b, c]` (Section 6.7); index-dependent: `Arr::from_fn($lambda(idx): ...)`; `Arr::zeros()` / `Arr::filled(v)` are non-canonical aliases of `[0; N]` / `[v; N]` | Uninitialized declaration (`Arr[float64:1024] x;`) is the zero-fill repeat `[0.0; 1024]` (never indeterminate) unless `$uninit` is given on a `$unsafe` allocation |
| Fill / copy | `fill(v)`, `copy_from(&[T])`, `swap(i, j)`, `reverse()`, `rotate_left(k)` | $O(N)$; `copy_from` requires equal length (`E1000`-range) |
| Iteration | `for x in a`, `iter()`, `iter_mut()`, `chunks(k)`, `windows(k)`, `zip(b)`, `enumerate()` | Lazy, no allocation |
| Reductions | `sum()`, `product()`, `min()`, `max()`, `any(pred)`, `all(pred)`, `+++a` (prefix sum), `---a` (prefix difference) | SIMD-vectorized; float `sum()` is pairwise summation (error $O(\log N)$ ulp) unless `$fast_math` |
| Search / sort | `contains(v)`, `position(pred)`, `binary_search(v) -> Result[uint64, uint64]`, `sort()`, `sort_by(cmp)`, `sort_unstable()` | `sort` is stable merge/TimSort-style $O(N \log N)$; `sort_unstable` is pdqsort-style, in-place |
| Conversion | `as_slice()`, `to_list() -> $list[T]`, `reshape(dims) -> Arr`, `transpose()` | `reshape` requires equal element count (`E1000`-range); views are zero-copy |
| Equality | `==` element-wise "similar"; `===` bitwise over the whole object | |
| Packed elements | `Arr[uint4:N]`, `Arr[bool:N]` store `2`/`8` elements per byte; `a[i]` yields a proxy `BitRef` for `&mut` | `as_bytes()` exposes the packed representation |

Tier and sharing: an `Arr` larger than `$stack_limit` (default `64 KiB`) is placed in `$vmem.$tier2_dram` automatically; sharing across `$routine`s follows the borrow rules (`&` shared reads; one `&mut` writer; data-parallel splitting with `split_at_mut`/`chunks_mut`).

```vetra invalid
# Windowed moving average with a SIMD-friendly fixed array
$fn:"moving_average"(Arr[float32:4096] &samples, uint64 w) -> Arr[float32:4096] {
    $var: Arr[float32:4096] out;
    $var: float32 acc <- 0.0;
    for idx in 0..4096 {
        acc += samples[idx];
        $if (idx >= w) { acc -= samples[idx - w]; }
        $var: uint64 n <- $std::math::min(idx + 1, w);
        out[idx] <- acc / (float32)n;
    }
    $ret out;
}

$test: "arr_prefix_and_slice" {
    Arr[int32:4] v <- [10, 20, 30, 40];
    assert_eq(+++ v, [10, 30, 60, 100]);
    assert_eq(v[1..3].sum(), 50);
    assert_true(v.get(4).is_none());
}
```

## 6.7. Array Literals: `[value; N]` Repeat Form and `[a, b, c]` Element List (normative, R3-3)

Owner decision R3-3: the repeat-array literal `[value; N]` (for example `[0u8; 64]`) is **the canonical way to define and initialise a fixed-size array at its declaration**; `[a, b, c]` is the element-list literal.

| Literal | Meaning | Type produced | Example |
| :--- | :--- | :--- | :--- |
| `[a, b, c]` | element list: exactly the listed elements, in order | `Arr[T:3]` (`T` unified over the elements) | `Arr[int32:4] v <- [10, 20, 30, 40];` |
| `[value; N]` | repeat: `N` elements, every slot initialised from `value` | `Arr[T:N]` | `Arr[uint8:64] buf <- [0u8; 64];` |
| `[[v; C]; R]` | nested repeat: `R` rows of `C` elements | `Arr[T:R, C]` | `Arr[float32:4, 4] Z <- [[0.0; 4]; 4];` |
| `[]` | empty list; needs an expected type | `Arr[T:0]` | `Arr[int32:0] none <- [];` |

Semantics of the repeat form:

1. **`N` is a `$comptime` constant** of integer type: an integer literal, a `$const`, a constant-generic parameter (`const N: usize`) or a constant expression over them. A run-time `N` is a compile error; use a `$list[T]` (`$list[T]::with_len(n, value)`-style library helpers) for run-time lengths.
2. **Copy types: copied `N` times.** `value` is evaluated **once**, then its bit pattern is copied into all `N` slots (`[0u8; 64]` is one `memset`-class store, vectorised and hoisted by the optimiser). `value` must be `Copy`.
3. **Non-Copy types: one value per slot, produced by a `$fn` / `$lambda`.** `value` is then a zero-argument `$lambda` or a `$fn` value, called exactly `N` times in index order `0..N`, each call initialising one slot: `Arr[$list[u8]:4] rows <- [($lambda: $list[u8]::new()); 4];` (the lambda is parenthesised so that the `;` before `N` is not read as a statement separator inside the lambda body). A non-Copy `value` that is not a callable is rejected: the same owned value cannot occupy several slots (the move rules, `E0382`, apply; the dedicated diagnostic is `E1043` `E_ARRAY_REPEAT_NOT_COPY`).
4. **`N = 0` is allowed** and yields an empty array of size `0` (alignment of `T` kept); `value` is type-checked but not evaluated and, for a callable, never called.
5. **Maximum size.** `N * sizeof(T)` must not exceed the target's maximum object size (target descriptor in [`docs/vetra/targets.md`](../vetra/targets.md); on GPU/TPU/embedded targets the limit of the addressed memory region applies). Beyond `$stack_limit` (default `64 KiB`) the array is placed in `$vmem.$tier2_dram` automatically (Section 6.6). Over the limit is a compile error, `E1044` `E_ARRAY_TOO_LARGE`.
6. **Declared-type adaptation.** With an explicit element type the literal adapts its element: `Arr[uint8:64] a <- [0; 64];`. Without one (`$var: a <- [0u8; 64];`) the element type comes from the suffix and the length from `N`: `Arr[uint8:64]`.
7. **Bare declaration.** A declaration without an initialiser (`Arr[float64:1024] x;`) is shorthand for the zero-fill repeat `[0.0; 1024]` (every element `T::default()`), unless `$uninit` is given on a `$unsafe` allocation. For a non-zero start value, write the repeat literal.
8. **Indexed initialisation.** A value that depends on the slot index is not a repeat: use `Arr::from_fn($lambda(idx): f(idx))` (library function, `N` taken from the declared type). The spellings `Arr::zeros()` and `Arr::filled(v)` are non-canonical library aliases of `[0; N]` and `[v; N]`; new code uses the literal.
9. **Cross-language.** C `T a[N] = {0}` / designated initialisers, C++ `std::array<T, N> a{}` / `a.fill(v)`, Java `new T[N]` (+ `Arrays.fill`), Python `[v] * N` (aliases one object for mutable `v`; Vetra's non-Copy rule prevents that), Rust `[v; N]` (the closest form; Vetra's non-Copy case uses a callable instead of Rust's `const` block).

```vetra
$const: usize:FRAME <- 64;
Arr[uint8:64]      key_block  <- [0u8; 64];            # canonical: define at the start
Arr[uint8:FRAME]   scratch    <- [0xFF; FRAME];        # N from a $const
Arr[float32:4, 4]  identity   <- [[0.0; 4]; 4];        # nested repeat, then set the diagonal
Arr[$list[u8]:4]   per_lane   <- [($lambda: $list[u8]::new()); 4];   # non-Copy: one fresh list per slot
Arr[int32:0]       nothing    <- [0; 0];               # N = 0 allowed
Arr[int32:5]       squares    <- Arr::from_fn($lambda(idx): (idx * idx) as int32);   # index-dependent, not a repeat
```

**Final rules (decided 2026-11-13).** A lambda used as the repeat value must be parenthesised (`[($lambda: make()); N]`), because the repeat `;` and the lambda's own statement separator `;` would otherwise clash. An *untyped* element-list literal `[a, b, c]` (no declared target type) is the fixed array `Arr[T:N]`; a declared `$list[T]` target makes the same literal a list.

---

# 7. HIGH-LEVEL DATA CONTAINERS

## 7.1. Variables ($var) & Directional Assignments

- Variables support untyped type-inference or explicit typed declarations:
- Directional assignment operators:
  - `<-` / `=`: Left single assignment.
  - `<--`: Left flat group assignment / unpacking.
  - `<---`: Left nested collection of groups assignment.
  - `->`: Right single assignment.
  - `-->`: Right flat group assignment.
  - `--->`: Right nested collection of groups assignment.

```vetra fragment
# Left single and group assignment
$var: x <- 100;
(a, b, c) <-- (10, 20, 30);
((x1, y1), (x2, y2)) <--- ((0, 0), (1920, 1080));

# Right directional assignment
calculate_metric() -> result_val;
(100, 200, 300) --> (x, y, z);
```

## 7.2. Lists ($list)

- Dynamic ordered sequence supporting appending, popping, and slicing:

```vetra
$list: $name <- "active_sessions"{
    "session_01",
    "session_02",
    "session_03"
}

active_sessions.push("session_04");
session = active_sessions.pop();
```

## 7.3. Tuples ($tuple) & Destructuring

- Immutable fixed-length heterogeneous collection:

```vetra fragment
$tuple: point_3d <- (10, 25, -4);
(x, y, z) = point_3d;                # Destructuring unpacking
```

- **Compile-time packs (add-only).** A pack parameter (`$var *args`, `$callable *func`, `$var **kwargs`) is not a tuple, a list or a dictionary: it has no run-time representation. Its length and element kinds are fixed at the call site, `args[0]` and `args.pop($idx:0)` are compile-time selections, and a loop over packs is unrolled (`struct,classes-and-functions.md` Section 30.7). A sequence of run-time length uses `$list[T]`, `&[T]` or `$dict`, not a pack.

## 7.4. Dictionaries ($dict)

- Hash-map key-value container:

```vetra
$dict: config_map <- {
    "host": "127.0.0.1",
    "port": 8080,
    "ssl": true
};

config_map["timeout"] = 3000;
str current_host = config_map["host"];
```

## 7.5. Sets ($set) & Set Algebra

- Unique element container supporting mathematical set operations:
  - `|`: Set union
  - `&`: Set intersection
  - `^`: Symmetric difference
  - `-`: Relative complement / difference

```vetra
$set: group_a <- {1, 2, 3, 4};
$set: group_b <- {3, 4, 5, 6};

$set: union_set = group_a | group_b;         # {1, 2, 3, 4, 5, 6}
$set: intersect_set = group_a & group_b;     # {3, 4}
$set: diff_set = group_a - group_b;          # {1, 2}
$set: symm_diff = group_a ^ group_b;         # {1, 2, 5, 6}
```

## 7.6. Queues ($queue)

- FIFO and Priority queues with bounded capacity and preemption controls:

```vetra
$queue: ($name <- "priority_rx_queue"; $capacity <- 4096; $preempt <- true);

priority_rx_queue.enqueue(packet, priority <- 0);
pkt = priority_rx_queue.dequeue();
next_peek = priority_rx_queue.peek();
```

## 7.7. Linked Lists ($ll / linked_list)

- Node chains linked via pointers:

```vetra
$ll: $name <- "kernel_event_chain"{
    $node: (id: 1, val: "INIT");
    $node: (id: 2, val: "AUTH");
    $node: (id: 3, val: "DISPATCH");
}
```

## 7.8. Trees ($tree)

- Hierarchical binary, multi-branch, and decision trees:

```vetra
$tree: $name <- "routing_decision_tree"{
    $root: "eval_ip"{
        $left: "local_subnet"{
            $leaf: "dispatch_internal";
        };
        $right: "external_wan"{
            $leaf: "dispatch_nat_gateway";
        };
    };
}
```

- Storage: a `$tree` (and a `$graph`) is stored as a binary `.vgr` file, see [`../std/graphs/std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md); the tree is processed in inode form (parent, first child, next sibling, subtree end), LOUDS or balanced parentheses are only the compressed storage encoding.

## 7.9. Hash Tables ($ht / hash_table)

- High-performance key-value mapping with customizable bucket counts:

```vetra
$ht: ($name <- "symbol_lookup"; $buckets <- 1024; $hash_fn <- "murmur3"){
    "sym_a": 0x1000,
    "sym_b": 0x2000
}
```

## 7.10. Counters ($counter / counter)

- Hardware and virtual cycle counters supporting clocking, triggers, and count evaluation:

```vetra
$counter: ($name <- "clock_cycle_counter"; $init <- 0; $step <- 1);

clock clock_cycle_counter;           # increment counter
trigger clock_cycle_counter;         # evaluate counter event
int64 cycles = clock_cycle_counter.count;
```

## 7.11. Container Operation Matrix

All containers are `$vmem`-backed, borrow-checked, and `Send`/`Sync` only when their element types are; unsynchronized concurrent mutation is rejected at compile time (`E3000`-range) — wrap with a `$@` decorator (Section 12) or channel the container. **Execution class: pure inline compute**; growth that allocates is $O(1)$ amortized and never suspends. Full API per container lives in [`collections-and-data-structures.md`](collections-and-data-structures.md) and [`std-data-structures-library.md`](../std/core/std-data-structures-library.md).

| Container | Core operations (complexity) | Ordering / uniqueness | Failure behavior | Default tier |
| :--- | :--- | :--- | :--- | :--- |
| `$list[T]` | `push` (amortized $O(1)$), `pop` $O(1)$, `insert(i, v)` $O(N)$, `remove(i)` $O(N)$, `get(i)` $O(1)$, `extend`, `sort` $O(N \log N)$, `slice` $O(1)$ view | insertion order; duplicates allowed | `pop()` on empty returns `Option::None` (index `[]` traps) | `$tier2_dram` |
| `$tuple` | `t.0`, destructuring `(a, b) = t`, `len()` | fixed length, heterogeneous, immutable | arity mismatch in destructuring: compile-time `E1000`-range | stack / `$tier0_cache` |
| `$dict[K, V]` | `get` / `[]` / `insert` / `remove` expected $O(1)$ (SwissTable, `87.5%` load factor), `entry(k)`, `keys()`, `values()`, `items()` | insertion-ordered iteration unless `$unordered`; unique keys | `d[k]` on missing key traps; `get(k)` returns `Option` | `$tier2_dram` |
| `$set[T]` | `insert`, `contains`, `remove` expected $O(1)$; algebra `\|`, `&`, `^`, `-` $O(\min(N, M))$ or $O(N + M)$ | unique; iteration order unspecified (`$ordered_set` is sorted) | | `$tier2_dram` |
| `$queue` | `enqueue(v, priority <- 0)` $O(\log N)$ priority / $O(1)$ FIFO, `dequeue`, `peek`, `capacity`, `$preempt` | FIFO within a priority; `$p0` highest | full + `enqueue`: parks the routine (`$block_on_full`), `try_enqueue` returns `false` | `$tier2_dram` (ring in `$tier0_cache` when bounded `<= 4096`) |
| `$ll` | `push_front`/`push_back`/`pop_front`/`pop_back` $O(1)$, `insert_after(node)` $O(1)$, `find` $O(N)$ | insertion order | index access not provided (`E1000`-range) | `$tier2_dram` |
| `$tree` | `insert`, `find`, `remove` $O(\log N)$ for balanced variants, traversal in-order/pre/post/level | ordered by key (balanced) or structural (decision tree) | missing key returns `Option::None` | `$tier2_dram` |
| `$ht` | `insert`/`get`/`remove` expected $O(1)$ with user `$buckets` and `$hash_fn` | unique keys | collision storm degrades to $O(N)$; `$hash_fn` seeded per process | `$tier2_dram` |
| `$counter` | `clock` +`$step`, `trigger`, `.count`, `reset`, `set` | monotone unless `$step < 0` | overflow wraps and sets `.overflow = true` (never traps) | register / `$tier0_cache` |

Iteration invalidation: structural mutation (`push`, `insert`, `remove`, rehash) while an iterator or borrowed slice is live is a borrow-check error (`E2000`-range); `retain` and `drain` are the sanctioned mutating iterations.

```vetra
# Dictionary-of-sets index with deterministic iteration and error-as-value lookups
$fn:"build_index"($list[(str, str)] edges) -> $dict[str, $set[str]] {
    $var: $dict[str, $set[str]] idx <- {};
    for (src, dst) in edges {
        idx.entry(src).or_insert_with($lambda: $set[str]::new()).insert(dst);
    }
    $ret idx;
}

$test: "set_algebra_and_dict_lookup" {
    $set: a <- {1, 2, 3, 4};
    $set: b <- {3, 4, 5, 6};
    assert_eq(a | b, {1, 2, 3, 4, 5, 6});
    assert_eq(a & b, {3, 4});
    assert_eq(a - b, {1, 2});
    assert_eq(a ^ b, {1, 2, 5, 6});
    $var: idx <- build_index([("a", "b"), ("a", "c")]);
    assert_true(idx.get("zzz").is_none());
}
```

---

# 8. POINTERS, VIRTUAL MEMORY & ALLOCATION PRIMITIVES

## 8.1. Pointer Relationship Operators

- Direct hardware pointer semantics for safe and explicit memory linking:
  - `<-=>`: **Left points to Right**. Variable on left is declared as a pointer to the variable on right.
  - `<=->`: **Right points to Left**. Variable on right is declared as a pointer to the variable on left.
  - `<==>`: **Mutual Pointers**. Both variables point to each other's memory targets.
  - `<&->`: **Left Address Reference to Right**. Assigns the memory address of the left variable to the right variable.
  - `<-&>`: **Right Address Reference to Left**. Assigns the memory address of the right variable to the left variable.

```vetra fragment
int32 target_val <- 42;
int32 ptr_val;

ptr_val <-=> target_val;             # ptr_val points to target_val
target_val <=-> ptr_val;             # ptr_val points to target_val

int32 node_a;
int32 node_b;
node_a <==> node_b;                  # node_a and node_b mutually point to each other

int64 mem_addr;
node_a <&-> mem_addr;                # mem_addr stores the physical address of node_a
mem_addr <-&> node_a;                # mem_addr stores the physical address of node_a
```

## 8.2. Constrained Tiny Pointers (tny-ptr)

- `tny-ptr`: An 8-bit or 16-bit offset pointer relative to a base register or local scratchpad, eliminating 64-bit pointer overhead in constrained embedded registers and GPU shared memory.

```vetra
tny-ptr offset_ptr <- 0x1F;          # 8-bit offset relative to base segment
```

## 8.3. Physical & Virtual Page Table Mapping (page, vpage)

- `page`: Configures physical hardware page frames in the memory management unit (MMU).
- `vpage`: Configures two-stage virtual memory page mappings and hugepage tables (4 KB, 2 MB, 1 GB).

```vetra
page physical_frame <- {
    $base: 0x80000000;
    $size: 4096;
    $flags: [read, write, cached];
};

vpage virtual_mapping <- {
    $virtual_addr: 0x7FFF0000;
    $physical_frame: physical_frame;
    $page_size: "2 MB";              # Hugepage allocation
    $permission: rw;
};
```

## 8.4. Memory Allocators

- Comprehensive memory allocation primitives:
  - `alloc(size)` / `dealloc(&ptr)`: High-level heap allocator with type safety.
  - `malloc(size)`: Raw uninitialized memory allocation.
  - `calloc(num, size)`: Zero-initialized contiguous memory allocation.
  - `valloc(size)`: Page-aligned virtual memory allocation.
  - `vdealloc(&ptr)`: Virtual memory release.
  - `vmalloc(size)`: High-capacity virtual memory address space reservation.
  - `vcalloc(num, size)`: Zero-initialized virtual page allocation.

```vetra fragment
# Standard heap allocation
&buffer = alloc(65536);
dealloc(&buffer);

# Raw and zeroed allocation
&raw_block = malloc(1048576);
&zeroed_table = calloc(256, 128);

# Page-aligned virtual allocation
&aligned_page = valloc(4096);
&v_table = vcalloc(512, 4096);
vdealloc(&aligned_page);
```

### Allocator Contract Table

The allocator names are overload sets: the **typed** form `alloc(T, n)` / `calloc(T, n)` (as used in [`operations.md`](operations.md) §6.3) returns `Result[&$vmem.T, AllocError]` for `n` elements of `T` with `alignof(T)`; the **byte** form `alloc(bytes)` / `calloc(num, size)` is the C-style raw form. Both are the same primitive.

| Primitive | Initialization | Alignment | Tier / backing | Failure | Release | Thread-safety | Execution class |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `alloc(T, n)` / `alloc(bytes)` | uninitialized (reads are rejected by `$msan` in `$dev`) | `alignof(T)` / `16` | `$tier2_dram` (honors `@tier_hint`) | `Err(AllocError::OutOfMemory)` (never aborts silently); `bytes == 0` returns a unique dangling aligned pointer | `dealloc(&ptr)` (double free is a `E0382`-class use-after-move) | per-thread caches, lock-free global fallback | inline (arena pop); slow path `ASYNC` page acquisition |
| `malloc(bytes)` | uninitialized | `16` | `$tier2_dram` | `Err` | `dealloc` | same | same |
| `calloc(T, n)` / `calloc(num, size)` | zero-filled (`num * size` overflow checked: `Err(AllocError::SizeOverflow)`) | `alignof(T)` / `16` | `$tier2_dram` | `Err` | `dealloc` | same | same; large zeroing uses pre-zeroed pages |
| `valloc(size)` | uninitialized | page (`4096`) | `$tier2_dram`, page-granular | `Err` | `vdealloc(&ptr)` | lock-free page cache | `ASYNC` for `>= 2 MiB` |
| `vcalloc(num, size)` | zero pages | page | `$tier2_dram` | `Err` | `vdealloc` | same | same |
| `vmalloc(size)` | reservation only (no commit) | page | virtual address space reservation; backing committed on first touch | `Err(AddressSpaceExhausted)` | `vdealloc` | same | `ASYNC` page faults |
| `page(...)` / `vpage(...)` | descriptor configuration | `4 KiB`/`2 MiB`/`1 GiB` | MMU / two-stage tables | `Err(PageMapError)`; privileged (capability required: `E5000`-range hardware diagnostic otherwise) | `unmap` | single-writer per address space | **`SYNC-GATE`** (page-table/TLB commit) |

Ownership: a pointer returned by `alloc` is owned by the binding that received it (`$own`); moving the binding moves the allocation; `$drop` calls `dealloc`. Raw `&`/`*` dereference outside `$unsafe` is limited to borrow-checked references. Allocation fragmentation is reclaimed by `dfrag`.

## 8.5. Garbage Collection & Memory Defragmentation (gc, dfrag)

- `gc`: Triggers a synchronous or asynchronous garbage collection sweep.
- `dfrag`: Compacts fragmented heap arenas and coalesces free memory chunks.

```vetra
gc;                                  # full heap GC sweep
gc(session_heap_pool);               # pool-specific GC

dfrag;                               # compact memory heap
dfrag(fast_nvme_arena);              # compact persistent arena
```

**Execution class**: `gc` and `dfrag` are `ASYNC`: each returns a `$handle[GcStats]` / `$handle[DfragStats]` that completes via `$intr_cycle`; the statement forms above are shorthand for `await`-less fire-and-observe (the handle is dropped) unless the result is bound. `gc;` never stops all threads: it runs at `$gc` safe-points using epoch-based reclamation; the atomic commit of the `__stackpointer__` relocation slot at the end of `dfrag` is the single **`SYNC-GATE`** step. Ownership/RAII means `gc` only reclaims `$rc`/cycle-collected and arena-managed memory; `$own` values are freed deterministically at scope exit.

---

# 9. CONTAINER MODIFICATION & METAPROGRAMMING

- **NOTE**: use `$` only when building containers for the first time and `@` for modifying them.

## 9.1. Dynamic In-Place Modification (@container.add, @container.chg, @container.rm)

```vetra fragment
# Adding elements
@list: "active_sessions".add{
    "session_05";
}

# Modifying elements / buffer size
@buf: "packet_stream_fifo".chg{
    $size: 2048;
}

# Removing elements
@dict: "config_map".rm{
    "timeout";
}
```

## 9.2. Container Overloading ($overload)

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@queue: "priority_rx_queue"{
    $capacity: 8192;
}
```

## 9.3. Namespacing Containers (@namespace)

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@queue: "priority_rx_queue"{
    $capacity: 8192;
}
```

---

# 10. CONCURRENCY, DMA TRANSFERS & HARDWARE INTEGRATION

## 10.1. SIME Vectorized Containers across GPU Lanes

- Containers can be allocated in contiguous vector batches and processed across GPU warps without boundary divergence:

```vetra
$bulk: ($name <- "vector_container_ops"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096;};

    Arr[float32:4096] data_vector;
    Arr[float32:4096] result_vector;

    $kernel: $fn:"vector_scale"(Arr[float32:4096] in_vec, float32 scale){
        result_vector = in_vec * scale;
        $ret result_vector;
    }
}
```

## 10.2. Direct Memory Access (DMA) Block Transfers (dma_copy)

- Performs asynchronous hardware memory transfers between buffers and devices without CPU intervention:

```vetra
dma_copy(
    from: &incoming_ring_buffer,
    to: &vram_staging_buffer,
    size: 16777216,
    channel: 0
);
```

## 10.3. Critical Section Protection (en, dis-en)

- Hardware register or container locking:

```vetra
dis-en intr;                         # enter atomic container update
r_control[0] = 1;
packet_stream_fifo.push(priority_event);
en intr;                             # restore interrupts
```

## 10.4. Execution Classes in This Section

| Operation | Class | Completion / notes |
| :--- | :--- | :--- |
| `dma_copy(...)` | `ASYNC` | Returns `$handle[DmaResult]`; completion via `$intr` (DMA done); alignment `64` B or `4 KiB` for zero-copy PCIe/NVLink/CXL; failure `Err(DmaError)` (bad alignment, tier unreachable) |
| `$kernel` launch on `$bulk` | `ASYNC` | Handle completes when the last lane retires; reductions return through the handle |
| `dis-en intr` / `en intr` critical section | bounded, non-suspending | The interrupt-mask write is part of the top-half ISR-ack gate; the body must not contain `await`, channel operations or allocation (compile-time `E3000`-range check); maximum body `< 1 us` in `$realtime` |
| `$latch_push` | **`SYNC-GATE`** | Atomic `__pipeline__` slot commit |
| `page_migrate` | `ASYNC` | `$handle[MigrateResult]`; cohere-ordered |

---

# 11. MULTI-SCALE ROUTINE FRAMES, CHANNELS, LATCHES & REORDER BUFFERS

To support Go-style concurrency alongside microprocessor-style execution at zero abstraction cost, the type system natively exposes five first-class runtime container/descriptor primitives:

## 11.1. Routine Context Descriptors (`$routine_frame`, `$micro_frame`, `$nano_reg_ctx`)

| Descriptor Type      | Size                              | `$vmem` Tier Placement        | Contents                                                                                                      |
| :------------------- | :-------------------------------- | :---------------------------- | :------------------------------------------------------------------------------------------------------------ |
| **`$routine_frame`** | `2 KB - 8 KB` (dynamic)           | `$tier2_dram`                 | Saved GPR/FPU callee registers, stack base/limit pointers, panic unwind landing pad, `$worker_pool` backlink. |
| **`$micro_frame`**   | `128 B - 512 B` (fixed `$struct`) | `$tier0_cache` / `$tier1_vram` (alias `$tier1_hbm`) | Compact 16-bit `$tny-ptr` continuation state ID, live local variables, `$chan` wait node.                     |
| **`$nano_reg_ctx`**  | `64 B` (1 cache line / reg file)  | Hardware GPR / SIMD regs      | Immediate operands, predicate mask bits (`k0-k7`), and 64-bit return slot; zero heap allocation.              |

## 11.2. Typed Lock-Free Channels (`$chan[T]`) & Worker Pools (`$worker_pool`)

```vetra
# Unbuffered synchronous rendezvous channel (cap: 0)
$var: $chan[Signal, cap: 0] sync_handoff;

# Bounded cache-aligned MPMC ring channel in $vmem
$var: $chan[TaskPacket, cap: 8192] task_ring;

# Elastic M:N:K multi-scale worker pool descriptor
$worker_pool: "compute_swarm_pool" {
    $hyperthreads: 16;                 # Physical SMT threads pinned via @smt_affinity
    $os_threads: 8;                    # Underlying OS worker threads (M)
    $routine_cap: 500_000;             # Max live $routine / $micro_routine contexts
    $nano_ring_depth: 4096;            # Per-core $p0 nano-routine ring buffer
}
```

## 11.3. Hardware-Style Pipeline Latches (`$latch`) & Reorder Buffer (`$rob`)

- **`$latch[STAGE_A_STAGE_B]`**: Clocked/triggered double-buffered register container (`IF_ID`, `ID_EX`, `EX_MEM`, `MEM_WB`) holding instruction word, valid/bubble bit, branch prediction epoch, and forwarding tags.
- **`$rob[T, capacity: N]`**: Circular superscalar Reorder Buffer backed by `$vmem.$tier0_cache` allocating sequence IDs (`rob_idx`) at dispatch, tracking out-of-order completion flags (`completed = true`), and retiring contiguous committed entries strictly in program order (squashing speculative faults instantaneously).

```vetra
$latch[IF_ID]: "fe_latch" {
    $pc: uint64;
    $instr_word: uint64;
    $pred_taken: bool;
    $valid: bool;
    $bubble_injected: bool;
}

$rob[ExecResult, capacity: 128]: "ooo_commit_rob" {
    $head_idx: atomic[uint32];
    $tail_idx: atomic[uint32];
    $commit_width: 8;
    $flush_on_mispredict: true;
}
```

---

# 12. DECORATING CONTAINERS & BUFFERS VIA `$@` (`$std::routines`)

Plain containers (`$arr`, `$buf`, `$list`, `$queue`, `$dict`) can be upgraded transparently at declaration or usage sites by stacking `$@` decorators from `$std::routines` (`BoundedMpmcChanRing`, `ChaseLevWorkStealingDeque`, `CachePaddedWorkerSlotArray`, `SuperscalarReorderBuffer`), preserving `$borrow_checker` ownership while enabling multi-worker lock-free access.

## 12.1 Decorator Selection Table

| Decorator | Container it upgrades | Guarantee added | Execution class of the operations | Pick when |
| :--- | :--- | :--- | :--- | :--- |
| `BoundedMpmcChanRing` | `$queue`, `$buf` ring | bounded multi-producer multi-consumer FIFO; full = `try_push` returns `false`, `push` parks only the calling routine | ASYNC (a parked push completes via `$intr`) | many routines feed many workers; back-pressure wanted |
| `ChaseLevWorkStealingDeque` | `$list`/`$arr` used as a task deque | owner pushes/pops the bottom lock-free; thieves steal the top | COMPUTE (steal races resolve by one atomic compare-exchange) | fork-join work pools |
| `CachePaddedWorkerSlotArray` | `Arr[T:N]` of per-worker counters/slots | each slot padded to `align` bytes (cache line 64 on x86-64, 128 on Apple/POWER-class) so workers never false-share | COMPUTE | per-worker statistics, per-core accumulators |
| `SuperscalarReorderBuffer` | `$buf` of in-flight records | out-of-order completion, in-order retirement of up to `$commit_width` entries (Section 11) | COMPUTE | emulating or scheduling pipelined units |

Rules: (1) decorators stack bottom-up (the one nearest the declaration is applied first, as in [`containers-and-constants.md`](containers-and-constants.md) Section 12.2); (2) the decorated declaration keeps its owner (`$own`) and its borrow rules: lending a `&` view of a ring never exposes the producer/consumer cursors; (3) a decorator that cannot be satisfied for the element type (non-`$sync` element across threads, element wider than the slot) is a compile-time error, never a silent downgrade; (4) decoration changes only synchronization and layout, not element semantics, so removing a decorator from single-threaded code never changes results.

```vetra
$struct: TaskPacket { $field: u64 id; $field: u32 priority; }

$@ BoundedMpmcChanRing(capacity <- 1024)
$own $queue[TaskPacket] ingress <- $queue:new();

$@ CachePaddedWorkerSlotArray(align <- 64)
$own Arr[u64:16] processed_per_worker;

$async $fn:"submit"(TaskPacket t) -> $handle[Result[$void, ChanError]] {
    # ASYNC: parks only this routine when the ring is full.
    $ret ingress.push(t);
}
```

> **PENDING CONVENTION (R2-A2-12)**: the four decorator names are specified in [`std-routines-library.md`](../std/core/std-routines-library.md); the exact `ChanError` type returned by a decorated `push` and the 128-byte alignment choice on non-x86 targets are proposals pending that library's registry rows.

---

# 12A. FORMAL BUFFER, REGISTER & TIERED `$vmem` LIFECYCLE STATE MACHINE (`$stmac`)

Every hardware-bound buffer, register bank, and container slab managed by the Vetra memory controller obeys a deterministic `$stmac` where each state is explicitly modeled as an individual `$struct: $state_*`:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_buf_unallocated { $requested_bytes: u64; $alignment: u16; }
$struct: $state_buf_reserved    { $vmem_base: u64; $tier_id: u8; $numa_node: u8; }
$struct: $state_buf_pinned      { $phys_pfn: u64; $dma_iova: u64; $reg_bank_mask: u16; }
$struct: $state_buf_streaming   { $head_idx: u64; $tail_idx: u64; $simd_width: u16; }
$struct: $state_buf_migrating   { $src_tier: u8; $dst_tier: u8; $pages_copied: u32; }
$struct: $state_buf_reclaimed   { $zeroized: bool; $epoch_retired: u64; }

$stmac: ($name <- "hardware_buffer_tier_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_buf_unallocated, $struct:$state_buf_reserved, $struct:$state_buf_pinned, $struct:$state_buf_streaming, $struct:$state_buf_migrating, $struct:$state_buf_reclaimed];
    $init: $struct:$state_buf_unallocated;
    # terminal state: $state_buf_reclaimed (no outgoing transitions; entry action runs on arrival)

    $transition: (from: $state_buf_unallocated, to: $state_buf_reserved, on: $ev_reserve, if: $requested_bytes > 0, out: reserve_vmem_slab());
    $transition: (from: $state_buf_reserved, to: $state_buf_pinned, on: $ev_pin, out: lock_physical_pages());
    $transition: (from: $state_buf_reserved, to: $state_buf_reclaimed, on: $ev_free, out: scrub_and_release_tlb());
    $transition: (from: $state_buf_pinned, to: $state_buf_streaming, on: $ev_stream_start);
    $transition: (from: $state_buf_pinned, to: $state_buf_migrating, on: $ev_tier_migrate);
    $transition: (from: $state_buf_pinned, to: $state_buf_reserved, on: $ev_unpin);
    $transition: (from: $state_buf_streaming, to: $state_buf_migrating, on: $ev_tier_migrate);
    $transition: (from: $state_buf_streaming, to: $state_buf_pinned, on: $ev_stream_stop);
    $transition: (from: $state_buf_migrating, to: $state_buf_pinned, on: $ev_migrate_done, if: $pages_copied > 0);
}

# Zero-Copy Register Spill & DMA Ring Transfer Pipeline
$pl: ($name <- "register_dma_ring_pipeline"; $threading <- SIME; $pipelining <- serial; $issue_width <- 4) {
    $tc: "dma_ring_tc_governor";
    $stage: "IF"  <- $nano_routine:"read_ring_head_ptr"()      |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"validate_bounds_tag"()     |> $latch[ID_EX];
    $stage: "EX"  <- $pico_routine:"simd_pack_reg_lanes"()     |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"submit_io_uring_dma"()    |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"advance_ring_tail_commit"();
}
```

### Canonical `Origin` Deduplication & `±Delta` Storage Across All Containers & Types

Every buffer, register bank, array (`$arr`, `$buf`), dynamic collection (`$list`, `$dict`, `$tuple`, `$set`), and user `$struct` keeps its **own distinct, independent logical `$vmem` address**, while [`__vetragot__`](dunder-variables-and-special-identifiers.md) (`memory-safety.md`) automatically deduplicates identical values into a **single shared physical `Origin`** and encodes similar values as **`Origin ± delta`** across `$tier0_cache` (CPU/GPU cache), `$tier1_vram` (GPU VRAM), `$tier2_dram` (Host RAM), `$tier3_cxl`, `$tier4_zram`, and `$tier5_storage` (NVMe Storage)—executing atomic Copy-on-Write / Re-Delta updates on writes so sibling containers/variables never alias or break.


---

# 13. TYPE ALIASES, NOMINAL NEWTYPES, UNIONS, NEVER TYPE & PAYLOAD ENUMS (`GAP-CONV-12`, `GAP-SD-02`)

## 13.1. Transparent Type Aliases (`$type`)
- **Syntax**: `$type: Alias = Target;` (or generic `$type: StringMap[V] = $dict[str, V];`).
- **Semantics**: `Alias` is **transparently identical** to `Target`—values of `Alias` and `Target` are freely interchangeable without casting, and `$typeid(Alias) == $typeid(Target)`.
- **Rules & Error Codes**:
  1. Recursive/cyclic `$type` definitions without indirection (e.g., `$type: Bad = (Bad, int32);`) are rejected at compile time with `E1000`-range `CyclicTypeAlias`.
  2. Generic parameters on `$type` are not checked for trait bounds until instantiation unless explicit constraints are attached.

## 13.2. Nominal Newtypes (`$newtype` / Tuple `$struct`)
- **Syntax**: `$newtype: Meter = float64;` or single-field tuple struct `$struct: Meter(float64);` (with optional `$derive(Eq, Ord, Hash, Copy)`).
- **Semantics**: Creates a **distinct nominal type** with **zero runtime overhead** (ABI-identical to the wrapped inner type).
- **Rules & Error Codes**:
  1. Implicit coercion between `Meter`, `Second`, and `float64` is forbidden (`E1000`-range `TypeMismatch`), preventing unit/domain confusion at compile time.
  2. Construction uses `Meter(12.5)` and unwrapping uses `.0` (or pattern matching `let Meter(v) <- m;`).

## 13.3. C-ABI Untagged `$union` (Unsafe-Gated Reads)
- **Syntax**: `$union: Name { FieldType1 f1; FieldType2 f2; ... }` (with optional `$@ repr(C)`).
- **Layout**: All fields share byte offset `0`; `sizeof(Name) == max(sizeof(f_i))` rounded up to `alignof(Name) == max(alignof(f_i))`.
- **Safety & Error Codes**:
  1. Field **writes** to `Copy` fields are safe; **reading** any `$union` field requires an explicit `$unsafe { ... }` block because the compiler does not track the active variant. Reading a `$union` field outside `$unsafe` triggers `E2000`-range `UnsafeUnionFieldAccess`.
  2. Non-`Copy` types with `$drop` destructors cannot be stored directly in a `$union` unless wrapped in `$ManuallyDrop[T]` (`E1000`-range).

## 13.4. Diverging Never Type (`!` / `$never`)
- **Syntax**: `!` (shorthand) or `$never` (canonical sigil).
- **Semantics**: The uninhabited bottom type ($\bot$) representing computations that never return normally (`$panic(...)`, `process::exit(...)`, infinite `loop {}` without `break`, or `return`/`break`/`continue` expressions).
- **Rules & Error Codes**:
  1. `!` coerces implicitly to **any** type `T`, enabling `$var: int32 x <- match opt { Some(v) => v, None => $panic("missing") };`.
  2. Attempting to construct or allocate a value of type `!` directly, or storing it in a non-diverging field without uninhabited enum optimization, is rejected (`E1000`-range).

## 13.5. Data-Carrying `$enum` Payloads & `ErrorKind` / `kind()` Pairing (`GAP-SD-02`)
Vetra formally supports **two** complementary `$enum` error/variant patterns:
1. **Algebraic Data-Carrying `$enum` Variants (`Variant(T)` / `Variant { ... }`)**:
   - Variants may carry tuple payloads `Timeout(uint64)` or struct payloads `InvalidHeader { str field; uint16 code; }` alongside unit variants `Closed`.
   - Represented as a tagged union (discriminant + aligned payload); `match` / `if let` must be exhaustive (`E1000`-range `NonExhaustiveMatch`).
2. **C-ABI `u16` Code `$enum` + Paired `$struct` with `.kind()`**:
   - Used across `$std::db`, `$std::file`, `$std::net`, and `$std::crypto` where fixed `u16` error codes and flat ABI structs are required:
     - Define `$enum: FooErrorKind : uint16 { NotFound = 1, Timeout = 2, ... }`.
     - Define `$struct: FooError { FooErrorKind kind; uint16 code; str message; }` with `$mtd: kind() -> FooErrorKind { $ret $cslf.kind; }`.

```vetra
# 1. Transparent type alias & nominal newtype
$type: ByteSlice = &[uint8];
$newtype: Milliseconds = uint64;
$newtype: Seconds      = uint64;

# 2. C-ABI untagged $union (unsafe-gated field reads)
$union: RegisterWord {
    uint64 raw;
    float64 f64_view;
    Arr[uint8:8] bytes;
}

# 3. Data-carrying $enum (GAP-SD-02)
@error_band("E60040..E60059")
$enum: TransportError {
    TimedOut(Milliseconds),
    ProtocolFault { uint16 code; str detail; },
    Disconnected
}

# 4. Paired u16 $enum + $struct with kind() (GAP-SD-02)
@error_band("E60060..E60079")
$enum: StorageErrorKind : uint16 {
    NotFound   = 60061,
    Permission = 60062,
    Corrupted  = 60063
}

$struct: StorageError {
    StorageErrorKind _kind;
    str message;
    $mtd: kind() -> StorageErrorKind { $ret $cslf._kind; }
}

# 5. Diverging never type (!) / $never
$fn: "abort_with"(str msg) -> ! {
    $panic(msg);
}

$fn: "decode_and_check"(RegisterWord w, Option[uint64] limit) -> uint64 {
    $var: uint64 max_val <- match (limit) {
        Option::Some(v) => v,
        Option::None    => abort_with("limit required"),  # ! coerces to uint64
    };
    $var: uint64 bits <- $unsafe { w.raw };               # $union read inside $unsafe
    $ret if (bits > max_val) { max_val } else { bits };
}
```

## 13.6. Derives, Layout & Niche Rules for Aliases, Newtypes, Unions, Enums

| Item | Rule |
| :--- | :--- |
| `$derive(...)` | Accepted traits: `Eq`, `Ord`, `Hash`, `Copy`, `Clone`, `Default`, `Debug`, `Display` (newtypes only, forwards to the inner type), `Add`/`Sub`/`Mul`/`Div` (arithmetic newtypes: the result stays the newtype), `Serialize`/`Deserialize` (see [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md)); an unknown trait is `E1000`-range |
| Newtype layout | Exactly the inner type's size, alignment, ABI and niche; `@repr(transparent)` is implicit |
| `$union` layout | `@repr(C)`: all fields at offset `0`; size = max field size rounded to the max alignment; padding bytes are unspecified; `@repr(packed)` allowed |
| Payload `$enum` layout | Tag (smallest unsigned integer that holds the variant count, `uint8` up to 256 variants) + payload union aligned to the largest variant; **niche optimization**: `Option[&T]`, `Option[$own Box[T]]`, `Option[NonZero*]` and enums with a forbidden bit pattern in a payload field reuse that pattern for the tag, so `sizeof(Option[&T]) == sizeof(&T)` |
| C-ABI `u16` code `$enum` | `@repr(uint16)` fixed; discriminants are the declared absolute codes (error enums: the `@error_band` code) |
| `!` / `$never` | Zero-sized; a function returning `!` has no return path in the generated code; `match` arms of type `!` are removed from exhaustiveness bookkeeping |
| `$typeid(T)` | 64-bit stable hash of the fully-qualified type (equals `TypeInfo.hash_id`, oop §9.3; the 128-bit `type_hash128` of `$std::concepts` is a separate opt-in widening; resolved R2 audit: 64-bit is authoritative); two aliases of one type share the id, two newtypes of one inner type do not |

```vetra
$newtype: Pixels = uint32 { $derive(Eq, Ord, Hash, Copy, Add, Sub) };

$fn:"layout_probe"() -> void {
    assert_eq($sizeof(Pixels), 4);
    assert_eq($sizeof(Option[&uint32]), 8);                # niche: no extra tag word
    assert_true($typeid(Pixels) !== $typeid(uint32));      # distinct nominal type
}
```

---

# 14. TYPE CONVERSIONS, MEMORY LAYOUT, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 14.1 Conversion Forms

| Form | Meaning | Failure / semantics |
| :--- | :--- | :--- |
| Implicit | Only the **lossless widening set** below; everywhere else a compile-time type error (`E1042`, implicit narrowing, `E1000`-range) | none |
| `T::from(x)` | Lossless conversion defined by a `From` implementation (never fails) | compile-time rejection if not lossless |
| `T::try_from(x) -> Result[T, TryFromError]` | Range-checked conversion | `Err` carries the offending value and the target range |
| `(T)x` / `x as T` | Explicit cast: integer→integer **wraps** (modulo `2^W`, sign-extends from signed sources), float→integer **saturates** (`NaN → 0`), integer→float rounds to nearest-even, float→float rounds to nearest-even (overflow → `inf`), `char32`→integer exact, integer→`char32` only via `from_u32` | never UB; `$overflow_checks` does **not** trap casts (use `try_from` for checked) |
| `$std::cast::checked` / `saturating` / `wrapping` | Library cast with an explicit policy | `Option`/clamped/wrapped |
| `bit_cast[T](x)` | Reinterpret bits between same-size types (`float32`↔`uint32`, `Arr[uint8:4]`↔`uint32`) | size mismatch is a compile-time error |

Lossless implicit widening set: `intN → intM` (`M > N`), `uintN → uintM` (`M > N`), `uintN → intM` (`M > N`), `intN → floatM` and `uintN → floatM` when every value of the source is exactly representable (`int8`/`uint8` → `float16`, `int16`/`uint16` → `float32`, `int32`/`uint32` → `float64`, `int64`/`uint64` → `float128`), `floatN → floatM` (`M > N` in both exponent and mantissa width), `float` → `cmplx-float` of the same width, `$own str` → `&str`, `Arr[T:N]` → `&[T]`, `&mut T` → `&T`, `T` → `Option[T]` is **not** implicit (write `Some(x)`). Mixing signed and unsigned operands of the same width, or any narrowing, is explicit. Arithmetic on mixed implicit-widened operands is performed at the wider type; comparisons between signed and unsigned of different widths are exact (never wrap-then-compare). `bool` has no numeric conversion: use `if`/`select` or `(uint8)(b)` which is exactly `0`/`1`.

Conversion matrix (row = source, column = target; `I` implicit, `E` explicit cast, `T` `try_from`, `-` not allowed):

| From \ To | `intN` (wider) | `intN` (narrower) | `uintN` | `floatM` | `char32` | `bool` | `str` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `int` | I | E / T | T (E wraps) | I (exact) / E | T (`from_u32`) | - | `to_string` |
| `uint` | I | E / T | I (wider) / T | I (exact) / E | T | - | `to_string` |
| `float` | - | E (saturating) / T | E (saturating) / T | I (widening) / E | - | - | `to_string` |
| `char32` | - | E | E | - | - | - | `encode_utf8` |
| `bool` | - | E | E (`0`/`1`) | - | - | - | `to_string` |
| `str` | - | `parse` | `parse` | `parse` | `chars().next()` | `parse` | - |

## 14.2 Cross-Language Scalar, Register & Buffer Comparison

| Concept | Vetra | C (C23) | C++ (C++23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Fixed-width integers | `int4`..`int8k`, `uint4`..`uint16k` | `int8_t`..`int64_t`, `_BitInt(N)` | `std::int8_t`..`uint64_t` | Arbitrary-precision `int` | `i8`..`i128`, `u8`..`u128` | `byte`..`long`, `BigInteger` |
| Micro-floats & extended floats | `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`..`float16k` (bf16/E5M2: `PENDING R2-A6-07`) | `float`, `double`, `_Float16`, `_Float128` | `std::float16_t`..`float128_t`, `bfloat16_t` | `float` (64-bit) | `f32`, `f64` (`f16`/`f128` nightly) | `float`, `double` |
| Complex numbers | `cmplx-int*`, `cmplx-float*` | `_Complex` | `std::complex<T>` | `complex` (f64) | `num_complex::Complex` | library |
| Bitfields / HW registers | `REG[size]` (`$reg`) | `struct { unsigned x:4; }` | `std::bitset<N>` | `int` bitmasks | `bitflags!` / packed structs | `BitSet` |
| Streaming buffers | `BUF[topology:dtype:size]` (9 topologies) | ring buffer (manual) | `boost::circular_buffer` | `collections.deque(maxlen=N)` | `VecDeque` / ringbuf | `ArrayBlockingQueue` |
| Compressed pointers | `$tny-ptr` | pointer compression (JVM/V8) | offset_ptr | N/A | `NonZeroU32` index | CompressedOops |
| Type alias / Newtype | `$type` / `$newtype` | `typedef` | `using` | `type` / `NewType` | `type` / tuple `struct` | None |
| Untagged union / Never | `$union` (`$unsafe` read) / `!` (`$never`) | `union` / `_Noreturn` | `union` / `[[noreturn]]` | `NoReturn` / `Never` | `union` / `!` | None |
| Payload `$enum` | `$enum` `Variant(T)` & `u16`+`$struct` | tagged `struct`+`union` | `std::variant` | `Union` / `@dataclass` | `enum` `Variant(T)` | `sealed interface` + `record` |
| Integer overflow | trap in `$dev` / wrap in `$release`; `checked_*`/`wrapping_*`/`saturating_*` | UB (signed) / wrap (unsigned) | same as C | none (bignum) | panic (debug) / wrap (release); same method families | wrap; `Math.*Exact` throws |
| Float→int cast | saturating, `NaN → 0` | UB if out of range | UB if out of range | `int()` raises on `inf`/`nan` | saturating (`as`) | saturating (JLS) |
| Division by zero | integer trap; float `±inf`/`NaN` | UB / IEEE | UB / IEEE | `ZeroDivisionError` | panic / IEEE | `ArithmeticException` / IEEE |

## 14.3 Migration Tables: Upstream Numeric API → Vetra

| Upstream | Vetra |
| :--- | :--- |
| C `<stdint.h>` `INT32_MAX`, `UINT64_MAX`, `<limits.h>` | `int32::MAX`, `uint64::MAX`, bounds in [`containers-and-constants.md`](containers-and-constants.md) §3.2 |
| C `__builtin_popcount`, `clz`, `ctz`, `bswap`, `rotl` | `count_ones`, `leading_zeros`, `trailing_zeros`, `swap_bytes`, `rotate_left` |
| C `__builtin_add_overflow` / `<stdckdint.h>` `ckd_add` | `overflowing_add` / `checked_add` |
| C `fenv.h` `fesetround`, `fetestexcept` | `$fenv` modes and flags |
| C `math.h` `nextafter`, `fma`, `copysign`, `frexp`, `ldexp` | `next_up`/`next_down`, `mul_add`, `copysign`, `frexp`, `ldexp` in `$std::math` |
| C++ `<bit>` `std::popcount`, `bit_width`, `rotl`, `countl_zero`, `bit_cast`, `byteswap` | `count_ones`, `bit_width`, `rotate_left`, `leading_zeros`, `bit_cast[T]`, `swap_bytes` |
| C++ `<numeric>` `std::gcd`, `lcm`, `midpoint`, `std::add_sat` | `/*`, `*/`, `midpoint`, `saturating_add` |
| C++ `std::numeric_limits<T>` | `T::MIN`, `T::MAX`, `T::EPSILON`, `T::DIGITS`, `T::MAX_EXP` |
| Java `Integer.bitCount`, `numberOfLeadingZeros`, `rotateLeft`, `reverse`, `Math.floorDiv`, `floorMod`, `addExact`, `toIntExact`, `Long.compareUnsigned` | `count_ones`, `leading_zeros`, `rotate_left`, `reverse_bits`, `//`/`%`, `checked_add`, `try_from`, unsigned types |
| Java `BigInteger`/`BigDecimal` | `int1k`..`int8k` (fixed width), arbitrary-precision `$std::math::BigInt`/`BigDecimal` for unbounded values |
| Python `int.bit_length`, `to_bytes`, `from_bytes`, `pow(b, e, m)`, `math.isqrt`, `math.gcd`, `float.hex`, `float.is_integer` | `bit_width`, `to_be_bytes`, `from_be_bytes`, `mod_pow`, `isqrt`, `/*`, `to_hex_float`, `fract() == 0.0` |
| Rust `i32::checked_add`, `wrapping_mul`, `saturating_sub`, `rem_euclid`, `leading_zeros`, `to_le_bytes`, `f64::total_cmp`, `to_bits` | identical names in Section 1 §7/§8 |

## 14.4 Edge Cases, Performance & Testing Guidance
- **Micro-Float Saturation (`float4`, `float8` E4M3)**: `float8-4e3m` (OCP E4M3) has no `Inf` representation (saturates in quantization kernels or encodes `NaN` at `0x7F`/`0xFF`); IEEE-style `Inf`/`NaN` preservation applies to `float16` and wider and to the proposed E5M2 spelling (`R2-A6-07`).
- **`$tny-ptr` Bounds**: Tiny pointers encode offsets relative to an arena base in `$vmem`; exceeding the arena span traps at compile/runtime rather than wrapping silently.
- **Sub-byte arithmetic**: `int4` overflow policy applies at 4 bits (`int4::MAX + 1` traps/wraps to `-8`/saturates to `7` per family), not at the widened register width.
- **Signed zero & NaN keys**: `-0.0 == +0.0` (similar) but `-0.0 !== +0.0`; floats are not `Hash`/`Ord` keys unless wrapped in `OrderedFloat` (uses `total_cmp`).
- **Buffer Overflow/Underflow Semantics**: Bounded `BUF[FIFO:N]` / `LIFO` / `SISO` return `bool` / `Result` on non-blocking `try_push`/`try_pop` and trap or overwrite-oldest only when configured with `$ring_overwrite: true` (§5.4 for the full policy set).
- **Alignment**: unaligned loads of `>= 16`-byte scalars through raw pointers require `@unaligned` access or `read_unaligned`; plain dereference of a misaligned pointer is a trap (`E5000`-range) on strict-alignment targets and a performance hazard (`2x`-`10x`) elsewhere.
- **Testing**: Test `int4`/`uint4` packing boundaries, multi-limb carry/borrow at 64/128/256/512-bit boundaries, all 9 `$buf` topologies under concurrent producers/consumers, `$tny-ptr` arena boundary checks, `checked_*`/`wrapping_*`/`saturating_*` at `MIN`/`MAX`, float→int saturation and `NaN → 0`, and every cell of the conversion matrix.

```vetra
$test: "cast_and_overflow_policies" {
    assert_eq(300 as uint8, 44);                              # wraps modulo 256
    assert_eq(-1.0e20 as int32, int32::MIN);                  # saturates
    assert_eq(f64::NAN as int32, 0);
    assert_true(uint8::try_from(300).is_err());
    assert_eq(uint8::MAX.saturating_add(1), 255);
    assert_eq(uint8::MAX.wrapping_add(1), 0);
    assert_true(int32::MAX.checked_add(1).is_none());
    assert_eq(int4::MAX.saturating_add(1), 7);
    assert_eq((-7).rem_euclid(3), 2);
    assert_eq((-7) // 2, -4);
}

$bench: "popcount_u512_block"(iterations: 1_000_000, warmup: 10_000) {
    $var: uint512 x <- (uint512)0xDEADBEEF_CAFEBABE <&s 200;
    black_box(x.count_ones());
}
```

## 14.5 Cross-Links
- Constants & literals matrix: [`containers-and-constants.md`](containers-and-constants.md)
- Strings, characters & Unicode: [`strings-and-encoding.md`](strings-and-encoding.md)
- Operators & assignment forms: [`operations.md`](operations.md), [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
- Memory ops & safe casting: [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md)
- Collections & data structures: [`collections-and-data-structures.md`](collections-and-data-structures.md)
- Error codes (`E1042`, `E6001`–`E6007`, `E8300`-band): [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype layout.** `$cmplx`, `$byte`, `$frac`, `$decimal`, `$str` and `$stack` are specified by [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md) and [`stack-container-and-operations.md`](stack-container-and-operations.md); summary of layout and dynamic allocation rules (empty never allocates, geometric growth, owned vs borrowed, `$vmem` elastic and SoA storage) in `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9. Where this file omits or differs, those files win until the owner decides.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

> **RESOLVED (owner decision 2026-11-19): size table gaps.** The size and alignment table above omits `byte16`..`byte1k` (width / 8 bytes), `$frac($_dtype)` (1-bit packed `sign` + two unsigned `$_dtype` fields), `$decimal($_esize, $_msize)` (1-bit `sign` + nibble-packed `exp` and `mantissa`), `$str` (`{ data_ptr, length, capacity, encoding }`, 32 bytes padded) and `$stack` (32-byte header). `cmplx-T` alignment `alignof(T)` agrees with the complex spec.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype and container memory rules.** Per [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md) (§5 and §6, with the added rows for `$frac`, `$decimal`, `str16`/`str32` and `$stack`) and `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9: empty values never allocate (`capacity == 0`); owned growth is geometric (`str` from `16` bytes, `$list` from `8`, `$stack` `max(capacity * 2, top + additional)`); borrowed views and slices are zero-allocation `$vmem` descriptors; `$cmplx`, `$frac`, record collections store as SoA columns; `$secret` data is never compressed or deduplicated (`ERR_VMEM_POLICY_VIOLATION`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.


---

## `$vmem` Compression Rules (add-only, 2026-11-20)

Compression of dtypes and containers is a **property of a segment**, chosen by one deterministic selection policy of the VVM compression engine, never a property of the type ([`../platform/vvm/16-compression-engine-scope-and-layering.md`](../platform/vvm/16-compression-engine-scope-and-layering.md), [`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Sections 5 to 7). Rules: elastic widths and fixed-width exceptions of this document are unchanged; `$secret` data is never compressed; handles, pointers, `$ref`, `$tny-ptr`, `$vpage`, registers, translation tables and live rings are never compressed; padding bytes are never stored in a frame; the parametric family keeps its fixed element widths and uses lossless packers unless the allocation declares a lossy tier (declaration spelling **PENDING owner confirmation**, [`../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md`](../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md) Section 1); the byte-level frame and codec formats are in [`../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md).
