# VETRA x86-64 PHASE-0 CONVERSION TABLE: `std/math`, `std/ml-dl` & `adv-math-calc` (GROUP D, 80 DOCUMENTS)

- **NOTE**: x86-64-only conversion table for every document of [`../../std/math/`](../../std/math/std-math-library.md) (17), [`../../std/ml-dl/`](../../std/ml-dl/std-ml-library.md) (15) and [`../../adv-math-calc/`](../../adv-math-calc/calculus/grad/gradient-tree-container.md) (48: 23 tree containers, 23 catalogs, 2 supporting documents). It deepens the multi-architecture table [`../vetra-bootstrap-tables-std-math-mldl.md`](../vetra-bootstrap-tables-std-math-mldl.md) for x86-64 only and does not copy its other columns. Index: [`0-index.md`](0-index.md); language-construct table: [`1-seed-contract.md`](1-seed-contract.md).
- **NOTE (phase 0)**: phase 0 is the Stage-0 assembly host compiler plus `Vetra-0` ([`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) §3, §15, §16). `Vetra-0` has no floating point (§2.2), so NONE of the 80 rows has a phase-0 presence; every row says so and names the smallest x86-64 primitive its first use needs. Platform baseline: [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) (register roles §1.1, syscalls §2.1.1, AVX-512/AMX §5, memory model §6).
- **NOTE (PROVISIONAL)**: the 48 `adv-math-calc` rows (numbers 33-80) are PROVISIONAL. That tree is owner-managed and locked (another session is editing it); it was read, never modified, and the rows are revised when the owner unlocks it. Gap G6 lists inconsistencies already visible in it.
- **NOTE (conventions)**: `$xxx` syntax; Apache-2.0; assembly only in `asm` fences (Intel syntax, `#` comments, GNU `as --64`); the snippets of Section 5 were assembled and, where the host CPU allows, executed against C references (bignum, reductions, CRC32C, perfect-hash lookup, FNV-1a, wide multiply, Horner, VNNI dot). Snippet 11 (vector `exp`/`log`/`sin`/`cos`) was executed at three widths against 90-digit references. Snippets 12 and 13 (AVX-512 and AVX2 GEMM micro-kernels, INT8 VNNI dequantizing dot, INT4 unpack and magic-number dequantization) were executed against scalar references, bit-exact (integer and `fmaf`-ordered float contracts). Snippet 14 (`erf`, `erfc`, `sinpi`, `cospi`, `tgamma`, `lgamma` and the exact IEEE kernels `fma`, `frexp`, `ldexp`, `nextafter`, `fmod`, `remainder`) was executed against 140-digit references and bit-compared with glibc. The AMX and BF16 snippets (this host has no AMX or AVX512_BF16) were assembled only. Error names reuse `ERR_BOOT_001..016` or the library enums quoted from each spec; nothing new is invented.

## Table of Contents

- 1. [Gates and the numeric contract](#1-gates-and-the-x86-64-numeric-contract)
- 2. [Seed subset](#2-seed-subset)
- 3. [Conversion tables](#3-conversion-tables)
- 4. [x86-64 facts behind the columns](#4-x86-64-facts-behind-the-columns)
- 5. [Seed snippets](#5-seed-snippets)
- 6. [Verification and pure-Vetra gate](#6-verification-and-pure-vetra-gate)
- 7. [Gap list and inconsistencies](#7-gap-list-and-inconsistencies)
- 8. [Coverage check](#8-coverage-check)

---

# 1. Gates and the x86-64 numeric contract

## 1.1 Feature gates named in the tables

A gate is the CPUID bit **and**, for vector and tile state, the `XCR0` bits read with `XGETBV` ([`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) §5.1, [`1-seed-contract.md`](1-seed-contract.md) §4). Snippet 2 computes the mask once; gated kernels are selected by a table of function pointers filled at start-up.

| Gate name | CPUID bit | OS state (`XCR0`) | Used by |
| :--- | :--- | :--- | :--- |
| SSE2 (baseline) | leaf 1, EDX bit 26 (always present on x86-64) | none | every scalar kernel, all fallbacks |
| SSSE3 / SSE4.1 / SSE4.2 | leaf 1, ECX bits 9 / 19 / 20 | none | `pshufb`, `roundsd`, `crc32` |
| POPCNT / PCLMULQDQ / AES-NI / F16C / MOVBE | leaf 1, ECX bits 23 / 1 / 25 / 29 / 22 | none (F16C needs AVX state) | combinatorics, AEAD, FP16 conversion, big-endian import |
| FMA3 | leaf 1, ECX bit 12 | bits 1,2 | explicit `fma`, Horner, GEMM |
| AVX2 | leaf 7 sub 0, EBX bit 5 | bits 1,2 | 8 x f32 / 4 x f64 kernels |
| BMI1 / BMI2 / ADX | leaf 7 sub 0, EBX bits 3 / 8 / 19 | none | `tzcnt`, `blsr`, `pdep`, `mulx`, `adcx`, `adox` |
| AVX512F+DQ+BW+VL | leaf 7 sub 0, EBX bits 16, 17, 30, 31 | bits 1,2,5,6,7 | 16 x f32 / 8 x f64 kernels, opmasks |
| AVX512_IFMA | leaf 7 sub 0, EBX bit 21 | bits 1,2,5,6,7 | `vpmadd52luq/huq` big-integer limbs |
| SHA / CLWB / RDSEED | leaf 7 sub 0, EBX bits 29 / 24 / 18 | none | catalog SHA-256, durable slot write, seeding only |
| AVX512_VNNI | leaf 7 sub 0, ECX bit 11 | bits 1,2,5,6,7 | int8/int16 dot products |
| AVX-VNNI (VEX) | leaf 7 sub 1, EAX bit 4 | bits 1,2 | `vpdpwssd` on AVX2-only parts (verify, gap G3) |
| AVX512_BF16 | leaf 7 sub 1, EAX bit 5 | bits 1,2,5,6,7 | `vcvtneps2bf16`, `vdpbf16ps` |
| AMX-BF16 / AMX-TILE / AMX-INT8 | leaf 7 sub 0, EDX bits 22 / 24 / 25 | bits 17,18 plus `arch_prctl(0x1023, 18)` | tile products |
| AMX-FP16 | leaf 7 sub 1, EAX bit 21 | bits 17,18 plus permission | `tdpfp16ps` (verify, gap G3) |
| LZCNT / RDTSCP | leaf 0x80000001, ECX bit 5 / EDX bit 27 | none | `lzcnt`, serialised timestamps |
| CET-IBT | leaf 7 sub 0, EDX bit 20 | OS enabled | `endbr64` at indirect-jump targets |

## 1.2 Numeric contract (applies to every row)

| Topic | x86-64 rule | Where verified |
| :--- | :--- | :--- |
| MXCSR | Value `0x1F80` at every program entry and after every `with_round` scope: round-to-nearest-even, all exceptions masked, FTZ (bit 15) and DAZ (bit 6) clear. `ldmxcsr` then `stmxcsr` read-back (hypervisors may ignore the write). `$fast_math` per kernel is the only way to set FTZ/DAZ. | snippet 1; `Stage 2 == Stage 3` ([bootstrap](../vetra-asm-self-hosting-bootstrap.md) §6.1) |
| x87 absence | No `fld/fstp/fadd/fsin/fcos/f2xm1/fyl2x` and no `fninit`/`emms`. All f32/f64 math is SSE2 scalar or vector. `long double` is unsupported ([arch](../vetra-bootstrap-arch-x86-64.md) §1.1). Reason: x87 rounds intermediates to a 64-bit mantissa (double rounding) and its transcendental instructions are not correctly rounded. | `objdump -d` of every Stage-2 output must contain no x87 opcode (D8-DF escape bytes in code) |
| Canonical NaN | SSE yields the QNaN "floating-point indefinite" `0xFFC00000` (f32) / `0xFFF8000000000000` (f64), sign bit set, for invalid operations. Vetra compares and hashes the canonical `0x7FC00000` / `0x7FF8000000000000` (snippet 5). `MINSD/MAXSD/MINPD/MAXPD` return the SECOND operand when either is NaN, so IEEE `minNum`/`minimum` need explicit fix-ups. | snippet 5 (hardware `0.0/0.0` measured as `0xFFF8000000000000`) |
| FMA contraction | `a*b + c` lowers to `mulsd` then `addsd` (two roundings); a fused `vfmadd*` is emitted only for an explicit `fma`. Without FMA3 hardware the explicit `fma` lowers to an exact software routine so x86-64-v1 and v3 builds agree. | snippet 8; `--mcpu` differential tests |
| Reductions | Fixed tree: logical lane `i mod 8`, lanes accumulate in index order, combine ((L0+L1)+(L2+L3))+((L4+L5)+(L6+L7)); the result is independent of SSE2/AVX2/AVX-512 width and of thread count. Cross-thread combine in rank order, never arrival order. Identity element `+0.0`. | snippet 4 |
| Estimates | `rcpps/rsqrtps/vrcp14ps/vrsqrt14ps` are NOT used in strict mode: their result bits are not architectural (only the error bound is) and differ between implementations: measured on this host `rsqrtps` and `vrsqrt14ps` differ in 96.55 % of the inputs of `[1, 4)`, and still in 42.08 % after one Newton step. Strict `rsqrt` = `sqrtsd` + `divsd` (bit-identical to `1.0/sqrt(x)`, snippet 11). The `<= 1 ulp` cross-ISA bit identity of the math spec holds only for kernels that use no estimate. | snippet 11, gap G2 |
| Vector math kernels | `exp`, `log`, `sin`, `cos` and everything derived from them are fixed operation sequences with fixed coefficient tables (math spec Section 10); scalar, 4-lane and 8-lane forms give identical bits (`0` mismatches in 1.8 M to 2.2 M inputs per function); results are defined for the FUSED profile (explicit `vfmadd*`, exact software `fma` without FMA3), never for contracted `mulsd`+`addsd`. | snippet 11 |
| Conversions | `cvttsd2si` out of range returns the integer indefinite (`0x80000000...`); saturation is explicit code. `roundsd` imm8 selects the rounding explicitly; BF16 conversion is round-to-nearest-even (`vcvtneps2bf16`) or the integer software form. | row 27 test |
| Denormals | Enabled (FTZ/DAZ off). `vdpbf16ps`, `tdpbf16ps`, `tdpfp16ps` do not follow MXCSR and flush denormals, so they are excluded from bit-exact fp32 reductions unless the reference path models the same flush (gap G1). Integer VNNI/AMX int8 paths are exact and allowed. | rows 13, 14, 18, 25, 32 |
| Integer big numbers | 64-bit little-endian limbs; `mulx/adcx/adox` path and `mul/adc` path give identical limbs; `div r64` is used only with `RDX < divisor` (else `#DE`). | snippet 3 |

---

# 2. Seed subset

**Which rows are needed by Stage 0 or Stage 1.** None of the 80. Stage 0 emits integers only; `Vetra-0` forbids floats, arrays other than `$buf`, and strings as a type ([bootstrap](../vetra-asm-self-hosting-bootstrap.md) §2.2). The only seed-level facts these specifications touch are:

- **File and memory primitives** (Linux x86-64): `openat` 257, `read` 0, `write` 1, `close` 3, `mmap` 9, `exit_group` 231 ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1). The catalogs (rows 56-78), the `.v*` tree files (rows 33-55) and model files (row 31) are read with exactly these; `fstat` 5 and `madvise` 28 appear at Stage 2.
- **Integer arithmetic** (`imul`, floored `//` and `%`, [arch](../vetra-bootstrap-arch-x86-64.md) §2.2.3) and **FNV-1a** hashing ([arch](../vetra-bootstrap-arch-x86-64.md) §2.2.5): snippet 7 gives the 32-bit `key32` of row 79 and a 64x64->128 multiply built only from `imul` and shifts. If the Stage-2 compiler source contains float literals, the Stage-1 folder must turn them into IEEE bit patterns with integer arithmetic only; the building block is that multiply (the multi-architecture table assigns this soft-float folder to Stage 1; no row of this file depends on it).
- **Start-up environment** (Stage 2 output programs, not the seed): snippet 1 (MXCSR), snippet 2 (CPU gate), snippet 5 (canonical NaN).

**Lowering order (topological).** Row numbers refer to Section 3; "needs" cites the dependency between specifications.

| Order | Rows | Needs | Why this order |
| :-: | :--- | :--- | :--- |
| L0 | snippets 1, 2, 5 (environment) | nothing | every later kernel assumes MXCSR 0x1F80, a known gate mask and canonical NaN |
| L1 | 1 `std-math`, 2 `std-numerics` | L0 | scalar f32/f64 kernels, BigInt, RNG; members 4-9 and all hashes/seeds use them |
| L2 | 3 umbrella, then 4, 5, 7, 9 | 1, 2 | calculus/limits, combinatorics, geometry (exact predicates), series/special: scalar and fixed-tree kernels |
| L3 | 14 vectors-matrices, 11 decompositions, 12 tensors, 13 polynomials, 15 matrix-tensor umbrella | 1, 2; 11 needs 14; 12 needs 14; 13 needs 1, 2, 11 | GEMM and factorisations are the base of everything numeric above them |
| L4 | 6 diffeq, 8 roots-optimize, 17 transforms, 16 signals, 10 control | 6 and 8 need 11; 16 needs 17; 10 needs 11, 16 | solvers and DSP on top of linear algebra |
| L5 | 79 id-map, 56-78 catalogs, then containers 33-55 in the order: 38 residue, 45 partial-fraction, 41 factor-expand, 42 solve, 43 eigen, 44 matrix, 46 sequence, 47 series, 48-55 transforms, 33 ode, 34 pde, 36 integral, 37 limit, 39 curl, 40 divergence, 35 gradient, then 80 GST | Phase A rows (L1-L4); 51 and 52 need 45 and 38; 35 and 80 before row 24 | trees emit numeric leaves through Phase A kernels; the gradient tree and GST must exist before the `std-dl` autograd registry |
| L6 | 32 quant, 18 ml, 19-23 ml members | L1-L3 (14, 11, 2) | estimators and quantisation on the dense kernels |
| L7 | 24 dl, 25 layers, 26 optimizers, 27 data-amp, 29 domains, 28 distributed, 30 dataloader, 31 model-format | L3, L5 (rows 35, 80), L6 (row 32); 30 needs 27; 31 needs 24 and 32 | autograd needs the rule trees; serialization last |

The same three phases appear in the multi-architecture table ([`../vetra-bootstrap-tables-std-math-mldl.md`](../vetra-bootstrap-tables-std-math-mldl.md) §6.1); the difference is that this file places the rule trees (Phase C) before the `std-dl` autograd registry and splits Phase A into L1-L4 by the dependencies above.

---

# 3. Conversion tables

Columns follow the fixed brief. Execution-class language follows the non-blocking contract ([compilation-engine](../../engines/compilation-engine.md) §15.8, [interpreter-engine](../../engines/interpreter-engine.md) §18.8): a SYNC-GATE is a bounded O(1)-class commit; everything else is COMPUTE or ASYNC; Stage 0 and Stage 1 are seed-synchronous (and none of these rows runs there).

## 3.1 `std/math` (17 specifications)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | [`std-math-library.md`](../../std/math/std-math-library.md) (`$std::math`) | 2 (library). Stage 1 only needs an integer-only float-literal folder, which is not a consumer of this library | none: `Vetra-0` has no floats ([bootstrap](../vetra-asm-self-hosting-bootstrap.md) §2.2). First use needs `vetra_mul64_wide_seed` (snippet 7: 64x64->128 from `imul` and shifts) and `movq` bit moves (snippet 1) | SSE2 scalar `addsd/subsd/mulsd/divsd/sqrtsd` (baseline, no gate); `fma` -> `vfmadd231sd` (FMA3) else exact software fma (128-bit integer product; never `mulsd`+`addsd`); `floor/ceil/trunc/round` -> `roundsd` imm8 (SSE4.1) else integer bit-mask path; sin/cos/exp/log = Vetra polynomial kernels (Horner via `vfmadd213sd`, snippets 8 and 11: Cody-Waite below `2^19`, Payne-Hanek above, interval `[3/4, 3/2)` for `log`, minimax tables of math spec Section 10.5); vector forms AVX2 `vsqrtpd/vfmadd231pd`, AVX-512 `vgetexppd/vgetmantpd/vscalefpd` (all executed, snippet 11); NO x87 (`fsin/fcos/f2xm1`); strict `rsqrt` = `sqrtsd` + `divsd` (spec §8.4, snippet 11); `rsqrt_fast*` start from `rsqrtps`/`vrsqrt14ps` and are not bit-portable (gap G2, measured) | COMPUTE (pure, no `$handle`, no gate); `gemm`, `fft_1d`, large `*_arr` kernels also have `*_async` twins (ASYNC); bound = caller stack, no lock | MXCSR asserted 0x1F80 at entry (snippet 1, FTZ/DAZ clear); the <=1 ulp tier uses only `+ - * / sqrt fma`, so SSE2, AVX2 and AVX-512 builds are bit-identical; NaN results canonicalised by snippet 5 before compare/hash; test: hex-float golden vectors (subnormals, +-0, NaN payloads) hashed with SHA-256 per `--mcpu` level; `rsqrt` is NOT bit-portable across vendors: deterministic mode uses `sqrtsd`+`divsd` Snippet 14: exact `fma`/`frexp`/`ldexp`/`nextafter`/`fmod`/`remainder` kernels, bit-compared with glibc on 3 000 000 pairs each. |
| 2 | [`std-numerics-library.md`](../../std/math/std-numerics-library.md) (`$std::numerics`) | 2 (library); BigInt/Decimal need no seed support | none. Seed-side wide product only via `vetra_mul64_wide_seed` (snippet 7); carries in `Vetra-0` are compare-derived (`a + b < a`) | BigInt limbs = 64-bit little-endian: `mul`/`mulx` (BMI2), `adc/sbb`, dual-chain `adcx/adox` (ADX; snippet 3), `div r64` 128/64 for Knuth D (needs `RDX < divisor` else `#DE`), `shld/shrd`, `lzcnt` (LZCNT) else `bsr`; AVX512_IFMA `vpmadd52luq/vpmadd52huq` for radix-2^52 limbs above ~2048 bits; Complex = interleaved re/im with `vfmaddsub231pd`; Xoshiro256** = `rol` + `imul`; Pcg64 = 128-bit `mul`+`adc`; Philox4x32-10 = 32x32->64 `imul`; `RandomDevice` -> `getrandom` (318), `rdseed` only via its gate, `rdrand` never in seeded paths; `with_round` = `ldmxcsr` RC bits 14:13 and restore | COMPUTE; `ValArray` above 2^22 elements and bulk `fill_async` are ASYNC; no SYNC-GATE owned (spec §0.1) | ADX path, `mul/adc` path and software path must give identical limbs: differential test of snippet 3 (200 000 random vectors incl. all-ones limbs); Philox/PCG/Xoshiro known-answer vectors from the spec; MXCSR RC read back after `with_round` (must be 0x1F80 on exit); canonical NaN before hashing Snippet 14: `erf`, `erfc`, `tgamma`, `lgamma`, `sinpi`, `cospi` kernels executed against 140-digit references (max ulp: `1.19`, `2.69`, `1.67`, `2.52` positive, `1.25`); the normative text is `std-numerics-library.md` Sections 19 and 20. |
| 3 | [`std-advanced-math-library.md`](../../std/math/std-advanced-math-library.md) (`$std::advmath (umbrella, pkg std-advmath)`) | 2 (library umbrella: solver state machine, `CancelToken`, manifest) | none. First use needs only a one-byte cancel flag poll: plain `mov al,[flag]` (TSO acquire) | umbrella dispatch = direct `call rel32` into members 4-9; `CancelToken` = `$atomic[bool]`: poll with plain load, set with `xchg [m],r` (SeqCst store); special-function kernels Horner/Estrin with `vfmadd213sd/pd` (FMA3) and `.rodata` hex-float tables, `vpermpd`/`vpermps` for small in-register tables; continued fractions scalar `divsd`; `*_async` solver forms run on `$tc` workers | COMPUTE for kernels; every long solver has an `*_async` twin (ASYNC); the only gates it can touch are engine-owned (`lock cmpxchg16b` pipeline slot commit) | AdvMathError band E12020..E12039; coefficients stored as hex-float literals so they round-trip exactly; max-ULP bound asserted by `$test` per function; same bits for SSE2 and FMA3 builds only where the spec writes explicit `fma` (otherwise `mulsd`+`addsd`) |
| 4 | [`std-advmath-calculus-limits-library.md`](../../std/math/std-advmath-calculus-limits-library.md) (`$std::advmath::limits, diff, integrate`) | 2 (library) | none. Seed analogue for a first loop: `$while` with `imul` stride (no floats) | Richardson extrapolation and Gauss-Kronrod rules with `vfmadd231sd/pd`; nodes/weights in `.rodata` as hex-floats; user callbacks `call rax` on the caller stack bounded by `SolverTolerance.max_evals`; sums use the fixed 8-lane pairwise tree (snippet 4), never arrival order; step `h` selection `sqrtsd`; vector forms AVX2 `vaddpd/vmulpd` | COMPUTE (bounded by `max_evals`); expensive callbacks via `*_async` (ASYNC, cancellable); no SYNC-GATE | reduction order = logical lane `i mod 8` then ((L0+L1)+(L2+L3))+((L4+L5)+(L6+L7)) on SSE2, AVX2 and AVX-512 alike (differential test of snippet 4 vs a C reference, 20 000 random lengths); CalculusError band E12060..E12079; no FMA contraction unless written |
| 5 | [`std-advmath-combinatorics-prob-library.md`](../../std/math/std-advmath-combinatorics-prob-library.md) (`$std::advmath::combinatorics_prob`) | 2 (library) | none. First use: `imul` + `jo` overflow test for factorial/binomial (the seed `*` itself wraps silently) | `popcnt` (POPCNT), `tzcnt/lzcnt`, `blsr/blsi` (BMI1; Gosper next-combination), `pdep/pext` (BMI2; combination (un)ranking; correct on all BMI2 parts, slow on pre-Zen3 AMD), `mul`/`mulx` 128-bit with `jc` overflow, exact division by `div r64`; discrete distributions on Philox4x32-10/PCG (members of numerics); log-gamma via Horner `vfmadd213sd` | COMPUTE; sampling bulk `*_async` (ASYNC); no SYNC-GATE | RNGs counter-based or PCG with explicit seeds, `rdrand/rdseed` forbidden in seed code (non-deterministic); same sample stream for the same `(seed, counter)` on every ISA; CombinatoricsProbError band E12080..E12099; exact integer results compared bit-for-bit, float results by max-ULP |
| 6 | [`std-advmath-diffeq-library.md`](../../std/math/std-advmath-diffeq-library.md) (`$std::advmath::diff_eq`) | 2 (library) | none. Seed analogue: Euler loop would need floats, so none before Stage 2 | RK/Dormand-Prince stage updates `vfmadd231pd`; step control `vmaxpd/vminpd` PLUS an explicit NaN test (`MAXPD/MINPD` return the second operand when either input is NaN); error norm summed in fixed lane order (snippet 4); stiff solvers call dense LU (partial pivoting, member 11); SDE noise from Philox; BVP/DAE Newton iterations `divsd`; batched ODE: one system per vector lane (AVX2 4 x f64, AVX-512 8 x f64) with identical per-lane arithmetic | COMPUTE; long integrations `*_async` (ASYNC); no SYNC-GATE of its own | adaptive step choice depends only on error norms computed in a fixed order, so vector width does not change the step sequence; per-lane results equal the scalar result bit-for-bit (differential test, AVX-512 lanes vs scalar); DiffEqError band E12100..E12119 |
| 7 | [`std-advmath-geometry-fields-library.md`](../../std/math/std-advmath-geometry-fields-library.md) (`$std::advmath::geometry_measure, fields`) | 2 (library) | none | cross product `vshufpd/vpermpd` + `vfmsub231pd`; Shewchuk robust predicates built on error-free transforms: `two_product` = `vfmsub231sd` (FMA3) or Dekker split on baseline SSE2 (both exact), `two_sum` = 6 `addsd/subsd`; Qhull hull on exact predicates; field operators by fixed-order stencils with `vfmadd231pd` | COMPUTE (bounded by input size); large meshes `*_async` (ASYNC); no SYNC-GATE | orientation/in-circle predicates are exact (adaptive expansions) so hull/Voronoi topology is identical on every ISA; this REQUIRES strict binary64 (SSE2, no x87 extended precision, no contraction of `two_sum`); QhullError E12120..E12139, GeometryFieldError E12140..E12159; test: Shewchuk near-degenerate point sets, topology hash equal across `--mcpu` levels |
| 8 | [`std-advmath-roots-optimize-library.md`](../../std/math/std-advmath-roots-optimize-library.md) (`$std::advmath::roots, optimize`) | 2 (library) | none. Seed analogue: bisection needs floats, so none before Stage 2 | Newton-Raphson `divsd`; `rsqrt` Newton refinement only in non-deterministic `$fast_math` kernels; BFGS/L-BFGS rank-2 update via GEMV (`vfmadd231pd`); simplex `vminsd/vmaxsd` with explicit NaN fix-up; ODR (`OdrError`) uses member 11 QR; grid search parallel per block, combine in rank order | COMPUTE; `*_async` for long searches (ASYNC); no SYNC-GATE | iteration counts and stopping rules depend only on residual norms computed in fixed order; line-search constants fixed in the spec; RootsOptimizeError E12180..E12199, OdrError E12160..E12179; strict mode never uses `rsqrtps`/`rcpps` (estimate bits differ between Intel and AMD, gap G2) |
| 9 | [`std-advmath-series-approx-library.md`](../../std/math/std-advmath-series-approx-library.md) (`$std::advmath::series_expansions, sequences_series, approx, special`) | 2 (library) | none | Clenshaw/Chebyshev with `vfmadd231sd`; Horner (snippet 8); Pade as two Horner chains + `divsd`; Euler-Maclaurin and Kahan/pairwise summation (snippet 4 tree); special functions (gamma, erf, Bessel, hypergeometric) via polynomial/rational kernels with `.rodata` hex-float tables; `roundsd` for argument reduction; range reduction constants split hi/lo for exact products | COMPUTE; `*_async` for bulk evaluation (ASYNC); no SYNC-GATE | coefficient tables generated offline at 128-bit precision and stored as hex-floats; Pade/Chebyshev error bounds asserted by `$test`; SeriesApproxError E12200..E12219 (`SpecialFunctionError` is referenced by the spec); explicit `fma` only where written The `erf`/`erfc`/`gamma`/`lgamma` kernels that this row's special functions delegate to are snippet 14. |
| 10 | [`std-control-library.md`](../../std/math/std-control-library.md) (`$std::control`) | 2 (library) | none | state update `x+ = A x + B u` as GEMV `vfmadd231pd`; Riccati/LQR via Cholesky (`sqrtpd`) and member 11 kernels; Kalman covariance update in Joseph form; PID scalar `vfmadd231sd`; `rdtsc` only inside the real-time `$tc` loop (use `lfence; rdtsc` or `rdtscp`, RDTSCP gate) and never in results; `$nano_routine` control law has a 128-512 B frame, no allocation | COMPUTE for design/analysis; heavy synthesis (`hinfsyn`, `identify_subspace`, ...) `*_async` (ASYNC); SYNC-GATEs engine-owned: top-half ISR ack of the sampling timer and the single active-state commit (`lock cmpxchg`) | real-time loops have bounded iteration counts and no allocation; discretisation (ZOH/Tustin) fixed by name; ControlDomainError E12220..E12239; denormals stay enabled (FTZ/DAZ off), so IIR/Kalman tails are bit-exact but may be slow (opt-in `$fast_math` per kernel only); test: golden closed-loop traces |
| 11 | [`std-linalg-decompositions-solvers-library.md`](../../std/math/std-linalg-decompositions-solvers-library.md) (`$std::linalg::decompositions, systems`) | 2 (library) | none | blocked LU: panel `vmovupd` + TRSM + GEMM update with `vfmadd231pd` (k-loop order fixed per tile shape); Cholesky `vsqrtpd`; Householder QR (`vfmadd` dot + axpy); Golub-Kahan SVD and Francis QR with fixed sweep counts; pivot search maximum absolute value with lowest-index tie-break = `vcmppd` + `vmovmskpd` + `tzcnt` (BMI1) else `bsf`; ARPACK-style iteration (`ArpackError`) with fixed restart rule; AMX never used for fp32/fp64 factorisations | COMPUTE (bounded by n); large `*_async` (ASYNC); no SYNC-GATE | same-ISA bit-exact; cross-ISA compared with ULP tolerances because GEMM tile shape follows vector width (spec §GEMM order); pivot ties -> lowest index; DecompositionError E12240..E12259, LinAlgErrorKind E12260..E12279; test: backward-error bound norm(A-LU)/norm(A) plus exact bit equality of repeated runs at fixed `--mcpu` |
| 12 | [`std-linalg-polynomials-library.md`](../../std/math/std-linalg-polynomials-library.md) (`$std::linalg::poly`) | 2 (library) | none | Horner/Estrin `vfmadd213sd/pd` (snippet 8); Durand-Kerner complex multiply `vfmaddsub213pd` over interleaved re/im; coefficient order ascending powers; ideals/Groebner bases over Z/Q use bignum (snippet 3) and exact rational normalisation (`div`); resultants/GCD by Euclid on bignum limbs | COMPUTE; large ideal computations `*_async` (ASYNC); no SYNC-GATE | exact algebra is integer arithmetic, bit-identical on every ISA; float root finding fixed iteration order; PolyDomainError E12280..E12299, PolyAlgebraError E12300..E12319; test: known factorisations (Wilkinson, Chebyshev), `Stage 2 == Stage 3` of generated tables |
| 13 | [`std-linalg-tensors-library.md`](../../std/math/std-linalg-tensors-library.md) (`$std::linalg::tensors`) | 2 (library) | none | einsum -> transposed GEMM with deterministic path cost model (ties -> lexicographic index order); packing/transposes `vpermt2ps` (AVX512F), `vpunpckl/hps`, `vshufps`; strided access `imul/lea` (scale 1/2/4/8); contraction micro-kernels AVX-512 `vfmadd231ps zmm` or AMX bf16/int8 (gated, permission via `arch_prctl(0x1023)`, snippet 10) | COMPUTE (bounded by tensor size); large contractions `*_async` (ASYNC); no SYNC-GATE | contraction path chosen by a deterministic cost model; accumulation order fixed per tile shape; AMX BF16 flushes denormals so bit-exact fp32 mode refuses AMX unless the reference path flushes too; TensorAlgebraError E12320..E12339; test: einsum identity suite vs naive loop at fixed order |
| 14 | [`std-linalg-vectors-matrices-library.md`](../../std/math/std-linalg-vectors-matrices-library.md) (`$std::linalg::vectors, matrices`) | 2 (library) | none. Seed analogue: flat `$buf` + manual `imul` index arithmetic (integer only) | BLAS-1/2/3: AVX-512 `vfmadd231ps zmm`, `vbroadcastss`, cache-blocked GEMM with `prefetcht0`; norms/dots through the fixed lane tree (snippet 4); AMX (`ldtilecfg`, `tileloadd`, `tdpbf16ps`, `tdpbssd`, `tilestored`, `tilerelease`) only for BF16/int8 under the AMX gate; `vmovntps` for huge copies then `sfence`; `save_npz`/`load_npz` -> file library (ASYNC) | COMPUTE (kernels); I/O ASYNC; no SYNC-GATE (spec: library owns none) | accumulation order fixed per tile shape, same-ISA bit-exact; LinalgMatrixError E12340..E12359; AMX BF16/FP16 flush denormals (no bit-exact fp32); test: GEMM vs naive reference with identical k order, AMX vs AVX-512 compared only after the reference models bf16 flush |
| 15 | [`std-matrix-tensor-library.md`](../../std/math/std-matrix-tensor-library.md) (`$std::linalg / $std::numpy / $std::torch (pkg std-linalg)`) | 2 (library umbrella) | none | strided views by `imul/lea` address arithmetic, no data copy for slice/broadcast (stride 0) or reshape of compatible strides; `$dlpack_ptr` interop = pointer + shape/strides + device/stream words (host device only on x86-64); package dispatch `call rel32` into members 10-14; AVX2/AVX-512 element-wise kernels `vaddps/vmulps/vfmadd231ps` | COMPUTE for views and kernels; large ops `*_async` (ASYNC); no SYNC-GATE | views alias storage (borrow rules at compile time); broadcasting never materialises; LinalgPackageError E12360..E12379 (20 of 20 used); test: view round trips and stride-0 broadcast equal materialised result bit-for-bit |
| 16 | [`std-signals-library.md`](../../std/math/std-signals-library.md) (`$std::signals`) | 2 (library) | none | FIR `vfmadd231ps` with fixed tap order; int16 `pmaddwd/vpmaddwd` (exact int32) and AVX-VNNI `vpdpwssd` (non-saturating form only); Q15/Q31 saturating `packssdw/paddsw` where saturation is specified; biquad DF-II transposed with `mulss/addss`; overlap-add FFT convolution on member 17; ADC/DAC DMA bindings complete through `$intr` (top-half ack only) | COMPUTE for all DSP kernels (spec: no SYNC-GATE); ASYNC only for DMA bindings, `PartitionedConvolverPl` and `$pl` runners | filter state carried explicitly; fixed-point saturation modes tested bit-exactly; float filters keep FTZ/DAZ off; SignalsError E12380..E12399; test: impulse/step responses vs golden hex-float vectors per `--mcpu` |
| 17 | [`std-transforms-library.md`](../../std/math/std-transforms-library.md) (`$std::transforms`) | 2 (library) | none. Seed analogue for the NTT inner step is `imul` + `//`/`%` on `uint64` | FFT butterflies `vfmaddsub231ps/pd`, `vpermilps`, `vshufps`, `vperm2f128`, `vpermt2ps`; twiddles precomputed at build time in `.rodata`; radix order fixed; NTT modular multiply `mulx` + Montgomery/Barrett (`imul`, `sub`, `cmovae`); DCT/DWT via the same plans; `$pl` convolvers; GPU-resident transforms not applicable on x86-64 hosts | COMPUTE (<= 2^20 points); larger or `$tier1_vram` transforms `*_async` (ASYNC); `$stmac` state-pointer commit is the single SYNC-GATE CAS (`lock cmpxchg`) | twiddles are build-time constants (no run-time libm); radix and stage order fixed so SSE2/AVX2/AVX-512 plans give identical bits only when each lane performs the same `fma`/`mul+add` as written; inverse(forward(x)) error bound asserted; TransformError E12400..E12419; test: FFT vs naive DFT within bound, NTT vs bignum exact |

## 3.2 `std/ml-dl` (15 specifications)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 18 | [`std-ml-library.md`](../../std/ml-dl/std-ml-library.md) (`$std::ml / $std::sklearn (pkg std-ml)`) | 2 (library) | none. Seed analogue: counting loops over `$buf` bytes (integer only) | estimator base `fit/predict`; dot/axpy kernels `vfmadd231ps/pd`; BF16 inference `vcvtneps2bf16` + `vdpbf16ps` (BF16 gate) only in the opt-in fast mode; attributes published by ONE atomic pointer swap at `fit` completion (`xchg [m],r`); work farming (`n_jobs != 1`, CV folds, grid search) on `$tc` workers | COMPUTE for estimator methods; work-farming and persistence ASYNC (`*_async`); spec: no SYNC-GATE in the package | estimators seeded by `random_state`; identical data + seed -> identical model bits on one ISA; reductions in fixed index order; MlError E9600..E9619; BF16 dot flushes denormals so it is excluded from the deterministic mode; test: fit twice, SHA-256 of serialized model equal |
| 19 | [`std-ml-preprocessing-features-library.md`](../../std/ml-dl/std-ml-preprocessing-features-library.md) (`$std::ml::preprocessing, impute, feature_extraction, feature_selection`) | 2 (library) | none | scale/offset `vfmadd231ps`; mean/variance by Kahan or pairwise sums (snippet 4 tree); one-hot `vpcmpeqd` + `vpmovmskb/vmovmskps` (AVX2) or `vpcmpeqd k` + `kmovw` (AVX512F); `FeatureHasher` uses MurmurHash3 32-bit (`imul`, `rol`, `xor`, `shr`; sign from the top hash bit); PCA through the SVD solver (member 11) | COMPUTE; `fit_async` for large data (ASYNC); no SYNC-GATE | statistics computed in index order; unseen-category policy explicit; PreprocError E9540..E9569; test: transform(inverse_transform(x)) within bound, one-hot columns bit-exact |
| 20 | [`std-ml-linear-svm-neighbors-library.md`](../../std/ml-dl/std-ml-linear-svm-neighbors-library.md) (`$std::ml::linear_model, svm, neighbors, nb, discriminant, gp, cross_decomp`) | 2 (library) | none | distance matrices via GEMM identity `norm(a-b)^2 = norm(a)^2 + norm(b)^2 - 2 a.b` (`vfmadd231ps`); top-k `vpminud` + `vpcompressd` (AVX512F) or AVX2 `vpermd` lookup; kernel evaluations (RBF) call the software `exp`; SMO working-set rule fixed; GP Cholesky (member 11); naive Bayes log-sum `vaddps` | COMPUTE; `fit_async` (ASYNC); no SYNC-GATE | neighbour ties broken by lowest index; SMO working-set selection fixed; LinearNeighborsError E9690..E9699; the GEMM-identity distance is not bit-equal to the direct difference form, so the spec form is the only one allowed; test: kNN labels equal across `--mcpu` |
| 21 | [`std-ml-trees-ensembles-library.md`](../../std/ml-dl/std-ml-trees-ensembles-library.md) (`$std::ml::tree, ensemble, multiclass, multioutput, semi_supervised, dummy, neural_network`) | 2 (library) | none. Seed analogue: hard-coded nested `$if`/`$else` traversal (valid `Vetra-0`) | branchless traversal `vcmpps` + `vblendvps` (AVX) or `vcmpps k` + `vblendmps` (AVX512F); node gather `vpgatherdd` (AVX2, deterministic but slow); histogram accumulation in integer counts; float histograms summed in sorted-bin order; forests seed one Philox stream per tree; MLP/RBM layers reuse member 14 kernels | COMPUTE; forest `fit_async` (ASYNC); no SYNC-GATE | split search scans features/thresholds in index order, ties -> lowest feature index; worker count does not change the forest; TreeEnsembleError E9620..E9639; test: model bytes equal for n_jobs = 1 and 8 |
| 22 | [`std-ml-unsupervised-manifold-library.md`](../../std/ml-dl/std-ml-unsupervised-manifold-library.md) (`$std::ml::cluster, mixture, covariance, decomposition, manifold, random_projection`) | 2 (library) | none | pairwise distances through GEMM; argmin `vminps` + `vcmpps` + `vpblendd`; k-means++ seeding on Philox; GMM log-likelihood via software `exp/log`; Barnes-Hut octree scalar; t-SNE/UMAP gradient loops `vfmadd231ps`; covariance via GEMM; PCA through SVD | COMPUTE; iterative fits `fit_async` (ASYNC); no SYNC-GATE | k-means++ seeding counter-based; DBSCAN neighbour order = index order; early-exaggeration schedule fixed; deterministic mode replaces float atomics by sorted segmented reductions; ClusterManifoldError E9570..E9599; test: cluster labels equal across `--mcpu` at fixed seed |
| 23 | [`std-ml-eval-pipelines-datasets-library.md`](../../std/ml-dl/std-ml-eval-pipelines-datasets-library.md) (`$std::ml::pipeline, compose, model_selection, metrics, calibration, inspection, frozen, datasets`) | 2 (library) | none. Seed analogue: `correct / total` counting loop (integer `//`) | `popcnt` over prediction bitmaps; AUC through radix sort (`vpshufb` digit extraction, SSSE3); confusion matrix by integer `lock xadd` only in non-deterministic multi-thread mode, else per-thread counts summed in rank order; `fetch_*` datasets -> file/net libraries (ASYNC); metrics in float64 where the spec says | COMPUTE for metrics/splitters; fit/search/CV/permutation and every `fetch_*` ASYNC; no SYNC-GATE | CV splits derived from `(seed, n)` only; per-thread partial counts combined in rank order; MlEvalError E9660..E9669; test: ROC-AUC equals reference on ties, confusion counts exact |
| 24 | [`std-dl-library.md`](../../std/ml-dl/std-dl-library.md) (`$std::dl / $std::tf / $std::keras (pkg std-dl)`) | 2 (library umbrella) | none. Seed analogue: scalar loop forward pass would need floats, so none before Stage 2 | autograd tape nodes dispatched with `call qword ptr [rax+off]` (CET: `endbr64` at targets), reverse topological order; arena reset between steps (`rep stosq`/`vmovdqa64` zero); gradient accumulation in creation order with `vaddps`; tensor kernels from members 14 and 25; engine gates reached through the Ring-0 slot commit (`lock cmpxchg16b`) | COMPUTE for tape build/step; I/O and distributed ASYNC; SYNC-GATEs engine-owned: hot-checkpoint commit at step boundary and tape slot/`$preg` slab commit (page-table commit); none callable from library code | tape order = creation order; gradient accumulation order fixed; no hidden global RNG (`$ppl` static-coercion law); DlError E6001..E6099; test: gradcheck against finite differences and identical grads at fixed seed on SSE2 vs AVX-512 where the spec writes explicit `fma` |
| 25 | [`std-dl-layers-functional-library.md`](../../std/ml-dl/std-dl-layers-functional-library.md) (`$std::dl::nn, functional, keras.layers`) | 2 (library) | none | Linear/Conv2D as implicit GEMM with fixed tile order: AMX `tdpbf16ps/tdpbssd` (AMX gate + permission, snippet 10) or AVX-512 `vfmadd231ps`; attention softmax max-subtracted with polynomial `exp` (`vscalefps` for 2^k scaling + Horner `vfmadd213ps`); LayerNorm `vsqrtps` + `vdivps` in deterministic mode (no `vrsqrt14ps`); activations element-wise `vmaxps`, `vblendvps` | COMPUTE (spec: no SYNC-GATE); large forward/backward steps ASYNC via the tensor engine | fp32 accumulators; AMX BF16 flushes denormals so exact mode refuses it unless the reference flushes; DlLayerError E6270..E6329; test: layer outputs equal across tile sizes only when k-order is identical (the spec fixes it), AMX int8 path exact vs scalar int32 |
| 26 | [`std-dl-optimizers-schedules-library.md`](../../std/ml-dl/std-dl-optimizers-schedules-library.md) (`$std::dl::optim, lr_scheduler, keras.callbacks, metrics`) | 2 (library) | none | AdamW/RMSprop/Lion fused single-pass update `vfmadd231ps`, `vsqrtps`, `vdivps` (epsilon placement and bias correction exactly as the spec); `vmovntps` stores for huge tensors then `sfence`; schedules are pure functions of the step counter (`divsd`, software `cos`); hot-checkpoint of optimizer state = durable slot write (`clwb` + `sfence` where CLWB exists) | COMPUTE; checkpoint commit is the only SYNC-GATE of this document (strict durability fence, `$boot_hot_ckpt_zone`, single-slot commit) | update formulas copied bit-for-bit (no `vrcp14ps` in deterministic mode); DlOptimError E6330..E6369; test: 1000-step trajectory hash equal across `--mcpu` levels that use the same fma pattern |
| 27 | [`std-dl-data-amp-distributions-library.md`](../../std/ml-dl/std-dl-data-amp-distributions-library.md) (`$std::dl::data, tf_data, amp, distributions`) | 2 (library) | none | F16C `vcvtph2ps/vcvtps2ph` (imm8 = 0 round-to-nearest-even), AVX512_BF16 `vcvtneps2bf16`; software BF16 conversion (integer add of 0x7FFF + LSB, then `shr 16`) on baseline; overflow/finite scan `vfpclassps` (AVX512DQ) else `vandps` + `vpcmpgtd`; `GradScaler` updates discrete (x2, x0.5) on finite-ness only; samplers on counter-based RNG; collate = `rep movsb`/`vmovdqu64` copies | ASYNC batch production (`next_batch_async`); `get_item` on in-memory `TensorDataset` COMPUTE; spec: no SYNC-GATE | loss-scale decisions depend only on finite-ness; FP8 flavour tags e4m3 vs e4m3fnuz are distinct types; DlDataError E6370..E6399; test: hardware `vcvtneps2bf16` vs software conversion compared on all 2^32 fp32 bit patterns (NaN payloads and subnormals included, flush behaviour recorded) |
| 28 | [`std-dl-distributed-compiler-deploy-library.md`](../../std/ml-dl/std-dl-distributed-compiler-deploy-library.md) (`$std::dl::distributed, compile, ao, deploy`) | 2 (library) | none | host-side collectives: shared-memory rings with `lock xadd`/`lock cmpxchg`, parking on `futex` (202), RDMA/NIC doorbell writes preceded by `sfence`; reduction order fixed by ring/tree topology (rank-ordered adds `vaddps`); FSDP/pipeline stages as `$tc` workers (`clone3` 435); export (ONNX/TensorRT-style) = serialization; no GPU path on x86-64 hosts | ASYNC (all collectives and export); spec: no SYNC-GATE callable from this library (engine-owned TLB/page-table commit, capability trap, durability fence only) | reduction order fixed by topology (rank-ordered), so loss curves are reproducible for a fixed world size; DlDistError E6200..E6239; test: 1-rank vs 4-rank sum equals the reference only for the fixed tree order, golden hash |
| 29 | [`std-dl-domains-vision-text-audio-library.md`](../../std/ml-dl/std-dl-domains-vision-text-audio-library.md) (`$std::dl::vision, audio, text, trainer`) | 2 (library) | none | RoPE complex multiply `vfmaddsub231ps` with `vpermilps` for even/odd lane swap; patch embedding as GEMM; mel filterbank = FFT (member 17) + GEMM; attention tiles with online softmax (`vscalefps`, Horner); image resize `vcvtdq2ps/vcvttps2dq`; tokenizer tables are versioned data read from mmap | COMPUTE for ops; trainer loops and data ASYNC; spec: no SYNC-GATE | RoPE base/scaling variants named explicitly (no implicit defaults); tokenizer tables versioned; DlDomainError E6240..E6269; test: RoPE rotation matches the complex-multiply definition bit-for-bit in fp32 |
| 30 | [`std-dataloader-and-tensordata-library.md`](../../std/ml-dl/std-dataloader-and-tensordata-library.md) (`$std::data / $std::tensordata / $std::torch::data / $std::tf::data (pkg std-data)`) | 2 (library). Raw file read is seed-level (below), everything else Stage 2 | `openat` (257) + `read` (0) + `close` (3) loop as in the seed file reader; first use of the loader needs `mmap` (9), `madvise` (28) | multi-worker prefetch on `$tc` workers (`clone3` 435); `io_uring` (425/426/427, SQPOLL) completion rings; `prefetcht0/t1/t2/nta` on the next batch; `mlock` (149) pinned staging buffers; shuffle order from Philox keyed by `(seed, epoch)`; batch assembly `vmovdqu64`; sampler cursor checkpoint durable via `clwb`+`sfence` | ASYNC (every call that can wait returns `$handle[T]`); SYNC-GATE only in the three places of spec §0.1: sampler-cursor hot-checkpoint commit, `$intr` top-half CQE/DMA ack and the ECC/capability trap on a batch slab read | worker count never changes batch contents; shuffle depends only on `(seed, epoch)`; DataLoaderError E8410..E8449 (legacy E8401..E8408 kept); test: same batches for 1 vs 8 workers, `Stage 2 == Stage 3` |
| 31 | [`std-model-format-and-serialization-library.md`](../../std/ml-dl/std-model-format-and-serialization-library.md) (`$std::model`) | 2 (library) | `openat`/`read`/`write` (257/0/1) raw dump is seed-level; header parse and alignment are Stage 2 | GGUF/SafeTensors/native `.vts/.vtm/.vml/.vtg/.vckpt/.vtd/.vpl/.vgr/.vtr/.vsm` header parse over `mmap` (9) with 32/64-byte tensor alignment; offsets validated against file size before mapping (`cmp` + `ja`); `bswap`/`movbe` only for foreign big-endian files; integrity CRC32C (`crc32`, snippet 6) and SHA-256 (SHA-NI else scalar); AEAD AES-256-GCM via AES-NI + PCLMULQDQ (CPUID.1:ECX[25],[1]) or XChaCha20-Poly1305 with AVX2/SSE2; codecs LZ4/Zstd/Hyper4 | ASYNC (`*_async` twins); the sole SYNC-GATE is the optional strict durability fence (`fdatasync` 75 / `clwb`+`sfence`) | dtype tags canonical (`bf16, f16, e4m3, e5m2, i4`); file bytes independent of host endianness; MdlError per spec; test: write -> read -> write byte-identical, CRC32C hardware path equals bitwise path (snippet 6), SHA-256 SHA-NI path equals scalar path |
| 32 | [`std-quantization-compression-library.md`](../../std/ml-dl/std-quantization-compression-library.md) (`$std::quant`) | 2 (library) | none | INT8 dot `vpdpbusd` (AVX512_VNNI; snippet 9), 16-bit `vpdpwssd`; int4 unpack `vpandd` + `vpsrlw`; wide MACs `vpmadd52luq` (IFMA); BF16/FP16 conversions (F16C, AVX512_BF16); FP8 E4M3/E5M2 and FP4 by exact software conversion (no x86-64 hardware FP8 assumed, see gap G4); AMX int8 `tdpbssd`/`tdpbusd` for matmul; MX block size 32 with E8M0 scales; per-group scale tables | ASYNC for calibration/quantize/export (`*_async`, yields between layers); pure numerics COMPUTE; no SYNC-GATE | rounding mode round-to-nearest-even; int8 -> int32 accumulation exact so integer paths are bit-identical on every ISA; `vpdpbusds` (saturating) forbidden in deterministic mode; QuantError E9640..E9659; test: dequant(quant(x)) bound per scheme, int path equal across `--mcpu`, AMX int8 equals AVX512-VNNI equals scalar |

## 3.3 `adv-math-calc` (48 documents, PROVISIONAL)

The 23 tree containers share ONE lowering pattern (frozen arena, perfect-hash head index, jump-table rule programs, copy-on-write publish, CRC32C-protected zero-copy file); each still has its own row because the magic, file extension, error band, catalog and numeric leaves differ. The 23 catalogs are read-only data and the two supporting documents define the id layout and the AST-aligned shadow tree.

### 3.3.1 Tree containers (rows 33-55)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 33 | [`ode-tree-container.md`](../../adv-math-calc/calculus/differential-equations/ode/ode-tree-container.md) (`$std::tree::ode`, `ODETree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: ODE classification and solution rules, `$std::advmath::diff_eq`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vode` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x45444F56` (magic `"VODE"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: solution leaves emit through `diff_eq` (RK stage `vfmadd231pd`, Frobenius series Horner `vfmadd213sd`) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vode` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum ode.md`; error structs E8251..E8258 (still in the E8xxx band, gap G6) |
| 34 | [`pde-tree-container.md`](../../adv-math-calc/calculus/differential-equations/pde/pde-tree-container.md) (`$std::tree::pde`, `PDETree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: PDE classification and solution rules, `$std::advmath::diff_eq`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vpde` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x45445056` (magic `"VPDE"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: stencil/spectral leaves through the PDE solvers (fixed sweep order `vfmadd231pd`, FFT from member 17) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vpde` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum pde.md`; error structs E8261..E8268 (still in the E8xxx band, gap G6) |
| 35 | [`gradient-tree-container.md`](../../adv-math-calc/calculus/grad/gradient-tree-container.md) (`$std::tree::grad`, `GradientTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: autograd tape builder (VJP/JVP) of WUBE, symbolic differentiator, activation registries). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vgt` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x31544756` (magic `"VGT1"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: rule programs emit tangent/adjoint DAG nodes; Diagonal/Scalar chains fuse into `vfmadd231ps`/`vmulps` kernels; keys are 32-bit FNV-1a (snippet 7) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vgt` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum derivatives.md`; `GradTreeError` E12600..E12619 (re-homed to the math/science band) |
| 36 | [`integral-tree-container.md`](../../adv-math-calc/calculus/integral/integral-tree-container.md) (`$std::tree::integral`, `IntegralTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: symbolic integrator, `$std::advmath::calculus` antiderivative lookup). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vit` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x31544956` (magic `"VIT1"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: numeric fallback leaves use Gauss-Kronrod with the fixed pairwise tree (snippet 4) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vit` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum integrals.md`; error structs E8129..E8140 (still in the E8xxx band, gap G6) |
| 37 | [`limit-tree-container.md`](../../adv-math-calc/calculus/limits/limit-tree-container.md) (`$std::tree::limit`, `LimitTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: limit evaluator, asymptotic expansion). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vlim` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x4D494C56` (magic `"VLIM"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: asymptotic expansions by Horner `vfmadd213sd`, Richardson steps `vfmadd231sd` | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vlim` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum limits.md`; error structs E8221..E8228 (still in the E8xxx band, gap G6) |
| 38 | [`residue-tree-container.md`](../../adv-math-calc/calculus/residues/residue-tree-container.md) (`$std::tree::residue`, `ResidueTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: contour/residue integration; feeds the inverse-transform trees). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vres` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x53455256` (magic `"VRES"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: complex residue sums on interleaved re/im with `vfmaddsub231pd` | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vres` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum residues.md`; error structs E8331..E8338 (still in the E8xxx band, gap G6) |
| 39 | [`curl-tree-container.md`](../../adv-math-calc/calculus/vector-calc/curl/curl-tree-container.md) (`$std::tree::curl`, `CurlTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: vector-calculus and exterior-calculus rules, `$std::advmath::fields`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vcrl` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x4C524356` (magic `"VCRL"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: cross/curl stencils with `vfmsub231pd` and fixed accumulation order | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vcrl` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum curl.md`; error structs E8231..E8238 (still in the E8xxx band, gap G6) |
| 40 | [`divergence-tree-container.md`](../../adv-math-calc/calculus/vector-calc/divergence/divergence-tree-container.md) (`$std::tree::divergence`, `DivergenceTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: flux and codifferential rules, `$std::advmath::fields`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vdiv` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x56494456` (magic `"VDIV"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: divergence stencils with `vfmadd231pd`, sums in the fixed lane tree | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vdiv` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum divergence.md`; error structs E8241..E8248 (still in the E8xxx band, gap G6) |
| 41 | [`factor-expand-tree-container.md`](../../adv-math-calc/math/algebra/factor-expand/factor-expand-tree-container.md) (`$std::tree::factor_expand`, `FactorExpandTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: polynomial and algebraic manipulation, `$std::linalg::poly`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vfex` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x58454656` (magic `"VFEX"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: polynomial leaves through member 12 (Horner `vfmadd213sd`); exact integer coefficients through bignum (snippet 3) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vfex` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum factor-expand.md`; error structs E8281..E8288 (still in the E8xxx band, gap G6) |
| 42 | [`solve-tree-container.md`](../../adv-math-calc/math/algebra/solve/solve-tree-container.md) (`$std::tree::solve`, `SolveTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: equation-solving rules, `$std::advmath::roots`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vsol` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x4C4F5356` (magic `"VSOL"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: polynomial leaves Horner; linear-system leaves dispatch to LU (member 11) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vsol` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum solve.md`; error structs E8271..E8278 (still in the E8xxx band, gap G6) |
| 43 | [`eigen-tree-container.md`](../../adv-math-calc/math/linear-algebra/eigen/eigen-tree-container.md) (`$std::tree::eigen`, `EigenTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: spectral rules, `$std::linalg::decompositions`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.veig` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x47494556` (magic `"VEIG"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: numeric leaves dispatch into GEMM/decomposition kernels (AVX-512 `vfmadd231pd`; AMX int8/bf16 only when gated) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.veig` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum eigen.md`; error structs E8301..E8308 (still in the E8xxx band, gap G6) |
| 44 | [`matrix-tree-container.md`](../../adv-math-calc/math/linear-algebra/matrix/matrix-tree-container.md) (`$std::tree::matrix`, `MatrixTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: matrix identity and decomposition rules, `$std::linalg::vectors, matrices`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vmat` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x54414D56` (magic `"VMAT"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: numeric leaves dispatch into GEMM/decomposition kernels (member 14, member 11) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vmat` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum matrix.md`; error structs E8291..E8298 (still in the E8xxx band, gap G6) |
| 45 | [`partial-fraction-tree-container.md`](../../adv-math-calc/math/partial-fractions/partial-fraction-tree-container.md) (`$std::tree::partial_fraction`, `PartialFractionTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: rational decomposition; feeds inverse Laplace and inverse Z trees). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vpfe` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x45465056` (magic `"VPFE"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: polynomial division and Horner; exact rational coefficients through bignum (snippet 3) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vpfe` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum partial-fractions.md`; error structs E8197..E8204 (still in the E8xxx band, gap G6) |
| 46 | [`sequence-tree-container.md`](../../adv-math-calc/math/sequences/sequence-tree-container.md) (`$std::tree::sequence`, `SequenceTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: sequence, recurrence and convergence rules). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vseq` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x51455356` (magic `"VSEQ"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: Clenshaw/Horner `vfmadd231pd`; Stolz-Cesaro and Cesaro means by fixed-order pairwise sums (snippet 4) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vseq` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum sequences.md`; error structs E8205..E8212 (still in the E8xxx band, gap G6) |
| 47 | [`series-tree-container.md`](../../adv-math-calc/math/series/series-tree-container.md) (`$std::tree::series`, `SeriesTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: series expansion and summability rules, `$std::advmath::series`). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vser` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x52455356` (magic `"VSER"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: Horner/Clenshaw `vfmadd231pd`; Kahan or pairwise sums in index order | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vser` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum series.md`; error structs E8213..E8220 (still in the E8xxx band, gap G6) |
| 48 | [`fourier-tree-container.md`](../../adv-math-calc/transforms/fourier/fourier-tree-container.md) (`$std::tree::fourier`, `FourierTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: transform-pair rule table for `$std::transforms` / `$std::signals` and the symbolic solvers). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vft` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x31544656` (magic `"VFT1"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: transform pairs emit FFT butterflies `vfmaddsub231ps/pd`, `vpermt2ps` (member 17) | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vft` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum fourier-transforms.md`; error structs E8141..E8152 (still in the E8xxx band, gap G6) |
| 49 | [`hankel-tree-container.md`](../../adv-math-calc/transforms/hankel-transform/hankel-tree-container.md) (`$std::tree::hankel`, `HankelTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: Fourier-Bessel and cylindrical BVP rules). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vhnk` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x4B4E4856` (magic `"VHNK"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: Bessel J_nu from `$std::advmath` special functions (Horner `vfmadd213sd`); Hankel quadrature with fixed node order | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vhnk` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum hankel-transforms.md`; error structs E8321..E8328 (still in the E8xxx band, gap G6) |
| 50 | [`inv-fourier-tree-container.md`](../../adv-math-calc/transforms/inv-fourier/inv-fourier-tree-container.md) (`$std::tree::inv_fourier`, `InvFourierTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: inverse-Fourier and Dirichlet-convergence rules). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vift` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x54464956` (magic `"VIFT"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: inverse FFT butterflies (member 17); 1/(2*pi) scaling as one multiply, not a divide | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vift` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum inv-fourier-transforms.md`; error structs E8153..E8164 (still in the E8xxx band, gap G6) |
| 51 | [`inv-laplace-tree-container.md`](../../adv-math-calc/transforms/inv-laplacian/inv-laplace-tree-container.md) (`$std::tree::inv_laplace`, `InvLaplaceTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: Bromwich/residue rules). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vilt` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x544C4956` (magic `"VILT"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: Bromwich/Talbot contour sums on interleaved complex (`vfmaddsub231pd`); partial fractions from row 45 | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vilt` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum inv-laplace-transforms.md`; error structs E8173..E8180 (still in the E8xxx band, gap G6) |
| 52 | [`inv-z-tree-container.md`](../../adv-math-calc/transforms/inv-z-transform/inv-z-tree-container.md) (`$std::tree::inv_z_transform`, `InvZTransformTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: contour, residue and Laurent rules). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vizt` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x545A4956` (magic `"VIZT"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: unit-circle sampling through inverse FFT; residue sums as in row 38 | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vizt` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum inv-z-transforms.md`; error structs E8189..E8196 (still in the E8xxx band, gap G6) |
| 53 | [`laplace-tree-container.md`](../../adv-math-calc/transforms/laplacian/laplace-tree-container.md) (`$std::tree::laplace`, `LaplaceTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: Laplace-pair rule table, ODE/PDE solver). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vlt` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x31544C56` (magic `"VLT1"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: complex-plane evaluation with `vfmaddsub231pd`; ROC checks are integer compares | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vlt` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum laplace-transforms.md`; error structs E8165..E8176 (still in the E8xxx band, gap G6) |
| 54 | [`mellin-tree-container.md`](../../adv-math-calc/transforms/mellin-transform/mellin-tree-container.md) (`$std::tree::mellin`, `MellinTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: scale-invariant integral transform rules). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vmel` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x4C454D56` (magic `"VMEL"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: log-resampling then FFT (member 17), Gamma-function leaves from `$std::advmath` special | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vmel` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum mellin-transforms.md`; error structs E8311..E8318 (still in the E8xxx band, gap G6) |
| 55 | [`z-tree-container.md`](../../adv-math-calc/transforms/z-tranform/z-tree-container.md) (`$std::tree::z_transform`, `ZTransformTree`) PROVISIONAL | 2 (Stage 0/1 have no symbolic mathematics; first run-time user is the Stage-2+ engine for: Z-transform pair rule table, IIR/FIR solver). PROVISIONAL (locked tree) | none. Its first use needs only: `openat` (257) + `fstat` (5) + `mmap` (9, `PROT_READ`, `MAP_PRIVATE`) to map the `.vzt` file, and `div r64` for the spec `%` reductions | open: `cmp dword ptr [base], 0x31545A56` (magic `"VZT1"`, little-endian dword) then CRC32C of the header range by `crc32 r64, m64` (SSE4.2) else the bitwise loop (snippet 6); lookup: perfect-hash head index, `div r64` for `% nb` and `% nslots`, one 16-bit fingerprint `cmp`, then the 8-byte hot-leaf read (snippet 6); rule bytecode: 32-bit relative jump table (`movsxd`, `add`, `jmp rax`, `endbr64` targets; snippet 6); batches: software-pipelined scalar loop with `prefetcht0` (gathers only if proven bit-identical); publish: one `lock cmpxchg` on the packed (epoch:32, arena:32) root, reader pin by `xchg` (snippet 6); numeric leaves: polynomial in z^-1 by Horner `vfmadd213sd`; ROC annulus tests by `ucomisd` | ASYNC (every lookup returns `$handle[T]`); SYNC-GATE only the copy-on-write root-pointer CAS (bounded O(1) `lock cmpxchg`); `open_mmap` header + CRC check COMPUTE | same catalog gives the same `.vzt` bytes on every ISA (little-endian, fixed field order, 32-bit indices, no relocations, PHF seed-retry sequence fixed); checks: SHA-256 of the file equal for Stage 2 and Stage 3 builds and equal across ISAs, `crc32` result equals the bitwise result, leaf count equals the container NOTE, catalog SHA-256 in the header equals `sha256sum z-transforms.md`; error structs E8181..E8188 (still in the E8xxx band, gap G6) |

### 3.3.2 Catalogs (rows 56-78, read-only source data)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 56 | [`ode.md`](../../adv-math-calc/calculus/differential-equations/ode/ode.md) catalog for `ODETree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: ODE type / equation / general, particular & singular solutions) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vode` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 57 | [`pde.md`](../../adv-math-calc/calculus/differential-equations/pde/pde.md) catalog for `PDETree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: PDE type / equation / general, fundamental & special solutions) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vpde` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 58 | [`derivatives.md`](../../adv-math-calc/calculus/grad/derivatives.md) catalog for `GradientTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; every entry is one line (rule or `expression -> derivative` row) carrying a permanent 16-bit pattern id in the `ID` column (row 79); header columns: Symbol / Meaning; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vgt` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 59 | [`integrals.md`](../../adv-math-calc/calculus/integral/integrals.md) catalog for `IntegralTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression / integral) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vit` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 60 | [`limits.md`](../../adv-math-calc/calculus/limits/limits.md) catalog for `LimitTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression (and point) / limit) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vlim` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 61 | [`residues.md`](../../adv-math-calc/calculus/residues/residues.md) catalog for `ResidueTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: singularity / contour integral type / residue / contour evaluation) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vres` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 62 | [`curl.md`](../../adv-math-calc/calculus/vector-calc/curl/curl.md) catalog for `CurlTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: vector field / expression / curl (nabla x F)) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vcrl` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 63 | [`divergence.md`](../../adv-math-calc/calculus/vector-calc/divergence/divergence.md) catalog for `DivergenceTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: vector field / expression / divergence (nabla . F)) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vdiv` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 64 | [`factor-expand.md`](../../adv-math-calc/math/algebra/factor-expand/factor-expand.md) catalog for `FactorExpandTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression / polynomial form / expanded or factored identity) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vfex` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 65 | [`solve.md`](../../adv-math-calc/math/algebra/solve/solve.md) catalog for `SolveTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: equation / function f(x) = 0 / roots / solver method) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vsol` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 66 | [`eigen.md`](../../adv-math-calc/math/linear-algebra/eigen/eigen.md) catalog for `EigenTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: matrix / operator class / eigenvalues, eigenvectors & spectral structure) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.veig` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 67 | [`matrix.md`](../../adv-math-calc/math/linear-algebra/matrix/matrix.md) catalog for `MatrixTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: matrix / operation / result / inverse / decomposition) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vmat` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 68 | [`partial-fractions.md`](../../adv-math-calc/math/partial-fractions/partial-fractions.md) catalog for `PartialFractionTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression / partial fraction expansion) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vpfe` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 69 | [`sequences.md`](../../adv-math-calc/math/sequences/sequences.md) catalog for `SequenceTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: sequence / series / closed form / limit / generating function / asymptotic) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vseq` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 70 | [`series.md`](../../adv-math-calc/math/series/series.md) catalog for `SeriesTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression / series expansion and radius of convergence) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vser` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 71 | [`fourier-transforms.md`](../../adv-math-calc/transforms/fourier/fourier-transforms.md) catalog for `FourierTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression / fourier transform F(w)) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vft` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 72 | [`hankel-transforms.md`](../../adv-math-calc/transforms/hankel-transform/hankel-transforms.md) catalog for `HankelTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: radial function f(r) (r >= 0, order nu) / Hankel transform H_nu{f}(k)) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vhnk` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 73 | [`inv-fourier-transforms.md`](../../adv-math-calc/transforms/inv-fourier/inv-fourier-transforms.md) catalog for `InvFourierTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression (spectrum F(w) or signal) / inverse fourier transform f(t) / property) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vift` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 74 | [`inv-laplace-transforms.md`](../../adv-math-calc/transforms/inv-laplacian/inv-laplace-transforms.md) catalog for `InvLaplaceTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression F(s) (with ROC) / inverse laplace transform f(t)) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vilt` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 75 | [`inv-z-transforms.md`](../../adv-math-calc/transforms/inv-z-transform/inv-z-transforms.md) catalog for `InvZTransformTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression X(z) (with ROC) / inverse z-transform x[n]) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vizt` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 76 | [`laplace-transforms.md`](../../adv-math-calc/transforms/laplacian/laplace-transforms.md) catalog for `LaplaceTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression / laplace transform F(s) and ROC) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vlt` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 77 | [`mellin-transforms.md`](../../adv-math-calc/transforms/mellin-transform/mellin-transforms.md) catalog for `MellinTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: time / radial function f(x) (x > 0) / Mellin transform M{f}(s) & fundamental strip) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vmel` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |
| 78 | [`z-transforms.md`](../../adv-math-calc/transforms/z-tranform/z-transforms.md) catalog for `ZTransformTree` (read-only data, no namespace) PROVISIONAL | 2 (build-time input of the container builder only; no program loads it at run time). PROVISIONAL (locked tree) | none. Reading it uses the seed file reader: `openat` (257) + `read` (0) loop, the same routine that reads `bootstrap_compiler.vtra` ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1) | builder scan: newline search `vpcmpeqb ymm` + `vpmovmskb` + `tzcnt` (AVX2, BMI1) else SSE2 `pcmpeqb` + `pmovmskb` + `bsf`; entries are markdown table rows (header columns: expression (sequence x[n]) / z-transform X(z) and ROC) and `Name: statement` rule lines; entry order = file order; catalog SHA-256 by SHA-NI (`sha256rnds2`, `sha256msg1/2`, CPUID.7:EBX[29]) else scalar; hash-consing of rule programs with a 64-bit integer hash (`imul`) | COMPUTE (offline builder task, scheduled as an ASYNC build job); never a SYNC-GATE | builder output is a pure function of the file bytes; SHA-256 recorded in the `.vzt` header and compared on open; entry count equals the container NOTE; SHA-NI path equals the scalar path (NIST vectors); the catalog is owner-managed and is never modified by this work |

### 3.3.3 Supporting documents (rows 79-80)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 79 | [`derivatives-id-map.md`](../../adv-math-calc/calculus/grad/derivatives-id-map.md) (pattern id layout, registry rules; no namespace) PROVISIONAL | 2 (data-layout contract of the gradient catalog and `GradientTree`). PROVISIONAL (locked tree) | none. The 4-byte channel word is plain `mov eax, dword ptr [m]`; the seed has `load_i64` and `&`/`>&s` which cover the same extraction | word = bank (bits 31..16) : block (15..8) : slot (7..0), little-endian so the id is the low two bytes: `movzx ecx, di` (pid), `shr eax, 16` (bank), `shr`/`movzx` for block and slot (snippet 7); invalid id 0xFFFF tested by `cmp ecx, 0xFFFF`; `key32` = FNV-1a 32 over the whitespace-free expression (`imul eax, eax, 0x01000193`, snippet 7); registry CSV is parsed by the builder only | COMPUTE (pure bit extraction, never a gate) | ids are permanent (never reused): the extraction must give the same bank/block/slot on every ISA (test: all 65 536 pids round-trip through snippet 7); `key32` of the catalog expressions equals the registry `key32` column; the exact whitespace set stripped before hashing is not stated in the doc (gap G5) |
| 80 | [`gradient-shadow-tree-engine.md`](../../adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md) (`$std::tree::grad::shadow`, `GST`) PROVISIONAL | 2 (compiler/ML-engine component: AST-aligned shadow tree; needs the Stage-2 AST and the Gradient Tree). PROVISIONAL (locked tree) | none. No seed primitive: Stage 0/1 have neither an AST nor autograd | per-node hot record `GstNodeHot` = 16 bytes in SoA arrays indexed by the AST node id (`u32` ids, scaled index `[base + rax*4]`, one `movdqu xmm, [m]` for a whole record); level-by-level matching wavefront ordered by `height`; regex byte classes via `pcmpeqb`/`pshufb` nibble tables (SSSE3) else scalar; plans keyed by `plan_hash`; finished-plan publish = one release store (`mov` on TSO) or `lock cmpxchg` into the query cache; emission to VIR/bytecode/fused kernels reuses rows 14 and 25 kernels | ASYNC (per-function `$async` tasks, lane-sharded matching, no global barrier); SYNC-GATE only the commit points inherited from the host engines: module-DAG gate, symbol-table epoch commit, atomic plan publish, WUBE `@param.chg` commit gate | the plan for `(def, wrt, mode, rules_sha, O-level)` is a pure function of its key (`plan_hash`) and must not depend on lane count or CPU features; GstError E6130..E6159 is a proposed band without a registry row in the doc; test: plan bytes equal across `--mcpu` levels and Stage 2 == Stage 3 |

---

# 4. x86-64 facts behind the columns

Section numbers: the Intel SDM is cited by volume and by instruction page (stable); chapter or section numbers are given only where the existing x86-64 document already uses them. Cells that still need a manual check say "verify against SDM Vol.2" and are listed in Section 7.

**Facts shared by rows 33-55 (tree containers).** `CRC32` (SDM Vol.2) computes CRC32C with the Castagnoli polynomial (reflected 0x82F63B78); the 64-bit form `CRC32 r64, r/m64` consumes eight bytes per instruction and requires CPUID.1:ECX[20]. A perfect-hash head index needs two 64-bit unsigned reductions; `DIV r64` divides `RDX:RAX` and raises `#DE` if the quotient does not fit, so `RDX` is zeroed first and a multiply-shift (fastrange) is NOT substituted because it would change every slot. A 32-bit relative jump table (`MOVSXD`, `ADD`, `JMP r64`) keeps the arena free of absolute addresses (zero relocations) and every landing pad starts with `ENDBR64` when CET-IBT is on ([arch](../vetra-bootstrap-arch-x86-64.md) §7.3). x86-TSO ([arch](../vetra-bootstrap-arch-x86-64.md) §6) makes acquire loads and release stores plain `MOV`; a store followed by a load of another address may reorder, so the epoch-based-reclamation reader pin must be `XCHG` (a locked operation, full barrier) rather than `MOV`; the single writer commit is `LOCK CMPXCHG` on an 8-byte aligned word.

**Facts shared by rows 56-78 (catalogs).** They are text. The builder reads them with the seed file reader and scans bytes; no floating-point instruction is executed on their content.

- **1 `std-math-library.md`**: SDM Vol.2 `SQRTSD`, `VFMADD231SD`, `ROUNDSD`: the first two are IEEE correctly rounded; `ROUNDSD` imm8 bit 3 suppresses the precision exception. Vol.1 §10.2.3 (MXCSR): default `0x1F80`, FTZ = bit 15, DAZ = bit 6. SSE2 double arithmetic is strict binary64 in XMM registers, which is the reason x87 is never emitted (no 80-bit double rounding).
- **2 `std-numerics-library.md`**: SDM Vol.2 `MULX` (VEX.F2.0F38.F6, no flags), `ADCX` (66 0F 38 F6, CF only), `ADOX` (F3 0F 38 F6, OF only), `DIV` (quotient overflow -> `#DE`), `VPMADD52LUQ`. Linux `getrandom` is syscall 318 (arch doc §2.1.1).
- **3 `std-advanced-math-library.md`**: SDM Vol.2 `VFMADD213SD`: dst = dst*src2 + src3, one rounding. x86 TSO (Vol.3A §8.2) makes the cancel-flag poll a plain `mov`; SeqCst store = `xchg` ([arch](../vetra-bootstrap-arch-x86-64.md) §6).
- **4 `std-advmath-calculus-limits-library.md`**: SDM Vol.2 `VHADDPD` pairs adjacent doubles within each 128-bit lane; `VEXTRACTF128` moves the upper lane; addition is commutative bitwise so operand order inside one add never changes the result. Vol.1 §15.3 (per [arch](../vetra-bootstrap-arch-x86-64.md) §1.1): `vzeroupper` before returning to SSE code.
- **5 `std-advmath-combinatorics-prob-library.md`**: SDM Vol.2 `POPCNT` (CPUID.1:ECX[23]), `BLSR`/`BLSI` (BMI1, CPUID.7:EBX[3]), `PDEP`/`PEXT` (BMI2, EBX[8]). `IMUL` sets OF/CF on signed overflow (Vol.1 §3.4.3 flags), which is what the overflow check reads.
- **6 `std-advmath-diffeq-library.md`**: SDM Vol.2 `MAXPD`/`MINPD`: "if either source is a NaN the second source operand is returned" (so operand order is part of the semantics). `VFMADD231PD` per-lane single rounding.
- **7 `std-advmath-geometry-fields-library.md`**: SDM Vol.2 `VFMSUB231SD` = a*b - c with one rounding (exact residual of a product). x87 would round intermediate results to 64-bit mantissa and break `two_sum`; this is why the x86-64 lowering never emits x87 ([arch](../vetra-bootstrap-arch-x86-64.md) §1.1: long double unsupported).
- **8 `std-advmath-roots-optimize-library.md`**: SDM Vol.2 `RSQRTPS`/`RCPPS`: relative error <= 1.5*2^-12, exact bits not architectural; `VRSQRT14PS` bound 2^-14.
- **9 `std-advmath-series-approx-library.md`**: SDM Vol.2 `ROUNDSD` imm8: 0 nearest-even, 1 down, 2 up, 3 truncate (bit 2 selects MXCSR.RC instead); `VFMADD231SD`.
- **10 `std-control-library.md`**: SDM Vol.2 `RDTSC` is not serialising (pair with `LFENCE`), `RDTSCP` (CPUID.80000001:EDX[27]) waits for prior instructions. Denormal operands cost microcode assists on Intel cores; semantics unchanged.
- **11 `std-linalg-decompositions-solvers-library.md`**: SDM Vol.2 `TZCNT` (BMI1) returns operand size for zero input; `BSF` leaves the destination undefined for zero input, so the fallback is guarded by a zero test.
- **12 `std-linalg-polynomials-library.md`**: SDM Vol.2 `VFMADDSUB213PD`: even lanes subtract, odd lanes add, which gives (a+bi)(c+di) with one shuffle.
- **13 `std-linalg-tensors-library.md`**: SDM Vol.2 `VPERMT2PS` (AVX512F), `TDPBF16PS` ([arch](../vetra-bootstrap-arch-x86-64.md) §5.2). Linux needs `ARCH_REQ_XCOMP_PERM` (0x1023) with `XFEATURE_XTILEDATA` (18) before the first tile instruction.
- **14 `std-linalg-vectors-matrices-library.md`**: SDM Vol.2 `LDTILECFG`, `TILELOADD`, `TDPBSSD`, `TILERELEASE`; `SFENCE` orders non-temporal stores (Vol.3A §8.2).
- **15 `std-matrix-tensor-library.md`**: SDM Vol.2 `LEA` (scale 1/2/4/8) computes strides without flags; `IMUL r64, r/m64, imm32` for fixed element sizes.
- **16 `std-signals-library.md`**: SDM Vol.2 `VPDPWSSD` (AVX-VNNI CPUID.7.1:EAX[4], or AVX512_VNNI CPUID.7.0:ECX[11] with EVEX), `PMADDWD` pairs 16x16->32 add (no overflow except 0x8000*0x8000 twice).
- **17 `std-transforms-library.md`**: SDM Vol.2 `VPERMT2PS` (AVX512F), `VFMADDSUB231PS`, `MULX`; modular reduction by `CMOVAE` is branch-free and constant time.
- **18 `std-ml-library.md`**: SDM Vol.2 `VDPBF16PS`, `VCVTNEPS2BF16` (round-to-nearest-even; denormal and MXCSR behaviour: verify against SDM Vol.2, gap G1).
- **19 `std-ml-preprocessing-features-library.md`**: SDM Vol.2 `VPCMPEQD` (VEX form to YMM; EVEX form writes an opmask K), `KMOVW` (AVX512F).
- **20 `std-ml-linear-svm-neighbors-library.md`**: SDM Vol.2 `VPCOMPRESSD` (AVX512F), `VPMINUD`; `VPERMD` (AVX2) for table lookups.
- **21 `std-ml-trees-ensembles-library.md`**: SDM Vol.2 `VPGATHERDD` (AVX2), `VBLENDMPS` (AVX512F); gathers load elements in index order, results do not depend on timing.
- **22 `std-ml-unsupervised-manifold-library.md`**: SDM Vol.2 `VPBLENDD` (AVX2), `VMINPS`: returns second operand on NaN, so inputs are NaN-checked first.
- **23 `std-ml-eval-pipelines-datasets-library.md`**: SDM Vol.2 `POPCNT`, `PSHUFB` (SSSE3), `XADD` with LOCK prefix is a full barrier (Vol.3A §8.2).
- **24 `std-dl-library.md`**: SDM Vol.2 `CMPXCHG16B` (CPUID.1:ECX[13], 16-byte aligned operand else `#GP`), `ENDBR64` (CET-IBT landing pad), [arch](../vetra-bootstrap-arch-x86-64.md) §4, §7.3.
- **25 `std-dl-layers-functional-library.md`**: SDM Vol.2 `VSCALEFPS`, `VGETEXPPS` (AVX512F), `TDPBSSD`; [arch](../vetra-bootstrap-arch-x86-64.md) §5.2 for tile shapes (16 rows x 64 B, 8 tiles).
- **26 `std-dl-optimizers-schedules-library.md`**: SDM Vol.2 `VMOVNTPS` + `SFENCE` (non-temporal stores are weakly ordered); `CLWB` (CPUID.7:EBX[24]) writes back a line without evicting it.
- **27 `std-dl-data-amp-distributions-library.md`**: SDM Vol.2 `VCVTPS2PH` imm8 bits 1:0 select rounding when bit 2 is clear; `VFPCLASSPS` (AVX512DQ, CPUID.7:EBX[17]); F16C is CPUID.1:ECX[29].
- **28 `std-dl-distributed-compiler-deploy-library.md`**: SDM Vol.2 `SFENCE`; Linux `futex` 202 and `clone3` 435 ([arch](../vetra-bootstrap-arch-x86-64.md) §2.1.1).
- **29 `std-dl-domains-vision-text-audio-library.md`**: SDM Vol.2 `VPERMILPS`, `VCVTTPS2DQ` (truncating; out-of-range yields 0x80000000 "integer indefinite", so saturation is explicit).
- **30 `std-dataloader-and-tensordata-library.md`**: Linux syscalls `io_uring_setup/enter/register` 425/426/427, `madvise` 28, `mlock` 149; SDM Vol.2 `PREFETCHT0`/`PREFETCHNTA` are hints and never change results.
- **31 `std-model-format-and-serialization-library.md`**: SDM Vol.2 `CRC32` is CRC32C (Castagnoli, poly 0x1EDC6F41, reflected 0x82F63B78); `MOVBE` (CPUID.1:ECX[22]); Linux `fdatasync` 75.
- **32 `std-quantization-compression-library.md`**: SDM Vol.2 `VPDPBUSD` (u8 x s8, wraps), `VPDPBUSDS` (saturates), `VPMADD52LUQ`; AMX `TDPBSSD/TDPBSUD/TDPBUSD/TDPBUUD`.
- **33 `ode-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VODE"` is the dword `0x45444F56`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8251..E8258.
- **34 `pde-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VPDE"` is the dword `0x45445056`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8261..E8268.
- **35 `gradient-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VGT1"` is the dword `0x31544756`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E12600..E12619.
- **36 `integral-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VIT1"` is the dword `0x31544956`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8129..E8140.
- **37 `limit-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VLIM"` is the dword `0x4D494C56`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8221..E8228.
- **38 `residue-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VRES"` is the dword `0x53455256`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8331..E8338.
- **39 `curl-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VCRL"` is the dword `0x4C524356`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8231..E8238.
- **40 `divergence-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VDIV"` is the dword `0x56494456`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8241..E8248.
- **41 `factor-expand-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VFEX"` is the dword `0x58454656`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8281..E8288.
- **42 `solve-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VSOL"` is the dword `0x4C4F5356`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8271..E8278.
- **43 `eigen-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VEIG"` is the dword `0x47494556`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8301..E8308.
- **44 `matrix-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VMAT"` is the dword `0x54414D56`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8291..E8298.
- **45 `partial-fraction-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VPFE"` is the dword `0x45465056`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8197..E8204.
- **46 `sequence-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VSEQ"` is the dword `0x51455356`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8205..E8212.
- **47 `series-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VSER"` is the dword `0x52455356`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8213..E8220.
- **48 `fourier-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VFT1"` is the dword `0x31544656`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8141..E8152.
- **49 `hankel-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VHNK"` is the dword `0x4B4E4856`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8321..E8328.
- **50 `inv-fourier-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VIFT"` is the dword `0x54464956`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8153..E8164.
- **51 `inv-laplace-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VILT"` is the dword `0x544C4956`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8173..E8180.
- **52 `inv-z-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VIZT"` is the dword `0x545A4956`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8189..E8196.
- **53 `laplace-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VLT1"` is the dword `0x31544C56`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8165..E8176.
- **54 `mellin-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VMEL"` is the dword `0x4C454D56`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8311..E8318.
- **55 `z-tree-container.md`**: The container is a frozen arena opened by `mmap` (Linux `mmap` = 9, `fstat` = 5); magic `"VZT1"` is the dword `0x31545A56`, CRC32C is the SSE4.2 `CRC32` instruction (SDM Vol.2 `CRC32`, Castagnoli polynomial) and root publication is the single `LOCK CMPXCHG` of Vol.3A §8.2; band E8181..E8188.
- **56 `ode.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **57 `pde.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **58 `derivatives.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **59 `integrals.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **60 `limits.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **61 `residues.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **62 `curl.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **63 `divergence.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **64 `factor-expand.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **65 `solve.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **66 `eigen.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **67 `matrix.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **68 `partial-fractions.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **69 `sequences.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **70 `series.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **71 `fourier-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **72 `hankel-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **73 `inv-fourier-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **74 `inv-laplace-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **75 `inv-z-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **76 `laplace-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **77 `mellin-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **78 `z-transforms.md`**: Catalog scanning is byte search: `PCMPEQB`/`VPCMPEQB` against 0x0A, `PMOVMSKB`/`VPMOVMSKB` to a bit mask and `TZCNT` (BMI1) or `BSF` to walk it (SDM Vol.2); SHA-NI `SHA256RNDS2` is CPUID.7:EBX[29]. Nothing here executes at run time.
- **79 `derivatives-id-map.md`**: Bit fields are extracted with `MOVZX`, `SHR` and `AND`; the little-endian word layout puts the 16-bit pattern id in the low two bytes (SDM Vol.1 memory-operand ordering), so an unaligned `MOV r32, m32` suffices.
- **80 `gradient-shadow-tree-engine.md`**: Whole 16-byte records move with `MOVDQU` (SSE2, baseline); on TSO (Vol.3A §8.2) a release store is a plain `MOV` and `LOCK CMPXCHG` is the one bounded commit used when several writers can race.

---

# 5. Seed snippets

Each block is self-contained (labels local, no macros, no external symbols), Intel syntax, comments with `#`. They are the exact primitives the table cells refer to as "snippet N".

## 5.1 Snippet 1: MXCSR default environment, bit-pattern moves (no x87)

Rows 1-17, 18-32. Run once per output program at start-up and after any `with_round` scope.

```asm
# fp env: force MXCSR = 0x1F80 (FTZ=bit15 and DAZ=bit6 clear), then verify
vetra_fp_env_init:
    sub     rsp, 8
    mov     dword ptr [rsp], 0x1F80       # RC=00 (nearest-even), all exceptions masked, FTZ=0, DAZ=0
    ldmxcsr dword ptr [rsp]
    stmxcsr dword ptr [rsp]               # read back: a hypervisor/loader may not honour the write
    mov     eax, dword ptr [rsp]
    and     eax, 0x8040                   # FTZ | DAZ
    setnz   al
    movzx   eax, al                       # 0 = environment is IEEE-default, 1 = non-deterministic
    add     rsp, 8
    ret
# Bit-pattern helpers (no x87 anywhere): f64 <-> u64 through MOVQ
vetra_f64_bits:
    movq    rax, xmm0
    ret
vetra_bits_f64:
    movq    xmm0, rdi
    ret
```

## 5.2 Snippet 2: CPU gate: CPUID plus XGETBV mask

All rows that name a gate. Result bits: 0 AVX2+FMA3, 1 AVX-512 F/DQ/BW/VL, 2 BMI2+ADX, 3 AVX512_BF16, 4 AVX512_VNNI, 5 AMX (before the permission request), 6 SSE4.2.

```asm
# CPU gate: returns a feature mask in RAX; bit0 AVX2+FMA, bit1 AVX-512 (F,DQ,BW,VL), bit2 BMI2+ADX,
# bit3 AVX512_BF16, bit4 AVX512_VNNI, bit5 AMX (TILE,BF16,INT8) before permission, bit6 SSE4.2 crc32
vetra_cpu_gate:
    push    rbx
    push    r12
    xor     r12d, r12d                    # r12 = result mask
    xor     eax, eax
    cpuid                                 # eax = max basic leaf
    mov     r8d, eax
    cmp     r8d, 7
    jb      .done                         # no leaf 7: baseline only
    mov     eax, 1
    cpuid
    mov     r9d, ecx                      # leaf1.ECX
    xor     r10d, r10d                    # r10 = XCR0 low dword (0 if OSXSAVE=0)
    bt      r9d, 27                       # OSXSAVE
    jnc     .nox
    xor     ecx, ecx
    xgetbv                                # EDX:EAX = XCR0
    mov     r10d, eax
.nox:
    mov     eax, 7
    xor     ecx, ecx
    cpuid                                 # leaf 7 sub 0: EBX, ECX, EDX
    mov     r11d, eax                     # max sub-leaf of leaf 7
    mov     esi, ebx                      # leaf7.EBX
    mov     edi, edx                      # leaf7.EDX
    mov     r8d, ecx                      # leaf7.ECX
    bt      r9d, 20                       # SSE4.2
    jnc     .a
    or      r12d, 0x40
.a: mov     eax, r10d
    and     eax, 6                        # XCR0 bits 1,2: SSE and AVX state
    cmp     eax, 6
    jne     .b
    bt      r9d, 28                       # AVX
    jnc     .b
    bt      r9d, 12                       # FMA
    jnc     .b
    bt      esi, 5                        # AVX2
    jnc     .b
    or      r12d, 1
.b: bt      esi, 8                        # BMI2
    jnc     .c
    bt      esi, 19                       # ADX
    jnc     .c
    or      r12d, 4
.c: mov     eax, r10d
    and     eax, 0xE6                     # XCR0 bits 1,2,5,6,7
    cmp     eax, 0xE6
    jne     .e
    mov     eax, esi
    and     eax, 0xC0030000               # F(16) DQ(17) BW(30) VL(31)
    cmp     eax, 0xC0030000
    jne     .e
    or      r12d, 2
    bt      r8d, 11                       # AVX512_VNNI (leaf7.0 ECX)
    jnc     .d
    or      r12d, 0x10
.d: test    r11d, r11d                    # leaf 7 sub 1 exists only if max sub-leaf >= 1
    jz      .e
    mov     eax, 7
    mov     ecx, 1
    cpuid
    bt      eax, 5                        # AVX512_BF16 (leaf7.1 EAX)
    jnc     .e
    or      r12d, 8
.e: mov     eax, r10d
    and     eax, 0x60000                  # XCR0 bits 17,18: TILECFG, TILEDATA
    cmp     eax, 0x60000
    jne     .done
    mov     eax, edi
    and     eax, 0x3400000                # EDX bits 22 (AMX-BF16), 24 (AMX-TILE), 25 (AMX-INT8)
    cmp     eax, 0x3400000
    jne     .done
    or      r12d, 0x20
.done:
    mov     eax, r12d
    pop     r12
    pop     rbx
    ret
```

## 5.3 Snippet 3: Bignum multiply-accumulate row: MULX + ADCX/ADOX and the baseline MUL/ADC twin

Rows 2, 12, 41, 45. The two routines must return identical limbs.

```asm
# r[0..n) += a[0..n) * b ; returns the carry-out limb in RAX.  SysV: RDI=r, RSI=a, RDX=n, RCX=b
# Path 1 needs BMI2+ADX (mask bit2 of vetra_cpu_gate): MULX does not touch flags, ADCX uses only CF, ADOX only OF.
vetra_bn_addmul1_adx:
    mov     r8, rdx                       # r8 = n
    mov     rdx, rcx                      # MULX takes its implicit multiplicand from RDX = b
    mov     rcx, r8                       # LOOP counter
    xor     r10d, r10d                    # r10 = high limb carried to the next position
    xor     eax, eax                      # XOR clears CF and OF: both chains start at zero
    jrcxz   .out
.l: mulx    r9, r8, qword ptr [rsi]       # r9:r8 = a[i] * b   (r9 high, r8 low)
    lea     rsi, [rsi + 8]
    adcx    r8, r10                       # chain 1 (CF): add previous high limb
    adox    r8, qword ptr [rdi]           # chain 2 (OF): add r[i]
    mov     qword ptr [rdi], r8
    lea     rdi, [rdi + 8]
    mov     r10, r9
    loop    .l                            # LOOP decrements RCX without touching flags
.out:
    mov     r11d, 0                       # MOV leaves CF/OF intact
    adcx    r10, r11                      # fold the last CF
    adox    r10, r11                      # fold the last OF
    mov     rax, r10
    ret

# Path 2: baseline x86-64 (MUL + ADC), identical results; selected when ADX or BMI2 is absent.
vetra_bn_addmul1_base:
    mov     r8, rdx                       # r8 = n
    mov     r9, rcx                       # r9 = b
    xor     r10d, r10d                    # carry limb
    test    r8, r8
    jz      .z
.m: mov     rax, qword ptr [rsi]
    mul     r9                            # RDX:RAX = a[i] * b
    add     rax, r10
    adc     rdx, 0
    add     qword ptr [rdi], rax
    adc     rdx, 0
    mov     r10, rdx
    add     rsi, 8
    add     rdi, 8
    dec     r8
    jnz     .m
.z: mov     rax, r10
    ret
```

## 5.4 Snippet 4: Reproducible f64 sum: fixed 8-lane tree on AVX2 and on baseline SSE2

Rows 4, 6, 9, 14 and every reduction. The two routines are bit-identical by construction.

```asm
# Reproducible f64 sum.  Canonical order (independent of vector width and thread count):
# element i goes to logical lane i mod 8, lanes accumulate in index order, then the fixed tree
# ((L0+L1)+(L2+L3)) + ((L4+L5)+(L6+L7)).  No FMA, no reassociation.  RDI = p, RSI = n -> XMM0
vetra_sum_f64_avx2:
    vxorpd  ymm0, ymm0, ymm0              # lanes 0..3 (+0.0 is the identity of the spec)
    vxorpd  ymm1, ymm1, ymm1              # lanes 4..7
    mov     rcx, rsi
    shr     rcx, 3                        # full 8-element blocks
    jz      .tail
.b: vaddpd  ymm0, ymm0, ymmword ptr [rdi]
    vaddpd  ymm1, ymm1, ymmword ptr [rdi + 32]
    add     rdi, 64
    dec     rcx
    jnz     .b
.tail:
    sub     rsp, 72                       # 64-byte lane image + alignment pad
    vmovupd ymmword ptr [rsp], ymm0
    vmovupd ymmword ptr [rsp + 32], ymm1
    and     rsi, 7                        # remaining elements go to lanes 0..rem-1, in order
    xor     rcx, rcx
.t: cmp     rcx, rsi
    jae     .fold
    vmovsd  xmm2, qword ptr [rsp + rcx*8]
    vaddsd  xmm2, xmm2, qword ptr [rdi + rcx*8]
    vmovsd  qword ptr [rsp + rcx*8], xmm2
    inc     rcx
    jmp     .t
.fold:
    vmovupd ymm0, ymmword ptr [rsp]       # L0..L3
    vmovupd ymm1, ymmword ptr [rsp + 32]  # L4..L7
    vhaddpd ymm2, ymm0, ymm1              # [L0+L1, L4+L5, L2+L3, L6+L7]
    vextractf128 xmm3, ymm2, 1            # [L2+L3, L6+L7]
    vaddpd  xmm2, xmm2, xmm3              # [(L0+L1)+(L2+L3), (L4+L5)+(L6+L7)]
    vhaddpd xmm0, xmm2, xmm2              # final pair
    add     rsp, 72
    vzeroupper                            # SDM Vol.1 15.3: no AVX/SSE transition penalty on return
    ret

# Same lane assignment on baseline SSE2 (4 accumulators of 2 lanes): bit-identical to the AVX2 routine.
vetra_sum_f64_sse2:
    xorpd   xmm0, xmm0                    # L0,L1
    xorpd   xmm1, xmm1                    # L2,L3
    xorpd   xmm2, xmm2                    # L4,L5
    xorpd   xmm3, xmm3                    # L6,L7
    mov     rcx, rsi
    shr     rcx, 3
    jz      .tl
.s: addpd   xmm0, xmmword ptr [rdi]
    addpd   xmm1, xmmword ptr [rdi + 16]
    addpd   xmm2, xmmword ptr [rdi + 32]
    addpd   xmm3, xmmword ptr [rdi + 48]
    add     rdi, 64
    dec     rcx
    jnz     .s
.tl:
    sub     rsp, 72
    movupd  xmmword ptr [rsp], xmm0
    movupd  xmmword ptr [rsp + 16], xmm1
    movupd  xmmword ptr [rsp + 32], xmm2
    movupd  xmmword ptr [rsp + 48], xmm3
    and     rsi, 7
    xor     rcx, rcx
.u: cmp     rcx, rsi
    jae     .fd
    movsd   xmm4, qword ptr [rsp + rcx*8]
    addsd   xmm4, qword ptr [rdi + rcx*8]
    movsd   qword ptr [rsp + rcx*8], xmm4
    inc     rcx
    jmp     .u
.fd:
    movsd   xmm0, qword ptr [rsp]         # L0
    addsd   xmm0, qword ptr [rsp + 8]     # L0+L1
    movsd   xmm1, qword ptr [rsp + 16]
    addsd   xmm1, qword ptr [rsp + 24]    # L2+L3
    addsd   xmm0, xmm1                    # (L0+L1)+(L2+L3)
    movsd   xmm2, qword ptr [rsp + 32]
    addsd   xmm2, qword ptr [rsp + 40]    # L4+L5
    movsd   xmm3, qword ptr [rsp + 48]
    addsd   xmm3, qword ptr [rsp + 56]    # L6+L7
    addsd   xmm2, xmm3
    addsd   xmm0, xmm2
    add     rsp, 72
    ret
```

## 5.5 Snippet 5: Canonical NaN for compare and hash (f32 and f64)

Rows 1, 2 and every determinism check that hashes floats.

```asm
# Canonical NaN (SSE2 baseline).  SSE produces the "QNaN floating-point indefinite" 0xFFC00000 / 0xFFF8000000000000
# (sign set) for invalid operations; Vetra compares and hashes the canonical 0x7FC00000 / 0x7FF8000000000000.
# f64: XMM0 in/out.   mask = CMPUNORD(x,x) is all-ones exactly when x is a NaN of any payload.
vetra_canon_nan_f64:
    movapd  xmm1, xmm0
    cmpunordsd xmm1, xmm1                 # mask
    mov     rax, 0x7FF8000000000000
    movq    xmm2, rax
    andpd   xmm2, xmm1                    # canonical bits where NaN
    andnpd  xmm1, xmm0                    # original bits elsewhere
    orpd    xmm1, xmm2
    movapd  xmm0, xmm1
    ret
vetra_canon_nan_f32:
    movaps  xmm1, xmm0
    cmpunordss xmm1, xmm1
    mov     eax, 0x7FC00000
    movd    xmm2, eax
    andps   xmm2, xmm1
    andnps  xmm1, xmm0
    orps    xmm1, xmm2
    movaps  xmm0, xmm1
    ret
```

## 5.6 Snippet 6: Tree-container primitives: open check (magic + CRC32C), bitwise CRC32C, perfect-hash lookup, jump-table dispatch, EBR pin, copy-on-write publish

Rows 33-55 (and 31 for CRC32C).

```asm
# Tree-container open check.  RDI = base of the mapped file, ESI = expected 4-byte magic (little-endian dword),
# RDX = byte count covered by the CRC (multiple of 8), RCX = pointer to the stored CRC32C (u32).
# Returns EAX = 0 ok, 1 bad magic, 2 CRC mismatch.  CRC32C = Castagnoli, reflected poly 0x82F63B78, init/xorout 0xFFFFFFFF.
vetra_vtree_open_check:
    cmp     dword ptr [rdi], esi          # "VGT1" = 0x31544756, "VLT1" = 0x31544C56, ...
    jne     .badmagic
    mov     r8d, 0xFFFFFFFF
    lea     r9, [rdi + rdx]
.q: cmp     rdi, r9
    jae     .fin
    crc32   r8, qword ptr [rdi]           # SSE4.2 (leaf 1 ECX bit 20): 64-bit step of CRC32C
    add     rdi, 8
    jmp     .q
.fin:
    not     r8d
    cmp     r8d, dword ptr [rcx]
    jne     .badcrc
    xor     eax, eax
    ret
.badmagic:
    mov     eax, 1
    ret
.badcrc:
    mov     eax, 2
    ret

# Baseline (no SSE4.2) bit-serial CRC32C over the same range: identical result, used by the seed-grade verifier.
vetra_crc32c_bitwise:
    mov     eax, 0xFFFFFFFF
    lea     r9, [rdi + rsi]               # RDI = p, RSI = n bytes
.by:cmp     rdi, r9
    jae     .e
    movzx   edx, byte ptr [rdi]
    xor     eax, edx
    mov     ecx, 8
.bt:mov     edx, eax
    shr     eax, 1
    and     edx, 1
    neg     edx                           # 0 or 0xFFFFFFFF
    and     edx, 0x82F63B78
    xor     eax, edx
    dec     ecx
    jnz     .bt
    inc     rdi
    jmp     .by
.e: not     eax
    ret

# Path A of the perfect-hash head index (gradient-tree-container 7.1).  RDI -> { u64 nb; u64 nslots; u16* disp; u16* fp; u32* leaf }
# RSI = H0(key), RDX = H1(key), ECX = fp16(key).  Returns EAX = leaf ordinal or 0xFFFFFFFF.
# The two reductions are the spec's `%` (DIV), not a multiply-shift: a different mapping would change every slot.
vetra_phf_lookup:
    mov     r8, rdx                       # r8 = H1
    mov     r9d, ecx                      # r9 = fp16
    mov     rax, rsi
    xor     edx, edx
    div     qword ptr [rdi]               # RDX = H0 mod nb
    mov     r10, qword ptr [rdi + 16]
    movzx   eax, word ptr [r10 + rdx*2]   # d = displacement[h0]
    xor     rax, r8                       # H1 ^ d
    xor     edx, edx
    div     qword ptr [rdi + 8]           # RDX = slot
    mov     r10, qword ptr [rdi + 24]
    movzx   eax, word ptr [r10 + rdx*2]
    cmp     eax, r9d                      # one 16-bit compare rejects foreign keys
    jne     .miss
    mov     r10, qword ptr [rdi + 32]
    mov     eax, dword ptr [r10 + rdx*4]
    ret
.miss:
    mov     eax, 0xFFFFFFFF
    ret

# Rule-bytecode dispatch with 32-bit relative jump-table entries (PIE, zero relocations).  RDI = opcode, returns EAX = handler id.
vetra_rule_dispatch:
    cmp     rdi, 3
    ja      .bad
    lea     rcx, [rip + .tbl]
    movsxd  rax, dword ptr [rcx + rdi*4]
    add     rax, rcx
    jmp     rax
    .balign 4
.tbl:
    .long   .op0 - .tbl
    .long   .op1 - .tbl
    .long   .op2 - .tbl
    .long   .op3 - .tbl
.op0:
    endbr64                               # IBT landing pad when CET is enabled
    xor     eax, eax
    ret
.op1:
    endbr64
    mov     eax, 1
    ret
.op2:
    endbr64
    mov     eax, 2
    ret
.op3:
    endbr64
    mov     eax, 3
    ret
.bad:
    mov     eax, 0xFFFFFFFF
    ret

# Reader pin and copy-on-write publish.  TSO lets a later load pass an earlier store, so the pin must be a full barrier: XCHG.
# RDI = &slot (u64 epoch), RSI = epoch.
vetra_ebr_pin:
    xchg    qword ptr [rdi], rsi
    ret
# RDI = &root (packed epoch:32 | arena:32), RSI = expected, RDX = desired.  Returns EAX = 1 if published, else 0 (E.. epoch-stale).
vetra_cow_publish:
    mov     rax, rsi
    lock cmpxchg qword ptr [rdi], rdx     # the single SYNC-GATE commit
    sete    al
    movzx   eax, al
    ret
```

## 5.7 Snippet 7: Catalog key and pattern id, and the seed-expressible 64x64->128 multiply

Rows 1, 2, 35, 79 (and the Stage-1 soft-float folder).

```asm
# key32 of a catalog expression: FNV-1a 32 over the bytes with ASCII whitespace (0x20,0x09,0x0A,0x0D) removed.
# RDI = p, RSI = n -> EAX.  offset basis 0x811C9DC5, prime 0x01000193.  Integer-only: valid in the Vetra-0 seed (imul).
vetra_key32_fnv1a:
    mov     eax, 0x811C9DC5
    test    rsi, rsi
    jz      .r
.l: movzx   edx, byte ptr [rdi]
    inc     rdi
    cmp     edx, 0x20
    je      .s
    cmp     edx, 0x09
    je      .s
    cmp     edx, 0x0A
    je      .s
    cmp     edx, 0x0D
    je      .s
    xor     eax, edx
    imul    eax, eax, 0x01000193
.s: dec     rsi
    jnz     .l
.r: ret

# Pattern word (derivatives-id-map 1): bank = bits 31..16, block = bits 15..8, slot = bits 7..0.
# EDI = word -> EAX = bank | block<<16 | slot<<24 packed, EDX = 1 if the id is the invalid sentinel 0xFFFF (or bank 0xFFFF).
vetra_pattern_decode:
    mov     eax, edi
    shr     eax, 16                       # bank
    movzx   ecx, di                       # pid
    mov     edx, ecx
    shr     edx, 8                        # block
    shl     edx, 16
    or      eax, edx
    movzx   edx, dil                      # slot
    shl     edx, 24
    or      eax, edx
    xor     edx, edx
    cmp     ecx, 0xFFFF
    sete    dl
    ret

# 64x64 -> 128 multiply using ONLY what Vetra-0 can say (`*` = low 64 bits via IMUL, `&`, `>&s`, `+`):
# the building block of the Stage-1 soft-float literal folder.  RDI = a, RSI = b -> RAX = low, RDX = high.
vetra_mul64_wide_seed:
    mov     r8d, edi                      # a0
    shr     rdi, 32                       # a1
    mov     r9d, esi                      # b0
    shr     rsi, 32                       # b1
    mov     rax, r8
    imul    rax, r9                       # p00 = a0*b0
    mov     rcx, r8
    imul    rcx, rsi                      # p01 = a0*b1
    mov     rdx, rdi
    imul    rdx, r9                       # p10 = a1*b0
    imul    rdi, rsi                      # p11 = a1*b1
    mov     r10, rax
    shr     r10, 32                       # p00 >> 32
    mov     r11d, ecx                     # p01 & M
    add     r10, r11
    mov     r11d, edx                     # p10 & M
    add     r10, r11                      # mid
    mov     r8d, eax                      # p00 & M
    mov     r9, r10
    shl     r9, 32
    or      r8, r9                        # low 64 bits
    shr     rcx, 32
    shr     rdx, 32
    add     rdi, rcx
    add     rdi, rdx
    shr     r10, 32
    add     rdi, r10                      # high 64 bits
    mov     rax, r8
    mov     rdx, rdi
    ret
```

## 5.8 Snippet 8: Polynomial evaluation: explicit FMA versus separate multiply-add

Rows 1, 3, 9, 12 and the numeric leaves of rows 37, 41, 42, 46, 47, 55.

```asm
# Polynomial evaluation, ascending-power coefficients c[0..n] (spec order), Horner from the top.  RDI = c, RSI = n (degree), XMM0 = x.
# Variant A: explicit fused multiply-add (FMA3, leaf 1 ECX bit 12).  One rounding per step: matches the spec's `fma`.
vetra_horner_fma:
    vmovapd xmm1, xmm0                    # x
    vmovsd  xmm0, qword ptr [rdi + rsi*8] # acc = c[n]
.f: test    rsi, rsi
    jz      .d
    dec     rsi
    vfmadd213sd xmm0, xmm1, qword ptr [rdi + rsi*8]   # acc = acc*x + c[i]  (xmm0 = xmm0*xmm1 + m64)
    jmp     .f
.d: ret
# Variant B: separate multiply and add (two roundings), baseline SSE2.  A spec that writes `a*b + c` must lower to THIS,
# never to variant A, or x86-64-v1 and v3 builds disagree (no silent contraction).
vetra_horner_sse2:
    movapd  xmm1, xmm0
    movsd   xmm0, qword ptr [rdi + rsi*8]
.g: test    rsi, rsi
    jz      .e
    dec     rsi
    mulsd   xmm0, xmm1
    addsd   xmm0, qword ptr [rdi + rsi*8]
    jmp     .g
.e: ret
```

## 5.9 Snippet 9: AVX512_VNNI int8 dot and AVX512_BF16 conversion/dot

Rows 18, 27, 32.

```asm
# int8 dot with AVX512_VNNI: acc(i32 x16) += sum over 4 bytes of u8(a) * s8(b).  RDI = a (u8, 64 B blocks), RSI = b (s8),
# RDX = blocks, RCX = out (16 x i32 partial sums; the caller reduces them in a fixed lane order).
# VPDPBUSD wraps (no saturation) and is exact in int32; VPDPBUSDS saturates and is NOT used by the deterministic path.
# Gate: mask bit1 and bit4 of vetra_cpu_gate.
vetra_dot_u8s8_vnni:
    vpxord  zmm0, zmm0, zmm0
    test    rdx, rdx
    jz      .e
.l: vmovdqu8 zmm1, zmmword ptr [rdi]
    vpdpbusd zmm0, zmm1, zmmword ptr [rsi]
    add     rdi, 64
    add     rsi, 64
    dec     rdx
    jnz     .l
.e: vmovdqu32 zmmword ptr [rcx], zmm0
    vzeroupper                            # after the store: VZEROUPPER zeroes bits 255:128 of every vector register
    ret
# BF16 conversion and dot (AVX512_BF16, leaf 7 sub 1 EAX bit 5).  VCVTNEPS2BF16 rounds to nearest-even and ignores MXCSR;
# VDPBF16PS treats denormal inputs as zero and flushes denormal results regardless of MXCSR (verify against SDM Vol.2).
# RDI = fp32 x16 in, RSI = bf16 x16 out, RDX/RCX = bf16 x32 vectors a,b, R8 = fp32 acc x16 in/out.
vetra_bf16_convert16:
    vmovups zmm0, zmmword ptr [rdi]
    vcvtneps2bf16 ymm1, zmm0              # 16 x fp32 -> 16 x bf16 (RNE)
    vmovdqu ymmword ptr [rsi], ymm1
    vzeroupper
    ret
vetra_bf16_dot32:
    vmovups zmm0, zmmword ptr [r8]
    vmovdqu64 zmm1, zmmword ptr [rdx]
    vdpbf16ps zmm0, zmm1, zmmword ptr [rcx]   # acc += a[2i]*b[2i] + a[2i+1]*b[2i+1] per fp32 lane
    vmovups zmmword ptr [r8], zmm0
    vzeroupper
    ret
```

## 5.10 Snippet 10: AMX bring-up: permission request and one int8 tile product

Rows 13, 14, 25, 32, 43.

```asm
# AMX bring-up on Linux x86-64.  Step 1: ask the kernel for the dynamically enabled XTILEDATA state (feature 18).
# arch_prctl is syscall 158; ARCH_REQ_XCOMP_PERM = 0x1023.  Without it the first tile instruction raises SIGILL (Linux 5.16+).
# Returns EAX = 0 granted, otherwise -errno (-EINVAL/-ENXIO/-EOPNOTSUPP: the gate falls back to AVX512_VNNI / AVX2).
vetra_amx_request_perm:
    mov     edi, 0x1023                   # ARCH_REQ_XCOMP_PERM
    mov     esi, 18                       # XFEATURE_XTILEDATA
    mov     eax, 158                      # arch_prctl
    syscall                               # clobbers RCX and R11
    ret

# Step 2: int8 16x16 (C, int32) += A (16x64 s8) * B (64x16 s8 in VNNI layout), one TDPBSSD.  Palette 1: 8 tiles, <= 16 rows x 64 B.
# RDI = &C (row stride 64 B), RSI = &A (stride 64 B), RDX = &B (stride 64 B).  The three tile operands must be distinct (else #UD).
# Not for the deterministic reduction mode unless the reference path models the same arithmetic: int8 -> int32 is exact, so the
# integer variants ARE deterministic; the BF16/FP16 tile variants flush denormals (see the row text).
vetra_amx_tdpbssd_16x16:
    push    rbp
    mov     rbp, rsp
    sub     rsp, 64                       # 64-byte TILECFG on the stack
    vpxor   xmm0, xmm0, xmm0
    vmovdqu xmmword ptr [rsp], xmm0       # zero bytes 0..15 (palette_id=0 for now) ...
    vmovdqu xmmword ptr [rsp + 16], xmm0
    vmovdqu xmmword ptr [rsp + 32], xmm0
    vmovdqu xmmword ptr [rsp + 48], xmm0
    mov     byte ptr [rsp], 1             # palette_id = 1
    mov     word ptr [rsp + 16], 64       # colsb[0] = 64 (TMM0 = C: 16 x 16 int32)
    mov     word ptr [rsp + 18], 64       # colsb[1] (TMM1 = A)
    mov     word ptr [rsp + 20], 64       # colsb[2] (TMM2 = B)
    mov     byte ptr [rsp + 48], 16       # rows[0]
    mov     byte ptr [rsp + 49], 16       # rows[1]
    mov     byte ptr [rsp + 50], 16       # rows[2]
    ldtilecfg [rsp]
    mov     ecx, 64                       # stride register (SIB index, scale 1)
    tileloadd tmm0, [rdi + rcx]
    tileloadd tmm1, [rsi + rcx]
    tileloadd tmm2, [rdx + rcx]
    tdpbssd tmm0, tmm1, tmm2              # C += A * B, signed x signed int8, exact int32 accumulation
    tilestored [rdi + rcx], tmm0
    tilerelease                           # back to INIT state so XSAVE stays small
    vzeroupper
    leave
    ret
```

## 5.11 Snippet 11: Vectorised `exp`, `log`, `sin`/`cos` (scalar, AVX2+FMA, AVX-512), Horner versus Estrin, strict `rsqrt`

Rows 1 and 2, and every row whose specification evaluates `exp`, `log`, `sin`, `cos`, `tan`, `sinh`, `cosh`, `tanh` or their inverses (normative text: [`../../std/math/std-math-library.md`](../../std/math/std-math-library.md) Section 10; the SIMD library rules: [`../../std/systems/std-simd-library.md`](../../std/systems/std-simd-library.md) Section 5.2).

**Interface.** SysV ABI, leaf routines, no stack use. `exp`/`log`: `RDI` = source pointer, `RSI` = destination pointer, one group of 4 (`f64x4`), 1 (`f64x1`) or 8 (`f64x8`) doubles per call. `sincos`: `RDI` = source, `RSI` = sine destination, `RDX` = cosine destination, `EAX` = bit mask of lanes outside the fast range (`|x| >= 2^19`, `NaN`, `Inf`; `NaN`/`Inf` lanes already hold `NaN`, finite huge lanes must be redone by the Payne-Hanek helper, which this change does not provide: gap G9). All vector registers are clobbered; the AVX2 and AVX-512 forms end with `VZEROUPPER`. Preconditions: `MXCSR = 0x1F80` (snippet 1), the gate mask of snippet 2 (bit 0 for the `ymm` forms, bit 1 for the `zmm` forms). The constants of the first fence exist once per program; every kernel fence refers to them by name and assembles on its own (undefined symbols are resolved at link time). Each constant is a bit pattern, so no assembler decimal-to-binary conversion is involved.

**Contract.** FUSED profile: every `vfmadd*`/`vfnmadd*`/`vfmsub*` is a single rounding; products are never contracted by the assembler. Results are bit-identical for every width and for the scalar twin (Section 10.9 of the math spec).

Constants (all fences of this snippet use them; the coefficient arrays are the tables of math spec Section 10.5):

```asm
.section .rodata
.balign 8
# ---- shared constants (bit patterns; f64 unless noted) ----
vetra_k_one: .quad 0x3FF0000000000000   # 1.0
vetra_k_two: .quad 0x4000000000000000   # 2.0
vetra_k_half: .quad 0x3FE0000000000000   # 0.5
vetra_k_shift: .quad 0x4338000000000000   # 1.5 * 2^52: (t + S) - S = rint(t) for |t| < 2^51
vetra_k_absmask: .quad 0x7FFFFFFFFFFFFFFF
vetra_k_signmask: .quad 0x8000000000000000
vetra_k_neginf: .quad 0xFFF0000000000000
vetra_k_qnan: .quad 0x7FF8000000000000   # canonical quiet NaN
vetra_k_maxdbl: .quad 0x7FEFFFFFFFFFFFFF   # DBL_MAX
vetra_k_i_1: .quad 1   # int64 1
vetra_k_i_2047: .quad 2047   # int64
vetra_k_i_2048: .quad 2048   # int64
# ---- exp ----
vetra_k_exp_hi: .quad 0x4086300000000000   # clamp: exp(710) overflows
vetra_k_exp_lo: .quad 0xC087500000000000   # clamp: exp(-746) rounds to +0
vetra_k_log2e: .quad 0x3FF71547652B82FE   # RN(1/ln 2)
vetra_k_ln2_hi: .quad 0x3FE62E42FEFA3000   # ln 2 truncated to 41 bits (12 trailing zero bits: kd*hi exact for |kd| < 4096)
vetra_k_ln2_lo: .quad 0x3D53DE6AF278ECE6   # RN(ln 2 - hi)
vetra_k_exp_q: # Q(r) = (e^r - 1 - r)/r^2, coefficients q0..q9 ascending, minimax relative error 2^-56.3 on |r| <= ln(2)/2
    .quad 0x3FE000000000000A   # q0 = 0.5000000000000011
    .quad 0x3FC55555555554FA   # q1 = 0.16666666666666413
    .quad 0x3FA555555555088C   # q2 = 0.041666666666530267
    .quad 0x3F81111111127B9D   # q3 = 0.008333333333494336
    .quad 0x3F56C16C184266DE   # q4 = 0.001388888894359778
    .quad 0x3F2A01A012A69052   # q5 = 0.00019841269506770898
    .quad 0x3EFA0199A16DF60C   # q6 = 2.4801493136097612e-05
    .quad 0x3EC71DF253BE4167   # q7 = 2.7557586274666723e-06
    .quad 0x3E928AD68A509E1D   # q8 = 2.763023395101817e-07
    .quad 0x3E5AD7F77FEA9CB0   # q9 = 2.5000069565431402e-08
# ---- log ----
vetra_k_minnorm: .quad 0x0010000000000000   # 2^-1022
vetra_k_two54: .quad 0x4350000000000000   # 2^54
vetra_k_i_m54: .quad 0xFFFFFFFFFFFFFFCA   # int64 -54
vetra_k_bits075: .quad 0x3FE8000000000000   # bits of 0.75
vetra_k_i_800: .quad 0x800   # int64
vetra_k_mantmask: .quad 0x000FFFFFFFFFFFFF
vetra_k_log_l: # R(z) = (2 atanh(s) - 2 s)/(s z), z = s^2, coefficients l0..l7 ascending, minimax relative error 2^-61.4 on 0 <= z <= 1/25
    .quad 0x3FE555555555554F   # l0 = 0.666666666666666
    .quad 0x3FD999999999C0F7   # l1 = 0.4000000000005594
    .quad 0x3FD24924921EC0D9   # l2 = 0.28571428556007344
    .quad 0x3FCC71C7488D8EC4   # l3 = 0.2222222427618502
    .quad 0x3FC745C4C7AE5E12   # l4 = 0.1818166708951457
    .quad 0x3FC3B358BAF4A24A   # l5 = 0.15391072395984146
    .quad 0x3FC0DCF13AB50A09   # l6 = 0.1317426239639448
    .quad 0x3FC1B69ED0EA5C7E   # l7 = 0.1383856315703475
# ---- sin / cos ----
vetra_k_two_over_pi: .quad 0x3FE45F306DC9C883   # RN(2/pi)
vetra_k_pio2_1: .quad 0x3FF921FB54442D18   # RN(pi/2)
vetra_k_pio2_2: .quad 0x3C91A62633145C07   # RN(pi/2 - p1)
vetra_k_pio2_3: .quad 0xB91F1976B7ED8FBC   # RN(pi/2 - p1 - p2)
vetra_k_trig_lim: .quad 0x4120000000000000   # 2^19: fast range |x| < 2^19 (k < 2^20)
vetra_k_sin_s: # sin r = r + r^3 S(z), S = (sin r - r)/r^3, z = r^2, s0..s5 ascending, minimax relative error 2^-56.4 on |r| <= pi/4
    .quad 0xBFC5555555555548   # s0 = -0.1666666666666663
    .quad 0x3F8111111110F7D0   # s1 = 0.008333333333322118
    .quad 0xBF2A01A019BFDF03   # s2 = -0.0001984126982958954
    .quad 0x3EC71DE3567D4896   # s3 = 2.7557313621385676e-06
    .quad 0xBE5AE5E5A9291691   # s4 = -2.5050747762850355e-08
    .quad 0x3DE5D8FD1FCF0EC1   # s5 = 1.5896230157221844e-10
vetra_k_cos_c: # cos r = 1 - z/2 + z^2 C(z), C = (cos r - 1 + z/2)/z^2, c0..c5 ascending, minimax relative error 2^-59.6 on |r| <= pi/4
    .quad 0x3FA555555555554B   # c0 = 0.041666666666666595
    .quad 0xBF56C16C16C14F91   # c1 = -0.0013888888888873056
    .quad 0x3EFA01A019C844F5   # c2 = 2.4801587288851704e-05
    .quad 0xBE927E4F7EAC4BC6   # c3 = -2.755731417929674e-07
    .quad 0x3E21EE9D7B4E3F05   # c4 = 2.087570084197473e-09
    .quad 0xBDA8FA49A0861A9B   # c5 = -1.1358536521387682e-11
```
`exp` (4 lanes, AVX2+FMA). `NaN` survives the clamp because `x` is the second operand of `vmaxpd`/`vminpd`; the result is `(p * 2^k1) * 2^k2` with both powers of two built in the exponent field.

```asm
vetra_exp_f64x4:                          # rdi = src (4 x f64), rsi = dst (4 x f64)
    vmovupd       ymm0, ymmword ptr [rdi]
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_exp_lo]
    vmaxpd        ymm0, ymm1, ymm0   # clamp low; the second operand (x) is returned for NaN, so NaN survives
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_exp_hi]
    vminpd        ymm0, ymm1, ymm0   # clamp high; NaN survives
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_shift]
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_log2e]
    vmulpd        ymm1, ymm0, ymm1   # t = x * log2(e)
    vaddpd        ymm3, ymm1, ymm2   # t + 1.5*2^52: rint(t) sits in the low mantissa bits (round to nearest even)
    vsubpd        ymm1, ymm3, ymm2   # kd = rint(t) as f64
    vpsubq        ymm3, ymm3, ymm2   # k = bits(t + S) - bits(S), exact int64
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_ln2_hi]
    vfnmadd231pd  ymm0, ymm1, ymm4   # rh = x - kd*ln2_hi (exact)
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_ln2_lo]
    vmovapd       ymm6, ymm0
    vfnmadd231pd  ymm0, ymm1, ymm4   # r = rh - kd*ln2_lo (one rounding)
    vsubpd        ymm6, ymm6, ymm0   # rh - r (exact)
    vfnmadd231pd  ymm6, ymm1, ymm4   # rl = (rh - r) - kd*ln2_lo: the rounding error of r
    vbroadcastsd  ymm5, qword ptr [rip + vetra_k_exp_q + 72]   # q9
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 64]   # q8
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 56]   # q7
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 48]   # q6
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 40]   # q5
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 32]   # q4
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 24]   # q3
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 16]   # q2
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 8]   # q1
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 0]   # q0
    vfmadd213pd   ymm5, ymm0, ymm4   # Horner: acc = acc*r + q_i
    vmulpd        ymm7, ymm0, ymm0   # r2 = r*r
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_one]
    vaddpd        ymm8, ymm4, ymm0   # s = 1 + r
    vsubpd        ymm9, ymm8, ymm4   # s - 1
    vsubpd        ymm9, ymm0, ymm9   # err = r - (s - 1): exact (Fast2Sum, |r| < 1)
    vfmadd213pd   ymm5, ymm7, ymm9   # tail = Q*r2 + err
    vaddpd        ymm5, ymm5, ymm6   # tail += rl
    vaddpd        ymm5, ymm8, ymm5   # p = s + tail  (e^r, the only large rounding), p in [0.70, 1.42]
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_i_2048]
    vpaddq        ymm6, ymm3, ymm4   # k + 2048 > 0
    vpsrlq        ymm6, ymm6, 1   # B = floor(k/2) + 1024
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_i_1]
    vpsubq        ymm7, ymm6, ymm7   # e1 = floor(k/2) + 1023
    vpsllq        ymm7, ymm7, 52   # s1 = 2^floor(k/2)
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_i_2047]
    vpsubq        ymm9, ymm3, ymm6
    vpaddq        ymm8, ymm9, ymm8   # e2 = k - floor(k/2) + 1023
    vpsllq        ymm8, ymm8, 52   # s2 = 2^(k - floor(k/2))
    vmulpd        ymm5, ymm5, ymm7   # p*s1 is exact (normal)
    vmulpd        ymm5, ymm5, ymm8   # the only rounding of the scaling step
    vmovupd       ymmword ptr [rsi], ymm5
    vzeroupper
    ret
```
`log` (4 lanes, AVX2+FMA). The interval is `[3/4, 3/2)`; the 12-bit exponent field is sign-extended with `xor`/`sub` because AVX2 has no 64-bit arithmetic shift; three masks (`x == 0`, `x < 0`, `x` above `DBL_MAX` or `NaN`) are applied after the polynomial.

```asm
vetra_log_f64x4:                          # rdi = src (4 x f64), rsi = dst (4 x f64)
    vmovupd       ymm0, ymmword ptr [rdi]
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_minnorm]
    vcmppd        ymm2, ymm0, ymm1, 1   # LT: lanes below 2^-1022 (subnormal, zero, negative); false for NaN
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_two54]
    vmulpd        ymm1, ymm0, ymm1   # x * 2^54
    vblendvpd     ymm1, ymm0, ymm1, ymm2   # xs = scaled lanes take x*2^54 (exact for subnormals)
    vbroadcastsd  ymm3, qword ptr [rip + vetra_k_i_m54]
    vpand         ymm2, ymm2, ymm3   # kadj = -54 on scaled lanes, else 0
    vbroadcastsd  ymm3, qword ptr [rip + vetra_k_bits075]
    vpsubq        ymm4, ymm1, ymm3   # tmp = bits(xs) - bits(0.75)
    vpsrlq        ymm5, ymm4, 52   # 12-bit exponent field of tmp
    vbroadcastsd  ymm6, qword ptr [rip + vetra_k_i_800]
    vpxor         ymm5, ymm5, ymm6
    vpsubq        ymm5, ymm5, ymm6   # sign-extend 12 bits: k
    vpaddq        ymm5, ymm5, ymm2   # k += kadj
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_shift]
    vpaddq        ymm6, ymm5, ymm7
    vsubpd        ymm6, ymm6, ymm7   # dk = (f64) k, exact
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_mantmask]
    vpand         ymm4, ymm4, ymm8
    vpaddq        ymm4, ymm4, ymm3   # bits of m in [0.75, 1.5)
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_one]
    vsubpd        ymm4, ymm4, ymm8   # f = m - 1 (exact, Sterbenz)
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_two]
    vaddpd        ymm9, ymm4, ymm9   # 2 + f
    vdivpd        ymm9, ymm4, ymm9   # s = f/(2+f)
    vmulpd        ymm10, ymm9, ymm9   # z = s*s
    vbroadcastsd  ymm11, qword ptr [rip + vetra_k_log_l + 56]   # l7
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 48]   # l6
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 40]   # l5
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 32]   # l4
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 24]   # l3
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 16]   # l2
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 8]   # l1
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_log_l + 0]   # l0
    vfmadd213pd   ymm11, ymm10, ymm12   # Horner in z
    vmulpd        ymm11, ymm11, ymm10   # Rt = z*poly(z)
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_half]
    vmulpd        ymm12, ymm12, ymm4
    vmulpd        ymm12, ymm12, ymm4   # hfsq = (0.5*f)*f
    vaddpd        ymm13, ymm12, ymm11   # t = hfsq + Rt
    vbroadcastsd  ymm14, qword ptr [rip + vetra_k_ln2_lo]
    vmulpd        ymm14, ymm14, ymm6   # klo = dk*ln2_lo
    vfmadd213pd   ymm13, ymm9, ymm14   # u = t*s + klo
    vsubpd        ymm12, ymm12, ymm13   # v = hfsq - u
    vsubpd        ymm12, ymm12, ymm4   # w = v - f
    vbroadcastsd  ymm14, qword ptr [rip + vetra_k_ln2_hi]
    vfmsub231pd   ymm12, ymm6, ymm14   # result = dk*ln2_hi - w
    vxorpd        ymm1, ymm1, ymm1
    vcmppd        ymm2, ymm0, ymm1, 0   # EQ: x == 0 (either sign)
    vcmppd        ymm3, ymm0, ymm1, 1   # LT: x < 0
    vbroadcastsd  ymm5, qword ptr [rip + vetra_k_maxdbl]
    vcmppd        ymm4, ymm0, ymm5, 22   # NLE (unordered true): x > DBL_MAX (+Inf) or NaN
    vaddpd        ymm7, ymm0, ymm0   # x + x: +Inf stays, NaN is quieted
    vblendvpd     ymm12, ymm12, ymm7, ymm4
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_neginf]
    vblendvpd     ymm12, ymm12, ymm7, ymm2   # log(+-0) = -Inf
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_qnan]
    vblendvpd     ymm12, ymm12, ymm7, ymm3   # log(x < 0) = canonical NaN (includes -Inf)
    vmovupd       ymmword ptr [rsi], ymm12
    vzeroupper
    ret
```
`sincos` (4 lanes, AVX2+FMA): one reduction (`r1` exact, `TwoSum` for the second term, Fast2Sum renormalisation), both polynomials, branch-free quadrant selection and sign, `sin(+-0) = +-0`, per-lane slow-path mask in `EAX`.

```asm
vetra_sincos_f64x4:                       # rdi = src, rsi = dst_sin, rdx = dst_cos (4 x f64 each); EAX = bit mask of lanes with |x| >= 2^19 or NaN/Inf
    vmovupd       ymm0, ymmword ptr [rdi]
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_two_over_pi]
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_shift]
    vmulpd        ymm1, ymm0, ymm1   # t = x * 2/pi
    vaddpd        ymm3, ymm1, ymm2
    vsubpd        ymm1, ymm3, ymm2   # kd = rint(t)
    vpsubq        ymm3, ymm3, ymm2   # k as int64
    vmovapd       ymm4, ymm0
    vbroadcastsd  ymm5, qword ptr [rip + vetra_k_pio2_1]
    vfnmadd231pd  ymm4, ymm1, ymm5   # r1 = x - kd*pio2_1 (exact)
    vbroadcastsd  ymm5, qword ptr [rip + vetra_k_pio2_2]
    vmulpd        ymm6, ymm1, ymm5   # ph = kd*pio2_2
    vmovapd       ymm7, ymm6
    vfmsub231pd   ymm7, ymm1, ymm5   # pl = kd*pio2_2 - ph (exact product error)
    vsubpd        ymm8, ymm4, ymm6   # t = r1 - ph
    vsubpd        ymm9, ymm8, ymm4   # bb = t - r1   (TwoSum, 6 operations)
    vsubpd        ymm10, ymm8, ymm9
    vsubpd        ymm10, ymm4, ymm10
    vaddpd        ymm11, ymm6, ymm9
    vsubpd        ymm10, ymm10, ymm11   # te = rounding error of t
    vsubpd        ymm10, ymm10, ymm7   # rl = te - pl
    vbroadcastsd  ymm5, qword ptr [rip + vetra_k_pio2_3]
    vfnmadd231pd  ymm10, ymm1, ymm5   # rl -= kd*pio2_3
    vaddpd        ymm4, ymm8, ymm10   # rh = t + rl
    vsubpd        ymm8, ymm8, ymm4
    vaddpd        ymm10, ymm8, ymm10   # rl = (t - rh) + rl   (Fast2Sum)
    vmulpd        ymm5, ymm4, ymm4   # z = rh*rh
    vbroadcastsd  ymm6, qword ptr [rip + vetra_k_sin_s + 40]   # s5
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_sin_s + 32]   # s4
    vfmadd213pd   ymm6, ymm5, ymm7   # Horner in z
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_sin_s + 24]   # s3
    vfmadd213pd   ymm6, ymm5, ymm7   # Horner in z
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_sin_s + 16]   # s2
    vfmadd213pd   ymm6, ymm5, ymm7   # Horner in z
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_sin_s + 8]   # s1
    vfmadd213pd   ymm6, ymm5, ymm7   # Horner in z
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_sin_s + 0]   # s0
    vfmadd213pd   ymm6, ymm5, ymm7   # Horner in z
    vmulpd        ymm7, ymm5, ymm4   # v = z*rh
    vfmadd213pd   ymm6, ymm7, ymm10   # tail = S(z)*v + rl
    vaddpd        ymm6, ymm4, ymm6   # sin_r = rh + tail
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_cos_c + 40]   # c5
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_cos_c + 32]   # c4
    vfmadd213pd   ymm7, ymm5, ymm8   # Horner in z
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_cos_c + 24]   # c3
    vfmadd213pd   ymm7, ymm5, ymm8   # Horner in z
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_cos_c + 16]   # c2
    vfmadd213pd   ymm7, ymm5, ymm8   # Horner in z
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_cos_c + 8]   # c1
    vfmadd213pd   ymm7, ymm5, ymm8   # Horner in z
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_cos_c + 0]   # c0
    vfmadd213pd   ymm7, ymm5, ymm8   # Horner in z
    vmulpd        ymm8, ymm5, ymm5   # zz = z*z
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_half]
    vmulpd        ymm9, ymm9, ymm5   # hz = z/2
    vbroadcastsd  ymm12, qword ptr [rip + vetra_k_one]
    vsubpd        ymm11, ymm12, ymm9   # w = 1 - hz
    vsubpd        ymm12, ymm12, ymm11
    vsubpd        ymm12, ymm12, ymm9   # tail0 = (1 - w) - hz
    vfmadd213pd   ymm7, ymm8, ymm12   # q = C(z)*zz + tail0
    vfnmadd231pd  ymm7, ymm4, ymm10   # q -= rh*rl
    vaddpd        ymm7, ymm11, ymm7   # cos_r = w + q
    vpsllq        ymm8, ymm3, 63   # bit 0 of k to the sign bit
    vblendvpd     ymm9, ymm6, ymm7, ymm8   # s_sel = swap ? cos_r : sin_r
    vblendvpd     ymm10, ymm7, ymm6, ymm8   # c_sel = swap ? sin_r : cos_r
    vbroadcastsd  ymm11, qword ptr [rip + vetra_k_signmask]
    vpsllq        ymm12, ymm3, 62
    vpand         ymm12, ymm12, ymm11   # sin sign = (k & 2) << 62
    vbroadcastsd  ymm13, qword ptr [rip + vetra_k_i_1]
    vpaddq        ymm13, ymm3, ymm13
    vpsllq        ymm13, ymm13, 62
    vpand         ymm13, ymm13, ymm11   # cos sign = ((k + 1) & 2) << 62
    vxorpd        ymm9, ymm9, ymm12
    vxorpd        ymm10, ymm10, ymm13
    vxorpd        ymm2, ymm2, ymm2
    vcmppd        ymm6, ymm0, ymm2, 0   # EQ: x == 0
    vblendvpd     ymm9, ymm9, ymm0, ymm6   # sin(+-0) = +-0 (the reduction would lose the sign of -0)
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_absmask]
    vandpd        ymm2, ymm0, ymm2   # |x|
    vbroadcastsd  ymm3, qword ptr [rip + vetra_k_trig_lim]
    vcmppd        ymm5, ymm2, ymm3, 21   # NLT (unordered true): |x| >= 2^19 or NaN
    vsubpd        ymm4, ymm0, ymm0   # x - x: NaN for Inf and NaN, zero for finite (finite lanes are patched by the slow path)
    vblendvpd     ymm9, ymm9, ymm4, ymm5
    vblendvpd     ymm10, ymm10, ymm4, ymm5
    vmovupd       ymmword ptr [rsi], ymm9
    vmovupd       ymmword ptr [rdx], ymm10
    vmovmskpd     eax, ymm5
    vzeroupper
    ret
```
Scalar twin of `exp` (the baseline against which the vector forms are compared). The twins of `log` and `sincos` are produced from the 4-lane fences by the following mechanical rule (they were generated, assembled and executed, and are not repeated here to keep the file readable): `ymmN` becomes `xmmN`; `vbroadcastsd R, m64` becomes `vmovsd R, m64`; `vmovupd ymm0, [rdi]` becomes `vmovsd xmm0, [rdi]` (and stores likewise); `vaddpd`, `vsubpd`, `vmulpd`, `vdivpd`, `vmaxpd`, `vminpd`, `vfmadd213pd`, `vfnmadd231pd`, `vfmsub231pd` become their `sd` forms; `vcmppd` becomes `vcmpsd`; `vblendvpd`, `vmovapd`, `vpsubq`, `vpaddq`, `vpsllq`, `vpsrlq`, `vpand`, `vpxor`, `vxorpd`, `vandpd` stay as they are on `xmm`; `vmovmskpd eax, xmmN` is followed by `and eax, 1`; `vzeroupper` is dropped.

```asm
vetra_exp_f64x1:                          # rdi = src (1 x f64), rsi = dst (1 x f64): the scalar twin of the same operation sequence
    vmovsd        xmm0, qword ptr [rdi]
    vmovsd        xmm1, qword ptr [rip + vetra_k_exp_lo]
    vmaxsd        xmm0, xmm1, xmm0   # clamp low; the second operand (x) is returned for NaN, so NaN survives
    vmovsd        xmm1, qword ptr [rip + vetra_k_exp_hi]
    vminsd        xmm0, xmm1, xmm0   # clamp high; NaN survives
    vmovsd        xmm2, qword ptr [rip + vetra_k_shift]
    vmovsd        xmm1, qword ptr [rip + vetra_k_log2e]
    vmulsd        xmm1, xmm0, xmm1   # t = x * log2(e)
    vaddsd        xmm3, xmm1, xmm2   # t + 1.5*2^52: rint(t) sits in the low mantissa bits (round to nearest even)
    vsubsd        xmm1, xmm3, xmm2   # kd = rint(t) as f64
    vpsubq        xmm3, xmm3, xmm2   # k = bits(t + S) - bits(S), exact int64
    vmovsd        xmm4, qword ptr [rip + vetra_k_ln2_hi]
    vfnmadd231sd  xmm0, xmm1, xmm4   # rh = x - kd*ln2_hi (exact)
    vmovsd        xmm4, qword ptr [rip + vetra_k_ln2_lo]
    vmovapd       xmm6, xmm0
    vfnmadd231sd  xmm0, xmm1, xmm4   # r = rh - kd*ln2_lo (one rounding)
    vsubsd        xmm6, xmm6, xmm0   # rh - r (exact)
    vfnmadd231sd  xmm6, xmm1, xmm4   # rl = (rh - r) - kd*ln2_lo: the rounding error of r
    vmovsd        xmm5, qword ptr [rip + vetra_k_exp_q + 72]   # q9
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 64]   # q8
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 56]   # q7
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 48]   # q6
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 40]   # q5
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 32]   # q4
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 24]   # q3
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 16]   # q2
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 8]   # q1
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmovsd        xmm4, qword ptr [rip + vetra_k_exp_q + 0]   # q0
    vfmadd213sd   xmm5, xmm0, xmm4   # Horner: acc = acc*r + q_i
    vmulsd        xmm7, xmm0, xmm0   # r2 = r*r
    vmovsd        xmm4, qword ptr [rip + vetra_k_one]
    vaddsd        xmm8, xmm4, xmm0   # s = 1 + r
    vsubsd        xmm9, xmm8, xmm4   # s - 1
    vsubsd        xmm9, xmm0, xmm9   # err = r - (s - 1): exact (Fast2Sum, |r| < 1)
    vfmadd213sd   xmm5, xmm7, xmm9   # tail = Q*r2 + err
    vaddsd        xmm5, xmm5, xmm6   # tail += rl
    vaddsd        xmm5, xmm8, xmm5   # p = s + tail  (e^r, the only large rounding), p in [0.70, 1.42]
    vmovsd        xmm4, qword ptr [rip + vetra_k_i_2048]
    vpaddq        xmm6, xmm3, xmm4   # k + 2048 > 0
    vpsrlq        xmm6, xmm6, 1   # B = floor(k/2) + 1024
    vmovsd        xmm7, qword ptr [rip + vetra_k_i_1]
    vpsubq        xmm7, xmm6, xmm7   # e1 = floor(k/2) + 1023
    vpsllq        xmm7, xmm7, 52   # s1 = 2^floor(k/2)
    vmovsd        xmm8, qword ptr [rip + vetra_k_i_2047]
    vpsubq        xmm9, xmm3, xmm6
    vpaddq        xmm8, xmm9, xmm8   # e2 = k - floor(k/2) + 1023
    vpsllq        xmm8, xmm8, 52   # s2 = 2^(k - floor(k/2))
    vmulsd        xmm5, xmm5, xmm7   # p*s1 is exact (normal)
    vmulsd        xmm5, xmm5, xmm8   # the only rounding of the scaling step
    vmovsd        qword ptr [rsi], xmm5
    ret
```
AVX-512 forms (8 lanes). `exp` replaces the exponent construction by `vscalefpd` (one correctly rounded operation: the same value as the two-multiplication form), `kd = rint(t)` by `vrndscalepd` imm 0. `log` replaces the integer extraction by `vgetexppd` and `vgetmantpd` with interval code 3 (`[3/4, 3/2)`; `k = getexp(x) - getexp(m)` corrects the `m >= 1` case) and the vector masks by `k` registers; both produce the same `(k, m)` as the integer path, hence the same bits. The 8-lane `sincos` (mask registers, `vptestmq`, `vblendmpd`) was derived by the same rule and executed; it is not shown.

```asm
vetra_exp_f64x8:                          # rdi = src (8 x f64), rsi = dst (8 x f64); AVX-512F
    vmovupd       zmm0, zmmword ptr [rdi]
    vbroadcastsd  zmm1, qword ptr [rip + vetra_k_exp_lo]
    vmaxpd        zmm0, zmm1, zmm0   # clamp low; the second operand (x) is returned for NaN, so NaN survives
    vbroadcastsd  zmm1, qword ptr [rip + vetra_k_exp_hi]
    vminpd        zmm0, zmm1, zmm0   # clamp high; NaN survives
    vbroadcastsd  zmm2, qword ptr [rip + vetra_k_shift]
    vbroadcastsd  zmm1, qword ptr [rip + vetra_k_log2e]
    vmulpd        zmm1, zmm0, zmm1   # t = x * log2(e)
    vrndscalepd   zmm1, zmm1, 0   # kd = rint(t): round to nearest even, same value as the (t + S) - S trick
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_ln2_hi]
    vfnmadd231pd  zmm0, zmm1, zmm4   # rh = x - kd*ln2_hi (exact)
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_ln2_lo]
    vmovapd       zmm6, zmm0
    vfnmadd231pd  zmm0, zmm1, zmm4   # r = rh - kd*ln2_lo (one rounding)
    vsubpd        zmm6, zmm6, zmm0   # rh - r (exact)
    vfnmadd231pd  zmm6, zmm1, zmm4   # rl = (rh - r) - kd*ln2_lo: the rounding error of r
    vbroadcastsd  zmm5, qword ptr [rip + vetra_k_exp_q + 72]   # q9
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 64]   # q8
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 56]   # q7
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 48]   # q6
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 40]   # q5
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 32]   # q4
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 24]   # q3
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 16]   # q2
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 8]   # q1
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_exp_q + 0]   # q0
    vfmadd213pd   zmm5, zmm0, zmm4   # Horner: acc = acc*r + q_i
    vmulpd        zmm7, zmm0, zmm0   # r2 = r*r
    vbroadcastsd  zmm4, qword ptr [rip + vetra_k_one]
    vaddpd        zmm8, zmm4, zmm0   # s = 1 + r
    vsubpd        zmm9, zmm8, zmm4   # s - 1
    vsubpd        zmm9, zmm0, zmm9   # err = r - (s - 1): exact (Fast2Sum, |r| < 1)
    vfmadd213pd   zmm5, zmm7, zmm9   # tail = Q*r2 + err
    vaddpd        zmm5, zmm5, zmm6   # tail += rl
    vaddpd        zmm5, zmm8, zmm5   # p = s + tail  (e^r, the only large rounding), p in [0.70, 1.42]
    vscalefpd     zmm0, zmm5, zmm1   # p * 2^kd, one correctly rounded operation (subnormal results too)
    vmovupd       zmmword ptr [rsi], zmm0
    vzeroupper
    ret
```
```asm
vetra_log_f64x8:                          # rdi = src, rsi = dst (8 x f64); AVX-512F
    vmovupd       zmm0, zmmword ptr [rdi]
    vgetexppd     zmm1, zmm0   # ex = floor(log2 x) (subnormals normalised by the hardware)
    vgetmantpd    zmm4, zmm0, 3   # m in [0.75, 1.5), exact; interval code 3, sign taken from x
    vgetexppd     zmm2, zmm4   # -1 when m < 1, else 0
    vsubpd        zmm6, zmm1, zmm2   # dk = ex - getexp(m) = k with x = m * 2^k
    vbroadcastsd  zmm8, qword ptr [rip + vetra_k_one]
    vsubpd        zmm4, zmm4, zmm8   # f = m - 1 (exact, Sterbenz)
    vbroadcastsd  zmm9, qword ptr [rip + vetra_k_two]
    vaddpd        zmm9, zmm4, zmm9   # 2 + f
    vdivpd        zmm9, zmm4, zmm9   # s = f/(2+f)
    vmulpd        zmm10, zmm9, zmm9   # z = s*s
    vbroadcastsd  zmm11, qword ptr [rip + vetra_k_log_l + 56]   # l7
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 48]   # l6
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 40]   # l5
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 32]   # l4
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 24]   # l3
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 16]   # l2
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 8]   # l1
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_log_l + 0]   # l0
    vfmadd213pd   zmm11, zmm10, zmm12   # Horner in z
    vmulpd        zmm11, zmm11, zmm10   # Rt = z*poly(z)
    vbroadcastsd  zmm12, qword ptr [rip + vetra_k_half]
    vmulpd        zmm12, zmm12, zmm4
    vmulpd        zmm12, zmm12, zmm4   # hfsq = (0.5*f)*f
    vaddpd        zmm13, zmm12, zmm11   # t = hfsq + Rt
    vbroadcastsd  zmm14, qword ptr [rip + vetra_k_ln2_lo]
    vmulpd        zmm14, zmm14, zmm6   # klo = dk*ln2_lo
    vfmadd213pd   zmm13, zmm9, zmm14   # u = t*s + klo
    vsubpd        zmm12, zmm12, zmm13   # v = hfsq - u
    vsubpd        zmm12, zmm12, zmm4   # w = v - f
    vbroadcastsd  zmm14, qword ptr [rip + vetra_k_ln2_hi]
    vfmsub231pd   zmm12, zmm6, zmm14   # result = dk*ln2_hi - w
    vxorpd        zmm1, zmm1, zmm1
    vcmppd        k2, zmm0, zmm1, 0   # EQ: x == 0 (either sign)
    vcmppd        k3, zmm0, zmm1, 1   # LT: x < 0
    vbroadcastsd  zmm5, qword ptr [rip + vetra_k_maxdbl]
    vcmppd        k4, zmm0, zmm5, 22   # NLE (unordered true): x > DBL_MAX (+Inf) or NaN
    vaddpd        zmm7, zmm0, zmm0   # x + x: +Inf stays, NaN is quieted
    vblendmpd     zmm12 {k4}, zmm12, zmm7
    vbroadcastsd  zmm7, qword ptr [rip + vetra_k_neginf]
    vblendmpd     zmm12 {k2}, zmm12, zmm7   # log(+-0) = -Inf
    vbroadcastsd  zmm7, qword ptr [rip + vetra_k_qnan]
    vblendmpd     zmm12 {k3}, zmm12, zmm7   # log(x < 0) = canonical NaN (includes -Inf)
    vmovupd       zmmword ptr [rsi], zmm12
    vzeroupper
    ret
```
Horner versus Estrin on the `exp` polynomial `Q(r)` (`r` in `ymm0`, result in `ymm0`, coefficients `q0..q9` read from `vetra_k_exp_q`). Horner is the normative scheme (9 dependent `fma`); Estrin has a critical path of 5 stages. They are **different functions at the bit level** (below); a target may use only the scheme recorded for the kernel. The scalar twins follow the rule above.

```asm
vetra_qpoly_horner_f64x4:                  # ymm0 = r (in) -> ymm0 = Q(r) (out); table vetra_k_exp_q = q0..q9; 9 dependent FMAs
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_exp_q + 72]
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 64]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q8
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 56]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q7
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 48]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q6
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 40]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q5
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 32]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q4
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 24]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q3
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 16]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q2
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 8]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q1
    vbroadcastsd  ymm2, qword ptr [rip + vetra_k_exp_q + 0]
    vfmadd213pd   ymm1, ymm0, ymm2           # acc = acc*r + q0
    vmovapd       ymm0, ymm1
    ret
vetra_qpoly_estrin_f64x4:                  # ymm0 = r (in) -> ymm0 = Q(r) (out); same table; critical path 5 FMA/MUL stages instead of 9
    vmulpd       ymm1, ymm0, ymm0              # r2
    vmulpd       ymm2, ymm1, ymm1              # r4
    vmulpd       ymm3, ymm2, ymm2              # r8
    vbroadcastsd  ymm4, qword ptr [rip + vetra_k_exp_q + 8]
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_exp_q + 0]
    vfmadd213pd   ymm4, ymm0, ymm9           # a0 = q1*r + q0
    vbroadcastsd  ymm5, qword ptr [rip + vetra_k_exp_q + 24]
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_exp_q + 16]
    vfmadd213pd   ymm5, ymm0, ymm9           # a1 = q3*r + q2
    vbroadcastsd  ymm6, qword ptr [rip + vetra_k_exp_q + 40]
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_exp_q + 32]
    vfmadd213pd   ymm6, ymm0, ymm9           # a2 = q5*r + q4
    vbroadcastsd  ymm7, qword ptr [rip + vetra_k_exp_q + 56]
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_exp_q + 48]
    vfmadd213pd   ymm7, ymm0, ymm9           # a3 = q7*r + q6
    vbroadcastsd  ymm8, qword ptr [rip + vetra_k_exp_q + 72]
    vbroadcastsd  ymm9, qword ptr [rip + vetra_k_exp_q + 64]
    vfmadd213pd   ymm8, ymm0, ymm9           # a4 = q9*r + q8
    vfmadd213pd   ymm5, ymm1, ymm4           # b0 = a1*r2 + a0
    vfmadd213pd   ymm7, ymm1, ymm6           # b1 = a3*r2 + a2
    vfmadd213pd   ymm7, ymm2, ymm5           # c0 = b1*r4 + b0
    vfmadd213pd   ymm8, ymm3, ymm7           # Q = a4*r8 + c0
    vmovapd       ymm0, ymm8
    ret
```
Strict `rsqrt`: `1.0 / sqrt(x)`, two correctly rounded operations, bit-identical on every ISA (the estimate instructions are not used, rule "Estimates" of Section 1.2).

```asm
vetra_rsqrt_f64x4:                        # strict rsqrt: rdi = src (4 x f64), rsi = dst; 1.0 / sqrt(x), two correctly rounded operations
    vmovupd       ymm0, ymmword ptr [rdi]
    vsqrtpd       ymm0, ymm0
    vbroadcastsd  ymm1, qword ptr [rip + vetra_k_one]
    vdivpd        ymm0, ymm1, ymm0
    vmovupd       ymmword ptr [rsi], ymm0
    vzeroupper
    ret
```
**Verification (executed on the build host: Intel Xeon Gold 6230R, AVX2, FMA, AVX-512F/DQ/BW/VL; C harness, not shipped).** References: 90-digit decimal arithmetic, cross-checked against `bc -l` (`scale=420`) on 252 values (worst relative difference `1.4e-82`); the harness compiles with `-mno-red-zone` and binds `xmm0`/`ymm0` explicitly when it calls the register-argument routines.

| Check | Result |
| :--- | :--- |
| Assembles (`as --64`, Intel syntax) | every fence of this snippet (`check_x86.py`) |
| `exp`: samples 2.2 M (uniform `[-745, 710]`, `[-1, 1]`, near `k ln2 + ln2/2`, random bit patterns, integers) | max error `0.753` ulp, `2.06 %` not correctly rounded, `0` above 1 ulp, special values (`NaN`, `+-Inf`, `+-0`, `709.782712893384`, `-745.1332191019412`, subnormal `x`) all as the spec table |
| `log`: samples 1.9 M (random bit patterns, subnormals, `1 +- 2^-k`, `[0.5, 3]`, binade edges) | max `0.830` ulp, `1.98 %` not correctly rounded, `0` above 1 ulp; `log(+-0) = -Inf`, `log(x<0) = NaN`, `log(+Inf) = +Inf`, `log(1) = +0` |
| `sin`/`cos`: samples 1.8 M on `abs(x) < 2^19`, 0.45 M of them within 4 doubles of `k*RN(pi/2)`, `k <= 2^18` | max `0.823` / `0.876` ulp, `1.82 %` / `1.90 %` not correctly rounded, `0` above 1 ulp; `sin(-x) = -sin(x)` and `cos(-x) = cos(x)` bit for bit |
| scalar versus 4-lane versus 8-lane (bitwise, every input above) | `exp`: `0` and `0` mismatches; `log`: `0` and `0` (the 8-lane form uses `vgetexppd`/`vgetmantpd`); `sincos`: `0` and `0` for sine and cosine |
| Horner versus Estrin, 2 000 000 random `r` in `[-ln2/2, ln2/2]` | Horner 1-lane versus 4-lane `0` mismatches, Estrin 1-lane versus 4-lane `0`; Horner versus Estrin differ in `39.21 %` of results, largest difference `2` ulp of `Q`; polynomial contribution to the relative error of `e^r`: Horner `0.141 * 2^-53`, Estrin `0.221 * 2^-53` (20 000 points) |
| Dependent-chain latency (TSC ticks per evaluation, call and loop `fma` included) | Horner `28.4`, Estrin `15.7`, loop only `5.7` |
| Strict `rsqrt` | `0` of 2 000 000 random doubles differ from `1.0/sqrt(x)` |
| Estimates (float, `[1, 4)`, 16 777 216 inputs) | `RSQRTPS` versus `VRSQRT14PS` differ in `96.55 %` (max relative error `2^-11.58` versus `2^-14.02`); after one Newton step still `42.08 %` |

## 5.12 Snippet 12: Blocked f32 GEMM micro-kernels, AVX-512F `8 x 32` and AVX2+FMA `6 x 16`

Rows 20, 24, 25, 29 and every row whose lowering says "GEMM" or "implicit GEMM". Design rules (blocking, grain size, determinism) are in [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) Section 9.2; the register-blocked inner kernel is the only part written in assembly, the packing and the `MC/KC/NC` loops are generated code.

| Check | Result |
| :--- | :--- |
| Assembles | both fences (`check_x86.py`) |
| Executed against a scalar `fmaf` reference with the same accumulation contract (per element: `fma` in ascending `k` from `+0.0` inside each `KC = 256` panel, then one `vaddps` into `C`) | `M x N x K` = 8x32x1, 8x32x7, 6x16x5, 17x45x33, 64x96x300, 100x130x513, 1x1x1, 7x33x0, 129x257x64 (partial tiles through a zero-padded scratch tile, `K = 0`, `K > KC`): **bit-exact** for both kernels in all 9 shapes |
| Thread-count independence (C driver, OpenMP, each `C` tile owned by one thread) | 1 thread versus 6 threads: bit-identical in all 9 shapes |
| Accuracy against a binary64 reference | `max |err| / ((K + 2) * eps_f32 * sum |a_k b_k|)` = `0.18` worst over the shapes (rule: below `1`) |
| Throughput (informational, shared VPS) | `8 x 32`, `k = 256`, panels resident in cache: `110` GFLOP/s on one core |
| Not run | no FP16/BF16/AMX variants here (snippets 9 and 10 cover VNNI/BF16/AMX instructions); no NUMA or large-matrix cache-blocking benchmark |

Panel layout: packed `A` panel `[k][MR]` (`MR` consecutive floats per `k`), packed `B` panel `[k][NR]`; `C` is row-major with leading dimension `ldc` in elements. Register budget: AVX-512 `8 x 32` = 16 accumulators + 2 `B` registers + 2 alternating broadcast registers (zmm0-zmm19 of 32); AVX2 `6 x 16` = 12 accumulators + 2 `B` + 2 broadcasts = all 16 ymm.

```asm
# AVX-512F f32 GEMM micro-kernel, 8 x 32 tile:  C[8][32] += sum_k A[k][0..7] (x) B[k][0..31]
# SysV: RDI = k (count), RSI = A panel (packed [k][8] f32), RDX = B panel (packed [k][32] f32, 64 B aligned rows not required),
#       RCX = C (row-major f32), R8 = ldc in ELEMENTS.  Accumulation order per element: fma in k order from +0.0, then ONE add into C.
vetra_sgemm_ukr_avx512_8x32:
    vpxord  zmm0, zmm0, zmm0
    vpxord  zmm1, zmm1, zmm1
    vpxord  zmm2, zmm2, zmm2
    vpxord  zmm3, zmm3, zmm3
    vpxord  zmm4, zmm4, zmm4
    vpxord  zmm5, zmm5, zmm5
    vpxord  zmm6, zmm6, zmm6
    vpxord  zmm7, zmm7, zmm7
    vpxord  zmm8, zmm8, zmm8
    vpxord  zmm9, zmm9, zmm9
    vpxord  zmm10, zmm10, zmm10
    vpxord  zmm11, zmm11, zmm11
    vpxord  zmm12, zmm12, zmm12
    vpxord  zmm13, zmm13, zmm13
    vpxord  zmm14, zmm14, zmm14
    vpxord  zmm15, zmm15, zmm15
    test    rdi, rdi
    jz      .Lstore
.Lk:
    vmovups zmm16, zmmword ptr [rdx]            # B[k][0..15]
    vmovups zmm17, zmmword ptr [rdx + 64]       # B[k][16..31]
    vbroadcastss zmm18, dword ptr [rsi]         # A[k][0]
    vbroadcastss zmm19, dword ptr [rsi + 4]
    vfmadd231ps zmm0, zmm16, zmm18
    vfmadd231ps zmm1, zmm17, zmm18
    vbroadcastss zmm18, dword ptr [rsi + 8]
    vfmadd231ps zmm2, zmm16, zmm19
    vfmadd231ps zmm3, zmm17, zmm19
    vbroadcastss zmm19, dword ptr [rsi + 12]
    vfmadd231ps zmm4, zmm16, zmm18
    vfmadd231ps zmm5, zmm17, zmm18
    vbroadcastss zmm18, dword ptr [rsi + 16]
    vfmadd231ps zmm6, zmm16, zmm19
    vfmadd231ps zmm7, zmm17, zmm19
    vbroadcastss zmm19, dword ptr [rsi + 20]
    vfmadd231ps zmm8, zmm16, zmm18
    vfmadd231ps zmm9, zmm17, zmm18
    vbroadcastss zmm18, dword ptr [rsi + 24]
    vfmadd231ps zmm10, zmm16, zmm19
    vfmadd231ps zmm11, zmm17, zmm19
    vbroadcastss zmm19, dword ptr [rsi + 28]
    vfmadd231ps zmm12, zmm16, zmm18
    vfmadd231ps zmm13, zmm17, zmm18
    vfmadd231ps zmm14, zmm16, zmm19
    vfmadd231ps zmm15, zmm17, zmm19
    add     rsi, 32
    add     rdx, 128
    dec     rdi
    jnz     .Lk
.Lstore:
    shl     r8, 2                               # ldc in bytes
    vaddps  zmm0, zmm0, zmmword ptr [rcx]
    vaddps  zmm1, zmm1, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm0
    vmovups zmmword ptr [rcx + 64], zmm1
    add     rcx, r8
    vaddps  zmm2, zmm2, zmmword ptr [rcx]
    vaddps  zmm3, zmm3, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm2
    vmovups zmmword ptr [rcx + 64], zmm3
    add     rcx, r8
    vaddps  zmm4, zmm4, zmmword ptr [rcx]
    vaddps  zmm5, zmm5, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm4
    vmovups zmmword ptr [rcx + 64], zmm5
    add     rcx, r8
    vaddps  zmm6, zmm6, zmmword ptr [rcx]
    vaddps  zmm7, zmm7, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm6
    vmovups zmmword ptr [rcx + 64], zmm7
    add     rcx, r8
    vaddps  zmm8, zmm8, zmmword ptr [rcx]
    vaddps  zmm9, zmm9, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm8
    vmovups zmmword ptr [rcx + 64], zmm9
    add     rcx, r8
    vaddps  zmm10, zmm10, zmmword ptr [rcx]
    vaddps  zmm11, zmm11, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm10
    vmovups zmmword ptr [rcx + 64], zmm11
    add     rcx, r8
    vaddps  zmm12, zmm12, zmmword ptr [rcx]
    vaddps  zmm13, zmm13, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm12
    vmovups zmmword ptr [rcx + 64], zmm13
    add     rcx, r8
    vaddps  zmm14, zmm14, zmmword ptr [rcx]
    vaddps  zmm15, zmm15, zmmword ptr [rcx + 64]
    vmovups zmmword ptr [rcx], zmm14
    vmovups zmmword ptr [rcx + 64], zmm15
    vzeroupper
    ret
```

```asm
# AVX2+FMA f32 GEMM micro-kernel, 6 x 16 tile:  C[6][16] += sum_k A[k][0..5] (x) B[k][0..15]
# SysV: RDI = k, RSI = A panel (packed [k][6] f32), RDX = B panel (packed [k][16] f32), RCX = C (row-major), R8 = ldc in ELEMENTS.
# Same accumulation contract as the AVX-512 kernel: fma in k order from +0.0, then one add into C (bit-identical per element).
vetra_sgemm_ukr_avx2_6x16:
    vxorps  ymm0, ymm0, ymm0
    vxorps  ymm1, ymm1, ymm1
    vxorps  ymm2, ymm2, ymm2
    vxorps  ymm3, ymm3, ymm3
    vxorps  ymm4, ymm4, ymm4
    vxorps  ymm5, ymm5, ymm5
    vxorps  ymm6, ymm6, ymm6
    vxorps  ymm7, ymm7, ymm7
    vxorps  ymm8, ymm8, ymm8
    vxorps  ymm9, ymm9, ymm9
    vxorps  ymm10, ymm10, ymm10
    vxorps  ymm11, ymm11, ymm11
    test    rdi, rdi
    jz      .Lstore2
.Lk2:
    vmovups ymm12, ymmword ptr [rdx]            # B[k][0..7]
    vmovups ymm13, ymmword ptr [rdx + 32]       # B[k][8..15]
    vbroadcastss ymm14, dword ptr [rsi]
    vbroadcastss ymm15, dword ptr [rsi + 4]
    vfmadd231ps ymm0, ymm12, ymm14
    vfmadd231ps ymm1, ymm13, ymm14
    vbroadcastss ymm14, dword ptr [rsi + 8]
    vfmadd231ps ymm2, ymm12, ymm15
    vfmadd231ps ymm3, ymm13, ymm15
    vbroadcastss ymm15, dword ptr [rsi + 12]
    vfmadd231ps ymm4, ymm12, ymm14
    vfmadd231ps ymm5, ymm13, ymm14
    vbroadcastss ymm14, dword ptr [rsi + 16]
    vfmadd231ps ymm6, ymm12, ymm15
    vfmadd231ps ymm7, ymm13, ymm15
    vbroadcastss ymm15, dword ptr [rsi + 20]
    vfmadd231ps ymm8, ymm12, ymm14
    vfmadd231ps ymm9, ymm13, ymm14
    vfmadd231ps ymm10, ymm12, ymm15
    vfmadd231ps ymm11, ymm13, ymm15
    add     rsi, 24
    add     rdx, 64
    dec     rdi
    jnz     .Lk2
.Lstore2:
    shl     r8, 2
    vaddps  ymm0, ymm0, ymmword ptr [rcx]
    vaddps  ymm1, ymm1, ymmword ptr [rcx + 32]
    vmovups ymmword ptr [rcx], ymm0
    vmovups ymmword ptr [rcx + 32], ymm1
    add     rcx, r8
    vaddps  ymm2, ymm2, ymmword ptr [rcx]
    vaddps  ymm3, ymm3, ymmword ptr [rcx + 32]
    vmovups ymmword ptr [rcx], ymm2
    vmovups ymmword ptr [rcx + 32], ymm3
    add     rcx, r8
    vaddps  ymm4, ymm4, ymmword ptr [rcx]
    vaddps  ymm5, ymm5, ymmword ptr [rcx + 32]
    vmovups ymmword ptr [rcx], ymm4
    vmovups ymmword ptr [rcx + 32], ymm5
    add     rcx, r8
    vaddps  ymm6, ymm6, ymmword ptr [rcx]
    vaddps  ymm7, ymm7, ymmword ptr [rcx + 32]
    vmovups ymmword ptr [rcx], ymm6
    vmovups ymmword ptr [rcx + 32], ymm7
    add     rcx, r8
    vaddps  ymm8, ymm8, ymmword ptr [rcx]
    vaddps  ymm9, ymm9, ymmword ptr [rcx + 32]
    vmovups ymmword ptr [rcx], ymm8
    vmovups ymmword ptr [rcx + 32], ymm9
    add     rcx, r8
    vaddps  ymm10, ymm10, ymmword ptr [rcx]
    vaddps  ymm11, ymm11, ymmword ptr [rcx + 32]
    vmovups ymmword ptr [rcx], ymm10
    vmovups ymmword ptr [rcx + 32], ymm11
    vzeroupper
    ret
```

## 5.13 Snippet 13: INT8 VNNI dot with zero-point and f32 dequantization, Q4_0-style INT4 unpack, and the `lop3` magic-number INT4 dequantization on x86

Rows 32, 25 and the weight-only-quantization rows of the GEMM family. Normative rules: [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) Section 9.9 and [`../../std/ml-dl/std-quantization-compression-library.md`](../../std/ml-dl/std-quantization-compression-library.md) Section 1.2.

| Check | Result |
| :--- | :--- |
| Assembles | all three fences |
| `vetra_qdot_u8s8_dequant` against a 64-bit scalar loop plus the same float expression | 20 000 cases: `n = 0..199` plus random `n < 5000`, random data, all-`255` x all-`-128`, all-`255` x all-`127` (the extreme sums), `zp` in `{0, 255, random}`: **0 mismatches, bit-identical** (integer part exact; one int-to-float rounding, one multiply) |
| `vetra_dq_q4_block32` against scalar `((p & 15) - 8) * d` / `((p >> 4) - 8) * d` | 100 000 random blocks and scales: 0 mismatches (bit-identical) |
| `vetra_dq_int4x8_magic` (`vpternlogd` imm `0xEA` == PTX `lop3` LUT `0xEA`, `vcvtph2ps`, `vsubps 1032.0`) against the scalar reference in lane order `[w0, w4, w1, w5, w2, w6, w3, w7]` | all 16 values at each of the 8 nibble positions plus 2 000 000 words (all `n * 65537` and random): 0 mismatches. The binary16 identities `0x6400 + q = 1024 + q`, `+ 0xE408 = q - 8`, `0x6400 + 16 q = 1024 + 16 q`, `fma(., 0x2C00, 0xD480) = q - 8` were also checked exhaustively in a Python binary16 model |
| Pitfall measured | AVX2 `vpmaddubsw` on `255 * 127 + 255 * 127` returns `32767`, exact value `64770`: pairwise sums saturate, so an AVX2 INT8 path is bit-exact only under the 7-bit-activation restriction (tensor-engine Section 9.9) |
| Not run | `VPDPBSSD` / AVX-VNNI-INT8 (not assumed, G3), AMX INT8 tile loops, FP16 half-precision arithmetic instructions (no `AVX512_FP16` on the host: the half-precision subtract and fma are verified in the binary16 model only) |

```asm
# Quantized int8 dot with zero-point correction and f32 dequantization (AVX512_VNNI + AVX512BW), any n >= 0.
#   dot  = sum a[i]*w[i]     a = u8 activations (asymmetric, zero point zp), w = s8 weights (symmetric)
#   wsum = sum w[i]          computed with the same VPDPBUSD against a vector of u8 ones
#   result = (float)(dot - zp*wsum) * scale      (exact in int32 while n*255*128 < 2^31, i.e. n <= 65 793)
# SysV: RDI = a (u8), RSI = w (s8), RDX = n, ECX = zp (0..255), XMM0 = scale (f32) -> XMM0 = result.  XMM0 holds the scale throughout.
vetra_qdot_u8s8_dequant:
    vpxord  zmm1, zmm1, zmm1                    # dot accumulators, 16 x i32
    vpxord  zmm2, zmm2, zmm2                    # wsum accumulators, 16 x i32
    mov     eax, 0x01010101
    vpbroadcastd zmm3, eax                      # 64 x u8 ones
    mov     r9d, ecx                            # r9d = zp (CL is needed for the tail shift)
    mov     rcx, rdx
    shr     rdx, 6                              # full 64-byte blocks
    jz      .Ltail
.Lblk:
    vmovdqu8 zmm4, zmmword ptr [rdi]
    vpdpbusd zmm1, zmm4, zmmword ptr [rsi]      # dst += u8(zmm4) * s8(mem), 4 byte pairs per i32 lane, wraps (no saturation)
    vpdpbusd zmm2, zmm3, zmmword ptr [rsi]
    add     rdi, 64
    add     rsi, 64
    dec     rdx
    jnz     .Lblk
.Ltail:
    and     ecx, 63                             # remaining bytes t = n mod 64
    jz      .Lreduce
    mov     rax, 1
    shl     rax, cl
    dec     rax                                 # low t bits set
    kmovq   k1, rax
    vmovdqu8 zmm4{k1}{z}, zmmword ptr [rdi]     # masked loads do not fault on the masked-off bytes
    vmovdqu8 zmm5{k1}{z}, zmmword ptr [rsi]
    vpdpbusd zmm1, zmm4, zmm5
    vpdpbusd zmm2, zmm3, zmm5
.Lreduce:
    vextracti64x4 ymm4, zmm1, 1
    vpaddd  ymm1, ymm1, ymm4
    vextracti128 xmm4, ymm1, 1
    vpaddd  xmm1, xmm1, xmm4
    vpshufd xmm4, xmm1, 0x4E
    vpaddd  xmm1, xmm1, xmm4
    vpshufd xmm4, xmm1, 0xB1
    vpaddd  xmm1, xmm1, xmm4
    vmovd   eax, xmm1                           # dot
    vextracti64x4 ymm4, zmm2, 1
    vpaddd  ymm2, ymm2, ymm4
    vextracti128 xmm4, ymm2, 1
    vpaddd  xmm2, xmm2, xmm4
    vpshufd xmm4, xmm2, 0x4E
    vpaddd  xmm2, xmm2, xmm4
    vpshufd xmm4, xmm2, 0xB1
    vpaddd  xmm2, xmm2, xmm4
    vmovd   edx, xmm2                           # wsum
    imul    edx, r9d                            # zp * wsum
    sub     eax, edx                            # dot - zp * wsum
    vcvtsi2ss xmm1, xmm1, eax                   # one rounding (exact below 2^24)
    vmulss  xmm0, xmm1, xmm0                    # one rounding
    vzeroupper
    ret
```

```asm
# Q4_0-style block dequantization, 32 weights from 16 packed bytes (AVX512F):
#   out[j] = ((p[j] & 15) - 8) * d  for j < 16,   out[16 + j] = ((p[j] >> 4) - 8) * d
# RDI = p (16 B), RSI = out (32 x f32), XMM0 = d.  Pure integer unpack + exact int->float + one multiply per element.
vetra_dq_q4_block32:
    vpbroadcastd zmm1, xmm0                     # scale in all lanes
    vmovdqu xmm2, xmmword ptr [rdi]
    mov     eax, 0x0F0F0F0F
    vmovd   xmm4, eax
    vpbroadcastd xmm4, xmm4
    vpsrlw  xmm5, xmm2, 4
    vpand   xmm5, xmm5, xmm4                    # high nibbles
    vpand   xmm3, xmm2, xmm4                    # low nibbles
    vpmovzxbd zmm3, xmm3
    vpmovzxbd zmm5, xmm5
    mov     eax, 8
    vpbroadcastd zmm6, eax
    vpsubd  zmm3, zmm3, zmm6                    # q - 8 (symmetric zero point)
    vpsubd  zmm5, zmm5, zmm6
    vcvtdq2ps zmm3, zmm3
    vcvtdq2ps zmm5, zmm5
    vmulps  zmm3, zmm3, zmm1
    vmulps  zmm5, zmm5, zmm1
    vmovups zmmword ptr [rsi], zmm3
    vmovups zmmword ptr [rsi + 64], zmm5
    vzeroupper
    ret
```

```asm
# The PTX lop3 / magic-number trick on x86: 8 nibbles of one u32 -> 8 f32 without any int->float convert of the nibble.
#   half = ((w >> 4p) & 0x000F000F) | 0x64006400   (VPTERNLOGD imm 0xEA == lop3 LUT 0xEA == (a & b) | c)
#   VCVTPH2PS (F16C) turns each half 1024 + q into the exact f32; subtracting 1032.0 gives q - 8 exactly.
# Result lane order is [w0, w4, w1, w5, w2, w6, w3, w7] (the interleave that offline weight permutation absorbs).
# EDI = packed u32, RSI = out (8 x f32).
vetra_dq_int4x8_magic:
    vmovd   xmm0, edi
    vpbroadcastd xmm0, xmm0
    mov     eax, 0
    vmovd   xmm1, eax
    mov     eax, 4
    vpinsrd xmm1, xmm1, eax, 1
    mov     eax, 8
    vpinsrd xmm1, xmm1, eax, 2
    mov     eax, 12
    vpinsrd xmm1, xmm1, eax, 3                  # shift counts {0, 4, 8, 12}
    vpsrlvd xmm0, xmm0, xmm1
    mov     eax, 0x000F000F
    vmovd   xmm2, eax
    vpbroadcastd xmm2, xmm2
    mov     eax, 0x64006400
    vmovd   xmm3, eax
    vpbroadcastd xmm3, xmm3
    vpternlogd xmm0, xmm2, xmm3, 0xEA           # xmm0 = (xmm0 & xmm2) | xmm3
    vcvtph2ps ymm4, xmm0                        # 8 half -> 8 f32: 1024 + q
    mov     eax, 0x44810000                     # 1032.0f
    vmovd   xmm5, eax
    vpbroadcastd ymm5, xmm5
    vsubps  ymm4, ymm4, ymm5
    vmovups ymmword ptr [rsi], ymm4
    vzeroupper
    ret
```

## 5.14 Snippet 14: special functions (`erf`, `erfc`, `sinpi`, `cospi`, `tgamma`, `lgamma`) and the exact IEEE kernels (`fma`, `frexp`, `ldexp`, `nextafter`, `fmod`, `remainder`)

Rows 1, 2 and 9, and every row that evaluates `erf`, `erfc`, `gamma`, `lgamma`, `beta`, `digamma` or the C23 `sinpi`/`cospi` family. Normative text: [`../../std/math/std-numerics-library.md`](../../std/math/std-numerics-library.md) Section 19 (algorithms, special values, accuracy contract, the `<math.h>` parity table of Section 20) and [`../../std/math/std-math-library.md`](../../std/math/std-math-library.md) Section 10.15 (how the kernels relate to the 10.x kernels).

**Interface.** SysV ABI for the public routines: scalar `f64` in `xmm0` (and `xmm1` for two-operand forms), result in `xmm0`; `vetra_frexp_f64` returns the exponent in `eax`, `vetra_remainder_f64` the signed low three quotient bits in `eax` (the `remquo` form), `vetra_ldexp_f64` takes `n` in `edi`. All vector registers and `rax`, `rcx`, `rdx`, `rsi`, `rdi`, `r8`-`r11` are clobbered; `rbx`, `rbp`, `r12`-`r15` are preserved. The routines call the 4-lane `exp` and `log` of snippet 11 through a stack buffer (`vetra_sp_exp1`, `vetra_sp_log1`), so every `exp`/`log` inside them has exactly the bits of snippet 11; the symbols `vetra_k_*` come from the constants fence of snippet 11, the symbols `vetra_sp_*` from the first fence below. These are **scalar** kernels (one lane); the lane-wise forms and their `$std::simd` signatures are PENDING CONVENTION R5-SPEC-01. Preconditions: `MXCSR = 0x1F80`, gate mask bit 0 of snippet 2 (AVX2 and FMA3: the scalar VEX forms `vfmadd*sd` and `vroundsd` are used).

**Contract.** FUSED profile (every `vfmadd*`, `vfnmadd*`, `vfmsub*` is a single rounding). Polynomials are evaluated as `c0_hi + (c0_lo + u * Q(u))` with `Q` in Horner form, so the leading coefficient is a double-double and the only large rounding is the last addition. Each fit is a Chebyshev interpolant of the exact function computed at 140 decimal digits and converted to the monomial basis in `u = x - centre`, rounded to binary64; the interval, centre, degree and measured error of every table are in `std-numerics-library.md` 19.3 to 19.6. The tables are bit patterns (`.quad`), exactly as in snippet 11.

Constants and coefficient tables (first fence; the second, third and fourth fences use them by name):

```asm
.section .rodata
.balign 8
vetra_sp_pi_hi: .quad 0x400921FB54442D18   # RN(pi) = 3.141592653589793
vetra_sp_erfc_zero: .quad 0x403B39DC41E48BFD   # erfc(x) rounds to +0 for x >= this (first double with erfc < 2^-1075) = 27.226017111108366
vetra_sp_erf_one: .quad 0x4017AFB48DC96627   # erf(x) rounds to 1 for x >= this (first double with erfc <= 2^-54) = 5.921587195794507
vetra_sp_tgamma_max: .quad 0x406573FAE561F648   # tgamma(x) rounds to +Inf for x >= this = 171.62437695630274
vetra_sp_lgamma_max: .quad 0x7F5754D9278B51A8   # lgamma(x) rounds to +Inf for x >= this = 2.5599833278516387e+305
vetra_sp_tgamma_neg0: .quad 0xC067200000000000   # tgamma(x) is +-0 for x <= this (x < 0) = -185.0
vetra_sp_c_0p75: .quad 0x3FE8000000000000   # 0.75 (centre of erfcx_a) = 0.75
vetra_sp_c_1p5: .quad 0x3FF8000000000000   # 1.5 (centre of erfcx_b) = 1.5
vetra_sp_c_3: .quad 0x4008000000000000   # 3 (centre of xerfcx_c) = 3.0
vetra_sp_c_6: .quad 0x4018000000000000   # 6 = 6.0
vetra_sp_c_22: .quad 0x4036000000000000   # 22 = 22.0
vetra_sp_p1023: .quad 0x7FE0000000000000   # 2^1023 = 8.98846567431158e+307
vetra_sp_pm969: .quad 0x0360000000000000   # 2^-1022 * 2^53 = 2.004168360008973e-292
vetra_sp_pm1022: .quad 0x0010000000000000   # 2^-1022 = 2.2250738585072014e-308
vetra_sp_inf: .quad 0x7FF0000000000000   # +Inf = inf
vetra_sp_c_2p52: .quad 0x4330000000000000   # 2^52: every double of this magnitude is an integer = 4503599627370496.0
vetra_sp_c_1p875: .quad 0x3FFE000000000000   # 1.875 (centre of lg_b) = 1.875
vetra_sp_c_3p25: .quad 0x400A000000000000   # 3.25 (centre of lg_c) = 3.25
vetra_sp_c_10: .quad 0x4024000000000000   # 10 (centre of lg_e) = 10.0
vetra_sp_c_1p25: .quad 0x3FF4000000000000   # 1.25 = 1.25
vetra_sp_c_2p5: .quad 0x4004000000000000   # 2.5 = 2.5
vetra_sp_c_4: .quad 0x4010000000000000   # 4 = 4.0
vetra_sp_c_8: .quad 0x4020000000000000   # 8 = 8.0
vetra_sp_c_12: .quad 0x4028000000000000   # 12 = 12.0
vetra_sp_c_16: .quad 0x4030000000000000   # 16 = 16.0
vetra_sp_c_0p875: .quad 0x3FEC000000000000   # 0.875 (centre of lg_a) = 0.875
vetra_sp_c_2m200: .quad 0x3370000000000000   # 2^-200 (exact scale for the reflection path) = 6.223015277861142e-61
vetra_sp_lg_k: .quad 0x3FDACFE390C97D69   # RN(0.5*ln(2*pi) - 0.5) = 0.4189385332046727
vetra_sp_stirling: # B_2k/(2k(2k-1)), k = 1..8, ascending in w^2: 1/12, -1/360, 1/1260, -1/1680, 1/1188, -691/360360, 1/156, -3617/122400
    .quad 0x3FB5555555555555, 0xBF66C16C16C16C17, 0x3F4A01A01A01A01A, 0xBF43813813813814
    .quad 0x3F4B951E2B18FF23, 0xBF5F6AB0D9993C7D, 0x3F7A41A41A41A41A, 0xBF9E4286CB0F5398

vetra_sp_erf_g: # g(z) = erf(sqrt z)/sqrt z, z = x^2 in [0, 1], u = z; degree 14; layout c0_hi, c0_lo, c1..c14 (ascending)
    .quad 0x3FF20DD750429B6D, 0x3C71AE380933E55E, 0xBFD812746B0379E7, 0x3FBCE2F21A042BE2
    .quad 0xBF9B82CE31288B47, 0x3F7565BCD0E6A2EE, 0xBF4C02DB40035F1E, 0x3F1F9A326F7AC5B1
    .quad 0xBEEF4D25BF9AF03A, 0x3EBB9E6C38E5CF3D, 0xBE85F73C3BF14B91, 0x3E4FCBB312B48443
    .quad 0xBE1517CE02F1265F, 0x3DD9A0FCB5E22C5B, 0xBD9B40E7ABF9F000, 0x3D53C01FD3A74542
vetra_sp_erfcx_a: # E(x) = exp(x^2) erfc(x), x in [1/2, 1], u = x - 3/4; degree 14; layout c0_hi, c0_lo, c1..c14 (ascending)
    .quad 0x3FE038D54EA3D834, 0xBC8EC2134D851665, 0xBFD78CDD551EE51A, 0x3FCD90093AE10928
    .quad 0xBFC09E77D40E01CE, 0x3FB1192F5BD6873C, 0xBFA054D68296D26A, 0x3F8D43A7C7A7C0FA
    .quad 0xBF78C97DD23CACEB, 0x3F63F818962C9A60, 0xBF4EC0D293395F67, 0x3F36B984C0138DD8
    .quad 0xBF202A04A14E43AA, 0x3F0635D5FE5FC73C, 0xBEEE412F7345926E, 0x3ED37D7863EBADE2
vetra_sp_erfcx_b: # E(x), x in [1, 2], u = x - 3/2; degree 16; layout c0_hi, c0_lo, c1..c16 (ascending)
    .quad 0x3FD494DAFFA2AD68, 0x3C739BDF0F0D8E21, 0xBFC4F1988444CAF6, 0x3FB37EA271BC54BD
    .quad 0xBFA0DC51D2941FE8, 0x3F8B65944F34F932, 0xBF7513ED75FE3AA1, 0x3F5EE705E7339EA0
    .quad 0xBF45B0AC006DED44, 0x3F2D4509D2E96628, 0xBF130C0DEEF7E30B, 0x3EF7F996B47B4062
    .quad 0xBEDD41BCF828A13D, 0x3EC156FD6FB88DA9, 0xBEA3F2AEC68E0EF9, 0x3E866EFCC06CA710
    .quad 0xBE6A998623712D22, 0x3E4C702A07F72A49
vetra_sp_xerfcx_c: # x*E(x), x in [2, 4], u = x - 3; degree 18; layout c0_hi, c0_lo, c1..c18 (ascending)
    .quad 0x3FE12F21DDD9F5E2, 0xBC8962BF736A7417, 0x3F9043FE1A98C0DB, 0xBF7B8589297C81E6
    .quad 0x3F6409CC2ED3E521, 0xBF4A8D67C44AA592, 0x3F306D6AE4446E3D, 0xBF134206E354F916
    .quad 0x3EF595F1AEC8653B, 0xBED7476EE7AB2A9E, 0x3EB843F646EAC571, 0xBE9888694DE4ECDC
    .quad 0x3E781F4023A963E2, 0xBE571EEB596E0A43, 0x3E35ABCC1EB19BC4, 0xBE13D6564527832D
    .quad 0x3DF15A92BD3DEDAC, 0xBDCE912E97BE7566, 0x3DB0A8B4F662C9D5, 0xBD8C0E114F432660
vetra_sp_xerfcx_d: # x*E(x), x in [4, 8], u = x - 6; degree 20; layout c0_hi, c0_lo, c1..c20 (ascending)
    .quad 0x3FE1D02763676159, 0x3C65FD6C32CE54CC, 0x3F63C7764A81F445, 0xBF42CC4FDDA1B69D
    .quad 0x3F1F64CD9C07F960, 0xBEF84D047D1D77E8, 0x3ED1DCA82F0DBBE0, 0xBEA942834F1BCFC6
    .quad 0x3E81513470EDB7D9, 0xBE5723F275EF9B1F, 0x3E2E3E7FAFF0AE86, 0xBE0361CD61CF6FD5
    .quad 0x3DD8693E13BA641E, 0xBDAE419CA2025B70, 0x3D8275F74C2B0DFB, 0xBD563DC9CFE19624
    .quad 0x3D2AC6ACDA91B5E7, 0xBCFF7017B27AB2B5, 0x3CD032B38059327B, 0xBCA2B4548016C952
    .quad 0x3C81F6B8059610BE, 0xBC540F06A0400434
vetra_sp_xerfcx_e: # x*E(x), x in [8, 16], u = x - 12; degree 20; layout c0_hi, c0_lo, c1..c20 (ascending)
    .quad 0x3FE1FDF5146864BA, 0xBC6B27005B11A9CF, 0x3F34F67F473CC3E4, 0xBF04AE32648FB87B
    .quad 0x3ED21338AB442EE7, 0xBE9D8636A1798CD8, 0x3E6712C5CAB67475, 0xBE317989E6E244C7
    .quad 0x3DF9D8BFD3EE5C16, 0xBDC2C1BDC667F919, 0x3D8ACDA28FB226E0, 0xBD52E6991589C8D9
    .quad 0x3D1A5C0C7B16686F, 0xBCE231CA8E8F59C8, 0x3CA8D1D9194AF288, 0xBC70D833579B1299
    .quad 0x3C37756D9597675F, 0xBBFF59D290CDF9F4, 0x3BBFED5B896DE841, 0xBB853C434791B78B
    .quad 0x3B5F4C102C0FFE96, 0xBB2455EE4AEC3DE7
vetra_sp_xerfcx_f: # x*E(x), x in [16, 28], u = x - 22; degree 18; layout c0_hi, c0_lo, c1..c18 (ascending)
    .quad 0x3FE20914C6F34261, 0x3C8AA5B8764EB5E0, 0x3F0B9BD9F029A95D, 0xBECDFED08F16D0D3
    .quad 0x3E8CF017AA110FB1, 0xBE4A256FCC16562C, 0x3E06A7F19790D946, 0xBDC311311B67150C
    .quad 0x3D7F683047055794, 0xBD396FCFF350453E, 0x3CF453BB21451396, 0xBCB010AA02FA9E93
    .quad 0x3C6925C540644B39, 0xBC2389070C4FB917, 0x3BDE62090C15B996, 0xBB974AA695B8A8CA
    .quad 0x3B503081BE1C750C, 0xBB089C2B531CE2BA, 0x3ACDC7C41C80185C, 0xBA865899230CA57A
vetra_sp_gamma1: # Gamma(1 + f), f in [0, 1], u = f - 1/2; degree 22; layout c0_hi, c0_lo, c1..c22 (ascending)
    .quad 0x3FEC5BF891B4EF6B, 0xBC8618F13EB7CA89, 0x3FA08EA88EE5619C, 0x3FDA8C4DBA620D58
    .quad 0xBFBB77AC1CA2DCAB, 0x3FC283BD374EADAB, 0xBFB3D88CFE56716E, 0x3FAE022B743D0702
    .quad 0xBFA374FD5A85A843, 0x3F9A752C67EB605D, 0xBF91A2C30F8DEF74, 0x3F87991E760184A3
    .quad 0xBF7F7FA735E7333E, 0x3F7504D6F0E1FFFE, 0xBF6C0C9137946E79, 0x3F62B48ECB68CFAD
    .quad 0xBF58CF2AFF0A8622, 0x3F508A9773A0B118, 0xBF474558A9281AEF, 0x3F3F076F989EF310
    .quad 0xBF2BBD59618E79EF, 0x3F227E540FA0105E, 0xBF31123E91F561A5, 0x3F26C3032E6C6F69
vetra_sp_sinpi_s: # sin(pi r)/r, z = r^2 in [0, 1/16], u = z; degree 7; layout c0_hi, c0_lo, c1..c7 (ascending)
    .quad 0x400921FB54442D18, 0x3CA1A5F137C645C8, 0xC014ABBCE625BE53, 0x400466BC6775AAD9
    .quad 0xBFE32D2CCE62AC22, 0x3FB50783485CBD83, 0xBF7E3074B4FF3058, 0x3F3E8EED12EE00A3
    .quad 0xBEF6C5B875D4E739
vetra_sp_cospi_c: # cos(pi r), z = r^2 in [0, 1/16], u = z; degree 8; layout c0_hi, c0_lo, c1..c8 (ascending)
    .quad 0x3FF0000000000000, 0xBB327E0F01AD9E34, 0xC013BD3CC9BE45DE, 0x40103C1F081B5AC4
    .quad 0xBFF55D3C7E3CBFED, 0x3FCE1F5068919A8A, 0xBF9A6D1F29F1C7FA, 0x3F5F9D3854812AE6
    .quad 0xBF1B6DD6CFA280AF, 0x3ED1E2A69FA47A81
vetra_sp_lg_h: # lgamma(1 + x)/x, x in [0, 1/2], u = x; degree 17; layout c0_hi, c0_lo, c1..c17 (ascending)
    .quad 0xBFE2788CFC6FB619, 0x3C577E762BDD33B1, 0x3FEA51A6625307D1, 0xBFD9A4D55BEAAFDA
    .quad 0x3FD151322AC6D789, 0xBFCA8B9C174F380E, 0x3FC5B40CA71EDBF9, 0xBFC27039677F53D2
    .quad 0x3FC010AA31322991, 0xBFBC7FB8CF32A4A8, 0x3FB99B500BEB7935, 0xBFB72EEEA81BC9AB
    .quad 0x3FB4EBB644410697, 0xBFB259F66D47A9C8, 0x3FADD589D59870C5, 0xBFA4E1017606EBB6
    .quad 0x3F96BE9BD2D38E0A, 0xBF809CBAD34E772A, 0x3F57DA8A47C88460
vetra_sp_lg_a: # lgamma(x)/((x-1)(x-2)), x in [1/2, 5/4], u = x - 7/8; degree 24; layout c0_hi, c0_lo, c1..c24 (ascending)
    .quad 0x3FE389A1D88ABAAD, 0x3C6C6AFB47142640, 0xBFD294DF52516F57, 0x3FCAC27D68538FBE
    .quad 0xBFC699A5F35A7E04, 0x3FC4A6EFC4BA3A3B, 0xBFC3BFA2D9FF95A8, 0x3FC371CCCE4D2F78
    .quad 0xBFC38A40DBB15E95, 0x3FC3EFA62800E92B, 0xBFC494DAD51E36DB, 0x3FC57339FC978514
    .quad 0xBFC68810E9DF5203, 0x3FC7D2AA458D5BA5, 0xBFC950CBEB16A533, 0x3FCB0C38AC622EA1
    .quad 0xBFCD3EDDA7D63913, 0x3FCF80CACE8F7368, 0xBFCFB389E1FAA0CF, 0x3FD1285E82932EDC
    .quad 0xBFDAD1929C72DC0A, 0x3FDD5092E9B06D07, 0x3FB21908DCA09935, 0xBFB4E5BBE1F1AB4D
    .quad 0xBFF62DB122BD075C, 0x3FF86DBD8C1688BD
vetra_sp_lg_b: # lgamma(x)/((x-1)(x-2)), x in [5/4, 5/2], u = x - 15/8; degree 22; layout c0_hi, c0_lo, c1..c22 (ascending)
    .quad 0x3FDBE5346F51A230, 0xBC404EEE7FF5CF10, 0xBFBBF346F5DE0AD4, 0x3FA384CAEF1E460E
    .quad 0xBF8F3CB040748D77, 0x3F7AE0B9BE13AB1F, 0xBF682BEF48FE65EA, 0x3F5661E03B7877D1
    .quad 0xBF4527A91D9FB326, 0x3F344C7247648C84, 0xBF23B3D6A73BC9F4, 0x3F134C4F5944CA85
    .quad 0xBF030A7DC81B1D19, 0x3EF2E6D96977A2F8, 0xBEE2DD1454ED748B, 0x3ED2E78340BCB46C
    .quad 0xBEC2F3126B973C58, 0x3EB3200B9C2B8283, 0xBEA422D53FF922B9, 0x3E94729609ED1A1F
    .quad 0xBE7E77FBE928FC34, 0x3E6EFC29B99DD35B, 0xBE7351AE5E88C280, 0x3E63CF906F16A9FC
vetra_sp_lg_c: # lgamma(x)/((x-1)(x-2)), x in [5/2, 4], u = x - 13/4; degree 18; layout c0_hi, c0_lo, c1..c18 (ascending)
    .quad 0x3FD54B70FD4D44EC, 0x3C6C27F93D5FB02C, 0xBFAADCEA6E1F2543, 0x3F866E19EABBF748
    .quad 0xBF650BAF74ADE47A, 0x3F450F30D78C0749, 0xBF25F26C76AFFEBE, 0x3F078447228D8E42
    .quad 0xBEE9B5A632D1B895, 0x3ECC88A21C27B726, 0xBEB00517E76EC6B2, 0x3E9227D6A4A5A042
    .quad 0xBE74BAE184C7A568, 0x3E57D133B780FA22, 0xBE3B8BDCCAE38D2E, 0x3E1FF421F3436331
    .quad 0xBE02146A64BD75E9, 0x3DE51D3BB732F87E, 0xBDD01600D6961651, 0x3DB2E98A89176AA0
vetra_sp_lg_d: # lgamma(x), x in [4, 8], u = x - 6; degree 22; layout c0_hi, c0_lo, c1..c22 (ascending)
    .quad 0x401326643C4479C9, 0x3CAA53C2789A6631, 0x3FFB4C420A50AD7C, 0x3FB735973273D5EC
    .quad 0xBF76626BC9B31B18, 0x3F40262026C6C708, 0xBF0BE37A8988D38C, 0x3EDAB0713FC81562
    .quad 0xBEAB4C58E3B0C171, 0x3E7D3F2594E5DB00, 0xBE5035998F21C507, 0x3E22705B40C36438
    .quad 0xBDF56791D080FC3A, 0x3DC940F96723C40E, 0xBD9E325B933C0544, 0x3D723FC0F1D61E48
    .quad 0xBD4630E89E97EF6F, 0x3D1B468068E4C62B, 0xBCF17D3447BE3DAC, 0x3CC5C82D7F7BFC2C
    .quad 0xBC9459E42CABB1A9, 0x3C6972E1DDA95D72, 0xBC530B7A7F61B7F4, 0x3C282C451BA7C358
vetra_sp_lg_e: # lgamma(x), x in [8, 12], u = x - 10; degree 14; layout c0_hi, c0_lo, c1..c14 (ascending)
    .quad 0x40299A8921A7F7CF, 0x3CC2C1F5D62D30AF, 0x40020396DC85CC92, 0x3FAAEC2E54649B9B
    .quad 0xBF5E2C64FE234D63, 0x3F1956EA09E3386A, 0xBED9835046625CD1, 0x3E9C8422CF93D03C
    .quad 0xBE610F3FD748AFC8, 0x3E2569CB2826821F, 0xBDEBDA63062E787B, 0x3DB29D309B9283E6
    .quad 0xBD7943619CD1DA2B, 0x3D418D36E1DD3FBB, 0xBD0C275356F5A5BB, 0x3CD4237F2E85D257
```

Helpers: the polynomial evaluator and the two scalar wrappers around the 4-lane kernels of snippet 11.

```asm
vetra_sp_poly:                            # xmm0 = u, rdi = table {c0_hi, c0_lo, c1..cn}, rcx = n (n >= 2) -> xmm0 = c0_hi + (c0_lo + u*Q(u)), xmm2 = the tail (c0_lo + u*Q(u))
    lea           rax, [rdi + rcx*8 + 8]  # &c_n
    vmovsd        xmm1, qword ptr [rax]   # acc = c_n
    dec           rcx
.Lsp_poly_loop:
    sub           rax, 8
    vfmadd213sd   xmm1, xmm0, qword ptr [rax]   # acc = acc*u + c_i (one rounding), i = n-1 .. 1
    dec           rcx
    jnz           .Lsp_poly_loop
    vmovsd        xmm2, qword ptr [rdi + 8]
    vfmadd231sd   xmm2, xmm1, xmm0        # tail = Q(u)*u + c0_lo
    vaddsd        xmm0, xmm2, qword ptr [rdi]   # y = c0_hi + tail: the only large rounding
    ret
vetra_sp_exp1:                            # xmm0 = x -> xmm0 = exp(x): the 4-lane kernel of snippet 11 with three dummy lanes (clobbers every vector register)
    sub           rsp, 72
    vxorpd        ymm1, ymm1, ymm1
    vmovupd       ymmword ptr [rsp], ymm1
    vmovsd        qword ptr [rsp], xmm0
    mov           rdi, rsp
    lea           rsi, [rsp + 32]
    call          vetra_exp_f64x4
    vmovsd        xmm0, qword ptr [rsp + 32]
    add           rsp, 72
    ret
vetra_sp_log1:                            # xmm0 = x -> xmm0 = log(x): the 4-lane kernel of snippet 11 with three dummy lanes (1.0)
    sub           rsp, 72
    vmovsd        xmm1, qword ptr [rip + vetra_k_one]
    vbroadcastsd  ymm1, xmm1
    vmovupd       ymmword ptr [rsp], ymm1
    vmovsd        qword ptr [rsp], xmm0
    mov           rdi, rsp
    lea           rsi, [rsp + 32]
    call          vetra_log_f64x4
    vmovsd        xmm0, qword ptr [rsp + 32]
    add           rsp, 72
    ret
```

`erf` and `erfc`. `erf(x) = x*g(x^2)` for `abs(x) < 1` with the product folded into one `fma`; for `abs(x) >= 1`, `erf = 1 - erfc` (the subtraction is exact enough: `erfc <= 0.16` there); `erfc(t) = E(t) * exp(-t^2)` for `t >= 1/2` with `E(t) = exp(t^2) erfc(t)` from a table and `t^2 = hi + lo` split exactly by `fma`, so the argument error of `exp` is not amplified by `t^2` (up to 741). `erfc(-t) = 2 - erfc(t)`.

```asm
vetra_sp_erf_small:                       # xmm0 = x, |x| < 1 -> xmm0 = erf(x) = x*g(x^2), the product folded into one fma
    vmovapd       xmm6, xmm0              # x
    vmulsd        xmm0, xmm0, xmm0        # u = z = x*x
    lea           rdi, [rip + vetra_sp_erf_g]
    mov           ecx, 14
    call          vetra_sp_poly           # xmm2 = tail of g
    vmulsd        xmm2, xmm2, xmm6        # x*tail
    vmovsd        xmm1, qword ptr [rdi]   # c0_hi = RN(2/sqrt(pi))
    vfmadd213sd   xmm1, xmm6, xmm2        # x*c0_hi + x*tail
    vmovapd       xmm0, xmm1
    ret
vetra_sp_erfc_core:                       # xmm0 = t in [1/2, 27.226): xmm0 = erfc(t) = E(t) * exp(-t^2) * (1 - lo), t^2 = hi + lo exactly
    sub           rsp, 24
    vmovsd        qword ptr [rsp], xmm0   # t
    xor           r8d, r8d                # r8 = 1: the table holds x*E(x) and a division follows
    vucomisd      xmm0, qword ptr [rip + vetra_k_one]
    jae           .Lerfc_ge1
    lea           rdi, [rip + vetra_sp_erfcx_a]
    mov           ecx, 14
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_0p75]
    jmp           .Lerfc_eval
.Lerfc_ge1:
    vucomisd      xmm0, qword ptr [rip + vetra_k_two]
    jae           .Lerfc_ge2
    lea           rdi, [rip + vetra_sp_erfcx_b]
    mov           ecx, 16
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_1p5]
    jmp           .Lerfc_eval
.Lerfc_ge2:
    mov           r8d, 1
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_4]
    jae           .Lerfc_ge4
    lea           rdi, [rip + vetra_sp_xerfcx_c]
    mov           ecx, 18
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_3]
    jmp           .Lerfc_eval
.Lerfc_ge4:
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_8]
    jae           .Lerfc_ge8
    lea           rdi, [rip + vetra_sp_xerfcx_d]
    mov           ecx, 20
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_6]
    jmp           .Lerfc_eval
.Lerfc_ge8:
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_16]
    jae           .Lerfc_ge16
    lea           rdi, [rip + vetra_sp_xerfcx_e]
    mov           ecx, 20
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_12]
    jmp           .Lerfc_eval
.Lerfc_ge16:
    lea           rdi, [rip + vetra_sp_xerfcx_f]
    mov           ecx, 18
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_22]
.Lerfc_eval:
    call          vetra_sp_poly
    test          r8d, r8d
    jz            .Lerfc_have_e
    vdivsd        xmm0, xmm0, qword ptr [rsp]   # E = (x*E)/x
.Lerfc_have_e:
    vmovsd        qword ptr [rsp + 8], xmm0     # E
    vmovsd        xmm1, qword ptr [rsp]
    vmulsd        xmm2, xmm1, xmm1              # hi = RN(t*t)
    vmovsd        xmm3, qword ptr [rip + vetra_k_signmask]
    vxorpd        xmm3, xmm3, xmm2              # -hi
    vmovapd       xmm4, xmm3
    vfmadd231sd   xmm4, xmm1, xmm1              # lo = t*t - hi (exact)
    vmovsd        qword ptr [rsp + 16], xmm4
    vmovapd       xmm0, xmm3
    call          vetra_sp_exp1                 # exp(-hi)
    vmovsd        xmm1, qword ptr [rsp + 8]   # E
    vmulsd        xmm2, xmm1, xmm0              # r1 = E * exp(-hi), rounded: only used to size the correction
    vmulsd        xmm2, xmm2, qword ptr [rsp + 16]   # t = r1 * lo
    vfmsub213sd   xmm1, xmm0, xmm2              # E*exp(-hi) - t: the exact product, a single rounding
    vmovapd       xmm0, xmm1
    add           rsp, 24
    ret
vetra_erfc_f64:                           # xmm0 = x -> xmm0 = erfc(x)
    vucomisd      xmm0, xmm0
    jp            .Lerfc_nan
    sub           rsp, 8
    vmovsd        qword ptr [rsp], xmm0   # x
    vmovsd        xmm5, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm1, xmm0, xmm5        # t = |x|
    vucomisd      xmm1, qword ptr [rip + vetra_k_half]
    jae           .Lerfc_big
    call          vetra_sp_erf_small      # |x| < 1/2: erfc = 1 - erf
    vmovsd        xmm1, qword ptr [rip + vetra_k_one]
    vsubsd        xmm0, xmm1, xmm0
    add           rsp, 8
    ret
.Lerfc_big:
    vucomisd      xmm1, qword ptr [rip + vetra_sp_erfc_zero]
    jae           .Lerfc_zero
    vmovapd       xmm0, xmm1
    call          vetra_sp_erfc_core
    jmp           .Lerfc_sign
.Lerfc_zero:
    vxorpd        xmm0, xmm0, xmm0
.Lerfc_sign:
    vxorpd        xmm2, xmm2, xmm2
    vucomisd      xmm2, qword ptr [rsp]   # 0 > x ?
    jbe           .Lerfc_done
    vmovsd        xmm1, qword ptr [rip + vetra_k_two]
    vsubsd        xmm0, xmm1, xmm0        # erfc(-t) = 2 - erfc(t)
.Lerfc_done:
    add           rsp, 8
    ret
.Lerfc_nan:
    vaddsd        xmm0, xmm0, xmm0
    ret
vetra_erf_f64:                            # xmm0 = x -> xmm0 = erf(x)
    vucomisd      xmm0, xmm0
    jp            .Lerf_nan
    vmovsd        xmm5, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm1, xmm0, xmm5        # t = |x|
    vucomisd      xmm1, qword ptr [rip + vetra_k_one]
    jb            vetra_sp_erf_small      # |x| < 1: tail call
    vucomisd      xmm1, qword ptr [rip + vetra_sp_erf_one]
    jae           .Lerf_one
    sub           rsp, 8
    vmovsd        qword ptr [rsp], xmm0   # x
    vmovapd       xmm0, xmm1
    call          vetra_sp_erfc_core
    vmovsd        xmm1, qword ptr [rip + vetra_k_one]
    vsubsd        xmm0, xmm1, xmm0        # erf(t) = 1 - erfc(t), t in [1, 5.92]
    vmovsd        xmm2, qword ptr [rip + vetra_k_signmask]
    vmovsd        xmm3, qword ptr [rsp]
    vandpd        xmm1, xmm3, xmm2
    vorpd         xmm0, xmm0, xmm1        # copysign(erf(t), x)
    add           rsp, 8
    ret
.Lerf_one:
    vmovsd        xmm2, qword ptr [rip + vetra_k_signmask]
    vandpd        xmm1, xmm0, xmm2
    vmovsd        xmm0, qword ptr [rip + vetra_k_one]
    vorpd         xmm0, xmm0, xmm1        # copysign(1, x)
    ret
.Lerf_nan:
    vaddsd        xmm0, xmm0, xmm0
    ret
```

`sinpi`, `cospi`, `tgamma` and `lgamma`. `sinpi`/`cospi` reduce by `k = rint(2x)`, `r = x - k/2` (exact) and use a degree-7/8 polynomial in `r^2` on `|r| <= 1/4`. `tgamma` for `x > 0` is `Gamma(1 + f) * prod (x - k)` with `f = x - floor(x)`: every factor `x - k` is **exact**, the product is carried as a double-double (`TwoProduct` through `fma`), and the single rounding is the final `ph + pl`; for `x < 0` it is `Gamma(1 + f) / prod (x + i)` over `i = 0..n` (all factors exact again, `f = x + n`), scaled by `2^-200` when `n > 140`; the reflection formula `pi / (sin(pi x) Gamma(1 - x))` is **not** used because `1 - x` is not exact and `psi(1 - x) * 2^-53` is a relative error of up to `6e-14` for `x = -127`. `lgamma` uses `x*H(x) - log(x)` on `(0, 1/2)`, `(x-1)(x-2) G(x)` on `[1/2, 4)` (the zeros at 1 and 2 are exact), direct fits on `[4, 12)`, and Stirling `(x - 1/2)(log x - 1) + (ln(2 pi)/2 - 1/2) + S(1/x)` from 12; for `x < 0` it is `lgamma(1 + x) - log(-x)` on `(-1/2, 0)` and the reflection `log(pi/abs(sinpi(x))) - lgamma(1 - x)` below (accurate in absolute, not relative, terms near the zeros of `lgamma` on the negative axis).

```asm
vetra_sp_pi_trig:                         # xmm0 = x (finite, |x| < 2^52), edi = 0: sin(pi x), edi = 1: cos(pi x) -> xmm0; xmm6 = r on return
    vaddsd        xmm1, xmm0, xmm0        # 2x (exact)
    vroundsd      xmm2, xmm2, xmm1, 8     # rint(2x): nearest even, inexact suppressed
    vcvttsd2si    rax, xmm2               # k
    vmulsd        xmm3, xmm2, qword ptr [rip + vetra_k_half]   # k/2 (exact)
    vsubsd        xmm0, xmm0, xmm3        # r = x - k/2, |r| <= 1/4, exact
    lea           r9, [rax + rdi]
    and           r9d, 3                  # quadrant of pi*x (+1 for cosine)
    vmovapd       xmm6, xmm0              # r
    vmulsd        xmm0, xmm0, xmm0        # u = z = r*r
    test          r9d, 1
    jnz           .Lpitrig_cos
    lea           rdi, [rip + vetra_sp_sinpi_s]
    mov           ecx, 7
    call          vetra_sp_poly           # xmm2 = tail of sin(pi r)/r, c0 = RN(pi)
    vmulsd        xmm2, xmm2, xmm6
    vmovsd        xmm1, qword ptr [rdi]
    vfmadd213sd   xmm1, xmm6, xmm2        # r*c0_hi + r*tail (one rounding)
    vmovapd       xmm0, xmm1
    jmp           .Lpitrig_sign
.Lpitrig_cos:
    lea           rdi, [rip + vetra_sp_cospi_c]
    mov           ecx, 8
    call          vetra_sp_poly           # cos(pi r)
.Lpitrig_sign:
    test          r9d, 2
    jz            .Lpitrig_done
    vmovsd        xmm1, qword ptr [rip + vetra_k_signmask]
    vxorpd        xmm0, xmm0, xmm1        # quadrants 2 and 3 are negative
.Lpitrig_done:
    ret
vetra_sinpi_f64:                          # xmm0 = x -> xmm0 = sin(pi x); NaN for +-Inf; copysign(0, x) at every integer
    vucomisd      xmm0, xmm0
    jp            .Lsinpi_nan
    vmovsd        xmm1, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm2, xmm0, xmm1
    vucomisd      xmm2, qword ptr [rip + vetra_k_maxdbl]
    ja            .Lsinpi_qnan
    vmovsd        xmm3, qword ptr [rip + vetra_k_signmask]
    vucomisd      xmm2, qword ptr [rip + vetra_sp_c_2p52]
    jae           .Lsinpi_zero            # |x| >= 2^52: an even integer
    sub           rsp, 8
    vmovsd        qword ptr [rsp], xmm0
    xor           edi, edi
    call          vetra_sp_pi_trig
    vxorpd        xmm1, xmm1, xmm1
    vucomisd      xmm0, xmm1
    jne           .Lsinpi_ret
    vmovsd        xmm3, qword ptr [rip + vetra_k_signmask]
    vmovsd        xmm2, qword ptr [rsp]
    vandpd        xmm0, xmm3, xmm2        # exact zero: sign of x
.Lsinpi_ret:
    add           rsp, 8
    ret
.Lsinpi_zero:
    vandpd        xmm0, xmm3, xmm0
    ret
.Lsinpi_qnan:
    vmovsd        xmm0, qword ptr [rip + vetra_k_qnan]
    ret
.Lsinpi_nan:
    vaddsd        xmm0, xmm0, xmm0
    ret
vetra_cospi_f64:                          # xmm0 = x -> xmm0 = cos(pi x); NaN for +-Inf; +0 at every half-integer
    vucomisd      xmm0, xmm0
    jp            .Lcospi_nan
    vmovsd        xmm1, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm2, xmm0, xmm1
    vucomisd      xmm2, qword ptr [rip + vetra_k_maxdbl]
    ja            .Lcospi_qnan
    vucomisd      xmm2, qword ptr [rip + vetra_sp_c_2p52]
    jae           .Lcospi_one             # |x| >= 2^52: an even integer
    mov           edi, 1
    call          vetra_sp_pi_trig
    vxorpd        xmm1, xmm1, xmm1
    vucomisd      xmm0, xmm1
    jne           .Lcospi_ret
    vxorpd        xmm0, xmm0, xmm0        # exact zero at half-integers is +0
.Lcospi_ret:
    ret
.Lcospi_one:
    vmovsd        xmm0, qword ptr [rip + vetra_k_one]
    ret
.Lcospi_qnan:
    vmovsd        xmm0, qword ptr [rip + vetra_k_qnan]
    ret
.Lcospi_nan:
    vaddsd        xmm0, xmm0, xmm0
    ret
vetra_sp_gamma_pos:                       # xmm0 = x in (0, 186), xmm1 = scale (a power of two) -> xmm0 = Gamma(x) * scale
    vmovapd       xmm7, xmm0              # x
    vmovapd       xmm13, xmm1             # scale
    vroundsd      xmm3, xmm3, xmm0, 9     # m = floor(x)
    vsubsd        xmm4, xmm0, xmm3        # f = x - m, exact
    vcvttsd2si    r10, xmm3
    vsubsd        xmm0, xmm4, qword ptr [rip + vetra_k_half]   # u = f - 1/2
    lea           rdi, [rip + vetra_sp_gamma1]
    mov           ecx, 22
    call          vetra_sp_poly           # xmm0 = G = Gamma(1 + f)
    vmulsd        xmm0, xmm0, xmm13       # exact scaling
    test          r10, r10
    jz            .Lgp_below1
    cmp           r10, 2
    jb            .Lgp_done               # m = 1: Gamma(x) = G
    vmovapd       xmm8, xmm0              # ph = G
    vxorpd        xmm9, xmm9, xmm9        # pl = 0
    lea           r11, [r10 - 1]          # k = m - 1 .. 1: factors x - k = f + (m - k) are exact
.Lgp_loop:
    vcvtsi2sd     xmm10, xmm10, r11
    vsubsd        xmm10, xmm7, xmm10      # y = x - k (exact)
    vmulsd        xmm11, xmm8, xmm10      # t = ph*y
    vmovapd       xmm12, xmm8
    vfmsub213sd   xmm12, xmm10, xmm11     # e = ph*y - t (exact)
    vfmadd213sd   xmm9, xmm10, xmm12      # pl = pl*y + e
    vmovapd       xmm8, xmm11
    dec           r11
    jnz           .Lgp_loop
    vaddsd        xmm0, xmm8, xmm9        # ph + pl
.Lgp_done:
    ret
.Lgp_below1:
    vdivsd        xmm0, xmm0, xmm7        # Gamma(x) = Gamma(1 + x)/x
    ret
vetra_tgamma_f64:                         # xmm0 = x -> xmm0 = tgamma(x)
    vucomisd      xmm0, xmm0
    jp            .Ltg_nan
    vxorpd        xmm1, xmm1, xmm1
    vucomisd      xmm0, xmm1
    je            .Ltg_zero
    jb            .Ltg_neg
    vucomisd      xmm0, qword ptr [rip + vetra_sp_tgamma_max]
    jae           .Ltg_inf
    vmovsd        xmm1, qword ptr [rip + vetra_k_one]
    jmp           vetra_sp_gamma_pos
.Ltg_zero:
    vmovsd        xmm1, qword ptr [rip + vetra_k_one]
    vdivsd        xmm0, xmm1, xmm0        # +-Inf with the sign of the zero
    ret
.Ltg_inf:
    vmovsd        xmm0, qword ptr [rip + vetra_sp_inf]
    ret
.Ltg_nan:
    vaddsd        xmm0, xmm0, xmm0
    ret
.Ltg_qnan:
    vmovsd        xmm0, qword ptr [rip + vetra_k_qnan]
    ret
.Ltg_neg:
    vucomisd      xmm0, qword ptr [rip + vetra_k_neginf]
    je            .Ltg_qnan               # tgamma(-Inf) = NaN
    vroundsd      xmm3, xmm3, xmm0, 9     # floor(x) = -n
    vucomisd      xmm3, xmm0
    je            .Ltg_qnan               # negative integer: pole, NaN
    vcvttsd2si    r10, xmm3
    vucomisd      xmm0, qword ptr [rip + vetra_sp_tgamma_neg0]
    jbe           .Ltg_negzero            # x <= -185: |tgamma(x)| < 2^-1075
    neg           r10                     # n = -floor(x) >= 1
    vsubsd        xmm4, xmm0, xmm3        # f = x + n in (0, 1), exact
    vmovapd       xmm7, xmm0              # x
    vsubsd        xmm0, xmm4, qword ptr [rip + vetra_k_half]
    lea           rdi, [rip + vetra_sp_gamma1]
    mov           ecx, 22
    call          vetra_sp_poly           # G = Gamma(1 + f)
    vmovsd        xmm8, qword ptr [rip + vetra_k_one]               # scale = 1
    cmp           r10, 140
    jbe           .Ltg_noscale
    vmovsd        xmm8, qword ptr [rip + vetra_sp_c_2m200]          # n > 140 (so |x| > 140): scale the product by 2^-200, it would overflow
.Ltg_noscale:
    vmulsd        xmm14, xmm0, xmm8                                 # G * scale (exact); ph starts at the scale
    vxorpd        xmm9, xmm9, xmm9        # pl = 0
    xor           r11d, r11d
.Ltg_negloop:                             # Gamma(x) = Gamma(1+f) / prod_{i=0..n} (x + i): every x + i is exact
    vcvtsi2sd     xmm10, xmm10, r11
    vaddsd        xmm10, xmm7, xmm10      # y = x + i (exact)
    vmulsd        xmm11, xmm8, xmm10
    vmovapd       xmm12, xmm8
    vfmsub213sd   xmm12, xmm10, xmm11     # e = ph*y - t
    vfmadd213sd   xmm9, xmm10, xmm12      # pl = pl*y + e
    vmovapd       xmm8, xmm11
    inc           r11
    cmp           r11, r10
    jbe           .Ltg_negloop
    vdivsd        xmm0, xmm14, xmm8       # q = (G scale)/ph
    vmovsd        xmm2, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm2, xmm2, xmm0
    vucomisd      xmm2, qword ptr [rip + vetra_k_maxdbl]
    ja            .Ltg_negret             # q overflowed to +-Inf: no correction (it would give Inf - Inf)
    vdivsd        xmm1, xmm9, xmm8        # t = pl/ph
    vfnmadd213sd  xmm1, xmm0, xmm0        # q*(1 - t)
    vmovapd       xmm0, xmm1
.Ltg_negret:
    ret
.Ltg_negzero:
    vxorpd        xmm0, xmm0, xmm0
    test          r10b, 1                 # floor(x) odd: Gamma(x) < 0
    jz            .Ltg_negzero_done
    vmovsd        xmm0, qword ptr [rip + vetra_k_signmask]
.Ltg_negzero_done:
    ret
vetra_sp_lgamma_pos:                      # xmm0 = x > 0 (finite or +Inf) -> xmm0 = lgamma(x)
    vucomisd      xmm0, qword ptr [rip + vetra_sp_lgamma_max]
    jae           .Llg_inf
    vucomisd      xmm0, qword ptr [rip + vetra_k_half]
    jb            .Llg_small
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_1p25]
    jb            .Llg_a
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_2p5]
    jb            .Llg_b
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_4]
    jb            .Llg_c
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_8]
    jb            .Llg_d
    vucomisd      xmm0, qword ptr [rip + vetra_sp_c_12]
    jb            .Llg_e
    jmp           .Llg_stirling
.Llg_a:
    lea           rdi, [rip + vetra_sp_lg_a]
    mov           ecx, 24
    vmovsd        xmm4, qword ptr [rip + vetra_sp_c_0p875]
    jmp           .Llg_wg
.Llg_b:
    lea           rdi, [rip + vetra_sp_lg_b]
    mov           ecx, 22
    vmovsd        xmm4, qword ptr [rip + vetra_sp_c_1p875]
    jmp           .Llg_wg
.Llg_c:
    lea           rdi, [rip + vetra_sp_lg_c]
    mov           ecx, 18
    vmovsd        xmm4, qword ptr [rip + vetra_sp_c_3p25]
.Llg_wg:                                  # lgamma(x) = (x-1)(x-2) G(x): the zeros at 1 and 2 are exact
    vmovapd       xmm7, xmm0
    vsubsd        xmm0, xmm0, xmm4        # u = x - centre
    call          vetra_sp_poly
    vsubsd        xmm1, xmm7, qword ptr [rip + vetra_k_one]
    vsubsd        xmm2, xmm7, qword ptr [rip + vetra_k_two]
    vmulsd        xmm1, xmm1, xmm2        # w = (x-1)(x-2)
    vmulsd        xmm0, xmm0, xmm1
    vxorpd        xmm3, xmm3, xmm3
    vaddsd        xmm0, xmm0, xmm3        # -0 becomes +0 (lgamma(1) = lgamma(2) = +0)
    ret
.Llg_d:
    lea           rdi, [rip + vetra_sp_lg_d]
    mov           ecx, 22
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_6]
    jmp           vetra_sp_poly
.Llg_e:
    lea           rdi, [rip + vetra_sp_lg_e]
    mov           ecx, 14
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_sp_c_10]
    jmp           vetra_sp_poly
.Llg_small:                               # 0 < x < 1/2: lgamma(x) = x*H(x) - log(x), H(x) = lgamma(1+x)/x
    sub           rsp, 24
    vmovsd        qword ptr [rsp], xmm0
    lea           rdi, [rip + vetra_sp_lg_h]
    mov           ecx, 17
    call          vetra_sp_poly
    vmovsd        qword ptr [rsp + 8], xmm0
    vmovsd        xmm0, qword ptr [rsp]
    call          vetra_sp_log1
    vmovsd        xmm1, qword ptr [rsp + 8]
    vmovsd        xmm2, qword ptr [rsp]
    vfmsub213sd   xmm1, xmm2, xmm0        # x*H - log(x)
    vmovapd       xmm0, xmm1
    add           rsp, 24
    ret
.Llg_stirling:                            # 12 <= x < 2.56e305
    sub           rsp, 24
    vmovsd        qword ptr [rsp], xmm0
    call          vetra_sp_log1
    vsubsd        xmm0, xmm0, qword ptr [rip + vetra_k_one]   # t = log(x) - 1
    vmovsd        xmm1, qword ptr [rsp]
    vsubsd        xmm2, xmm1, qword ptr [rip + vetra_k_half]  # x - 1/2
    vmovsd        xmm3, qword ptr [rip + vetra_sp_lg_k]
    vfmadd231sd   xmm3, xmm2, xmm0        # L = (x - 1/2)*t + (ln(2 pi)/2 - 1/2)
    vmovsd        xmm4, qword ptr [rip + vetra_k_one]
    vdivsd        xmm4, xmm4, xmm1        # w = 1/x
    vmulsd        xmm5, xmm4, xmm4        # w2
    lea           rax, [rip + vetra_sp_stirling]
    vmovsd        xmm6, qword ptr [rax + 56]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 48]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 40]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 32]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 24]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 16]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 8]
    vfmadd213sd   xmm6, xmm5, qword ptr [rax + 0]
    vmulsd        xmm6, xmm6, xmm4        # S = w*P(w2)
    vaddsd        xmm0, xmm3, xmm6
    add           rsp, 24
    ret
.Llg_inf:
    vmovsd        xmm0, qword ptr [rip + vetra_sp_inf]
    ret
vetra_lgamma_f64:                         # xmm0 = x -> xmm0 = lgamma(x) = log|Gamma(x)|
    vucomisd      xmm0, xmm0
    jp            .Llgam_nan
    vxorpd        xmm1, xmm1, xmm1
    vucomisd      xmm0, xmm1
    je            .Llg_inf                # lgamma(+-0) = +Inf
    jb            .Llgam_neg
    jmp           vetra_sp_lgamma_pos
.Llgam_nan:
    vaddsd        xmm0, xmm0, xmm0
    ret
.Llgam_neg:
    vmovsd        xmm1, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm2, xmm0, xmm1
    vucomisd      xmm2, qword ptr [rip + vetra_k_maxdbl]
    ja            .Llg_inf                # lgamma(-Inf) = +Inf
    vucomisd      xmm2, qword ptr [rip + vetra_k_half]
    jb            .Llgam_smallneg         # -1/2 < x < 0
    vroundsd      xmm1, xmm1, xmm0, 9
    vucomisd      xmm1, xmm0
    je            .Llg_inf                # negative integer: pole
    sub           rsp, 24
    vmovsd        qword ptr [rsp], xmm0
    xor           edi, edi
    call          vetra_sp_pi_trig        # s = sinpi(x)
    vmovsd        xmm1, qword ptr [rip + vetra_k_absmask]
    vandpd        xmm0, xmm0, xmm1        # |s|
    vmovsd        xmm1, qword ptr [rip + vetra_sp_pi_hi]
    vdivsd        xmm0, xmm1, xmm0        # pi/|s| >= pi
    call          vetra_sp_log1
    vmovsd        qword ptr [rsp + 8], xmm0
    vmovsd        xmm0, qword ptr [rip + vetra_k_one]
    vsubsd        xmm0, xmm0, qword ptr [rsp]   # 1 - x
    call          vetra_sp_lgamma_pos
    vmovsd        xmm1, qword ptr [rsp + 8]
    vsubsd        xmm0, xmm1, xmm0        # log(pi/|sinpi x|) - lgamma(1 - x)
    add           rsp, 24
    ret
.Llgam_smallneg:                          # lgamma(x) = lgamma(1 + x) - log(-x): both terms are positive, no cancellation, and no overflow of pi/sin for tiny |x|
    sub           rsp, 24
    vmovsd        qword ptr [rsp], xmm0
    vaddsd        xmm0, xmm0, qword ptr [rip + vetra_k_one]
    call          vetra_sp_lgamma_pos
    vmovsd        qword ptr [rsp + 8], xmm0
    vmovsd        xmm0, qword ptr [rsp]
    vmovsd        xmm1, qword ptr [rip + vetra_k_signmask]
    vxorpd        xmm0, xmm0, xmm1        # -x = |x|
    call          vetra_sp_log1
    vmovsd        xmm1, qword ptr [rsp + 8]
    vsubsd        xmm0, xmm1, xmm0
    add           rsp, 24
    ret
```

The exact IEEE kernels: `fma` (one instruction, the contract of snippet 8), `frexp` and `ldexp` (integer manipulation of the exponent field; `ldexp` scales in at most three multiplications so that only the last one can round, into the subnormal range), `nextafter` (sign-magnitude step, `+-0` to `+-2^-1074`), and `fmod`/`remainder` by exact binary long division of the significands (no x87 `fprem`, no division, no floating-point rounding anywhere): the loop runs `ex - ey + 1` steps, at most `2098`, and keeps the remainder below `2^54`.

```asm
vetra_fma_f64:                            # xmm0 = a, xmm1 = b, xmm2 = c -> xmm0 = a*b + c with one rounding (FMA3; the software twin of snippet 8 is the fallback)
    vfmadd213sd   xmm0, xmm1, xmm2        # xmm0 = xmm1*xmm0 + xmm2
    ret
vetra_frexp_f64:                          # xmm0 = x -> xmm0 = m with |m| in [1/2, 1), eax = e, x = m*2^e; +-0, +-Inf and NaN return x and e = 0
    vmovq         rcx, xmm0
    xor           esi, esi                # exponent adjustment for subnormals
    mov           rax, rcx
    shr           rax, 52
    and           eax, 0x7FF              # biased exponent field
    cmp           eax, 0x7FF
    je            .Lfrexp_special
    test          eax, eax
    jnz           .Lfrexp_normal
    mov           rdx, rcx
    shl           rdx, 1                  # drop the sign bit
    jz            .Lfrexp_special         # +-0
    vmulsd        xmm0, xmm0, qword ptr [rip + vetra_k_two54]   # subnormal: scale into the normal range (exact)
    vmovq         rcx, xmm0
    mov           rax, rcx
    shr           rax, 52
    and           eax, 0x7FF
    mov           esi, -54
.Lfrexp_normal:
    lea           eax, [rax + rsi - 1022] # e = field - 1022 (+ adjustment)
    mov           rdx, 0x800FFFFFFFFFFFFF # keep sign and fraction
    and           rcx, rdx
    mov           rdx, 0x3FE0000000000000 # exponent field 1022: [1/2, 1)
    or            rcx, rdx
    vmovq         xmm0, rcx
    ret
.Lfrexp_special:
    xor           eax, eax
    ret
vetra_ldexp_f64:                          # xmm0 = x, edi = n -> xmm0 = x*2^n, one rounding (scalbn; identical to ldexp for a binary radix)
    movsxd        rax, edi
    cmp           rax, 1023
    jle           .Lldexp_low
    vmulsd        xmm0, xmm0, qword ptr [rip + vetra_sp_p1023]
    sub           rax, 1023
    cmp           rax, 1023
    jle           .Lldexp_final
    vmulsd        xmm0, xmm0, qword ptr [rip + vetra_sp_p1023]
    sub           rax, 1023
    cmp           rax, 1023
    jle           .Lldexp_final
    mov           eax, 1023
    jmp           .Lldexp_final
.Lldexp_low:
    cmp           rax, -1022
    jge           .Lldexp_final
    vmulsd        xmm0, xmm0, qword ptr [rip + vetra_sp_pm969]   # 2^-1022 * 2^53: the 2^53 keeps the intermediate normal, so only the last multiply rounds
    add           rax, 969
    cmp           rax, -1022
    jge           .Lldexp_final
    vmulsd        xmm0, xmm0, qword ptr [rip + vetra_sp_pm969]
    add           rax, 969
    cmp           rax, -1022
    jge           .Lldexp_final
    mov           eax, -1022
.Lldexp_final:
    add           eax, 1023
    shl           rax, 52                 # 2^n as a normal double
    vmovq         xmm1, rax
    vmulsd        xmm0, xmm0, xmm1
    ret
vetra_nextafter_f64:                      # xmm0 = x, xmm1 = y -> next double after x toward y; nextafter(x, x) = y; NaN if either is NaN; +-0 -> +-2^-1074 with the sign of y
    vucomisd      xmm0, xmm1
    jp            .Lnext_nan
    je            .Lnext_equal
    vmovq         rax, xmm0
    vxorpd        xmm2, xmm2, xmm2
    vucomisd      xmm0, xmm2
    je            .Lnext_zero
    seta          cl                      # x > 0
    vucomisd      xmm1, xmm0
    seta          dl                      # y > x (up)
    cmp           cl, dl
    jne           .Lnext_dec
    inc           rax                     # up and positive, or down and negative: magnitude + 1
    jmp           .Lnext_done
.Lnext_dec:
    dec           rax                     # magnitude - 1
.Lnext_done:
    vmovq         xmm0, rax
    ret
.Lnext_zero:
    vmovq         rax, xmm1
    mov           rdx, 0x8000000000000000
    and           rax, rdx
    or            rax, 1
    vmovq         xmm0, rax
    ret
.Lnext_equal:
    vmovapd       xmm0, xmm1
    ret
.Lnext_nan:
    vaddsd        xmm0, xmm0, xmm1
    ret
vetra_sp_decomp:                          # rax = |bits| of a finite non-zero double -> rax = m in [2^52, 2^53), rdx = e, value = m * 2^e (clobbers rsi, rcx)
    mov           rdx, rax
    shr           rdx, 52                 # biased exponent field
    jz            .Ldecomp_sub
    mov           rsi, 0x000FFFFFFFFFFFFF
    and           rax, rsi
    mov           rsi, 0x0010000000000000
    or            rax, rsi
    sub           rdx, 1075
    ret
.Ldecomp_sub:                             # subnormal: m = raw fraction, normalised by a left shift
    bsr           rsi, rax
    mov           ecx, 52
    sub           ecx, esi                # shift count
    shl           rax, cl
    mov           rdx, -1074
    movsxd        rcx, ecx
    sub           rdx, rcx                # e = -1074 - shift
    ret
vetra_sp_remcore:                         # xmm0 = x, xmm1 = y, edi = 0 (fmod) / 1 (remainder: ties to even) -> xmm0; eax = sign(x/y) * (|quotient| mod 8)
    vmovq         rax, xmm0
    vmovq         r9, xmm1
    mov           rdx, 0x7FFFFFFFFFFFFFFF
    and           rax, rdx                # |x|
    and           r9, rdx                 # |y|
    mov           r8, 0x7FF0000000000000
    cmp           rax, r8
    ja            .Lrem_nan
    cmp           r9, r8
    ja            .Lrem_nan
    cmp           rax, r8
    jae           .Lrem_invalid           # |x| = Inf
    test          r9, r9
    jz            .Lrem_invalid           # y = +-0
    cmp           r9, r8
    je            .Lrem_ret_x             # y = Inf
    test          rax, rax
    jz            .Lrem_ret_x             # x = +-0
    call          vetra_sp_decomp
    mov           r10, rax                # mx
    mov           r11, rdx                # ex
    mov           rax, r9
    call          vetra_sp_decomp
    mov           rcx, rax                # my
    mov           r9, rdx                 # ey
    mov           rsi, r11
    sub           rsi, r9                 # n = ex - ey
    jl            .Lrem_small
    mov           rdx, r10                # r = mx
    xor           eax, eax                # q
.Lrem_loop:                               # binary long division of mx*2^n by my: n + 1 steps, r stays below 2^54
    xor           r8d, r8d
    cmp           rdx, rcx
    jb            .Lrem_noq
    sub           rdx, rcx
    mov           r8d, 1
.Lrem_noq:
    shl           rax, 1
    or            rax, r8
    test          rsi, rsi
    jz            .Lrem_div_done
    shl           rdx, 1
    dec           rsi
    jmp           .Lrem_loop
.Lrem_div_done:                           # rdx = |x| mod |y| in units of 2^ey, rax = quotient bits
    test          edi, edi
    jz            .Lrem_build
    lea           r8, [rdx + rdx]         # 2r
    cmp           r8, rcx
    jb            .Lrem_build
    ja            .Lrem_up
    test          al, 1                   # tie: keep the even quotient
    jz            .Lrem_build
.Lrem_up:
    sub           rdx, rcx                # r - |y| < 0
    inc           rax
    jmp           .Lrem_build
.Lrem_small:                              # ex < ey, so |x| < |y|
    test          edi, edi
    jz            .Lrem_ret_x
    cmp           rsi, -1
    jne           .Lrem_ret_x             # |x| < |y|/2
    cmp           r10, rcx
    jbe           .Lrem_ret_x             # |x| <= |y|/2: nearest multiple is 0 (tie: 0 is even)
    add           rcx, rcx
    sub           r10, rcx                # |x| - |y| in units of 2^ex (ey = ex + 1)
    mov           rdx, r10
    mov           eax, 1
    mov           r9, r11                 # unit exponent = ex
.Lrem_build:                              # rdx = signed remainder of the magnitudes in units of 2^r9, rax = quotient bits
    vmovq         r8, xmm0
    vmovq         rsi, xmm1
    and           eax, 7
    mov           r10, r8
    xor           r10, rsi
    jns           .Lrem_qpos
    neg           eax                     # x/y < 0
.Lrem_qpos:
    mov           r10, r8
    shr           r10, 63                 # sign of x
    test          rdx, rdx
    jns           .Lrem_mag
    neg           rdx
    xor           r10d, 1                 # remainder opposite to x
.Lrem_mag:
    test          rdx, rdx
    jz            .Lrem_zero
    vcvtsi2sd     xmm0, xmm0, rdx         # exact, rdx < 2^53
    cmp           r9, -1022
    jge           .Lrem_direct
    vmulsd        xmm0, xmm0, qword ptr [rip + vetra_sp_pm1022]   # normal, exact
    lea           r9, [r9 + 1022 + 1023]
    shl           r9, 52
    vmovq         xmm1, r9
    vmulsd        xmm0, xmm0, xmm1        # exact: the remainder is representable
    jmp           .Lrem_sign
.Lrem_direct:
    lea           r9, [r9 + 1023]
    shl           r9, 52
    vmovq         xmm1, r9
    vmulsd        xmm0, xmm0, xmm1
    jmp           .Lrem_sign
.Lrem_zero:
    vxorpd        xmm0, xmm0, xmm0
    mov           r10, r8
    shr           r10, 63                 # an exact zero keeps the sign of x
.Lrem_sign:
    test          r10d, r10d
    jz            .Lrem_done
    vmovsd        xmm1, qword ptr [rip + vetra_k_signmask]
    vxorpd        xmm0, xmm0, xmm1
.Lrem_done:
    ret
.Lrem_ret_x:
    xor           eax, eax
    ret                                   # xmm0 = x unchanged
.Lrem_invalid:
    vmovsd        xmm0, qword ptr [rip + vetra_k_qnan]
    xor           eax, eax
    ret
.Lrem_nan:
    vaddsd        xmm0, xmm0, xmm1        # a NaN operand propagates (quieted)
    xor           eax, eax
    ret
vetra_fmod_f64:                           # xmm0 = x, xmm1 = y -> xmm0 = x - trunc(x/y)*y, exact, sign of x
    xor           edi, edi
    jmp           vetra_sp_remcore
vetra_remainder_f64:                      # xmm0 = x, xmm1 = y -> xmm0 = x - n*y, n = x/y rounded to nearest even, exact; eax as remquo
    mov           edi, 1
    jmp           vetra_sp_remcore
```

**Verification (executed on the build host: Intel Xeon Gold 6230R, AVX2, FMA, AVX-512F/DQ/BW/VL; C harness compiled and linked against these fences, test code not shipped).** The five fences above were extracted from this file, assembled with `as --64` (Intel syntax), linked with the fences of snippet 11 and called from a C harness. References: 90-digit (140-digit working precision) decimal arithmetic (Taylor series for `erf` below 3, Laplace continued fraction for `erfc` above, Stirling with Bernoulli numbers shifted to `x >= 120` for `Gamma`/`lgamma`), cross-checked against glibc 2.43 (`erf`, `erfc`, `tgamma`, `lgamma`) on a list of 39 special arguments; python3 was used privately for the references and fits, never in the repository. The error is `abs(y - ref) / ulp(ref)` with `ulp` of the binade of the exact result.

| Check | Result |
| :--- | :--- |
| Assembles (`check_x86.py --asm-only`) | all five fences |
| `erf`: 130 013 samples (log-uniform `[1e-300, 6.5]`, uniform `[-6.5, 6.5]`, `[0.9, 1.1]`, boundaries) | max `1.19` ulp (at `0.96495772053068363`), `1.9 %` above 0.5 ulp, `16` above 1 ulp, none above 2 |
| `erfc`: 150 012 samples on `[-7, 28]` plus 250 000 uniform on `[2, 27.2]` | max `2.69` ulp (`x = 22.0703`), `0.2 %` above 2 ulp; results in the subnormal range (`x > 26.55`) within `1` quantum `2^-1074` |
| `tgamma`: 140 508 samples (`(0, 171.62)`, `(-170.5, 0)`, `(-185, -170.5)`, within `2^-5..2^-40` of negative integers, `x < 1`) | max `1.67` ulp (`x = -148.94`); none above 2; subnormal results within 1 quantum |
| `lgamma` positive, 106 007 samples (`1e-300 .. 2.5e305`) | max `2.52` ulp (`[1/2, 5/4)`), `1.81` on `(0, 1/2)`, `1.94` on `[5/4, 5/2)`, `1.74`, `1.89`, `0.95` on the three fits above, `1.79` on `[12, 60)`, `1.00` above `1e6`; `lgamma(1)` and `lgamma(2)` are `+0` |
| `lgamma` negative, 45 000 samples | `<= 3.80` ulp of `max(1, abs(result))` everywhere; relative error is unbounded only near the zeros of `lgamma` (`-2.4571...`, `-2.7476...`, `-3.1435...`, ...): `4614` ulp of the tiny result at `-2.4571817875660984`, i.e. an absolute error `<= 4` ulp of 1 |
| `sinpi`, `cospi`: 60 140 samples each (`[-50, 50]`, `[1e-300, 1]`, within `2^-5..2^-45` of integers and half-integers, `[-1e6, 1e6]`) | max `1.22` / `1.25` ulp; `sinpi(+-n) = +-0` with the sign of `n`, `cospi(n + 1/2) = +0` |
| special values against glibc, 39 arguments x 4 functions | identical except the documented differences: `erfc` of the last double below `27.226017111108366` (this kernel returns `+0`, glibc the smallest subnormal), 1-ulp differences in the interior |
| `fma`, `ldexp` (`n` in `[-2500, 2500]` and random 32-bit), `nextafter`, `fmod`, `remainder`, `frexp` against glibc, 3 000 000 pairs each (random bit patterns, moderate exponents, subnormals, `+-0`, `+-Inf`, `NaN`, extreme magnitudes) | `0` mismatches in bits (any `NaN` matches any `NaN`); the signed low three quotient bits of `remainder` match `remquo` in all 2 839 534 finite cases |

Gap items: G14 (Section 7) lists what is not covered.

---

# 6. Verification and pure-Vetra gate

| Check | Tool | What it proves |
| :--- | :--- | :--- |
| Snippets assemble | `python3 .dmp/.oth/round3/x86/tools/check_x86.py` (GNU `as --64`) | every fence of this file is valid Intel-syntax x86-64 |
| Snippets execute | C harnesses (not shipped) calling snippets 1-9 against reference code: bignum 200 000 random vectors, reductions 20 000 lengths, CRC32C check value `0xE3069283` for "123456789", perfect-hash and dispatch cases, FNV-1a, 500 000 wide multiplies, Horner (explicit `fma` versus separate multiply-add differ in thousands of cases, as intended), VNNI dot; snippets 12 and 13 (GEMM micro-kernels at 9 shapes, 1 and 6 threads, bit-exact against `fmaf`-ordered references; 20 000 quantized dots, 100 000 Q4 blocks, 2 M magic-number words) | semantics, not only syntax; AMX and BF16 snippets were assembled but not run on the build host |
| Kernel numerics | snippet 11 harness: 1.8 M to 2.2 M binary64 inputs per function against 90-digit references (cross-checked with `bc -l`), max ulp, special-value table, scalar versus 4-lane versus 8-lane bit comparison, Horner versus Estrin; exhaustive binary32 sweeps (C emulation) are in the math spec Section 10.12 | accuracy and width independence of the kernels, not only syntax |
| Special functions and exact bit kernels | snippet 14 harness: `erf` 130 013, `erfc` 400 012, `tgamma` 140 508, `lgamma` 151 007, `sinpi`/`cospi` 60 140 each against 140-digit references (cross-checked on 39 special arguments against glibc 2.43); `fma`, `ldexp`, `nextafter`, `fmod`, `remainder`, `frexp` 3 000 000 pairs each bit-compared with glibc | accuracy figures of the contract in `std-numerics-library.md` 19.2 and bit-exactness of the IEEE kernels |
| Encodings | assemble with two assemblers and compare ([arch](../vetra-bootstrap-arch-x86-64.md) §10) | no encoding is taken from memory |
| Feature paths | Intel SDE (`sde64 -- ...`) or `qemu-x86_64 -cpu max` for AVX-512, AMX, BF16 on hosts without them | gated kernels agree with the baseline kernels |
| Determinism | same inputs, `--mcpu` = x86-64, x86-64-v3, x86-64-v4: SHA-256 of outputs equal where the spec writes explicit `fma`; `Stage 2 == Stage 3` ([bootstrap](../vetra-asm-self-hosting-bootstrap.md) §6.1, `ERR_BOOT_012` on mismatch) | vector width and ISA level do not change bits |

Pure-Vetra form of the final gate (assembly stays in the `asm` fences above; failures map to `ERR_BOOT_012`, the non-deterministic-emission error of [`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) §7):

```vetra
$fn:"verify_x86_numeric_gate"(bool mxcsr_default, bool x87_free, bool tree_sha_equal) -> Result[bool, str] {
    if (!mxcsr_default) { $ret Err("ERR_BOOT_012: mxcsr not 0x1F80"); }
    if (!x87_free) { $ret Err("ERR_BOOT_012: x87 opcode in output"); }
    if (!tree_sha_equal) { $ret Err("ERR_BOOT_012: tree file bytes differ between stage2 and stage3"); }
    $ret Ok(true);
}
```

---

# 7. Gap list and inconsistencies

**Cells flagged "verify against SDM Vol.2":**

| Id | Cell | What to verify |
| :-: | :--- | :--- |
| G1 | rows 13, 14, 18, 25, 32 (snippet 9, section 1.2) | denormal and MXCSR behaviour of `VDPBF16PS`, `VCVTNEPS2BF16`, `TDPBF16PS`, `TDPFP16PS` (believed: round-to-nearest-even, MXCSR ignored, denormal inputs treated as zero, denormal results flushed) |
| G2 | rows 1, 8 (and rule "Estimates") | RECONCILED for what could be measured: `RSQRTPS` and `VRSQRT14PS` differ in 96.55 % of `[1, 4)` on this Intel host, so estimate-based results are not bit-portable even inside x86-64; `std-math-library.md` §8.4 and Section 10.11 now state the rule (strict `rsqrt` = `1.0/sqrt(x)`; estimate forms are the `_fast` tier). Still open (no hardware): the Intel versus AMD and Intel versus AArch64 comparison, believed different (SDM guarantees only the bound) |
| G3 | section 1.1, rows 16, 32 | CPUID bit for AVX-VNNI (leaf 7 sub 1 EAX[4]) and AMX-FP16 (leaf 7 sub 1 EAX[21]); AVX-VNNI-INT8 and AVX10 are not assumed |
| G4 | row 32 | no x86-64 hardware FP8/FP4 is assumed (software conversion); AVX10.2 / AMX-FP8 conversions, if wanted later, must be checked against the current ISE reference |
| G5 | row 79 | the whitespace set stripped before `key32` hashing (snippet 7 strips 0x20, 0x09, 0x0A, 0x0D); not stated in `derivatives-id-map.md` |
| G9 | snippet 11 | the Payne-Hanek slow path for `abs(x) >= 2^19` is not implemented in assembly: the 1216-bit `2/pi` table and the algorithm are verified in an integer model (math spec Section 10.4.4, error `2^-107`), the vector kernels only return the lane mask in `EAX` (PENDING CONVENTION MATH-VK-3) |
| G10 | snippet 11 | the SPLIT FMA profile (rounded multiply then rounded add) has no accuracy figure; the AVX-512 8-lane `sincos` was executed but its fence is not shown; the AMD (Zen) behaviour of the kernels was not run (every instruction used is IEEE-exact, so identical bits are expected) |
| G14 | snippet 14 (rows 1, 2, 9) | scalar kernels only: no lane-wise `erf`/`erfc`/`tgamma`/`lgamma`/`sinpi`/`cospi` (PENDING CONVENTION R5-SPEC-01); the AArch64 forms were not written; `tgamma` and `lgamma` results in the subnormal range and the `lgamma` reflection near its negative zeros are bounded in absolute terms only (R5-SPEC-03); `erfc` carries a `3` ulp contract (measured `2.69`, 400 012 samples: the true supremum is not proven); `digamma`, `beta`, Bessel `J0`/`J1` have no assembly (verified C/decimal models and measured figures are in `std-numerics-library.md` 19.7 to 19.9) |
| G15 | snippet 14 (`remainder`) | the quotient is kept as the signed low three bits (the C minimum); glibc keeps more bits and `remquo` of the numerics spec leaves the count open (PENDING CONVENTION R5-SPEC-04); the loop is a reference-grade `O(ex - ey)` algorithm (up to 2098 iterations): a vector or `lzcnt`-accelerated form is not provided |
| G11 | snippets 12, 13 | not run: AVX-VNNI-INT8 (`VPDPBSSD`), `AVX512_FP16`/BF16 GEMM variants, AMX GEMM loops, AMD Zen timing; the half-precision subtract/fma of the `lop3` magic-number scheme is verified in a binary16 model, not on hardware. The `110` GFLOP/s figure is informational on a shared VPS |

**Inconsistencies found (not fixed here; the adv-math-calc tree is locked):**

- **G6a (error bands in the locked tree)**: `gradient-tree-container.md` §13.2 says all tree-container errors of `docs/adv-math-calc/` were re-homed to the math/science band `E12000..E12999` and uses `E12600..E12619`, but the other 22 containers still declare `E8117..E8338` structs inside the graphs/runtime range, and the multi-architecture table says `E12600..E12979` (20 codes per container).
- **G6b (overlap)**: `laplace-tree-container.md` declares `E8165..E8176` and `inv-laplace-tree-container.md` declares `E8173..E8180`; `E8173..E8176` is claimed twice.
- **G6c (file extensions)**: the multi-architecture table names `.vgt/.vit/.vft/.vlt` as examples; the containers actually define 23 different extensions and magics (listed in rows 33-55), and some magics carry a version digit (`VGT1`, `VIT1`, `VFT1`, `VLT1`, `VZT1`) while the others do not.
- **G6d (stale numbers)**: the multi-architecture table quotes generation-time catalog sizes (for example 2065 non-empty lines for `derivatives.md`) that no longer match the catalog (14 930 entries); this file quotes no sizes and points to each container NOTE.
- **G7 (lowering detail the specs leave open)**: `gradient-tree-container.md` §10.1 says the reader pin is "1 atomic store"; on x86-TSO a plain `MOV` store can be reordered after a later load, so the pin must be `XCHG` (arch doc §6, `store(SeqCst)`); snippet 6 does this. The perfect-hash reductions are written `%` in the spec; they are lowered to `DIV` (not multiply-shift) to keep slot numbers identical.
- **G8 (link)**: `0-index.md` did not exist when this file was written, so the validator reports its link as broken until the controller writes it.

---

# 8. Coverage check

Computed from `.dmp/.oth/round3/x86/inventory.json` (group D) when this file was generated: std/math = 17, std/ml-dl = 15, adv-math-calc = 48, total = 80 documents; rows in Section 3: 80 (3.1: 17, 3.2: 15, 3.3.1: 23, 3.3.2: 23, 3.3.3: 2). Every basename of the group appears in its own table row; `check_x86.py` reports no MISSING line for group D.

## Cross-Links

[`0-index.md`](0-index.md) · [`1-seed-contract.md`](1-seed-contract.md) · [`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) · [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) · [`../vetra-bootstrap-tables-std-math-mldl.md`](../vetra-bootstrap-tables-std-math-mldl.md) · [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md)
