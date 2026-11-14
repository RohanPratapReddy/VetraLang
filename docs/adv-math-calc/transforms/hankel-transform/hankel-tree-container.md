# HANKEL TRANSFORM TREE CONTAINER — `HankelTree` (`$std::tree::hankel`) : A FROZEN FOURIER-BESSEL & CYLINDRICAL BVP TREE OVER `hankel-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::hankel` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 330 entries** of [`hankel-transforms.md`](./hankel-transforms.md) (158 table rows + 172 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a radially symmetric or cylindrical BVP function `f(r)` of order `nu >= -1/2`, what is its Hankel (Fourier-Bessel) transform `H_nu{f}(k)`, its radial Laplacian eigenvalue, or its finite/QDHT transform?"*

```mermaid
flowchart LR
    CAT["hankel-transforms.md<br/>(330 entries)"] --> BLD["HankelTreeBuilder"] --> BIN[".vhnk (mmap, CRC32C)"] --> TREE["HankelTree"] --> EMIT["HankelEmitter / BesselBVPSolver"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **6 Parts**, **13 Chapters**, **25 Groups**, **330 Leaves** (172 rules + 158 rows), **45 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **5728 B (~5.6 KiB)**; Cold (Tier 4) = 16N: 5280 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: HankelKind : u8 { DefinitionInvolution = 0, OperationalRule = 1, RadialFourierEquiv = 2, ElementaryPair = 3, BesselAlgebraicPair = 4, CylindricalBVP = 5, OpticsSommerfeld = 6, FiniteDiscreteQDHT = 7 }
$struct: HankelLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: HankelBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: HankelLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.vhnk` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`HankelEpochGuard`); `.vhnk` magic `"VHNK"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8321..E8328`)
```vetra
$struct: $state_hnktree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_hnktree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_hnktree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_hnktree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_hnktree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_hnktree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_hnktree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "hankel_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_hnktree_empty;
    $transition: ($from <- &$state_hnktree_empty,          $to <- &$state_hnktree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_hnktree_ingesting; }
    $transition: ($from <- &$state_hnktree_ingesting,      $to <- &$state_hnktree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_hnktree_canonicalizing; }
    $transition: ($from <- &$state_hnktree_canonicalizing, $to <- &$state_hnktree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_hnktree_phf_building; }
    $transition: ($from <- &$state_hnktree_phf_building,   $to <- &$state_hnktree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_hnktree_frozen_ready; }
    $transition: ($from <- &$state_hnktree_empty,          $to <- &$state_hnktree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_hnktree_mmap_readonly; }
    $transition: ($from <- &$state_hnktree_mmap_readonly,  $to <- &$state_hnktree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_hnktree_corrupted; }
}
$struct: HankelRuleNotFound        { u32 code <- 8321u; str error_id <- "E8321"; str head; str message; }
$struct: HankelDomainViolation     { u32 code <- 8322u; str error_id <- "E8322"; u32 leaf; str detail; str message; }
$struct: HankelCatalogCorruptError { u32 code <- 8328u; str error_id <- "E8328"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, HankelKind },
    $struct: { HankelLeafHot, HankelBranchRecord, HankelLeafCold,
               $state_hnktree_empty, $state_hnktree_ingesting, $state_hnktree_canonicalizing, $state_hnktree_phf_building, $state_hnktree_frozen_ready, $state_hnktree_mmap_readonly, $state_hnktree_corrupted,
               HankelRuleNotFound, HankelDomainViolation, HankelCatalogCorruptError },
    $stmac:  { hankel_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`mellin-transforms.md`](../mellin-transform/mellin-transforms.md), [`pde.md`](../../calculus/differential-equations/pde/pde.md), [`hankel-transforms.md`](./hankel-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Definition, Self-Reciprocity, Radial Fourier Equivalence, Operational Rules & Pairs)** | 0 | 25 | 25 |
| P01.C01 | Core Hankel Definitions & Operational Rules | 0 | 10 | 10 |
| P01.C02 | Hankel Transform Pairs Table | 10 | 25 | 15 |
| **P02** | **CYLINDRICAL BVPS, OPTICS/DIFFRACTION, SOMMERFELD IDENTITIES & FINITE/DISCRETE HANKEL** | 25 | 34 | 9 |
| P02.C01 | Advanced Hankel & BVP Theorems | 25 | 29 | 4 |
| P02.C02 | Advanced Hankel Table | 29 | 34 | 5 |
| **P03** | **CONVENTIONS, INVERSION THEOREMS AND THE FOURIER-HANKEL-ABEL CYCLE** | 34 | 200 | 166 |
| P03.C01 | Core Rules | 34 | 80 | 46 |
| P03.C02 | Extended Hankel Transform Pairs Table | 80 | 145 | 65 |
| P03.C03 | Exponential and Algebraic Family Pairs and Bessel Integral Constants Table | 145 | 168 | 23 |
| P03.C04 | Kernel, Order and Worked Identity Table | 168 | 200 | 32 |
| **P04** | **DISCRETE AND FAST ALGORITHMS, FOURIER-BESSEL AND DINI SERIES, RELATED INDEX TRANSFORMS** | 200 | 245 | 45 |
| P04.C01 | Core Rules | 200 | 238 | 38 |
| P04.C02 | Fourier-Bessel and Hankel Series Table | 238 | 245 | 7 |
| **P05** | **PDES, OPTICS, ACOUSTICS, SEISMOLOGY, ELECTROSTATICS AND MACHINE LEARNING APPLICATIONS** | 245 | 303 | 58 |
| P05.C01 | Core Rules | 245 | 292 | 47 |
| P05.C02 | Axisymmetric PDE Table | 292 | 303 | 11 |
| **P06** | **DISAMBIGUATION: HANKEL FUNCTIONS, HANKEL MATRICES AND HANKEL CONTOURS** | 303 | 330 | 27 |
| P06.C01 | Core Rules | 303 | 330 | 27 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `hankel-transforms.md`, 404 lines, SHA-256 `76bf3c120c181c5bda0fed18738aa578b13d2e1617d11fe4d1d95ed78454f176` |
| Table rows parsed | 158 |
| Rule lines parsed | 172 |
| **Leaves emitted below** | **330** |
| Source pipe-lines accounted for | 190 = 158 rows + 172 rule rows + 7 header rows + 7 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 330 of 330 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Definition, Self-Reciprocity, Radial Fourier Equivalence, Operational Rules & Pairs)  (leaves 0..24)


#### P01.C01 Core Hankel Definitions & Operational Rules  (leaves 0..9, 10 leaves)

> Scope: Exhaustive catalog of Hankel (Fourier-Bessel) transforms for cylindrical and radially symmetric problems: order-nu definition, symmetric and asymmetric normalizations, inversion and Plancherel theorems, relation to 2D/3D/nD radial Fourier transforms (Fourier-Hankel decomposition, Bochner, Abel-Fourier-Hankel cycle), the cases nu = 0, 1/2, 3/2, 1 and half-integer reductions to sine/cosine transforms, operational rules (linearity, scaling, order shift and Bessel operator, Parseval, convolution/Hankel product, generalized translation, moments, large-k asymptotics, Riemann-Lebesgue, Mellin multiplier), a numerically checked pair table for orders 0, 1 and nu (disks and rings, Gaussians, exponentials, Yukawa, Laguerre-Gauss, Bessel-Gauss, Sonine and Weber-Schafheitlin integrals, jinc/Airy, Matern, power functions), discrete and fast algorithms (DHT, QDHT, Siegman/Talman/FFTLog, Ogata and Longman quadrature, Fourier-Bessel and Dini series, finite Hankel transform), related index transforms (Hankel-Clifford, Kontorovich-Lebedev, Mehler-Fock, Weber, Meijer, modified and generalized Hankel transforms, Hankel transform of distributions), applications (axisymmetric Laplace/heat/wave/Helmholtz PDEs, Sommerfeld/Weyl identities, Fresnel and Fraunhofer diffraction, optical transfer function, Bessel and Gaussian beams, acoustics, seismology, electrostatics, radial kernels and rotation-invariant ML layers), and disambiguation of Hankel functions, Hankel matrices and Hankel contours.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `8737ea0e` | `Rule` | `Forward & Inverse Hankel Transform (Symmetric, nu >= -1/2)` | `H_nu{f}(k) = F_nu(k) = int_(0..inf) f(r) * J_nu(k*r) * r dr; inverse is identical H_nu^(-1) = H_nu (self-reciprocal involution)` |
| 1 | `b3d97cf9` | `Rule` | `Asymmetric Convention Variant` | `some texts define H_nu_asym{f}(k) = int_(0..inf) f(r)*J_nu(k*r)*sqrt(k*r) dr (symmetric unitary in L**2(0,inf) with dr)` |
| 2 | `61731237` | `Rule` | `2D Radial Fourier Equivalence (nu = 0)` | `for f(x, y) = f(r), 2D Fourier F_2{f}(k) = 2*pi * H_0{f}(k); inverse = (1/(2*pi)) * H_0{F_2}` |
| 3 | `d72b4d20` | `Rule` | `nD Radial Fourier Equivalence` | `for f(r) in R**n, F_n{f}(k) = (2*pi)**(n/2) * k**(1 - n/2) * H_(n/2 - 1){r**(n/2 - 1) * f(r)}(k)` |
| 4 | `b110859c` | `Rule` | `Linearity` | `H_nu{a*f + b*g}(k) = a*F_nu(k) + b*G_nu(k)` |
| 5 | `90511249` | `Rule` | `Scaling Property (a > 0)` | `H_nu{f(a*r)}(k) = (1 / a**2) * F_nu(k / a)` |
| 6 | `edc5c6f8` | `Rule` | `Bessel Differential Operator Rule` | `H_nu{(1/r)*d/dr(r*df/dr) - (nu**2/r**2)*f}(k) = -k**2 * F_nu(k)` |
| 7 | `cb7bb2bc` | `Rule` | `Derivative-Shift Recurrences` | `H_nu{r**(nu-1)*d/dr(r**(1-nu)*f)} = -k*H_(nu-1){f}; H_nu{r**(-nu-1)*d/dr(r**(nu+1)*f)} = k*H_(nu+1){f}` |
| 8 | `6823d999` | `Rule` | `Parseval-Hankel Theorem` | `int_(0..inf) f(r)*conj(g(r))*r dr = int_(0..inf) F_nu(k)*conj(G_nu(k))*k dk` |
| 9 | `47498286` | `Rule` | `Hankel Convolution (Generalized Translation)` | `H_0{f *_H g}(k) = 2*pi * F_0(k) * G_0(k) via radial averaging operator T_r` |


#### P01.C02 Hankel Transform Pairs Table  (leaves 10..24, 15 leaves)

| ord | key | kind | expression | Hankel transform H_nu{f}(k) |
|---:|:---|:---|:---|:---|
| | | | **Impulses, Algebraic & Power Laws** | |
| 10 | `9a77e9ac` | `Row` | `Radial delta delta(r - r_0) / r (r_0 > 0)` | `J_nu(k * r_0) (for r_0 -> 0+, nu=0 gives 1)` |
| 11 | `0595e42a` | `Row` | `Step disk H(a - r) (nu = 0)` | `(a / k) * J_1(a * k) (Airy diffraction amplitude)` |
| 12 | `95e52dba` | `Row` | `Truncated power r**nu * H(a - r)` | `a**(nu + 1) * J_(nu + 1)(a * k) / k` |
| 13 | `dd9b8b3e` | `Row` | `Parabolic disk (a**2 - r**2)**mu * H(a - r) (Re(mu) > -1, nu=0)` | `2**mu * Gamma(mu + 1) * a**(mu + 1) * J_(mu + 1)(a*k) / k**(mu + 1)` |
| 14 | `df7f6ed6` | `Row` | `Reciprocal 1 / r (nu = 0)` | `1 / k (self-reciprocal!)` |
| 15 | `b016b6ca` | `Row` | `Power r**(mu - 1) (-nu - 1 < Re(mu) < 1/2)` | `2**mu * Gamma((nu + mu + 1)/2) / (k**(mu + 1) * Gamma((nu - mu + 1)/2))` |
| | | | **Exponentials, Gaussians & Yukawa/Poisson Kernels** | |
| 16 | `1eda8a1a` | `Row` | `Gaussian e**(-a * r**2) (nu = 0, Re(a) > 0)` | `(1 / (2*a)) * e**(-k**2 / (4*a))` |
| 17 | `2fc10ba0` | `Row` | `Weighted Gaussian r**nu * e**(-a * r**2) (Re(a) > 0)` | `(k**nu / (2*a)**(nu + 1)) * e**(-k**2 / (4*a))` |
| 18 | `7ca29e96` | `Row` | `Exponential e**(-a * r) (nu = 0, a > 0)` | `a / (k**2 + a**2)**(3/2)` |
| 19 | `aed08829` | `Row` | `Screened Coulomb / Yukawa e**(-a * r) / r (nu = 0, a > 0)` | `1 / sqrt(k**2 + a**2)` |
| 20 | `72a365b4` | `Row` | `Inverse-square-root kernel (r**2 + a**2)**(-1/2) (nu = 0, a > 0, conditionally convergent)` | `e**(-a * k) / k` |
| 21 | `0213bdcf` | `Row` | `(r**2 + a**2)**(-1) (nu = 0, a > 0)` | `K_0(a * k) (modified Bessel of 2nd kind)` |
| | | | **Trigonometric & Bessel Pairs** | |
| 22 | `4936eebc` | `Row` | `sin(a * r) / r (nu = 0, a > 0)` | `H(a - k) / sqrt(a**2 - k**2)` |
| 23 | `6af94717` | `Row` | `cos(a * r) / r (nu = 0, a > 0)` | `H(k - a) / sqrt(k**2 - a**2)` |
| 24 | `deea5da4` | `Row` | `J_0(a * r) (nu = 0, a > 0)` | `delta(k - a) / k` |


### Part P02 — CYLINDRICAL BVPS, OPTICS/DIFFRACTION, SOMMERFELD IDENTITIES & FINITE/DISCRETE HANKEL  (leaves 25..33)


#### P02.C01 Advanced Hankel & BVP Theorems  (leaves 25..28, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 25 | `82d4abdc` | `Rule` | `Cylindrical Axisymmetric PDE Reduction` | `H_0 converts (d^2/dr^2 + (1/r)*d/dr + d^2/dz^2)u = 0 into ODE U_zz - k**2 * U = 0` |
| 26 | `6f3f3783` | `Rule` | `Sommerfeld Identity (Layered Media Green's Function)` | `e**(i*k_0*R)/R = int_(0..inf) (k / sqrt(k**2 - k_0**2)) * J_0(k*rho) * e**(-sqrt(k**2 - k_0**2)*abs(z)) dk (R = sqrt(rho**2+z**2))` |
| 27 | `c19d16f8` | `Rule` | `Finite Hankel Transform on [0, R]` | `H_(nu,fin){f}(j_(nu,m)) = int_(0..R) f(r)*J_nu(j_(nu,m)*r/R)*r dr (Dirichlet zeros J_nu(j_(nu,m)) = 0)` |
| 28 | `3bf4b289` | `Rule` | `Quasi-Discrete Hankel Transform (QDHT)` | `symmetric orthogonal transform matrix T_(mn) = (2/(j_(nu,N+1)*abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,n))))) * J_nu(...)` |


#### P02.C02 Advanced Hankel Table  (leaves 29..33, 5 leaves)

| ord | key | kind | expression | formula / transform / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 29 | `3bf044be` | `Row` | `Axisymmetric Laplace in half-space z > 0, u(r,0)=g(r)` | `u(r, z) = int_(0..inf) G_0(k) * e**(-k*z) * J_0(k*r) * k dk` |
| 30 | `4b537f9c` | `Row` | `Axisymmetric Heat u_t = alpha*(u_rr + (1/r)*u_r)` | `U(k, t) = U_0(k) * e**(-alpha * k**2 * t)` |
| 31 | `7ab13ef1` | `Row` | `Fraunhofer diffraction by circular aperture radius a` | `intensity I(theta) ~ (2*J_1(k*a*sin theta) / (k*a*sin theta))**2 (Airy disk)` |
| 32 | `3f591412` | `Row` | `Finite Hankel inversion (Dirichlet u(R) = 0)` | `f(r) = (2 / R**2) * sum_(m=1..inf) F_m * J_nu(j_(nu,m)*r/R) / (J_(nu+1)(j_(nu,m)))**2` |
| 33 | `337429e3` | `Row` | `Finite Hankel Neumann/Robin boundary condition` | `eigenvalues k_m satisfy k_m*R*J'_nu(k_m*R) + h*R*J_nu(k_m*R) = 0 (Dini series)` |


### Part P03 — CONVENTIONS, INVERSION THEOREMS AND THE FOURIER-HANKEL-ABEL CYCLE  (leaves 34..199)


#### P03.C01 Core Rules  (leaves 34..79, 46 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 34 | `257b1fd9` | `Rule` | `Hankel Transform of Order nu (Standard Kernel)` | `H_nu{f}(k) = F_nu(k) = int_(0..inf) f(r)*J_nu(k*r)*r dr (weight r dr, J_nu Bessel function of the first kind, order nu > -1); the inverse transform has the identical form f(r) = int_(0..inf) F_nu(k)*J_nu(k*r)*k dk` |
| 35 | `a5ad5f4e` | `Rule` | `Inversion Theorem (Hankel's Repeated Integral)` | `nu >= -1/2, f piecewise smooth on (0, inf) with int_(0..inf) abs(f(r))*sqrt(r) dr < inf => (f(r+) + f(r-))/2 = int_(0..inf) k*J_nu(k*r) dk int_(0..inf) f(s)*J_nu(k*s)*s ds (equals f(r) at continuity points)` |
| 36 | `34cb4e95` | `Rule` | `Plancherel Theorem` | `H_nu is a unitary involution on L**2((0, inf), r dr) (nu > -1): int abs(f)**2 r dr = int abs(F_nu)**2 k dk and H_nu**2 = I; the spectrum is {+1, -1}` |
| 37 | `f91e78f8` | `Rule` | `Hankel Transform Existence` | `f in L**1((0, inf), r dr) and nu >= 0 => F_nu is bounded, continuous, F_nu(k) tends to 0 as k tends to inf (Riemann-Lebesgue for Hankel), and F_nu(0) = int f r dr for nu = 0 and 0 for nu > 0` |
| 38 | `ae6b5e2f` | `Rule` | `Asymmetric (Unitary on L**2(dr)) Convention` | `tilde H_nu{g}(k) = int_(0..inf) g(r)*J_nu(k*r)*sqrt(k*r) dr, related to the standard one by g(r) = sqrt(r)*f(r), G(k) = sqrt(k)*F_nu(k); self-inverse on L**2((0, inf), dr)` |
| 39 | `d4ab5cc2` | `Rule` | `Frequency Convention (Cycles, Order 0)` | `F(rho) = 2*pi * int_(0..inf) f(r)*J_0(2*pi*rho*r)*r dr is the 2D Fourier transform in ordinary frequency rho = k/(2*pi); its inverse has the same form (self-reciprocal)` |
| 40 | `f366f14c` | `Rule` | `Radial Fourier Convention (2D Angular Frequency)` | `F_2{f}(k) = int_(R**2) f(abs(x))*e**(-i*k.x) dx = 2*pi * H_0{f}(k) and the inverse is f(r) = (1/(2*pi)) * H_0{F_2}(r) (since the 2D inverse has measure dk/(2*pi)**2)` |
| 41 | `4c52eaaa` | `Rule` | `Jacobi-Anger Expansion` | `e**(i*k*r*cos(theta)) = sum_(n in Z) i**n*J_n(k*r)*e**(i*n*theta); source of the Hankel kernels in the 2D Fourier transform` |
| 42 | `69fd2297` | `Rule` | `Fourier-Hankel Decomposition in 2D` | `F_2{f(r)*e**(i*n*theta)}(k, phi) = 2*pi*(-i)**n * e**(i*n*phi) * H_n{f}(k); orders are the angular harmonics n` |
| 43 | `061f1959` | `Rule` | `Fourier-Hankel Decomposition in R**d (Bochner)` | `F_d{f(r)*Y_l(omega)}(k, hat k) = (2*pi)**(d/2) * (-i)**l * k**(1 - d/2) * H_(l + d/2 - 1){r**(d/2 - 1) * f}(k) * Y_l(hat k) (Y_l spherical harmonic of degree l)` |
| 44 | `a526d36f` | `Rule` | `Radial Fourier Transform in R**d` | `F_d{f}(k) = (2*pi)**(d/2) * k**(1 - d/2) * H_(d/2 - 1){r**(d/2 - 1) * f}(k) (d = 2: order 0; d = 3: order 1/2; d = 1: order -1/2)` |
| 45 | `cc5b4f71` | `Rule` | `Dimension Shifting Identity` | `F_(d+2){f}(k) = -(2*pi/k) * d/dk F_d{f}(k) for radial f (raising the dimension by 2 acts by -(2*pi/k) d/dk on the radial Fourier transform)` |
| 46 | `b6cebc95` | `Rule` | `Abel Transform` | `(A f)(x) = 2 * int_(x..inf) f(r)*r dr/sqrt(r**2 - x**2) = int_(-inf..inf) f(sqrt(x**2 + y**2)) dy (line integral of a radial function); inverse f(r) = -(1/pi) * int_(r..inf) (Af)'(x) dx/sqrt(x**2 - r**2)` |
| 47 | `5ca7519b` | `Rule` | `Abel-Fourier-Hankel Cycle (Projection-Slice)` | `F_1{A f}(k) = F_2{f}(k) = 2*pi * H_0{f}(k), i.e. H_0 = (1/(2*pi)) * F_1 o A (Abel transform, then 1D Fourier transform) and A = 2*pi * F_1**(-1) o H_0; the three transforms A, F_1, H_0 close a cycle` |
| 48 | `607a55d6` | `Rule` | `Abel Transform Pairs` | `A{e**(-a*r**2)}(x) = sqrt(pi/a)*e**(-a*x**2); A{H(1 - r)}(x) = 2*sqrt(1 - x**2)*H(1 - abs(x)); A{(1 - r**2)**mu * H(1 - r)}(x) = sqrt(pi)*Gamma(mu + 1)/Gamma(mu + 3/2) * (1 - x**2)**(mu + 1/2) * H(1 - abs(x))` |
| 49 | `be43c1a7` | `Rule` | `Hankel Transform via Abel and FFT (Candel)` | `compute A f by a single integral per x (or by quadrature in x = sqrt(r**2 - s**2)), then a 1D FFT; H_0 f(k) = (1/2pi) * (FFT of A f)(k), cost O(N log N) after the Abel step` |
| 50 | `644d1649` | `Rule` | `Order Shift by Bessel Recurrences` | `H_nu{f/r}(k) = (k/(2*nu)) * (H_(nu-1){f}(k) + H_(nu+1){f}(k)) for nu != 0, and H_nu{f'}(k) = (k/(2*nu)) * ((nu - 1)*H_(nu+1){f}(k) - (nu + 1)*H_(nu-1){f}(k)) (boundary terms vanish)` |
| 51 | `4cdc621b` | `Rule` | `Differentiation in k (Raise and Lower Order)` | `H_(nu+1){r*f}(k) = -k**nu * d/dk (k**(-nu) * F_nu(k)) and H_(nu-1){r*f}(k) = k**(-nu) * d/dk (k**nu * F_nu(k))` |
| 52 | `dd59bf86` | `Rule` | `Multiplication by r**2` | `H_nu{r**2*f}(k) = -(F_nu'' + F_nu'/k - nu**2*F_nu/k**2) = -(Bessel operator in k) applied to F_nu (dual to the differentiation rule)` |
| 53 | `e405b0f3` | `Rule` | `Self-Reciprocal Functions` | `eigenfunctions of H_nu are r**nu*e**(-r**2/2)*L_n^(nu)(r**2) with eigenvalue (-1)**n (n = 0, 1, 2, ...); they form an orthogonal basis of L**2((0, inf), r dr) for nu > -1` |
| 54 | `e16564a1` | `Rule` | `Hankel Transform as a Mellin Multiplier` | `int_0^inf F_nu(k)*k**(s-1) dk = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * int_0^inf f(r)*r**(1-s) dr, i.e. M[F_nu](s) = M[J_nu](s) * M[f](2 - s) in a common strip` |
| 55 | `c5e9d510` | `Rule` | `Mellin-Barnes Representation of the Hankel Transform` | `F_nu(k) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M[f](2 - s) * k**(-s) ds (Mellin inversion; closing left or right gives the series of F_nu at small and large k)` |
| 56 | `06becb27` | `Rule` | `Small-k Expansion (Moments)` | `F_nu(k) = sum_(m>=0) (-1)**m*(k/2)**(2*m + nu)/(m!*Gamma(m + nu + 1)) * int_0^inf f(r)*r**(2*m + nu + 1) dr (when all moments exist); the leading coefficient is the (nu + 1)-st moment` |
| 57 | `c8a412fe` | `Rule` | `Large-k Asymptotics from Small-r Behavior: if f(r) ~ sum_n c_n*r**n as r` | `0+ (smooth elsewhere, decaying) then F_nu(k) ~ sum_n c_n * 2**(n+1)*Gamma((nu + n + 2)/2)/(Gamma((nu - n)/2)*k**(n+2)) (terms with (nu - n)/2 in {0, -1, -2, ...} vanish)` |
| 58 | `33d1a993` | `Rule` | `Large-k Decay of Smooth Radial Functions` | `for nu = 0, only odd powers c_n r**n (n odd) of f near r = 0 contribute, so f smooth and even at 0 (Schwartz as a 2D function) gives F_0 decaying faster than any power of k` |
| 59 | `507fb237` | `Rule` | `Scaling Property` | `H_nu{f(a*r)}(k) = (1/a**2) * F_nu(k/a) (a > 0); equivalently H_nu{f(r/a)}(k) = a**2 * F_nu(a*k) (area scaling in 2D)` |
| 60 | `7488bf12` | `Rule` | `Parseval-Hankel Identity (Same Order)` | `int_0^inf f(r)*conj(g(r))*r dr = int_0^inf F_nu(k)*conj(G_nu(k))*k dk (f, g in L**2(r dr))` |
| 61 | `10ab6d31` | `Rule` | `Power Weight Parseval Variant` | `int_0^inf F_nu(k)*g(k)*k dk = int_0^inf f(r)*G_nu(r)*r dr (the transform can be moved from one side of a product to the other, valid when both sides converge)` |
| 62 | `ac6407f8` | `Rule` | `Hankel Transform of Radial Derivative Operator: H_nu{(1/r) d/dr (r df/dr) - (nu**2/r**2) f}(k) = -k**2*F_nu(k) provided r*f*J_nu'(k*r) - r*f'*J_nu(k*r)` | `0 at r = 0 and r = inf; iterated: H_nu{Delta_nu**m f} = (-k**2)**m*F_nu` |
| 63 | `f80f0ff6` | `Rule` | `Radial Laplacian in R**d` | `Delta_d f = f'' + ((d - 1)/r) f' has radial Fourier symbol -k**2; in Hankel form with nu = d/2 - 1 and g = r**(d/2 - 1)*f: H_nu{g'' + g'/r - nu**2*g/r**2} = -k**2*G_nu` |
| 64 | `ba9c6ddc` | `Rule` | `Fractional Laplacian by Hankel Multiplier` | `(-Delta)**s f has radial Hankel transform k**(2*s)*F_nu(k) (nu = d/2 - 1 after the r**(d/2-1) weighting); Riesz potentials I_alpha: k**(-alpha)` |
| 65 | `d6818559` | `Rule` | `Generalized Translation (Delsarte) Operator` | `(T_y f)(x) = (Gamma(nu + 1)/(sqrt(pi)*Gamma(nu + 1/2))) * int_0^pi f(sqrt(x**2 + y**2 - 2*x*y*cos(t))) * sin(t)**(2*nu) dt (ordinary J_nu-normalized kernel j_nu(k*x)*j_nu(k*y)-product formula)` |
| 66 | `0b9cdf38` | `Rule` | `Bessel Product Formula (Gegenbauer Addition)` | `j_nu(k*x)*j_nu(k*y) = (Gamma(nu + 1)/(sqrt(pi)*Gamma(nu + 1/2))) * int_0^pi j_nu(k*sqrt(x**2 + y**2 - 2*x*y*cos(t))) * sin(t)**(2*nu) dt with j_nu(z) = 2**nu*Gamma(nu + 1)*J_nu(z)/z**nu` |
| 67 | `59db49e2` | `Rule` | `Hankel Convolution (Hirschman, Cholewinski)` | `with the normalized transform F~(k) = int f(r)*j_nu(k*r)*r**(2*nu + 1) dr the Hankel convolution (f # g)(x) = int_0^inf (T_x f)(y) g(y) y**(2*nu + 1) dy satisfies (f # g)~ = F~ * G~ (product theorem)` |
| 68 | `ee18dbc6` | `Rule` | `Radial 2D Convolution Theorem` | `for radial f, g on R**2, (f ** g)(x) = int f(abs(x - y)) g(abs(y)) dy is radial and H_0{f ** g}(k) = 2*pi * F_0(k)*G_0(k)` |
| 69 | `79d84431` | `Rule` | `Radial 2D Product Theorem` | `H_0{f*g}(k) = (1/(2*pi)) * (F ** G)(k) (2D convolution of the radial transforms); example: H_0{(2*J_1(a*r)/(a*r))**2} = (1/(2*pi))*(2/a**2)**2 * (overlap area of two disks of radius a at center distance k)` |
| 70 | `7c872f73` | `Rule` | `Hankel Transform of Radial Delta at Origin` | `H_0{delta(r)/r}(k) = 1 (2D delta delta**2(x) = delta(r)/(2*pi*r)); H_nu{delta(r - a)/r}(k) = J_nu(a*k)` |
| 71 | `e969f0dc` | `Rule` | `Hankel Transform of Distributions (Zemanian)` | `H_nu extends to an isomorphism of the dual of the Zemanian test space H_nu (nu >= -1/2) by duality (H_nu f, phi) = (f, H_nu phi); tempered radial distributions in R**d correspond` |
| 72 | `01409c81` | `Rule` | `Closure and Orthogonality Relations` | `int_0^inf J_nu(k*r)*J_nu(k'*r)*r dr = delta(k - k')/k and int_0^inf J_nu(k*r)*J_nu(k*r')*k dk = delta(r - r')/r (nu > -1)` |
| 73 | `321e9f2f` | `Rule` | `Weber-Schafheitlin Discontinuous Integrals` | `int_0^inf J_(nu+1)(a*r)*J_nu(k*r) dr = k**nu/a**(nu+1) for k < a, 0 for k > a (nu > -1); int_0^inf J_(nu-1)(a*r)*J_nu(k*r) dr = a**(nu-1)/k**nu for k > a, 0 for k < a (nu > 0)` |
| 74 | `74fa04cf` | `Rule` | `Weber's Discontinuous Integral` | `int_0^inf J_0(k*r)*sin(k*a)/k dk = pi/2 for r < a and arcsin(a/r) for r > a; int_0^inf J_0(k*r)*J_1(k*a) dk = 1/a for r < a, 1/(2*a) at r = a, 0 for r > a` |
| 75 | `2e32210a` | `Rule` | `Lipschitz-Hankel Integrals` | `int_0^inf e**(-k*z)*J_0(k*r) dk = 1/sqrt(r**2 + z**2) and int_0^inf e**(-k*z)*J_0(k*r)*k dk = z/(r**2 + z**2)**(3/2) (z > 0)` |
| 76 | `00991ed8` | `Rule` | `Sonine Integrals` | `int_0^a x**(nu+1)*(a**2 - x**2)**mu*J_nu(b*x) dx = 2**mu*Gamma(mu + 1)*a**(nu+mu+1)*J_(nu+mu+1)(a*b)/b**(mu+1) (nu > -1, mu > -1); int_0^inf x**(nu+1)*J_nu(b*x)/(x**2 + a**2)**(mu+1) dx = a**(nu-mu)*b**mu*K_(nu-mu)(a*b)/(2**mu*Gamma(mu + 1)) (-1 < nu < 2*mu + 3/2)` |
| 77 | `0fa829c3` | `Rule` | `Weber's Second Exponential Integral` | `int_0^inf e**(-a*r**2)*J_nu(b*r)*J_nu(k*r)*r dr = (1/(2*a)) * e**(-(b**2 + k**2)/(4*a)) * I_nu(b*k/(2*a)) (a > 0, nu > -1)` |
| 78 | `c69cff4e` | `Rule` | `Bochner-Schoenberg Characterization` | `a radial function phi(abs(x)) is positive definite on R**d iff phi(r) = int_0^inf Omega_d(r*t) dmu(t) with a finite nonnegative measure mu, where Omega_d(z) = Gamma(d/2)*(2/z)**(d/2 - 1)*J_(d/2-1)(z); equivalently its Hankel (radial Fourier) transform is a nonnegative measure` |
| 79 | `09dcd713` | `Rule` | `Matern Covariance and its Hankel Transform` | `C(r) = (2**(1-nu)/Gamma(nu))*(sqrt(2*nu)*r/ell)**nu*K_nu(sqrt(2*nu)*r/ell) has d-dimensional spectral density proportional to (2*nu/ell**2 + k**2)**(-(nu + d/2)) (Hankel/Sonine pair)` |


#### P03.C02 Extended Hankel Transform Pairs Table  (leaves 80..144, 65 leaves)

| ord | key | kind | expression | Hankel transform / result (conditions) |
|---:|:---|:---|:---|:---|
| | | | **Order-nu Gaussian, exponential and Laguerre-Gauss pairs** | |
| 80 | `e756005b` | `Row` | `r**nu * e**(-a*r**2) (nu > -1, Re(a) > 0)` | `k**nu/(2*a)**(nu+1) * e**(-k**2/(4*a))` |
| 81 | `26dc3f16` | `Row` | `r**2 * e**(-a*r**2) (nu = 2)` | `k**2/(2*a)**3 * e**(-k**2/(4*a))` |
| 82 | `cb247f90` | `Row` | `e**(-a*r**2) (nu = 0)` | `(1/(2*a)) * e**(-k**2/(4*a))` |
| 83 | `b722217d` | `Row` | `e**(-a*r**2) (nu = 1)` | `(sqrt(pi)*k/(8*a**(3/2))) * e**(-k**2/(8*a)) * (I_0(k**2/(8*a)) - I_1(k**2/(8*a)))` |
| 84 | `339d4dc3` | `Row` | `r**nu * e**(-b*r**2) * L_n^(nu)(2*b*r**2) (Laguerre-Gauss, b > 0)` | `(-1)**n * k**nu * e**(-k**2/(4*b)) * L_n^(nu)(k**2/(2*b)) / (2*b)**(nu+1)` |
| 85 | `1f511565` | `Row` | `r**nu * e**(-r**2/2) * L_n^(nu)(r**2) (self-reciprocal eigenfunctions)` | `(-1)**n * k**nu * e**(-k**2/2) * L_n^(nu)(k**2) (eigenvalue (-1)**n of H_nu)` |
| 86 | `0c8e6c36` | `Row` | `e**(-a*r) (nu = 0)` | `a/(k**2 + a**2)**(3/2)` |
| 87 | `e88bf4f3` | `Row` | `e**(-a*r) (nu = 1)` | `k/(k**2 + a**2)**(3/2)` |
| 88 | `a713a0f3` | `Row` | `e**(-a*r) (order nu > -1)` | `k**(-nu)*(sqrt(k**2 + a**2) - a)**nu*(a + nu*sqrt(k**2 + a**2))/(k**2 + a**2)**(3/2)` |
| 89 | `25b82572` | `Row` | `e**(-a*r)/r (order nu > -1)` | `k**(-nu)*(sqrt(k**2 + a**2) - a)**nu/sqrt(k**2 + a**2) (nu = 0: Yukawa 1/sqrt(k**2 + a**2))` |
| 90 | `8d3ec061` | `Row` | `r**nu * e**(-a*r) (nu > -1/2)` | `2*a*(2*k)**nu*Gamma(nu + 3/2)/(sqrt(pi)*(k**2 + a**2)**(nu + 3/2))` |
| 91 | `db35df78` | `Row` | `e**(-a*r**2)*J_nu(b*r) (Bessel-Gauss, a > 0)` | `(1/(2*a)) * e**(-(k**2 + b**2)/(4*a)) * I_nu(b*k/(2*a)) (nu = 0 and general nu > -1)` |
| 92 | `0a85c126` | `Row` | `e**(-a*r**2)*J_1(b*r) (order nu = 1)` | `(1/(2*a)) * e**(-(k**2 + b**2)/(4*a)) * I_1(b*k/(2*a))` |
| | | | **Truncated powers, disks, rings and Sonine integrals** | |
| 93 | `cb3946ea` | `Row` | `H(a - r) (nu = 0, disk of radius a)` | `a*J_1(a*k)/k (Airy amplitude)` |
| 94 | `f3044f89` | `Row` | `r**nu * H(a - r)` | `a**(nu+1)*J_(nu+1)(a*k)/k` |
| 95 | `3d94a124` | `Row` | `(a**2 - r**2)**mu * H(a - r) (nu = 0, mu > -1)` | `2**mu*Gamma(mu + 1)*a**(mu+1)*J_(mu+1)(a*k)/k**(mu+1) (Sonine second integral)` |
| 96 | `fa32b51a` | `Row` | `(a**2 - r**2)**2 * H(a - r) (nu = 0)` | `8*a**3*J_3(a*k)/k**3` |
| 97 | `847e367f` | `Row` | `r**nu*(a**2 - r**2)**mu * H(a - r) (general Sonine)` | `2**mu*Gamma(mu + 1)*a**(nu+mu+1)*J_(nu+mu+1)(a*k)/k**(mu+1) (nu > -1, mu > -1)` |
| 98 | `40a356af` | `Row` | `H(b - r) - H(a - r) (annulus a < r < b, nu = 0)` | `(b*J_1(b*k) - a*J_1(a*k))/k` |
| 99 | `37021a18` | `Row` | `delta(r - a)/r (circular ring, a > 0)` | `J_nu(a*k) (all nu)` |
| 100 | `38a9f89e` | `Row` | `delta(r - a)/(2*pi*a) (unit-mass ring in the plane)` | `J_0(a*k)/(2*pi) (nu = 0, symmetric H_0)` |
| 101 | `278cff6d` | `Row` | `H(a - r)/sqrt(a**2 - r**2) (nu = 0)` | `sin(a*k)/k` |
| 102 | `9bfc5121` | `Row` | `r**nu * H(a - r)/sqrt(a**2 - r**2)` | `sqrt(pi*a/(2*k))*a**nu*J_(nu+1/2)(a*k) (Sonine, nu > -1)` |
| 103 | `13df775b` | `Row` | `(1 - r**2)**(nu...) Zernike radial pieces: r**nu*(1 - r**2)**n*H(1 - r)` | `2**n*n!*J_(nu+n+1)(k)/k**(n+1) (Sonine with a = 1, mu = n)` |
| | | | **Algebraic kernels, Matern and Yukawa families** | |
| 104 | `2f25738c` | `Row` | `r**nu*(r**2 + a**2)**(-mu-1) (Sonine first integral, -1 < nu < 2*mu + 3/2)` | `a**(nu-mu)*k**mu*K_(nu-mu)(a*k)/(2**mu*Gamma(mu + 1))` |
| 105 | `806b1e52` | `Row` | `(r**2 + a**2)**(-mu-1) (nu = 0, mu > -3/4)` | `(k/a)**mu*K_mu(a*k)/(2**mu*Gamma(mu + 1))` |
| 106 | `5bdc3049` | `Row` | `(r**2 + a**2)**(-3/2) (nu = 0)` | `e**(-a*k)/a` |
| 107 | `8603b82b` | `Row` | `(r**2 + a**2)**(-1/2) (nu = 0, conditionally convergent)` | `e**(-a*k)/k` |
| 108 | `67c2804d` | `Row` | `1/(r**2 + a**2) (nu = 0)` | `K_0(a*k)` |
| 109 | `cd5c55de` | `Row` | `r**mu * K_mu(a*r) (nu = 0, mu > -1)` | `2**mu*a**mu*Gamma(mu + 1)/(k**2 + a**2)**(mu+1) (Matern-Whittle pair)` |
| 110 | `723ecf1a` | `Row` | `K_0(a*r) (nu = 0)` | `1/(k**2 + a**2)` |
| 111 | `2c8f8359` | `Row` | `e**(-a*r)/r (nu = 0, Yukawa)` | `1/sqrt(k**2 + a**2)` |
| 112 | `504c4bc7` | `Row` | `r**mu * K_(nu-mu)(a*r) (order nu, nu > -1, mu > -1)` | `2**mu*Gamma(mu + 1)*a**(mu-nu)*k**nu/(k**2 + a**2)**(mu+1) (generalized Matern-Whittle pair; mu = nu gives r**nu*K_0(a*r))` |
| | | | **Bessel functions (Weber-Schafheitlin discontinuous integrals) and jinc** | |
| 113 | `1b46d6a7` | `Row` | `J_nu(a*r) (nu > -1)` | `delta(k - a)/k (orthogonality; closure: int J_nu(a*r) J_nu(k*r) r dr = delta(k - a)/k)` |
| 114 | `e082025d` | `Row` | `J_1(a*r)/r (jinc, nu = 0)` | `H(a - k)/a` |
| 115 | `c7aa05fd` | `Row` | `J_(nu+1)(a*r)/r (nu > -1)` | `k**nu*a**(-nu-1)*H(a - k)` |
| 116 | `d674170d` | `Row` | `J_(nu-1)(a*r)/r (nu > 0)` | `a**(nu-1)*k**(-nu)*H(k - a)` |
| 117 | `e6d7ef72` | `Row` | `J_nu(a*r)/r**2 (nu > 0)` | `(1/(2*nu))*(min(k, a)/max(k, a))**nu` |
| 118 | `b9a3775a` | `Row` | `(2*J_1(a*r)/(a*r))**2 (Airy intensity, nu = 0)` | `(4/(pi*a**2))*(arccos(k/(2*a)) - (k/(2*a))*sqrt(1 - (k/(2*a))**2)) for k < 2*a, 0 otherwise (diffraction-limited OTF up to normalization)` |
| 119 | `54f11889` | `Row` | `2*J_1(a*r)/(a*r) (jinc, nu = 0)` | `(2/a**2)*H(a - k)` |
| 120 | `96368a0c` | `Row` | `J_0(a*r)/(r**2 + b**2) (nu = 0)` | `I_0(b*min(a, k))*K_0(b*max(a, k)) (Hankel-Weber addition)` |
| | | | **Half-integer orders (sine and cosine reductions)** | |
| 121 | `48183246` | `Row` | `r**(-1/2)*e**(-a*r) (nu = 1/2)` | `sqrt(2*k/pi)/(k**2 + a**2)` |
| 122 | `ac6fbab3` | `Row` | `r**(-1/2)*e**(-a*r) (nu = -1/2)` | `sqrt(2/(pi*k))*a/(k**2 + a**2)` |
| 123 | `e7c71472` | `Row` | `H_(1/2){f}(k) in terms of the sine transform` | `sqrt(2/(pi*k)) * int_0^inf sqrt(r)*f(r)*sin(k*r) dr` |
| 124 | `82b8a491` | `Row` | `H_(-1/2){f}(k) in terms of the cosine transform` | `sqrt(2/(pi*k)) * int_0^inf sqrt(r)*f(r)*cos(k*r) dr` |
| 125 | `ca165a3f` | `Row` | `H_(3/2){f}(k)` | `sqrt(2/(pi*k)) * int_0^inf sqrt(r)*f(r)*(sin(k*r)/(k*r) - cos(k*r)) dr` |
| 126 | `abe60f46` | `Row` | `r**(-1/2) (nu = 1/2)` | `sqrt(2/pi)*k**(-3/2) (conditionally convergent, Abel sense)` |
| 127 | `67d02c9b` | `Row` | `r**(1/2)*e**(-a*r**2) (nu = 1/2)` | `k**(1/2)/(2*a)**(3/2) * e**(-k**2/(4*a))` |
| 128 | `583d42a2` | `Row` | `r**(3/2)*H(a - r) (nu = 3/2)` | `a**(5/2)*J_(5/2)(a*k)/k` |
| | | | **Radial Fourier transforms in R**2 and R**3 (F_2 = 2*pi*H_0, F_3 = (2*pi)**(3/2)*k**(-1/2)*H_(1/2){r**(1/2)*f})** | |
| 129 | `08caecf1` | `Row` | `2D: e**(-a*r**2)` | `(pi/a)*e**(-k**2/(4*a))` |
| 130 | `ee4cf773` | `Row` | `2D: e**(-a*r)` | `2*pi*a/(k**2 + a**2)**(3/2)` |
| 131 | `d42b0452` | `Row` | `2D: e**(-a*r)/r` | `2*pi/sqrt(k**2 + a**2)` |
| 132 | `3bb28640` | `Row` | `2D: H(a - r)` | `2*pi*a*J_1(a*k)/k` |
| 133 | `87587d4e` | `Row` | `2D: 1/r**alpha (0 < alpha < 2)` | `2*pi*2**(1-alpha)*Gamma(1 - alpha/2)/(Gamma(alpha/2)*k**(2-alpha)); alpha = 1: 2*pi/k` |
| 134 | `9ae86a56` | `Row` | `3D: e**(-a*r**2)` | `(pi/a)**(3/2)*e**(-k**2/(4*a))` |
| 135 | `e6fd76ee` | `Row` | `3D: e**(-a*r)/r (Yukawa)` | `4*pi/(k**2 + a**2)` |
| 136 | `453bf16c` | `Row` | `3D: 1/r (Coulomb)` | `4*pi/k**2` |
| 137 | `417f1a54` | `Row` | `3D: 1/r**2` | `2*pi**2/k` |
| 138 | `c0ddc096` | `Row` | `3D: e**(-a*r)` | `8*pi*a/(k**2 + a**2)**2` |
| 139 | `b101a6e3` | `Row` | `3D: H(a - r) (ball)` | `4*pi*(sin(a*k) - a*k*cos(a*k))/k**3` |
| 140 | `1286833d` | `Row` | `3D: 1/(r**2 + a**2)**2` | `pi**2*e**(-a*k)/a` |
| 141 | `63a46339` | `Row` | `3D: sin(a*r)/r` | `2*pi**2*delta(k - a)/k**2 (shell)` |
| 142 | `367d55d6` | `Row` | `nD: 1/r**alpha (0 < alpha < n)` | `pi**(n/2)*2**(n-alpha)*Gamma((n - alpha)/2)/(Gamma(alpha/2)*k**(n-alpha)) (Riesz kernel)` |
| 143 | `8ee0a365` | `Row` | `nD: e**(-a*r**2)` | `(pi/a)**(n/2)*e**(-k**2/(4*a))` |
| 144 | `23bd665d` | `Row` | `nD: H(a - r) (ball in R**n)` | `(2*pi*a/k)**(n/2)*J_(n/2)(a*k)` |


#### P03.C03 Exponential and Algebraic Family Pairs and Bessel Integral Constants Table  (leaves 145..167, 23 leaves)

| ord | key | kind | expression | Hankel transform / result (conditions) |
|---:|:---|:---|:---|:---|
| | | | **Additional order-0 and order-1 pairs (exponential and algebraic families)** | |
| 145 | `9456f02e` | `Row` | `r*e**(-a*r) (nu = 0)` | `(2*a**2 - k**2)/(k**2 + a**2)**(5/2)` |
| 146 | `29b3d8ae` | `Row` | `r**2*e**(-a*r) (nu = 0)` | `3*a*(2*a**2 - 3*k**2)/(k**2 + a**2)**(7/2)` |
| 147 | `77d6fc8f` | `Row` | `(r**2 + a**2)**(-5/2) (nu = 0)` | `(1 + a*k)*e**(-a*k)/(3*a**3)` |
| 148 | `d7c55f3a` | `Row` | `r*(r**2 + a**2)**(-5/2) (nu = 1)` | `k*e**(-a*k)/(3*a)` |
| 149 | `f31583e5` | `Row` | `r*e**(-a*r**2) (nu = 1)` | `k/(4*a**2) * e**(-k**2/(4*a))` |
| 150 | `81be1079` | `Row` | `r**(mu-2)*e**(-a*r**2) (order nu), via 1F1` | `k**nu*Gamma((nu + mu)/2)/(2**(nu+1)*a**((nu+mu)/2)*Gamma(nu + 1)) * 1F1((nu + mu)/2; nu + 1; -k**2/(4*a)) (Re(nu + mu) > 0)` |
| 151 | `a8622790` | `Row` | `r**mu*e**(-a*r) (order nu), via 2F1` | `(k/2)**nu*Gamma(nu + mu + 2)/(a**(nu+mu+2)*Gamma(nu + 1)) * 2F1((nu + mu + 2)/2, (nu + mu + 3)/2; nu + 1; -k**2/a**2) (Re(nu + mu) > -2)` |
| | | | **Integral constants and Laplace-type Bessel integrals (kernel evaluations)** | |
| 152 | `485002ec` | `Row` | `int_0^inf J_0(x) dx` | `1` |
| 153 | `9c7a7b81` | `Row` | `int_0^inf J_nu(x) dx (nu > -1)` | `1` |
| 154 | `8c9f95b4` | `Row` | `int_0^inf J_nu(x)/x dx (nu > 0)` | `1/nu` |
| 155 | `0f6dcf4c` | `Row` | `int_0^inf J_nu(x)**2 dx/x (nu > 0)` | `1/(2*nu)` |
| 156 | `5ed47c0b` | `Row` | `int_0^inf J_mu(x)*J_nu(x) dx/x (mu + nu > 0)` | `(2/pi)*sin((mu - nu)*pi/2)/(mu**2 - nu**2) (limit 1/(2*nu) for mu = nu)` |
| 157 | `f398b9e2` | `Row` | `int_0^inf x**mu*J_nu(x) dx (-nu - 1 < mu < 1/2)` | `2**mu*Gamma((1 + nu + mu)/2)/Gamma((1 + nu - mu)/2) (Mellin transform of J_nu, Abel sense)` |
| 158 | `8d1776f6` | `Row` | `int_0^inf e**(-a*x)*J_0(x) dx (a > 0)` | `1/sqrt(a**2 + 1)` |
| 159 | `08069a94` | `Row` | `int_0^inf e**(-a*x)*J_nu(x) dx (a > 0, nu > -1)` | `(sqrt(a**2 + 1) - a)**nu/sqrt(a**2 + 1)` |
| 160 | `797a3e9c` | `Row` | `int_0^inf e**(-a**2*x**2)*J_0(b*x)*x dx (a > 0)` | `e**(-b**2/(4*a**2))/(2*a**2)` |
| 161 | `b1e97a94` | `Row` | `int_0^inf J_0(x)*cos(b*x) dx` | `1/sqrt(1 - b**2) for 0 <= b < 1, 0 for b > 1` |
| 162 | `54825a37` | `Row` | `int_0^inf J_0(x)*sin(b*x) dx` | `0 for 0 <= b < 1, 1/sqrt(b**2 - 1) for b > 1` |
| 163 | `d6361bc4` | `Row` | `int_0^inf J_nu(a*x)*e**(-p*x)*x**(nu+1) dx (p > 0)` | `2*p*(2*a)**nu*Gamma(nu + 3/2)/(sqrt(pi)*(p**2 + a**2)**(nu+3/2))` |
| 164 | `861df5e2` | `Row` | `int_0^inf J_0(a*x)*J_1(b*x) dx` | `1/b for a < b, 0 for a > b, 1/(2*b) for a = b (Weber-Schafheitlin)` |
| 165 | `69a43bf8` | `Row` | `int_0^inf J_1(a*x)*J_0(b*x) dx` | `1/a for b < a, 0 for b > a, 1/(2*a) for a = b` |
| 166 | `34650a91` | `Row` | `int_0^inf J_0(a*x)*J_0(b*x)*x dx` | `delta(a - b)/a (closure)` |
| 167 | `3113ecf8` | `Row` | `int_0^inf J_0(a*x)*J_0(b*x)*e**(-p*x) dx (elliptic-integral type)` | `(2/(pi*sqrt((a+b)**2 + p**2)))*K(m) with m = 4*a*b/((a + b)**2 + p**2) (complete elliptic integral of the first kind, parameter m)` |


#### P03.C04 Kernel, Order and Worked Identity Table  (leaves 168..199, 32 leaves)

| ord | key | kind | expression | Hankel transform / result (conditions) |
|---:|:---|:---|:---|:---|
| | | | **Bessel kernels for the common orders** | |
| 168 | `aaf452c1` | `Row` | `J_0(x)` | `sum_(k>=0) (-1)**k*(x/2)**(2*k)/(k!)**2 = (1/pi) int_0^pi cos(x*sin(t)) dt; J_0' = -J_1` |
| 169 | `4997cdec` | `Row` | `J_1(x)` | `sum_(k>=0) (-1)**k*(x/2)**(2*k+1)/(k!*(k+1)!) = (1/pi) int_0^pi cos(t - x*sin(t)) dt; (x*J_1)' = x*J_0` |
| 170 | `a1acd3f6` | `Row` | `J_(1/2)(x)` | `sqrt(2/(pi*x))*sin(x)` |
| 171 | `85af4ba3` | `Row` | `J_(-1/2)(x)` | `sqrt(2/(pi*x))*cos(x)` |
| 172 | `4c0ecdb8` | `Row` | `J_(3/2)(x)` | `sqrt(2/(pi*x))*(sin(x)/x - cos(x))` |
| 173 | `02b5978a` | `Row` | `J_(5/2)(x)` | `sqrt(2/(pi*x))*((3/x**2 - 1)*sin(x) - 3*cos(x)/x)` |
| 174 | `eb930b83` | `Row` | `J_(n+1/2)(x)` | `sqrt(2*x/pi)*j_n(x) with spherical Bessel function j_n; elementary (sine and cosine times polynomials in 1/x)` |
| | | | **Order-specific Hankel transform identities** | |
| 175 | `5bb87e90` | `Row` | `H_0{f}(k)` | `(1/(2*pi))*F_2{f}(k) (2D radial Fourier transform) and F_1{A f}(k)/(2*pi) (Abel-Fourier route)` |
| 176 | `b297570e` | `Row` | `H_1{f'}(k)` | `-k*H_0{f}(k) (boundary term r*f*J_1(k*r) -> 0)` |
| 177 | `9781f667` | `Row` | `H_0{f' + f/r}(k)` | `k*H_1{f}(k) (radial divergence of f(r)*r_hat equals f' + f/r)` |
| 178 | `f0687b8a` | `Row` | `H_1{f'}(k) for f = e**(-a*r**2)` | `-(k/(2*a))*e**(-k**2/(4*a))` |
| 179 | `3f7a4e49` | `Row` | `H_(1/2){f}(k)` | `sqrt(2/(pi*k))*int_0^inf sqrt(r)*f(r)*sin(k*r) dr (Fourier sine transform of sqrt(r)*f)` |
| 180 | `fd6f1d36` | `Row` | `H_(-1/2){f}(k)` | `sqrt(2/(pi*k))*int_0^inf sqrt(r)*f(r)*cos(k*r) dr (Fourier cosine transform of sqrt(r)*f)` |
| 181 | `ca165a3f` | `Row` | `H_(3/2){f}(k)` | `sqrt(2/(pi*k))*int_0^inf sqrt(r)*f(r)*(sin(k*r)/(k*r) - cos(k*r)) dr` |
| 182 | `c6c8a99a` | `Row` | `H_(n+1/2){f}(k)` | `sqrt(2*k/pi)*int_0^inf r**(3/2)*f(r)*j_n(k*r) dr (spherical Bessel transform of order n)` |
| 183 | `09d0ca3f` | `Row` | `F_3{f}(k) (radial f in R**3)` | `(4*pi/k)*int_0^inf r*f(r)*sin(k*r) dr = (2*pi)**(3/2)*k**(-1/2)*H_(1/2){r**(1/2)*f}(k)` |
| 184 | `48c02fe7` | `Row` | `F_1{f}(k) (even f on R)` | `2*int_0^inf f(r)*cos(k*r) dr = (2*pi)**(1/2)*k**(1/2)*H_(-1/2){r**(-1/2)*f}(k)` |
| | | | **Worked identity checks (Gaussian and disk test functions)** | |
| 185 | `a25e4533` | `Row` | `Parseval with f = e**(-a*r**2) (nu = 0)` | `int_0^inf e**(-2*a*r**2)*r dr = 1/(4*a) = int_0^inf (e**(-k**2/(4*a))/(2*a))**2*k dk (both sides 1/(4*a))` |
| 186 | `87baf1ea` | `Row` | `Parseval with f = H(a - r) (nu = 0)` | `int_0^a r dr = a**2/2 = int_0^inf (a*J_1(a*k)/k)**2*k dk = a**2*int_0^inf J_1(x)**2/x dx (since int_0^inf J_1(x)**2/x dx = 1/2)` |
| 187 | `e13a4009` | `Row` | `Zeroth moment F_0(0) = int f*r dr for f = e**(-a*r)` | `1/a**2 (equals a/(0 + a**2)**(3/2))` |
| 188 | `374ce598` | `Row` | `Zeroth moment for f = H(a - r)` | `a**2/2 (limit of a*J_1(a*k)/k as k -> 0)` |
| 189 | `36d40ed5` | `Row` | `Small-k expansion of H_0{e**(-a*r**2)}` | `(1/(2*a))*(1 - k**2/(4*a) + k**4/(32*a**2) - ...) with second moment int e**(-a*r**2) r**3 dr = 1/(2*a**2)` |
| 190 | `1e64e5fb` | `Row` | `Order raising H_1{r*f} = -d/dk F_0 for f = e**(-a*r**2)` | `k/(4*a**2)*e**(-k**2/(4*a))` |
| 191 | `67a6557b` | `Row` | `Order lowering H_0{r*f}(k) = (1/k) d/dk (k*F_1(k)) with f = r*e**(-a*r**2)` | `(1/(2*a**2) - k**2/(8*a**3))*e**(-k**2/(4*a)) (equals H_0{r**2*e**(-a*r**2)})` |
| 192 | `86256fbe` | `Row` | `Bessel operator on f = e**(-a*r**2) (nu = 0)` | `f'' + f'/r = (4*a**2*r**2 - 4*a)*e**(-a*r**2) has H_0 transform -(k**2/(2*a))*e**(-k**2/(4*a)) = -k**2*F_0(k)` |
| 193 | `5dde4aba` | `Row` | `H_0{r**2*e**(-a*r**2)}` | `(1/(2*a**2) - k**2/(8*a**3))*e**(-k**2/(4*a))` |
| 194 | `09408652` | `Row` | `Scaling example: H_0{e**(-a*(b*r)**2)}` | `(1/b**2)*(1/(2*a))*e**(-k**2/(4*a*b**2))` |
| 195 | `b6036688` | `Row` | `Self-reciprocity of the Gaussian: f = e**(-r**2/2) (nu = 0, a = 1/2)` | `F_0 = e**(-k**2/2) = f(k) (eigenvalue +1, Laguerre index n = 0)` |
| 196 | `f66332ea` | `Row` | `Self-reciprocity of 1/r` | `H_nu{1/r} = 1/k for every nu > -1 (the power r**(-1) is the Hankel analogue of a fixed point)` |
| 197 | `b054f5c3` | `Row` | `Self-reciprocity pair: disk and jinc` | `H_0{H(a - r)} = a*J_1(a*k)/k and H_0{a*J_1(a*r)/r} = H(a - k) (the two statements are equivalent through H_0**2 = I)` |
| 198 | `fe0951e0` | `Row` | `Asymptotics at large k for f = e**(-a*r)` | `a/k**3 + O(k**(-5)) (from c_1 = -a in the small-r expansion)` |
| 199 | `f7aed6cc` | `Row` | `Asymptotics at large k for f = (1 - r**2)*H(1 - r)` | `H_0 transform 2*J_2(k)/k**2 = O(k**(-5/2)) (oscillatory decay produced by the edge at r = 1)` |


### Part P04 — DISCRETE AND FAST ALGORITHMS, FOURIER-BESSEL AND DINI SERIES, RELATED INDEX TRANSFORMS  (leaves 200..244)


#### P04.C01 Core Rules  (leaves 200..237, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 200 | `2a698ece` | `Rule` | `Fourier-Bessel Series (Dirichlet)` | `f(r) = sum_(m>=1) c_m*J_nu(j_(nu,m)*r/R) on (0, R), c_m = (2/(R**2*J_(nu+1)(j_(nu,m))**2)) * int_0^R f(r)*J_nu(j_(nu,m)*r/R)*r dr, nu > -1, j_(nu,m) = m-th positive zero of J_nu` |
| 201 | `b58608f0` | `Rule` | `Orthogonality on a Finite Interval` | `int_0^R J_nu(j_(nu,m)*r/R)*J_nu(j_(nu,n)*r/R)*r dr = (R**2/2)*J_(nu+1)(j_(nu,m))**2*delta_(mn)` |
| 202 | `602e86b4` | `Rule` | `Dini Series (Robin Boundary Condition)` | `eigenvalues kappa_m of kappa*J_nu'(kappa*R) + h*J_nu(kappa*R) = 0 (h + nu >= 0); norm int_0^R J_nu(kappa*r)**2*r dr = (R**2/2)*[J_nu'(kappa*R)**2 + (1 - nu**2/(kappa*R)**2)*J_nu(kappa*R)**2]` |
| 203 | `bb9e4cb3` | `Rule` | `Dini Series (Neumann Case)` | `J_nu'(kappa*R) = 0: norm (R**2/2)*(1 - nu**2/(kappa*R)**2)*J_nu(kappa*R)**2; for nu = 0 the root kappa = 0 must be added with norm R**2/2 and coefficient (2/R**2) int f r dr` |
| 204 | `b2cee27d` | `Rule` | `Fourier-Bessel Convergence` | `for f piecewise smooth on [0, R] with int abs(f)*sqrt(r) dr < inf the series converges to (f(r+) + f(r-))/2 on (0, R) (Hankel's expansion theorem, nu >= -1/2); behavior at r = R depends on f(R)` |
| 205 | `8a7a7d6d` | `Rule` | `Finite Hankel Transform` | `H_(nu,fin){f}(m) = F_m = int_0^R f(r)*J_nu(j_(nu,m)*r/R)*r dr, inverse f(r) = (2/R**2)*sum_m F_m*J_nu(j_(nu,m)*r/R)/J_(nu+1)(j_(nu,m))**2` |
| 206 | `9de738de` | `Rule` | `Finite Hankel Transform of Bessel Operator` | `H_(nu,fin){f'' + f'/r - nu**2*f/r**2}(m) = -(j_(nu,m)/R)**2*F_m + j_(nu,m)*J_(nu+1)(j_(nu,m))*f(R) (the boundary term carries the Dirichlet data f(R); the transform of the Neumann data enters with J_nu'(j) = -J_(nu+1)(j) at a zero)` |
| 207 | `b289b729` | `Rule` | `Quasi-Discrete Hankel Transform (QDHT, Guizar-Sicairos and Gutierrez-Vega 2004)` | `S = j_(nu,N+1); r_m = j_(nu,m)*R/S, k_m = j_(nu,m)/R; implemented by the symmetric matrix T_(mn) = 2*J_nu(j_(nu,m)*j_(nu,n)/S)/(S*abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,n)))), approximately orthogonal and involutory (T**2 ~ I)` |
| 208 | `eb176161` | `Rule` | `QDHT Properties` | `spatial grid r_m = j_(nu,m)*R/S and spectral grid k_m = j_(nu,m)/R are nonuniform (zeros of J_nu), with spectral bandlimit V = S/(2*pi*R); accuracy requires f negligible at r = R and F negligible at k = V` |
| 209 | `064c723f` | `Rule` | `Direct Quadrature Hankel Transform` | `F_nu(k_j) ~ sum_i w_i f(r_i) J_nu(k_j*r_i)*r_i with composite Gauss-Legendre weights; cost O(N**2), accurate for compactly supported smooth f, requires dense sampling for large k*R` |
| 210 | `8b076213` | `Rule` | `Siegman Quasi-Fast Hankel Transform (1977)` | `substitute r = r_0*e**(alpha*x), k = k_0*e**(alpha*y) so that F(k)*k = int g(x) J_nu(r_0*k_0*e**(alpha*(x+y))) e**(alpha*(x+y)) dx is a correlation integral evaluated by FFT (O(N log N)) on logarithmic grids` |
| 211 | `7ce51e9d` | `Rule` | `Talman's Logarithmic Variables Method (1978)` | `same log-grid idea with the exact Mellin-space kernel M[J_nu](s) = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) evaluated on the Fourier-conjugate imaginary line` |
| 212 | `88d8f0de` | `Rule` | `FFTLog (Hamilton 2000)` | `Hankel transform of the biased function a(r)*r**q via FFT on a log grid with the kernel u(t) = 2**(q + i*t)*Gamma((nu + 1 + q + i*t)/2)/Gamma((nu + 1 - q - i*t)/2); low-ringing condition chooses the offset k_0*r_0 to suppress aliasing; exact for power laws` |
| 213 | `17d933cb` | `Rule` | `FFTLog Bias and Ringing` | `the bias q must satisfy -nu - 1 < q < 1/2 (convergence of the Mellin kernel); the periodic wraparound of the log-grid requires f to decay at both ends of the grid (or zero padding)` |
| 214 | `f9e5e548` | `Rule` | `Ogata's Quadrature for Hankel Integrals (2005)` | `int_0^inf g(x)*J_nu(x) dx ~ pi * sum_(k=1..N) w_k*g(pi*psi(h*xi_k)/h)*J_nu(pi*psi(h*xi_k)/h)*psi'(h*xi_k) with psi(t) = t*tanh((pi/2)*sinh(t)), xi_k = j_(nu,k)/pi, w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k); double-exponential convergence in N` |
| 215 | `b2baad2e` | `Rule` | `Longman's Method` | `split int_0^inf f(r)*J_nu(k*r)*r dr at consecutive zeros of J_nu(k*r) into an alternating series of integrals and accelerate with Euler's transform (or Shanks, epsilon-algorithm); for slowly decaying kernels` |
| 216 | `b0321791` | `Rule` | `Levin and Filon-Type Quadrature for Bessel Oscillators` | `integrate f(r)*J_nu(k*r) by Levin's collocation or Filon rules using the asymptotic forms of J_nu (Hankel's expansion); error independent of the frequency k` |
| 217 | `a04eceec` | `Rule` | `Contour Rotation for Hankel Integrals` | `write J_nu = (H_nu^(1) + H_nu^(2))/2 and rotate the two parts to the positive and negative imaginary axes (e**(i*k*r) decays upward), producing K_nu-type integrals that are non-oscillatory (Sommerfeld-type paths)` |
| 218 | `7b697414` | `Rule` | `Baddour-Chouinard Discrete Hankel Transform` | `matrix form with Y_(mn) = (2/(j_(nu,N)))*J_nu(j_(nu,m)*j_(nu,n)/j_(nu,N))/J_(nu+1)(j_(nu,n))**2 (discrete orthogonality of Bessel functions on the zero grid); inverse is the transpose with weights` |
| 219 | `ec127ab5` | `Rule` | `Johnson's Hankel via FFT (1987) and Sidi` | `reduce the Hankel transform to Fourier-type integrals via asymptotic expansion of J_nu and exponential substitution; modern variants (Cree-Bones) compare accuracy` |
| 220 | `c372f94f` | `Rule` | `Fast Hankel Transform via Chebyshev and Fast Multipole` | `nonuniform FFT and fast multipole algorithms (Hale-Townsend, Slevinsky FastTransforms) give O(N log N) Hankel and Fourier-Bessel series transforms` |
| 221 | `288def4e` | `Rule` | `Hankel-Clifford Transform` | `F(y) = int_0^inf f(x)*(x*y)**(-nu/2)*J_nu(2*sqrt(x*y)) dx (nu > -1); with x = s**2, y = k**2/4 it equals 2**(nu+1)*k**(-nu)*H_nu{s**(-nu)*f(s**2)}(k); self-reciprocal with respect to the measure x**nu dx` |
| 222 | `0e7802b6` | `Rule` | `Hankel-Clifford Pair` | `f(x) = x**nu*e**(-x) gives F(y) = e**(-y) (nu > -1)` |
| 223 | `817954a5` | `Rule` | `Kontorovich-Lebedev Transform` | `g(tau) = int_0^inf f(x)*K_(i*tau)(x) dx, inverse f(x) = (2/(pi**2*x)) * int_0^inf tau*sinh(pi*tau)*K_(i*tau)(x)*g(tau) dtau; Parseval relation int_0^inf x*abs(f(x))**2 dx = (2/pi**2) * int_0^inf tau*sinh(pi*tau)*abs(g(tau))**2 dtau (check with f = e**(-x): both sides equal 1/4)` |
| 224 | `2cc9f9d3` | `Rule` | `Kontorovich-Lebedev Pair` | `f(x) = e**(-x) gives g(tau) = pi*tau/sinh(pi*tau) (from int_0^inf e**(-x)*K_nu(x) dx = pi*nu/sin(pi*nu) at nu = i*tau)` |
| 225 | `4fee364c` | `Rule` | `Kontorovich-Lebedev and Wedge Problems` | `separation in cylindrical wedge coordinates with the Macdonald function K_(i*tau)(k*r) in the radial variable (Laplace/Helmholtz in an infinite wedge, Sommerfeld half-plane problem)` |
| 226 | `0150a492` | `Rule` | `Mehler-Fock Transform` | `F(tau) = int_1^inf f(x)*P_(-1/2 + i*tau)(x) dx, f(x) = int_0^inf tau*tanh(pi*tau)*P_(-1/2 + i*tau)(x)*F(tau) dtau (conical Legendre functions; problems in toroidal or conical coordinates)` |
| 227 | `ddc979e6` | `Rule` | `Weber Transform (Annular Domain)` | `F(k) = int_a^inf f(r)*[J_nu(k*r)*Y_nu(k*a) - Y_nu(k*r)*J_nu(k*a)] r dr, f(r) = int_0^inf F(k)*[J_nu(k*r)*Y_nu(k*a) - Y_nu(k*r)*J_nu(k*a)]*k dk/(J_nu(k*a)**2 + Y_nu(k*a)**2) (exterior of a cylinder of radius a, Dirichlet condition)` |
| 228 | `39e6aed9` | `Rule` | `Meijer Transform` | `F(s) = int_0^inf sqrt(s*x)*K_nu(s*x)*f(x) dx, a Laplace-type transform with Bessel-K kernel (inversion by Meijer's formula)` |
| 229 | `09b57603` | `Rule` | `Bessel-Type Transform Family Relations` | `Hankel, Kontorovich-Lebedev, Mehler-Fock, Weber and Meijer transforms are the spectral transforms of the Bessel operator on different domains and boundary conditions (singular Sturm-Liouville theory, Weyl-Titchmarsh-Kodaira)` |
| 230 | `0e8b536f` | `Rule` | `Hankel-Type Generalization (Meijer G and Fox H Kernels)` | `kernels G_(p,q)^(m,n)(x) or H_(p,q)^(m,n)(x) in place of J_nu(x) give Mellin-multiplier transforms (Bessel is a special Meijer G), including the Struve, Lommel and Whittaker transforms` |
| 231 | `0efd441c` | `Rule` | `Modified Hankel Transform (Index Transform in the Kernel I_nu or K_nu)` | `int_0^inf f(r)*I_nu(k*r)*r dr, int_0^inf f(r)*K_nu(k*r)*r dr arise for exponentially growing or decaying kernels (Laplace-type, imaginary k)` |
| 232 | `806acb75` | `Rule` | `Hankel Transform of Power times Exponential (2F1 Form)` | `Hankel transform of r**mu*e**(-a*r) with general mu gives Legendre functions; int_0^inf e**(-a*r)*r**mu*J_nu(k*r) dr = (k/2)**nu*Gamma(nu + mu + 1)/(a**(nu+mu+1)*Gamma(nu + 1)) * 2F1((nu + mu + 1)/2, (nu + mu + 2)/2; nu + 1; -k**2/a**2) (Re(mu + nu) > -1)` |
| 233 | `cf45a37a` | `Rule` | `Hankel Transform of Power times Gaussian (1F1 Form)` | `int_0^inf r**(mu-1)*e**(-a*r**2)*J_nu(k*r) dr = (k**nu*Gamma((nu + mu)/2)/(2**(nu+1)*a**((nu+mu)/2)*Gamma(nu + 1))) * 1F1((nu + mu)/2; nu + 1; -k**2/(4*a)) (Re(nu + mu) > 0)` |
| 234 | `0595ad5d` | `Rule` | `Laguerre-Gauss Expansion` | `any radial f in L**2(r dr) expands as sum_n a_n*r**nu*e**(-r**2/2)*L_n^(nu)(r**2) with Hankel transform sum_n (-1)**n*a_n*k**nu*e**(-k**2/2)*L_n^(nu)(k**2) (exact for the Gauss-Laguerre basis)` |
| 235 | `e06e128c` | `Rule` | `Zernike Radial Polynomial Hankel Pairs` | `R_n^m(r)*H(1 - r) has H_m-transform (-1)**((n-m)/2)*J_(n+1)(k)/k (n - m even, nonnegative), basis for wavefront aberration analysis` |
| 236 | `8a6ddfff` | `Rule` | `Fourier-Bessel Basis in Neural Operators and Signal Processing` | `expansions in J_nu(j_(nu,m)*r/R) give rotation-equivariant radial bases on disks (steerable filters), Fourier-Bessel coefficients as features, DHT-based spectral layers in axisymmetric neural operators` |
| 237 | `cc5cc07a` | `Rule` | `Spectral Convergence` | `Fourier-Bessel coefficients of a function smooth on [0, R] with f(R) = 0 decay like m**(-5/2) (and faster with higher boundary compatibility), compared with the algebraic rate m**(-1/2) when f(R) != 0` |


#### P04.C02 Fourier-Bessel and Hankel Series Table  (leaves 238..244, 7 leaves)

| ord | key | kind | expression | series / transform / identity |
|---:|:---|:---|:---|:---|
| | | | **Fourier-Bessel expansions (R = 1, Dirichlet, nu = 0)** | |
| 238 | `6f6119d3` | `Row` | `1 - r**2` | `sum_(m>=1) 8*J_0(j_(0,m)*r)/(j_(0,m)**3*J_1(j_(0,m)))` |
| 239 | `fcaf61e4` | `Row` | `1 (0 < r < 1)` | `sum_(m>=1) 2*J_0(j_(0,m)*r)/(j_(0,m)*J_1(j_(0,m))) (converges slowly, conditionally)` |
| 240 | `d0f23cd1` | `Row` | `r**nu (0 < r < 1, nu > -1)` | `sum_(m>=1) 2*J_nu(j_(nu,m)*r)/(j_(nu,m)*J_(nu+1)(j_(nu,m)))` |
| 241 | `8c744b28` | `Row` | `r**nu*(1 - r**2) (0 < r < 1, nu > -1)` | `sum_(m>=1) 8*(nu + 1)*J_nu(j_(nu,m)*r)/(j_(nu,m)**3*J_(nu+1)(j_(nu,m)))` |
| | | | **Hankel inversion and norms** | |
| 242 | `f1fa1605` | `Row` | `int_0^1 r*J_nu(j_(nu,m)*r)**2 dr` | `J_(nu+1)(j_(nu,m))**2/2` |
| 243 | `a2432ff1` | `Row` | `int_0^1 r**(nu+1)*J_nu(j_(nu,m)*r) dr` | `J_(nu+1)(j_(nu,m))/j_(nu,m)` |
| 244 | `6e54e39f` | `Row` | `int_0^1 r**(nu+3)*J_nu(j_(nu,m)*r) dr` | `(J_(nu+1)(j_(nu,m))/j_(nu,m))*(1 - 4*(nu + 1)/j_(nu,m)**2)` |


### Part P05 — PDES, OPTICS, ACOUSTICS, SEISMOLOGY, ELECTROSTATICS AND MACHINE LEARNING APPLICATIONS  (leaves 245..302)


#### P05.C01 Core Rules  (leaves 245..291, 47 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 245 | `969207ab` | `Rule` | `Axisymmetric Laplace Equation (Half-Space)` | `u_rr + u_r/r + u_zz = 0 for z > 0, u(r, 0) = g(r), bounded: U_0(k, z) = G_0(k)*e**(-k*z), u(r, z) = int_0^inf G_0(k)*e**(-k*z)*J_0(k*r)*k dk` |
| 246 | `4a30612f` | `Rule` | `Axisymmetric Laplace in a Layer` | `0 < z < h with u(r, 0) = g(r), u(r, h) = 0: U(k, z) = G_0(k)*sinh(k*(h - z))/sinh(k*h)` |
| 247 | `3b6871f3` | `Rule` | `Poisson Kernel for the Half-Space (3D)` | `u(r, z) = int_0^inf e**(-k*z)*J_0(k*r)*k dk = z/(r**2 + z**2)**(3/2) for unit Hankel data G_0 = 1 (point source on the boundary: u = z/(2*pi*(r**2 + z**2)**(3/2)) for unit total flux)` |
| 248 | `c3889773` | `Rule` | `Axisymmetric Poisson Equation` | `Delta u = -rho(r, z): U_zz - k**2*U = -R(k, z), solved by U(k, z) = (1/(2*k)) int e**(-k*abs(z - z'))*R(k, z') dz' (Green's function in Hankel space)` |
| 249 | `edd2322d` | `Rule` | `Axisymmetric Helmholtz Equation` | `Delta u + kappa**2*u = 0: U_zz + (kappa**2 - k**2)*U = 0 with solutions e**(+-i*sqrt(kappa**2 - k**2)*z); radiation condition selects e**(i*sqrt(kappa**2 - k**2)*z) with Im >= 0 (propagating for k < kappa, evanescent for k > kappa)` |
| 250 | `29270677` | `Rule` | `Axisymmetric Heat Equation (Infinite Plane)` | `u_t = alpha*(u_rr + u_r/r): U(k, t) = F_0(k)*e**(-alpha*k**2*t), u(r, t) = (1/(4*alpha*t)) int_0^inf f(s)*e**(-(r**2 + s**2)/(4*alpha*t))*I_0(r*s/(2*alpha*t))*s ds` |
| 251 | `8e0ecbae` | `Rule` | `Heat Kernel of a Gaussian Initial Datum` | `f(r) = e**(-a*r**2) => u(r, t) = e**(-a*r**2/(1 + 4*a*alpha*t))/(1 + 4*a*alpha*t) (2D heat flow; widths add in quadrature)` |
| 252 | `761a098e` | `Rule` | `Axisymmetric Heat on a Disk (Dirichlet)` | `u_t = alpha*(u_rr + u_r/r) on (0, R), u(R, t) = 0: u(r, t) = sum_m c_m*J_0(j_(0,m)*r/R)*e**(-alpha*(j_(0,m)/R)**2*t), c_m from Fourier-Bessel coefficients` |
| 253 | `b0b0610a` | `Rule` | `Axisymmetric Wave Equation (2D, Infinite Plane)` | `u_tt = c**2*(u_rr + u_r/r): U(k, t) = F_0(k)*cos(c*k*t) + (V_0(k)/(c*k))*sin(c*k*t), u = int U*J_0(k*r)*k dk` |
| 254 | `d181fe63` | `Rule` | `Vibrating Circular Membrane` | `u_tt = c**2*Delta u on (0, R), u(R) = 0: eigenfrequencies omega_(n,m) = c*j_(n,m)/R, modes J_n(j_(n,m)*r/R)*cos(n*theta); the first mode (n = 0) has omega = 2.4048*c/R` |
| 255 | `32db14a8` | `Rule` | `Schrodinger Equation for a Free Particle in Cylindrical Symmetry` | `radial eigenfunctions J_m(k*r) with energy hbar**2*k**2/(2*m_e); Hankel transform of order m diagonalizes the free radial Hamiltonian (transform to momentum space)` |
| 256 | `59154b29` | `Rule` | `Kirchhoff-Love Plate and Elastic Axisymmetric Problems` | `biharmonic Delta**2 w = q: W(k) = Q(k)/(D*k**4) (infinite plate), w(r) = (1/D) int Q(k) J_0(k*r) dk/k**3 (Hankel solution)` |
| 257 | `f44ccbc2` | `Rule` | `Winkler Foundation (Plate on Elastic Support)` | `D*Delta**2 w + K*w = q: W(k) = Q(k)/(D*k**4 + K) (Kelvin-Bessel-type kernels after inversion, ker and kei functions)` |
| 258 | `3ef2e4aa` | `Rule` | `Boussinesq Problem (Elastic Half-Space)` | `axisymmetric normal load p(r) on the surface: Hankel transform in r with exponential decay e**(-k*z) times polynomial in k*z (Sneddon, Love potentials)` |
| 259 | `bab95a7f` | `Rule` | `Dual Integral Equations (Sneddon, Titchmarsh)` | `int_0^inf A(k)*J_0(k*r) dk = f(r) for r < a and int_0^inf k*A(k)*J_0(k*r) dk = 0 for r > a (mixed boundary value problem on a disk), reduced by Abel-type substitutions to a Fredholm equation; for f = V (constant) A(k) = (2*V/pi)*sin(k*a)/k` |
| 260 | `260cfb56` | `Rule` | `Circular Disk at Potential V (Electrostatics)` | `phi(r, z) = (2*V/pi) int_0^inf (sin(k*a)/k)*J_0(k*r)*e**(-k*abs(z)) dk; surface charge from the dual integral equation; capacitance C = 8*epsilon_0*a for a thin conducting disk of radius a` |
| 261 | `62b2f61a` | `Rule` | `Point Charge Above a Dielectric Half-Space (Sommerfeld Integral)` | `charge q at height h in medium 1 (permittivity epsilon_1) above medium 2: phi = (q/(4*pi*epsilon_1))*(1/R_1 + ((epsilon_1 - epsilon_2)/(epsilon_1 + epsilon_2))/R_2) with 1/R = int_0^inf e**(-k*abs(z - z'))*J_0(k*rho) dk (R_2 distance to the image charge)` |
| 262 | `bca2c10d` | `Rule` | `Sommerfeld Identity` | `e**(i*kappa*R)/R = int_0^inf (k/sqrt(k**2 - kappa**2))*J_0(k*rho)*e**(-sqrt(k**2 - kappa**2)*abs(z)) dk with R = sqrt(rho**2 + z**2) and sqrt(k**2 - kappa**2) = -i*sqrt(kappa**2 - k**2) for k < kappa (decaying branch), basis of layered-media Green's functions` |
| 263 | `1a4882ae` | `Rule` | `Weyl Identity` | `e**(i*kappa*R)/R = (i/(2*pi)) int_(R**2) e**(i*(k_x*x + k_y*y + k_z*abs(z)))/k_z dk_x dk_y with k_z = sqrt(kappa**2 - k_x**2 - k_y**2); its radial reduction is the Sommerfeld identity` |
| 264 | `3294c381` | `Rule` | `Fresnel Diffraction (Radially Symmetric Field)` | `U(rho, z) = (k/(i*z))*e**(i*k*z)*e**(i*k*rho**2/(2*z)) * int_0^inf U_0(r)*e**(i*k*r**2/(2*z))*J_0(k*r*rho/z)*r dr (k = 2*pi/lambda); a Hankel transform of the chirp-modulated aperture field` |
| 265 | `44c7e791` | `Rule` | `Fraunhofer Diffraction by a Circular Aperture` | `U(theta) proportional to 2*J_1(k*a*sin(theta))/(k*a*sin(theta)) (Hankel transform of H(a - r) with spatial frequency k*sin(theta)); intensity (2*J_1(x)/x)**2, x = k*a*sin(theta)` |
| 266 | `3d7841fd` | `Rule` | `Airy Disk First Zero` | `2*J_1(x)/x = 0 at x = j_(1,1) = 3.8317, so sin(theta) = 0.6098*lambda/a = 1.2197*lambda/D (D = 2*a); the Rayleigh criterion resolves two points separated by that angle` |
| 267 | `f089c975` | `Rule` | `Encircled Energy of the Airy Pattern` | `E(x) = 1 - J_0(x)**2 - J_1(x)**2 with x = k*a*sin(theta); 83.8 % of the power lies inside the first dark ring` |
| 268 | `13373c93` | `Rule` | `Annular and Obscured Apertures` | `amplitude (2*J_1(x) - 2*epsilon*J_1(epsilon*x))/(x*(1 - epsilon**2)) for obscuration ratio epsilon (annulus eps*a < r < a), narrower central lobe and stronger rings` |
| 269 | `7672d08d` | `Rule` | `Optical Transfer Function of a Diffraction-Limited Circular Pupil` | `OTF(nu) = (2/pi)*(arccos(nu/nu_c) - (nu/nu_c)*sqrt(1 - (nu/nu_c)**2)) for 0 <= nu <= nu_c = D/(lambda*f) (incoherent cutoff; Hankel transform of the Airy intensity)` |
| 270 | `89725b9b` | `Rule` | `Angular Spectrum of a Radial Field` | `U(r, z) = int_0^inf U~_0(kappa)*e**(i*z*sqrt(k**2 - kappa**2))*J_0(kappa*r)*kappa dkappa, U~_0 = H_0{U_0}; Hankel transform of the input field with propagation phase per Bessel mode` |
| 271 | `99088179` | `Rule` | `Bessel Beams` | `J_0(kappa_r*r)*e**(i*k_z*z) with k_z = sqrt(k**2 - kappa_r**2) is a nondiffracting solution of the Helmholtz equation (Hankel spectrum delta(kappa - kappa_r)/kappa, a ring in k-space)` |
| 272 | `b79cbeb1` | `Rule` | `Bessel-Gauss Beams` | `J_0(beta*r)*e**(-r**2/w**2) has Hankel transform (w**2/2)*e**(-(k**2 + beta**2)*w**2/4)*I_0(beta*k*w**2/2); finite-energy approximation to Bessel beams` |
| 273 | `299997b9` | `Rule` | `Gaussian Beam` | `field e**(-r**2/w_0**2) has Hankel transform (w_0**2/2)*e**(-k**2*w_0**2/4); propagation multiplies by e**(-i*k**2*z/(2*k_0)) in the paraxial limit giving w(z) = w_0*sqrt(1 + (z/z_R)**2), z_R = pi*w_0**2/lambda` |
| 274 | `4d96a278` | `Rule` | `Laguerre-Gauss Modes` | `r**l*e**(-r**2/w**2)*L_p^(l)(2*r**2/w**2) are self-reciprocal (up to the factor (-1)**p) under H_l, so they propagate as a family with Gouy phase (2*p + l + 1)*arctan(z/z_R)` |
| 275 | `9761a41c` | `Rule` | `Fourier-Bessel Description of Circularly Symmetric Lenses` | `the paraxial lens and propagation operators are chirp multiplications and Hankel transforms; the Fresnel number N_F = a**2/(lambda*z) controls the number of Fresnel zones` |
| 276 | `8c95d73d` | `Rule` | `Acoustic Piston Radiator` | `pressure p(r, z) = -i*rho_0*c*k*u_0*a*int_0^inf J_1(k_r*a)*J_0(k_r*r)*e**(i*sqrt(k**2 - k_r**2)*z)/sqrt(k**2 - k_r**2) dk_r (baffled circular piston of radius a, normal velocity u_0)` |
| 277 | `f846b942` | `Rule` | `Piston Far-Field Directivity` | `p(theta) proportional to 2*J_1(k*a*sin(theta))/(k*a*sin(theta)); 3 dB half-angle sin(theta) = 1.616/(k*a), first null at sin(theta) = 3.832/(k*a)` |
| 278 | `c482f439` | `Rule` | `Acoustic Radiation Impedance of a Circular Piston` | `Z = rho_0*c*pi*a**2*(1 - 2*J_1(2*k*a)/(2*k*a) + i*2*H_1(2*k*a)/(2*k*a)) with Struve H_1 (low frequency limit mass loading)` |
| 279 | `c96b45d2` | `Rule` | `Cylindrical Waveguide Modes` | `pressure modes J_m(k_(m,n)*r)*e**(i*m*theta)*e**(i*k_z*z) with k_(m,n) = j'_(m,n)/R (hard wall) or j_(m,n)/R (soft wall); cutoff frequencies c*k_(m,n)/(2*pi)` |
| 280 | `30f4a102` | `Rule` | `Seismic Wavenumber Integration (Reflectivity, Fuchs-Muller)` | `displacement of a point source in a layered half-space u(r, z, omega) = int_0^inf (reflection/transmission kernel)*J_m(k*r)*k dk with Hankel order m = 0 (explosion, vertical), 1 (radial and vertical force), 2 (shear dislocations)` |
| 281 | `cbe30596` | `Rule` | `Discrete Wavenumber Method (Bouchon)` | `replace the k-integral by a sum over k_n = n*2*pi/L (periodic source array of spacing L); aliasing avoided by adding a small imaginary frequency omega - i*gamma` |
| 282 | `5b865236` | `Rule` | `Slowness Domain and Radon Transform` | `p = k/omega; seismic velocity analysis via slant-stack (tau-p transform) and Hankel transform equivalence for cylindrically symmetric wavefields (Chapman, Hankel-Radon)` |
| 283 | `117e4319` | `Rule` | `Fourier-Bessel Analysis of Axisymmetric Flows` | `pipe flow (Poiseuille and Womersley) velocity u(r, t) = sum_m a_m*J_0(j_(0,m)*r/R)*e**(-nu*(j_(0,m)/R)**2*t) (transient start-up of viscous flow)` |
| 284 | `ce01b0be` | `Rule` | `Radial Basis Function Kernels and Hankel Transform` | `an isotropic kernel kappa(abs(x - y)) in R**d is positive definite iff its radial Fourier transform (Hankel transform of order d/2 - 1 of r**(d/2-1)*kappa) is nonnegative (Bochner); Gaussian: Gaussian, Matern: Student-t type, Laplacian e**(-r): (k**2 + 1)**(-(d+1)/2)` |
| 285 | `6bcbfbc9` | `Rule` | `Radially Symmetric (Isotropic) Convolution Layers` | `a rotation-invariant 2D filter h(r) acts in the Fourier domain as multiplication by 2*pi*H_0{h}(k); parametrizing H_0{h} (or h) in a Fourier-Bessel or radial basis reduces parameters by O(N) and enforces SO(2) invariance` |
| 286 | `7fef100f` | `Rule` | `Steerable and Circular Harmonic CNNs` | `filters of the form R(r)*e**(i*m*theta) (angular momentum m) with radial profiles expanded in J_m(j_(m,n)*r/R); the Fourier transform of such a filter is 2*pi*(-i)**m*H_m{R}(k)*e**(i*m*phi) (Fourier-Hankel decomposition)` |
| 287 | `1d3fbef3` | `Rule` | `Hankel Spectral Layers in Neural Operators` | `for axisymmetric PDE solution operators the Fourier layer is replaced by a discrete Hankel (QDHT) layer, preserving the radial structure and boundary conditions at r = R` |
| 288 | `89505cd7` | `Rule` | `Rotation-Invariant Image Descriptors` | `Zernike moments A_nm = ((n + 1)/pi) int int f(r, theta)*R_n^m(r)*e**(-i*m*theta) r dr dtheta pick up the factor e**(-i*m*alpha) under a rotation by alpha, so abs(A_nm) is rotation invariant (Fourier-Bessel moments use J_m in place of the radial polynomial R_n^m)` |
| 289 | `21a55611` | `Rule` | `Fourier-Bessel Coefficients as Features` | `coefficients c_m of a radial profile on (0, R) form a compact descriptor (cryo-EM class averaging, steerable PCA, Fourier-Bessel expansions of 2D images on disks)` |
| 290 | `534a5289` | `Rule` | `Tomography and Radial Profiles` | `radial functions have Radon transform equal to the Abel transform (any projection), and by the projection-slice theorem 2*pi*H_0 f is the 1D Fourier transform of the Abel projection (inverse Abel by filtered back-projection for axisymmetric objects)` |
| 291 | `1c3c5a29` | `Rule` | `Plasma and Combustion Diagnostics` | `Abel inversion of line-integrated emission measurements gives radial emissivity f(r) = -(1/pi) int_r^R (dI/dx) dx/sqrt(x**2 - r**2); numerically equivalent to a Hankel-Fourier pipeline` |


#### P05.C02 Axisymmetric PDE Table  (leaves 292..302, 11 leaves)

| ord | key | kind | expression | formula and conditions |
|---:|:---|:---|:---|:---|
| | | | **Hankel-space solutions** | |
| 292 | `1b35bc3e` | `Row` | `Laplace u_rr + u_r/r + u_zz = 0, z > 0, u(r, 0) = e**(-a*r**2)` | `u(r, z) = int_0^inf (1/(2*a))*e**(-k**2/(4*a))*e**(-k*z)*J_0(k*r)*k dk` |
| 293 | `b6b90658` | `Row` | `Laplace in a half-space with u(r, 0) = 1/sqrt(r**2 + b**2)` | `u(r, z) = 1/sqrt(r**2 + (z + b)**2) (U_0 = e**(-b*k)/k, shift z -> z + b)` |
| 294 | `adfff441` | `Row` | `Laplace in a half-space with u(r, 0) = H(a - r)` | `u(r, z) = a*int_0^inf J_1(a*k)*J_0(k*r)*e**(-k*z) dk (potential of a uniformly loaded disk)` |
| 295 | `715370d4` | `Row` | `Heat u_t = alpha*(u_rr + u_r/r), u(r, 0) = e**(-a*r**2)` | `u(r, t) = e**(-a*r**2/(1 + 4*a*alpha*t))/(1 + 4*a*alpha*t)` |
| 296 | `dd5b6c22` | `Row` | `Heat with point source (2D heat kernel)` | `u(r, t) = e**(-r**2/(4*alpha*t))/(4*pi*alpha*t) (H_0 transform e**(-alpha*k**2*t)/(2*pi))` |
| 297 | `85b500fa` | `Row` | `Wave u_tt = c**2*(u_rr + u_r/r), u(r, 0) = f, u_t(r, 0) = 0` | `u(r, t) = int_0^inf F_0(k)*cos(c*k*t)*J_0(k*r)*k dk` |
| 298 | `5d56242f` | `Row` | `Helmholtz source (3D axisymmetric) Delta u + kappa**2*u = -delta(x)` | `u = e**(i*kappa*R)/(4*pi*R) = (1/(4*pi)) int_0^inf (k/sqrt(k**2 - kappa**2))*J_0(k*rho)*e**(-sqrt(k**2 - kappa**2)*abs(z)) dk` |
| 299 | `43213c62` | `Row` | `Biharmonic plate under radial load q(r)` | `w(r) = (1/D) int_0^inf Q_0(k)*J_0(k*r) k dk/k**4 (Q_0 = H_0{q})` |
| | | | **Fourier-Hankel angular decomposition** | |
| 300 | `1d557eca` | `Row` | `radial operator for angular harmonic n: u = f(r)*e**(i*n*theta)` | `H_n{f'' + f'/r - n**2*f/r**2}(k) = -k**2*F_n(k) (reduces 2D Laplace, Poisson, heat and wave equations mode by mode)` |
| 301 | `300c117e` | `Row` | `2D Laplacian eigenproblem on the plane, mode (n, k)` | `eigenfunction J_n(k*r)*e**(i*n*theta), eigenvalue -k**2, continuous spectrum k >= 0` |
| 302 | `088a402d` | `Row` | `2D Laplacian eigenproblem on a disk (Dirichlet)` | `eigenfunction J_n(j_(n,m)*r/R)*e**(i*n*theta), eigenvalue -(j_(n,m)/R)**2` |


### Part P06 — DISAMBIGUATION: HANKEL FUNCTIONS, HANKEL MATRICES AND HANKEL CONTOURS  (leaves 303..329)


#### P06.C01 Core Rules  (leaves 303..329, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 303 | `a6830681` | `Rule` | `Disambiguation Note` | `the Hankel transform (this catalog) is the Fourier-Bessel integral transform with kernel J_nu(k*r)*r; it is distinct from the Hankel functions H_nu^(1), H_nu^(2) (Bessel functions of the third kind), from Hankel matrices (constant anti-diagonals) and from Hankel contours (loop integrals)` |
| 304 | `721dfcc0` | `Rule` | `Hankel Functions Definition` | `H_nu^(1)(z) = J_nu(z) + i*Y_nu(z), H_nu^(2)(z) = J_nu(z) - i*Y_nu(z) (linearly independent solutions of Bessel's equation z**2*w'' + z*w' + (z**2 - nu**2)*w = 0)` |
| 305 | `5b67a648` | `Rule` | `Hankel Functions Inverse Relations` | `J_nu = (H_nu^(1) + H_nu^(2))/2, Y_nu = (H_nu^(1) - H_nu^(2))/(2*i); H_(-nu)^(1)(z) = e**(i*nu*pi)*H_nu^(1)(z), H_(-nu)^(2)(z) = e**(-i*nu*pi)*H_nu^(2)(z)` |
| 306 | `2ff872a8` | `Rule` | `Hankel Functions Asymptotics: H_nu^(1)(z) ~ sqrt(2/(pi*z))*e**(i*(z - nu*pi/2 - pi/4)), H_nu^(2)(z) ~ sqrt(2/(pi*z))*e**(-i*(z - nu*pi/2 - pi/4)) as abs(z)` | `inf in -pi < arg z < 2*pi (first kind) and -2*pi < arg z < pi (second kind)` |
| 307 | `0d224141` | `Rule` | `Hankel Functions Wronskian` | `W{H_nu^(1), H_nu^(2)}(z) = -4*i/(pi*z)` |
| 308 | `470410d6` | `Rule` | `Hankel Functions of Half-Integer Order` | `H_(1/2)^(1)(z) = -i*sqrt(2/(pi*z))*e**(i*z), H_(1/2)^(2)(z) = i*sqrt(2/(pi*z))*e**(-i*z), H_(3/2)^(1)(z) = -sqrt(2/(pi*z))*e**(i*z)*(1 + i/z)` |
| 309 | `6563f7f7` | `Rule` | `Hankel Functions in Physics` | `H_0^(1)(k*r) is the outgoing (e**(-i*omega*t) time convention) cylindrical wave; the 2D free Green's function of Delta + k**2 is (i/4)*H_0^(1)(k*abs(x - x')) and the radiation condition selects H^(1)` |
| 310 | `123ae658` | `Rule` | `Hankel Functions Integral Representation` | `H_nu^(1)(z) = (1/(pi*i)) int_(-inf)^(inf + i*pi) e**(z*sinh(t) - nu*t) dt (Sommerfeld path), H_nu^(1)(x) for x > 0 via K_nu: H_nu^(1)(x) = (2/(pi*i))*e**(-i*nu*pi/2)*K_nu(-i*x)` |
| 311 | `32670504` | `Rule` | `Hankel Functions and Modified Bessel Functions` | `K_nu(z) = (pi*i/2)*e**(i*nu*pi/2)*H_nu^(1)(i*z) for -pi < arg z <= pi/2` |
| 312 | `c69f50f6` | `Rule` | `Hankel Functions Zeros and Branch Structure: H_nu^(1)(z) has a logarithmic branch point at z = 0 (Y_nu term), principal branch cut along the negative real axis; no real zeros; H_0^(1)(x) ~ (2*i/pi)*(ln(x/2) + gamma_E) + 1 as x` | `0+` |
| 313 | `059bbd66` | `Rule` | `Spherical Hankel Functions` | `h_n^(1)(z) = sqrt(pi/(2*z))*H_(n+1/2)^(1)(z) = j_n(z) + i*y_n(z); h_0^(1)(z) = -i*e**(i*z)/z, h_1^(1)(z) = -e**(i*z)*(z + i)/z**2` |
| 314 | `574f974f` | `Rule` | `Hankel Transform vs Hankel Function Kernel` | `the kernel of the Hankel transform is J_nu (real, standing waves, both incoming and outgoing); replacing J_nu by H_nu^(1) gives the outgoing-wave (Sommerfeld-Hankel) representation used in radiation problems (Green's function, scattering by cylinders)` |
| 315 | `a3cdcbb0` | `Rule` | `Hankel Matrix Definition` | `H = (a_(i+j))_(i,j>=0) (entries depend only on i + j; constant along anti-diagonals); finite n x n Hankel matrix determined by 2*n - 1 numbers` |
| 316 | `671b86b7` | `Rule` | `Hankel Matrix and Moments (Hamburger)` | `a sequence (m_k) is the moment sequence of a positive measure on R iff all Hankel matrices (m_(i+j))_(0<=i,j<=n) are positive semidefinite; for [0, inf) additionally the shifted matrices (m_(i+j+1))` |
| 317 | `60707241` | `Rule` | `Kronecker's Theorem` | `the infinite Hankel matrix (a_(i+j)) has finite rank r iff the generating function sum a_k*z**k is a rational function of degree r (poles number counted with multiplicity), basis of Prony and realization theory` |
| 318 | `ad009d2b` | `Rule` | `Hankel Operator on Hardy Space` | `Gamma_phi f = P_-(phi*f) from H**2 to its complement; bounded iff phi in BMO (Nehari-Fefferman), norm = dist(phi, H**infinity) (Nehari), compact iff phi in VMOA (Hartman)` |
| 319 | `b90aa0a0` | `Rule` | `Hilbert Matrix` | `H_n = (1/(i + j - 1))_(i,j=1..n) is a Hankel matrix; the infinite matrix is bounded on l**2 with norm pi (Hilbert's inequality), spectrum [0, pi], determinant given by a Cauchy determinant formula` |
| 320 | `091353bd` | `Rule` | `Hankel Determinants and Orthogonal Polynomials` | `D_n = det(m_(i+j))_(i,j=0..n-1) = prod_(k<n) h_k where h_k are norms of monic orthogonal polynomials; Hankel determinants of Catalan numbers equal 1` |
| 321 | `71ceedda` | `Rule` | `Hankel Determinant Evaluations` | `det(C_(i+j))_(i,j=0..n-1) = 1 for the Catalan numbers C_k; det(binom(2*(i+j), i+j))_(i,j=0..n-1) = 2**(n-1) for the central binomial coefficients` |
| 322 | `0010297d` | `Rule` | `Hankel Matrix in Signal Processing` | `the Hankel matrix of a signal (a_(i+j)) has rank equal to the number of exponentials in a sum of damped exponentials (singular spectrum analysis, Prony, ESPRIT, matrix pencil), SVD-based denoising by Cadzow iteration` |
| 323 | `06494b52` | `Rule` | `Hankel Norm Model Reduction (AAK)` | `best approximation of a linear system by a lower McMillan degree system in the Hankel norm (largest Hankel singular value) has error equal to the next Hankel singular value (Adamjan-Arov-Krein)` |
| 324 | `8091401b` | `Rule` | `Hankel Contour (Loop Integral)` | `a contour from -inf below the negative real axis, around the origin counterclockwise, back to -inf above the axis; Hankel's formula 1/Gamma(z) = (1/(2*pi*i)) int_H e**t*t**(-z) dt (see the residues catalog)` |
| 325 | `674add89` | `Rule` | `Riemann's Contour Representation of Zeta` | `zeta(s) = -(Gamma(1 - s)/(2*pi*i)) int_(+inf)^((0+)) (-t)**(s-1)/(e**t - 1) dt (Whittaker-Watson loop around the positive real axis, s not in {1, 2, 3, ...}), continuing zeta to C minus {1}` |
| 326 | `a10ee16c` | `Rule` | `Hankel Contour for Coefficient Asymptotics` | `[z**n] f(z) = (1/(2*pi*i)) int_H f(z)*z**(-n-1) dz around the dominant singularity; Flajolet-Odlyzko transfer theorem (see the residues catalog)` |
| 327 | `e9e99d80` | `Rule` | `Schlaefli-Hankel Loop for Bessel Functions` | `J_nu(z) = ((z/2)**nu/(2*pi*i)) int_(-inf)^((0+)) e**(t - z**2/(4*t)) * t**(-nu-1) dt (loop around the negative real axis, valid for all z)` |
| 328 | `b75c59a7` | `Rule` | `Hankel's Expansion (Asymptotic)` | `J_nu(x) = sqrt(2/(pi*x))*(P(nu, x)*cos(chi) - Q(nu, x)*sin(chi)), chi = x - (nu/2 + 1/4)*pi, P and Q asymptotic series in 1/x with coefficients a_k(nu) = product_(j=1..k) (4*nu**2 - (2*j - 1)**2)/(k!*8**k) (also called Hankel's asymptotic expansion; used in numerical evaluation of J_nu)` |
| 329 | `a428be81` | `Rule` | `Hankel Transform of Sequences (Combinatorics)` | `the Hankel transform of an integer sequence (a_n) is the sequence of determinants det(a_(i+j))_(0<=i,j<=n), an invariant of the binomial transform (not related to the integral transform)` |


# 17. REGENERATION
Rebuild `.vhnk` from `hankel-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
