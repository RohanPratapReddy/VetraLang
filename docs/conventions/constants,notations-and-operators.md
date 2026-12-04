# END-TO-END CONSTANTS, NOTATIONS & OPERATORS SPECIFICATION

- **NOTE**: This specification defines the complete syntax, mathematical semantics, multi-scale comparisons, cumulative arithmetic, in-buffer bit shifts/rotations, multi-level assignments, and pointer/reference operators of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: For the unified, exhaustive catalog of **all** constants (`$const`, `$static`, `$enum`, `$comptime`/`$cmplreval`, `bool`/`$bool`, literals, numeric bounds, `$vmem`/ISA/compiler/diagnostic constants) and **all** language/stdlib containers, see `containers-and-constants.md`.

## Table of Contents
1. Mathematical constants & complex notations (1.1 pi/e, 1.2 complex, 1.3 constant parity table, 1.4 imaginary-unit lexing & complex operators)
2. Cumulative & advanced mathematical operators (2.1 table, 2.2 `+++`/`---`, 2.3 LCM/GCF, 2.4 division/remainder/exponent, 2.5 overflow policies, 2.6 prefix-scan semantics)
3. Multi-scale comparison operators (3.1 equality, 3.2 magnitude, 3.3 approximate equality / chaining / cross-language)
4. Bitwise & in-buffer shift/rotate operators (4.1 primitives, 4.2 matrix, 4.3 shift rules / bit library map / buffer operators)
5. Multi-level assignment & pointer/reference operators (5.1, 5.2, 5.3 evaluation rules & binding safety)
6. State machine transitions
7. Routine, channel & pipeline operators (with execution classes)
8. The `$@` decorator operator
9. Comments, docstrings, optional semicolon, EOL rules (9.1-9.3)
10. Standard I/O, `printf`/`scanf`, `print`/`input` (10.1-10.3, 10.4 execution class, errors, migration)
11. Tensor, matrix & Einstein operators (11.1 shapes, diagnostics, overload map)
12. First-class algebraic containers & polynomial conventions
13. `!==`, ranges, `<=>`, compound-assignment matrix, 13.5 the `[...]` operator (indexing, slicing, generic arguments, array literals)
14. Operator precedence, cross-language inventory, edge cases (14.1-14.4)
15. Closed lexical and statement grammar (15.1 compound assignment and `++`/`--`, 15.2 reserved `true`/`false`, 15.3 the closed literal suffix table, 15.4 field separators, 15.5 closed forms of the formerly lenient constructs)

---

# 1. MATHEMATICAL CONSTANTS & COMPLEX NOTATIONS

Vetra provides built-in arbitrary-precision mathematical constants and native complex number representations.

## 1.1 Universal Mathematical Constants (pi, e)
- `pi`: Represents Archimedes' constant $\pi$ with precision automatically scaling to match the destination scalar width (`float32` up to `float16k`):
  $$\pi = 3.14159265358979323846...$$
- `e`: Represents Euler's number $e$ with precision automatically scaling up to `float16k`:
  $$e = 2.71828182845904523536...$$

```vetra
float64 circle_area = pi * (radius ** 2);
float64 decay_factor = e ** (-lambda * time);
```

## 1.2 Complex Number Notations (i or j)
- `i` or `j`: Identifies the imaginary unit ($\sqrt{-1}$) for complex arithmetic. Both symbols are interchangeably supported:
- Forms complex scalar types (`cmplx-int8` through `cmplx-float128`):

```vetra
# Complex number declarations using i and j
cmplx-float64 impedance = 50.0 + 10.5j;
cmplx-float32 wave_function = 1.0 - 0.707i;

# Arithmetic preserves Cartesian coordinates
cmplx-float64 combined = impedance * wave_function;
```

## 1.3 Constant Parity Table (C / C++ / Java / Python / Rust -> Vetra)

The canonical constant list lives in [`containers-and-constants.md`](containers-and-constants.md) Section 3.1 and in `$std::math` ([`std-math-library.md`](../std/math/std-math-library.md)). This table maps every named mathematical constant of the upstream languages to its Vetra spelling so migrated code has exactly one target. Values are exact to the width of the destination type; a literal such as `pi` is not a `float64` that is later widened, it is re-evaluated at the destination width (`float16` .. `float16k`).

| Quantity | C23 `<math.h>` | C++23 `<numbers>` | Java | Python `math` | Rust `consts` | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| pi | `M_PI` | `pi_v<T>` | `Math.PI` | `pi` | `PI` | `pi` / `$std::math::PI` |
| 2 pi | `2*M_PI` | `2*pi_v<T>` | `2*Math.PI` | `tau` | `TAU` | `tau` / `$std::math::TAU` |
| pi / 2, pi / 4 | `M_PI_2`, `M_PI_4` | - | - | - | `FRAC_PI_2`, `FRAC_PI_4` | `$std::math::PI_2`, `$std::math::PI_4` |
| 1 / pi, 2 / pi | `M_1_PI`, `M_2_PI` | `inv_pi_v<T>` | - | - | `FRAC_1_PI`, `FRAC_2_PI` | `1.0 / pi`, `2.0 / pi` (folded at compile time) |
| e | `M_E` | `e_v<T>` | `Math.E` | `e` | `E` | `e` / `$std::math::E` |
| ln 2, ln 10 | `M_LN2`, `M_LN10` | `ln2_v<T>`, `ln10_v<T>` | - | - | `LN_2`, `LN_10` | `$std::math::LN_2`, `$std::math::LN_10` |
| log2 e, log10 e | `M_LOG2E`, `M_LOG10E` | `log2e_v<T>`, `log10e_v<T>` | - | - | `LOG2_E`, `LOG10_E` | `1.0 / $std::math::LN_2`, `1.0 / $std::math::LN_10` (folded) |
| sqrt 2, 1 / sqrt 2 | `M_SQRT2`, `M_SQRT1_2` | `sqrt2_v<T>` | - | - | `SQRT_2`, `FRAC_1_SQRT_2` | `$std::math::SQRT_2`, `1.0 / $std::math::SQRT_2` |
| golden ratio | - | `phi_v<T>` | - | - | (unstable `PHI`) | `phi` |
| Euler-Mascheroni gamma | - | `egamma_v<T>` | - | - | `EGAMMA` (unstable) | `$std::advmath::EULER_GAMMA` (see [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md)) |
| +Inf, -Inf | `INFINITY` | `numeric_limits<T>::infinity()` | `Double.POSITIVE_INFINITY` | `inf` | `f64::INFINITY` | `inf`, `-inf` |
| quiet NaN | `NAN` | `quiet_NaN()` | `Double.NaN` | `nan` | `f64::NAN` | `nan` |
| machine epsilon | `DBL_EPSILON` | `epsilon()` | `Math.ulp(1.0)` | `sys.float_info.epsilon` | `f64::EPSILON` | `$std::math::EPSILON` (`f64`), `$std::math::EPSILON_F32` |
| smallest normal | `DBL_MIN` | `min()` | `Double.MIN_NORMAL` | `sys.float_info.min` | `f64::MIN_POSITIVE` | `$std::math::MIN_POSITIVE` |
| largest finite | `DBL_MAX` | `max()` | `Double.MAX_VALUE` | `sys.float_info.max` | `f64::MAX` | `$std::math::MAX` |
| imaginary unit | `I` (`<complex.h>`) | `1i` (`complex_literals`) | - | `1j` | `Complex::i()` (`num-complex`) | `i` / `j` (see 1.4) |

Rules:
1. **Width-scaled evaluation**: `pi`, `tau`, `e`, `phi` are *constant expressions with an open width*. In `float32 a <- pi;` the compiler evaluates pi to 24 mantissa bits with round-to-nearest-even; in `float256 b <- pi;` it uses the 256-bit constant table. An untyped context (`$var: x <- pi;`) takes the default `float64`.
2. **Derived constants are folded**: `1.0 / pi`, `pi / 2.0`, `-lambda * time` inside a `$const` or `$comptime` context are exact at the destination width (a single rounding of the correctly evaluated expression, not a chain of rounded operations). Outside `$comptime` the expression follows normal runtime evaluation order.
3. **Integer-valued constants never narrow silently**: `$const: int32 N <- 70000;` assigned to `int16` is rejected with `E1000`-range (see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Section "Type Conversion & Promotion Rules").
4. **`inf`/`nan` are literals, not identifiers that can be shadowed in `$comptime`**: a user binding named `inf` or `nan` in a nested scope shadows the literal exactly like any other identifier and triggers the shadowing warning `WARN_MOD_403`; `$std::math::INFINITY` / `$std::math::NAN` stay available as qualified names.

```vetra
$import: $std::math::{EPSILON, SQRT_2, LN_2};

$fn:"half_life_decay"(float64 n0, float64 t, float64 half_life) -> float64 {
    '''Exponential decay N(t) = N0 * e^(-ln2 * t / T). Pure, non-blocking arithmetic.'''
    $ret n0 * e ** (-LN_2 * t / half_life);
}

$fn:"ulp_budget"(float64 a, float64 b) -> bool {
    # one-ulp scaled comparison with the machine epsilon constant
    $ret (a - b) <= EPSILON * (a >= b ? a : b);
}

$test: "constants_width_scaling" {
    $var: float32 p32 <- pi;
    $var: float64 p64 <- pi;
    $std::testing::assert_true((p32 as float64) !== p64);            # different widths, different bits
    $std::testing::assert_true(half_life_decay(8.0, 3.0, 3.0) == 4.0); # '==' is tolerance based (see 3.3)
    $std::testing::assert_true(SQRT_2 * SQRT_2 == 2.0);
}
```

## 1.4 Imaginary-Unit Lexing Rules & Complex Operator Semantics

### a. Lexing: suffix form versus bare identifier
| Source | Lexes as | Rule |
| :--- | :--- | :--- |
| `10.5j`, `0.707i`, `3i`, `1e-3j` | imaginary literal | A numeric literal immediately followed by `i` or `j` (no whitespace, not followed by an identifier character) is **always** an imaginary literal; `i` and `j` are interchangeable. |
| `0x10i` | lexical error `E0001`-range | Hex/binary/octal integer literals do not accept the imaginary suffix; write `16 * 1i` or `16.0i`. |
| `50.0 + 10.5j` | `cmplx-float64` expression | Real plus imaginary literal builds a Cartesian value at the widest operand type. |
| `c'4.0+3.0j'` | quoted complex literal | Parsed at compile time; both components must fit the target component type. |
| bare `i` / `j` | the imaginary unit **only if no binding named `i`/`j` is visible** | Any visible local, parameter, loop variable or import named `i`/`j` wins; the shadow emits `WARN_MOD_403`. In generic loops always name counters explicitly (`idx`, `k`) or use the suffix form `1i`. |

> **PENDING CONVENTION (R2-A4-01)**: the interaction of the global imaginary-unit identifiers `i` / `j` with ordinary variables named `i` / `j` (extremely common loop counters, used by examples in this very file) is not specified in `containers-and-constants.md`. Proposed form above: suffix literal is unconditional; bare `i`/`j` resolve lexically with ordinary shadowing. See `gaps/A4.md`.

### b. Operator and accessor semantics
| Operation | Vetra | Definition | C `<complex.h>` | C++ `std::complex` | Python `cmath` | Rust `num-complex` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Real / imaginary part | `z.re`, `z.im` | components | `creal`, `cimag` | `real()`, `imag()` | `z.real`, `z.imag` | `z.re`, `z.im` |
| Magnitude | `z.mag()` | `hypot(re, im)` without intermediate overflow | `cabs` | `abs` | `abs(z)` | `norm()` |
| Squared magnitude | `z.mag2()` | `re*re + im*im` (no sqrt) | - | `norm` | - | `norm_sqr()` |
| Argument (phase) | `z.arg()` | `atan2(im, re)` in `(-pi, pi]` | `carg` | `arg` | `phase` | `arg()` |
| Conjugate | `z.conj()` | `(re, -im)` | `conj` | `conj` | `z.conjugate()` | `conj()` |
| Product | `z1 * z2` | `(a c - b d) + (a d + b c) i` | `*` | `*` | `*` | `*` |
| Quotient | `z1 / z2` | Smith's algorithm (scaled, avoids overflow/underflow) | `/` (Annex G) | `/` | `/` | `/` |
| Power | `z ** w` | `exp(w * log z)`; integer exponent by repeated squaring | `cpow` | `pow` | `z ** w` | `powc`, `powi` |
| Equality | `z1 == z2` / `===` | component-wise `==` (tolerance) / bitwise | `==` exact | `==` exact | `==` exact | `==` exact |

Rules and edge cases:
1. **Component type = widest operand**: `cmplx-float32 * float64` yields `cmplx-float64`. Mixed integer-component and float-component arithmetic is a type error unless one side is cast explicitly (`E1000`-range), identical to scalar mixing.
2. **Division by zero**: for floating components the result follows IEEE 754 per component (`(1+0i)/(0+0i) = (inf, nan)`); for `cmplx-int*` division by `0+0i` traps like integer division.
3. **Branch cuts**: `log`, `sqrt`, `pow` with complex arguments use the principal branch with the cut along the negative real axis; `-0.0` imaginary parts select the lower side of the cut (C99 Annex G behaviour, preserved).
4. **Comparison operators**: `<`, `>`, `<=`, `>=` and `<=>` are **not defined** on `cmplx-*` (complex numbers are unordered); they are compile-time `E1000`-range type errors. Use `.mag()` or `.arg()` explicitly. `==`/`===`/`!=`/`!==` are defined.
5. **Execution class**: all complex arithmetic is pure register/SIMD computation; none of these operators is a gate, they never block, and they do not touch `$vmem` unless the operand lives in a container.

```vetra
$fn:"rc_lowpass_gain"(float64 r_ohm, float64 c_farad, float64 freq_hz) -> cmplx-float64 {
    '''H(jw) = 1 / (1 + j w R C): transfer function of a first-order RC low-pass.'''
    $var: float64 w <- tau * freq_hz;
    $var: cmplx-float64 denom <- 1.0 + (w * r_ohm * c_farad) * 1j;
    $ret (1.0 + 0.0j) / denom;
}

$test: "rc_lowpass_corner" {
    # at the corner frequency |H| = 1/sqrt(2) and phase = -45 degrees
    $var: float64 fc <- 1.0 / (tau * 1000.0 * 1.0e-6);
    $var: cmplx-float64 h <- rc_lowpass_gain(1000.0, 1.0e-6, fc);
    $std::testing::assert_true(h.mag() == 1.0 / $std::math::SQRT_2);
    $std::testing::assert_true(h.arg() == -$std::math::PI_4);
}
```

---

# 2. CUMULATIVE & ADVANCED MATHEMATICAL OPERATORS

Vetra extends traditional arithmetic with hardware-accelerated cumulative transforms, integer division, and number-theoretic primitives.

## 2.1 Arithmetic Operators Reference Table

| Operator | Mnemonic | Operation | Description |
| :--- | :--- | :--- | :--- |
| `+` | Addition | $a + b$ | Scalar addition across integers, floats, and vectors |
| `++` | Accumulate / Increment | $a \mathrel{++}$ or $a \mathrel{++} b$ | In-place increment or accumulator register addition |
| `+++` | Cumulative Sum | $+++\,arr$ | Prefix scan producing cumulative sum array ($S_k = \sum_{i=0}^k a_i$) |
| `-` | Subtraction | $a - b$ | Scalar subtraction |
| `--` | Decrement | $a \mathrel{--}$ or $a \mathrel{--} b$ | In-place decrement or accumulator register subtraction |
| `---` | Cumulative Difference | $---\,arr$ | Running prefix difference array |
| `*` | Multiplication | $a \times b$ | Scalar / matrix product |
| `**` | Exponentiation | $a^b$ | Power function ($a$ raised to exponent $b$) |
| `/` | Division | $a / b$ | Standard floating-point division |
| `//` | Floor Division | $\lfloor a / b \rfloor$ | Integer floor division |
| `*/` | Least Common Multiple (LCM) | $\text{lcm}(a, b)$ | Calculates the least common multiple of two integers |
| `/*` | Greatest Common Factor (GCF) | $\text{gcf}(a, b)$ | Calculates the greatest common factor / GCD of two integers |
| `%` | Modulus / Remainder | $a \pmod b$ | Remainder of division |

## 2.2 Cumulative Sum (+++) and Difference (---)
- `+++`: Computes an unrolled prefix sum in parallel using hardware SIMD vector lanes (AVX-512 / ARM SVE2):

```vetra
Arr[int32:4] values = [10, 20, 30, 40];

# Prefix sum produces: [10, 30, 60, 100]
Arr[int32:4] cum_sum = +++ values;

# Prefix difference produces: [10, -10, -40, -80]
Arr[int32:4] cum_diff = --- values;
```

## 2.3 LCM (*/) and GCF (/*) Operators
- Native binary operators for hardware synchronization clock alignment and frequency division:

```vetra
int64 clock_a = 24;
int64 clock_b = 36;

int64 sync_period = clock_a */ clock_b; # LCM yields 72
int64 common_base = clock_a /* clock_b; # GCF yields 12
```

## 2.4 Division, Remainder & Exponent Semantics

| Expression | Integer operands | Floating operands | Notes |
| :--- | :--- | :--- | :--- |
| `a / b` | Exact only when `b` divides `a`; otherwise the result is the floating quotient (integers are converted to `float64` for `/`, never truncated) | IEEE 754 division | `/` is *never* C-style truncating integer division. Use `//` for integers. |
| `a // b` | $\lfloor a / b \rfloor$ (toward $-\infty$): `-7 // 2 == -4`, `7 // -2 == -4` | $\lfloor a / b \rfloor$ returned as the same float type (`-7.5 // 2.0 == -4.0`); `x // 0.0` yields `+-inf`/`nan` per IEEE | Python `//`; C/C++/Java/Rust integer `/` truncates toward 0 instead. |
| `a % b` | Remainder with the sign of the divisor so that `a == (a // b) * b + a % b` | `fmod`-style for operands of equal sign; the floored identity above is preserved | Python `%`; C/C++/Java/Rust `%` take the sign of the dividend (use `fmod`, `rem_trunc`). |
| `a ** b` | Integer exponent `b >= 0` by square-and-multiply, overflow per profile; `b < 0` is a floating result (`2 ** -2 == 0.25`) | `pow` semantics (IEEE 754-2019 `pow`: `pow(x, +-0) = 1` even for NaN `x`) | `**` is right associative: `2 ** 3 ** 2 == 2 ** 9 == 512`. |
| `-a ** b` | parses as `(-a) ** b` | same | unary operators sit one precedence level **above** `**` (table in Section 14.1): `-2 ** 2 == 4`, unlike Python and mathematical notation where it is `-4`. Write `-(2 ** 2)` explicitly. A unary operator on the *right* operand (`2 ** -2`) is always valid. See R2-A4-05. |
| Division by integer zero | traps (`$panic`, hardware `#DE` on x86-64, explicit check on ARM64 `sdiv` which returns 0) | `+-inf` / `nan` | `$overflow_checks` does not disable the divide-by-zero trap. |
| `INT_MIN // -1`, `INT_MIN % -1` | traps under `$overflow_checks: true`; wraps (`INT_MIN`, `0`) in `$release` | n/a | Use `checked_div` / `wrapping_div` for explicit behaviour. |

> **PENDING CONVENTION (R2-A4-02)**: `operations.md` lists `%` only as "modulus / remainder" and pins the sign rule only for `//`. The floored `%` stated above (sign follows the divisor, consistent with `//`, Python and `$std::math::mod_floor`) is the proposed normative rule; truncated remainder is `rem_trunc` / `fmod`, Euclidean is `rem_euclid`. See `gaps/A4.md`.

Related library forms (all in [`std-math-library.md`](../std/math/std-math-library.md); these are *functions*, not operators): `div_euclid`, `rem_euclid`, `mod_floor`, `fmod`, `divmod`, `isqrt`, `gcd`, `lcm`, `pow_checked`. The operators `*/` and `/*` are the infix forms of `lcm` / `gcf`; both are defined for integers (result sign is non-negative, `0 /* 0 == 0`, `lcm(0, x) == 0`) and, via the polynomial container, for `$poly`.

## 2.5 Overflow, Widening & Explicit-Policy Arithmetic

Plain `+ - * ** ++ -- <&s` follow the active profile: **trap** with `$panic` when `$overflow_checks: true` (the `dev` default), **wrap** two's complement when `false` (`release`). Code that must not depend on the profile uses one of the explicit families below.

| Policy | Spelling | Result | C23 `<stdckdint.h>` / builtins | C++ | Java | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Trap / wrap per profile | `a + b` | `T` | `+` (UB on signed overflow) | `+` (UB) | `+` (wraps) | unbounded int | `+` (panic in debug) |
| Checked | `checked_add(a, b)?` | `Result[T, MathError]` (`MathError::RangeOverflow`) | `ckd_add` | `std::add_sat`-family absent; `__builtin_add_overflow` | `Math.addExact` | n/a | `checked_add` |
| Wrapping | `wrapping_add(a, b)` | `T` | unsigned `+` | unsigned `+` | `+` | `& mask` | `wrapping_add` |
| Saturating | `saturating_add(a, b)` | `T` clamped to `[T::MIN, T::MAX]` | - | `std::add_sat` (C++26) | - | `min/max` | `saturating_add` |
| Overflowing | `overflowing_add(a, b)` | `(T, bool)` | `ckd_add` | `__builtin_add_overflow` | - | - | `overflowing_add` |
| Widening | `widening_mul(a, b)` | `(T_hi, T_lo)` / next wider type | `__int128` multiply | `__int128` | `Math.multiplyHigh` | unbounded | `widening_mul` / `u128` |

Applicable to `sub`, `mul`, `div`, `pow`, `neg`, `shl` as listed in the library. Arithmetic on `int128`..`int8k`/`uint128`..`uint16k` lowers to multi-limb sequences (carry-propagating `adc`/`adcs` chains, or SVE2/AVX-512 wide vectors); these sequences are **constant-time** for a fixed width when the operand type is tagged `$const_time`, regardless of operand values.

Edge cases:
1. `int4`/`uint4` scalars widen to an 8-bit register for ALU operations and re-narrow on store; overflow checks use the 4-bit range, not the 8-bit register range.
2. Float operations never trap on overflow by default (IEEE quiet results). Enabling the trap (`intr(0x05)` for `inf`/`nan`) is a per-routine `$fenv` decision documented in [`directives-and-build-profiles.md`](directives-and-build-profiles.md) Section 11.
3. `++` / `--` on `uint` wrap or trap exactly like `+ 1` / `- 1`; there is no separate increment overflow rule.
4. Mixed signed/unsigned operands (`int32 + uint32`) are a compile-time `E1000`-range error; convert explicitly with `as` (see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md)) or `$std::memops::num_cast::{checked_cast, saturating_cast, wrapping_cast}`.

```vetra
$import: $std::math::{checked_add, checked_mul, saturating_sub, wrapping_add, MathError};

$fn:"packet_offset"(uint32 base, uint32 index, uint32 stride) -> Result[uint32, MathError] {
    '''Profile-independent offset computation; never wraps silently.'''
    $var: uint32 scaled <- checked_mul(index, stride)?;
    $ret checked_add(base, scaled);
}

$fn:"ring_advance"(uint32 head, uint32 n) -> uint32 {
    $ret wrapping_add(head, n);          # intentional modular index arithmetic
}

$fn:"credit_after_debit"(uint32 credit, uint32 debit) -> uint32 {
    $ret saturating_sub(credit, debit);  # never underflows below 0
}

$test: "overflow_policies" {
    $std::testing::assert_eq(packet_offset(0xFFFF_FFF0, 2, 16), Err(MathError::RangeOverflow));
    $std::testing::assert_eq(ring_advance(0xFFFF_FFFF, 2), 1);
    $std::testing::assert_eq(credit_after_debit(3, 10), 0);
}
```

## 2.6 Prefix-Scan Operators (`+++`, `---`): Exact Semantics

| Property | Rule |
| :--- | :--- |
| Form | prefix unary: `+++ xs`, `--- xs`; result is a new container of the same shape and element type |
| Definition | `+++`: inclusive scan $S_k = \sum_{i \le k} a_i$. `---`: running difference $D_0 = a_0$, $D_k = D_{k-1} - a_k$ (so `--- [10, 20, 30, 40] == [10, -10, -40, -80]`) |
| Associativity | `+++` is associative for integers (exact, any evaluation order). For floating point the result is **deterministic**: a fixed block-tree reduction (block size = SIMD width, then a sequential carry pass) so the same input yields identical bits on every run and every ISA with the same width class; use `fsum`-based scans from `$std::math` when exactness matters |
| Complexity | $O(n)$ work, $O(\log n)$ span on SIMD lanes (AVX-512 `vpaddq` shuffle tree / SVE2 `addv` + `cmpeq` carries); GPU scans (`$tier1_vram`) use a decoupled look-back scan |
| Empty / singleton | `+++ []` is `[]`; a one-element input is returned unchanged |
| Overflow | per Section 5 (trap/wrap by profile for the plain operator) |
| Memory | the result container is allocated in the tier of the input (`$tier0_cache` for small `Arr`, else `$tier2_dram`); `+++` never mutates its operand. Exclusive scans and in-place scans use `$std::algorithms::numeric::{inclusive_scan, exclusive_scan}` with an `init` value and an output iterator that may alias the input |
| Execution class | pure computation, non-blocking. Scanning a container resident in `$tier1_vram` / `$tier5_storage` is `ASYNC` (returns `$handle[Arr[T:N]]`; completion via `$intr_cycle`); scanning `$tier0_cache`/`$tier2_dram` data is synchronous compute inside the calling routine |

| Upstream | Equivalent |
| :--- | :--- |
| C++ `std::inclusive_scan` / `partial_sum` | `+++ xs` |
| C++ `std::exclusive_scan` | `$std::algorithms::numeric::exclusive_scan` |
| NumPy `np.cumsum` / `np.cumprod` | `+++ xs` / `NDArray::cumprod` ([`std-matrix-tensor-library.md`](../std/math/std-matrix-tensor-library.md)) |
| Python `itertools.accumulate` | `+++ xs` (sum) / `$std::itertools::accumulate` (custom op) |
| Rust `Iterator::scan` | the `scan` adaptor of [`std-algorithms-library.md`](../std/core/std-algorithms-library.md) (stateful closure); `+++` for plain sums |
| Java `Arrays.parallelPrefix` | `+++ xs` (parallel by construction) |

```vetra
$fn:"running_balance"(Arr[int64:8] deltas) -> Arr[int64:8] {
    $ret +++ deltas;                      # [d0, d0+d1, d0+d1+d2, ...]
}

$test: "prefix_scan_semantics" {
    $std::testing::assert_eq(+++ [10, 20, 30, 40], [10, 30, 60, 100]);
    $std::testing::assert_eq(--- [10, 20, 30, 40], [10, -10, -40, -80]);
    $std::testing::assert_eq(+++ ([] as Arr[int32:0]), ([] as Arr[int32:0]));
}
```

---

# 3. MULTI-SCALE CONDITIONAL COMPARISON OPERATORS

Vetra provides multi-scale conditional operators designed to distinguish between approximate similarity, bitwise exactness, and magnitude-scaled relationships.

## 3.1 Equality & Similarity Operators (==, ===)
- `==`: **Similar / Approximate Equality**. Compares values within an epsilon tolerance for floating-point and continuous state variables:
  $$|a - b| \le \epsilon$$
- `===`: **Exact / Bitwise Identity**. Requires strict bitwise equality across all bits:

```vetra
float64 x = 0.1 + 0.2;
float64 y = 0.3;

bool approx_match = (x == y);        # TRUE (evaluates within epsilon tolerance)
bool exact_match  = (x === y);       # FALSE (detects floating-point rounding delta)
```

## 3.2 Multi-Scale Magnitude Comparison (>, >>, >>>, <, <<, <<<)

| Operator | Semantic Name | Threshold / Condition | Use Case |
| :--- | :--- | :--- | :--- |
| `>` | Greater Than | $a > b$ | Standard scalar comparison |
| `>>` | Way Greater Than | $a > (b \times 10)$ | Significant magnitude disparity (order-of-magnitude check) |
| `>>>` | Exponentially Way Greater | $a > (b \times 1000)$ or $a \gg e^b$ | Lyapunov chaotic trajectory divergence cutoff |
| `<` | Lesser Than | $a < b$ | Standard scalar comparison |
| `<<` | Way Lesser Than | $a < (b / 10)$ | Significant sub-magnitude check |
| `<<<` | Exponentially Way Lesser | $a < (b / 1000)$ | Asymptotic convergence threshold |
| `>=` | Greater or Similar | $a > b \lor a == b$ | Approximate upper bound |
| `>==` | Greater or Equal | $a > b \lor a === b$ | Strict upper bound |
| `<=` | Lesser or Similar | $a < b \lor a == b$ | Approximate lower bound |
| `<==` | Lesser or Equal | $a < b \lor a === b$ | Strict lower bound |

```vetra
# Triggering Lyapunov emergency resynchronization when drift is exponentially way greater
if (instance_drift >>> baseline_threshold){
    trigger chaotic_orbit_resync;
}
```

## 3.3 Approximate Equality Semantics, Mixed-Type Comparison & Chaining

### a. What `==` means for each operand class
| Operand class | `a == b` | `a === b` | `a != b` | `a !== b` |
| :--- | :--- | :--- | :--- | :--- |
| Integers, `bool`, `char*`, enums | exact value equality (tolerance is meaningless) | exact value **and** type identity | `!(a == b)` | `!(a === b)` |
| `float16`..`float16k` | `is_close(a, b, rel_tol, abs_tol)` (3.3.b) | all bits equal | `!(a == b)` | `!(a === b)` |
| `cmplx-float*` | both components `==` | both components `===` | negation | negation |
| `str`, `$list`, `$tuple`, `$dict`, `$set`, `Arr` | element-wise `==` (floats inside use the tolerance rule) | element-wise `===` | negation | negation |
| `$vec`, `$mat`, `$tensor` | same shape and element-wise `==`; different shape yields `false` | same shape and element-wise `===` | negation | negation |
| `Option[T]` | `None == None`; `Some(x) == Some(y)` iff `x == y` | structural | negation | negation |
| references / pointers (`&T`, `*T`) | value equality of the referents (auto-deref) | **address** identity | negation | negation |
| `$struct` / `$cls` | field-wise `==` if `$trait: Eq` is derived or implemented, else `E1000`-range | bitwise representation incl. padding-normalised bytes | negation | negation |

`$operator: "=="` and `$operator: "==="` overloads follow [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 10; user overloads must keep `==` reflexive for non-NaN values and symmetric.

### b. The tolerance rule
For two finite floats the rule is, with defaults mapped to `$std::math::is_close` ([`std-math-library.md`](../std/math/std-math-library.md)):

$$|a - b| \le \max\big(\mathrm{rel\_tol} \cdot \max(|a|, |b|),\ \mathrm{abs\_tol}\big),\qquad \mathrm{rel\_tol}=10^{-9},\ \mathrm{abs\_tol}=0$$

| Case | Result |
| :--- | :--- |
| `0.1 + 0.2 == 0.3` | `true` (relative difference about $1.9 \times 10^{-16}$) |
| `0.0 == 1.0e-12` | `false` (default `abs_tol` is `0`, as in Python `math.isclose`; compare against zero with `is_close(x, 0.0, 1e-9, 1e-12)` or `abs(x) < tol`) |
| `inf == inf` | `true`; `inf == -inf` is `false`; `inf == big_finite` is `false` |
| `nan == anything` (including `nan == nan`) | `false`; `nan != nan` is `true` |
| `-0.0 == +0.0` | `true` (difference is `0`); `-0.0 === +0.0` is `false` |
| `float32 == float32` | uses `rel_tol = 1e-5` (square-root of `$std::math::EPSILON_F32` rounded to a decimal); `float16`: `1e-2`; `float128` and wider: `1e-24` |
| mixed widths (`float32 == float64`) | compile-time `E1000`-range type error (no implicit widening); cast explicitly |
| Transitivity | **not guaranteed** (`a == b` and `b == c` do not imply `a == c`); never use `==` on floats as a hash/dedup key or sort comparator: use `===` or `<=>` (total order via `Ordering`/`total_cmp`) |

> **PENDING CONVENTION (R2-A4-03)**: the epsilon behind `==` is only described as "within an epsilon tolerance" in this file and in `containers-and-constants.md`. The default `rel_tol`/`abs_tol` pair above (mapped to `is_close`) and a lexically scoped override `$approx: (rel <- 1e-12; abs <- 1e-15) { ... }` (analogous to `$fenv`) are proposed; the scoped override form is not yet a convention. See `gaps/A4.md`.

### c. Chained and mixed comparisons
- **Relational chains** `a < b < c` are *not* a mathematical chain as in Python: the grammar treats the relational level as left associative, so `a < b < c` parses as `(a < b) < c`, which compares a `bool` with `c` and is rejected with `E1000`-range unless `c` is `bool`. Write `a < b && b < c`, or use the range test `(a..=c).contains(b)` ([`std-algo`](../std/core/std-algorithms-library.md)).
- **`<=>`** is non-associative: `a <=> b <=> c` is a syntax error (`E0001`-range). `<=>` result feeds `$match`: `$match (x <=> y) { Less -> ..., Equal -> ..., Greater -> ... }`.
- **Multi-scale operators** (`>>`, `>>>`, `<<`, `<<<`) are binary-only, non-associative, defined for ordered real scalars; they are **not** shifts. `a >> b` is "`a` exceeds `b` by more than an order of magnitude" (`a > b * 10`), `a >>> b` by more than three (`a > b * 1000`). For negative `b` the thresholds scale the **magnitude** `|b|` and compare against `a`, so `-5 >> -50` is `true`. Zero rule: `a >> 0` is `a > 0`, `a << 0` is `a < 0`. Both sides `NaN` gives `false`.
- **Containers**: `<`, `<=`, `>`, `>=` on `str`, `$tuple`, `$list` use lexicographic order (like Python and Rust, unlike C pointer comparison); `$set` uses subset order (`<=` subset, `<` proper subset) and is a partial order (`a <=> b` is `Option[Ordering]`).

```vetra
$fn:"classify_drift"(float64 drift, float64 baseline) -> str {
    '''Order-of-magnitude classification using the multi-scale operators.'''
    $if (drift >>> baseline) { $ret "diverged"; }
    $if (drift >> baseline)  { $ret "elevated"; }
    $if (drift << baseline)  { $ret "quiet"; }
    $ret "nominal";
}

$test: "equality_levels" {
    $std::testing::assert_true(0.1 + 0.2 == 0.3);
    $std::testing::assert_true(0.1 + 0.2 !== 0.3);          # bits differ
    $std::testing::assert_true(nan != nan);
    $std::testing::assert_true(!(nan === nan) == false);    # same canonical quiet NaN: bit-identical
    $std::testing::assert_eq(classify_drift(5000.0, 1.0), "diverged");
    $std::testing::assert_eq(classify_drift(50.0, 1.0), "elevated");
    $std::testing::assert_eq(classify_drift(0.01, 1.0), "quiet");
}
```

### d. Cross-language comparison semantics
| Behaviour | Vetra | C / C++ | Java | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Float `==` | tolerance (`is_close`) | exact | exact | exact | exact (`PartialEq`) |
| Bitwise identity | `===` / `!==` | `memcmp` / `std::bit_cast` | `Double.doubleToLongBits` | `struct.pack` compare | `f64::to_bits` / `total_cmp` |
| Object identity | `===` on references = address | pointer `==` | reference `==` | `is` | `std::ptr::eq` |
| Three-way compare | `<=>` -> `Ordering` / `Option[Ordering]` | `<=>` (C++20) -> `strong_/weak_/partial_ordering` | `Double.compare` / `compareTo` | `(a > b) - (a < b)` | `Ord::cmp` / `partial_cmp` |
| Chained `a < b < c` | rejected (`E1000`-range) | silently `(a<b)<c` | compile error | mathematical chain | compile error |
| NaN ordering | unordered: `Option::None` from `<=>` | unordered | `Double.compare` total order | unordered | `partial_cmp` None; `total_cmp` total |

---

# 4. BITWISE & IN-BUFFER SHIFT / ROTATE OPERATORS

Vetra provides distinct operators differentiating scalar bit manipulation from value-level buffer transformations.

## 4.1 Bitwise and Logical Primitives
- `|` (Bitwise OR) vs. `||` (Logical Short-Circuit OR).
- `&` (Bitwise AND) vs. `&&` (Logical Short-Circuit AND).
- `^` (Bitwise XOR) vs. `^^` (Logical Exclusive OR).
- `~` (Bitwise NOT / One's Complement) vs. `!` (Logical NOT).

## 4.2 Scalar vs. Buffer Shift & Rotate Matrix

| Operation Type | Scalar Bitwise Shift | In-Buffer Element Shift | Scalar Bitwise Rotate | In-Buffer Element Rotate |
| :--- | :--- | :--- | :--- | :--- |
| **Left Direction** | `<&s` (bit-shift left) | `<<&s` (shift elements left in buffer) | `<&r` (bit-rotate left) | `<<&r` (rotate elements left in buffer) |
| **Right Direction** | `>&s` (bit-shift right) | `>>&s` (shift elements right in buffer) | `>&r` (bit-rotate right) | `>>&r` (rotate elements right in buffer) |

```vetra fragment
# Scalar bit shifts
uint32 mask = 0x01 <&s 4;            # bit shift yields 0x10
uint32 rotated = 0x80000001 <&r 1;   # bit rotate yields 0x00000003

# In-Buffer element shifts across array in $vmem
BUF[FIFO:int32:8] queue_buf = [1, 2, 3, 4, 5, 6, 7, 8];

# Shift elements left by 2 positions (inserts zero fill)
queue_buf <<&s 2;                    # [3, 4, 5, 6, 7, 8, 0, 0]

# Rotate elements right by 2 positions (circular wrap)
queue_buf >>&r 2;                    # wraps elements circularly
```

## 4.3 Shift & Rotate Semantics, Bit-Manipulation Library Map, In-Buffer Operators

### a. Scalar shift and rotate rules (`<&s`, `>&s`, `<&r`, `>&r`)
| Rule | Definition |
| :--- | :--- |
| Operand types | left operand: any `int*` / `uint*` width (including `int128`..`int16k` multi-limb); right operand (count): any unsigned or non-negative integer, **converted to `uint32`** |
| Result type | the type of the **left** operand (never promoted to `int32`, unlike C integer promotion) |
| `>&s` on signed types | arithmetic shift (sign bit replicated) |
| `>&s` on unsigned types | logical shift (zero fill) |
| Logical right shift of a signed value | cast to the unsigned type of the same width first: `(x as uint32) >&s n` (there is no Java-style `>>>` operator: `>>>` is the multi-scale comparison "exponentially way greater") |
| `<&s` | zero fill from the right; bits shifted out are discarded; for signed types the result is the two's-complement bit pattern (overflow trap rules of Section 2.5 do **not** apply to shifts: they are bit operations) |
| Count `>= bit_width` | `dev`/`test` (`$overflow_checks: true`): trap (`$panic`, message `shift count N >= width W`); `release`: the count is masked to `count & (W-1)` on x86-64/ARM64 hardware widths, and **defined as 0** (shifts) / `count mod W` (rotates) for multi-limb widths; explicit `shl_checked` / `shl_saturating` forms are in `$std::math` |
| Negative count | compile-time `E1000`-range for literals; runtime trap in `dev`; masked in `release` |
| Rotate `<&r` / `>&r` | `rotl(x, n mod W)` / `rotr(x, n mod W)`: never traps, any count is valid |
| Constant-time | for `$const_time` operands shifts and rotates lower to fixed-latency instructions (`shlx`/`rorx`, `lslv`/`rorv`) with no count-dependent branch |
| Execution class | pure ALU; non-blocking |

### b. Bit-manipulation functions (library, not operators)
| Operation | C23 `<stdbit.h>` | C++ `<bit>` | Java | Python | Rust | Vetra (`$std::math`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| population count | `stdc_count_ones` | `popcount` | `Integer.bitCount` | `int.bit_count` | `count_ones` | `popcount` |
| leading / trailing zeros | `stdc_leading_zeros` / `stdc_trailing_zeros` | `countl_zero` / `countr_zero` | `numberOfLeadingZeros` / `numberOfTrailingZeros` | `bit_length` | `leading_zeros` / `trailing_zeros` | `leading_zeros` / `trailing_zeros` |
| bit width / floor-log2 | `stdc_bit_width` / `stdc_bit_floor` | `bit_width` / `bit_floor` | `32 - nlz` | `bit_length` | `ilog2` | `bit_width` / `bit_floor` |
| power-of-two ceil | `stdc_bit_ceil` | `bit_ceil` | `Integer.highestOneBit` tricks | - | `next_power_of_two` | `bit_ceil` |
| rotate | `stdc_rotate_left` | `rotl` / `rotr` | `Integer.rotateLeft` | - | `rotate_left` | `<&r` / `>&r` operators, `rotate_left` function |
| byte swap | `__builtin_bswap*` | `byteswap` | `Integer.reverseBytes` | `int.to_bytes(...)[::-1]` | `swap_bytes` | `byte_swap` |
| bit reverse | - | - | `Integer.reverse` | - | `reverse_bits` | `reverse_bits` |
| is power of two | `stdc_has_single_bit` | `has_single_bit` | `Integer.bitCount(x)==1` | `x & (x-1) == 0` | `is_power_of_two` | `has_single_bit` |
| bit field extract / deposit | `_bextr_u64` / `_pdep_u64` | `_pext_u64` | - | - | `core::arch` | `$std::simd::bitfield::{pext, pdep}` (lowers to BMI2 / SVE `bext`/`bdep`) |
| `bit_cast` | `memcpy` | `std::bit_cast` | `Double.doubleToRawLongBits` | `struct` | `to_bits` / `from_bits` | `$std::memops::lowlevel_cast::bit_cast[Dst, Src]` |

### c. In-buffer element shift / rotate (`<<&s`, `>>&s`, `<<&r`, `>>&r`)
| Property | Rule |
| :--- | :--- |
| Receiver | a `$buf` / `BUF[...]` / `$arr` / `Arr[...]` of any element type; **elements move, bits within elements do not** |
| Fill | `<<&s` / `>>&s` shift in the zero value of the element type (`0`, `0.0`, `false`, `None`, `'\0'`); rotates preserve every element |
| Count | `n >= len` for a shift: all elements become the fill value; for a rotate: `n mod len` |
| Result form | `buf <<&s n` as an expression returns a new buffer in the same tier; compound `buf <<&s= n` mutates in place (requires `$var` binding and an exclusive `&mut`; otherwise borrow error in the `E0300`-`E0599` memory-safety family, e.g. `E0502`) |
| Complexity | shift and rotate are one `memmove` (or `vpermb` / `tbl` shuffle for small power-of-two lengths): $O(n)$, no allocation for the in-place form; rotates of a `BUF[Universal:...]`/`BUF[LILO:...]` in ring mode are $O(1)$ by moving the head index |
| Concurrency | exclusive access required; concurrent containers (`$queue`, `$chan`, `$deque`) reject shifts (`E1000`-range) because a bulk move would invalidate other threads' cursors; `BUF[...]` buffers are single-owner unless wrapped in `$atomic`/`$chan` |
| Tier behaviour | `$tier0_cache`/`$tier2_dram`: synchronous inside the routine. `$tier1_vram`/`$tier3_cxl`/`$tier4_zram`/`$tier5_storage`: `ASYNC` (`$handle[void]`); completion is delivered through `$intr_cycle`; storage-tier rotation of more than one page uses copy-on-write remap, not a data copy |

```vetra
$fn:"bit_reverse_nibbles"(uint32 x) -> uint32 {
    '''Rotate each byte by 4 using only scalar operators.'''
    $var: uint32 hi <- (x & 0xF0F0_F0F0) >&r 4;
    $var: uint32 lo <- (x & 0x0F0F_0F0F) <&r 4;
    $ret hi | lo;
}

$fn:"window_slide"(BUF[FIFO:int32:8] win, int32 sample) -> BUF[FIFO:int32:8] {
    '''Slide a fixed window left by one element and append a new sample.'''
    win <<&s= 1;                        # drops the oldest element, zero fills the tail
    win[7] <- sample;
    $ret win;
}

$test: "shift_rotate_semantics" {
    $std::testing::assert_eq(0x80000001 <&r 1, 0x0000_0003);
    $std::testing::assert_eq((-8 as int32) >&s 1, -4);                     # arithmetic
    $std::testing::assert_eq(((-8 as int32) as uint32) >&s 1, 0x7FFF_FFFC); # logical via unsigned cast
    $var: BUF[FIFO:int32:8] w <- [1, 2, 3, 4, 5, 6, 7, 8];
    $std::testing::assert_eq(window_slide(w, 9), [2, 3, 4, 5, 6, 7, 8, 9]);
}
```

---

# 5. MULTI-LEVEL ASSIGNMENTS & POINTER / REFERENCE OPERATORS

## 5.1 Directional Multi-Level Assignment Operators

| Assignment Token | Semantic Name | Description |
| :--- | :--- | :--- |
| `<-` or `=` | Left Single Assignment | Assigns right scalar value to left destination variable |
| `<--` | Left Group Assignment | Assigns a group or tuple of values in parallel to left destinations |
| `<---` | Left Collection of Groups | Assigns a matrix or nested collection of groups to destination arrays |
| `->` | Right Single Assignment | Directs left evaluation value into right target variable |
| `-->` | Right Group Assignment | Directs left tuple into right group of destination variables |
| `--->` | Right Collection of Groups | Directs left collection into right multi-target array structure |

```vetra fragment
# Single assignment
int32 a <- 10;
20 -> int32 b;

# Group assignment
(int32 x, int32 y, int32 z) <-- (100, 200, 300);
(100, 200, 300) --> (int32 i, int32 j, int32 k);

# Collection of groups assignment
Arr[int32:2, 2] matrix <--- [[1, 2], [3, 4]];
```

## 5.2 Memory Pointer & Address Reference Operators

| Operator Token | Operation | Description |
| :--- | :--- | :--- |
| `*{var}` | Pointer Dereference | Dereferences a verified `$vmem` memory address |
| `&{var}` | Address-Of | Obtains the 64-bit reference address of variable within `$vmem` |
| `<-=>` | Left Pointer to Right | Left variable is initialized as a pointer referencing the right variable |
| `<=->` | Right Pointer to Left | Right variable is initialized as a pointer referencing the left variable |
| `<==>` | Mutual Pointers | Both left and right variables are mutual pointers referencing each other |
| `<&->` | Left Address Reference | Left variable holds an address reference binding to the right variable |
| `<-&>` | Right Address Reference | Right variable holds an address reference binding to the left variable |
| `<*&>` | Bits into Left | Left receives a copy of the bits of the right value, read as the type of the left; same size plain data only ([`operations.md`](operations.md), "Reinterpretation of bits"; meaning proposed, the owner gave none) |
| `<&*>` | Bits into Right | The mirror of `<*&>` |

```vetra fragment
int64 target_node = 999;
int64* ptr_a;
int64* ptr_b;

# Establishing pointer binding
ptr_a <-=> target_node;              # ptr_a points to target_node
target_node <=-> ptr_b;              # ptr_b points to target_node

# Mutual pointer binding across linked structures
node1 <==> node2;

# Direct address reference binding (zero-copy alias)
Arr[float32:1024] slice_view <&-> tensor_master_buffer;
```

## 5.3 Assignment Evaluation Rules, Binding-Operator Safety & Swap Idioms

### a. Evaluation order and atomicity
| Form | Evaluation order | Guarantees |
| :--- | :--- | :--- |
| `x <- e` / `x = e` | `e` is fully evaluated, then stored | If `e` fails (`?` propagates, trap) `x` is **unchanged** |
| `place[i()] <- e` | left-to-right: `place` base, `i()`, then `e`, then the store | the index expression runs exactly once (also for compound forms) |
| `(a, b, c) <-- (e1, e2, e3)` | **all** right-hand elements are evaluated left-to-right into temporaries, then all stores happen | swap idiom is well defined: `(a, b) <-- (b, a)` exchanges the values with no temporary variable (C++ `std::swap`, Python `a, b = b, a`, Rust `std::mem::swap`) |
| `(e1, e2) --> (a, b)` | identical to `<--`, mirrored | same atomicity |
| `((a, b), (c, d)) <--- ((e1, e2), (e3, e4))` | row-major evaluation of the source, then row-major stores | shapes must match exactly; a mismatch is a compile-time `E1000`-range type error |
| chained `a <- b <- e` | right-associative: `b <- e` first, its value is the value stored into `a` | the value of an assignment expression is the stored value, typed as the destination |
| `e -> x` | same as `x <- e` | only the written direction differs |
| channel overload `ch <- v` | selected when the left operand has type `$chan[T]`; `x <- ch` when the right operand is a `$chan[T]` and the left is a `$var` | see the "Operator-level execution classes" table in Section 7 |

Group assignment lengths: a source group longer or shorter than the destination group is a compile-time arity error (`E1000`-range). Destructuring from a runtime-length container (`$list`) is not allowed with `<--`; use `$match` or slice patterns.

### b. Pointer and reference binding operators: safety rules
The seven pointer/reference tokens of Section 5.2 never bypass the borrow checker ([`memory-safety.md`](../engines/memory-safety.md)):

| Operator | Creates | Borrow-checker view | Typical diagnostics |
| :--- | :--- | :--- | :--- |
| `*{var}` | dereference of a verified `$vmem` address | requires a live capability token for the referent; reading a freed/foreign region is a trap | use-after-move `E0382`; index/bounds `E0401`; aliasing-xor-mutability `E0502` |
| `&{var}` | 64-bit (compact) / 256-bit (universal) address of a `$vmem` object, tagged with tier and length | shared borrow for the lifetime of the resulting reference; taking `&mut` while a shared borrow lives is `E0502` | address of a `$register`-only value: `E1000`-range |
| `p <-=> v` | `p` becomes a pointer to `v` | `p` holds a shared borrow of `v`; `v` cannot be moved or mutated through another path until `p` is released | `E0382` if `v` was moved |
| `v <=-> p` | mirror of the above (`p` points to `v`) | same | same |
| `a <==> b` | two **mutual** pointers (a cycle) | permitted only between `$obj`/`$struct` fields typed as `Weak` or `$tny-ptr` edges, otherwise the compiler rejects the strong cycle (leak) with `E0502`-class cyclic-ownership error; use `$std::mem::smart::Weak` for the back edge | linked-list/graph nodes |
| `x <&-> y` | zero-copy **address-reference alias**: `x` is a view that shares storage with `y` | alias is an exclusive or shared borrow according to `x`'s declared mutability; the view's length may not exceed `y`'s | slice of a tensor: out-of-range view is `E0401` |
| `x <-&> y` | mirror alias | same | same |

Rules:
1. No pointer arithmetic outside an `$unsafe` block ([`imports-and-exports.md`](imports-and-exports.md), "Unsafe Blocks & Raw C ABI FFI Declarations"); the operators above only bind, never offset.
2. Null is not a pointer value: use `Option[&T]`; the literal `null` appearing in the older examples of this file is the empty `Option` for reference types and the zero address only in `$unsafe` FFI code.
3. A binding operator across tiers (`ptr_a <-=> tensor_in_vram` from code running on host DRAM) is legal; dereference becomes `ASYNC` (`$handle[T]`) when the referent is not CPU-coherent, and a plain load otherwise.

```vetra
$struct: ListNode {
    $field: int64 value;
    $field: Option[&ListNode] next;
}

$fn:"link_pair"(ListNode first, ListNode second) -> void {
    '''Bind first.next to second without copying second (shared borrow, no cycle).'''
    first.next <-=> second;
}

$fn:"swap_halves"(Arr[float32:8] buf) -> Arr[float32:8] {
    # group assignment: right side evaluated completely before any store
    (buf[0], buf[4]) <-- (buf[4], buf[0]);
    $ret buf;
}

$test: "group_swap_and_alias" {
    $var: Arr[float32:8] a <- [1, 2, 3, 4, 5, 6, 7, 8];
    $std::testing::assert_eq(swap_halves(a)[0], 5.0);
    $var: Arr[float32:4] view <&-> a;           # zero-copy alias of the first four elements
    view[0] <- 99.0;
    $std::testing::assert_eq(a[0], 99.0);
}
```

---

# 6. STATE MACHINE TRANSITIONS USING MULTI-SCALE OPERATORS ($stmac)

Multi-scale comparisons and assignment tokens drive state transitions:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_nominal {
    $id: 0;
    $name: "NOMINAL";
}

$struct: $state_chaotic {
    $id: 1;
    $name: "CHAOTIC_DIVERGENCE";
}

$struct: $state_prefix_accumulating {
    $id: 2;
    $name: "PREFIX_ACCUMULATING";
    $running_sum: float64;
}

$struct: $state_buffer_rotating {
    $id: 3;
    $name: "BUFFER_ROTATING";
    $shift_count: uint16;
}

$struct: $state_channel_handshaking {
    $id: 4;
    $name: "CHANNEL_HANDSHAKING";
    $items_transferred: uint64;
}

$struct: $state_pipeline_forwarding {
    $id: 5;
    $name: "PIPELINE_FORWARDING";
    $bypass_lane: uint8;
}

$stmac: ($name <- "divergence_fsm"; $model <- "non-linear chaotic state systems"){
    $current_state: &$state_nominal;

    # Using >>> exponential magnitude comparison in transition guard
    $transition: ($from <- &$state_nominal, $to <- &$state_chaotic, $guard <- (orbit_divergence >>> threshold)){
        $current_state <- &$state_chaotic;
    }

    $transition: ($from <- &$state_nominal, $to <- &$state_prefix_accumulating, $guard <- (cum_op_active == true)){
        $current_state <- &$state_prefix_accumulating;
    }

    $transition: ($from <- &$state_prefix_accumulating, $to <- &$state_buffer_rotating, $guard <- (rotate_triggered == true)){
        $current_state <- &$state_buffer_rotating;
    }

    $transition: ($from <- &$state_buffer_rotating, $to <- &$state_channel_handshaking, $guard <- (chan_ready == true)){
        $current_state <- &$state_channel_handshaking;
    }

    $transition: ($from <- &$state_channel_handshaking, $to <- &$state_pipeline_forwarding, $guard <- (forward_bypass == true)){
        $current_state <- &$state_pipeline_forwarding;
    }
}
```

---

# 7. MULTI-SCALE ROUTINE, CHANNEL & PIPELINE OPERATORS

The operator grammar integrates asynchronous routine spawning, lock-free channel messaging, Chase-Lev work stealing, and microprocessor serial/parallel pipeline routing directly as first-class primitives:

| Operator | Name | Arity / Fixity | Precedence | Exact Hardware & Scheduler Semantics |
| :--- | :--- | :--- | :---: | :--- |
| **`~>`** | Async Routine Spawn | Unary prefix / Binary | Low (Statement) | Dispatches `$routine`, `$micro_routine`, or `$nano_routine` asynchronously onto the target `$worker_pool` or default `$tc`. |
| **`\|>`** | Serial Pipeline Stage Pipe | Binary Infix (Left) | Medium-Low | Connects sequential scalar pipeline stages through a clocked/triggered inter-stage `$latch` (`$pipelining: serial`). |
| **`\|\|>`** | Parallel Superscalar Pipe | Binary Infix (Left) | Medium-Low | Fans out stage outputs across `W`-wide superscalar worker lanes / reservation stations retired by `$rob` (`$pipelining: parallel`). |
| **`<-`** | Channel Send / Recv | Binary Infix | Assignment | Context-typed overload: `ch <- val` pushes into `$chan[T]`; `x <- ch` pulls atomically from `$chan[T]`. |
| **`<&>`** | Atomic Work-Steal | Binary Infix | Assignment | Transfers half-deque batch from victim worker's Chase-Lev tail to thief worker (`victim_dq <&> thief_dq`). |
| **`>>\|`** | Pipeline Data Forward | Binary Infix | Medium | Bypasses computed value across `$latch` boundaries directly to dependent downstream ALU/worker operand (`EX >>\| ID`). |

### Concurrency & Pipeline Operator Composition Example:
```vetra fragment
# 1. Async spawn at different scales onto $tc worker pool
~> $routine:"monitor_loop"(metrics_ch);
~> $micro_routine:"handle_conn"(sock_fd);
$var: u32 hash <- ~> $nano_routine:"fnv1a_hash"(key_ptr);

# 2. Channel send & receive + work steal
metrics_ch <- MetricSample { $latency_ns: 42; };
$var: Command next_cmd <- cmd_ch;
idle_worker_dq <&> busy_sibling_dq;

# 3. Serial vs Superscalar Parallel Pipelines
raw_packets |> decode_hdr_stage |> validate_crc_stage;          # Serial in-order 1-wide
batch_frames ||> parallel_aes_workers ||> rob_commit_stage;       # W-wide superscalar MIME
```

### Operator-level execution classes (Hyper-Async model)

Vetra executes under the Hyper-Async model: almost nothing blocks the calling `$routine`; the only synchronous steps are the minimal internal gates (top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence). Every operator of this section is therefore either pure computation or `ASYNC`.

| Operator | Execution class | Completion / result | Blocking behaviour |
| :--- | :--- | :--- | :--- |
| `~> $routine:"f"(args)` (spawn) | `ASYNC` | returns `$handle[R]` immediately after the descriptor is committed to a `$tc` ring (the commit is the atomic `__pipeline__` slot gate; ~1 cache line write) | never blocks; if the ring is full the spawn yields cooperatively (`$yield`) and retries |
| `$var: T x <- ~> $nano_routine:"f"(...)` | `ASYNC`, `$handle[T]` coerces to `T` only inside `$await` / on first use in a `$routine` context | the first use that needs the value suspends the *routine*, not the OS thread | suspension point (cooperative) |
| `ch <- v` (channel send) | `ASYNC` | bounded `$chan[T]`: completes immediately when space is available, else the sender routine is parked until a receiver frees a slot; unbounded: always immediate | parks the routine, never the thread |
| `x <- ch` (channel receive) | `ASYNC` | completes when an item is present; a closed and drained `ch` yields `None` (or `Err(ERR_RTN_003)` in the `Result` receive form); sending to a closed channel is `Err(ERR_RTN_002)` | parks the routine |
| `a <&> b` (work-steal) | `ASYNC` (lock-free, wait-free for the thief) | thief gets half the victim's deque (at least 1 item) or an empty transfer; no retry loop in the caller | never blocks; an empty victim returns immediately |
| `src \|> stage` (serial pipe) | `ASYNC` per stage | each stage boundary is a `$latch`; data forwarding `>>\|` is a register bypass | stage back-pressure parks the producer stage |
| `src \|\|> stage` (parallel pipe) | `ASYNC` | W-wide issue, out-of-order execute, in-order retirement through `$rob` | `$rob` full parks issue |
| `>>\|` (forward) | pure | no memory traffic; bypasses a `$latch` | none |
| `$@ decorator` | compile-time | wraps the declaration, no runtime step of its own | none |

Rules:
1. Operators never introduce a hidden synchronous wait; code that needs the result of an `ASYNC` operator at a point calls `$await` (see [`conditional,control-and-loops.md`](conditional,control-and-loops.md)) or composes it with `$pl` stages.
2. A `$handle[T]` that is dropped without being awaited is detached: the routine still runs to completion, errors are reported to the routine's `$tc` supervisor ([`std-routines-library.md`](../std/core/std-routines-library.md)), they are not silently lost.
3. `~>` at statement level (prefix, unary) is fire-and-forget with a detached handle; `~>` in expression position (binary form `target ~> routine`) selects the `$worker_pool`.

### Cross-language concurrency-operator map
| Vetra | C++ | Java | Python | Rust | Go |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `~> $routine:"f"(x)` | `std::async` / `std::jthread` | `Executor.submit` / virtual thread | `asyncio.create_task` | `tokio::spawn` | `go f(x)` |
| `ch <- v` / `x <- ch` | `std::queue` + condvar / `std::channel` (proposed) | `BlockingQueue.put/take` | `queue.Queue.put/get`, `asyncio.Queue` | `mpsc::Sender::send` / `Receiver::recv` | `ch <- v` / `v := <-ch` |
| `victim_dq <&> thief_dq` | TBB task stealing | `ForkJoinPool` work stealing | n/a (GIL) | `crossbeam::deque::Stealer::steal_batch` | scheduler-internal |
| `\|>` | ranges `|` | `Stream` pipeline | generator pipelines | iterator adaptors | channel pipelines |

```vetra
$struct: Sample { $field: uint64 ts_ns; $field: float64 value; }

$fn:"fan_in_mean"($chan[Sample] in_ch, uint32 n) -> Option[float64] {
    '''Receive up to n samples asynchronously and average them; each receive is only a suspension point.'''
    $var: float64 acc <- 0.0;
    $var: uint32 got <- 0;
    for ($var: uint32 k in 0..n) {
        $var: Option[Sample] s <- $await (in_ch);     # parks this routine until an item arrives or the channel closes
        $match (s) {
            Some(sample) => { acc += sample.value; got += 1; },
            None => { $ret None; }                    # closed and drained before n items
        }
    }
    $ret Some(acc / (got as float64));
}

$fn:"producer"($chan[Sample] out_ch, uint32 n) -> void {
    for ($var: uint32 k in 0..n) {
        out_ch <- Sample { $ts_ns: k as uint64; $value: k as float64; };   # ASYNC send (parks only when the ring is full)
    }
}

$test: "channel_fan_in" {
    $var: $chan[Sample] ch;                       # default-constructed channel; capacity policy per std-routines-library
    ~> $routine:"producer"(ch, 4);
    $std::testing::assert_eq($await fan_in_mean(ch, 4), Some(1.5));
}
```

---

# 8. THE `$@` PYTHON-STYLE DECORATOR & CAPABILITY-ATTACHMENT OPERATOR

| Operator | Name | Fixity & Application | Exact Semantics (Python `@` Equivalent) |
| :--- | :--- | :--- | :--- |
| **`$@`** | Capability Decorator | Prefix Line / Usage Wrapper | Applies containers, `$pl` pipelines, `$stmac` FSMs, `$struct`s, `$fn`/`$routine` wrappers, or `$cls` objects from `$std::routines` (or custom `$decorator`s) bottom-up (`outer(inner(target))`) onto declarations or usage expressions. |

```vetra
$@ tc_governed(high_wm: 85, low_wm: 30, steal: SmtSiblingFirst)
$@ async_routine(MicroRoutine)
$fn:"worker_step"(Packet p) -> void { $ret process(p); }
```

---

# 9. COMMENTS, DOCSTRINGS, OPTIONAL SEMICOLON, END-OF-LINE (`EOL`) STATEMENT SEGMENTATION & BEST PRACTICE CONVENTION

## 9.1 Comments (Normative Lexical Rules)

Vetra has exactly two comment forms. Both are removed by the lexer and behave as whitespace; neither is ever visible to the parser.

| Form | Syntax | Spans lines | Nesting | Notes |
| :--- | :--- | :-: | :-: | :--- |
| **Line comment** | `# text` | No (ends at the next `\n` / `\r\n`) | N/A | Starts at any `#` outside a string/char literal and outside the raw-identifier prefix `r#` (`r#type`). |
| **Block comment** | `/? text ?/` | Yes | **Not nested** | Starts at `/?`, ends at the **first** following `?/`. A `/?` inside a block comment is plain comment text. |

Related tokens that are **not** comments: `//` is *only* floor division (and `//=` its compound assignment); `/*` and `*/` are *only* the GCF and LCM operators; `?` is the error-propagation postfix operator. C/Java/Rust-style `//` and `/* ... */` comments do not exist in Vetra.

```vetra
# Single-line comment (whole line)
$var: i32 total <- 10;       # trailing single-line comment

/? A block comment
   may span many lines.
   A second /? inside is just text (block comments do not nest). ?/

$var: i32 g <- 12 /* 18;    /? GCF of 12 and 18 -> 6 ?/
$var: i32 q <- 17 // 5;     # floor division -> 3
```

**Lexer rules (maximal munch)**
1. Outside string/char literals and comments, the two-character sequence `/?` **always** starts a block comment (maximal munch gives `/?` priority over `/` followed by `?`). There is no context in which `/?` lexes as "divide, then propagate".
2. Inside a block comment the lexer searches only for `?/`; strings, `#`, `/?`, `/*`, `//` and quotes inside the comment have no effect. Inside a line comment, `/?` and `?/` have no effect.
3. A `#` or `/?` inside a string literal (`"..."`, `'...'`, `f"..."`, raw strings, `'''...'''` / `"""..."""` strings) is string content, never a comment start.
4. `?/` outside a block comment is **not** a token: it lexes as `?` followed by `/` (so `parse(x)?/2` is "propagate the error, then divide by 2").
5. An unterminated block comment (end of file reached before `?/`) is a fatal lexical error **`E0812`** (`E_UNTERMINATED_BLOCK_COMMENT`) reported at the opening `/?` position.
6. Block-comment text is not scanned for `$`-directives. To disable code that itself contains `?/` (for example `a?/b`), use `#` on each line or insert a space (`a? /b`), otherwise the comment ends early.

**Disambiguation of `/` with `?` and comments**

| Source | Lexes as | Why |
| :--- | :--- | :--- |
| `a /? x ?/ b` | `a`, comment, `b` | `/?` starts a block comment |
| `a / ?x` | `a`, `/`, `?`, `x` | the space breaks the `/?` pair; any further legality of `?x` is decided by the parser, not the lexer |
| `r?/2` | `r`, `?`, `/`, `2` | `?/` is not a token outside a comment |
| `r? / 2` | `r`, `?`, `/`, `2` | same, written with spaces (recommended for readability) |
| `a /? b` | `a`, comment start | write `a / b?` or `a / (b?)` instead |
| `a // b` | `a`, `//`, `b` | floor division, never a comment |
| `a /* b` | `a`, `/*`, `b` | GCF operator |
| `a */ b` | `a`, `*/`, `b` | LCM operator (outside a block comment `*/` is never a closer) |

**EOL interaction (see 9.3):** a line comment is stripped before the EOL continuation test; a block comment that contains at least one line break counts as one line break for the EOL rule, and a block comment without a line break counts as a single space. The operator and precedence tables are unaffected: `/?` and `?/` are never operators.

## 9.2 Docstrings (`'''...'''` / `"""..."""`)

A docstring is a triple-quoted string literal that is the **first statement** of a module, `$fn`, `$mtd`, `$cls`, `$struct`, `$trait`, `$enum` or `$stmac` body (only comments and blank lines may precede it). Python-style `'''...'''` and `"""..."""` are equivalent; the closing delimiter must match the opening one.

```vetra
$fn:"mean"([f64] xs) -> Result[f64, MathError] {
    '''
    Arithmetic mean of `xs`.

        Returns `MathError::Empty` when `xs` has no elements.
    '''
    $ret Ok(sum(xs) / xs.len());
}
```

| Aspect | Rule |
| :--- | :--- |
| Position | First statement of the body. The same literal elsewhere is an ordinary multi-line string expression statement (not documentation). |
| Attachment | Stored as the compile-time attribute **`$doc`** of the enclosing item (`$doc` is a read-only `str`). |
| Reflection | Readable through `$std::reflect` (`item.$doc`) and at `$comptime`. |
| Normalisation | `inspect.cleandoc`-style: the first line is trimmed of leading blanks; for the remaining lines the smallest common indentation (ignoring blank lines) is removed; leading and trailing blank lines are dropped; tabs expand to 8 columns before measuring. |
| Raw / escapes | Escape sequences are processed as in any non-raw string; an `r` prefix (`r'''...'''`) disables escape processing. Normalisation applies in both cases. |
| Build profiles | Retained in `$dev` / `$test`; **stripped** from the binary in `$release` unless `$keep_docs: true` (see [`directives-and-build-profiles.md`](directives-and-build-profiles.md)). Stripping removes only the stored string; `$doc` stays available at compile time. |
| Interpolation | Docstrings are never `f`-strings; an `f`-prefixed first-statement literal is an ordinary string, not a docstring. |
| Comments | `#` and `/? ... ?/` inside a docstring are text. The terminator cannot appear inside it unescaped. An unterminated triple-quoted literal is `E0813` (`E_UNTERMINATED_TRIPLE_QUOTE`). |

A **plain multi-line string** is any other triple-quoted literal (assigned, passed, returned, or not in first-statement position): it is an ordinary `str` value, is not attached to `$doc`, is never stripped, and keeps its whitespace exactly (no `cleandoc` normalisation).

## 9.3 Optional Semicolon, EOL Segmentation & Best Practice

Across Vetra's **Compiler** ([compilation-engine.md](../engines/compilation-engine.md)), **Interpreter/JIT** ([interpreter-engine.md](../engines/interpreter-engine.md)), and **Debugger** ([debug-engine.md](../engines/debug-engine.md)), **semicolons (`;`) are optional at line endings**:

1. **Deterministic End-of-Line (`EOL`) Segment Rule**: Whenever a line ends (`\n` / `\r\n`), all grouping delimiters `( )`, `[ ]`, `{ }` are balanced (`depth == 0`), and the final non-comment token on that line (line comments `#` and block comments `/? ... ?/` are removed first; a block comment spanning a line break counts as a line break) is NOT an explicit continuation/infix operator (`+`, `-`, `*`, `/`, `<-`, `->`, `<--`, `-->`, `|>`, `||>`, `&&`, `||`, `.`, `::`, `,`, `\`), the lexer emits a virtual statement terminator **`$TOK_SEMI`** automatically—treating the next non-empty line as the next independent statement or segment.
2. **Multi-Line Span Continuation**: Parenthesized conditions, slice/index chains, argument lists, and lines trailing with a binary/pipeline operator continue cleanly onto subsequent lines without emitting a premature `$TOK_SEMI`.
3. **Single-Line Multiple Statements**: Explicit `;` remains required when packing two or more statements onto the same physical line (`$var: i32 a <- 1; $var: i32 b <- 2;`).
4. **Best-Practice Style Law**: Although omitting trailing `;` is 100% valid everywhere (compiler, REPL/interpreter, and debugger), **ending every standalone statement with an explicit semicolon (`;`) remains Vetra's strongly recommended Best Practice** for unambiguous visual diffs, strict industrial lint profiles (`--pedantic-semi` / `$pedantic_semi: true`), and polyglot C/Rust readability.
5. **Lambda bodies (R3-4)**: the body of a `$lambda` after its `:` is the rest of the logical line. In it `;` separates the lambda's own statements (`$lambda(int32 x): total += x; $ret total;`), so a lambda that is an argument ends at the first `,` / `)` / `]` / `}` at depth 0, and a lambda bound to a variable ends at the EOL of the binding statement. A lambda that needs braces should be a `$fn` instead (best practice, [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 30.1).

```vetra eol
# Valid in Compiler, Interpreter & Debugger (EOL acts as implicit statement boundary):
$fn:"compute_sum"(i32 x, i32 y) -> i32 {
    $var: i32 total <- x +
                       y        # Continues across newline due to trailing `+`, terminates cleanly at EOL
    $ret total                   # Optional semicolon omitted cleanly
}

# Best Practice (explicit trailing semicolons recommended across all production code):
$fn:"compute_sum_recommended"(i32 x, i32 y) -> i32 {
    $var: i32 total <- x + y;
    $ret total;
}
```

---

# 10. STANDARD INPUT/OUTPUT, `printf`/`scanf`, `print`/`input` & STREAM FLUSH CONVENTIONS

Vetra standardizes **first-class dual-idiomatic console and formatted I/O** directly into the `$default` prelude ([`std-io-library.md`](../std/core/std-io-library.md), [`std-streams-library.md`](../std/core/std-streams-library.md), [`std-clib-library.md`](../std/core/std-clib-library.md), [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md)), supporting both **Python-ergonomic** (`print`, `println`, `eprint`, `eprintln`, `input`, `read_password`, `flush`, `flush_all`, `stdin`/`stdout`/`stderr`) and **C/POSIX `<cstdio>`-ergonomic** (`printf`, `fprintf`, `sprintf`, `snprintf`, `dprintf`, `v*printf`, `scanf`, `fscanf`, `sscanf`, `v*scanf`, `getchar`, `putchar`, `puts`, `fputs`, `fgets`, `getline`, `getdelim`, `ungetc`, `fflush`, `perror`, `setvbuf`) idioms—alongside unshadowable **`$`-prefixed intrinsic forms** (`$print`, `$println`, `$input`, `$printf`, `$scanf`, `$flush`, `$fflush`, `$stdin`, `$stdout`, `$stderr`).

## 10.1 Python-Ergonomic Builtins (`print`, `println`, `input`, `flush`)

| Convention / Function | Canonical Signature & Semantics | Python Parity Notes |
| :--- | :--- | :--- |
| **`print(...)`** / **`$print(...)`** | `print(string fmt <- "", ...any args, string sep <- " ", string end <- "", &mut Writer file <- &mut stdout, bool flush <- false) -> void` | Positional brace (`{}` / `{name}`) or variadic args joined by `sep`; default `end <- ""` preserves Rust/Vetra inline prompting, while `end <- "\n"` matches Python `print()`. |
| **`println(...)`** / **`$println(...)`** | `println(string fmt <- "", ...any args, string sep <- " ", string end <- "\n", &mut Writer file <- &mut stdout, bool flush <- false) -> void` | Always terminates with `end` (default `"\n"`). |
| **`eprint(...)`** / **`eprintln(...)`** | Same parameters, defaulting `file <- &mut stderr` | Writes unbuffered diagnostics directly to `stderr`. |
| **`input(...)`** / **`$input(...)`** | `input(Option[string] prompt <- None, bool strip_newline <- true) -> Result[string, IoError]` | Writes optional `prompt` (if present), **automatically flushes `stdout`** before blocking on `stdin`, reads UTF-8 line, and strips trailing `\r\n` / `\n`. |
| **`read_password(...)`** | `read_password(string prompt <- "Password: ") -> Result[$tier1_secure_sram[string], IoError]` | Python `getpass.getpass()` parity: disables terminal echo (`ECHO=off`), reads secret into `$vmem.$tier1_secure_sram`, and restores TTY flags atomically. |
| **`flush()`** / **`$flush()`** | `flush() -> Result[void, IoError]`; `flush_stream(&mut Writer s)`; `flush_all()` | Forces immediate OS writeback of staged stream buffers (`_IOLBF` / `_IOFBF` -> kernel `write()`). |

## 10.2 C-Ergonomic Formatted I/O (`printf`, `scanf`, `fflush`, Char/Line)

- **Formatted Output Family**: `printf`, `fprintf`, `sprintf`, `snprintf`, `asprintf`, `dprintf`, `vprintf`, `vfprintf`, `vsprintf`, `vsnprintf` (plus raw FFI `c_*` counterparts in `$std::clib::stdio`).
- **Formatted Input Family**: `scanf`, `fscanf`, `sscanf`, `vscanf`, `vfscanf`, `vsscanf` returning `Result[u32, ScanError]` (the exact matched/assigned field count or structured `ScanError { kind, items_matched, byte_offset, message }`).
- **Unformatted Character, Line & Pushback Family**: `getchar`, `putchar`, `puts`, `fputs`, `fgets`, `gets_s` (bounds-checked replacement for unsafe C `gets`), `ungetc_byte`, `getline`, `getdelim`, `perror`, `set_buffer_mode` / `c_setvbuf`.
- **Compile-Time Format & Bounds Safety**: Format literals in `printf` / `scanf` / `print` / `println` are statically checked against argument arity and types at compile time. In Vetra, `%n` write-back counters are disallowed on non-literal format strings (and require explicit `@unsafe_allow_pct_n` on verified fixed literals) to eliminate format-string memory-corruption vulnerabilities.

| Format Specifier | Output (`printf` / `{}`) Role | Input (`scanf`) Target Type | Length / Modifiers |
| :--- | :--- | :--- | :--- |
| **`%d` / `%i`** (`{}` / `\d`) | Signed decimal integer (`i32` / `i64`) | `&mut i32` / `&mut i64` / `&mut i16` / `&mut i8` | `hh`, `h`, `l`, `ll`, `z`, `t`, `j` |
| **`%u`, `%o`, `%x`, `%X`** (`\u`) | Unsigned decimal, octal, hex (`u32` / `u64`) | `&mut u32` / `&mut u64` | `hh`, `h`, `l`, `ll`, `z`, `j` |
| **`%f`, `%F`, `%e`, `%E`, `%g`, `%G`, `%a`** (`\f`) | IEEE-754 decimal, scientific, shortest, hex-float | `&mut f32` / `&mut f64` | Optional precision `.p`, width `w`, `l`/`L` |
| **`%c`** (`\c`) / **`%s`** (`\s`) | Scalar character / UTF-8 string slice | `&mut char8`/`&mut char32` / `&mut string` or `&mut $buf[u8]` | **Best Practice**: always bound buffer scans (`%63s`) or scan directly into `&mut string`. |
| **`%p`** / **`%[...]`** / **`%[^...]`** | Pointer address hex (`*void`) / Scanset match | `&mut usize` / `&mut string` | `%*` suppresses assignment (reads & discards token). |
| **`%%`** | Literal `%` character | Matches literal `%` in input stream | — |

## 10.3 Buffering Tiers, Auto-Tie (`stdin -> stdout`) & Optional-Semicolon Rules

1. **Default Stream Buffering Modes**:
   - `stdin`: Line-buffered on interactive TTYs, automatically **tied to `stdout`** (`tie_stdin_to_stdout <- true`) so calling `input()`, `scanf()`, `read_line()`, `getchar()`, or `cin >> x` automatically invokes `flush(&mut stdout)` before blocking for keyboard input.
   - `stdout`: **`BufferMode::LineBuffered` (`_IOLBF`)** when attached to an interactive TTY (`is_tty(1) == true`); **`BufferMode::BlockBuffered(65536)` (`_IOFBF`)** when piped/redirected to a file.
   - `stderr`: **`BufferMode::Unbuffered` (`_IONBF`)** — every `eprint`, `eprintln`, `fprintf(&mut stderr, ...)`, or `perror()` flushes immediately without staging delay.
2. **Deterministic Flush Triggers**: Explicit `flush()`, `fflush(null)`, `print(..., flush <- true)`, `cout << endl`, buffer capacity saturation, `stdin` tied input call, clean return from `main()`, and panic/trap emergency unwind flush.
3. **Optional Semicolon Compatibility**: Console and formatted I/O calls (`print(...)`, `printf(...)`, `scanf(...)`, `input(...)`, `flush()`) follow the standard `EOL` segmentation rule (§9)—valid with or without trailing `;` in Compiler, Interpreter/REPL, and Debugger, with trailing `;` strongly recommended as Best Practice.

```vetra
# Python-idiomatic & C-idiomatic I/O unified seamlessly with best-practice semicolons:
$fn:"interactive_io_demo"() -> Result[void, IoError] {
    $var: string user <- input(Some("Operator ID: "))?;              # Prompts + auto-flushes stdout + reads line
    print("Connecting", user, sep <- ":", end <- " ... ", flush <- true);

    $var: i32 port <- 0;
    $var: f64 gain <- 0.0;
    printf("Enter port & gain: ");
    fflush(null);                                                     # Explicit flush before C-style scanf
    $var: u32 matched <- scanf("%d %lf", &mut port, &mut gain)?;
    println(" -> OK (matched={}, port={}, gain={:.2f})", matched, port, gain);
    $ret Ok(());
}
```

## 10.4 Execution Class, Errors & Memory Behaviour of the Console / Formatted I/O API

All entries below are `ASYNC` unless marked `SYNC-GATE`: a console call never blocks the OS thread. A call submits the write/read to the I/O ring of the `$tc` (`io_uring` on Linux, IOCP on Windows, kqueue on macOS/BSD), returns a `$handle[...]`, and completes through `$intr` / `$intr_cycle`. In a `$routine` context the handle is awaited implicitly by the statement (`print(...)` as a statement suspends the routine until the staged bytes are accepted by the stream buffer, not until the device has consumed them), so the code reads like synchronous C/Python while the runtime stays non-blocking.

| API | Execution class | Completes when | Errors | Allocation / tier |
| :--- | :--- | :--- | :--- | :--- |
| `print`, `println`, `eprint`, `eprintln` | `ASYNC` (buffered) | bytes copied into the stream buffer; with `flush <- true` when the kernel accepted them | `IoError` (broken pipe `EPIPE`, closed stream) | formatting uses a per-routine scratch arena in `$tier0_cache` (default 4 KiB, spills to `$tier2_dram`); no heap allocation for literals with <= 8 arguments |
| `printf` / `fprintf` family | `ASYNC` | same as `print` | `IoError`, format-literal mismatch is a **compile-time** error (`E1000`-range); non-literal format strings are checked at runtime and return `Err(FormatError)` | same scratch arena |
| `sprintf`, `snprintf`, `asprintf` | pure CPU (no I/O): non-blocking synchronous compute | immediately | `snprintf` returns the full length that *would* be written (C semantics); `sprintf` into a too-small fixed buffer is a compile/runtime bounds error, never an overrun | writes into the caller's `$buf[u8]` / `string`; `asprintf` allocates in `$tier2_dram` |
| `input`, `scanf`, `getchar`, `getline`, `fgets`, `read_line` | `ASYNC` | a full line / matched field set is available | `IoError`; `ScanError` with `ScanErrorKind` in band `E13220..E13239` (`Eof`, `ParseMismatch`, `Overflow`, `BufferTooSmall`, `InvalidFormat`) per [`std-io-library.md`](../std/core/std-io-library.md) | line buffer grows geometrically from 128 B in `$tier2_dram`; `scanf` into a bounded `$buf[u8]` never grows |
| `read_password` | `ASYNC` + one `SYNC-GATE` (constant-time zeroization of the secret buffer on drop) | newline read; TTY echo restored atomically | `IoError`; not-a-TTY returns `Err` instead of echoing | `$tier1_secure_sram` alias (canonical tier: `$tier1_vram` secure partition; see alias table in [`containers-and-constants.md`](containers-and-constants.md)); zeroized with a constant-time wipe |
| `flush`, `flush_all`, `fflush(null)` | `ASYNC`; `SYNC-GATE` only for `$durable` streams (strict durability fence after `fsync`) | kernel accepted all staged bytes (and, for `$durable`, the device acknowledged) | `IoError` | none |
| `setvbuf` / `set_buffer_mode` | pure | immediately | `Err` if called after the first write (C semantics: undefined; Vetra: defined error) | allocates the stream buffer (default 64 KiB for block mode) |
| `perror` | `ASYNC` | message staged on `stderr` | - | none |

Concurrency: the standard streams are shared; each statement-level call takes the stream lock for the duration of formatting + buffer append, so output from concurrent routines never interleaves **within** one `println` call (matches C++ `std::osyncstream` per statement, Rust `stdout().lock()` per call). For multi-call atomic blocks acquire the lock explicitly (`$std::io::stdout().lock()`, [`std-io-library.md`](../std/core/std-io-library.md)).

### Format-string migration table
| Source language | Idiom | Vetra |
| :--- | :--- | :--- |
| C | `printf("%d %s\n", n, s);` | `printf("%d %s\n", n, s);` (statically checked) or `println("{} {}", n, s);` |
| C | `scanf("%d", &x)` | `scanf("%d", &mut x)?` returns `Result[u32, ScanError]` |
| C | `fgets(buf, n, stdin)` | `fgets(&mut buf, n, stdin)?` or `read_line` |
| C | `gets(buf)` | not provided (removed in C11): use `gets_s` / `read_line` |
| C++ | `std::cout << x << '\n'` | `println("{}", x)` |
| C++ | `std::format("{:>8.3f}", x)` | `format("{:>8.3f}", x)` ([`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md)) |
| C++23 | `std::print("{}", x)` / `std::println` | `print` / `println` |
| Java | `System.out.printf`, `Scanner.nextLine` | `printf`, `input` |
| Python | `print(a, b, sep=",", end="")`, `input("p")` | `print(a, b, sep <- ",", end <- "")`, `input(Some("p"))?` |
| Python | `sys.stdout.flush()` | `flush()` |
| Rust | `println!("{x:?}")`, `io::stdin().read_line(&mut s)` | `println("{x:?}")`, `read_line(&mut s)?` |

### Worked example: line-oriented filter with bounded memory
```vetra
$import: $std::io::{stdin, stdout, IoError};

$fn:"upper_filter"() -> Result[uint64, IoError] {
    '''Read lines from stdin, write them upper-cased to stdout; memory is O(longest line).'''
    $var: uint64 lines <- 0;
    $var: string line;
    loop {
        $var: uint64 n <- stdin().read_line(&mut line)?;       # ASYNC: parks only this routine
        $if (n === 0) { $ret Ok(lines); }                      # EOF
        println("{}", line.trim_end().to_upper());             # buffered, line-flushed on a TTY
        line.clear();
        lines += 1;
    }
}

$test: "scanf_reports_structured_errors" {
    $var: int32 port <- 0;
    $var: Result[uint32, ScanError] r <- sscanf("80x", "%d%d", &mut port, &mut port);
    $std::testing::assert_true(r.is_err());
    $std::testing::assert_eq(port, 80);                         # fields assigned before the mismatch are kept
}
```

---

# 11. TENSOR, MATRIX & EINSTEIN LINEAR ALGEBRA OPERATORS

Vetra provides dedicated mathematical operators and keywords for multidimensional array and tensor computation, executed natively through the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

| Operator / Keyword | Name | Mathematical Semantics | Supported Types & Dimension Rules |
| :--- | :--- | :--- | :--- |
| **`@`** or **`$matmul`** | Matrix Multiplication | $\mathbf{C} = \mathbf{A} @ \mathbf{B}$ | 2D matrices $(M \times K) @ (K \times N) \to (M \times N)$; $N$-D tensors evaluate batched GEMM on trailing 2 dimensions $(..., M, K) @ (..., K, N) \to (..., M, N)$. |
| **`@*`** or **`*`** or **`$elemul`** | Elementwise Multiplication | $\mathbf{C}_{i...j} = \mathbf{A}_{i...j} \cdot \mathbf{B}_{i...j}$ | Multi-dimensional arrays/tensors with standard NumPy-style leading/singleton dimension broadcasting. |
| **`@@`** or **`$tprod`** or **`$tensorproduct`** | Tensor Product | $\mathbf{C} = \mathbf{A} \otimes \mathbf{B}$ | Kronecker product / outer tensor product; rank expands to $\operatorname{rank}(A) + \operatorname{rank}(B)$. |
| **`*@`** or **`$dotprod`** or **`$dotproduct`** | Dot Product / Inner Product | $\langle \mathbf{A}, \mathbf{B} \rangle = \sum A_{i...} B_{i...}$ | 1D vector dot product $\mathbf{u} \cdot \mathbf{v}$; 2D Frobenius inner product $\operatorname{Tr}(\mathbf{A}^T \mathbf{B})$; or total contraction over paired axes. |
| **`$eigval`** | Eigenvalue Solver | $\det(\mathbf{A} - \lambda \mathbf{I}) = 0$ | Evaluates eigenvalues $\mathbf{\lambda}$ of square 2D matrices or batched square trailing matrices. |
| **`$eigvec`** | Eigenvector Solver | $\mathbf{A} \mathbf{v}_i = \lambda_i \mathbf{v}_i$ | Evaluates modal matrix of eigenvectors $\mathbf{V}$ corresponding to eigenvalues of square matrices. |
| **`$diagconv`** | Virtual Diagonal Conversion | $\text{diag}(X)$ | Converts an $n$-D tensor to an $(n+k)$-D diagonal tensor **without increasing physical memory size** ($\Delta \text{Bytes} = 0$) via backend virtual strided views. |
| **`$einsum`** | Einstein Summation | $\mathbf{Y} = \sum_{\dots} \prod \mathbf{X}_k$ | Equation string parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md), compiled into optimal contraction trees and executed via fused micro-kernels. |

```vetra
# Matrix, elementwise, tensor product, and dot product operations
$var: Mat[float32] C <- A @ B;                     # Matrix multiplication
$var: Tensor[float32:3] Y <- $matmul(X, W);        # Batched matmul on trailing 2 dims
$var: Tensor[float32:2] H <- A @* B;               # Elementwise Hadamard product
$var: Tensor[float32:4] K <- A @@ B;               # Tensor / Kronecker product
$var: float32 d <- u *@ v;                         # Vector dot product
$var: float32 frob <- A *@ B;                      # Matrix Frobenius inner product

# Eigensolvers & Virtual Zero-Memory Diagonal Conversion
$var: Vec[float32] lams <- $eigval(A);             # Eigenvalues
$var: Mat[float32] vecs <- $eigvec(A);             # Eigenvectors
$var: Tensor[float32:2] D <- $diagconv(u);         # (N) -> (N, N) diagonal with ZERO physical memory growth!

# Einstein summation convention via Regex Parser Engine
$var: Tensor[float32:3] batched <- $einsum("bij,bjk->bik", A, B);
$var: Tensor[float32:2] outer   <- $einsum("i,j->ij", u, v);
$var: float32 trace             <- $einsum("ii->", A);
```

## 11.1 Operator Shape Rules, Diagnostics, Execution Class & Library Map

| Operator | Shape rule (checked at compile time when shapes are static, at call time otherwise) | Diagnostic (registry code) | Complexity | Execution class |
| :--- | :--- | :--- | :--- | :--- |
| `A @ B` | `(.., M, K) @ (.., K, N)`; leading batch dims broadcast | `E9001` `ERR_TENSOR_DIM_MISMATCH` (inner dims), `E9102` `ERR_MAT_NON_CONFORMABLE` for `$mat` | $O(MKN)$ per batch; blocked GEMM, Strassen above a tuned threshold only when `@tensor_opt("strassen")` | pure on `$tier0_cache`/`$tier2_dram` data; `ASYNC` (`$handle[Tensor]`) when an operand is in `$tier1_vram` and the engine selects an accelerator stream (`E9006` forbids host blocking sync) |
| `A @* B`, `A * B` on tensors | NumPy-style broadcast | `E9002` `ERR_TENSOR_BROADCAST_FAILED`, `E9107` `ERR_TENSOR_BROADCAST_INCOMPATIBLE` | $O(\text{out size})$ | same rule |
| `A @@ B` | any ranks; result rank = rank(A) + rank(B) (outer / tensor product); `$mat @@ $mat` is the Kronecker product with block layout | allocation failure `E9007` `ERR_TENSOR_OOM_FRAGMENTATION` | $O(\text{out size})$; output elements = product of all dims | same rule |
| `u *@ v`, `A *@ B` | same shape required (vectors: same length; matrices: same shape for the Frobenius product) | `E9101` `ERR_VEC_DIM_MISMATCH`, `E9001` | $O(n)$ | same rule; reductions are deterministic (fixed pairwise tree) |
| `u %* v` | both 3-vectors (or both 7-vectors) | `E9101` | $O(1)$ | pure |
| `$eigval(A)`, `$eigvec(A)` | square trailing 2 dims | `E9003` `ERR_TENSOR_NON_SQUARE_EIGEN` | $O(n^3)$ | `ASYNC` for `n >= 256` (iterative QR runs on the accelerator pool), pure below |
| `$diagconv(x)` | axis mapping valid for rank | `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID` | $O(1)$ (virtual strided view, $\Delta$bytes = 0) | pure; writes through the view are copy-on-write and promote to a physical diagonal tensor |
| `$einsum(eq, ...)` | equation parsed once (`$comptime` when `eq` is a literal) | `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` | contraction-tree dependent; the planner minimises FLOPs then memory | as `@` |
| `P(A)`, `p1 * p2`, `p1 / p2`, `p1 % p2` | polynomial over square matrix / polynomial division | `E9103` `ERR_MAT_NON_SQUARE`, `E9108` `ERR_POLY_ZERO_DIVISOR` | $O(\deg \cdot n^3)$ (Horner) or $O(\sqrt{\deg} \cdot n^3)$ (Paterson-Stockmeyer) | as `@` |

Numerics: floating reductions (`*@`, `$einsum` contractions, matmul accumulation) accumulate in the accumulator type chosen by the target (`float32` inputs accumulate in `float32` on CPU, `float32`-or-`tf32` on tensor cores, always `float64` when the operand is tagged `$strict_fp`); results are bit-reproducible only when the same tiling plan is used, so tests compare with `==` (tolerance) and golden hashes use the `$deterministic_timing` profile. `-0.0`, `NaN`, `inf` propagate by IEEE rules through every operator.

### User-defined operator overloads (cross-language map)
User types hook these operators with `$operator: "<tok>"` ([`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 10); there are no dunder methods.

| Operator group | Vetra hook | C++ | Java | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `+ - * / // % **` | `$operator: "+"(...)` etc. | `operator+` | none (only `String +`) | `__add__`, `__floordiv__`, `__pow__` | `std::ops::Add`, `Div`, `Rem` |
| `== ===` | `$operator: "=="`, `"==="` | `operator==` | `equals` | `__eq__` | `PartialEq` |
| `<=>` and ordering | `$operator: "<=>"` | `operator<=>` | `Comparable.compareTo` | `__lt__` + `functools.total_ordering` | `PartialOrd` / `Ord` |
| `@ @* @@ *@ %*` | `$operator: "@"` ... | none | none | `__matmul__` | none (`std::ops::Mul`) |
| `<&s >&s <&r >&r` | `$operator: "<&s"` ... (token set beyond arithmetic/tensor operators is not enumerated by the OOP doc; **PENDING R2-A4-04**) | `operator<<` | none | `__lshift__` | `Shl`, `Shr` |
| `[]` index | `$operator: "[]"` (**PENDING R2-A4-04**) | `operator[]` | none | `__getitem__` | `Index`, `IndexMut` |
| `()` call | `$operator: "()"` (**PENDING R2-A4-04**) | `operator()` | functional interfaces | `__call__` | `Fn*` traits |
| `?` propagate | built-in on `Result` / `Option` | none | none | none | `Try` (unstable) |

> **PENDING CONVENTION (R2-A4-04)**: `oop-and-meta-programming.md` Section 10 enumerates `$operator:` hooks only for arithmetic (`+ - *`) and tensor operators (`@ @* @@ *@ %*`). Hooks for shifts/rotates, indexing `[]`, call `()`, comparison (`== === <=>`), `//`, `%`, `**`, `~`, `!` are proposed to use the same `$operator: "<token>"` spelling with the receiver convention of `struct,classes-and-functions.md`. See `gaps/A4.md`.

```vetra
$fn:"conformable_chain"($mat[f32, 64, 128] A, $mat[f32, 128, 32] B, $mat[f32, 32, 16] C) -> $mat[f32, 64, 16] {
    '''Static shapes are verified at compile time; a mismatch is E9102 before any code is generated.'''
    $ret (A @ B) @ C;                       # (64x128)(128x32) -> 64x32, then (64x32)(32x16) -> 64x16
}

$test: "tensor_operator_shapes" {
    $var: $vec[f64, 3] x <- $vec[f64, 3][1.0, 0.0, 0.0];
    $var: $vec[f64, 3] y <- $vec[f64, 3][0.0, 1.0, 0.0];
    $std::testing::assert_eq(x *@ y, 0.0);                       # orthogonal
    $std::testing::assert_eq(x %* y, $vec[f64, 3][0.0, 0.0, 1.0]);
    $var: $mat[f64, 3, 3] d <- x @@ y;                           # outer product
    $std::testing::assert_eq(d[0, 1], 1.0);
}
```






---

# 12. FIRST-CLASS ALGEBRAIC CONTAINERS (`$vec`, `$mat`, `$tensor`, `$poly`) & POLYNOMIAL CONVENTIONS

In addition to scalar arithmetic and matrix operators, Vetra defines native mathematical container types and polynomial algebra notations ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

| Container / Operator | Type Signature / Notation | Description & Algebraic Properties |
| :--- | :--- | :--- |
| **`$vec`** | `$vec[T, N]` (static) / `$vec[T]` (dynamic) | Rank-1 algebraic vector with 64-byte SIMD alignment; supports dot `*@`, cross `%*`, Hadamard `@*`, dyadic outer `@@`, norms, and prefix scans `+++`. |
| **`$mat`** | `$mat[T, R, C]` (static) / `$mat[T]` (dynamic) | Rank-2 algebraic matrix with strided layout; supports matrix multiply `@`, Hadamard `@*`, Frobenius inner `*@`, Kronecker `@@`, matrix power `**`, and eigensolvers `$eigval`/`$eigvec`. |
| **`$tensor`** | `$tensor[T, [Dims...]]` / `$tensor[T, Rank]` | Rank-$N$ tensor; supports multi-axis broadcasting `@*`, batch `@`, contraction `*@`, zero-memory diagonal view `$diagconv`, and Einstein summation `$einsum`. |
| **`$poly`** | `$poly[T, Deg]` / `$poly[T]` | Polynomial container represented over coefficient vector `$vec[T, Deg+1]`; supports Cauchy convolution `*`, Euclidean `divmod` (`/`, `%`), GCD `/*`, LCM `*/`, and calculus `$deriv`/`$integ`. |
| **`%*`** or **`$cross`** | Vector Cross Product | $\mathbf{u} \times \mathbf{v} \in \mathbb{R}^3$ (or 7D octonionic cross product $\mathbb{R}^7$). |
| **`/*`** (Polynomial) | Polynomial GCD | Greatest Common Divisor polynomial $P /* Q$ via Euclidean polynomial division algorithm. |
| **`*/`** (Polynomial) | Polynomial LCM | Least Common Multiple polynomial $P */ Q = (P \cdot Q) / (P /* Q)$. |
| **`$deriv`** / **`$integ`** | Formal Polynomial Calculus | Formal derivative $P'(x)$ and antiderivative $\int P(x) dx$ computed purely in coefficient space. |
| **`$roots`** | Polynomial Root Solver | Solves roots of $P(x)$ via companion matrix eigenvalues: `$eigval($companion(P))`. |
| **`P(A)`** | Matrix Polynomial Evaluation | Direct evaluation of polynomial on square matrix $A \in \$mat$ via Horner or Paterson-Stockmeyer algorithms. |

```vetra eol
# Vector cross product and dyadic outer product
$var: u <- $vec[f64, 3][1.0, 0.0, 0.0]
$var: v <- $vec[f64, 3][0.0, 1.0, 0.0]
$var: w_cross <- u %* v                            # [0.0, 0.0, 1.0]
$var: M_dyadic <- u @@ v                           # $mat[f64, 3, 3]

# Polynomial Cauchy product, GCD, and formal calculus
$var: p1 <- $poly[f64][2.0, -3.0, 1.0]             # x^2 - 3x + 2 = (x-1)(x-2)
$var: p2 <- $poly[f64][-1.0, 1.0]                  # x - 1
$var: p_gcd <- p1 /* p2                            # GCD yields x - 1
$var: p_lcm <- p1 */ p2                            # LCM yields x^2 - 3x + 2
$var: dp <- $deriv(p1)                             # 2x - 3
$var: rts <- $roots(p1)                            # [1.0, 2.0]

# Matrix functional calculus: P(A) on square matrix
$var: A <- $mat[f64, 2, 2][[1.0, 2.0], [3.0, 4.0]]
$var: poly_on_mat <- p1(A)                         # Evaluates A^2 - 3A + 2I -> $mat[f64, 2, 2]
```


---

# 13. STRICT NON-IDENTITY (`!==`), INCLUSIVE RANGES (`..=`), THREE-WAY COMPARISON (`<=>`) & COMPOUND-ASSIGNMENT MATRIX (`GAP-CONV-10`)

## 13.1 Strict Non-Identity (`!==`)
- **`!==`** is the exact logical complement of **`===`** (`a !== b` $\equiv$ `!(a === b)`), distinct from approximate inequality `!=` (`!(a == b)`):
  - **Bitwise exactness**: Returns `true` if `a` and `b` differ in any bit of their representation (including sign bit `-0.0 !== +0.0` or distinct `NaN` payloads), and `false` if and only if every bit matches.
  - **Floating-point `NaN` rule**: Two canonical quiet `NaN` values with identical bit patterns yield `NaN !== NaN` $\to$ `false` (whereas `NaN != NaN` yields `true` because `NaN == NaN` is `false`).
  - **Type rule**: Both operands must share an identical or comparable representation; mismatched incompatible types trigger `E1000`-range compile-time type error.

## 13.2 Inclusive & Half-Open Range Operators (`..`, `..=`)
Vetra provides two range-construction operators usable in `for` loops, slice indexing, `match` / `switch` case patterns, and `$std::core::Range` / `RangeInclusive` values:

| Operator | Syntax | Mathematical Interval | Type Produced | Empty Condition |
| :--- | :--- | :--- | :--- | :--- |
| **`..`** | `a..b` | $[a, b)$ (half-open, excludes `b`) | `Range[T]` | `a >= b` |
| **`..=`** | `a..=b` | $[a, b]$ (inclusive, includes `b`) | `RangeInclusive[T]` | `a > b` |
| **`..=`** (prefix) | `..=b` | $(-\infty, b]$ (inclusive upper bound) | `RangeToInclusive[T]` | Never (bounded at `T::MIN`) |

- **Formal Rules**:
  1. `a` and `b` must share an ordered integer or character type (`Ord` / `Step`); floating-point ranges in `for` loops are rejected (`E1000`-range) unless stepped explicitly via `$std::iter::linspace`.
  2. In slice indexing `buf[i..=j]`, if `j >= buf.len()` or `i > j + 1`, runtime bounds checking traps with an out-of-bounds panic (`E5000`-range / `IndexOutOfBounds`).
  3. In `match` / `switch` patterns, `0..=255` includes `255` and satisfies exhaustiveness checks for `uint8`.

## 13.3 Three-Way Comparison (`<=>`)
- **`<=>`** (spaceship operator) performs a single-pass three-way comparison between two operands of compatible ordered type `T`:
  - Returns `$std::core::Ordering` (`Ordering::Less` $= -1$, `Ordering::Equal` $= 0$, `Ordering::Greater` $= +1$) for total-ordered types (`$trait: Ord`).
  - For IEEE-754 floating-point types (`float16`..`float128`), `a <=> b` returns `Option[Ordering]` (`None` when either operand is `NaN`), or raises `E1000`-range if used where total `Ordering` is required without unwrapping.
  - **Exactness**: `<=>` uses exact value comparison (not epsilon-approximate `==`), except `-0.0 <=> +0.0` evaluates to `Ordering::Equal` per IEEE-754 total/partial order conventions (use `===` / `!==` to distinguish `-0.0` from `+0.0`).

## 13.4 Full Compound-Assignment Operator Matrix
Every binary arithmetic, scalar/buffer bitwise-shift, and tensor/algebraic operator has a corresponding compound-assignment form `lhs <op>= rhs`:

| Category | Compound Operators | Desugaring / Semantics | Constraints & Diagnostics |
| :--- | :--- | :--- | :--- |
| **Arithmetic** | `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `**=` | `lhs = lhs <op> rhs` (with single LHS evaluation) | Integer `//=`, `%=` by `0` trap; `/=` is true division (an integer target needs an explicit cast, e.g. `x <- (x / y) as i32`, and never traps on a zero divisor: `±inf`/`NaN` then fails the cast with `E1042`); overflow obeys `$overflow_checks` |
| **Bitwise Logic** | `&=`, `\|=`, `^=` | `lhs = lhs <bitop> rhs` | Integral, `bool`, or `$set` operands only (`E1000`-range otherwise) |
| **Scalar Shift & Rotate** | `<&s=`, `>&s=`, `<&r=`, `>&r=` | `lhs = lhs <shift_op> rhs` | Shift count $\ge$ bit-width masks/traps per profile |
| **Buffer Shift & Rotate** | `<<&s=`, `>>&s=`, `<<&r=`, `>>&r=` | In-place `$buf` / `$arr` element shift/rotate | Requires `$mut` buffer in `$vmem` (`E2000`-range if borrowed) |
| **Tensor / Matrix** | `@=`, `@*=`, `@@=` | In-place matmul (`@`), Hadamard (`@*`), Kronecker (`@@`) | `@=` requires conformable square/compatible shape (`E9001`/`E9102`) |

- **Formal Rules**:
  1. **Single Evaluation of LHS**: In `place_expr <op>= rhs`, `place_expr` (e.g., `arr[idx()]`) is evaluated **exactly once** before applying `<op>` and storing back.
  2. **Precedence & Associativity**: All compound-assignment operators sit at **Precedence Level 18** (lowest, alongside `<-` and `=`) with **Right-to-Left** associativity.
  3. **Borrow & Mutability**: `lhs` must be a mutable binding (`$var`, `&mut`, or non-`$const`); mutating a `$const` or immutably borrowed place triggers `E2000`-range borrow-checker failure.

```vetra fragment
$use: $std::core::Ordering;

$fn: "conv10_operator_showcase"(Arr[uint8:8] &mut buf, float64 a, float64 b) -> Ordering {
    # 1. Strict non-identity (!==) vs approximate inequality (!=)
    $var: bool bit_diff <- ((-0.0) !== (+0.0));     # true (sign bit differs)
    $var: bool approx_eq <- ((0.1 + 0.2) != 0.3);    # false (within epsilon)

    # 2. Inclusive range (..=) in loop, slice, and match
    $var: uint32 acc <- 0;
    for ($var: uint8 i in 1..=5) {                   # iterates 1, 2, 3, 4, 5
        acc += (i as uint32);
    }
    $var: &[uint8] sub <- buf[0..=3];                # 4-element inclusive slice

    # 3. Compound-assignment matrix (arithmetic + scalar/buffer shift)
    $var: uint32 mask <- 0b0000_1111;
    mask <&s= 4;                                     # 0b1111_0000
    mask >&r= 2;                                     # circular rotate right by 2
    mask *= 2;
    buf <<&s= 1;                                     # in-place buffer element shift left by 1

    # 4. Three-way comparison (<=>)
    $var: uint32 x <- 42;
    $var: uint32 y <- 99;
    $ret (x <=> y);                              # Ordering::Less
}
```

---

## 13.5 The Square-Bracket Operator `[...]`: Indexing, Slicing, Generic Arguments and Literals (R3-2, R3-3)

Owner decision R3-2: Vetra uses square brackets for generic arguments **and** for Python-style indexing and slicing; angle brackets are never generic delimiters (`<`, `>` stay the comparison operators). One bracket pair therefore plays four roles, selected by position (the complete parser rules, edge cases and the ambiguity diagnostic are normative in [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 10.4):

| Form | Role | Position | Example |
| :--- | :--- | :--- | :--- |
| `T[args]` | generic arguments | after a type / trait / alias / generic-function name; always in type position | `$list[T]`, `$mat[f64, 3, 3]`, `Result[T, E]`, `$arr[u8, 64]` |
| `v[i]`, `v[i, j]`, `v[.., k]` | indexing (multi-axis with commas, ellipsis `..`) | after a value expression | `xs[i]`, `M[r, c]`, `T[b, c, .., ..]` |
| `v[a:b]`, `v[:n]`, `v[a..b]`, `v[a..=b]` | slicing (colon form of the struct document Section 12.3, or the range operators of Section 13.2) | after a value expression | `buf[0:64]`, `xs[a..b]` |
| `[a, b, c]`, `[v; N]` | list / array literal | at the start of an expression | `[10, 20, 30]`, `[0u8; 64]` |

- **Precedence.** Indexing, slicing and generic-argument application are all level 1 of the table in Section 14.1 (postfix, left to right); they bind tighter than every unary and binary operator, so `-xs[i] ** 2` is `((-(xs[i])) ** 2)`.
- **Literals.** `[a, b, c]` is the element-list literal; `[value; N]` is the repeat literal and **the canonical way to define a fixed-size array at its declaration** (R3-3): `N` is a `$comptime` integer constant, `value` is copied `N` times for `Copy` types and produced once per slot by a `$fn` / `$lambda` for non-`Copy` types, `N = 0` is allowed, and the maximum size is the target's maximum object size. Full semantics and edge cases: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Section 6.7.
- **Comparison chains are unaffected.** Because `<` / `>` are no longer bracket candidates, `a < b > c` has only the comparison reading (and is rejected as a chained comparison, Section 3.3c); `$list[$list[i32]]` closes with `]]`, never `>>`.

```vetra
$var: $list[i32] xs <- [3, 1, 4, 1, 5];                 # type position: generic argument; value position: literal
$var: i32 a <- xs[0];                                   # index
$var: $list[i32] mid <- xs[1:4];                        # slice
Arr[uint8:16] iv <- [0u8; 16];                          # repeat literal
$var: bool ok <- xs[0] < xs[1] && xs[2] > xs[3];        # < and > are only comparisons
```

# 14. OPERATOR PRECEDENCE, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 14.1 Unified Operator Precedence & Associativity Table (Highest to Lowest)

| Precedence | Operators | Category | Associativity |
| :---: | :--- | :--- | :---: |
| **1** | `::`, `.`, `()`, `[]`, `?`, postfix `++`, postfix `--` | Scope, member, call, index, error-propagate, postfix inc/dec | Left-to-Right |
| **2** | prefix `++`, prefix `--`, `!`, `~`, `-`, `+`, `*{var}`, `&{var}`, `+++`, `---`, `$await` | Unary, prefix-scan and await operators | Right-to-Left |
| **3** | `as` | Explicit conversion (`expr as T`) | Left-to-Right |
| **4** | `**` | Exponentiation | Right-to-Left |
| **5** | `*`, `/`, `//`, `%`, `*/`, `/*`, `@`, `@*`, `@@`, `*@`, `%*` | Multiplicative, LCM/GCF, & Tensor/Vector products | Left-to-Right |
| **6** | `+`, `-` | Additive | Left-to-Right |
| **7** | `<&s`, `>&s`, `<&r`, `>&r`, `<<&s`, `>>&s`, `<<&r`, `>>&r` | Scalar & in-buffer bit/element shifts & rotates | Left-to-Right |
| **8** | `>>\|` | Pipeline data forwarding | Left-to-Right |
| **9** | `\|>`, `\|\|>` | Serial & parallel superscalar pipeline stages | Left-to-Right |
| **10** | `<`, `<<`, `<<<`, `>`, `>>`, `>>>`, `<=`, `<==`, `>=`, `>==`, `<=>` | Relational, multi-scale & three-way comparisons (`<=>` and the multi-scale operators are non-associative) | Left-to-Right |
| **11** | `==`, `===`, `!=`, `!==` | Similarity, bitwise identity, & non-identity | Left-to-Right |
| **12** | `&` | Bitwise AND / Set intersection | Left-to-Right |
| **13** | `^` | Bitwise XOR / Set symmetric difference | Left-to-Right |
| **14** | `\|` | Bitwise OR / Set union | Left-to-Right |
| **15** | `&&` | Logical short-circuit AND | Left-to-Right |
| **16** | `^^` | Logical XOR | Left-to-Right |
| **17** | `\|\|` | Logical short-circuit OR | Left-to-Right |
| **18** | `cond ? a : b` | Conditional (ternary) expression | Right-to-Left |
| **19** | `..`, `..=`, `~>` | Half-open/inclusive ranges & async routine spawn | Right-to-Left |
| **20** | `<-`, `=`, `<--`, `<---`, `->`, `-->`, `--->`, `<-=>`, `<=->`, `<==>`, `<&->`, `<-&>`, `<&>`, `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `**=`, `&=`, `\|=`, `^=`, `<&s=`, `>&s=`, `<&r=`, `>&r=`, `<<&s=`, `>>&s=`, `<<&r=`, `>>&r=`, `@=`, `@*=`, `@@=`, `:=` | Assignments, compound assignments, pointer/ref bindings, work-steal, walrus binding | Right-to-Left |

> **Decided (owner, 2026-12-04)**: level **3** (`as`) stands below the unary operators of level 2, so `-x as T`, `~x as T`, `!x as T`, `*r as T` and `&x as T` apply the operator first. `compl` and `mvc` read it this way.
>
> **PENDING CONVENTION (R2-A4-05)**: levels **18** (ternary) and the `$await` / prefix `++ --` placement at level **2**, the `:=` placement at level **20**, and the unary-above-`**` consequence (`-2 ** 2 == 4`) are *proposed*. The conventions define the operators (`as` in `datatypes,buffers,registers-and-containers.md`; ternary and `:=` in `conditional,control-and-loops.md`) but not their precedence. The remaining levels are unchanged from the earlier table (former level 18 became 20, former 17 became 19). See `gaps/A4.md`.

Notes that follow from the table:
1. **Bitwise operators versus comparison**: `&`, `^`, `|` (levels 12-14) are *below* `==` (11) and the relational operators (10), exactly as in C/C++/Java. Therefore `x & mask == 0` parses as `x & (mask == 0)`; write `(x & mask) == 0`. Python and Rust bind bitwise operators tighter than comparison; this is a migration trap from those languages.
2. **Shift versus addition**: `a + b <&s 2` is `(a + b) <&s 2` and `a <&s 2 + 1` is `a <&s (2 + 1)` (shifts bind looser than `+`), as in C.
3. **Pipes versus comparison**: pipes (levels 8-9) bind tighter than comparison (10-11), so `a |> f == b` is `(a |> f) == b`. Parenthesise stage lists that contain comparisons.
4. **`~>` is low**: `~> f(x) + 1` is `~> (f(x) + 1)`; to spawn only the call and then use its result write `$await (~> f(x)) + 1`.
5. **Assignment is an expression** with the value of the stored result, right associative: `a <- b <- 0` sets both.
6. **Ternary nests to the right**: `a ? b : c ? d : e` is `a ? b : (c ? d : e)`.
7. **`$lambda` is a primary expression with a greedy body**: `$lambda{$name}(*args, **kwargs)?: body` (R3-4, [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 30.1) behaves like a primary expression whose body extends to the end of the logical line or to the first `,` / `)` / `]` / `}` at depth 0, so it ranks below every operator in the table (it never appears as an operand without parentheses). `[` after a name is generic arguments or an index per Section 13.5.

Golden precedence tests (each line: source, then the fully parenthesised parse that the compiler must produce with `vetra check --dump-ast=parens`):

| Source | Required parse |
| :--- | :--- |
| `a + b * c` | `(a + (b * c))` |
| `a ** b ** c` | `(a ** (b ** c))` |
| `-a ** b` | `((-a) ** b)` |
| `a as u8 + b` | `((a as u8) + b)` |
| `A @ B + C` | `((A @ B) + C)` |
| `x <<< y && z >== 0` | `((x <<< y) && (z >== 0))` |
| `a & b == c` | `(a & (b == c))` |
| `a <&s 2 + 1` | `(a <&s (2 + 1))` |
| `c ? x : y <- 5` | `((c ? x : y) <- 5)`, then rejected: a ternary is not an lvalue (`E1000`-range) |
| `a ~> f` / `~> f(x) + 1` | `(a ~> f)` / `(~> (f(x) + 1))` |
| `0..n + 1` | `(0..(n + 1))` |

## 14.2 Cross-Language Operator Inventory & Pitfalls

### a. Token meaning differences
| Feature / Token | Vetra Meaning | C / C++ / Rust / Java Meaning | Python Meaning |
| :--- | :--- | :--- | :--- |
| `<<` / `>>` | Way Lesser (`< b/10`) / Way Greater (`> b*10`) | Bitwise shift left / right | Bitwise shift left / right |
| `<&s` / `>&s` | Scalar bitwise shift left / right | N/A (`<<` / `>>`) | N/A (`<<` / `>>`) |
| `>>>` | Exponentially way greater | Java: unsigned right shift; JS same | N/A |
| `/*` / `*/` | GCF (GCD) / LCM (or Poly GCD / LCM) | Block comment delimiters (`/* ... */`) | N/A |
| `#` | Line comment | Preprocessor directive (C/C++) | Line comment |
| `/? ... ?/` | Block comment (non-nesting, may span lines) | No meaning (`/` then `?` operator in Rust-style code) | N/A (Python has no block comment) |
| `==` vs `===` | Approximate (`\|a-b\| <= eps`) vs Bitwise exact | `==` is exact (C/C++/Rust/Java) | `==` value vs `is` identity |
| `//` | Floor division only (never a comment) | Line comment (C/C++/Rust/Java) | Floor division |
| `%` | Floored remainder (sign of divisor) | sign of dividend | floored remainder |
| `@` | Matrix multiplication (`$matmul`) | N/A (Java annotation) | Matrix multiplication (`__matmul__`) |
| `^` | Bitwise XOR (set symmetric difference) | C/C++/Java/Rust bitwise XOR; Rust `^` also on `bool` | bitwise XOR |
| `^^` | Logical XOR (both sides evaluated) | none (C++ `!=` on bools) | none |
| `!` | Logical NOT | C/C++/Java/Rust logical NOT (Rust: also bitwise NOT on integers) | none (`not`) |
| `~` | Bitwise NOT | same in C/C++/Java; Rust `!` | bitwise NOT |
| `->` | Right single assignment (`expr -> var`) | C/C++ member access via pointer; Rust return type; Java lambda | return annotation |
| `<-` | Assignment / channel send & receive | Rust `<-` placement-in (removed); Go channel op | none |
| `?` | Postfix error propagation (and ternary `? :` with an operand) | C ternary `? :`; Rust postfix `?` | none (ternary is `x if c else y`) |
| `..` / `..=` | Half-open / inclusive range | Rust ranges; Python `range()`; C++20 `std::ranges::iota_view` | `range(a, b)` |
| `&` / `*` prefix | `&{var}` address-of / `*{var}` dereference | C/C++/Rust address-of and dereference | none |

### b. Complete operator inventory of the five upstream languages
| Upstream operator / construct | Language | Status in Vetra |
| :--- | :--- | :--- |
| `+ - * / %` | C C++ Java Python Rust | `+ - * / %` (`/` is exact/float division, `%` floored) |
| `//`, `**` | Python | `//`, `**` |
| `pow`/`powi`/`Math.pow` | all | `**` |
| `& \| ^ ~ << >>` | C C++ Java Rust | `& \| ^ ~` and `<&s >&s` (shifts renamed) |
| `>>>` (unsigned shift) | Java | not provided: cast to unsigned then `>&s` |
| `rotl`/`rotr` | C++ Rust | `<&r`, `>&r` operators |
| `&& \|\| !` | C C++ Java Rust | same |
| `and or not` | Python | not provided (use `&& \|\| !`) |
| `^^` | - | Vetra-specific logical XOR |
| `== != < <= > >=` | all | `==` approximate; exact forms `===`, `!==`; `>=`/`<=` approximate-or-order, `>==`/`<==` exact-or-order |
| `<=>` | C++20 | `<=>` |
| `is` / `is not` | Python | `===` / `!==` on references (address identity) |
| `in` / `not in` | Python | `.contains(x)` / `!c.contains(x)`; `in` is the for-loop binder only |
| `instanceof` | Java | `$typeid`, `$dyn_cast[T]` (needs `$rtti: true`) |
| `sizeof`, `alignof` | C C++ | `size_of[T]()`, `align_of[T]()` ([`std-mem-library.md`](../std/core/std-mem-library.md)) |
| `typeof`, `decltype` | C23 C++ | `$typeof` forms are not defined; use `type_name_of[T]()` and inference (`$var: x <- e;`) |
| `(T)x`, `static_cast`, `x as T`, `int(x)` | C C++ Rust Python | `x as T` (explicit, checked at compile time for losslessness), `$static_cast[T]`, `checked_cast`, `saturating_cast`, `wrapping_cast` |
| `a ? b : c`, `b if a else c` | C C++ Java / Python | `(a) ? b : c` |
| `,` (comma operator) | C C++ | not provided (use blocks or tuples) |
| `.` `->` member access | C C++ Java Rust Python | `.` only (auto-deref); `->` is assignment |
| `.*`, `->*` | C++ | not provided |
| `::` | C++ Rust | `::` |
| `new`, `delete`, `malloc/free` | C C++ | not provided: allocation is container/`$vmem` owned |
| `throw`, `try/catch` | C++ Java Python | `Result[T, E]` + `?` and `$try` forms of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) |
| `await`, `co_await` | Python Rust C++20 | `$await` (prefix, level 2) |
| `*args`, `**kwargs`, spread `...` | Python JS | variadics are defined in [`struct,classes-and-functions.md`](struct,classes-and-functions.md) |
| `:=` | Python | `:=` (see [`conditional,control-and-loops.md`](conditional,control-and-loops.md)) |
| `x++`, `++x` | C C++ Java | `x++`, `++x` (statement or expression) |
| `@` | Python | `@` matmul (decorators are `$@`) |
| `?` | Rust | `?` |
| `&mut`, `&` borrow | Rust | `&mut`, `&` as in `struct,classes-and-functions.md`; address-of is `&{var}` |
| `..`, `..=` | Rust | `..`, `..=` |
| `\|>` | F#, Elixir, Rust pipe proposals | `\|>` serial pipeline stage (hardware latch), not function application sugar |

## 14.3 Edge Cases & Evaluation Rules
1. **Short-Circuiting**: `&&` and `||` strictly short-circuit left-to-right; `^^` (logical XOR) always evaluates both operands.
2. **Division & Modulo by Zero**: Integer `//` and `%` with divisor `0` trigger `$panic` (or hardware `#DE` trap); IEEE-754 float division by `0.0` yields `±Inf` or `NaN` per IEEE-754-2019.
3. **NaN under `==` vs `===`**: For floating-point `NaN`, `NaN == x` is `false` (including `NaN == NaN`); `NaN === NaN` compares raw bit patterns (same canonical quiet NaN bits yield `true`).
4. **Shift Count Bounds**: Scalar shifts `<&s` / `>&s` by `>= bit_width` mask or trap per safe-arithmetic profile (`$overflow_checks: true` in `$dev` traps; wrapping in `$release`).
5. **No C-Style Comments**: Because `/*` and `*/` are the GCF/LCM operators and `//` is floor division, Vetra has no C/Java/Rust-style comments. Single-line comments use `#`; multi-line (block, non-nesting) comments use `/? ... ?/`; documentation uses triple-quoted docstrings (`'''...'''` / `"""..."""`). `/?` always starts a block comment outside strings (lexer maximal munch); an unterminated block comment is `E0812`. See Sections 9.1 and 9.2.
6. **Three-Way Comparison (`<=>`) on Floats & Chaining**: `<=>` is non-associative/non-chainable (`a <=> b <=> c` is a compile-time `E0001`-range syntax/type error); for IEEE-754 floats, `NaN <=> x` yields `Option::None` (use `.unwrap()` or `match` rather than assuming total order).
7. **Inclusive Range (`..=`) Bounds**: For unsigned integers, `0u8..=255u8` is valid and iterates all 256 values without overflow; reversed bounds (`5..=1`) produce an empty range (0 iterations).
8. **Compound-Assignment Single Evaluation**: In `a[f()] += 1`, `f()` is invoked once; if `a` is a `$const` or immutably borrowed, compilation fails with `E2000`-range borrow-checker error.
9. **Operator Evaluation Order**: operands are evaluated left to right in all binary operators except right-associative ones (`**`, assignment, ternary), where the *selected* branch/operand order is: ternary condition first, then only the chosen arm; `**` evaluates base then exponent; assignment evaluates the right-hand side before the store (Section 5.3).
10. **Overflow in Constant Expressions**: a `$const` / `$comptime` expression that overflows is a compile-time error regardless of `$overflow_checks` (the profile only governs runtime code).
11. **Unicode and Lexing**: operators are ASCII-only. `×`, `÷`, `≤`, `≥`, `≠` are lexical errors (`E0001`-range) rather than aliases.

## 14.4 Testing & Cross-Links
- **Testing**: Golden-test the precedence table above with `vetra check --dump-ast=parens`; edge cases (`0` divisor, `NaN`, `INT_MIN // -1`, `-7 // 2 == -4`, `-7 % 2 == 1`, `-2 ** 2 == 4`, shift count equal to width); property test `a == (a // b) * b + a % b` for random `i64` pairs with `b != 0` and not `(MIN, -1)`; fuzz the lexer with `/?`, `?/`, `//`, `/*`, `*/` adjacency (`vetra fuzz` target `lex_comment_operator_boundary`).
- **Benchmarks**: `$bench:` `prefix_scan_i64_1m`, `shift_rotate_u64`, `approx_eq_f64` (the tolerance compare must stay within 2x of a plain compare thanks to branchless `|a-b| <= max(rel*max(|a|,|b|), abs)`), `matmul_f32_512` ([`tensor-engine.md`](../engines/tensor-engine.md)).
- **Cross-Links**:
  - Control-flow & `match` operators: [`conditional,control-and-loops.md`](conditional,control-and-loops.md)
  - Exhaustive constants & literals: [`containers-and-constants.md`](containers-and-constants.md)
  - Full operations reference: [`operations.md`](operations.md)
  - Casting and numeric conversion library: [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md)
  - Math library (checked/wrapping/saturating, `is_close`, bit utilities): [`std-math-library.md`](../std/math/std-math-library.md)
  - Error registry (E0001-E0999 lexical, E9000-E9199 tensor): [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype layout.** `$cmplx`, `$byte`, `$frac`, `$decimal`, `$str` and `$stack` are specified by [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md) and [`stack-container-and-operations.md`](stack-container-and-operations.md); summary of layout and dynamic allocation rules (empty never allocates, geometric growth, owned vs borrowed, `$vmem` elastic and SoA storage) in `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9. Where this file omits or differs, those files win until the owner decides.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

---

# 15. CLOSED LEXICAL AND STATEMENT GRAMMAR (OWNER ITEM 11, 2026-11-21): COMPOUND ASSIGNMENT, RESERVED BOOLEANS, THE CLOSED LITERAL SUFFIX TABLE, FIELD SEPARATORS, CLOSED FORMS

This section is add-only and **normative**; where it differs from an earlier section the later text wins (it narrows, it never widens). Every rule below is checked by the front end (`platform/vdk/frontend`), the L1 compiler (levels that have the construct) and the tools of `tests/platform/vdk/frontend`; the machine-readable form of 15.3 is `platform/vdk/frontend/lexer/suffix_spec.table` (the closed table is generated from it, nothing else defines a suffix).

## 15.1 Compound assignment and increment: exactly `a <- a OP b;`

The compound assignment operators are a **closed set of 20**, each defined **exactly** as the plain assignment of the binary operator on the same place:

| compound | is exactly | compound | is exactly |
| :--- | :--- | :--- | :--- |
| `a += b;` | `a <- a + b;` | `a <&s= b;` | `a <- a <&s b;` |
| `a -= b;` | `a <- a - b;` | `a <<&s= b;` | `a <- a <<&s b;` |
| `a *= b;` | `a <- a * b;` | `a >&s= b;` | `a <- a >&s b;` |
| `a /= b;` | `a <- a / b;` | `a >>&s= b;` | `a <- a >>&s b;` |
| `a %= b;` | `a <- a % b;` | `a <&r= b;` | `a <- a <&r b;` |
| `a **= b;` | `a <- a ** b;` | `a <<&r= b;` | `a <- a <<&r b;` |
| `a //= b;` | `a <- a // b;` | `a >&r= b;` | `a <- a >&r b;` |
| `a \|= b;` | `a <- a \| b;` | `a >>&r= b;` | `a <- a >>&r b;` |
| `a \|\|= b;` | `a <- a \|\| b;` | `a ^= b;` | `a <- a ^ b;` |
| `a &= b;` | `a <- a & b;` | `a ^^= b;` | `a <- a ^^ b;` |
| `a &&= b;` | `a <- a && b;` | | |

`a++;` is exactly `a <- a + 1;` and `a--;` is exactly `a <- a - 1;`. The two are **statements** (a postfix `++` or `--` directly before the `;`); there is no prefix form, no value form (`b <- a++` is a syntax error) and no `a ++ b` form (the accumulator reading of 2.1 is not part of the closed statement grammar).

Rules (all binding on every tool that reads source):
1. **Right operand is the whole right side.** `a *= b + c;` is `a <- a * (b + c);` (the compound operator has the precedence of `<-`, 14.1 level 18, so the right side is one full expression).
2. **Same meaning, same bytes.** A tool must treat the compound statement as a rewriting to the `<-` form, not as a new construct: type rules, overflow policy, short-circuit behaviour of `&&=`/`||=` (the right operand is not evaluated when `a <- a && b` would not evaluate it), traps and diagnostics are those of `a <- a OP b;`. For a scalar variable target the VBF produced for `x OP= e;` is **byte identical** to the VBF produced for `x <- x OP e;`; for a place target (`xs[i]`, `p.f`) the compound form computes the address once (rule 3) and its VBF is the single-evaluation form, which is equal in behaviour to the double-evaluating text and may be smaller (the converter does not merge the two address computations of the plain form) (the front end converter, the L1 compiler ladder and the lowering all share this test: `x += 1` against `x <- x + 1`, both through the `$lang` ladder, with the same `$overflow_checks` setting).
3. **The place is evaluated once.** For a name, a field of a name (`s.f`) or an index or slice of a place (`xs[i]`, `m[r, c]`, `p.items[k]`) the address operands (the index expressions, the field path, every call inside the place) are evaluated **exactly once**, left to right, before the old value is read and before the right operand is evaluated; the old value is read once; the store goes to the same address. Equivalent rewriting for a place with an effect: `xs[f()] += g();` is `$let: t <- f(); xs[t] <- xs[t] + g();` with `t` a hidden temporary that is not visible to the program. For a place without an effect (names, constant or name indexes, field paths) the two readings coincide and rule 2 gives the byte identity test.
4. **Operator availability is that of the binary operator.** `a OP= b` is accepted exactly when `a OP b` is accepted for those operand types (`&&=`, `||=`, `^^=` need `bool`; `<<&s=` and its three siblings need a `$mut` buffer; `//=` and `%=` trap on a zero divisor for integers). There is no `a ++= b`, no `@=`, `@*=` or `@@=` in the closed set of this item: the tensor compounds of 13.4 keep their own section and are not part of the byte identity guarantee until the tensor operators are lowered.
5. **Lexing.** Each compound operator is one token (longest match): `<<&s=` is never `<<` `&s=`, `||=` is never `||` `=`, `**=` is never `**` `=`; `a ** = b` (space) is a syntax error. `++` and `--` are the two character tokens (`+++` and `---` stay the prefix scans of 2.2: the lexer reads `+++` as `++` followed by `+` only in the statement position `a++ +b` which is a syntax error, so write `a++;`).
6. **Targets.** The target is an lvalue (14.1): a name, `place.field`, `place[index]`, `place[a:b]` of a mutable buffer, `*p`. A literal, a call result, a ternary or an immutable binding is rejected (`E1000`-range or `E2000`-range as for `<-`).

Closed grammar: `assign_stmt := place assign_op expr ";"`, `incdec_stmt := place ("++" | "--") ";"`, `assign_op := "<-" | "=" | the 20 operators above`; the legacy aliases of 5.1 (`<--`, `-->`, ...) are not compound operators.

## 15.2 `true` and `false`: reserved words

`true` (the `bool` value 1) and `false` (the `bool` value 0) are **reserved words**; so are `$true` and `$false`. They cannot be declared as any name: a variable, constant, parameter, field, function, type, enum variant, label, import alias, macro or loop counter named `true` or `false` is a syntax error (`a keyword is not a name`), and so is `r#true` only when it would declare (`r#true` as a plain reference to an outer identifier stays legal for FFI names). `1b` and `0b` are the boolean literals of 15.3 and are equal to `true` and `false`.

## 15.3 The CLOSED literal suffix table

A numeric literal is a **body** followed by **at most one suffix**. The suffix is the maximal run of identifier characters (`A-Z a-z 0-9 _`) that follows the body with no whitespace; it must be **exactly one spelling of this table**. Matching is **strict**: exact spelling, **case sensitive** (no case folding of any kind), **type sensitive** (a spelling is legal only on the body kinds listed for its class), and by the **longest token rule**: the run is taken as a whole and is looked up as a whole, never split (`12ms` is the suffix `ms`, not `m` then `s`; `5usize` is `usize`, not `u` then `size`; `1u8u8` is the run `u8u8` and is an error). A run that is not in the table, or is legal only on other body kinds, is a **lexical error** (`E0001`-range, message `unknown numeric suffix`); there is no recovery and no warning mode. A suffix is never an identifier: `5 ms` is a literal followed by a name.

**Bodies.** `dec` decimal integer (`1_000`), `flt` decimal float (`2.5`, `1e-3`, `6.0`), `bin`, `oct`, `hex` radix integers, `hflt` hexadecimal float (`0x1.8p1`), `frac` the fraction body `digits D digits` (`2D3`). In a `hex` literal every hex digit belongs to the body, so a suffix there cannot begin with `a-f` or `A-F`: only the `u` and `I` families are legal on `hex`. `bin` bodies take `0 1 _` and `oct` bodies `0-7 _`; a digit outside the radix ends the body and the rest is the suffix run (`0b12`: suffix `2`, error).

**Classes** (`bodies` = legal body kinds):

| class | spellings | meaning | bodies |
| :--- | :--- | :--- | :--- |
| uint | `u` = `uint32`; `u4 u8 u16 u32 u64 u128 u256 u512 u1k u2k u4k u8k u16k` = `uint{n}`; `usize` | unsigned dtype of that width; range checked (`ERR_CONST_OVERFLOW`) | dec bin oct hex |
| int | `I` = `int32`; `I4 I8 I16 I32 I64 I128 I256 I512 I1k I2k I4k I8k` = `int{n}`; `Isize` | signed dtype; `-5I8` is unary minus on `5I8` with the `-(2^(W-1))` special case of 2.7 | dec bin oct hex |
| float | `f` = `float32`; `f16 f32 f64 f128 f256 f512 f1k f2k f4k f8k f16k` = `float{n}`; `f4`, `f8` (the micro-float formats of datatypes 1.3: the plain `f4`/`f8` need a default format, GAP OQ-F1 below) and the explicit `f4e2m1 f8e3m4 f8e4m3` = `float4-2e1m`, `float8-3e4m`, `float8-4e3m` (digit after `f` is the width, then `e` exponent bits, `m` mantissa bits) | float of that format, correctly rounded; an integer body is converted exactly | dec flt hflt |
| imaginary | `i`, `j` | imaginary literal (1.4); `1i` and `1j` equal | dec flt |
| fraction | none (the `D` of the body) | `a D b` is the exact `$frac` constant a/b; `b = 0` is a lexical error | frac |
| bool | `b` | `0b` is `false`, `1b` is `true` (body exactly `0` or `1`) | dec |
| byte | `B` | `$byte` value, 0 to 255 | dec |
| char | `c` = ascii `char8` code point 0 to 127; `c8` = `char8` (UTF-8 code unit 0 to 255), `c16`, `c32` = `char16`, `char32` code point | character constant built from the integer | dec bin oct |
| string | `S` | the `str` constant that holds the canonical decimal text of the number (`42S` is `"42"`, `1.50S` is `"1.50"`; the source spelling without `_`) | dec flt |
| container | `Mat`, `Vec`, `Tn` | **not numeric suffixes**: a postfix on a bracket list literal with no space (`[[1, 2], [3, 4]]Mat`, `[1, 2, 3]Vec`, `[[[1]]]Tn`) selecting `$mat`, `$vec`, `$tensor`; a number followed by them is an error | list literal |
| identity | `Iden{n}`, `Iden{n, m, ...}` | **not a suffix**: a literal form (`Iden` immediately followed by `{`), the identity matrix (two extents) or tensor (more); extents are positive integer literals or `$const` names; `Iden{n}` is the `n` by `n` identity; replaces the `I{n, n}` spelling of the item (which now means nothing) | primary expression |
| unit | see the unit families below | the exact decimal value scaled to the family base unit (`scale` column of the table), kept as an unevaluated number of that family: it coerces to a float or integer destination by the usual literal rules (an integer destination needs an exactly integral scaled value, else `ERR_CONST_OVERFLOW`); mixing families (`1ms + 1Km`) is a type error | dec flt |

**Unit families.** One spelling per unit, written once. An SI family takes the **SI prefix set** `P`: `y`(1e-24) `z`(1e-21) `a`(1e-18) `f`(1e-15) `p`(1e-12) `n`(1e-9) `u`(1e-6, micro) `m`(1e-3) `K`(1e3, kilo) `M`(1e6) `G`(1e9) `T`(1e12) `P`(1e15) `E`(1e18) `Z`(1e21) `Y`(1e24), written directly before the unit spelling (`ms`, `Ms`, `ns`, `us`, `Ys`, `Kg`, `MJ`, `uV`, `GHz`); there is no `c`, `d`, `da`, `h` prefix except the two rows `cmts` and `dmts` below, and the kilo prefix is always the capital `K`. Kilometre is `Km` (not `Kmts`).

| family (base unit) | spellings (`P*x` = every prefix of `P` followed by `x`) | other units (scale to the base) |
| :--- | :--- | :--- |
| time (s) | `P*s` (`ys ... ms ... Ys`) | `Min` 60, `Hr` 3600, `Day` 86400, `Wk` 604800 |
| distance (mts) | `mts`, `ymts zmts amts fmts pmts nmts umts mmts cmts dmts`, `Mmts Gmts Tmts Pmts Emts Zmts Ymts` | `Km` 1000, `Ml` (mile) 1609.344, `Yd` 0.9144, `Ft` 0.3048, `In` 0.0254, `Nmi` 1852, `Au` 149597870700, `Ly` 9460730472580800, `Pc` 30856775814913673 |
| mass (g) | `P*g` (`Kg` is kilogram) | `Lb` 453.59237, `Oz` 28.349523125, `Ton` 1e6 |
| energy (J) | `P*J` | `Ev` 1.602176634e-19, `KEv MEv GEv TEv` (10^3 .. 10^12 `Ev`), `Cal` 4.184, `Kcal` 4184, `Wh` 3600, `KWh MWh GWh` |
| power (W) | `P*W` | `Hp` 745.69987158227022 |
| force (N) | `P*N` | `Lbf` 4.4482216152605 |
| pressure (Pa) | `P*Pa` | `Bar` 1e5, `mBar` 100, `Atm` 101325, `Psi` 6894.757293168361, `Torr` 133.32236842105263 |
| frequency (Hz) | `P*Hz` | `Rpm` 1/60 |
| voltage (V), current (A), charge (C), capacitance (Fd), resistance (Ohm), inductance (Hn), magnetic flux (Wb), flux density (Tsl), conductance (Sie), amount (mol), luminous intensity (cdl; **candela is `cdl`, never `c`**), luminous flux (Lm), illuminance (Lx), activity (Bq), dose (Gy, Sv), catalytic activity (Kat), volume (L) | `P*V`, `P*A`, `P*C`, `P*Fd`, `P*Ohm`, `P*Hn`, `P*Wb`, `P*Tsl`, `P*Sie`, `P*mol`, `P*cdl`, `P*Lm`, `P*Lx`, `P*Bq`, `P*Gy`, `P*Sv`, `P*Kat`, `P*L` | `Gal` (US gallon) 3.785411784 L |
| temperature (K) | `K`, `yK zK aK fK pK nK uK mK` | `Cel` (offset 273.15), `Fah` (offset, scale 5/9): affine, legal on `dec flt` and not combinable with `+`/`-` of other families without `$convert` |
| angle (rad) | `rad`, `mrad urad nrad`, `deg` (pi/180), `turn` (2 pi), `Grad` (pi/200) | |
| size, bytes (B) | `B` (also the `$byte` of the class above), `KB MB GB TB PB EB ZB YB` (powers of 1000), `KiB MiB GiB TiB PiB EiB ZiB YiB` (powers of 1024) | |
| size, bits (bit) | `bit`, `Kbit Mbit Gbit Tbit Pbit Ebit Zbit Ybit`, `Kibit Mibit Gibit Tibit Pibit Eibit Zibit Yibit` | |

The expanded closed table is `suffix_spec.table` expanded by `gen_suffixes.sh` into `suffix.table` (spelling, class, bodies, family, scale) and the generated lookup `lexer/suffixes.vtra`; the generator fails on a duplicate spelling, so the table is unambiguous by construction. Anything not derivable from the rows above is not a suffix.

**Clashes and the rule that resolves each** (case-sensitivity and whole-run lookup resolve all but the three marked rules):
- `u` (uint32) / `us` (microseconds) / `u8` / `usize` / `umts` / `uV` ...: distinct whole runs; `u` alone is `uint32`.
- `I` (int32) / `i` (imaginary) / `Iden`: case; `Iden` is not a numeric suffix. `i8`, `i64`, `isize`, `u` with uppercase (`U8`) and every other unlisted spelling are errors; **migration**: the old signed spellings `i8 i16 i32 i64 i128 isize` became `I8 I16 I32 I64 I128 Isize` (the unsigned `u..` spellings and `f32 f64` are unchanged).
- `J` (joule) / `j` (imaginary): case.
- `s` (second) / `S` (string): case. `D` (fraction) / `d`: `d` alone is not a suffix (deci exists only as `dmts`; the day is `Day`).
- `b` (bool) / `0b` binary prefix (**rule A**): `0b` followed by `0`, `1` or `_` and a binary digit is the radix prefix (`0b101`); otherwise `0b` is the boolean `false`; `1b` is `true`; `2b`, `10b`, `0b2` and `0bu8` are errors. A digit after the prefix always makes it binary (`0b1` is binary one, write `1b` for true).
- `B` (byte) / `KB`.. (kilobytes): whole run. In a `hex` literal `B` is a digit (`0x1B`); there is no `B` suffix on `hex`.
- `D` / hex digit `D`: in a `hex` literal `D` is a digit; elsewhere `digits D digit` is the fraction and a `D` that does not sit between digits is an error (**rule B**).
- `e` / `E` (exponent) and exa/`E`-prefixed units: an `e` or `E` followed by digits or a sign and digits is the exponent of a float body; `1E` alone is an error (no unit is spelled `E`; `Es` is exaseconds).
- `f` (float32) / `fs` (femtoseconds) / `fmts` / `fJ` ... / `f16`: whole run; a hex float literal ends its body at the exponent digits after `p` (`0x1p3f32`).
- `c` (ascii char) / `cmts` (centimetres) / `cdl` (candela) / `c8`: whole run (candela is `cdl` so that `c` is only the char).
- `m`, `M`, `T`, `V`, `A`, `K` alone: `m` and `M` and `T` are **not** suffixes (prefix only: `ms`, `Ms`, `Ts`; matrix is `Mat`, tensor is `Tn`, minute is `Min`); `V` is volt (vector is `Vec`); `A` is ampere; `K` is kelvin and never kilo; kilo is `K` only **in front of** a unit.
- `Ml` (mile) / `ML` (megalitre) / `mL` (millilitre) / `ml` (not defined): case; a mistyped case is a lexical error, never silently another unit.
- `Min` (minute) / `Mmts`: whole run; `Ms` (mega-seconds) / `ms` / `MS`: `MS` is not defined.
- `as` (attoseconds) is the keyword `as` only when it stands as a word: `1as` is a literal with the suffix `as`; `1 as x` is a cast; no literal-adjacent keyword reading exists.
- `P` (peta) / `p` (pico) / `Pa` / `Ps` / `ps` / `pc`: whole run, case.
- **rule C (value scale types)**: `Cel` and `Fah` are affine; every other unit is linear.

**Open question for the owner (recorded in `docs/.vetra/platform/vdk/frontend/GAPS.md`)**: OQ-F1: the plain suffixes `f4` and `f8` name a width with two or three formats (`float8-3e4m`, `float8-4e3m`): the lexer accepts them, the compilers reject them with `float format needs an explicit variant (f8e3m4 or f8e4m3)` until the owner picks a default. OQ-F2: the item text lists `KiB MiB ...` under *bits* and `KB MB ...` under *bytes*; the IEC meaning of `KiB` is bytes (1024), so this table makes both families byte sizes and spells bits `bit`, `Kibit` ...; confirm. OQ-F3: the typed result of a unit literal (quantity dtype versus a scaled `float64`/integer) is given above as an unevaluated family-tagged exact number; a first-class quantity dtype is not defined.

Examples that must lex (positive) and must not (negative; each is a case of the front end negative suite): positive `5u`, `5u8`, `5I64`, `255B`, `1b`, `0b`, `0b101`, `2D3`, `1.5f`, `3i`, `2.5j`, `10ms`, `4KiB`, `250us`, `0xFFu8`, `65c`, `7S`, `[1, 2]Vec`, `Iden{3, 3}`; negative `5i64` (old spelling), `5q`, `5U8`, `1u7`, `5ms2`, `5 Ms` is fine but `5MS` is not, `0x1B` followed by `b`, `2D0`, `2D`, `10b`, `5m`, `5T`, `5d`, `5isize`, `0x10i`, `2.0_f64`.

## 15.4 Struct and aggregate fields: a separator is REQUIRED

In the body of `$struct`, `$union`, `$flags`, `$bitfield` and `$enum` (and `$class` field lists) every member except the last is followed by `;` or `,` (the two are interchangeable; a mixture is allowed). The last member may omit it. A member that ends with a block body (`$mtd: $init(...) { ... }`, a variant with a `{ }` payload, a nested `$fn`) needs no separator after its `}`; a `;` after it is allowed. A missing separator between two members, on the same line or on different lines, is the syntax error `expected ; or , between fields`. The compiler ladder case `typing_struct_field_no_semicolon` is the same rule.

Member forms (closed): `type name [<- expr] sep` or `name ":" type [<- expr] sep` (field, with an optional default; a `= expr` default is accepted as an alias of `<-`); `$word ":" value sep` (a typed attribute such as `$id: 0;`, `$name: "x";`, `$_dtype real;` is the spelling `$word value` with no colon: both are one member whose value is a single expression, a type or a name); `$mtd`, `$fn` and `$operator` members with a signature and a block or `;`; enum variants `Name`, `Name = expr`, `Name <- expr`, `Name(type, ...)`, `Name { fields }`, `Name @attr(...)`; annotations `@name(...)` before any member.

## 15.5 Closed grammars of the forms that were lenient (doc 19 section 19.9)

Notation: `kvlist := "(" [ kv { sep kv } [ sep ] ] ")"`, `sep := ";" | ","`, `kv := key ( "<-" | ":" ) expr`, `key := DOLLAR | IDENT`; `names := "{" IDENT { sep IDENT } [ sep ] "}"`; `block := "{" { statement } "}"`. Every form below is a closed grammar: a token that no alternative accepts is a syntax error, nothing is skipped as a balanced group any more except inside an `expr`, a `type` or a foreign body.

1. **`$stmac`** (state machines, `state-machines.md`, `state-machine-v2-format.md`): definition `"$stmac" ":" ( STRING | kvlist ) "{" { smember } "}"`; reference `"$stmac" ":" names [ ";" ]`; invocation `"$stmac" "::" path [ "(" [ expr { "," expr } ] ")" ] ";"`. `smember := ( DOLLAR | IDENT ) ":" ( kvlist | "[" [ expr { "," expr } ] "]" | "&" DOLLAR | expr | type ) ( ";" | block ) | "$struct" ":" ...` (nested aggregates) `| statement`; e.g. `$states: [$struct:$state_a, $struct:$state_b];`, `$init: $struct:$state_a;`, `$transition: (from: $a, to: $b, on: trigger);`, `$transition: ($from <- &$a, $to <- &$b, $guard <- (x == true)) { ... }`.
2. **Aggregate headers.** `"$struct" ":" head`, `"$enum" ":" head`, `"$union"`, `"$flags"`, `"$bitfield"`: `head := ( NAME | DOLLAR ) [ generics ] [ ":" type ] [ "<-" expr ] { "@" IDENT [ "(" args ")" ] }` where `generics := "[" gparam { "," gparam } "]"` (gparam: `IDENT`, `IDENT ":" bound { "+" bound }`, `IDENT "<-" type`, `DOLLAR ":" IDENT`) and a macro-style parenthesised attribute list `"(" ( kv | expr ) { sep ... } ")"` as in `$struct: $byte($_width = uint8)`; the body is `"{" members "}"` of 15.4 or `";"` (forward declaration).
3. **`$class`** `"$class" ":" NAME [ generics ] { clause } ( block | ";" )` with `clause := DOLLAR type { "+" type }` (the `$`-words that continue a class header: `$inherit`, `$impl`, `$extends`, any `$word` of the catalog) or `":" bound { "+" bound }`; **`$extern`**: `"$extern" ":" ( STRING | IDENT ) ( "{" { annotation* extern_item } "}" | ";" )`, `extern_item := "$fn" ":" STRING signature ";"`, and the template form `"$extern_template" "$struct" ":" type ";"`.
4. **`$fn` names.** `"$fn" ":" name signature ( block | ";" )` with `name := STRING | IDENT | DOLLAR ":" qname` where `qname := IDENT { "::" IDENT }` (for example `$fn: $micro_routine:$name <- "x"(...)` is `"$fn" ":" "$micro_routine" ":" "$name" "<-" STRING`): the closed set of routine kinds is the construct words of the catalog that start with `$` and end the name part at the first `(`.
5. **Index and slice groups** (13.5): `postfix := expr "[" index { "," index } "]"`, `index := expr | [ expr ] ":" [ expr ] [ ":" expr ] | [ expr ] ( ".." | "..=" ) [ expr ] | ".."`; an empty group `a[]` is a syntax error; the ellipsis `..` alone is one index (`T[b, c, .., ..]`).
6. **`$var` / `$let` / `$const` / `$val` / `$static` headers**: `("$var" | "$let" | "$const" | "$val" | "$static" | "$set") ":" ( type declarator | declarator [ ":" type ] ) [ "<-" expr ] ";"` where `declarator := IDENT | "(" IDENT { "," IDENT } ")"` (tuple destructuring) and a type is the `type` production of 19.9; a missing declarator, a keyword used as the name, or two names are errors; an untyped `$var: x <- e;` takes the type of `e`.
7. **Command statements.** `$select`: `"$select" "{" { "case" ( pattern "<-" expr | "$timeout" "(" expr ")" | "_" "<-" expr ) ":" ( block | statement ) } [ "else" ":" block ] "}"`; `$pl` and `$ppl`: `("$pl" | "$ppl") ":" ( kvlist | "(" IDENT { sep IDENT } ")" | names ) ( block | ";" )` with `block` members `"$stage" ":" ( STRING | INT ) [ "<-" expr ] ( block | ";" )`, `"$tc" ":" STRING ";"` and the kv members of `smember`; `$intr_cycle`: `"$intr_cycle" ":" name ( signature block | block )` (the block member `"$intr" ":" INT ";"`); `$par_for`: `"$par_for" ":" "(" DOLLAR "in" expr { sep kv } ")" block`.
8. **Foreign bodies** `$lang_block` and `$asm`: `("$lang_block" | "$asm") ":" kvlist ( "{" RAW "}" | "$fence" STRING RAW )`. The body is **opaque**: the lexer reads it as one `RAW` token and never tokenizes it. Delimiter rule: (a) brace form: the body starts after the `{` and ends at the first `}` for which the count of `{` minus `}` since the start is zero, where braces inside a double quoted or single quoted literal (with backslash escapes) and inside a `//` line comment of the body do not count; (b) fence form: the body starts on the line after `$fence "TAG"` and ends on the line whose trimmed text is exactly `TAG`; braces are not counted at all; `TAG` is a non-empty string of `A-Z 0-9 _`. An unterminated body is the lexical error `unterminated foreign body`.
9. **Top level.** A line at the top level that starts with a plain name is a syntax error (`expected a declaration`) **except** the directive forms of the catalog (`"name" ":" value ";"` string-named configuration rows, and `NAME "<-" expr ";"` for `$const`-less module constants are not part of the language): the old reading of `a + b;` at top level is removed. Only declarations, annotations, `;`, and the string-led directive rows `"key": value;` (document `directives-and-build-profiles.md`) are accepted.

**Notes to 14.1 and 15.5 (clarifications, add-only).** The `++` and `--` entries of levels 1 and 2 in 14.1 denote the **statement** forms of 15.1 only; there is no prefix or value `++`/`--` in expressions. `+++` and `---` are single tokens (the prefix scans of 2.2). In the foreign body delimiter rule of 15.5 item 8 only `//` line comments (not `#`) are skipped when counting braces, because `#` is a selector or directive character in several embedded languages. The numeric suffix error is reported at the literal as `unknown numeric suffix` (lexical), a malformed body (`0x` without digits, a trailing `_`, `2D0`) as the generic `invalid character or unterminated literal`.

### 15.6 Accepted forms (the positive cases of this section, parsed by the doc census)

```vetra
$struct: ClosedFields {
    int64 first;
    second: int64,
    int64 third <- 3;
    $id: 1; $name: "closed";
}

$enum: ClosedVariants : u8 {
    Low,
    High = 2;
    Unset
}

$fn: "closed_grammar_positive_cases"(&[int64] xs, int64 i, bool p, bool q, float64 w) -> int64 {
    $var: int64 x <- 1;
    x += 2; x -= 1; x *= 3; x /= 1; x %= 7; x **= 2; x //= 2;
    x |= 4; x &= 12; x ^= 5;
    x <&s= 1; x >&s= 1; x <&r= 1; x >&r= 1;
    xs[i] += 1; xs[i]++; xs[i + 1]--;
    $var: bool flag <- p;
    flag ||= q; flag &&= q; flag ^^= q;
    x++; x--;
    $var: uint32 a <- 5u;
    $var: uint8 b <- 250u8;
    $var: int64 c <- 5I64 + 7I;
    $var: float32 d <- 1.5f;
    $var: float64 e <- 2.5f64 + 0x1p3f64;
    $var: uint64 g <- 4KiB + 2KB;
    $var: uint64 h <- 10ms;
    $var: uint8 k <- 255B;
    $var: bool t <- 1b;
    $var: bool u <- 0b;
    $var: uint8 m <- 0b101u8;
    $var: uint8 n <- 0xFFu8;
    $var: uint8 o <- 65c;
    $var: str s <- 7S;
    $var: int64 z <- 0x7F;
    $lang_block: ($lang <- "c", $mode <- native_transpile, $out <- [z]) {
        int s = 0; if (s == 1) { s = '}'; }
    }
    $ret x;
}
```

## 15.7 Owner answers that close OQ-F1 to OQ-F5 (add-only; this section wins over 15.3 where they differ)

Decided by the owner on 2026-11-21. The "Open question for the owner" paragraph of 15.3 is closed by this section; the bit rows `bit`, `Kbit` .. `Ybit` and `Kibit` .. `Yibit` of 15.3 do not exist (no such spelling is a suffix; they are lexical errors).

**15.7.1 Float dtype suffix (closes OQ-F1).** The explicit float dtype suffix is `f<bits>e<exp>m<mant>` (`f4e2m1`, `f8e3m4`, `f8e4m3`, `f16e5m10`, `f16e8m7`, `f32e8m23`, `f64e11m52` ...): `bits` is the storage width, `exp` the exponent bits, `mant` the mantissa bits. The lexer accepts every spelling with `exp >= 1`, `mant >= 1` and `1 + exp + mant == bits` (one sign bit) for `bits` in 4, 8, 16, 32, 64; any other split (for example `f8e5m4`, which names ten bits, or `f8e4m5`) is the lexical error `unknown numeric suffix` and is recorded as an open owner question: the two example spellings of the decision do not satisfy the sign-exponent-mantissa sum for eight bits; the owner states which width they mean or which layout (no sign bit, or `f10e5m4`). The plain `f` (`float32`) and `f{n}` spellings stay as in 15.3; the plain `f4` and `f8` name a width without a format and are rejected by every typed consumer (compiler levels, converter) with `float format needs an explicit variant (f<bits>e<exp>m<mant>)`.

**15.7.2 Size units (closes OQ-F2).** The `KB` family is kilo BYTE and the `KiB` family is kilo BIT: `KB MB GB TB PB EB ZB YB` are bytes (powers of 1000 of one byte, `1KB` is 1000 bytes) and `KiB MiB GiB TiB PiB EiB ZiB YiB` are bits (powers of 1024 of one bit, `1KiB` is 1024 bits, `1MiB` is 1048576 bits). `B` is one byte (8 bits). Both families belong to ONE dimension, size, whose base unit is the bit (`1B` is 8, `1KB` is 8000, `1KiB` is 1024), so `1KB + 1KiB` is a legal same-dimension sum. The spellings `bit`, `Kbit`.., `Kibit`.. are removed.

**15.7.3 Typed quantities (closes OQ-F3; owner decision 13b).** A unit literal is a TYPED QUANTITY: a value plus a dimension (time, distance, mass, energy, power, force, pressure, frequency, voltage, current, charge, capacitance, resistance, inductance, magnetic flux, flux density, conductance, amount, luminous intensity, luminous flux, illuminance, activity, dose, catalytic activity, volume, temperature, angle, size). Rules: (1) arithmetic `+ - ` and the comparisons between quantities of the SAME dimension work across units (`250ms + 2s` is a time of 2.25 s; the result keeps the base unit of the dimension); (2) `*` and `/` by a plain number keep the dimension, a quotient of two quantities of one dimension is a plain number; (3) any operation that would mix two different dimensions (`10ms + 4KiB`, `1s < 1mts`) is a compile error `dimension mismatch`; (4) a quantity never converts to a plain number or to an integer or float destination silently: the conversion is explicit (`$convert`/`as` with a unit name: `(250ms) as float64 in ms`), and a quantity assigned to a plain numeric variable is the error `quantity needs an explicit conversion`; (5) affine units (`Cel`, `Fah`) follow rule C of 15.3.

**15.7.4 `B` (closes OQ-F4).** `B` is the Byte, 8 bits, and belongs to one family with the sized forms `B0_5` (a nibble, 4 bits), `B1` (the same as `B`), `B2`, `B4` (32 bits), `B8` (64 bits) ... `B{n}` (n bytes; `0_5` is the decimal 0.5): they are the same family as the `byte` dtype and the size unit at once (the dtype of a byte operation is `uint8`; `255B` is both the `$byte` value 255 and a quantity of 255 bytes of dimension size; the value is the same and no reading wins).

**15.7.5 Containers (closes OQ-F5; owner decision 13c).** `Mat`, `Vec`, `Tn` and `Iden{...}` are parsed CONTAINER FIRST: the front end first collects the data of the literal into the container (a list literal for the postfix words, the extent list for `Iden`), builds the container type, then parses and checks each element against it. Suffixes are accepted and WORK INSIDE every container and aggregate context (`Vec{1.5f, 2.5f}`, `Mat{{1u8, 2u8}, {3u8, 4u8}}`, `[250ms, 2s]`, struct and aggregate literals, tuples, maps, packs, generic and const arguments): the element type is inferred from the suffixes (or checked against the declared element type), every element of a homogeneous container has the same element type (a mixed `Vec{1u8, 2u16}` is `container element types differ`), a container of quantities has ONE dimension (`[250ms, 4KiB]` is `dimension mismatch`), `Mat` rows have equal lengths and `Tn` extents are rectangular (`dimension mismatch in container extents`), and the quantity rules of 15.7.3 apply to elements.

**15.7.6 Tokens touch.** `++` and `--` are single tokens: `x + + ;` and `x - - ;` are NOT `x++;` and `x--;` (two operator tokens; a syntax error in statement position).

**15.7.7 Closed remaining forms.** `$class` and `$extern` headers, non-plain `$fn` names, `$var` headers beyond the reserved words and the arms of `$select` and `$intr_cycle` obey the closed grammars of 15.5 items 3, 4, 6 and 7; a token that no alternative accepts is a syntax error in the front end and in every compiler level that parses the form.

## 15.8 Operator family and container checks: fixed details (add-only; implemented in the compiler levels and the front end)

**15.8.1 Binding and lexing.** The table of 14.1 holds: `**` binds tighter than `*` and is right associative (`2 ** 3 ** 2` is `2 ** 9`), the prefix minus binds tighter than `**` (`-2 ** 2` is `(-2) ** 2` = 4), the shift and rotate operators (`<&s >&s <&r >&r <<&s >>&s <<&r >>&r`) share one level looser than `+ -`, `^^` sits between `&&` and `||` (`true ^^ true || true` is `(true ^^ true) || true`, `true ^^ true && false` is `true ^^ (true && false)`). `**` is the power operator only when the token before it ends an operand (a name, a literal, `)` or `]`, `true`, `false`); after any other token the two stars are two prefix dereferences (`**pp` reads through two pointers). Each operator and each compound form of 15.1 is one token (longest match).

**15.8.2 Meaning.** `a ** b`: both operands integers (a float operand is the error `this operator needs integer operands` in the compiler levels, which have no float power; the front end converter keeps the float form `fpow`); the product wraps modulo 2^64 like `*`; the exponent is read as unsigned, a negative literal exponent (`2 ** -1`, `2 ** (0 - 3)`) is the error `a negative integer exponent is not defined`; `0 ** 0` is 1. `a ^^ b`: two conditions (bool or integer), both evaluated, true exactly when one of them is nonzero; it is the node `(a != 0) != (b != 0)`; `x ^^= y` needs a bool target and a bool operand (`this operator needs bool operands`). `a <&r n` and `a >&r n`: `a` an integer of width W (8, 16, 32 or 64 bits, signed or unsigned, a literal is 64 bits), the count is taken modulo W (any count, including negative or at least W, is valid and never traps), the result has the type of `a` and is canonical for that type (a signed byte rotated to a pattern with the top bit set is negative); rotating a bool, a pointer or a float is `this operator needs integer operands`. `<<&s >>&s <<&r >>&r` need a buffer variable as the left operand (a `$mut` buffer of 8.c); an operand that is no buffer is the error `buffer shift and rotate need a buffer variable as the left operand` (the compiler levels have no in-place buffer element shift: every use is this error; see the GAPS of the compiler).

**15.8.3 Container shapes (15.7.5).** `[..]Vec` and `Vec{..}`: a flat list (no nested group); `[[..]]Mat` and `Mat{{..}}`: exactly two levels; `[[[..]]]Tn` and `Tn{{{..}}}`: three or more levels; a different depth is `container shape does not match its kind`. Every group of one level has the same length (`dimension mismatch in container extents`), a group never mixes elements and nested groups at one level. Leaf elements that are one suffixed literal must share one family (a `u8` and a `u16` differ, `u` and `u32` do not; `255B` has the family of `u8`; a `B` joins a size quantity; two different unit dimensions are `dimension mismatch`, other differences `container element types differ`); an unsuffixed number takes the family of the container. `Iden{n, ...}` takes only positive integer literals without suffix. The postfix word touches the closing bracket (`[1, 2]Vec`; `[1, 2] Vec` is a name after a list and a syntax error).

**15.8.4 Float dtype table.** The spellings `f<bits>e<exp>m<mant>` of 15.7.1 for `bits` 4, 8, 16, 32 and 64 are generated by the table (114 spellings); `f16e5m10`, `f32e8m23`, `f64e11m52` are the same dtypes as `f16`, `f32`, `f64`, so they mix with them in one container.

**15.8.5 Source level of the operators.** The operators of this section exist from language level 1 up (the level-0 primitive language and the interpreter driver, which compiles level 0 only, have none of them; the interpreter machine has the rotate instructions `ROTL` and `ROTR` that a level-1 front end would target).

## 15.9 Unit suffix families in the compiler lexers, `$unit`, `$dim_check` (add-only, 2026-11-21)

**15.9.1 Project convention (owner, closed): `KiB` is kilo-BITS and `KB` is kilo-BYTES.** This differs from ISO/IEC 80000-13, where `KiB` is 1024 bytes; here `1KiB` is 1024 bits, `1KB` is 1000 bytes. See units-and-dimensional-analysis.md 16.1.

**15.9.2 Compiler lexers.** Every compiler level lexes the closed suffix families of 15.3 and 15.7 (unit, fraction `D` is a body form, boolean `b`, byte `B`, character `c`, string `S`, float dtype `f<total>e<exp>m<mant>`, `u`, `I`, `f`, `Mat`, `Vec`, `Tn`, `Iden`): the spelling is checked against the same closed table as the front end (generated from lexer/suffix.table); a literal with a family suffix that the level has no type for is refused with `suffix family not supported by this compiler level`, an unknown spelling stays `malformed numeric literal`. Typed quantities never reach code generation at any level (units-and-dimensional-analysis.md 16.3).

**15.9.3 Directives.** `$unit: NAME <- EXPR;` and `$dim_check LHS == RHS;`: units-and-dimensional-analysis.md 16.6 and 16.8. The catalog needs no new row: both are generic directives (`DOLLAR { token } ;`) that the parser checks.

## 15.10 Float power, run time integer power, in-place buffer shift and rotate (add-only, 2026-11-21; closes the "not built" items of 15.8.2)

**15.10.1 Float `**`.** `a ** b` with a float base (float32, float64 or a float literal) and an integer or float exponent. The result has the type of the base; a float exponent must have the type of the base (float32 and float64 do not mix, as in 15.8.2); an integer exponent of any width or sign is accepted. `a **= b` is `a <- a ** b`.
- *Special cases* (every level, this is the IEEE 754-2019 / C99 Annex F `pow` table): `x ** 0` is 1 for every `x` including NaN; `1 ** y` is 1 for every `y` including NaN; `(-1) ** (+inf or -inf)` is 1; a NaN operand otherwise gives NaN; finite `x < 0` with a finite non-integer `y` gives NaN; `(+-0) ** y`: `y` an odd integer below 0 gives `+-inf`, `y` below 0 not an odd integer gives `+inf`, `y` an odd integer above 0 gives `+-0`, `y` above 0 not an odd integer gives `+0`; `x ** -inf` is `+inf` for `|x| < 1` and `+0` for `|x| > 1`; `x ** +inf` is `+0` for `|x| < 1` and `+inf` for `|x| > 1`; `(-inf) ** y` is `-0` (`y` odd integer below 0), `+0` (`y` below 0 otherwise), `-inf` (`y` odd integer above 0), `+inf` (`y` above 0 otherwise); `(+inf) ** y` is `+0` for `y` below 0 and `+inf` for `y` above 0.
- *VBF level*: the one operation `fpow` of platform/vbf file 29 (accuracy class C2); `x ** 2` is exactly `x * x` there.
- *Compiler levels* (the machine code of language level 6 and the std profile; the guard is the float feature, one implementation for every level that has floats, SSE2 only, no library): an **integer exponent** `n` (a float exponent whose value is an exact integer of magnitude below 2^63 takes this path too) is the square-and-multiply algorithm, defined exactly: `m` is the magnitude of `n` as an unsigned 64-bit number; `r <- 1.0; b <- x; $while (m != 0) { $if (m & 1) { r <- r * b; } m <- m >&s 1; $if (m != 0) { b <- b * b; } }`; for `n < 0` the result is `1.0 / r`. Every multiplication is one IEEE rounding, so the result is bit-exact reproducible from this text (the test oracle replays it with host doubles); the special cases above follow from it (`0.0 ** 0` is 1, `inf ** -3` is `0`, `(-0.0) ** -3` is `-inf`). Documented deviation from the VBF `fpow`: for `n < 0` a positive power that overflows gives `+-0` instead of a tiny subnormal, and the accuracy is at most `2 * bitlength(m)` ulps. A **non-integer float exponent** is `exp2(y * log2(x))` for `x > 0` with the special cases of the table (negative finite `x`: NaN), accuracy documented by the implementation and measured against an independent oracle; where a level cannot provide it the refusal is the named error `float power with a fractional exponent is not supported by this compiler level` (and the GAPS file says so).
**15.10.2 Integer `**` with a run time exponent (converter and every level).** `a ** n` with an integer base and an integer exponent that is not a constant: the same square-and-multiply loop on the integer type of the base (wrapping products, like `*`; 15.8.2: the exponent is read as unsigned of its own width, so a negative signed value is a huge exponent, `0 ** 0` is 1, the loop ends after at most 64 rounds). A constant exponent keeps its folded or unrolled form; both forms give equal values.
**15.10.3 In-place buffer shift and rotate.** Receiver: a `$buf`, an array or a slice variable (element width 1, 2, 4 or 8 bytes, or an aggregate of any size; all moves are whole elements). With `len` the element count and `n` the count (an integer; a negative literal is the error `a negative buffer count is not defined`, a run time value is read as unsigned of its own width):
| operator | element `i` after the operation (`old` = the element before; every right side is read before any write, so the move is a memmove with overlap) |
| :--- | :--- |
| `buf <<&s= n` | `old[i + n]` when `i + n < len` (computed without overflow), else the zero element |
| `buf >>&s= n` | `old[i - n]` when `i >= n`, else the zero element |
| `buf <<&r= n` | `old[(i + n) mod len]` |
| `buf >>&r= n` | `old[(i - n) mod len]` (mathematical modulo) |
`n = 0`, and `len = 0` for all four, leave the buffer unchanged and never trap (no division by zero for the rotates); `n >= len` empties a shift (all zero elements) and is `n mod len` for a rotate; the zero element is all zero bytes (`0`, `0.0`, `false`). Statement forms only in the compiler levels and the converter: the compound statement above, or `buf <- buf OP n;` with the identical variable on both sides (the same statement by 15.1); the expression form (a new buffer) and any other left operand stay the error `buffer shift and rotate need a buffer variable as the left operand`. Borrow and tier rules of 4.3c apply where the memory-safety layer exists. Order of the elements is the order of the indices, so for a buffer `bits` of `W` elements that holds the bits of an unsigned `x` with `bits[i] = (x >&s i) & 1` (index 0 is the least significant bit) the scalar and the buffer operators agree: `pack(bits >>&r n) == x <&r n` and `pack(bits <<&r n) == x >&r n` (the rotates of 15.8.2 and 15.10.3 are the same permutation); `pack(bits >>&s n) == (x <&s n) & mask` and `pack(bits <<&s n) == x >&s n` for an unsigned `x` and `n < W`; the tests of every layer replay this identity.
**15.10.4 Layers.** Every layer below the source reads the same semantics: the converter emits the loops in existing VBF operations (no new operation), the lowering, VBF/DCVBF and the interpreter, debugger and executor therefore need no change beyond what the converter's output needs; a new VBF operation is added only add-only in platform/vbf/operations with a number checked against the table.

## 15.11 Converter, lowering and interpreter status of 15.10 (add-only, 2026-11-21)

**15.11.1 Integer power with a run time exponent (front end converter).** `a ** n` and `a **= n` with an integer base and a non-constant exponent of any integer width and sign are built: the converter emits the loop of 15.10.2 in existing VBF operations, as three blocks: a header `h(r, b, m)` (result, base, remaining exponent) that tests `m != 0`, a body and an exit block with the result as its parameter. The body is branch free: with `bit = m & 1` (`m` converted to the width of the base), `factor = ((b - 1) & -bit) + 1`, `r' = r * factor` and `b' = b * b` (both `mul.wrap`), `m' = m >&s 1` (a logical shift of the exponent type). The loop ends after at most as many rounds as the exponent has bits (8, 16, 32 or 64); the exponent is therefore read as unsigned of its own width (a negative signed value is a huge exponent; base 1 gives 1, base minus one gives 1 or minus 1 by the parity, `0 ** 0` is 1). A constant exponent keeps the folded or unrolled form up to 64 and takes the loop above 64 with the exponent as a constant operand; two constants fold for any 64 bit exponent (square and multiply modulo 2^64, wrapped to the width of the type). Messages: a negative literal exponent (`b ** -1`) is `a negative integer exponent is not defined`; a float exponent or operand with an integer base is `operand of the power operator not in the converted subset`. A computed negative value (`0 - 1`) is not a literal in the converter (the subtraction is emitted at run time), so it takes the unsigned reading above.

**15.11.2 Float `**` (VBF fpow, interpreter).** The converter emits `fpow` for float32 and float64 (an integer exponent is converted with `sitofp` or `uitofp`; `**=` is `x <- x ** y`). The interpreter operation implements the special case table of 15.10.1 exactly (`vx_fm_pow` in platform/vvm/vbf_interpreter/float/fmath.vtra); the previous kernel deviated in 20 of the 212 exact cases of the test grid: `(+-0) ** NaN` was 0 instead of NaN; `(-1) ** +-inf` and `(-1) ** 2^53` were NaN instead of 1; a negative finite base with `+-inf` or `2^53` was NaN instead of the table value (infinity or zero by the magnitude of the base); `-inf` with a fractional exponent or with `+-inf` was NaN instead of the table value. After the table: an integer exponent up to 1024 in magnitude is the square and multiply product, the exponent one half is the correctly rounded square root (so `81.0 ** 0.5` is exactly 9.0), every other finite case is `exp(y * log(|x|))` with the sign of an odd integer exponent (relative error about 1e-14, not correctly rounded; the accuracy class C2 is not met, as for every float kernel of the interpreter). The lowering has no native form of `fpow` (the refusal `operation not lowered: fpow` is by design; the tiered and auto modes keep running such programs in the interpreter).

**15.11.3 In-place buffer shift and rotate (converter).** `buf <<&s= n;`, `buf >>&s= n;`, `buf <<&r= n;`, `buf >>&r= n;` and the same statement `buf <- buf OP n;` are built for a local `$buf`, a local array, a module level buffer and a slice variable or parameter, for elements of every scalar type (1, 2, 4, 8 bytes, floats, pointers) and for aggregate elements. The converter emits counted loops over element pointers (header block with the round as parameter, body, exit) with `load.n` and `store.n` of the element type; no VBF operation was added. A shift copies in the direction that reads every source before it is overwritten (left ascending, right descending) and stores the zero element into the vacated elements (an integer by `store.i`, a float by a zero constant, an aggregate by `zero`); the number of copied elements is `len - min(n, len)`. A rotate with `s = n mod len` is three reversals ([0, a), [a, len), [0, len) with `a = s` for left and `(len - s) mod len` for right) and needs no temporary; a run time length is guarded against zero before the remainder, a zero remainder skips all three loops. Constant lengths and counts fold (no loop for a zero count or zero length, no remainder for constants). The count is read as unsigned of its own width (a narrower count is zero extended); a negative literal count is `a negative buffer count is not defined`, a float count `operand of a buffer shift or rotate is not an integer`; every other left operand (a scalar, an element, a field, another variable on the right of `<-`) and the expression form are `buffer shift and rotate need a buffer variable as the left operand`. The identity of 15.10.3 between the buffer rotates and shifts of a bit buffer and the scalar `<&r`, `>&r`, `<&s`, `>&s` is replayed by tests/platform/vvm/interpreter/source_operators/cases/buf_scalar_identity (widths 8, 16, 32 and 64, every count from 0 to W + 2).

**15.11.4 Converter repairs found while testing 15.11.1 to 15.11.3.** (a) The type table of a conversion now starts with the void type (index zero), because the front type word zero means no wanted type: before, a program whose first interned type was an unsigned narrow integer converted every literal wanted as that type to a 64 bit constant (`$var: uint8 x <- 0;` gave an `iconst.64`). (b) A commutative operation with a literal on the left (`48 + u % 10`) now takes the type of the other operand after the swap (it kept the type wanted by the context, a narrow store then failed the verifier). (c) A constant of a narrow type is written in its signed representation (`150 as uint8` is `iconst.8 #-106`; the verifier refuses an immediate that is not representable in the signed width).

**15.11.5 Tests.** tests/platform/vdk/frontend/operators.sh with operator_cases (56 cases: accepted forms, exact refusals, structure of the listings, mutations); tests/platform/vvm/interpreter/source_operators (operator programs run from source through the converter in the VBF interpreter in every mode, native where the lowering accepts them); tests/platform/vvm/debugger/executor guests and sessions power_loop, power_float and the four buffer operators.

## ADDENDUM (add-only): ONE SEMANTICALLY ACTIVE COMMENT (DESIGN)

The bypass tag `# <BYPASS::...>` / `# </BYPASS::...>` / `# <[BYPASS]::...>` is an exception to Section 9.1: it is recognized by the lexer and changes code generation. Rules: [`bare-metal-bypass.md`](bare-metal-bypass.md).

## ADDENDUM (add-only): A SECOND SEMANTICALLY ACTIVE COMMENT (DESIGN)

The sync tag `# <SYNC::...>` / `# </SYNC::...>` / `# <[SYNC]::...>` is a further exception to Section 9.1. It is not the `$sync` operator word (`<->`), whose meaning is unchanged. Its waits are requested in the source, so no operator gains a hidden synchronous wait. Rules: [`sync-regions.md`](sync-regions.md).
