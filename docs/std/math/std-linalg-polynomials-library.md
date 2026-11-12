# LINALG PACKAGE MEMBER: UNIVARIATE & MULTIVARIATE POLYNOMIALS & ALGEBRAIC IDEALS ($std::linalg::poly)

- **NOTE**: Member #5 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::poly` (complete **`numpy.polynomial`** parity across `ABCPolyBase`, `Polynomial`, `Chebyshev`, `Legendre`, `Laguerre`, `Hermite`, `HermiteE`, and all 7 functional submodules `polyutils`, `polynomial`, `chebyshev`, `legendre`, `laguerre`, `hermite`, `hermite_e`, plus legacy `poly1d` & multivariate Groebner ideals), connecting seamlessly with [`$std::transforms`](std-transforms-library.md) (`FFT`/`NTT` fast polynomial multiplication) and [`$std::advmath::roots`](std-advmath-roots-optimize-library.md) (`AberthEhrlich`/Sturm root finding).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. POLYNOMIAL BASES, FULL ARITHMETIC, CALCULUS & MATRIX POLYNOMIALS (`$std::linalg::poly`)

| Feature / Operation | Supported Bases & Algorithms | Notes & Complexity |
| :--- | :--- | :--- |
| **Orthogonal & Standard Bases (`PolyBasis`)** | `PowerMonomial` ($x^k$), **`ChebyshevT`** ($T_k(x)$), **`LegendreP`** ($P_k(x)$), **`HermiteH`** ($H_k(x)$), **`LaguerreL`** ($L_k(x)$), **`BernsteinBezier`**, `NewtonDividedDiff` | Lossless basis conversion via Clenshaw / three-term recurrence! |
| **Polynomial Arithmetic (`+`, `-`, `*`, `divmod`, `pow`)** | Direct, Karatsuba, & **$O(N\log N)$ `FFT` / `NTT`** multiplication; exact **Euclidean `divmod` ($P = Q\cdot D + R$)**; `compose(P, Q)` | Supports `float64`, `cmplx-float64`, exact `i128`, `Ratio`, & finite field $\mathbb{Z}_p$! |
| **Evaluation (`eval`, `polyval_matrix`)** | Horner / Clenshaw summation (`eval`), synthetic division with $1\text{st}/k\text{-th}$ derivs, Paterson–Stockmeyer **$P(A)$ matrix evaluation** | Powers matrix functional calculus & Cayley–Hamilton verification |
| **Calculus & Least-Squares Fitting** | Formal `deriv(k)`, formal `integ(k)`, **`polyfit`** (Vandermonde / Chebyshev QR weighted least-squares), Lagrange & Hermite-Birkhoff interpolation | Numerically immune to ill-conditioned Vandermonde when Chebyshev basis is selected |

# 2. POLYNOMIAL GCD, RESULTANTS, PARTIAL FRACTIONS & MULTIVARIATE GROEBNER BASES

- **Euclidean Algebra**: Exact Polynomial **`gcd`**, **`lcm`**, and **Extended Euclidean Algorithm `xgcd(P, Q)`** returning Bézout cofactors $U P + V Q = G$ (`GCD`), **Sylvester Resultant** & **Discriminant** (detects multiple roots or common roots of two polynomials without factoring!), and **Yun Square-Free Factorization**.
- **Rational Functions & Partial Fractions (`PolyRational`)**: Exact rational simplification $P(x)/Q(x)$, **Heaviside / Partial Fraction Expansion (`partial_fractions` / `residue`)** extracting poles, multiplicities, residues, and direct term (feeding [`$std::transforms::laplace`](std-transforms-library.md) and `$std::transforms::z_transform`!).
- **Multivariate Polynomials (`MultiPoly[T]`) & Algebraic Ideals**: Sparse monomial-exponent dictionary supporting **Lex**, **Graded Lex (`grlex`)**, and **Graded Reverse Lex (`grevlex`)** term orderings, Multivariate Division, **Buchberger's Algorithm (`groebner_basis`)** solving multivariate polynomial systems exactly!
- **Matrix Characteristic & Minimal Polynomials**: `characteristic_poly(A)` via Faddeev–LeVerrier / Hessenberg Krylov, and exact `minimal_poly(A)`.

```vetra
$enum: PolyBasis         { PowerMonomial, ChebyshevT, LegendreP, HermiteH, LaguerreL, BernsteinBezier, NewtonBasis }
$enum: MonomialOrder     { Lexicographic, GradedLex, GradedRevLex }

$struct: Poly[T <- float64] {
    $arr[T] coeffs;                         # Ascending c[0] + c[1]*B_1(x) + ... + c[d]*B_d(x)
    PolyBasis basis <- PolyBasis::PowerMonomial;

    $mtd: "from_coeffs"(&$arr[T] c, PolyBasis basis <- PolyBasis::PowerMonomial) -> Poly[T];
    $mtd: "from_roots"(&$arr[cmplx-float64] roots, T leading_scale <- 1.0) -> Poly[cmplx-float64];
    $mtd: "degree"($self_ref) -> i64;
    $mtd: "convert_basis"($self_ref, PolyBasis target) -> Poly[T];
    $fn:"eval"($self_ref, T x) -> T;       # Horner / Clenshaw recurrence
    $fn:"polyval_matrix"($self_ref, &Mat[float64] A) -> Mat[float64];
    $fn:"add"($self_ref, &Poly[T] rhs) -> Poly[T];
    $fn:"sub"($self_ref, &Poly[T] rhs) -> Poly[T];
    $fn:"mul"($self_ref, &Poly[T] rhs) -> Poly[T]; # Auto-dispatches Karatsuba or FFT/NTT
    $fn:"divmod"($self_ref, &Poly[T] divisor) -> (Poly[T] quotient, Poly[T] remainder);
    $fn:"compose"($self_ref, &Poly[T] inner_q) -> Poly[T];
    $fn:"deriv"($self_ref, u32 order <- 1u) -> Poly[T];
    $fn:"integ"($self_ref, u32 order <- 1u, T const_c <- 0.0) -> Poly[T];
    $fn:"roots"($self_ref) -> $arr[cmplx-float64]; # Calls Aberth-Ehrlich / Companion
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
    $mtd: "gcd"[T](&Poly[T] a, &Poly[T] b) -> Poly[T];
    $mtd: "xgcd"[T](&Poly[T] a, &Poly[T] b) -> (Poly[T] g, Poly[T] u, Poly[T] v);
    $mtd: "resultant"(&Poly[float64] p, &Poly[float64] q) -> float64;
    $mtd: "discriminant"(&Poly[float64] p) -> float64;
    $mtd: "square_free_yun"(&Poly[float64] p) -> $arr[(Poly[float64] factor, u32 mult)];
    $mtd: "partial_fractions"(&Poly[float64] num, &Poly[float64] den) -> ($arr[PartialFractionTerm] poles, Poly[float64] direct_poly);
    $mtd: "polyfit"(&$arr[float64] x, &$arr[float64] y, u32 deg, PolyBasis basis <- PolyBasis::ChebyshevT) -> Poly[float64];
    $mtd: "characteristic_poly"(&Mat[float64] A) -> Poly[float64];
    $mtd: "minimal_poly"(&Mat[float64] A) -> Poly[float64];
    $mtd: "groebner_basis"[T](&$arr[MultiPoly[T]] ideal_generators, MonomialOrder order <- MonomialOrder::GradedRevLex) -> $arr[MultiPoly[T]];
}

$export: {
    PolyBasis, MonomialOrder, Poly, ABCPolyBase, Polynomial, Chebyshev, Legendre, Laguerre, Hermite, HermiteE,
    Poly1d, PolyUtils, PolyModuleFn, ChebModuleFn, LegModuleFn, LagModuleFn, HermModuleFn, HermeModuleFn,
    PartialFractionTerm, MultiPoly, PolyAlgebra, PolyRational, PadeApproximantSpec,
    SturmRootIsolator, FiniteFieldPoly, PolyAlgebraError, PolyDomainError, $state_poly_uninitialized,
    $state_poly_degree_normalized, $state_poly_fft_ntt_convolution, $state_poly_euclidean_prs_reduction, $state_poly_buchberger_spoly_loop,
    $state_poly_algebra_converged, $state_poly_zero_divisor_fault, PolynomialAlgebraStateMachine, execute_groebner_buchberger_pipeline
};
```

## 2A. Complete `numpy.polynomial` Parity (`ABCPolyBase`, 6 Classes, 7 Submodules & `poly1d`)

```vetra
$enum: PolyDomainError { DomainWindowMismatch, RankWarning }

$trait: ABCPolyBase[T] {
    $fn:"basis_name"() -> str;
    $fn:"domain"(&self) -> (float64, float64);
    $fn:"window"(&self) -> (float64, float64);
    $fn:"symbol"(&self) -> str;
    $fn:"mapparms"(&self) -> (float64 offset, float64 scale);
    $fn:"has_samecoef"(&self, &Self other) -> bool;
    $fn:"has_samedomain"(&self, &Self other) -> bool;
    $fn:"has_sametype"(&self, &Any other) -> bool;
    $fn:"has_samewindow"(&self, &Self other) -> bool;
    $fn:"degree"(&self) -> usize;
    $fn:"trim"(&self, float64 tol <- 0.0) -> Self;
    $fn:"truncate"(&self, usize size) -> Self;
    $fn:"cutdeg"(&self, usize deg) -> Self;
    $fn:"deriv"(&self, usize m <- 1u) -> Self;
    $fn:"integ"(&self, usize m <- 1u, &$arr[T] k <- [], Option[T] lbnd <- None) -> Self;
    $fn:"roots"(&self) -> $arr[cmplx-float64];
    $fn:"linspace"(&self, usize n <- 100u, Option[(float64, float64)] domain <- None) -> ($arr[float64] x, $arr[T] y);
    $fn:"convert"[Target](&self, Option[(float64, float64)] domain <- None, Option[(float64, float64)] window <- None) -> Target;
    $fn:"copy"(&self) -> Self;
}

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

# Functional Submodules (`$std::linalg::poly::*`):
# 1. PolyUtils (`numpy.polynomial.polyutils`): as_series, trimseq, trimcoef, getdomain, mapdomain, mapparms, format_float
# 2. PolyModuleFn (`polynomial`): polyadd, polysub, polymulx, polymul, polydiv, polypow, polyder, polyint, polyval, polyval2d, polyval3d, polygrid2d, polygrid3d, polyvander, polyvander2d, polyvander3d, polyfit, polycompanion, polyroots, polyfromroots, polyvalfromroots, polyline, polytrim
# 3. ChebModuleFn (`chebyshev`): chebadd..chebvander3d, chebpts1, chebpts2, chebinterpolate, chebgauss, chebweight, cheb2poly, poly2cheb
# 4. LegModuleFn  (`legendre`):  legadd..legvander3d, leggauss, legweight, leg2poly, poly2leg
# 5. LagModuleFn  (`laguerre`):  lagadd..lagvander3d, laggauss, lagweight, lag2poly, poly2lag
# 6. HermModuleFn (`hermite`):   hermadd..hermvander3d, hermgauss, hermweight, herm2poly, poly2herm
# 7. HermeModuleFn(`hermite_e`): hermeadd..hermevander3d, hermegauss, hermeweight, herme2poly, poly2herme
# Legacy NumPy API (`Poly1d`): coeffs, order, variable, r (roots), integ, deriv, poly, roots, polyint, polyder, polyadd, polysub, polymul, polydiv, polyfit, polyval
$cls: ($name <- "Poly1d") {
    $attr: coeffs: $arr[float64]; $attr: order: usize; $attr: variable: str; $attr: r: $arr[cmplx-float64];
    $mtd: "new"(&$arr[float64] c_or_r, bool r <- false, str variable <- "x") -> Poly1d;
    $mtd: "deriv"($self_ref, usize m <- 1u) -> Poly1d;
    $mtd: "integ"($self_ref, usize m <- 1u, float64 k <- 0.0) -> Poly1d;
}
```

---

# 3. RATIONAL FUNCTIONS, PADÉ APPROXIMANTS, STURM SEQUENCES & FINITE-FIELD $\text{GF}(p)$ POLYNOMIALS (`$std::linalg::poly::rational`)

## 1. Rational Function Arithmetic (`PolyRational`), Padé Approximants & Sturm Real-Root Isolation
- **Exact Rational Function Field (`PolyRational[T]`)**: Automatic canonical reduction $P(x)/Q(x)$ by dividing out $\gcd(P, Q)$ and normalizing the leading coefficient of $Q(x)$ to $1$; supports `+`, `-`, `*`, `/`, formal differentiation $(P'Q - PQ')/Q^2$, and **Padé $[L/M]$ Rational Approximants** from power series coefficients via Toeplitz linear solver!
- **Sturm's Theorem & Vincent–Collins–Akritas (`VCA`) Real Root Isolation (`SturmRootIsolator`)**: Computes exact sign variations of the Sturm remainder sequence $P_0(x), P_1(x) = P_0'(x), P_{k+1} = -\text{rem}(P_{k-1}, P_k)$ to count and isolate all distinct real roots in any interval $[a, b]$ with **zero missed roots**!
- **Finite-Field Polynomials (`FiniteFieldPoly`)**: Exact arithmetic in $\mathbb{F}_p[x]$ and extension fields $\text{GF}(p^k) = \mathbb{F}_p[x]/\langle m(x)\rangle$, including **Cantor–Zassenhaus** and **Berlekamp** factorization!

```vetra
$enum: PolyAlgebraError { DivisionByZeroPolynomial, PadéToeplitzSingular, NonPrimeModulusField, GroebnerDegreeBoundExceeded }

$struct: PolyRational[T <- float64] {
    Poly[T] numerator;
    Poly[T] denominator;

    $mtd: "simplify_canonical"($self_ref) -> Result[PolyRational[T], PolyAlgebraError];
    $fn:"eval"($self_ref, T x) -> T;
    $fn:"add"($self_ref, &PolyRational[T] rhs) -> PolyRational[T];
    $fn:"mul"($self_ref, &PolyRational[T] rhs) -> PolyRational[T];
    $fn:"deriv"($self_ref) -> PolyRational[T];
}

$struct: FiniteFieldPoly {
    u64 prime_modulus_p;
    $arr[u64] coeffs_mod_p;

    $mtd: "mul_ntt"($self_ref, &FiniteFieldPoly rhs) -> FiniteFieldPoly;
    $mtd: "gcd_monic"($self_ref, &FiniteFieldPoly rhs) -> FiniteFieldPoly;
    $mtd: "is_irreducible_rabin"($self_ref) -> bool;
}

$cls: "SturmAndPadeEngine" {
    $mtd: "pade_approximant"(&Poly[float64] maclaurin_series, u32 num_deg_L, u32 den_deg_M) -> Result[PolyRational[float64], PolyAlgebraError];
    $mtd: "sturm_real_root_count"(&Poly[float64] p, float64 a_low, float64 b_high) -> u32;
    $mtd: "isolate_real_roots_sturm"(&Poly[float64] p, float64 domain_min, float64 domain_max, float64 tol <- 1e-12) -> $arr[(float64 left, float64 right)];
    $mtd: "factor_cantor_zassenhaus"(&FiniteFieldPoly f) -> $arr[(FiniteFieldPoly irreducible_factor, u32 multiplicity)];
}
```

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

$stmac: PolynomialAlgebraStateMachine {
    $states: {
        $state_poly_uninitialized,
        $state_poly_degree_normalized,
        $state_poly_fft_ntt_convolution,
        $state_poly_euclidean_prs_reduction,
        $state_poly_buchberger_spoly_loop,
        $state_poly_algebra_converged,
        $state_poly_zero_divisor_fault
    };
    $initial: $state_poly_uninitialized;
    $terminal: { $state_poly_algebra_converged, $state_poly_zero_divisor_fault };

    $trans: $state_poly_uninitialized -> $state_poly_zero_divisor_fault : "divisor_polynomial_is_identically_zero";
    $trans: $state_poly_uninitialized -> $state_poly_degree_normalized : "strip_leading_zeros_and_normalize";
    $trans: $state_poly_degree_normalized -> $state_poly_fft_ntt_convolution : "zero_pad_to_power_of_two_and_fft";
    $trans: $state_poly_fft_ntt_convolution -> $state_poly_algebra_converged : "pointwise_mul_and_inverse_fft";
    $trans: $state_poly_degree_normalized -> $state_poly_euclidean_prs_reduction : "launch_subresultant_prs_chain";
    $trans: $state_poly_euclidean_prs_reduction -> $state_poly_algebra_converged : "remainder_vanishes_monic_gcd_ready";
    $trans: $state_poly_degree_normalized -> $state_poly_buchberger_spoly_loop : "initialize_s_polynomial_pair_queue";
    $trans: $state_poly_buchberger_spoly_loop -> $state_poly_algebra_converged : "buchberger_criterion_zero_remainders";
}

$@Hod: "vmem_tier"($tier2_ram)
$fn: "execute_groebner_buchberger_pipeline"(&$arr[MultiPoly[float64]] generators) -> Result[$arr[MultiPoly[float64]], PolyAlgebraError] {
    $if (generators.len() == 0u) {
        $ret Err(PolyAlgebraError::DivisionByZeroPolynomial);
    }
    $ret Ok(PolyAlgebra::groebner_basis(generators, MonomialOrder::GradedRevLex));
}
```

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

    # 2. Chebyshev least-squares fit & partial fraction expansion
    Poly[float64] num <- Poly::from_coeffs([1.0], PolyBasis::PowerMonomial);
    ($arr[PartialFractionTerm] poles, Poly[float64] direct) <- PolyAlgebra::partial_fractions(&num, &p);
    $ret 0;
}
```
