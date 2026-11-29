# VBF: FLOAT MATH, NUMBER THEORY AND COMPLEX OPERATIONS, DERIVATIVE RULES, UNIFIED FORMS

- **NOTE**: Status **SPECIFIED, not built in this tree**; planned in `vetra/platform/vbf` (operations, typing, text, passes, sections, tools) and `vetra/platform/vdk/frontend` (call mapping); revision **2.3** (additive: extension opcodes `160` to `1E8` through the `FE` prefix, optional section kinds `42` and `43`; no existing opcode, type, section or hash changes; a module without these operations or sections is byte identical to one of revision 2.2). This file fixes the exact typing, semantics, encoding and text spelling of the operations, the derivative rule table, the link pass `canonical_dataflow`, the semantic hash and the sections `GRAD` and `SEMH`.
- **NOTE (purpose)**: the gradient engine ([`../../adv-math-calc/calculus/grad/autograd-engine.md`](../../adv-math-calc/calculus/grad/autograd-engine.md)) reads VBF and derives gradients from it. For that every transcendental and special function must be a primitive operation (not an opaque call), every equivalent source form of a function must reach one unique VBF, and a function must be linkable to its derivative. VBF converts any code representation into one unified format; this file is the part of the format that makes that true for float math.
- **NOTE (scope)**: no operation names a target instruction and no machine lowering exists for these operations: `vdk/lowering` refuses each of them with its registered error `ERR_LOWER_OP_UNSUPPORTED` (E9345, `operation not lowered: <mnemonic>`), listed in its gaps. A later job lowers them through kernels ([`../../adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md`](../../adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md) Section 8.7).

## Table of Contents

1. [Types and Conventions](#1-types-and-conventions)
2. [Opcode Allocation](#2-opcode-allocation)
3. [Float Math Operations](#3-float-math-operations)
4. [Number Theory Operations](#4-number-theory-operations)
5. [Complex Operations](#5-complex-operations)
6. [Typing Rules, Encoding and Text](#6-typing-rules-encoding-and-text)
7. [The Derivative Rule Table](#7-the-derivative-rule-table)
8. [The Link Pass canonical_dataflow](#8-the-link-pass-canonical_dataflow)
9. [The Semantic Hash](#9-the-semantic-hash)
10. [Guarantees and Non-Guarantees](#10-guarantees-and-non-guarantees)
11. [Optional Sections GRAD and SEMH](#11-optional-sections-grad-and-semh)
12. [Reading Hex Cells: module_hex](#12-reading-hex-cells-module_hex)
13. [Front End Mapping](#13-front-end-mapping)
14. [Lowering](#14-lowering)
15. [Tests](#15-tests)
16. [Status and Open Items](#16-status-and-open-items)

---

# 1. Types and Conventions

| Item | Rule |
| :--- | :--- |
| float types | `f16`, `bf16`, `f32`, `f64` (tag 2); the typing rule accepts every float type, a lowering may refuse some; `f80` and `f128` do not exist in VBF |
| complex type | no new type tag: a complex number is the vector `vec(f32, 2)` or `vec(f64, 2)` (lane 0 the real part, lane 1 the imaginary part). The type table, hashes and canonical order are unchanged; the module needs the feature `VECTOR` because it uses a vector type. `vec.extract` and `vec.insert` read and write the parts, `cmake` builds one from two floats |
| modular and finite-field values | integers of width 1 to 64: the modulus is an operand; the value is held as the unsigned residue. `GF(2^n)` elements are integers (bit `i` the coefficient of `x^i`), products use `clmul` |
| exact rationals, decimals, big integers | not primitive: they stay library level over integers (Section 16, deferred) |
| NaN | a NaN operand gives a NaN result unless an operation says otherwise; the payload is not specified (the canonical form and the hashes never depend on it) |
| exceptions | none: results are total; there is no trap and no flag state; a domain error gives NaN, a pole gives an infinity |
| purity | every operation of this file is pure (class value, purity 1): no memory, no flags, no rounding mode state |
| rounding | round to nearest, ties to even for the operations of class C0 (correctly rounded); the other classes bound the error in ulp of the result |
| accuracy classes | `C0` correctly rounded or exact; `C1` within 1 ulp; `C2` within 2 ulp; `C4` within 4 ulp; `C8` within 8 ulp (special functions are bounded away from zeros and poles; near a zero the absolute error is bounded by the class times the ulp of the neighbouring result); `exact` integer results. The class is a property of the operation, not a flag: two modules that differ only in the implementation behind a class are the same module |

# 2. Opcode Allocation

All new operations are extension opcodes (byte `FE`, then the ULEB opcode) in the compact v2.3 byte encoding and need no feature bit; `V9.02` still refuses an extension opcode outside `100` to `1FF`, and the verifier reports `V9.05` only for assigned opcodes this library does not implement (none remain unimplemented in `160` to `1E8`). In the **Unified 64-Bit (8-Byte) Word Framing** (`[Classifier:8 | Header:24 | Payload:32]`), these operations sit in Consolidated System Domain `0x23` (Math/Science/Automata/Engines), paired with `0x21` (`D_32` Dtypes) and `0x24` (Fixed Constants `0x0000–0x00CF`); bulk constant/tensor/complex arrays in `CNST`/`DATA` use **UVCF** ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 | Value:32]` + `K*N`, `compressed=1` `1024×` cap).

| Range | Content |
| :--- | :--- |
| `100` to `157` | vector operations (document 27) |
| `160` to `181` | unary float math (elementary and the logistic family) |
| `190` to `1A3` | unary special functions |
| `1A8` to `1B6` | binary float math |
| `1B7` | ternary float math |
| `1B8` to `1C4` | integer number theory |
| `1D0` to `1E8` | complex operations |
| `158` to `15F`, `182` to `18F`, `1A4` to `1A7`, `1C5` to `1CF`, `1E9` to `1FF` | free (assigned to this family by later minors) |

The existing scalar operations stay as they are and carry the same rule rows: `fadd` `fsub` `fmul` `fdiv` (`68` to `6B`), `frem` (`6C`, the truncating remainder: C's `fmod`), `fma` (`6D`, the fused multiply add, the operation asked for as `ffma`), `fneg` (`6E`), `fabs` (`6F`), `fsqrt` (`70`).

# 3. Float Math Operations

Operands and result have one float type (the same on every operand). Rule ids `V12.30` (operand is not a float) and `V12.31` (operand types differ).

| Opcode | Mnemonic | Operands | Class | Semantics |
| :-: | :--- | :-: | :-: | :--- |
| `160` | `fexp` | `v` | C1 | e^x; exp(-inf)=+0, exp(+inf)=+inf |
| `161` | `fexpm1` | `v` | C1 | e^x - 1, exact near 0 |
| `162` | `flog` | `v` | C1 | natural log; log(+-0)=-inf, x<0: NaN |
| `163` | `flog1p` | `v` | C1 | log(1+x), exact near 0; x<-1: NaN |
| `164` | `flog2` | `v` | C1 | log base 2; exact for powers of two |
| `165` | `flog10` | `v` | C1 | log base 10; exact for powers of ten |
| `166` | `fsin` | `v` | C1 | sine, radians; sin(+-inf)=NaN, sin(-0)=-0 |
| `167` | `fcos` | `v` | C1 | cosine |
| `168` | `ftan` | `v` | C1 | tangent |
| `169` | `fasin` | `v` | C1 | arc sine, |x|>1: NaN |
| `16A` | `facos` | `v` | C1 | arc cosine, |x|>1: NaN |
| `16B` | `fatan` | `v` | C1 | arc tangent, atan(+-inf)=+-pi/2 |
| `16C` | `fsinh` | `v` | C1 | hyperbolic sine |
| `16D` | `fcosh` | `v` | C1 | hyperbolic cosine |
| `16E` | `ftanh` | `v` | C1 | hyperbolic tangent, saturates at +-1 |
| `16F` | `fasinh` | `v` | C1 | inverse hyperbolic sine |
| `170` | `facosh` | `v` | C1 | inverse hyperbolic cosine, x<1: NaN |
| `171` | `fatanh` | `v` | C1 | inverse hyperbolic tangent, |x|>1: NaN, atanh(+-1)=+-inf |
| `172` | `fcbrt` | `v` | C1 | real cube root, defined for negative x |
| `173` | `ferf` | `v` | C2 | error function |
| `174` | `ferfc` | `v` | C2 | complementary error function, no cancellation for large x |
| `175` | `flgamma` | `v` | C4 | log of |Gamma(x)|; poles give +inf |
| `176` | `fgamma` | `v` | C4 | Gamma(x); poles give NaN, overflow +inf |
| `177` | `fdigamma` | `v` | C4 | psi(x) = Gamma'/Gamma |
| `178` | `ffloor` | `v` | C0 | largest integer not above x |
| `179` | `fceil` | `v` | C0 | smallest integer not below x |
| `17A` | `fround` | `v` | C0 | nearest integer, halves away from zero |
| `17B` | `ftrunc` | `v` | C0 | integer part toward zero |
| `17C` | `fsign` | `v` | C0 | +1, -1, or x itself for +-0 and NaN |
| `17D` | `flogistic` | `v` | C2 | 1/(1+exp(-x)); no overflow, flogistic(-inf)=+0, flogistic(+inf)=1 |
| `17E` | `fsoftplus` | `v` | C2 | log(1+exp(x)); stable for large |x| |
| `17F` | `fexp2` | `v` | C1 | 2^x |
| `180` | `ferfinv` | `v` | C4 | inverse of erf, |x|>1: NaN, +-1 give +-inf |
| `181` | `fsinc` | `v` | C2 | sin(x)/x with sinc(0)=1 (unnormalized) |
| `190` | `fbessel_j0` | `v` | C4 | Bessel J0 |
| `191` | `fbessel_j1` | `v` | C4 | Bessel J1 |
| `192` | `fbessel_y0` | `v` | C4 | Bessel Y0, x<=0: NaN (x=0: -inf) |
| `193` | `fbessel_y1` | `v` | C4 | Bessel Y1 |
| `194` | `fbessel_i0` | `v` | C4 | modified Bessel I0 |
| `195` | `fbessel_i1` | `v` | C4 | modified Bessel I1 |
| `196` | `fbessel_k0` | `v` | C4 | modified Bessel K0, x<=0: NaN |
| `197` | `fbessel_k1` | `v` | C4 | modified Bessel K1 |
| `198` | `fei` | `v` | C4 | exponential integral Ei, principal value |
| `199` | `fe1` | `v` | C4 | exponential integral E1, x<0: NaN |
| `19A` | `fsi` | `v` | C4 | sine integral |
| `19B` | `fci` | `v` | C4 | cosine integral, x<0: NaN |
| `19C` | `ffresnel_s` | `v` | C4 | Fresnel S, integral of sin(pi t^2/2) |
| `19D` | `ffresnel_c` | `v` | C4 | Fresnel C, integral of cos(pi t^2/2) |
| `19E` | `fairy_ai` | `v` | C4 | Airy Ai |
| `19F` | `fairy_bi` | `v` | C4 | Airy Bi |
| `1A0` | `flambertw` | `v` | C4 | principal branch W0, x<-1/e: NaN |
| `1A1` | `fellip_k` | `v` | C4 | complete elliptic integral K(m), parameter m, m>1: NaN |
| `1A2` | `fellip_e` | `v` | C4 | complete elliptic integral E(m) |
| `1A3` | `fzeta` | `v` | C4 | Riemann zeta, zeta(1)=+inf |
| `1A8` | `fpow` | `vv` | C2 | x^y per IEEE pow: pow(x,+-0)=1, pow(1,y)=1 even for NaN; fpow(x,2)=x*x exactly (defined) |
| `1A9` | `fatan2` | `vv` | C1 | atan2(y, x), operands (y, x) |
| `1AA` | `fhypot` | `vv` | C1 | sqrt(x^2+y^2) without overflow |
| `1AB` | `fmin` | `vv` | C0 | minimum, a NaN operand is ignored, -0 < +0 |
| `1AC` | `fmax` | `vv` | C0 | maximum, a NaN operand is ignored, -0 < +0 |
| `1AD` | `fcopysign` | `vv` | C0 | magnitude of a with the sign of b |
| `1AE` | `fremainder` | `vv` | C0 | IEEE remainder x - n*y with n the nearest integer of x/y (ties to even) |
| `1AF` | `fbeta` | `vv` | C4 | Beta(a,b) |
| `1B0` | `flbeta` | `vv` | C4 | log Beta(a,b) |
| `1B1` | `fpolylog` | `vv` | C8 | polylogarithm Li_s(x), |x|<=1 |
| `1B2` | `fgammainc` | `vv` | C4 | regularized lower incomplete gamma P(a,x) |
| `1B3` | `fgammaincc` | `vv` | C4 | regularized upper incomplete gamma Q(a,x) |
| `1B4` | `fbessel_j` | `vv` | C8 | Bessel J of real order a at x |
| `1B5` | `fbessel_y` | `vv` | C8 | Bessel Y of real order a at x |
| `1B6` | `fhurwitz` | `vv` | C8 | Hurwitz zeta(s, q) |
| `1B7` | `fbetainc` | `vvv` | C4 | regularized incomplete beta I_x(a,b), operands (a, b, x) |

Domain, NaN and infinity rules not repeated in the rows: a NaN operand gives NaN; `fexp(+inf)=+inf`, `fexp(-inf)=+0`; `flog(+inf)=+inf`; `fsin`, `fcos`, `ftan` of an infinity give NaN; `fatan(+-inf)=+-pi/2`; the hyperbolic functions saturate or overflow to infinities; the signed zero is preserved by the odd functions (`fsin(-0)=-0`, `ftan`, `fasin`, `fatan`, `fsinh`, `fasinh`, `fatanh`, `fcbrt`, `ferf`, `fexpm1`, `flog1p`, `ftanh`, `ftrunc`).

# 4. Number Theory Operations

Operands and result have one integer type of width 1 to 64 (rule `V12.32`, `V12.31`). The values are unsigned unless a row says signed. A modulus of 0 gives result 0 (total operations: no trap).

| Opcode | Mnemonic | Operands | Class | Semantics |
| :-: | :--- | :-: | :-: | :--- |
| `1B8` | `gcd` | `vv` | exact | greatest common divisor of the unsigned values; gcd(0,0)=0 |
| `1B9` | `lcm` | `vv` | exact | least common multiple modulo 2^w; lcm with 0 is 0 |
| `1BA` | `modexp` | `vvv` | exact | a^b mod m, operands (a, b, m); m=0 gives 0, m=1 gives 0 |
| `1BB` | `modinv` | `vv` | exact | inverse of a modulo m, operands (a, m); 0 when no inverse (gcd(a,m)!=1 or m=0) |
| `1BC` | `addmod` | `vvv` | exact | (a+b) mod m without wrap, operands (a, b, m); m=0 gives 0 |
| `1BD` | `submod` | `vvv` | exact | (a-b) mod m in [0, m), operands (a, b, m); m=0 gives 0 |
| `1BE` | `mulmod` | `vvv` | exact | (a*b) mod m with the full double width product, operands (a, b, m); m=0 gives 0 |
| `1BF` | `isqrt` | `v` | exact | floor of the square root of the unsigned value |
| `1C0` | `bitrev` | `v` | exact | bits of the operand in reverse order (width of the type) |
| `1C1` | `clmul` | `vv` | exact | carry-less product (polynomial product over GF(2)), low w bits |
| `1C2` | `clmulh` | `vv` | exact | high w bits of the carry-less product |
| `1C3` | `egcd_x` | `vv` | exact | coefficient x of Bezout a*x + b*y = gcd(a,b) modulo 2^w, minimal |x| (signed view) |
| `1C4` | `egcd_y` | `vv` | exact | coefficient y of the same identity |

Composition recipes (templates, not operations):

| Need | Template |
| :--- | :--- |
| Montgomery reduction (R = 2^64) | `t = mul.wrap(a, nprime)`, `u = umulhi(t, m)`, `r = sub.wrap(hi(a*b), u)`, add `m` when it went negative: the high half comes from `vec.umulhi` or the `mul.wide` pair of document 6 |
| Barrett reduction | `q = umulhi(x, mu)`, `r = sub.wrap(x, mul.wrap(q, m))`, one conditional subtraction of `m` (select) |
| `x mod m` of a double width product | `mulmod` (no template needed) |
| NTT butterfly over `Z_m` | `t = mulmod(w, b, m)`, `lo = addmod(a, t, m)`, `hi = submod(a, t, m)` |
| `GF(2^n)` product | `clmul` then reduce by the field polynomial with `clmulh`, `xor` and shifts |
| extended Euclid with both coefficients | `g = gcd`, `x = egcd_x`, `y = egcd_y` (three pure operations over the same operands) |
| exact rational `p/q` | a pair of integers; add `= (ap*bq + bp*aq)/(aq*bq)` reduced by `gcd` |

# 5. Complex Operations

Operands are complex numbers (`vec(f32, 2)` or `vec(f64, 2)`) of one type (rule `V12.33` for the operand shape, `V12.31` for differing types); the result is a complex number of the same type except `cabs` and `carg` (result is the lane float type) and `cmake` (two equal floats `f32` or `f64` give the complex type). A literal real constant in a derivative template means the complex number (v, 0).

| Opcode | Mnemonic | Operands | Class | Semantics |
| :-: | :--- | :-: | :-: | :--- |
| `1D0` | `cadd` | `vv` | C0 | (a.re+b.re, a.im+b.im) |
| `1D1` | `csub` | `vv` | C0 | componentwise difference |
| `1D2` | `cmul` | `vv` | C1 | (ar*br - ai*bi, ar*bi + ai*br); each component correctly rounded from the real expression within 1 ulp |
| `1D3` | `cdiv` | `vv` | C2 | a/b with scaling against overflow (Smith) |
| `1D4` | `cneg` | `v` | C0 | (-re, -im) |
| `1D5` | `cconj` | `v` | C0 | (re, -im) |
| `1D6` | `cabs` | `v` | C1 | hypot(re, im); result is the lane float type |
| `1D7` | `carg` | `v` | C1 | atan2(im, re); result is the lane float type |
| `1D8` | `cexp` | `v` | C2 | e^re (cos im, sin im) |
| `1D9` | `clog` | `v` | C2 | (log |z|, arg z), principal branch |
| `1DA` | `csqrt` | `v` | C2 | principal square root |
| `1DB` | `cpow` | `vv` | C4 | exp(w log z), principal branch; cpow(0,0)=1 |
| `1DC` | `csin` | `v` | C2 | sine of a complex number |
| `1DD` | `ccos` | `v` | C2 | cosine |
| `1DE` | `ctan` | `v` | C2 | tangent |
| `1DF` | `csinh` | `v` | C2 | hyperbolic sine |
| `1E0` | `ccosh` | `v` | C2 | hyperbolic cosine |
| `1E1` | `ctanh` | `v` | C2 | hyperbolic tangent |
| `1E2` | `casin` | `v` | C4 | arc sine, principal branch |
| `1E3` | `cacos` | `v` | C4 | arc cosine, principal branch |
| `1E4` | `catan` | `v` | C4 | arc tangent, principal branch |
| `1E5` | `casinh` | `v` | C4 | inverse hyperbolic sine |
| `1E6` | `cacosh` | `v` | C4 | inverse hyperbolic cosine |
| `1E7` | `catanh` | `v` | C4 | inverse hyperbolic tangent |
| `1E8` | `cmake` | `vv` | C0 | the complex number (re, im) from two floats |

Principal branches follow the conventions of the C99 complex library for the cuts on the negative real axis; the sign of a zero imaginary part selects the side of the cut.

# 6. Typing Rules, Encoding and Text

| Rule | Condition |
| :--- | :--- |
| `V12.30` | a float math operation (`160` to `1B7`) whose operand is not a float |
| `V12.31` | operands of one operation of different types |
| `V12.32` | a number theory operation (`1B8` to `1C4`) whose operand is not an integer |
| `V12.33` | a complex operation whose operand is not `vec(f32, 2)` or `vec(f64, 2)`, or `cmake` operands that are not two equal `f32` or `f64` |

Encoding: `FE`, the ULEB opcode, then one ULEB value distance per operand (template `v`); there is no flags byte, no immediate and no type operand, so there is exactly one encoding of each operation. Text spelling: the mnemonic of the tables, operands in parentheses: `(%v1, %v2) -> %v3 : fpow`. The text parser looks the name up in the operation table (512 slots), so no parser change was needed. Canonical form: the rules of document 9 apply unchanged (pure results that are unused are not allowed in the canonical level; the commutative operations are not reordered by the canonical level, the link pass of Section 8 does that).

# 7. The Derivative Rule Table

The package `platform/vbf/gradient_rules` (`vpi.vtra`, import `$vbf::gradient_rules`) holds one row per operation or pattern. The table is data: `rules.table` (tab separated), `gen_rules.sh` generates `rules_data.vtra`, `check_rules.sh` fails when the generated file is stale. Accessors: `vbf_gr_count`, `vbf_gr_find(name)`, `vbf_gr_op`, `vbf_gr_family`, `vbf_gr_arity_of`, `vbf_gr_class`, `vbf_gr_partial(row, k)`, `vbf_gr_note`, `vbf_gr_is_diff`, `vbf_gr_covers(opcode)`; `vbf_gr_validate_all` checks every template (operations exist in the operation table, argument counts equal the template arity, `a<k>` below the row arity).

**Row**: `op`, `family` (`arith elem special complex integer control convert vector transform loop`), `arity`, `class`, `d0` `d1` `d2`, `note`.

**Partial expressions** are prefix expressions over VBF mnemonics: `a0 a1 a2` the arguments, `r` the primal result, `ct` the cotangent, a number a constant of the result type, `pred.<name>` a comparison predicate on the arguments (select conditions), the text `numeric` the numeric central difference rule `(f(x+h)-f(x-h))/(2h)` for that argument (method tag `numeric` of Section 11), `-` no rule.

**Forms.** The forward mode tangent of a result is the sum over arguments of `t_i * d_i`; the reverse mode adjoint of argument `i` is `ct * d_i`. Complex rows: the class `holomorphic` gives the Wirtinger derivative `df/dz` as `d0` (forward `t * d0`, reverse `ct * conj(d0)`); `antiholomorphic` (`cconj`) has `df/dz = 0` and `df/dzbar = 1` (reverse `conj(ct)`); `real_valued` (`cabs`, `carg`) has a real result: the adjoint on the two lanes is `ct * d0` without the conjugate; `structural` (`cmake`) moves lanes. The convention is the one of PyTorch and JAX: the gradient of a real loss with respect to `z` is the conjugate Wirtinger derivative.

**Classes** and their meaning for the engine:

| Class | Meaning |
| :--- | :--- |
| `exact` | differentiable where the primal is defined; the notes give the domain |
| `piecewise` | differentiable almost everywhere; the note names the subgradient convention at the kink (ties of `fmin` and `fmax` go to the first operand; `fabs` at 0 uses sign(0)=0; `select` passes the adjoint to the taken arm) |
| `zero` | derivative zero almost everywhere (`ffloor`, `fceil`, `fround`, `ftrunc`, `fsign`, float to integer conversions); a surrogate gradient is an explicit option of the engine |
| `numeric` | no closed form operation exists for the derivative: numeric central difference |
| `nondiff` | discrete: integer operations, comparisons, integer sources of conversions; a float path through them is an error unless cut explicitly |
| `holomorphic`, `antiholomorphic`, `real_valued`, `structural` | complex rows as above |
| `linear_operator` | transform rows: `d0` the adjoint (vector Jacobian product), `d1` the inverse relation, notes the kernel derivative |
| `loop_rule` | series, product, scan, recurrence and limit loops (Section 7.2) |

## 7.1 Content

| Family | Rows | Content |
| :--- | :-: | :--- |
| `arith` | 13 | `fadd fsub fmul fdiv frem fremainder fma fneg fabs fsqrt fcopysign fmin fmax` |
| `elem` | 31 | exp, log, trigonometric, hyperbolic and inverse, pow, atan2, hypot, rounding, logistic, softplus, sinc |
| `special` | 35 | erf family, gamma family, Bessel (`j0 j1 y0 y1 i0 i1 k0 k1`, real order `j y`), exponential and trigonometric integrals, Fresnel, Airy, Lambert W, elliptic K and E, zeta, Hurwitz zeta, beta family, polylog, incomplete gamma and beta |
| `complex` | 25 | all complex operations |
| `integer` | 13 | all number theory operations (class `nondiff`) |
| `control` | 2 | `fcmp` (`nondiff`), `select` |
| `convert` | 6 | `fcvt sitofp uitofp fptosi fptoui bitcast` |
| `vector` | 20 | elementwise rules (`vec.add` to `vec.fma`, `vec.fmin`, `vec.fmax`, `vec.select`), reductions (`vec.reduce.add mul min max`, `vec.fdot`), lane moves (`vec.splat extract insert shuffle`) |
| `transform` | 25 | `dft idft fft ifft fft2 fftn dtft wht dwt idwt hilbert radon convolve correlate cumsum fourier ifourier laplace ilaplace ztrans iztrans mellin imellin hankel ihankel` |
| `loop` | 7 | `loop.sum loop.product loop.scan loop.recurrence loop.limit loop.partial_fraction loop.approximation` |

Total 177 rows: classes `exact` 78, `holomorphic` 21, `linear_operator` 25, `nondiff` 17, `piecewise` 13, `zero` 7, `loop_rule` 7, `numeric` 4, `real_valued` 2, `structural` 2, `antiholomorphic` 1. Every operation of the ranges `68` to `70`, `160` to `1B7`, `1B8` to `1C4` and `1D0` to `1E8` has a row (checked by the test `check_gradient_rules`).

## 7.2 Loops, Series and Recurrences

A loop of VBF is a cycle of blocks; the loop carried values are the block parameters of the loop header (document 5). The rows `loop.*` fix how the engine treats them:

| Pattern | Mapping to blocks | Reverse rule |
| :--- | :--- | :--- |
| `loop.sum` | accumulator is a header parameter, one `fadd` per iteration | the cotangent of the sum is broadcast to every term; no tape for the accumulator |
| `loop.product` | accumulator parameter, one `fmul` per iteration | prefix and suffix products (no division when a factor is zero) |
| `loop.scan` | accumulator parameter plus one output per iteration | reverse order sweep of the cotangents |
| `loop.recurrence` | state parameters `x_n`, body computes `x_(n+1) = g(x_n, theta)` | `lambda_n = (dg/dx)^T lambda_(n+1)`, `grad_theta += (dg/dtheta)^T lambda_(n+1)` |
| `loop.limit` | the stopping test is a `brif` on a tolerance or a count | derivative of the limit is the limit of the derivatives under uniform convergence, recorded with the tolerance; numeric central difference as the fallback |

Checkpoint policy hooks are data of the engine, not of VBF: `store_all`, `recompute_all`, `binomial(k)` (a policy per loop header, chosen from the residual size of the body). `canonical_dataflow` does not model loops (Section 8): functions with several blocks have no semantic hash.

# 8. The Link Pass canonical_dataflow

`platform/vbf/link/passes/dataflow.vtra`. Input: a module and a local function of one block that returns a value and uses only pure operations. Steps: (1) `vbf_cd_prepare` inlines calls of small pure leaf functions (the inliner of Section 4 of document 25, repeated until nothing changes, at most 8 rounds, so call chains of depth 8 unify); (2) the body becomes an expression DAG: parameters by position, constants by type and bit pattern, operation nodes shared when equal (hash consing); copies and temporaries vanish; (3) while the nodes are built the rewrites below are applied; (4) operands of commutative operations are ordered by a structural key (a 64 bit hash of the node's kind, type, payload and operand keys); (5) the DAG is numbered in post order from the returned value and serialized: the normal form (`vbf_cd_normal_form`).

Rewrites by flag (`vbf_cd_default_flags` is 7):

| Flag | Class | Rewrite | Exactness |
| :-: | :-: | :--- | :--- |
| 1 | A | `fsub(a, b) = fadd(a, fneg(b))` | exact in IEEE 754 |
| 1 | A | `fneg(fneg(a)) = a`; `fabs(fabs(a)) = fabs(a)`; `fabs(fneg(a)) = fabs(a)`; `fneg` and `fabs` of a constant flip or clear the sign bit | exact |
| 1 | A | `a * 1 = a`, `1 * a = a`, `a / 1 = a`, `a + (-0) = a` (so `a - 0 = a`) | exact |
| 1 | A | `fpow(a, 2) = fmul(a, a)`, `fpow(a, 1) = a`, `fpow(a, 0) = 1`, `fpow(a, -1) = 1 / a` | exact by definition of `fpow` (Section 3) |
| 1 | A | exact points of unary functions at the constants 0 and 1 (`fexp(0) = 1`, `flog(1) = 0`, `fsin(0) = 0`, `fcos(0) = 1`, `fsqrt(0) = 0`, `fsqrt(1) = 1`, `ftanh(0) = 0`, `flogistic(0) = 1/2`, and the others of the code) | exact (the functions are exact there by their class) |
| 1 | A | commutative operand order for `fadd fmul fhypot fmin fmax fbeta flbeta`, integer `add.wrap mul.wrap and or xor gcd lcm clmul clmulh`, the first two operands of `addmod mulmod`, `cadd cmul`, `vec.add vec.mul vec.fmin vec.fmax` | exact |
| 2 | B | `fpow(e, a) = fexp(a)` with `e` the constant nearest to e in the type; `fpow(2, a) = fexp2(a)` | equal as real functions; within the accuracy class of `fexp` |
| 2 | B | `1 / (1 + fexp(-y)) = flogistic(y)` (the addends in either order); `flog(1 + fexp(y)) = fsoftplus(y)` | equal as real functions; `flogistic` and `fsoftplus` are the stable forms (no overflow) |
| 4 | C | `a + 0 = a` (differs from IEEE only when `a` is `-0`: the result sign of a zero) | equal except the sign of a zero result |

The pass reports status 2 for a function with several blocks or without a returned value and status 3 for an operation outside the pure subset (memory, atomic, call that did not inline, branch, global address, aggregate constants, more than three value operands). It does not rewrite the module body: the output is the normal form and the hash (Section 9). A producer that wants canonical bodies emits the form of the normal form itself.

**Analytical Signature Capture & Direct DAG Construction (`adv-math-calc` generalization):** To cover all 4 `adv-math-calc` domains (`calculus/` gradients/integrals/limits/residues/ODE/PDE, `transforms/` Fourier/Laplace/Z/Mellin/Wavelet/NTT, `discrete/` difference eqs/sums/boolean/logic/proofs/sets/graphs, `math/` series/polys/linalg/optimization), `canonical_dataflow`, `SEMH` (43), and `GRAD` (42) generalize beyond pure single-block functions to capture analytical signatures and construct canonical DAGs directly for:
- **Classes (`$cls`) & `$struct`**: method/field projections lowered to pure structural DAG nodes keyed by canonical field/method index.
- **`$piecewise`**: predicated branch/select trees normalized into canonical `select` / `pred.<name>` DAG nodes with ordered condition keys.
- **`$pl` / `$ppl` pipelines**: staged pipeline compositions (`0x01` Fast-Ctrl / `loop.scan` / `linear_operator` stages) fused into a single dataflow DAG when stages are pure.
- **`$stmac`**: deterministic state machines (`GRAPH` / `stmac.step`) represented by transition-table DAGs and `loop.recurrence` signatures.
- **`$tensor` / `$poly`**: dense/strided tensor kernels and polynomial Horner/Clenshaw expressions backed by UVCF (`Domain 6` / `Domain 0`) bulk coefficient arrays.

# 9. The Semantic Hash

`vbf_semantic_hash(m, function index, flags, out32, d)` = SHA-256 of the string `VBFsem1` and the normal form. The normal form is: ULEB-free fixed width little endian fields: `nparams` (4 bytes), the type signature of every parameter (8 bytes each), the type signature of the result (8 bytes), the node count (4 bytes), then per node in post order the kind (2 bytes: the opcode, `1000` parameter, `12` float constant, `10` integer constant), the type signature (8), the payload (8: parameter index, constant bits, or the mixed non-value operands), the operand count (1), the operand node indexes (4 each), and the index of the returned node (4). Type signatures are row independent: tag, then the field (integer width, float kind, vector element and lane count). The hash does not depend on variable names, block order, temporaries, value numbering, entity numbers, type row order or constant pool order; two calls are equal exactly when the DAGs are equal. A key collision of the 64 bit structural key (probability about 2^-64 per pair) can only change the order of two commutative operands; it never makes two different functions equal.

The hash is recorded in the optional section `SEMH` (Section 11) and in the DCVBF records `RALT` ([`../dcvbf/22-alternative-source-forms.md`](../dcvbf/22-alternative-source-forms.md)). `vbf_cd_same(m, f, n, g, flags, d)` compares two functions of two modules.

# 10. Guarantees and Non-Guarantees

**Guaranteed** (flags 1): two functions unify when their DAGs are equal after: inlining of pure leaf callees; copy propagation; `a - b` against `a + (-b)`; double negation; `x * x` against `x ** 2` (`fpow(x, 2)`); neutral elements `*1`, `/1`, `+(-0)`; the exact points of the unary functions; and the commutative operand order. With flag 2: `exp(x)` against `e ** x` and `2 ** x` against `exp2(x)`; the four forms of the logistic function (library call mapped to `flogistic`, inline `1 / (1 + exp(-x))`, temporaries, definition plus call). With flag 4: `0 - x` against `-x`.

**Indirect calls**: a `call.ind` is an opaque node keyed by the callee node, the argument nodes (at most two) and the signature of the function type; the callable parameter stays a parameter, so two functions with the same dataflow over a callable parameter unify. Two `call.ind` with equal operands are one node (a callable is assumed pure for identification); a `faddr` operand or a `void` indirect call is outside the subset (status 3). **Not guaranteed**: any floating point reassociation or redistribution (`(a + b) + c` against `a + (b + c)`, `a * (b + c)` against `a*b + a*c`), `a + 0` against `a` without flag 4, `a * 0` against `0` (NaN and infinity), `a / b` against `a * (1 / b)`, `sqrt(x)` against `pow(x, 0.5)` (signed zero and `-inf`), `fma(a, b, c)` against `a*b + c` (contraction is a flag byte of the operands and is part of the hash), identities valid only on a domain (`log(exp(x))`, `sin(x)^2 + cos(x)^2`), loops, functions with several blocks, calls that do not inline (imports, recursion, functions with branches), numeric constant folding of arithmetic on literals (not done: the library has no bit reinterpretation of floats), integer wrap forms against their checked forms. Two forms that this list does not cover may get different hashes: a different hash proves nothing, an equal hash is a proof of equal dataflow (up to the class B and C identities when their flags are on).

# 11. Optional Sections GRAD and SEMH

Both are non-core (kinds from 32): they are in the full hash only, so the core hash and every signature over it are unchanged; the header flag `HAS_DEBUG` is set, the section flag `OPTIONAL` is set, the reader (`vbf_read`) accepts them and ignores their content, they are optional and never needed for code generation. They are written to an existing canonical file with `vbf_ext_attach(data, kind, payload, out, n, d)` (replace or add; the core hash bytes of the header stay equal, the full hash is recomputed), read with `vbf_ext_get`.

| Kind | Name | Content |
| :-: | :--- | :--- |
| 42 | `GRAD` | function to derivative links |
| 43 | `SEMH` | semantic hashes per function |

## 11.1 GRAD

`platform/vbf/grad_link/grad.vtra`. Payload: ULEB row count, rows by strictly ascending function uid: ULEB (uid minus the previous uid minus one, the first absolute), ULEB derivative uid, byte `mode`, byte `method`, ULEB `wrt`, and for mode 3 eight bytes (little endian) of the `float64` step `h`. One row per function.

| Mode | Name | Derivative signature |
| :-: | :--- | :--- |
| 0 | same | the signature of the function: the derivative with respect to parameter `wrt` (the CSV column `vetra_derivative_segment` with method exact, approx or lookup) |
| 1 | forward | parameters of the function, then one tangent per parameter (same types), result of the type of the function result (the tangent of the result) |
| 2 | reverse | parameters of the function, then the cotangent of the result, result of the type of parameter `wrt` (the adjoint of that parameter) |
| 3 | numeric | the signature of the function; the derivative function computes the central difference `(f(x+h) - f(x-h)) / (2h)` with the recorded step `h` |

| Method | Name | |
| :-: | :--- | :--- |
| 0 | exact | closed form derivative |
| 1 | approx | series, rational or other approximation |
| 2 | lookup | table with interpolation |
| 3 | numeric | numeric central difference; holds exactly when mode is 3 |

Rules (check name `grad`): `V18.10` malformed payload (trailing bytes, count 0 or above 256, reserved mode or method, `fn` equal to the derivative, mode 3 with a method other than numeric or the reverse, step not a positive finite number, a step present in another mode, rows not ascending); `V18.11` an entity that is not a function (local or imported); `V18.12` `wrt` beyond the parameters, or the differentiated parameter or the result not float typed (floats and vectors of floats, so complex numbers qualify); `V18.13` parameter count or parameter types of the derivative do not match the mode; `V18.14` result type of the derivative does not match the mode. Text form: `grad @e3 -> @e4 reverse approx wrt 0` and, for mode 3, ` h 0x3f50624dd2f1a9fc`; `vbf_grad_text` and `vbf_grad_parse` are inverse.

Maintenance by the link passes: before dead code elimination `vbf_grad_mark_keep` marks the derivative entities of kept or exported functions as KEEP (the derivative function stays alive with its function); after a pass that renumbers entities (dead code elimination, merge) `vbf_grad_renumber(g, map, n)` maps the rows, drops the rows of removed functions and returns 1 when a kept function lost its derivative. The module model of this library holds no optional section, so the passes do not call these functions by themselves: the driver that owns the section bytes does (Section 16).

## 11.2 SEMH

`platform/vbf/grad_link/semh.vtra`. Payload: ULEB row count, one byte of flags (the `canonical_dataflow` flags the hashes were taken with, 0 to 7), rows by ascending function uid: ULEB (uid delta as in `GRAD`), 32 bytes hash. `vbf_semh_build(m, flags, s, d)` runs `vbf_cd_prepare` and records every function that builds (functions outside the pure subset get no row); `vbf_semh_check` recomputes and compares (`V18.21`); `V18.20` malformed payload. Because `vbf_cd_prepare` inlines, a module that is to carry its `SEMH` is hashed before the inlining takes effect on the written module: build the section from a copy.

# 12. Reading Hex Cells: module_hex

`platform/vbf/module_hex` (import `$vbf::module_hex`) validates the hex cells `vbf_hex_segments` and `vbf_hex_derivative` of `docs/adv-math-calc/calculus/grad/derivatives-unified.csv`. `vbf_hex_decode` (digits of either case, optional `0x`, white space ignored; statuses 1 bad digit, 2 odd digits, 3 too large, 4 empty), `vbf_hex_encode`, `vbf_hex_next` (segments of one cell are separated by `|` or `;`), `vbf_hex_verify(hex, level, report, diag)` (decode, `vbf_read`, `vbf_verify` at the safe (0) or canonical (1) level, the semantic hash of every pure function), `vbf_hex_line` (`ok bytes=N sections=N functions=N core=<64 hex> sem=N` or `err status=N`), `vbf_hex_listing` (the VBF text).

# 13. Front End Mapping

`vdk/frontend/intrinsics/fmath.vtra` maps call names to mnemonics (`exp log sin cos tan asin acos atan sinh cosh tanh asinh acosh atanh cbrt erf erfc erfinv lgamma tgamma digamma floor ceil round trunc sign sigmoid logistic softplus sinc exp2 expm1 log1p log2 log10 pow atan2 hypot fmin fmax copysign fmod remainder beta lbeta polylog gammainc gammaincc bessel_j bessel_y hurwitz_zeta betainc` and the unary special functions with the names of the mnemonics without the leading `f`); `vdk/frontend/expressions/fmath.vtra` lowers the call (one hook in `lower.vtra`: a function defined in the unit wins, then `cv_intr_fmath`). Operands must be float values of one type. The converter does not yet emit complex or number theory operations (it has no complex type; integer calls stay open).

# 14. Lowering

None. `vdk/lowering` matches mnemonics by name and refuses every operation of this file with `ERR_LOWER_OP_UNSUPPORTED` (9345, `operation not lowered: <mnemonic>`); `vdk/lowering/GAPS.md` lists them.

# 15. Tests

`tests/platform/vbf`: `check_fmath` (verifier accept of one listing with every class and rejection of V12.30 to V12.33 and an unknown mnemonic), `check_gradient_rules` (lookups, validation, coverage, malformed templates), `check_dataflow` (the four sigmoid forms from the front end, commuted products, the square against the power of two, mulmod and complex forms), `check_grad_link` (GRAD and SEMH codecs, strictness, attach, verifier rules, keep and renumber), `check_module_hex`, `check_catalog` (document 31). `tests/platform/dcvbf/check_alt` (RALT and RDER, Section 5 of document 22).

# 16. Status and Open Items

See [`30-math-domain-requirements-matrix.md`](30-math-domain-requirements-matrix.md) for the domain coverage and the deferred list. Open: machine lowering and kernels; numeric folding of literal arithmetic; the merge and the link driver carrying `GRAD` and `SEMH` (dead code elimination maintains them since the module model holds the payloads, document 31 Section 8); `canonical_dataflow` on functions with branches and loops; complex and integer calls in the front end; exact rationals, decimals and wide integers as types.
