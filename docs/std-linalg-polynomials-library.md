# LINALG PACKAGE MEMBER: UNIVARIATE & MULTIVARIATE POLYNOMIALS & ALGEBRAIC IDEALS ($std::linalg::poly)

- **NOTE**: Member #5 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::poly`, connecting seamlessly with [`$std::transforms`](std-transforms-library.md) (`FFT`/`NTT` fast polynomial multiplication) and [`$std::advmath::roots`](std-advmath-roots-optimize-library.md) (`AberthEhrlich`/Sturm root finding).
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

$export: { PolyBasis, MonomialOrder, Poly, PartialFractionTerm, MultiPoly, PolyAlgebra };
```

