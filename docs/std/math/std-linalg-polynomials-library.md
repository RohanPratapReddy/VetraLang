# LINALG PACKAGE MEMBER: UNIVARIATE & MULTIVARIATE POLYNOMIALS & ALGEBRAIC IDEALS ($std::linalg::poly)

- **NOTE**: Member #5 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::poly` (complete **`numpy.polynomial`** parity across `ABCPolyBase`, `Polynomial`, `Chebyshev`, `Legendre`, `Laguerre`, `Hermite`, `HermiteE`, and all 7 functional submodules `polyutils`, `polynomial`, `chebyshev`, `legendre`, `laguerre`, `hermite`, `hermite_e`, plus legacy `poly1d` & multivariate Groebner ideals), connecting seamlessly with [`$std::transforms`](std-transforms-library.md) (`FFT`/`NTT` fast polynomial multiplication) and [`$std::advmath::roots`](std-advmath-roots-optimize-library.md) (`AberthEhrlich`/Sturm root finding).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (coefficient order)**: every API in this document stores coefficients in **ascending** order (`c[0] + c[1] x + ...`), as in `numpy.polynomial`. The root-finding doc [`std-advmath-roots-optimize-library.md`](std-advmath-roots-optimize-library.md) takes **descending** order (`coeffs_desc`, as `numpy.roots`); `Poly::to_desc()` / `Poly::from_desc()` convert (an `$arr` reverse, `O(d)`), and `Poly::roots` performs the conversion internally. The legacy `Poly1d` is the only descending-order type here (matching `numpy.poly1d`).
- **NOTE (execution model)**: every function in this library is pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE). The few operations that can run for a long time (`groebner_basis`, `factor_over_z`, `gauss_nodes` above degree 2^14, `fit` with more than 2^20 samples) have `*_async` twins that return `$handle[Result[T, PolyAlgebraError]]` and yield to the `$tc` between S-pair reductions / Hensel steps / row blocks. Memory: coefficient arrays live in `$tier0_cache` up to 32 KiB, otherwise `$tier2_dram`; the library never uses `$tier1_vram`/`$tier3_cxl`/`$tier4_zram`/`$tier5_storage` directly.

## Table of Contents

1. Polynomial Bases, Full Arithmetic, Calculus & Matrix Polynomials
2. Polynomial GCD, Resultants, Partial Fractions & Multivariate Groebner Bases; 2A. Complete `numpy.polynomial` Parity
3. Rational Functions, Padé Approximants, Sturm Sequences & Finite-Field Polynomials
4. Polynomial Euclidean / Groebner Basis Pipeline & Formal `$stmac` Specification
5. End-to-End Worked Example
6. Complete API Reference Addendum — Submodule Signatures, Edge Cases & Benchmarks
7. Factorisation, Interpolation, Piecewise & Bernstein Polynomials (new)
8. Error Model, Execution Classes, Numerics, Testing & `$export`
9. Upstream Parity Table and Migration (C/C++/Java/Python/Rust -> Vetra)

---

# 1. POLYNOMIAL BASES, FULL ARITHMETIC, CALCULUS & MATRIX POLYNOMIALS (`$std::linalg::poly`)

| Feature / Operation | Supported Bases & Algorithms | Notes & Complexity |
| :--- | :--- | :--- |
| **Orthogonal & Standard Bases (`PolyBasis`)** | `PowerMonomial` ($x^k$), **`ChebyshevT`** ($T_k(x)$), **`LegendreP`** ($P_k(x)$), **`HermiteH`** ($H_k(x)$), **`LaguerreL`** ($L_k(x)$), **`BernsteinBezier`**, `NewtonDividedDiff` | Basis conversion via Clenshaw / three-term recurrence; conversion between *different* bases is exact in exact scalar types and loses $\sim\kappa$ digits in `float64` (see Section 8.4) |
| **Polynomial Arithmetic (`+`, `-`, `*`, `divmod`, `pow`)** | Direct, Karatsuba, & **$O(N\log N)$ `FFT` / `NTT`** multiplication; exact **Euclidean `divmod` ($P = Q\cdot D + R$)**; `compose(P, Q)` | Supports `float64`, `cmplx-float64`, exact `i128`, `Ratio`, & finite field $\mathbb{Z}_p$ |
| **Evaluation (`eval`, `polyval_matrix`)** | Horner / Clenshaw summation (`eval`), synthetic division with $1\text{st}/k\text{-th}$ derivs, Paterson–Stockmeyer **$P(A)$ matrix evaluation** | Powers matrix functional calculus & Cayley–Hamilton verification |
| **Calculus & Least-Squares Fitting** | Formal `deriv(k)`, formal `integ(k)`, **`polyfit`** (Vandermonde / Chebyshev QR weighted least-squares), Lagrange & Hermite-Birkhoff interpolation | Numerically immune to ill-conditioned Vandermonde when Chebyshev basis is selected |

## 1.1 Three-term recurrences, norms and Clenshaw summation

All five orthogonal families satisfy $B_{k+1}(x)=(\alpha_kx+\beta_k)B_k(x)-\gamma_kB_{k-1}(x)$; `Poly::eval` in a non-monomial basis uses the backward Clenshaw recurrence ($b_{n+1}=b_{n+2}=0$, $b_k=c_k+(\alpha_kx+\beta_k)b_{k+1}-\gamma_{k+1}b_{k+2}$, value $c_0B_0+b_1(\ldots)$), `O(d)` and numerically stable (error $O(\varepsilon\,d)$ on $|x|\le1$ for Chebyshev, vs. $O(\varepsilon\,\kappa)$ for monomial Horner of the converted series).

| Family | Interval / weight $w(x)$ | $\alpha_k,\ \beta_k,\ \gamma_k$ | $\int B_k^2w\,dx$ |
| :--- | :--- | :--- | :--- |
| Chebyshev $T_k$ | $[-1,1]$, $(1-x^2)^{-1/2}$ | $2,\ 0,\ 1$ ($T_1=x$) | $\pi$ ($k=0$), $\pi/2$ |
| Legendre $P_k$ | $[-1,1]$, $1$ | $\tfrac{2k+1}{k+1},\ 0,\ \tfrac{k}{k+1}$ | $\tfrac{2}{2k+1}$ |
| Laguerre $L_k$ | $[0,\infty)$, $e^{-x}$ | $-\tfrac1{k+1},\ \tfrac{2k+1}{k+1},\ \tfrac{k}{k+1}$ | $1$ |
| Hermite (physicists') $H_k$ | $(-\infty,\infty)$, $e^{-x^2}$ | $2,\ 0,\ 2k$ | $\sqrt\pi\,2^kk!$ |
| Hermite (probabilists') $He_k$ | $(-\infty,\infty)$, $e^{-x^2/2}$ | $1,\ 0,\ k$ | $\sqrt{2\pi}\,k!$ |

Known values used in tests: $T_5(x)=16x^5-20x^3+5x$, $P_4(x)=\tfrac18(35x^4-30x^2+3)$, $H_3(x)=8x^3-12x$, $He_3(x)=x^3-3x$, $L_2(x)=\tfrac12(x^2-4x+2)$. Chebyshev nodes of the first kind: $x_j=\cos\tfrac{(2j+1)\pi}{2n}$; of the second kind (extrema): $x_j=\cos\tfrac{j\pi}{n-1}$.

## 1.2 Core `Poly[T]` type

(See the type listing in Section 2; this subsection fixes semantics.) `Poly` normalises on construction: trailing zero coefficients (exact zero for exact types, `|c| <= tol` only when `trim(tol)` is called explicitly for floating types) are removed except that the zero polynomial is stored as `[0]` with `degree() == -1`. All binary operations require identical `basis`; mixed-basis operands produce `Err(ERR_POLY_DOMAIN_WINDOW_MISMATCH)` in the `ABCPolyBase` classes and an implicit exact conversion to the left operand's basis in `Poly[T]` when `T` is an exact type (`i128`, `Ratio`, `FiniteFieldPoly` element) — never for `float64` to avoid silent loss of accuracy.

---

# 2. POLYNOMIAL GCD, RESULTANTS, PARTIAL FRACTIONS & MULTIVARIATE GROEBNER BASES

- **Euclidean Algebra**: Exact Polynomial **`gcd`**, **`lcm`**, and **Extended Euclidean Algorithm `xgcd(P, Q)`** returning Bézout cofactors $U P + V Q = G$ (`GCD`), **Sylvester Resultant** & **Discriminant** (detects multiple roots or common roots of two polynomials without factoring), and **Yun Square-Free Factorization**.
- **Rational Functions & Partial Fractions (`PolyRational`)**: Exact rational simplification $P(x)/Q(x)$, **Heaviside / Partial Fraction Expansion (`partial_fractions` / `residue`)** extracting poles, multiplicities, residues, and direct term (feeding [`$std::transforms::laplace`](std-transforms-library.md) and `$std::transforms::z_transform`).
- **Multivariate Polynomials (`MultiPoly[T]`) & Algebraic Ideals**: Sparse monomial-exponent dictionary supporting **Lex**, **Graded Lex (`grlex`)**, and **Graded Reverse Lex (`grevlex`)** term orderings, Multivariate Division, **Buchberger's Algorithm (`groebner_basis`)** solving multivariate polynomial systems exactly.
- **Matrix Characteristic & Minimal Polynomials**: `characteristic_poly(A)` via Faddeev–LeVerrier / Hessenberg Krylov, and exact `minimal_poly(A)`.

## 2.1 Algorithm choices and exactness

| Operation | Algorithm | Cost | Exactness |
| :--- | :--- | :--- | :--- |
| `gcd`, `xgcd` over a field (`Ratio`, $\mathbb F_p$) | classical Euclid with monic normalisation | $O(d^2)$ | exact |
| `gcd` over `i128`/$\mathbb Z$ | primitive PRS (subresultant) to avoid coefficient explosion, content via integer gcd | $O(d^2)$ ring ops, coefficients bounded by Hadamard | exact; `Err(ERR_POLY_ALGEBRA_OVERFLOW)` if a coefficient exceeds `i128` (switch to `BigInt` scalar) |
| `gcd` over `float64` | **approximate gcd** (ε-gcd): Euclid with tolerance `tol <- 1e-10 * max|c|` via the Sylvester-matrix SVD (smallest singular value below tol defines the gcd degree) | $O(d^3)$ | numerically defined; result carries `gcd_degree` and `residual` |
| `resultant` (exact) | subresultant PRS | $O(d^2)$ | exact; for `float64` use `resultant_float` (Sylvester determinant by LU with scaling; warns when $\kappa(S)>10^{12}$) |
| `discriminant` | $\mathrm{disc}(p)=(-1)^{d(d-1)/2}\,\mathrm{res}(p,p')/\mathrm{lc}(p)$ | as resultant | exact. Examples: $ax^2+bx+c$: $b^2-4ac$; $x^3+px+q$: $-4p^3-27q^2$ |
| `square_free_yun` | Yun's algorithm (char 0); over $\mathbb F_p$ with $p$-th-root step | $O(d^2)$ | exact |
| `characteristic_poly(A)` | Faddeev–LeVerrier ($O(n^4)$ exact, small $n$) or Hessenberg + Krylov ($O(n^3)$, `float64`) | selected by `n <= 16` | |
| `groebner_basis` | Buchberger with normal selection strategy, product and chain criteria; `F4`-style linear algebra batching when `num_vars >= 6` | doubly exponential worst case | exact; termination bounded by `max_degree` option |

```vetra
$enum: PolyBasis         { PowerMonomial, ChebyshevT, LegendreP, HermiteH, LaguerreL, BernsteinBezier, NewtonBasis }
$enum: MonomialOrder     { Lexicographic, GradedLex, GradedRevLex }

$struct: Poly[T <- float64] {
    $arr[T] coeffs;                         # Ascending c[0] + c[1]*B_1(x) + ... + c[d]*B_d(x)
    PolyBasis basis <- PolyBasis::PowerMonomial;

    $mtd: "from_coeffs"(&$arr[T] c, PolyBasis basis <- PolyBasis::PowerMonomial) -> Poly[T];
    $mtd: "from_roots"(&$arr[cmplx-float64] roots, T leading_scale <- 1.0) -> Poly[cmplx-float64];
    $mtd: "degree"() -> i64;
    $mtd: "convert_basis"(PolyBasis target) -> Poly[T];
    $mtd: "to_desc"() -> $arr[T];               # descending order for $std::advmath::roots
    $mtd: "from_desc"(&$arr[T] c_desc) -> Poly[T];
    $fn:"eval"(T x) -> T;       # Horner / Clenshaw recurrence
    $fn:"eval_many"(&$arr[T] xs) -> $arr[T];   # vectorised, SIMD lanes across xs
    $fn:"polyval_matrix"(&Mat[float64] A) -> Mat[float64];
    $fn:"add"(&Poly[T] rhs) -> Poly[T];
    $fn:"sub"(&Poly[T] rhs) -> Poly[T];
    $fn:"mul"(&Poly[T] rhs) -> Poly[T]; # Auto-dispatches Karatsuba or FFT/NTT
    $fn:"divmod"(&Poly[T] divisor) -> Result[(Poly[T] quotient, Poly[T] remainder), PolyAlgebraError];
    $fn:"compose"(&Poly[T] inner_q) -> Poly[T];
    $fn:"deriv"(u32 order <- 1) -> Poly[T];
    $fn:"integ"(u32 order <- 1, T const_c <- 0.0) -> Poly[T];
    $fn:"roots"() -> Result[$arr[cmplx-float64], PolyAlgebraError]; # Aberth-Ehrlich / Companion
    $fn:"taylor_shift"(T a) -> Poly[T];        # p(x + a) in the monomial basis, O(d^2) (or O(d log d) via FFT for exact types)
    $fn:"reverse"() -> Poly[T];                  # x^d p(1/x)
    $fn:"root_bound_cauchy"() -> float64;        # 1 + max|c_i/c_d|; Fujiwara bound via root_bound_fujiwara
}

$struct: PartialFractionTerm {
    cmplx-float64 pole;
    u32 multiplicity;
    $arr[cmplx-float64] residues;           # c_1/(s-p) + c_2/(s-p)^2 + ...
}

$struct: MultiPoly[T <- float64] {
    u32 num_vars;
    MonomialOrder order <- MonomialOrder::GradedRevLex;
    $map[$arr[u32], T] terms;               # Exponent tuple -> coefficient
}

$cls: "PolyAlgebra" {
    $mtd: "gcd"[T](&Poly[T] a, &Poly[T] b) -> Result[Poly[T], PolyAlgebraError];
    $mtd: "lcm"[T](&Poly[T] a, &Poly[T] b) -> Result[Poly[T], PolyAlgebraError];
    $mtd: "xgcd"[T](&Poly[T] a, &Poly[T] b) -> Result[(Poly[T] g, Poly[T] u, Poly[T] v), PolyAlgebraError];
    $mtd: "resultant"(&Poly[float64] p, &Poly[float64] q) -> float64;
    $mtd: "discriminant"(&Poly[float64] p) -> float64;
    $mtd: "square_free_yun"(&Poly[float64] p) -> $arr[(Poly[float64] factor, u32 mult)];
    $mtd: "partial_fractions"(&Poly[float64] num, &Poly[float64] den) -> ($arr[PartialFractionTerm] poles, Poly[float64] direct_poly);
    $mtd: "polyfit"(&$arr[float64] x, &$arr[float64] y, u32 deg, PolyBasis basis <- PolyBasis::ChebyshevT) -> Poly[float64];
    $mtd: "characteristic_poly"(&Mat[float64] A) -> Poly[float64];
    $mtd: "minimal_poly"(&Mat[float64] A) -> Poly[float64];
    $mtd: "groebner_basis"[T](&$arr[MultiPoly[T]] ideal_generators, MonomialOrder order <- MonomialOrder::GradedRevLex) -> Result[$arr[MultiPoly[T]], PolyAlgebraError];
    $mtd: "groebner_basis_async"[T](&$arr[MultiPoly[T]] ideal_generators, MonomialOrder order <- MonomialOrder::GradedRevLex) -> $handle[Result[$arr[MultiPoly[T]], PolyAlgebraError]];
    $mtd: "solve_zero_dimensional"(&$arr[MultiPoly[float64]] system) -> Result[$arr[$arr[cmplx-float64]], PolyAlgebraError]; # lex Groebner + back-substitution
    $mtd: "ideal_membership"[T](&MultiPoly[T] f, &$arr[MultiPoly[T]] groebner) -> Result[bool, PolyAlgebraError];
    $mtd: "multivariate_divide"[T](&MultiPoly[T] f, &$arr[MultiPoly[T]] divisors) -> Result[($arr[MultiPoly[T]] quotients, MultiPoly[T] remainder), PolyAlgebraError];
}
```

Zero-dimensional systems: `solve_zero_dimensional` computes a *lex* Groebner basis (via grevlex + FGLM change of order), then solves the final univariate polynomial with `roots` and back-substitutes; systems with positive-dimensional solution sets return `Err(ERR_POLY_ALGEBRA_NOT_ZERO_DIMENSIONAL)`.

```vetra
$fn: "groebner_circle_line_example"() -> Result[$arr[MultiPoly[Ratio]], PolyAlgebraError] {
    # Ideal <x^2 + y^2 - 1, x - y> over Q; lex order x > y: basis { x - y, 2 y^2 - 1 }
    MultiPoly[Ratio] f1 <- MultiPoly::from_terms(2, [([2,0], 1), ([0,2], 1), ([0,0], -1)]);
    MultiPoly[Ratio] f2 <- MultiPoly::from_terms(2, [([1,0], 1), ([0,1], -1)]);
    $ret PolyAlgebra::groebner_basis([f1, f2], MonomialOrder::Lexicographic);
}
```

(`MultiPoly::from_terms(num_vars, [(exponents, coeff), ...])` is the sparse constructor; the exponent vector length must equal `num_vars`.)

## 2A. Complete `numpy.polynomial` Parity (`ABCPolyBase`, 6 Classes, 7 Submodules & `poly1d`)

```vetra
@error_band("E12280..E12299")
$enum: PolyDomainError : uint16 {
    ERR_POLY_DOMAIN_WINDOW_MISMATCH     = 12280,   # legacy: DomainWindowMismatch
    ERR_POLY_DOMAIN_RANK_DEFICIENT      = 12281,   # legacy: RankWarning (numpy: warning; Vetra: reported in FitReport, Err only with strict_rank <- true)
    ERR_POLY_DOMAIN_INVALID_DEGREE      = 12282,
    ERR_POLY_DOMAIN_LENGTH_MISMATCH     = 12283,   # x/y/w length mismatch in fit/vander
    ERR_POLY_DOMAIN_EMPTY_SERIES        = 12284,   # as_series with no input
    ERR_POLY_DOMAIN_POWER_LIMIT         = 12285,   # polypow result degree above maxpower
    ERR_POLY_DOMAIN_NON_FINITE_COEFF    = 12286,   # NaN/Inf coefficient where finite required
    ERR_POLY_DOMAIN_DEGENERATE_DOMAIN   = 12287    # zero-width domain/window
}

$trait: ABCPolyBase[T] {
    $fn:"basis_name"() -> str;
    $fn:"domain"() -> (float64, float64);
    $fn:"window"() -> (float64, float64);
    $fn:"symbol"() -> str;
    $fn:"mapparms"() -> (float64 offset, float64 scale);
    $fn:"has_samecoef"(&Self other) -> bool;
    $fn:"has_samedomain"(&Self other) -> bool;
    $fn:"has_sametype"(&Any other) -> bool;
    $fn:"has_samewindow"(&Self other) -> bool;
    $fn:"degree"() -> usize;
    $fn:"trim"(float64 tol <- 0.0) -> Self;
    $fn:"truncate"(usize size) -> Self;
    $fn:"cutdeg"(usize deg) -> Self;
    $fn:"deriv"(usize m <- 1) -> Self;
    $fn:"integ"(usize m <- 1, &$arr[T] k <- [], Option[T] lbnd <- None) -> Self;
    $fn:"roots"() -> $arr[cmplx-float64];
    $fn:"linspace"(usize n <- 100, Option[(float64, float64)] domain <- None) -> ($arr[float64] x, $arr[T] y);
    $fn:"convert"[Target](Option[(float64, float64)] domain <- None, Option[(float64, float64)] window <- None) -> Target;
    $fn:"copy"() -> Self;
    $fn:"call"(T x) -> T;                    # numpy __call__: evaluates after mapping x from domain to window
    $fn:"add"(&Self rhs) -> Result[Self, PolyDomainError];   # + (also sub, mul, divmod/floordiv/mod, pow)
}
```

Semantics of `domain` vs `window` (verbatim `numpy.polynomial` rules): the series is $p(x)=\sum c_kB_k(l(x))$ where $l(x)=\text{offset}+\text{scale}\cdot x$ maps `domain` linearly onto `window`; default `domain` and `window` are both `[-1, 1]` for `Polynomial`, `Chebyshev`, `Legendre`, `Hermite`, `HermiteE` and both `[0, 1]` for `Laguerre` (the `numpy.polynomial` defaults); `fit` sets `domain` to the data extent `[min x, max x]` and keeps `window` at the class default. Infinite natural intervals (Laguerre, Hermite) are not mapped specially. Arithmetic between series requires equal `domain` and `window` (else `ERR_POLY_DOMAIN_WINDOW_MISMATCH`); scalars and arrays of coefficients mix freely.

```vetra
# Concrete ABCPolyBase Implementations (exact numpy.polynomial.* classes):
# - Polynomial[T]   (Power series 1, x, x^2, ...; default domain [-1, 1], window [-1, 1])
# - Chebyshev[T]    (First-kind Chebyshev T_k(x); fit, basis, fromroots, cast, interpolate, chebpts1/2)
# - Legendre[T]     (Legendre P_k(x); leggauss quadrature nodes/weights)
# - Laguerre[T]     (Laguerre L_k(x); laggauss on [0, +inf))
# - Hermite[T]      (Physicists' Hermite H_k(x); hermgauss on (-inf, +inf))
# - HermiteE[T]     (Probabilists' Hermite He_k(x); hermegauss)
$cls: ($name <- "Polynomial[T]"; $impl <- "ABCPolyBase[T]") {
    $attr: coef: $arr[T]; $attr: domain: (float64, float64); $attr: window: (float64, float64); $attr: symbol: str;
    $static $method: "basis"(usize deg, Option[(float64, float64)] domain <- None) -> Polynomial[T];
    $static $method: "identity"(Option[(float64, float64)] domain <- None) -> Polynomial[T];
    $static $method: "fromroots"(&$arr[cmplx-float64] roots) -> Polynomial[cmplx-float64];
    $static $method: "fit"(&$arr[float64] x, &$arr[float64] y, usize deg, Option[&$arr[float64]] w <- None) -> Polynomial[float64];
    $static $method: "cast"[Src](&Src series) -> Polynomial[T];
}

# Functional Submodules (`$std::linalg::poly::*`): see the complete per-family function table in Section 6.2.
# 1. PolyUtils (`numpy.polynomial.polyutils`): as_series, trimseq, trimcoef, getdomain, mapdomain, mapparms, format_float
# 2. PolyModuleFn (`polynomial`), 3. ChebModuleFn (`chebyshev`), 4. LegModuleFn (`legendre`), 5. LagModuleFn (`laguerre`),
# 6. HermModuleFn (`hermite`), 7. HermeModuleFn (`hermite_e`)
# Legacy NumPy API (`Poly1d`): coeffs, order, variable, r (roots), integ, deriv, poly, roots, polyint, polyder, polyadd, polysub, polymul, polydiv, polyfit, polyval
$cls: ($name <- "Poly1d") {
    $attr: coeffs: $arr[float64]; $attr: order: usize; $attr: variable: str; $attr: r: $arr[cmplx-float64];
    $mtd: "new"(&$arr[float64] c_or_r, bool r <- false, str variable <- "x") -> Poly1d;
    $mtd: "deriv"(usize m <- 1) -> Poly1d;
    $mtd: "integ"(usize m <- 1, float64 k <- 0.0) -> Poly1d;
}
```

`Poly1d` legacy functions (descending order as in NumPy): `poly(seq_of_zeros)` (build from roots; also accepts a square matrix -> characteristic polynomial), `roots`, `polyfit(x,y,deg,rcond,full,w,cov)` returning `Poly1d` plus `FitReport {residuals, rank, singular_values, rcond}` and optional covariance `cov` (unscaled when `cov == "unscaled"`), `polyval`, `polyadd/sub/mul/div/der/int`.

---

# 3. RATIONAL FUNCTIONS, PADÉ APPROXIMANTS, STURM SEQUENCES & FINITE-FIELD $\text{GF}(p)$ POLYNOMIALS (`$std::linalg::poly::rational`)

## 3.1 Rational Function Arithmetic (`PolyRational`), Padé Approximants & Sturm Real-Root Isolation
- **Exact Rational Function Field (`PolyRational[T]`)**: Automatic canonical reduction $P(x)/Q(x)$ by dividing out $\gcd(P, Q)$ and normalizing the leading coefficient of $Q(x)$ to $1$; supports `+`, `-`, `*`, `/`, formal differentiation $(P'Q - PQ')/Q^2$, and **Padé $[L/M]$ Rational Approximants** from power series coefficients via Toeplitz linear solver.
- **Sturm's Theorem & Vincent–Collins–Akritas (`VCA`) Real Root Isolation (`SturmRootIsolator`)**: Computes exact sign variations of the Sturm remainder sequence $P_0(x), P_1(x) = P_0'(x), P_{k+1} = -\text{rem}(P_{k-1}, P_k)$ to count and isolate all distinct real roots in any interval $[a, b]$ with **zero missed roots** (the count is $V(a)-V(b)$, endpoints must not be roots; endpoint roots are handled by shifting by an exact tiny rational in exact types).
- **Finite-Field Polynomials (`FiniteFieldPoly`)**: Exact arithmetic in $\mathbb{F}_p[x]$ and extension fields $\text{GF}(p^k) = \mathbb{F}_p[x]/\langle m(x)\rangle$, including **Cantor–Zassenhaus** and **Berlekamp** factorization.

### 3.1.1 Padé algorithm and Sturm/VCA details

- **Padé $[L/M]$**: given Maclaurin coefficients $a_0..a_{L+M}$, solve the Toeplitz system $\sum_{j=1}^Mb_ja_{L+i-j}=-a_{L+i}$, $i=1..M$ ($b_0=1$) by LU (or Levinson–Durbin when the Toeplitz matrix is well-conditioned), then $p_i=\sum_{j=0}^{\min(i,M)}b_ja_{i-j}$. A singular Toeplitz matrix (degenerate/defective Padé table block) returns `ERR_POLY_ALGEBRA_PADE_TOEPLITZ_SINGULAR`, with the `block_size` of the singular table block in the error payload so callers can step to $[L-1/M-1]$. Example: $e^x$ $[2/2]$: $\dfrac{1+x/2+x^2/12}{1-x/2+x^2/12}$.
- **Sturm sequence** over `Ratio` is exact; over `float64` the sequence is built with a normalisation by `|lc|` each step and *terminates early* when the remainder norm falls below `tol * norm(previous)`; counts are then reliable only up to that tolerance, reported in `SturmReport.reliable: bool`.
- **VCA (continued-fraction) isolation**: Descartes' sign rule on the Möbius-transformed polynomial; always terminates for square-free input (Vincent's theorem) and is the default for degree > 40 over exact types, where Sturm coefficient growth becomes costly.

```vetra
@error_band("E12300..E12319")
$enum: PolyAlgebraError : uint16 {
    ERR_POLY_ALGEBRA_DIVISION_BY_ZERO_POLYNOMIAL = 12300,   # legacy: DivisionByZeroPolynomial
    ERR_POLY_ALGEBRA_PADE_TOEPLITZ_SINGULAR      = 12301,   # legacy: PadéToeplitzSingular (non-ASCII spelling retired)
    ERR_POLY_ALGEBRA_NON_PRIME_MODULUS           = 12302,   # legacy: NonPrimeModulusField
    ERR_POLY_ALGEBRA_GROEBNER_DEGREE_BOUND       = 12303,   # legacy: GroebnerDegreeBoundExceeded
    ERR_POLY_ALGEBRA_NOT_SQUARE_FREE             = 12304,
    ERR_POLY_ALGEBRA_NO_CONVERGENCE              = 12305,   # root iteration / eps-gcd rank decision
    ERR_POLY_ALGEBRA_INEXACT_DIVISION            = 12306,   # exact division over Z with nonzero remainder
    ERR_POLY_ALGEBRA_INVALID_ORDER               = 12307,   # monomial order not a well-order for the requested op
    ERR_POLY_ALGEBRA_FIELD_MISMATCH              = 12308,   # operands over different primes/extension moduli
    ERR_POLY_ALGEBRA_ZERO_DIVISOR_IN_RING        = 12309,   # division in Z_n with non-unit leading coeff
    ERR_POLY_ALGEBRA_NOT_ZERO_DIMENSIONAL        = 12310,   # system has positive-dimensional solution set
    ERR_POLY_ALGEBRA_OVERFLOW                    = 12311    # exact i128 coefficient overflow (use BigInt scalar)
}

$struct: PadeApproximantSpec { u32 num_deg_L; u32 den_deg_M; bool allow_block_step_down <- false; }

$struct: BernsteinPoly { $arr[float64] coeffs; float64 a <- 0.0; float64 b <- 1.0; }   # sum c_k * C(n,k) t^k (1-t)^(n-k), t = (x-a)/(b-a)

$struct: PolyRational[T <- float64] {
    Poly[T] numerator;
    Poly[T] denominator;

    $mtd: "simplify_canonical"() -> Result[PolyRational[T], PolyAlgebraError];
    $fn:"eval"(T x) -> T;
    $fn:"add"(&PolyRational[T] rhs) -> PolyRational[T];
    $fn:"mul"(&PolyRational[T] rhs) -> PolyRational[T];
    $fn:"deriv"() -> PolyRational[T];
}

$struct: FiniteFieldPoly {
    u64 prime_modulus_p;
    $arr[u64] coeffs_mod_p;

    $mtd: "mul_ntt"(&FiniteFieldPoly rhs) -> FiniteFieldPoly;
    $mtd: "gcd_monic"(&FiniteFieldPoly rhs) -> FiniteFieldPoly;
    $mtd: "is_irreducible_rabin"() -> bool;
}

$struct: SturmReport { u32 root_count; bool reliable; u32 sequence_len; }

$cls: "SturmAndPadeEngine" {
    $mtd: "pade_approximant"(&Poly[float64] maclaurin_series, u32 num_deg_L, u32 den_deg_M) -> Result[PolyRational[float64], PolyAlgebraError];
    $mtd: "sturm_real_root_count"(&Poly[float64] p, float64 a_low, float64 b_high) -> u32;
    $mtd: "sturm_report"(&Poly[float64] p, float64 a_low, float64 b_high) -> SturmReport;
    $mtd: "isolate_real_roots_sturm"(&Poly[float64] p, float64 domain_min, float64 domain_max, float64 tol <- 1e-12) -> $arr[(float64 left, float64 right)];
    $mtd: "isolate_real_roots_vca"(&Poly[Ratio] p) -> $arr[(Ratio left, Ratio right)];
    $mtd: "factor_cantor_zassenhaus"(&FiniteFieldPoly f) -> $arr[(FiniteFieldPoly irreducible_factor, u32 multiplicity)];
    $mtd: "factor_berlekamp"(&FiniteFieldPoly f) -> $arr[(FiniteFieldPoly irreducible_factor, u32 multiplicity)];
}
```

Finite-field details: modulus checked prime by deterministic Miller–Rabin (64-bit witnesses {2,3,5,7,11,13,17,19,23,29,31,37}) — composite `p` -> `ERR_POLY_ALGEBRA_NON_PRIME_MODULUS`; NTT multiplication requires $p-1$ divisible by a power of two $\ge$ transform length (e.g. $p=998244353=119\cdot2^{23}+1$, primitive root 3; others use three-prime CRT reconstruction), otherwise falls back to Karatsuba. `is_irreducible_rabin` uses Rabin's test ($x^{p^d}\equiv x \bmod f$ and $\gcd(x^{p^{d/q}}-x,f)=1$ for prime $q\mid d$).

---

# 4. POLYNOMIAL EUCLIDEAN / GROEBNER BASIS PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_poly_uninitialized {
    u64 context_id;
}

$struct: $state_poly_degree_normalized {
    i64 leading_degree;
    PolyBasis active_basis;
}

$struct: $state_poly_fft_ntt_convolution {
    u64 transform_radix_len;
    bool using_exact_ntt;
}

$struct: $state_poly_euclidean_prs_reduction {
    u32 remainder_step;
    i64 current_remainder_deg;
}

$struct: $state_poly_buchberger_spoly_loop {
    u32 critical_pairs_remaining;
    u32 basis_size;
}

$struct: $state_poly_algebra_converged {
    u32 final_basis_count;
    i64 resultant_or_gcd_deg;
}

$struct: $state_poly_zero_divisor_fault {
    PolyAlgebraError error_code;
}

$stmac: ($name <- "PolynomialAlgebraStateMachine"; $model <- "finite-state-machines") {
    $states: [$struct:$state_poly_uninitialized, $struct:$state_poly_degree_normalized, $struct:$state_poly_fft_ntt_convolution, $struct:$state_poly_euclidean_prs_reduction, $struct:$state_poly_buchberger_spoly_loop, $struct:$state_poly_algebra_converged, $struct:$state_poly_zero_divisor_fault];
    $init: $struct:$state_poly_uninitialized;
    # terminal states (no outgoing transition; events are named signals delivered with `trigger`): $state_poly_algebra_converged, $state_poly_zero_divisor_fault

    $transition: (from: $state_poly_uninitialized, to: $state_poly_zero_divisor_fault, on: divisor_polynomial_is_identically_zero);
    $transition: (from: $state_poly_uninitialized, to: $state_poly_degree_normalized, on: strip_leading_zeros_and_normalize);
    $transition: (from: $state_poly_degree_normalized, to: $state_poly_fft_ntt_convolution, on: zero_pad_to_power_of_two_and_fft);
    $transition: (from: $state_poly_fft_ntt_convolution, to: $state_poly_algebra_converged, on: pointwise_mul_and_inverse_fft);
    $transition: (from: $state_poly_degree_normalized, to: $state_poly_euclidean_prs_reduction, on: launch_subresultant_prs_chain);
    $transition: (from: $state_poly_euclidean_prs_reduction, to: $state_poly_algebra_converged, on: remainder_vanishes_monic_gcd_ready);
    $transition: (from: $state_poly_degree_normalized, to: $state_poly_buchberger_spoly_loop, on: initialize_s_polynomial_pair_queue);
    $transition: (from: $state_poly_buchberger_spoly_loop, to: $state_poly_algebra_converged, on: buchberger_criterion_zero_remainders);
}

# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_groebner_buchberger_pipeline"(&$arr[MultiPoly[float64]] generators) -> Result[$arr[MultiPoly[float64]], PolyAlgebraError] {
    $if (generators.len() == 0) {
        $ret Err(PolyAlgebraError::ERR_POLY_ALGEBRA_DIVISION_BY_ZERO_POLYNOMIAL);
    }
    $ret PolyAlgebra::groebner_basis(generators, MonomialOrder::GradedRevLex);
}
```

> **Correction (round 2)**: the `$@Hod: "vmem_tier"` argument was `$tier2_ram` (not a canonical tier); the canonical name is `$tier2_dram`. A Buchberger run over floating-point coefficients is numerically fragile (zero tests need a tolerance); `float64` `MultiPoly` uses an absolute zero threshold `1e-12 * max|coeff|` and the result is flagged inexact in the report. For guaranteed output use `Ratio` or $\mathbb F_p$ coefficients.

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    Poly, PolyBasis, PolyAlgebra, SturmAndPadeEngine, PartialFractionTerm
} $from "$std::linalg::poly";

$fn: "entry_polynomials_demo"() -> i32 {
    # 1. Construct P(x) = x^3 - 6x^2 + 11x - 6 = (x-1)(x-2)(x-3)
    Poly[float64] p <- Poly::from_coeffs([-6.0, 11.0, -6.0, 1.0], PolyBasis::PowerMonomial);
    u32 real_roots_in_0_4 <- SturmAndPadeEngine::sturm_real_root_count(&p, 0.0, 4.0); # Exact count = 3

    # 2. Partial fraction expansion of 1/P(s): simple poles s = 1, 2, 3 with residues 1/P'(s_k) = 1/2, -1, 1/2
    Poly[float64] num <- Poly::from_coeffs([1.0], PolyBasis::PowerMonomial);
    ($arr[PartialFractionTerm] poles, Poly[float64] direct) <- PolyAlgebra::partial_fractions(&num, &p);
    $ret 0;
}
```

### 5.1 Realistic example: Gauss–Legendre quadrature via `Legendre` fit, and Chebyshev interpolation of a non-smooth function

```vetra
$import: { Chebyshev, chebinterpolate, leggauss } $from "$std::linalg::poly";

$fn: "integrate_with_leggauss"(Fn[float64(float64)] f, float64 a, float64 b, u32 n) -> float64 {
    ($arr[float64] x, $arr[float64] w) <- leggauss(n);          # nodes/weights on [-1, 1], exact for degree <= 2n-1
    float64 half <- 0.5 * (b - a);
    float64 mid  <- 0.5 * (b + a);
    float64 acc <- 0.0;
    $for: i in 0..n { acc <- acc + w[i] * f(mid + half * x[i]); }
    $ret half * acc;
}

$fn: "chebyshev_interpolant_abs"() -> Chebyshev[float64] {
    # Interpolate |x| at 128 Chebyshev points; max error ~ O(1/n) because |x| is not smooth at 0
    $var: auto lam_1 <- $lambda(x): abs(x);
    $ret chebinterpolate(lam_1, 127);
}
```

Runge phenomenon demonstration: interpolating $1/(1+25x^2)$ at 21 *equispaced* nodes in the monomial basis has maximum error $\approx 59$ near the endpoints; at 21 Chebyshev nodes the maximum error is $\approx 0.016$; `Polynomial::fit` on equispaced samples with a Chebyshev basis (least squares, deg 10) stays below `0.07` (values for standard test; the test checks the ordering, not the digits).

---

# 6. COMPLETE API REFERENCE ADDENDUM — SUBMODULE SIGNATURES, EDGE CASES & BENCHMARKS

## 6.1 Concrete Orthogonal Polynomial Classes & Functional Submodules

```vetra
# Concrete ABCPolyBase[T] classes (same interface as Polynomial[T])
$cls: ($name <- "Chebyshev[T]"; $impl <- "ABCPolyBase[T]") { $attr: coef: $arr[T]; $attr: domain: (float64, float64); $attr: window: (float64, float64); }
$cls: ($name <- "Legendre[T]";  $impl <- "ABCPolyBase[T]") { $attr: coef: $arr[T]; $attr: domain: (float64, float64); $attr: window: (float64, float64); }
$cls: ($name <- "Laguerre[T]";  $impl <- "ABCPolyBase[T]") { $attr: coef: $arr[T]; $attr: domain: (float64, float64); $attr: window: (float64, float64); }
$cls: ($name <- "Hermite[T]";   $impl <- "ABCPolyBase[T]") { $attr: coef: $arr[T]; $attr: domain: (float64, float64); $attr: window: (float64, float64); }
$cls: ($name <- "HermiteE[T]";  $impl <- "ABCPolyBase[T]") { $attr: coef: $arr[T]; $attr: domain: (float64, float64); $attr: window: (float64, float64); }
$type: SturmRootIsolator <- SturmAndPadeEngine;

# PolyUtils ($std::linalg::poly::polyutils)
$fn:"as_series"(&$arr[$arr[float64]] alist, bool trim <- true) -> Result[$arr[$arr[float64]], PolyDomainError];
$fn:"trimseq"(&$arr[float64] seq) -> $arr[float64];
$fn:"trimcoef"(&$arr[float64] c, float64 tol <- 0.0) -> $arr[float64];
$fn:"getdomain"(&$arr[float64] x) -> (float64, float64);
$fn:"mapdomain"(&$arr[float64] x, (float64, float64) old_dom, (float64, float64) new_dom) -> $arr[float64];
$fn:"mapparms"((float64, float64) old_dom, (float64, float64) new_dom) -> (float64 offset, float64 scale);
$fn:"format_float"(float64 x, u32 parens <- 0) -> str;

# PolyModuleFn ($std::linalg::poly::polynomial)
$fn:"polyadd"(&$arr[float64] c1, &$arr[float64] c2) -> $arr[float64];
$fn:"polysub"(&$arr[float64] c1, &$arr[float64] c2) -> $arr[float64];
$fn:"polymul"(&$arr[float64] c1, &$arr[float64] c2) -> $arr[float64];
$fn:"polydiv"(&$arr[float64] c1, &$arr[float64] c2) -> Result[($arr[float64] quo, $arr[float64] rem), PolyAlgebraError];
$fn:"polypow"(&$arr[float64] c, u32 pow, u32 maxpower <- 16) -> Result[$arr[float64], PolyDomainError];
$fn:"polyder"(&$arr[float64] c, u32 m <- 1, float64 scl <- 1.0) -> $arr[float64];
$fn:"polyint"(&$arr[float64] c, u32 m <- 1, &$arr[float64] k <- [], float64 lbnd <- 0.0, float64 scl <- 1.0) -> $arr[float64];
$fn:"polyval"(float64 x, &$arr[float64] c) -> float64;
$fn:"polyvander"(&$arr[float64] x, u32 deg) -> Mat[float64];
$fn:"polycompanion"(&$arr[float64] c) -> Result[Mat[float64], PolyAlgebraError];

# Orthogonal Quadrature & Basis Conversion ($std::linalg::poly::{chebyshev,legendre,laguerre,hermite,hermite_e})
$fn:"chebgauss"(u32 deg) -> ($arr[float64] x, $arr[float64] w);
$fn:"chebpts1"(u32 npts) -> $arr[float64];
$fn:"chebpts2"(u32 npts) -> $arr[float64];
$fn:"chebinterpolate"[T](Fn[T(float64)] f, u32 deg) -> Chebyshev[T];
$fn:"cheb2poly"(&$arr[float64] c) -> $arr[float64];
$fn:"poly2cheb"(&$arr[float64] c) -> $arr[float64];
$fn:"leggauss"(u32 deg) -> ($arr[float64] x, $arr[float64] w);
$fn:"laggauss"(u32 deg) -> ($arr[float64] x, $arr[float64] w);
$fn:"hermgauss"(u32 deg) -> ($arr[float64] x, $arr[float64] w);
$fn:"hermegauss"(u32 deg) -> ($arr[float64] x, $arr[float64] w);
```

`chebgauss` returns the closed-form Chebyshev–Gauss rule $x_j=\cos\frac{(2j-1)\pi}{2n}$, $w_j=\pi/n$. `leggauss`/`laggauss`/`hermgauss`/`hermegauss` use Golub–Welsch (eigenvalues of the Jacobi matrix with $O(n^2)$, $n\le2^{14}$) refined by one Newton step on the recurrence, and for `leggauss` with $n>100$ the Bogaert/Glaser–Liu–Rokhlin asymptotic scheme ($O(n)$); weights satisfy $\sum w_j=2$ (Legendre), $\sqrt\pi$ (Hermite), $\sqrt{2\pi}$ (HermiteE), $1$ (Laguerre) to within `1e-13` for $n\le200$. Degrees above 2^14 are `ASYNC` via `gauss_nodes_async`.

## 6.2 Complete per-family function table (`numpy.polynomial.{polynomial,chebyshev,legendre,laguerre,hermite,hermite_e}`)

Let `{p}` be the family prefix: `poly`, `cheb`, `leg`, `lag`, `herm`, `herme`. Every name exists in `$std::linalg::poly::{family}` with exactly this signature (coefficient arrays ascending, `float64` or `cmplx-float64` via generic `[T]`):

| Function | Signature (abbrev.) | Meaning |
| :--- | :--- | :--- |
| `{p}domain`, `{p}zero`, `{p}one`, `{p}x` | constants (`$const`) | default domain, `[0]`, `[1]`, `[0,1]` (or the basis-specific identity series) |
| `{p}line(off, scl)` | `(float64, float64) -> $arr[float64]` | series for `off + scl*x` |
| `{p}add/sub(c1, c2)` | `(&$arr, &$arr) -> $arr` | series sum / difference |
| `{p}mulx(c)` | `(&$arr) -> $arr` | multiply by `x` (basis-specific shift formula) |
| `{p}mul(c1, c2)` | | product (linearisation in orthogonal bases, via conversion to `z`-series for Chebyshev) |
| `{p}div(c1, c2)` | `-> Result[(quo, rem), PolyAlgebraError]` | series division |
| `{p}pow(c, pow, maxpower <- 16)` | `-> Result[$arr, PolyDomainError]` | power by repeated squaring |
| `{p}der(c, m <- 1, scl <- 1.0, axis <- 0)` | | derivative |
| `{p}int(c, m <- 1, k <- [], lbnd <- 0, scl <- 1.0, axis <- 0)` | | integral with constants `k` |
| `{p}val(x, c, tensor <- true)` | | evaluate (Clenshaw) |
| `{p}val2d`, `{p}val3d` | `(x, y[, z], &Mat/c) -> $arr` | 2-D/3-D evaluate at points |
| `{p}grid2d`, `{p}grid3d` | | evaluate on the Cartesian product of axes |
| `{p}vander(x, deg)`, `{p}vander2d(x, y, deg)`, `{p}vander3d(x, y, z, deg)` | `-> Mat[float64]` | pseudo-Vandermonde matrices |
| `{p}fit(x, y, deg, rcond <- None, full <- false, w <- None)` | `-> Result[(c, FitReport), PolyDomainError]` | least squares (QR/SVD, `rcond <- len(x)*eps`) |
| `{p}companion(c)` | `-> Result[Mat[float64], PolyAlgebraError]` | companion (colleague for Chebyshev, comrade for Legendre) matrix |
| `{p}roots(c)` | `-> $arr[cmplx-float64]` | eigenvalues of the companion matrix, sorted ascending by real part |
| `{p}fromroots(r)` | | series with the given roots |
| `{p}valfromroots(x, r, tensor <- true)` | | evaluate $\prod(x-r_i)$ without forming coefficients |
| `{p}trim(c, tol <- 0)` | | strip trailing small coefficients |
| `{p}weight(x)` (non-monomial) | | weight function from Section 1.1 |
| `{p}2poly(c)`, `poly2{p}(pol)` (non-monomial) | | exact basis conversion to/from the power series |
| `{p}gauss(deg)` (cheb: `chebgauss`; leg: `leggauss`; lag: `laggauss`; herm: `hermgauss`; herme: `hermegauss`) | `-> (x, w)` | Gauss quadrature rule |
| `chebpts1`, `chebpts2`, `chebinterpolate` (Chebyshev only) | | nodes and interpolant |
| `{p}cast` / class attribute `nickname` (`'poly'`, `'cheb'`, `'leg'`, `'lag'`, `'herm'`, `'herme'`) | | class-level helpers |

Parity count: the `polynomial` module contributes 27 names (`polydomain, polyzero, polyone, polyx, polyline, polyfromroots, polyadd, polysub, polymulx, polymul, polydiv, polypow, polyder, polyint, polyval, polyvalfromroots, polyval2d, polyval3d, polygrid2d, polygrid3d, polyvander, polyvander2d, polyvander3d, polycompanion, polyfit, polytrim, polyroots`); each orthogonal family module contributes the same 27 plus `weight`, `2poly`, `poly2*`, `gauss` and `pts`-type helpers (Chebyshev: `chebpts1`, `chebpts2`, `chebinterpolate`), i.e. 31-33 names. All are covered by the table above; the `polynomial` module has no `weight`/`2poly`/`poly2*`/`gauss`.

## 6.3 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Complexity | Notes |
| :--- | :--- | :--- |
| Zero polynomial `Poly::from_coeffs([0.0])` | `degree() == -1` (or `0` for `ABCPolyBase` trimmed to `[0.0]`) | Division by zero polynomial returns `Err(PolyAlgebraError::ERR_POLY_ALGEBRA_DIVISION_BY_ZERO_POLYNOMIAL)` |
| `domain != other.domain` or `window != other.window` | `Err(PolyDomainError::ERR_POLY_DOMAIN_WINDOW_MISMATCH)` | Use `.convert[Target](...)` to align domains before arithmetic |
| `FiniteFieldPoly` with composite modulus `p` | `Err(PolyAlgebraError::ERR_POLY_ALGEBRA_NON_PRIME_MODULUS)` | Verified via deterministic Miller–Rabin from [`$std::math`](std-math-library.md) |
| `mul` dispatch threshold | Direct `O(d^2)` for `d < 32`, Karatsuba `O(d^1.585)` for `32 <= d < 512`, FFT/NTT `O(d log d)` for `d >= 512` | Exact NTT avoids floating-point rounding for `i128` / `FiniteFieldPoly` |
| `float64` FFT multiplication | relative error $\sim\varepsilon\log_2 d\cdot\|a\|\|b\|/\|ab\|$ | results with heavy cancellation (e.g. $(1+x)^{200}\cdot(1-x)^{200}$) lose digits; use exact/`Ratio`, or force Karatsuba with `PolyMulHint::NoFft` |
| `polypow` result degree > `maxpower` | `Err(ERR_POLY_DOMAIN_POWER_LIMIT)` | numpy raises `ValueError` |
| `polyfit` rank deficient | proceeds (min-norm LS), `FitReport.rank < deg+1`; `Err(ERR_POLY_DOMAIN_RANK_DEFICIENT)` only with `strict_rank` | mirrors numpy `RankWarning` |
| NaN/Inf in coefficients | `eval` propagates NaN; `roots` returns `Err(ERR_POLY_DOMAIN_NON_FINITE_COEFF)` | |
| `roots` of a degree-0 series | empty array | degree -1 (zero polynomial) -> `Err(ERR_POLY_ALGEBRA_DIVISION_BY_ZERO_POLYNOMIAL)` (every number is a root) |
| `integ` with `k` shorter than `m` | missing constants are 0; longer than `m` -> `Err(ERR_POLY_DOMAIN_LENGTH_MISMATCH)` | |
| `taylor_shift` | exact for `i128`/`Ratio`; `float64` shift magnifies error by $\sim(1+|a|)^d$ | |

## 6.4 Thread-safety, memory ownership, determinism

`Poly[T]`, `PolyRational[T]`, and `FiniteFieldPoly` own their coefficient `$arr` buffers in `$vmem.$tier0_cache` / `$tier2_dram`; operations return fresh values (no aliasing; `mul` into a preallocated buffer via `mul_into` is provided for hot loops). All evaluation and algebra functions are pure and `$sync`-safe; a `GroebnerSession` object (S-pair queue) is single-owner. FFT-based multiplication of `float64` series is deterministic per target (fixed butterfly order), and bitwise identical between x86-64 AVX2 and ARM64 NEON in strict mode.

## 6.5 Tests and benchmarks

```vetra
$test: "linalg_poly_arithmetic_and_quadrature_smoke" {
    $var: $arr[float64] p <- [-1.0, 0.0, 1.0]; # x^2 - 1
    $var: $arr[float64] q <- [-1.0, 1.0];      # x - 1
    ($arr[float64] quo, $arr[float64] rem) <- polydiv(&p, &q).unwrap();
    assert_true(abs(quo[0] - 1.0) < 1e-12 && abs(quo[1] - 1.0) < 1e-12);
    assert_true(abs(rem[0]) < 1e-12);

    ($arr[float64] x, $arr[float64] w) <- leggauss(5);
    assert_eq(x.len(), 5);
    assert_true(abs(w.sum() - 2.0) < 1e-12);
}

$test: "linalg_poly_discriminant_and_resultant" {
    # disc(x^3 + p x + q) = -4 p^3 - 27 q^2 ; p = -3, q = 2 has a double root (x^3 - 3x + 2 = (x-1)^2 (x+2))
    Poly[float64] c <- Poly::from_coeffs([2.0, -3.0, 0.0, 1.0], PolyBasis::PowerMonomial);
    assert_true(abs(PolyAlgebra::discriminant(&c)) < 1e-10);
}

$test: "linalg_poly_cheb_leg_conversion_roundtrip" {
    $arr[float64] c <- [1.0, -2.0, 3.0, 0.5];
    assert_true(max_abs_diff(&cheb2poly(&poly2cheb(&c)), &c) < 1e-13);
}

$test: "linalg_poly_gauss_exactness" {
    # an n-point Gauss-Legendre rule integrates x^(2n-1) and lower exactly
    ($arr[float64] x, $arr[float64] w) <- leggauss(6);
    float64 s <- 0.0; $for: i in 0..6 { s <- s + w[i] * pow(x[i], 10); }
    assert_true(abs(s - 2.0/11.0) < 1e-13);
}

$test: "linalg_poly_sturm_count" {
    Poly[float64] p <- Poly::from_coeffs([-6.0, 11.0, -6.0, 1.0], PolyBasis::PowerMonomial);
    assert_eq(SturmAndPadeEngine::sturm_real_root_count(&p, 0.0, 4.0), 3);
    assert_eq(SturmAndPadeEngine::sturm_real_root_count(&p, 1.5, 2.5), 1);
}

$bench: "poly_mul_fft_4096"(iterations: 2_000, warmup: 50) {
    black_box(a_4096.mul(&b_4096));
}

$bench: "poly_mul_karatsuba_256"(iterations: 100_000, warmup: 1_000) {
    black_box(a_256.mul(&b_256));
}

$bench: "leggauss_1000"(iterations: 200, warmup: 5) {
    black_box(leggauss(1000));
}
```

---

# 7. FACTORISATION, INTERPOLATION, PIECEWISE & BERNSTEIN POLYNOMIALS (new; upstream: SymPy `polys`, FLINT/NTL/PARI, `scipy.interpolate`, Boost.Math, `numpy.polynomial`)

| Area | Operations | API |
| :--- | :--- | :--- |
| Factorisation over $\mathbb Z/\mathbb Q$ | square-free -> modular factorisation (Cantor–Zassenhaus mod a good prime) -> Hensel lifting (quadratic) -> Zassenhaus recombination; for degree > 80 van Hoeij LLL recombination | `factor_over_z`, `factor_over_q`, `is_irreducible_z` |
| Factorisation over $\mathbb F_q$ | distinct-degree, equal-degree (Cantor–Zassenhaus), Berlekamp | `factor_cantor_zassenhaus`, `factor_berlekamp` |
| Special polynomials | cyclotomic $\Phi_n$, minimal polynomial of an algebraic number, Chebyshev/Legendre/... in monomial form, Bernoulli/Euler polynomials | `cyclotomic_poly`, `minimal_polynomial`, `chebyshevt_poly(n)` |
| Symmetric polynomials | elementary-symmetric (Vieta) <-> coefficients | `vieta_coeffs`, `newton_identities_power_sums` |
| Interpolation | Lagrange (barycentric form, 2nd kind weights, $O(n)$ eval after $O(n^2)$ setup), Newton divided differences, Hermite (confluent), trigonometric (via FFT) | `lagrange_interpolate`, `BarycentricInterpolator`, `newton_divided_differences` |
| Piecewise polynomials | `PiecewisePoly` ($\texttt{PPoly}$: breakpoints + local power-series coefficients), cubic Hermite (PCHIP), natural/clamped/not-a-knot splines | `PiecewisePoly::from_spline`, `eval`, `derivative`, `antiderivative`, `roots` |
| Bernstein / Bézier | Bernstein basis, de Casteljau evaluation and subdivision, degree elevation, Bézier <-> power basis | `BernsteinPoly`, `de_casteljau`, `degree_elevate` |
| Orthogonal-polynomial values (no series) | `eval_chebyt/u`, `eval_legendre`, `eval_laguerre`, `eval_genlaguerre`, `eval_hermite`, `eval_hermitenorm`, `eval_jacobi`, `eval_gegenbauer`; associated forms live in [`std-advanced-math-library.md`](std-advanced-math-library.md) | `$std::linalg::poly::eval_*` |
| Root bounds & counting | Cauchy, Fujiwara, Lagrange bounds; Descartes' rule; Budan–Fourier; Routh–Hurwitz stability (feeds [`std-control-library.md`](std-control-library.md)) | `root_bound_*`, `descartes_sign_changes`, `routh_hurwitz_stable` |
| Numeric roots | polish roots with Newton on the original polynomial; multiplicity detection by Gauss' method (square-free part) | `nroots(p, tol, maxiter)` |

```vetra
$struct: FactorizationZ { i128 content; $arr[(Poly[i128] factor, u32 multiplicity)] factors; }

$struct: PiecewisePoly { $arr[float64] breaks; Mat[float64] coeffs; u32 order; bool extrapolate <- true; }

$cls: "PolyFactoring" {
    $mtd: "factor_over_z"(&Poly[i128] p) -> Result[FactorizationZ, PolyAlgebraError];
    $mtd: "factor_over_z_async"(&Poly[i128] p) -> $handle[Result[FactorizationZ, PolyAlgebraError]];
    $mtd: "cyclotomic_poly"(u32 n) -> Poly[i128];                         # Phi_n via Moebius product; Phi_12 = x^4 - x^2 + 1
    $mtd: "minimal_polynomial"(cmplx-float64 alpha, u32 max_deg, u32 digits <- 30) -> Result[Poly[i128], PolyAlgebraError];  # LLL/PSLQ based
    $mtd: "vieta_coeffs"(&$arr[cmplx-float64] roots) -> $arr[cmplx-float64];
    $mtd: "routh_hurwitz_stable"(&Poly[float64] char_poly) -> bool;
    $mtd: "nroots"(&Poly[float64] p, float64 tol <- 1e-14, u32 maxiter <- 100) -> Result[$arr[cmplx-float64], PolyAlgebraError];
}

$cls: "PolyInterpolation" {
    $mtd: "lagrange_interpolate"(&$arr[float64] xs, &$arr[float64] ys, float64 x) -> Result[float64, PolyDomainError];       # barycentric, O(n) per point
    $mtd: "newton_divided_differences"(&$arr[float64] xs, &$arr[float64] ys) -> Result[$arr[float64], PolyDomainError];       # duplicate xs => Hermite (needs derivative data)
    $mtd: "pchip"(&$arr[float64] xs, &$arr[float64] ys) -> Result[PiecewisePoly, PolyDomainError];
    $mtd: "cubic_spline"(&$arr[float64] xs, &$arr[float64] ys, SplineBc bc <- SplineBc::NotAKnot) -> Result[PiecewisePoly, PolyDomainError];
}
$enum: SplineBc { NotAKnot, Natural, ClampedZeroSlope, Periodic }
```

Algorithm notes. Factorisation over $\mathbb Z$: pick primes $p\nmid\mathrm{lc}(f)\cdot\mathrm{disc}$ until the mod-$p$ factor count is minimal over 5 trials, Hensel-lift to $p^k>2B$ where $B$ is the Mignotte bound $2^d\|f\|_2$, then recombine subsets (degree-bounded). Example: $x^4+4$ factors as $(x^2-2x+2)(x^2+2x+2)$ (Sophie Germain); $x^8-1=\prod_{d\mid8}\Phi_d$. Barycentric Lagrange at Chebyshev nodes of the 2nd kind uses weights $w_j=(-1)^j\delta_j$ with $\delta_j=\tfrac12$ at the endpoints, otherwise 1 — numerically stable even for $n\sim10^4$ nodes. Equispaced nodes above $n\approx30$ set `InterpReport.runge_risk <- true` (informational flag, no diagnostic code).

---

# 8. ERROR MODEL, EXECUTION CLASSES, NUMERICS, TESTING & `$export`

## 8.1 Errors

The two error enums are declared where they are first used: `PolyDomainError` in Section 2A (`@error_band("E12280..E12299")`, 8 variants E12280-E12287) and `PolyAlgebraError` in Section 3.1 (`@error_band("E12300..E12319")`, 12 variants E12300-E12311). Legacy bare names map to codes as: `DomainWindowMismatch` -> E12280, `RankWarning` -> E12281, `DivisionByZeroPolynomial` -> E12300, `PadéToeplitzSingular` -> E12301, `NonPrimeModulusField` -> E12302, `GroebnerDegreeBoundExceeded` -> E12303 (the former non-ASCII identifier is retired).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `PolyDomainError` -> `@error_band("E12280..E12299")`; `PolyAlgebraError` -> `@error_band("E12300..E12319")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 8.2 Execution classes

| API group | Class | Complexity |
| :--- | :--- | :--- |
| Arithmetic, evaluation, calculus, conversion, `{p}*` functions, `Poly1d` | `COMPUTE` | as in Section 6.3 |
| `gcd/xgcd/resultant/discriminant`, Sturm/VCA, Padé | `COMPUTE` | $O(d^2)$..$O(d^3)$ |
| `roots` | `COMPUTE` | $O(d^2)$ per Aberth sweep, ~10-30 sweeps; companion QR $O(d^3)$ |
| `groebner_basis`, `factor_over_z`, `gauss_nodes` above $2^{14}$ | `COMPUTE` for sync entry; `*_async` is `ASYNC` (`$handle[Result[...]]`) | worst case exponential / $O(n^2)$ |
| SYNC-GATE | none | - |

## 8.3 Thread-safety and ownership

See Section 6.4.

## 8.4 Numerics notes

- Basis conversion `cheb2poly` has coefficient growth $\approx(1+\sqrt2)^d$ (for $T_d$), so `float64` conversion beyond $d\approx20$ loses all digits; the library keeps series in the Chebyshev basis and only converts on request, and warns via `ConversionReport.cond_estimate`.
- Wilkinson's polynomial $\prod_{k=1}^{20}(x-k)$ in monomial `float64` form: perturbing the $x^{19}$ coefficient by $2^{-23}$ moves roots 16,17 into the complex plane (imaginary part $\approx2.8$); `roots` therefore also accepts `from_roots` form (`valfromroots`) to avoid expanding.

## 8.5 Authoritative `$export` manifest

```vetra
$export: {
    PolyBasis, MonomialOrder, Poly, ABCPolyBase, Polynomial, Chebyshev, Legendre, Laguerre, Hermite, HermiteE,
    Poly1d, PolyUtils, PolyModuleFn, ChebModuleFn, LegModuleFn, LagModuleFn, HermModuleFn, HermeModuleFn,
    PartialFractionTerm, MultiPoly, PolyAlgebra, PolyRational, PadeApproximantSpec,
    SturmRootIsolator, SturmAndPadeEngine, SturmReport, FiniteFieldPoly, PolyAlgebraError, PolyDomainError,
    FactorizationZ, PiecewisePoly, PolyFactoring, PolyInterpolation, SplineBc, BernsteinPoly,
    $state_poly_uninitialized,
    $state_poly_degree_normalized, $state_poly_fft_ntt_convolution, $state_poly_euclidean_prs_reduction, $state_poly_buchberger_spoly_loop,
    $state_poly_algebra_converged, $state_poly_zero_divisor_fault, PolynomialAlgebraStateMachine, execute_groebner_buchberger_pipeline
};
```

---

# 9. UPSTREAM PARITY TABLE AND MIGRATION

| Upstream | Item | Vetra |
| :--- | :--- | :--- |
| Python NumPy | `numpy.polynomial.{Polynomial,Chebyshev,Legendre,Laguerre,Hermite,HermiteE}`, `polyutils`, 6 function modules | Sections 2A, 6.1, 6.2 (complete) |
| Python NumPy | `poly1d`, `np.poly`, `np.roots`, `np.polyfit`, `np.polyval`, `np.polyder/int/add/sub/mul/div` | `Poly1d` and `Poly1d` legacy functions (Section 2A) |
| Python SciPy | `scipy.special.eval_*`, `roots_*` (Gauss rules), `orthogonal.*` | Section 7 `eval_*`; `*gauss` functions |
| Python SciPy | `scipy.interpolate.{BarycentricInterpolator, lagrange, PPoly, BPoly, CubicSpline, PchipInterpolator}` | Section 7 `PolyInterpolation`, `PiecewisePoly`, `BernsteinPoly` |
| Python SymPy | `Poly`, `factor`, `gcd`, `resultant`, `discriminant`, `sqf`, `groebner`, `solve_poly_system`, `cyclotomic_poly`, `minimal_polynomial`, `real_roots`, `count_roots`, `nroots` | Sections 2.1, 3, 7 (symbolic coefficients in `$std::sym` not provided; exact `Ratio`/`i128`/$\mathbb F_p$ instead) |
| Python mpmath | `polyroots`, `chebyt` | `nroots` with extended-precision scalar; `eval_chebyt` |
| C/C++ Boost.Math | `polynomial<T>` class, `chebyshev_t/u`, `legendre_p/q`, `laguerre`, `hermite` | `Poly[T]`, `eval_*` |
| C++ FLINT / NTL / PARI | `fmpz_poly`, `nmod_poly`, `ZZX` factoring, `GF2X` | `FiniteFieldPoly`, `PolyFactoring` (GF(2^k) bit-sliced fast path: not provided; use `FiniteFieldPoly` over extension modulus) |
| C++ Eigen | `Eigen::Polynomials` (`polynomialSolver`, `poly_eval`) | `Poly::roots`, `eval` |
| Java Apache Commons Math | `PolynomialFunction`, `PolynomialsUtils`, `LaguerreSolver`, `PolynomialSplineFunction` | `Poly`, `*gauss`, `PiecewisePoly` |
| Rust | `polynomial` crate, `nalgebra::polynomial` (companion roots), `ndarray-polynomial` | `Poly`, `polycompanion` |
| Mathematica/Maple | `GroebnerBasis`, `Resultant`, `Apart` | `groebner_basis`, `resultant`, `partial_fractions` |
| Not provided | Symbolic-coefficient polynomial rings, sparse multivariate factorisation, F5 Groebner, real algebraic numbers (CAD) | out of scope |

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `apart`, `together` | rational function | partial fractions | `NonRational` | numeric roots | [partial-fractions](../../adv-math-calc/math/partial-fractions/partial-fractions.md) |
| `factor`, `expand` | poly expr | expr | `NotFactorable` | numeric roots | [factor-expand](../../adv-math-calc/math/algebra/factor-expand/factor-expand.md) |
