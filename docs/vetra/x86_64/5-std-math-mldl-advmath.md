# VETRA x86-64 PHASE-0 CONVERSION TABLE: `std/math`, `std/ml-dl` & `adv-math-calc` (GROUP D, 80 DOCUMENTS)

- **NOTE**: x86-64-only conversion table for every document of [`../../std/math/`](../../std/math/std-math-library.md) (17), [`../../std/ml-dl/`](../../std/ml-dl/std-ml-library.md) (15) and [`../../adv-math-calc/`](../../adv-math-calc/calculus/grad/gradient-tree-container.md) (48: 23 tree containers, 23 catalogs, 2 supporting documents). It deepens the multi-architecture table [`../vetra-bootstrap-tables-std-math-mldl.md`](../vetra-bootstrap-tables-std-math-mldl.md) for x86-64 only and does not copy its other columns. Index: [`0-index.md`](0-index.md); language-construct table: [`1-seed-contract.md`](1-seed-contract.md).
- **NOTE (phase 0)**: phase 0 is the Stage-0 assembly host compiler plus `Vetra-0` ([`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) §3, §15, §16). `Vetra-0` has no floating point (§2.2), so NONE of the 80 rows has a phase-0 presence; every row says so and names the smallest x86-64 primitive its first use needs. Platform baseline: [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) (register roles §1.1, syscalls §2.1.1, AVX-512/AMX §5, memory model §6).
- **NOTE (PROVISIONAL)**: the 48 `adv-math-calc` rows (numbers 33-80) are PROVISIONAL. That tree is owner-managed and locked (another session is editing it); it was read, never modified, and the rows are revised when the owner unlocks it. Gap G6 lists inconsistencies already visible in it.
- **NOTE (conventions)**: `$xxx` syntax; Apache-2.0; assembly only in `asm` fences (Intel syntax, `#` comments, GNU `as --64`); the snippets of Section 5 were assembled and, where the host CPU allows, executed against C references (bignum, reductions, CRC32C, perfect-hash lookup, FNV-1a, wide multiply, Horner, VNNI dot). The AMX and BF16 snippets (this host has no AMX or AVX512_BF16) were assembled only. Error names reuse `ERR_BOOT_001..016` or the library enums quoted from each spec; nothing new is invented.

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
| Estimates | `rcpps/rsqrtps/vrcp14ps/vrsqrt14ps` are NOT used in strict mode: their result bits are not architectural and differ between vendors (gap G2). Strict `rsqrt` = `sqrtsd` + `divsd`. | gap G2 |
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
| 1 | [`std-math-library.md`](../../std/math/std-math-library.md) (`$std::math`) | 2 (library). Stage 1 only needs an integer-only float-literal folder, which is not a consumer of this library | none: `Vetra-0` has no floats ([bootstrap](../vetra-asm-self-hosting-bootstrap.md) §2.2). First use needs `vetra_mul64_wide_seed` (snippet 7: 64x64->128 from `imul` and shifts) and `movq` bit moves (snippet 1) | SSE2 scalar `addsd/subsd/mulsd/divsd/sqrtsd` (baseline, no gate); `fma` -> `vfmadd231sd` (FMA3) else exact software fma (128-bit integer product; never `mulsd`+`addsd`); `floor/ceil/trunc/round` -> `roundsd` imm8 (SSE4.1) else integer bit-mask path; sin/cos/exp/log = Vetra polynomial kernels (Horner via `vfmadd213sd`, snippet 8) after Payne-Hanek reduction above `2^20*PI`; vector forms AVX2 `vsqrtpd/vfmadd231pd`, AVX-512 `vgetexppd/vscalefpd`; NO x87 (`fsin/fcos/f2xm1`); `rsqrt` per spec §8.4 uses `rsqrtps` + 3 Newton steps (see gap G2) | COMPUTE (pure, no `$handle`, no gate); `gemm`, `fft_1d`, large `*_arr` kernels also have `*_async` twins (ASYNC); bound = caller stack, no lock | MXCSR asserted 0x1F80 at entry (snippet 1, FTZ/DAZ clear); the <=1 ulp tier uses only `+ - * / sqrt fma`, so SSE2, AVX2 and AVX-512 builds are bit-identical; NaN results canonicalised by snippet 5 before compare/hash; test: hex-float golden vectors (subnormals, +-0, NaN payloads) hashed with SHA-256 per `--mcpu` level; `rsqrt` is NOT bit-portable across vendors: deterministic mode uses `sqrtsd`+`divsd` |
| 2 | [`std-numerics-library.md`](../../std/math/std-numerics-library.md) (`$std::numerics`) | 2 (library); BigInt/Decimal need no seed support | none. Seed-side wide product only via `vetra_mul64_wide_seed` (snippet 7); carries in `Vetra-0` are compare-derived (`a + b < a`) | BigInt limbs = 64-bit little-endian: `mul`/`mulx` (BMI2), `adc/sbb`, dual-chain `adcx/adox` (ADX; snippet 3), `div r64` 128/64 for Knuth D (needs `RDX < divisor` else `#DE`), `shld/shrd`, `lzcnt` (LZCNT) else `bsr`; AVX512_IFMA `vpmadd52luq/vpmadd52huq` for radix-2^52 limbs above ~2048 bits; Complex = interleaved re/im with `vfmaddsub231pd`; Xoshiro256** = `rol` + `imul`; Pcg64 = 128-bit `mul`+`adc`; Philox4x32-10 = 32x32->64 `imul`; `RandomDevice` -> `getrandom` (318), `rdseed` only via its gate, `rdrand` never in seeded paths; `with_round` = `ldmxcsr` RC bits 14:13 and restore | COMPUTE; `ValArray` above 2^22 elements and bulk `fill_async` are ASYNC; no SYNC-GATE owned (spec §0.1) | ADX path, `mul/adc` path and software path must give identical limbs: differential test of snippet 3 (200 000 random vectors incl. all-ones limbs); Philox/PCG/Xoshiro known-answer vectors from the spec; MXCSR RC read back after `with_round` (must be 0x1F80 on exit); canonical NaN before hashing |
| 3 | [`std-advanced-math-library.md`](../../std/math/std-advanced-math-library.md) (`$std::advmath (umbrella, pkg std-advmath)`) | 2 (library umbrella: solver state machine, `CancelToken`, manifest) | none. First use needs only a one-byte cancel flag poll: plain `mov al,[flag]` (TSO acquire) | umbrella dispatch = direct `call rel32` into members 4-9; `CancelToken` = `$atomic[bool]`: poll with plain load, set with `xchg [m],r` (SeqCst store); special-function kernels Horner/Estrin with `vfmadd213sd/pd` (FMA3) and `.rodata` hex-float tables, `vpermpd`/`vpermps` for small in-register tables; continued fractions scalar `divsd`; `*_async` solver forms run on `$tc` workers | COMPUTE for kernels; every long solver has an `*_async` twin (ASYNC); the only gates it can touch are engine-owned (`lock cmpxchg16b` pipeline slot commit) | AdvMathError band E12020..E12039; coefficients stored as hex-float literals so they round-trip exactly; max-ULP bound asserted by `$test` per function; same bits for SSE2 and FMA3 builds only where the spec writes explicit `fma` (otherwise `mulsd`+`addsd`) |
| 4 | [`std-advmath-calculus-limits-library.md`](../../std/math/std-advmath-calculus-limits-library.md) (`$std::advmath::limits, diff, integrate`) | 2 (library) | none. Seed analogue for a first loop: `$while` with `imul` stride (no floats) | Richardson extrapolation and Gauss-Kronrod rules with `vfmadd231sd/pd`; nodes/weights in `.rodata` as hex-floats; user callbacks `call rax` on the caller stack bounded by `SolverTolerance.max_evals`; sums use the fixed 8-lane pairwise tree (snippet 4), never arrival order; step `h` selection `sqrtsd`; vector forms AVX2 `vaddpd/vmulpd` | COMPUTE (bounded by `max_evals`); expensive callbacks via `*_async` (ASYNC, cancellable); no SYNC-GATE | reduction order = logical lane `i mod 8` then ((L0+L1)+(L2+L3))+((L4+L5)+(L6+L7)) on SSE2, AVX2 and AVX-512 alike (differential test of snippet 4 vs a C reference, 20 000 random lengths); CalculusError band E12060..E12079; no FMA contraction unless written |
| 5 | [`std-advmath-combinatorics-prob-library.md`](../../std/math/std-advmath-combinatorics-prob-library.md) (`$std::advmath::combinatorics_prob`) | 2 (library) | none. First use: `imul` + `jo` overflow test for factorial/binomial (the seed `*` itself wraps silently) | `popcnt` (POPCNT), `tzcnt/lzcnt`, `blsr/blsi` (BMI1; Gosper next-combination), `pdep/pext` (BMI2; combination (un)ranking; correct on all BMI2 parts, slow on pre-Zen3 AMD), `mul`/`mulx` 128-bit with `jc` overflow, exact division by `div r64`; discrete distributions on Philox4x32-10/PCG (members of numerics); log-gamma via Horner `vfmadd213sd` | COMPUTE; sampling bulk `*_async` (ASYNC); no SYNC-GATE | RNGs counter-based or PCG with explicit seeds, `rdrand/rdseed` forbidden in seed code (non-deterministic); same sample stream for the same `(seed, counter)` on every ISA; CombinatoricsProbError band E12080..E12099; exact integer results compared bit-for-bit, float results by max-ULP |
| 6 | [`std-advmath-diffeq-library.md`](../../std/math/std-advmath-diffeq-library.md) (`$std::advmath::diff_eq`) | 2 (library) | none. Seed analogue: Euler loop would need floats, so none before Stage 2 | RK/Dormand-Prince stage updates `vfmadd231pd`; step control `vmaxpd/vminpd` PLUS an explicit NaN test (`MAXPD/MINPD` return the second operand when either input is NaN); error norm summed in fixed lane order (snippet 4); stiff solvers call dense LU (partial pivoting, member 11); SDE noise from Philox; BVP/DAE Newton iterations `divsd`; batched ODE: one system per vector lane (AVX2 4 x f64, AVX-512 8 x f64) with identical per-lane arithmetic | COMPUTE; long integrations `*_async` (ASYNC); no SYNC-GATE of its own | adaptive step choice depends only on error norms computed in a fixed order, so vector width does not change the step sequence; per-lane results equal the scalar result bit-for-bit (differential test, AVX-512 lanes vs scalar); DiffEqError band E12100..E12119 |
| 7 | [`std-advmath-geometry-fields-library.md`](../../std/math/std-advmath-geometry-fields-library.md) (`$std::advmath::geometry_measure, fields`) | 2 (library) | none | cross product `vshufpd/vpermpd` + `vfmsub231pd`; Shewchuk robust predicates built on error-free transforms: `two_product` = `vfmsub231sd` (FMA3) or Dekker split on baseline SSE2 (both exact), `two_sum` = 6 `addsd/subsd`; Qhull hull on exact predicates; field operators by fixed-order stencils with `vfmadd231pd` | COMPUTE (bounded by input size); large meshes `*_async` (ASYNC); no SYNC-GATE | orientation/in-circle predicates are exact (adaptive expansions) so hull/Voronoi topology is identical on every ISA; this REQUIRES strict binary64 (SSE2, no x87 extended precision, no contraction of `two_sum`); QhullError E12120..E12139, GeometryFieldError E12140..E12159; test: Shewchuk near-degenerate point sets, topology hash equal across `--mcpu` levels |
| 8 | [`std-advmath-roots-optimize-library.md`](../../std/math/std-advmath-roots-optimize-library.md) (`$std::advmath::roots, optimize`) | 2 (library) | none. Seed analogue: bisection needs floats, so none before Stage 2 | Newton-Raphson `divsd`; `rsqrt` Newton refinement only in non-deterministic `$fast_math` kernels; BFGS/L-BFGS rank-2 update via GEMV (`vfmadd231pd`); simplex `vminsd/vmaxsd` with explicit NaN fix-up; ODR (`OdrError`) uses member 11 QR; grid search parallel per block, combine in rank order | COMPUTE; `*_async` for long searches (ASYNC); no SYNC-GATE | iteration counts and stopping rules depend only on residual norms computed in fixed order; line-search constants fixed in the spec; RootsOptimizeError E12180..E12199, OdrError E12160..E12179; strict mode never uses `rsqrtps`/`rcpps` (estimate bits differ between Intel and AMD, gap G2) |
| 9 | [`std-advmath-series-approx-library.md`](../../std/math/std-advmath-series-approx-library.md) (`$std::advmath::series_expansions, sequences_series, approx, special`) | 2 (library) | none | Clenshaw/Chebyshev with `vfmadd231sd`; Horner (snippet 8); Pade as two Horner chains + `divsd`; Euler-Maclaurin and Kahan/pairwise summation (snippet 4 tree); special functions (gamma, erf, Bessel, hypergeometric) via polynomial/rational kernels with `.rodata` hex-float tables; `roundsd` for argument reduction; range reduction constants split hi/lo for exact products | COMPUTE; `*_async` for bulk evaluation (ASYNC); no SYNC-GATE | coefficient tables generated offline at 128-bit precision and stored as hex-floats; Pade/Chebyshev error bounds asserted by `$test`; SeriesApproxError E12200..E12219 (`SpecialFunctionError` is referenced by the spec); explicit `fma` only where written |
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

---

# 6. Verification and pure-Vetra gate

| Check | Tool | What it proves |
| :--- | :--- | :--- |
| Snippets assemble | `python3 .dmp/.oth/round3/x86/tools/check_x86.py` (GNU `as --64`) | every fence of this file is valid Intel-syntax x86-64 |
| Snippets execute | C harnesses (not shipped) calling snippets 1-9 against reference code: bignum 200 000 random vectors, reductions 20 000 lengths, CRC32C check value `0xE3069283` for "123456789", perfect-hash and dispatch cases, FNV-1a, 500 000 wide multiplies, Horner (explicit `fma` versus separate multiply-add differ in thousands of cases, as intended), VNNI dot | semantics, not only syntax; AMX and BF16 snippets were assembled but not run on the build host |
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
| G2 | rows 1, 8 (and rule "Estimates") | whether `RSQRTPS`/`RCPPS`/`VRSQRT14PS`/`VRCP14PS` results are bit-identical between Intel and AMD cores (believed NOT: only the error bound is architectural); `std-math-library.md` §8.4 uses `rsqrtps` + 3 Newton steps and also claims cross-ISA bit identity for its <= 1 ulp tier |
| G3 | section 1.1, rows 16, 32 | CPUID bit for AVX-VNNI (leaf 7 sub 1 EAX[4]) and AMX-FP16 (leaf 7 sub 1 EAX[21]); AVX-VNNI-INT8 and AVX10 are not assumed |
| G4 | row 32 | no x86-64 hardware FP8/FP4 is assumed (software conversion); AVX10.2 / AMX-FP8 conversions, if wanted later, must be checked against the current ISE reference |
| G5 | row 79 | the whitespace set stripped before `key32` hashing (snippet 7 strips 0x20, 0x09, 0x0A, 0x0D); not stated in `derivatives-id-map.md` |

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
