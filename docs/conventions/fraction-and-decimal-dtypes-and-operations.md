# VETRA FRACTION (`$frac($_dtype)`) & ARBITRARY-PRECISION DECIMAL (`$decimal($_esize, $_msize)`) DTYPES SPECIFICATION

- **Source Conventions & References:** [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md), [`struct,classes-and-functions.md`](struct,classes-and-functions.md), [`oop-and-meta-programming.md`](oop-and-meta-programming.md), [`constants,notations-and-operators.md`](constants,notations-and-operators.md), [`vetra-dtypes.md`](../../.dmp/.fmt/vetra-dtypes.md), [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md)
- **NOTE (purpose):** This specification defines Vetra's standard-library / composite exact rational type `$frac($_dtype)` and arbitrary-precision decimal & high-precision floating-point type `$decimal($_esize, $_msize)` in canonical `$struct` + `$impl` + `$cls` form, together with their full arithmetic, transcendental, reduction, rounding, and conversion surfaces.
- **NOTE (unified high-precision float representation):** Every extended / arbitrary-precision float (`float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k`) as well as exact arbitrary-precision decimals in Vetra are represented canonically by **`$struct: $decimal($_esize, $_msize)`**, where `sign` is 1-bit packed (`1`-byte ABI fallback) and `exp` / `mantissa` are nibble-packed `Arr[uint4:$_esize]` / `Arr[uint4:$_msize]` (`$arr[uint4:...]` alias) arrays in `$vmem`.

---

## Part I — Exact Rational / Fraction Type (`$frac($_dtype)`)

### 1. Canonical `$struct: $frac($_dtype)`, Invariants & `$cls: $frac` Composition

Per [`struct,classes-and-functions.md`](struct,classes-and-functions.md) (Sections 2.5 & 4) and [`oop-and-meta-programming.md`](oop-and-meta-programming.md) (`R3-1`), all methods use implicit `$cslf` with no explicit `self` receiver:

```vetra
$struct: $frac($_dtype) {
    bool sign;
    $_dtype num;
    $_dtype denom;
}

$impl: $frac {
    # All rational arithmetic, GCD/LCM reduction, continued-fraction,
    # comparison, rounding, and conversion methods (Sections 2–4).
    # Receiver rule (R3-1): no explicit `self` parameter; instance is `$cslf`.

    $mtd: reduce() -> &$cslf {
        $if ($cslf.num == 0) {
            $cslf.sign  <- false;
            $cslf.denom <- 1;
            $ret $cslf;
        }
        $var: $_dtype g <- $cslf.num /* $cslf.denom;   # Vetra native GCF operator `/*` on unsigned magnitudes
        $if (g > 1) { $cslf.num <- $cslf.num / g; $cslf.denom <- $cslf.denom / g; }
        $ret $cslf;
    }

    $mtd: neg() -> $frac($_dtype) {
        $ret $frac($cslf.num == 0 ? false : !$cslf.sign, $cslf.num, $cslf.denom);
    }

    $mtd: abs() -> $frac($_dtype) {
        $ret $frac(false, $cslf.num, $cslf.denom);
    }

    $static $fn: "new"(sign: bool, num: $_dtype, denom: $_dtype = 1) -> $frac($_dtype) { /* ... */ }
    $operator: "+"(other: $frac($_dtype)) -> $frac($_dtype) { /* ... */ }
    $operator: "*"(other: $frac($_dtype)) -> $frac($_dtype) { /* sign <- $cslf.sign ^^ other.sign; ... */ }
    $operator: "<=>"(other: $frac($_dtype)) -> Ordering     { /* ... */ }
}

$cls: $frac(*args, **kwargs) {
    $struct: $frac($_dtype);
    $impl:   $frac;
}
```

#### Canonical Invariants & `$vmem` Backing
- **Sign & Unsigned Magnitude Fields:** `bool sign` (`false` = `+`, `true` = `-`, compiler-packed to **1 bit** with 1-byte ABI fallback) carries the rational sign separately, so `$_dtype num` and `$_dtype denom` are **unsigned integer magnitudes** (`uint4`–`uint16k`, default `uint*`), gaining 1 full extra bit of magnitude range and simpler unsigned GCF/LCM reduction. (Signed inputs in convenience constructors extract `sign <- x < 0` automatically.)
- **Canonical Form:** `denom != 0` (`denom == 0` raises `ERR_DIV_BY_ZERO`), zero is canonically `sign == false, num == 0, denom == 1`, and $\gcd(\text{num}, \text{denom}) = 1$ is maintained automatically via Vetra's native GCF (`/*`) and LCM (`*/`) operators.
- **Elastic `$vmem` Allocation & SoA Storage:** `$_dtype` is the max-width ceiling; `$vmem` packs `sign` into a 1-bit bitvector and `num`/`denom` at their narrowest active unsigned width, stretching up to `$_dtype` only when needed. Arrays of `$frac` split into SoA `(sign[], num[], denom[])` columns (enabling $O(1)$ sign tests and `denom == 1` integer checks).

---

### 2. Construction, Reduction & Conversion (`$impl: $frac`)

| Method / Property | Signature / Semantics |
| :--- | :--- |
| `new(sign: bool, num: $_dtype, denom: $_dtype = 1)` | Constructs reduced signed fraction `(sign, num, denom)` (also accepts signed integer pair `(n, d)` extracting `sign <- (n < 0) ^^ (d < 0)`; raises `ERR_DIV_BY_ZERO` if `denom == 0`). |
| `from_int(n: int*)` / `from_uint(n: $_dtype)` | Constructs `(n < 0, |n|, 1)` or `(false, n, 1)`. |
| `from_float(x: float32 \| float64 \| float128)` | Exact dyadic IEEE-754 rational decomposition $(-1)^{\text{sign}} m \cdot 2^e$ (traps/errs on `NaN` / `Inf`). |
| `from_decimal(d: $decimal)` | Preserves `d.sign` and converts exact decimal $m \cdot 10^{-k}$ to reduced lowest-terms `$frac($_dtype)`. |
| `from_str(s: &str)` | Parses optional leading `'-'`/`'+'` into `sign` and `"a/b"`, `"n"`, or `"0.125"` into reduced `(num, denom)`. |
| `from_continued_fraction(sign: bool, terms: &[$_dtype])` | Evaluates finite continued fraction $[a_0; a_1, \dots, a_k]$ bottom-up into exact `$frac($_dtype)`. |
| `limit_denominator(max_denom: $_dtype = 1_000_000)` | Finds closest fraction $p/q$ with $q \le \text{max\_denom}$ preserving `sign` via Stern-Brocot semiconvergents. |
| `reduce()` / `normalize()` | Reduces `$cslf` to lowest terms via `/*` and normalizes `0` to `(false, 0, 1)`. |
| `sign` / `numerator` (`num`) / `denominator` (`denom`) | Read-only accessors returning `bool sign` and unsigned reduced `num`, `denom`. |
| `as_integer_ratio()` / `as_tuple()` | Returns `(signed_num, denom)` or canonical `(sign, num, denom)` tuple. |
| `to_mixed()` | Decomposes improper fraction into `(sign, $_dtype, $frac($_dtype))` (whole quotient + proper remainder). |
| `to_float[F]()` / `to_decimal($_esize, $_msize)` / `to_str()` | Converts to signed floating-point, `$decimal` (`sign` preserved), or `"-num/denom"` / `"num"` text. |

---

### 3. Overflow-Safe Rational Arithmetic & Operators

All binary rational operations separate sign handling via `bool sign` (`^^` logical XOR for multiply/divide, signed magnitude comparison for add/subtract) and pre-cancel unsigned cross-factors using `/*` (GCF) and `*/` (LCM) before multiplying so intermediate products never unnecessarily overflow `$_dtype`:

| Method / Operator | Mathematical Formula & Pre-Cancellation Rule |
| :--- | :--- |
| `add` (`+`) / `sub` (`-`) | Given $d = b \mathbin{/\!*} d_2$: scales magnitudes $A = a(d_2/d), B = c(b/d)$; if signs agree adds $A + B$ and keeps sign, else subtracts $|A - B|$ and takes larger operand's sign, then divides by $\gcd(\text{mag}, d)$. |
| `mul` (`*`) | Sets `res.sign <- (res_num != 0) && (s1 ^^ s2)` and pre-cancels $g_1 = a \mathbin{/\!*} d_2$, $g_2 = c \mathbin{/\!*} b$: $(a/g_1)(c/g_2) \big/ ((b/g_2)(d_2/g_1))$. |
| `div` (`/`) | Multiplies unsigned magnitudes `(a, b)` by `(d2, c)` with `sign <- s1 ^^ s2` and cross-GCF pre-cancellation (errors on $c = 0$). |
| `inv()` / `reciprocal()` | Preserves `$cslf.sign` and swaps unsigned `num` and `denom` (errors on `num == 0`). |
| `neg()` (`-z`) / `abs()` | `neg()` flips `$cslf.sign` (`!$cslf.sign` when `num != 0`); `abs()` sets `sign <- false` in $O(1)$. |
| `pow(exp: int32)` | Computes `res.sign <- $cslf.sign && ((abs(k) & 1) == 1)`, numerator/denominator $a^{|k|} / b^{|k|}$ (swapped when $k < 0$). |
| `mediant(other)` | Signed Stern-Brocot / Farey mediant between signed numerators divided by `denom1 + denom2`. |
| `farey_neighbors(order_n)` | Computes adjacent Farey fractions in $F_n$. |
| `fmod` / `remainder` / `divmod` | Exact integer quotient `q` and exact signed rational remainder `r = self - q * other`. |

---

### 4. Comparisons, Rounding & Predicates

| Category | Methods & Semantics |
| :--- | :--- |
| **Exact Comparisons** | `eq` (`==`), `neq` (`!=`), `cmp` (`<=>`), `<`, `<=`, `>`, `>=` — $O(1)$ sign short-circuit (`sign == true` < `sign == false` for non-zero values), then equal-denominator check or exact cross-product `num1 * denom2 <=> num2 * denom1`. |
| **Rounding to Integer** | `floor()`, `ceil()`, `trunc()`, `round(ndigits: int32 = 0)` — exact floor, ceiling, truncation toward zero, and round-half-to-even respecting `sign`. |
| **Predicates & Hash** | `is_integer()` (`denom == 1`), `is_zero()` (`num == 0`), `is_positive()` (`!sign && num > 0`), `is_negative()` (`sign && num > 0`), `is_proper()` (`num < denom`), `hash()` (unique canonical hash from `(sign, num, denom)`). |

---

## Part II — Arbitrary-Precision Decimal & High-Precision Float Type (`$decimal($_esize, $_msize)`)

### 5. Canonical `$struct: $decimal($_esize, $_msize)`, Nibble Layout & `$cls: $decimal` Composition

All **arbitrary-precision decimals** and all **extended high-precision floating-point types (`float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k`)** in Vetra are unified under `$struct: $decimal($_esize, $_msize)`:

> **Vetra Array Syntax Note:** Vetra reserves `<` / `<<` and `>` / `>>` for comparison and scaling operators (`struct,classes-and-functions.md` §10, `containers-and-constants.md` §7.1); fixed arrays **must** use square-bracket **`Arr[dtype:size]`** (or `$arr[dtype:size]`) rather than `$arr<uint4; N>`. Elements of `uint4` inside `Arr[uint4:N]` automatically pack **2 nibbles per byte** (`datatypes,buffers,registers-and-containers.md` §6).

```vetra
$struct: $decimal($_esize, $_msize) {
    bool sign;
    Arr[uint4:$_esize] exp;       # or $arr[uint4:$_esize] exp;
    Arr[uint4:$_msize] mantissa;  # or $arr[uint4:$_msize] mantissa;
}

$impl: $decimal {
    # All arbitrary-precision arithmetic, normalization, rounding,
    # transcendental functions, and conversions (Sections 6–9).
    # Receiver rule (R3-1): no explicit `self` parameter; instance is `$cslf`.

    $mtd: neg() -> $decimal($_esize, $_msize)  { /* flip $cslf.sign */ }
    $mtd: abs() -> $decimal($_esize, $_msize)  { /* copy with sign <- false */ }
    $mtd: normalize() -> &$cslf                { /* shift out trailing mantissa zeros, adjust exp */ $ret $cslf; }

    $static $fn: "from_str"(s: &str) -> Result[$decimal($_esize, $_msize), DecimalParseError] { /* ... */ }
    $operator: "+"(other: $decimal) -> $decimal($_esize, $_msize) { /* ... */ }
    $operator: "*"(other: $decimal) -> $decimal($_esize, $_msize) { /* ... */ }
}

$cls: $decimal(*args, **kwargs) {
    $struct: $decimal($_esize, $_msize);
    $impl:   $decimal;
}
```

#### Storage, Compression & Elastic Width Mapping

| Field / Component | Layout & Hardware Representation | High-Precision Float Unification |
| :--- | :--- | :--- |
| `bool sign` | `1`-bit packed sign flag (`0` = positive, `1` = negative; `1`-byte ABI fallback) | Carries IEEE-style sign bit including signed zero (`-0`) and signed infinity (`-Inf`) |
| `Arr[uint4:$_esize] exp` | Nibble-packed signed/biased exponent (`$_esize` 4-bit `uint4` nibbles, packed `2` nibbles/byte in `$vmem`) | Scales cleanly across high-precision ranges (`float256`–`float16k`) without 64-bit exponent overflow |
| `Arr[uint4:$_msize] mantissa` | Nibble-packed significand (`$_msize` 4-bit `uint4` nibbles, `2` nibbles/byte in `$vmem`) supporting arbitrary radix-10 (decimal) or radix-16 (hex-float) digits | `float256`..`float16k` instantiate `$_msize` and `$_esize` directly; unused trailing mantissa zeros & leading exponent zeros compress/elide dynamically in `$vmem` until stretched |

---

### 6. Construction, Scaling, Rounding Modes & `$fenv` Context (`$impl: $decimal`)

| Method / Concept | Signature / Semantics |
| :--- | :--- |
| `from_str(&str)` / `from_int` / `from_uint` / `from_float` / `from_frac` | Exact parsing from decimal/scientific string, integer, IEEE float (exact value conversion), or `$frac` division to context precision |
| `from_parts(sign: bool, exp: Arr[uint4:$_esize], mantissa: Arr[uint4:$_msize])` | Raw construction from sign and nibble arrays (including canonical `Zero`, `Inf`, `qNaN`, `sNaN` bit patterns) |
| `normalize()` / `trim_zeros()` | Strips trailing zero nibbles from `mantissa` while incrementing `exp` proportionally |
| `quantize(exp_pattern, rounding?)` / `rescale(target_exp, rounding?)` | Rounds `$cslf` to match the exponent quantum of `exp_pattern` (essential for financial/fixed-scale decimal arithmetic) |
| `round(n_nibbles, rounding?)` | Rounds significand to `n_nibbles` digits under active rounding mode |
| `scaleb(n)` / `shift(n)` | Adjusts exponent by `n` (`scaleb`) or shifts mantissa nibbles left/right (`shift`) |
| `ulp()` / `next_plus()` / `next_minus()` / `next_toward(other)` | Unit in the last place and adjacent representable value stepping at `$_msize` precision |

**Supported `$fenv` Rounding Modes (8):** `RoundHalfEven` *(default)*, `RoundHalfUp`, `RoundHalfDown`, `RoundUp`, `RoundDown` (`Trunc`), `RoundFloor`, `RoundCeiling`, `Round05Up`.

---

### 7. Arbitrary-Precision Arithmetic (`O(N)` to Sub-Quadratic NTT)

| Method / Operator | Algorithm & Semantics |
| :--- | :--- |
| `add` (`+`) / `sub` (`-`) | Aligns exponents using nibble-shift within `$fenv` guard digits, adds/subtracts magnitudes in packed `uint4` SIMD lanes, rounds once at `$_msize`. |
| `mul` (`*`) | Adaptive nibble multiplication: $O(M^2)$ schoolbook for small `$_msize`, $O(M^{1.585})$ Karatsuba for medium precision, and $O(M \log M)$ Number-Theoretic Transform (NTT / Schönhage-Strassen) for wide `float1k`–`float16k` mantissas. |
| `div` (`/`) | Goldschmidt / Newton-Raphson reciprocal convergence doubling correct `uint4` nibbles per iteration, followed by quotient multiply and single rounding. |
| `fma(a, b, c)` | Exact fused multiply-add $(a \cdot b) + c$ computed at $2 \cdot \text{msize}$ intermediate width with only a single final rounding step. |
| `rem` (`%`) / `div_near` / `divmod` | Exact remainder (`a - trunc(a/b) * b`), IEEE-754 remainder (`div_near`), and simultaneous `(quotient, remainder)`. |
| `abs()` / `neg()` / `copy_sign(other)` / `copy_abs()` / `copy_negate()` | Sign-bit manipulation without rounding or signaling `sNaN` traps. |
| `max` / `min` / `max_mag` / `min_mag` | Numeric and magnitude-ordered extrema preserving canonical operand when equal. |

---

### 8. Arbitrary-Precision Roots, Exponentials, Logs, Trig & Special Functions

Computed using extended internal guard nibbles (`$_msize + g`) so results are faithfully rounded across all widths up to `float16k`:

| Family | Methods | Implementation Strategy |
| :--- | :--- | :--- |
| **Roots & Powers** | `sqrt`, `rsqrt`, `cbrt`, `root(n)`, `pow(exp)` | Newton-Raphson `uint4`-nibble iteration for roots; binary exponentiation for integer powers, $\exp(y \ln x)$ for arbitrary real powers |
| **Exponentials & Logs** | `exp`, `expm1`, `exp2`, `exp10`, `ln`, `log1p`, `log2`, `log10` | Argument reduction ($x = k \ln 2 + r$) + binary splitting Taylor series or AGM-$O(M \log^2 M)$ for very high `$_msize` |
| **Trigonometry & Inverse** | `sin`, `cos`, `sincos`, `tan`, `asin`, `acos`, `atan`, `atan2` | Cody-Waite / Payne-Hanek range reduction with $2\pi$ computed at guard precision + Taylor/Newton evaluation |
| **Hyperbolic & Special** | `sinh`, `cosh`, `tanh`, `asinh`, `acosh`, `atanh`, `agm(other)`, `gamma()`, `erf()` | Arithmetic-Geometric Mean (`agm`), Lanczos/Spouge high-precision Gamma, and continued-fraction / series `erf` |

---

### 9. Predicates, Comparisons, Formatting & Conversions (`$impl: $decimal`)

| Category | Methods & Semantics |
| :--- | :--- |
| **Classification Predicates** | `is_zero()`, `is_nan()`, `is_qnan()`, `is_snan()`, `is_infinite()`, `is_finite()`, `is_normal()`, `is_subnormal()`, `is_signed()`, `is_canonical()`, `same_quantum(other)` |
| **Ordering & Equality** | `compare(other) -> Ordering` (`<=>`, numeric value ordering), `compare_total(other)` (IEEE 754 total order distinguishing `-0` vs `+0`, `-NaN` vs `+NaN`), `compare_total_mag(other)`, `==`, `!=`, `<`, `<=`, `>`, `>=` |
| **Formatting & Conversions** | `to_str()`, `to_sci_string()` (scientific notation), `to_eng_string()` (engineering exponent multiple of 3), `to_int()`, `to_float[F]()`, `to_frac() -> $frac($_dtype)`, `as_tuple() -> (sign, exp, mantissa)`, `hash()` |



---

## Compressed `$vmem` Fractions and Decimals (add-only, 2026-11-20)

`$frac`: `soa_split` (`sign` `bitvector`, `num` and `denom` at the narrowest unsigned width, `denom` all one collapses to a 1-bit lane). `$decimal`: `soa_split` (`sign` `bitvector`, active nibble count column, `exp` and `mantissa` nibble streams with trailing zero nibbles elided). Both stay value types; the arrays stretch up to the declared ceilings; `$frac` and `$decimal` are not allowed in the parametric family ([`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Section 6).
