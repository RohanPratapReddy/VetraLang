# PDE TREE CONTAINER — `PDETree` (`$std::tree::pde`) : A FROZEN, ASYNC-ACCESSIBLE PARTIAL DIFFERENTIAL EQUATION & SOLUTION TREE OVER `pde.md`

- **NOTE**: New **sub-namespace member** `$std::tree::pde` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc/calculus/differential-equations` tree suite.
- **NOTE**: Its leaves are **exactly the 934 entries** of [`pde.md`](./pde.md) (431 table rows + 503 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a partial differential equation (1st-order, elliptic, parabolic, hyperbolic, mixed, soliton/IST, fluid, quantum, or geometric flow), what is its classification, general/complete/fundamental/similarity/soliton solution, and weak/entropy condition?"*

```mermaid
flowchart LR
    CAT["pde.md<br/>(934 entries)"] --> BLD["PDETreeBuilder"] --> VPDE[".vpde (mmap, CRC32C)"] --> TREE["PDETree"] --> EMIT["PDESolver / GreenEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **8 Parts**, **20 Chapters**, **36 Groups**, **934 Leaves** (503 rules + 431 rows), **65 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15208 B (~14.9 KiB)**; Cold (Tier 4) = 16N: 14944 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: PDEKind : u8 { FirstOrderChar = 0, Elliptic = 1, Parabolic = 2, Hyperbolic = 3, MixedType = 4, WeakLaxMilgram = 5, SolitonIST = 6, FluidConservation = 7, GeometricFlow = 8 }
$struct: PDELeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: PDEBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: PDELeafCold { u32 eqn_str_off; u32 sol_str_off; u32 source_line; u16 flags; u8 pde_class; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, GREEN/IST EMISSION & `.vpde` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`PDEEpochGuard`); `.vpde` magic `"VPDE"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8261..E8268`)
```vetra
$struct: $state_pdetree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_pdetree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_pdetree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_pdetree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_pdetree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_pdetree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_pdetree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "pde_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pdetree_empty;
    $transition: ($from <- &$state_pdetree_empty,          $to <- &$state_pdetree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_pdetree_ingesting; }
    $transition: ($from <- &$state_pdetree_ingesting,      $to <- &$state_pdetree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_pdetree_canonicalizing; }
    $transition: ($from <- &$state_pdetree_canonicalizing, $to <- &$state_pdetree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_pdetree_phf_building; }
    $transition: ($from <- &$state_pdetree_phf_building,   $to <- &$state_pdetree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_pdetree_frozen_ready; }
    $transition: ($from <- &$state_pdetree_empty,          $to <- &$state_pdetree_mmap_readonly,  $guard <- (vpde_opened == true))            { $current_state <- &$state_pdetree_mmap_readonly; }
    $transition: ($from <- &$state_pdetree_mmap_readonly,  $to <- &$state_pdetree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_pdetree_corrupted; }
}
$struct: PDERuleNotFound        { u32 code <- 8261u; str error_id <- "E8261"; str head; str message; }
$struct: PDEIllPosedOrShock     { u32 code <- 8262u; str error_id <- "E8262"; u32 leaf; str detail; str message; }
$struct: PDECatalogCorruptError { u32 code <- 8268u; str error_id <- "E8268"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, PDEKind },
    $struct: { PDELeafHot, PDEBranchRecord, PDELeafCold,
               $state_pdetree_empty, $state_pdetree_ingesting, $state_pdetree_canonicalizing, $state_pdetree_phf_building, $state_pdetree_frozen_ready, $state_pdetree_mmap_readonly, $state_pdetree_corrupted,
               PDERuleNotFound, PDEIllPosedOrShock, PDECatalogCorruptError },
    $stmac:  { pde_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`fourier-transforms.md`](../../../fourier/fourier-transforms.md), [`laplace-transforms.md`](../../../laplacian/laplace-transforms.md), [`ode.md`](../ode/ode.md), [`pde.md`](./pde.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Classification, 1st-Order, Elliptic, Parabolic, Hyperbolic)** | 0 | 35 | 35 |
| P01.C01 | Core PDE Theory, Classification & Classical Solution Methods | 0 | 10 | 10 |
| P01.C02 | PDE Table | 10 | 35 | 25 |
| **P02** | **NONLINEAR, INTEGRABLE SOLITONS, FLUID, QUANTUM, VARIATIONAL, AND GEOMETRIC PDES** | 35 | 54 | 19 |
| P02.C01 | Advanced PDE Theorems | 35 | 42 | 7 |
| P02.C02 | Advanced PDE Table | 42 | 54 | 12 |
| **P03** | **CLASSIFICATION, WELL-POSEDNESS, CHARACTERISTICS AND BOUNDARY CONDITIONS** | 54 | 142 | 88 |
| P03.C01 | Classification Rules | 54 | 106 | 52 |
| P03.C02 | Classification Table | 106 | 142 | 36 |
| **P04** | **CANONICAL EQUATIONS AND THEIR EXACT SOLUTIONS** | 142 | 408 | 266 |
| P04.C01 | Canonical Equation Rules | 142 | 197 | 55 |
| P04.C02 | Exact Solutions Table | 197 | 221 | 24 |
| P04.C03 | Elliptic and Potential Theory Table | 221 | 279 | 58 |
| P04.C04 | Parabolic Equation Table | 279 | 360 | 81 |
| P04.C05 | Hyperbolic Equation and Wave Table | 360 | 408 | 48 |
| **P05** | **SOLITON, DISPERSIVE, FLUID, QUANTUM, ELASTIC AND KINETIC EQUATIONS** | 408 | 562 | 154 |
| P05.C01 | Nonlinear Equation Rules | 408 | 518 | 110 |
| P05.C02 | Soliton and Nonlinear Wave Solution Table | 518 | 562 | 44 |
| **P06** | **SOLUTION METHODS: SEPARATION OF VARIABLES, TRANSFORMS, GREEN'S FUNCTIONS** | 562 | 669 | 107 |
| P06.C01 | Solution Method Rules | 562 | 602 | 40 |
| P06.C02 | Separation of Variables Eigenfunction Table | 602 | 642 | 40 |
| P06.C03 | Transform Pairs for PDE Table | 642 | 669 | 27 |
| **P07** | **QUALITATIVE THEORY, FUNCTIONAL ANALYSIS, SPECTRAL THEORY AND REGULARITY** | 669 | 760 | 91 |
| P07.C01 | Functional Analytic and Qualitative Rules | 669 | 760 | 91 |
| **P08** | **NUMERICAL PDE, STOCHASTIC PDE AND PDE IN MACHINE LEARNING** | 760 | 934 | 174 |
| P08.C01 | Numerical PDE Rules | 760 | 845 | 85 |
| P08.C02 | Numerical PDE Table | 845 | 881 | 36 |
| P08.C03 | Stochastic PDE and Machine-Learning PDE Rules | 881 | 934 | 53 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `pde.md`, 1057 lines, SHA-256 `32e3e86b6c2e4d89b753446d5b5b277283813e04e63559dce2dacd83ef3bdb93` |
| Table rows parsed | 431 |
| Rule lines parsed | 503 |
| **Leaves emitted below** | **934** |
| Source pipe-lines accounted for | 478 = 431 rows + 25 group rows + 11 header rows + 11 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 934 of 934 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Classification, 1st-Order, Elliptic, Parabolic, Hyperbolic)  (leaves 0..34)


#### P01.C01 Core PDE Theory, Classification & Classical Solution Methods  (leaves 0..9, 10 leaves)

> Scope: Exhaustive catalog of partial differential equations (PDEs) and their general, complete, fundamental, weak, similarity, and soliton solutions: 1st-order linear/quasilinear/nonlinear (characteristics, Burgers, Eikonal, Hamilton-Jacobi), 2nd-order classification (elliptic, parabolic, hyperbolic, mixed), Laplace/Poisson/Helmholtz/biharmonic, heat/diffusion/Fokker-Planck/Black-Scholes, wave/Klein-Gordon/telegraph, weak/Sobolev/Lax-Milgram, Cole-Hopf, solitons/IST (KdV, sine-Gordon, NLS), fluid/conservation laws (Navier-Stokes, Euler, Rankine-Hugoniot), porous medium, minimal surface, Monge-Ampere, and geometric flows.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `bf6faa1b` | `Rule` | `General vs Complete vs Particular vs Weak Solution` | `PDE general solution involves arbitrary functions; complete integral has n constants (envelope gives singular); BCs/ICs fix particular; weak solution satisfies integral test-function identity` |
| 1 | `465c42a5` | `Rule` | `2nd-Order Semilinear Classification` | `A*u_xx + B*u_xy + C*u_yy + ... = 0 => B**2 - 4*A*C < 0 (Elliptic), = 0 (Parabolic), > 0 (Hyperbolic)` |
| 2 | `27edfb27` | `Rule` | `Method of Characteristics (1st-Order Quasilinear)` | `a(x,y,u)*u_x + b(x,y,u)*u_y = c(x,y,u) <=> dx/a = dy/b = du/c` |
| 3 | `72e72f09` | `Rule` | `Separation of Variables (Eigenfunction Expansion)` | `u(x,t) = sum_n c_n * X_n(x) * T_n(t) via Sturm-Liouville completeness on bounded domains` |
| 4 | `a5c53571` | `Rule` | `Integral Transform PDE Reduction: Fourier transform on R**n converts d_x` | `i*k; Laplace transform on t >= 0 converts d_t -> s*U - u_0` |
| 5 | `5ba03c14` | `Rule` | `Green's Function & Fundamental Solution` | `L_x G(x, y) = delta(x - y) => particular solution u(x) = int G(x, y)*f(y) dy` |
| 6 | `28221c75` | `Rule` | `Duhamel's Principle (Inhomogeneous Evolution)` | `u_t = L u + f(x, t), u(0)=0 => u(t) = int_(0..t) S(t - s)*f(., s) ds (propagator S)` |
| 7 | `6e6a83e1` | `Rule` | `Maximum Principle (Elliptic & Parabolic)` | `harmonic/heat solutions attain extrema on boundary (elliptic) or parabolic boundary => uniqueness` |
| 8 | `9785e6a0` | `Rule` | `Rankine-Hugoniot & Lax Entropy Condition` | `shock speed s = [f(u)] / [u]; physical admissibility requires f'(u_L) > s > f'(u_R)` |
| 9 | `50da7e36` | `Rule` | `Self-Similar (Similarity) Reduction` | `scaling symmetry gives u(x,t) = t**(-alpha) * F(x / t**beta), reducing PDE to ODE for F` |


#### P01.C02 PDE Table  (leaves 10..34, 25 leaves)

| ord | key | kind | expression | general, fundamental & special solutions |
|---:|:---|:---|:---|:---|
| | | | **First-Order Linear, Quasilinear & Nonlinear PDEs** | |
| 10 | `d0cdee66` | `Row` | `Linear transport u_t + c*u_x = 0` | `general: u(x, t) = f(x - c*t); IVP u(x,0) = g(x) => g(x - c*t)` |
| 11 | `264d81cb` | `Row` | `Damped / forced transport u_t + c*u_x + a*u = S(x, t)` | `u(x, t) = g(x - c*t)*e**(-a*t) + int_(0..t) e**(-a*(t-s))*S(x - c*(t-s), s) ds` |
| 12 | `99b1e7c5` | `Row` | `Inviscid Burgers u_t + u*u_x = 0` | `implicit u = g(x - u*t); shock time t_* = -1/min g'(x); rarefaction fan u = x/t (u_L < u_R)` |
| 13 | `c5921a1c` | `Row` | `Eikonal equation abs(nabla u)**2 = n(x)**2` | `ray characteristics dx/ds = nabla u, dp/ds = n*nabla n; viscosity solution for caustics` |
| 14 | `c80a481c` | `Row` | `Hamilton-Jacobi u_t + H(nabla u) = 0 (convex H)` | `Hopf-Lax formula: u(x, t) = inf_y (g(y) + t * L((x - y)/t)), L = Legendre transform of H` |
| 15 | `eb3a1e72` | `Row` | `Clairaut 1st-order PDE u = x*u_x + y*u_y + f(u_x, u_y)` | `complete integral: u = a*x + b*y + f(a, b); singular envelope by eliminating (a, b)` |
| | | | **Elliptic PDEs (Laplace, Poisson, Helmholtz, Biharmonic)** | |
| 16 | `a8b37023` | `Row` | `2D Laplace u_xx + u_yy = 0` | `general: Re f(z) for holomorphic f; fundamental: -(1/(2*pi))*ln(r); disk Poisson kernel` |
| 17 | `22a5809d` | `Row` | `3D / nD Laplace Delta u = 0` | `3D fundamental: 1/(4*pi*r); n>=3: 1/((n-2)*area(S**(n-1))*r**(n-2)); spherical harmonics r**l * Y_l^m` |
| 18 | `67df347f` | `Row` | `Poisson Delta u = f on R**n` | `u(x) = -int G(x, y)*f(y) dy (Newtonian potential + boundary layer potentials)` |
| 19 | `66fc1931` | `Row` | `Helmholtz Delta u + k**2 * u = 0` | `2D outgoing fundamental: -(i/4)*H_0^(1)(k*r); 3D: e**(i*k*r)/(4*pi*r) (Sommerfeld radiation)` |
| 20 | `c9c77a31` | `Row` | `Screened Poisson (Modified Helmholtz) Delta u - m**2 * u = 0` | `2D fundamental: K_0(m*r)/(2*pi); 3D Yukawa: e**(-m*r)/(4*pi*r)` |
| 21 | `3eaec6f9` | `Row` | `Biharmonic Delta**2 u = f` | `2D fundamental: (1/(8*pi))*r**2*ln(r); Airy stress function & Kirchhoff plate solutions` |
| | | | **Parabolic PDEs (Heat, Diffusion, Fokker-Planck, Black-Scholes)** | |
| 22 | `52a8c9c5` | `Row` | `1D Heat u_t = alpha * u_xx (x in R)` | `fundamental: (4*pi*alpha*t)**(-1/2)*e**(-x**2/(4*alpha*t)); step IC => (1/2)*erfc(-x/sqrt(4*alpha*t))` |
| 23 | `b5187e79` | `Row` | `nD Heat u_t = alpha * Delta u` | `u(x,t) = (4*pi*alpha*t)**(-n/2) * int e**(-abs(x-y)**2/(4*alpha*t)) * g(y) dy` |
| 24 | `e835ecb5` | `Row` | `Bounded rod Heat on [0, L] (Dirichlet u=0)` | `Fourier series: sum_(n=1..inf) b_n * sin(n*pi*x/L) * e**(-alpha*(n*pi/L)**2*t)` |
| 25 | `21a2e482` | `Row` | `Advection-diffusion u_t + v . nabla u = alpha * Delta u` | `moving Gaussian fundamental: (4*pi*alpha*t)**(-n/2) * e**(-abs(x - v*t)**2 / (4*alpha*t))` |
| 26 | `94e01fd6` | `Row` | `Fisher-KPP reaction-diffusion u_t = D*u_xx + r*u*(1 - u)` | `traveling wavefronts u(x - c*t) connecting u=1 to u=0 for all speeds c >= 2*sqrt(r*D)` |
| 27 | `4a177de0` | `Row` | `Black-Scholes V_t + (1/2)*sigma**2*S**2*V_SS + r*S*V_S - r*V = 0` | `log-transform reduces to heat equation => closed-form European call/put (N(d_1), N(d_2))` |
| 28 | `e5b2849d` | `Row` | `Fokker-Planck p_t = -nabla . (mu*p) + (1/2)*sum d_ij(D_ij*p)` | `for mu = -nabla V, D = 2*T*I: stationary Gibbs-Boltzmann special solution p_* ~ e**(-V(x)/T)` |
| | | | **Hyperbolic PDEs (Wave, Klein-Gordon, Telegraph, Mixed)** | |
| 29 | `bd3b7d8d` | `Row` | `1D Wave u_tt = c**2 * u_xx` | `general d'Alembert: F(x - c*t) + G(x + c*t); IVP: (1/2)*(g(x-ct)+g(x+ct)) + (1/(2c))*int_(x-ct..x+ct) h(s) ds` |
| 30 | `39279767` | `Row` | `2D Wave u_tt = c**2 * Delta u` | `Poisson's method of descent (integral over disk r <= ct; persistent wake, no sharp Huygens)` |
| 31 | `dff8af96` | `Row` | `3D Wave u_tt = c**2 * Delta u` | `Kirchhoff spherical means: (1/(4*pi*c**2*t)) * iint_(abs(y-x)=ct) h(y) dS + d_t(...) (sharp Huygens)` |
| 32 | `73e0bf41` | `Row` | `Klein-Gordon u_tt - c**2 * Delta u + m**2 * u = 0` | `dispersive plane wave e**(i*(k.x - w*t)) with w**2 = c**2*abs(k)**2 + m**2` |
| 33 | `d756eb5b` | `Row` | `Telegrapher's u_tt + (a+b)*u_t + a*b*u = c**2 * u_xx` | `damped finite-speed wave; modified Bessel I_0, I_1 Riemann function` |
| 34 | `aa7d02bd` | `Row` | `Tricomi (mixed type) u_yy + y*u_xx = 0` | `elliptic for y > 0, parabolic at y = 0, hyperbolic for y < 0 (transonic flow)` |


### Part P02 — NONLINEAR, INTEGRABLE SOLITONS, FLUID, QUANTUM, VARIATIONAL, AND GEOMETRIC PDES  (leaves 35..53)


#### P02.C01 Advanced PDE Theorems  (leaves 35..41, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 35 | `8555d364` | `Rule` | `Weak Formulation & Lax-Milgram Theorem` | `B[u, v] = L(v) for all v in H_0**1; bounded & coercive B => unique weak solution u in H_0**1` |
| 36 | `bf413941` | `Rule` | `Cole-Hopf Transformation` | `u = -2*nu * (phi_x / phi) converts viscous Burgers u_t + u*u_x = nu*u_xx into linear heat phi_t = nu*phi_xx` |
| 37 | `5aa95681` | `Rule` | `Inverse Scattering Transform (IST) & Lax Pair` | `PDE written as L_t = [B, L] is integrable; scattering data evolves linearly to yield N-solitons` |
| 38 | `8bde9a36` | `Rule` | `Backlund & Darboux Transformations` | `first-order differential relation between two PDE solutions generates multi-solitons from seed solution` |
| 39 | `7b8cf9a7` | `Rule` | `Noether's Theorem for PDEs` | `continuous symmetry of action int L(x, u, du) dx yields conserved current d_mu J^mu = 0` |
| 40 | `f9da194f` | `Rule` | `Crandall-Lions Viscosity Solutions` | `weak framework for fully nonlinear 1st/2nd-order PDEs via smooth test-function comparison` |
| 41 | `e3f426e4` | `Rule` | `Leray-Hopf Weak Solutions (Navier-Stokes)` | `global-in-time weak solutions satisfying energy inequality (1/2)*norm(u)**2 + nu*int norm(nabla u)**2 <= E_0` |


#### P02.C02 Advanced PDE Table  (leaves 42..53, 12 leaves)

| ord | key | kind | expression | general, special & soliton solutions |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 42 | `d270b983` | `Row` | `Viscous Burgers u_t + u*u_x = nu*u_xx` | `Cole-Hopf exact integral; traveling tanh shock profile (u_L+u_R)/2 - ((u_L-u_R)/2)*tanh((u_L-u_R)*(x-ct)/(4*nu))` |
| 43 | `7dfb16a8` | `Row` | `Korteweg-de Vries (KdV) u_t + 6*u*u_x + u_xxx = 0` | `1-soliton: (c/2)*sech**2((sqrt(c)/2)*(x - c*t - x_0)); cnoidal waves & N-soliton Hirota tau-function` |
| 44 | `6e86cc47` | `Row` | `Sine-Gordon u_tt - u_xx + sin(u) = 0` | `kink/antikink: 4*atan(exp(+- (x - v*t)/sqrt(1 - v**2))); oscillating breather solution` |
| 45 | `34a8d95b` | `Row` | `Nonlinear Schrodinger (NLS) i*psi_t + psi_xx + 2*k*abs(psi)**2*psi = 0` | `focusing (k>0): bright sech soliton; defocusing (k<0): dark tanh soliton` |
| 46 | `1a78ea38` | `Row` | `Time-Dependent Schrodinger i*hbar*psi_t = H*psi` | `unitary propagator e**(-i*H*t/hbar); stationary eigenstates psi_n(x)*e**(-i*E_n*t/hbar)` |
| 47 | `098296de` | `Row` | `Incompressible Navier-Stokes u_t + (u.nabla)u = -nabla p/rho + nu*Delta u` | `exact special solutions: Poiseuille parabolic pipe, Couette shear, Taylor-Green decaying vortex, Lamb-Oseen` |
| 48 | `16b9ebbd` | `Row` | `Compressible Euler conservation laws U_t + F(U)_x = 0` | `Riemann problem self-similar waves: shocks, contact discontinuities, and rarefaction fans` |
| 49 | `0553a921` | `Row` | `Porous medium equation u_t = Delta(u**m) (m > 1)` | `Barenblatt-Pattle compactly supported self-similar solution (finite propagation speed)` |
| 50 | `9dcfaae3` | `Row` | `Minimal surface div(nabla u / sqrt(1 + abs(nabla u)**2)) = 0` | `exact special surfaces: plane, catenoid, helicoid, Scherk doubly periodic surface` |
| 51 | `d21460bf` | `Row` | `Monge-Ampere det(D**2 u) = f(x)` | `convex Alexandrov/viscosity solution; quadratic radial & Brenier optimal-transport map` |
| 52 | `73a7e936` | `Row` | `Allen-Cahn & Cahn-Hilliard phase-field PDEs` | `tanh diffuse interface profile; Ostwald ripening & spinodal decomposition` |
| 53 | `1a5e25c5` | `Row` | `Ricci Flow d_t g = -2 * Ric(g)` | `shrinking round sphere g(t) = (1 - 2*(n-1)*t)*g_0; Bryant & Hamilton cigar solitons` |


### Part P03 — CLASSIFICATION, WELL-POSEDNESS, CHARACTERISTICS AND BOUNDARY CONDITIONS  (leaves 54..141)


#### P03.C01 Classification Rules  (leaves 54..105, 52 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 54 | `a50fcd0c` | `Rule` | `PDE Order and Linearity` | `order = highest derivative; linear if unknown and its derivatives appear linearly; semilinear (nonlinear only in lower order), quasilinear (linear in highest derivatives), fully nonlinear otherwise` |
| 55 | `521d7a47` | `Rule` | `Homogeneous vs Inhomogeneous` | `L u = 0 vs L u = f; solutions of L u = 0 form a vector space (linear L)` |
| 56 | `a8687b5d` | `Rule` | `Principal Symbol` | `for L = sum_(abs(alpha) = m) a_alpha(x) D**alpha + lower, the principal symbol is sigma(x, xi) = sum a_alpha(x) (i*xi)**alpha` |
| 57 | `d47a3987` | `Rule` | `Characteristic Surface` | `surface phi = 0 is characteristic iff sigma(x, grad phi) = 0 (principal symbol vanishes on the conormal)` |
| 58 | `2d4a9799` | `Rule` | `Second-Order Discriminant` | `A*u_xx + B*u_xy + C*u_yy + l.o.t. = 0 is elliptic if B**2 - 4*A*C < 0, parabolic if = 0, hyperbolic if > 0` |
| 59 | `9a410925` | `Rule` | `Elliptic nD Classification` | `sum a_ij u_(x_i x_j) + l.o.t.: elliptic iff matrix (a_ij) definite; hyperbolic iff one eigenvalue sign differs from the rest (n - 1 same sign); parabolic iff some eigenvalue is zero` |
| 60 | `935a1196` | `Rule` | `Ultrahyperbolic` | `more than one positive and more than one negative eigenvalue of (a_ij); ill-posed for Cauchy data` |
| 61 | `e099ff32` | `Rule` | `Strict Hyperbolicity (Systems)` | `u_t + sum A_j(x, t) u_(x_j) = 0 hyperbolic iff sum xi_j A_j has real eigenvalues for all real xi; strictly if distinct; symmetric A_j gives symmetric hyperbolic` |
| 62 | `fa4b51a6` | `Rule` | `Characteristic Equations (2nd order 2D)` | `A*dy**2 - B*dx*dy + C*dx**2 = 0 gives dy/dx = (B +- sqrt(B**2 - 4*A*C))/(2*A)` |
| 63 | `ff508f90` | `Rule` | `Canonical Form Hyperbolic` | `xi = phi_1, eta = phi_2 (characteristic coordinates) gives u_(xi eta) + l.o.t. = 0; or u_(ss) - u_(tt) + l.o.t. = 0` |
| 64 | `a563de7e` | `Rule` | `Canonical Form Parabolic` | `one family of characteristics: u_(eta eta) + l.o.t. = 0` |
| 65 | `3d3bca99` | `Rule` | `Canonical Form Elliptic` | `xi = Re phi, eta = Im phi for complex characteristic phi gives u_(xi xi) + u_(eta eta) + l.o.t. = 0` |
| 66 | `39fcf2fe` | `Rule` | `Constant-Coefficient Reduction` | `u = e**(a*x + b*y)*v eliminates first-order terms in canonical forms` |
| 67 | `690821a4` | `Rule` | `Hadamard Well-Posedness` | `existence, uniqueness, and continuous dependence on data in a specified norm; ill-posed otherwise` |
| 68 | `cb19c865` | `Rule` | `Hadamard Ill-Posedness Example: Laplace u_xx + u_yy = 0, u(x,0) = 0, u_y(x,0) = sin(n*x)/n has u = sinh(n*y)*sin(n*x)/n**2, data` | `0 but solution blows up as n -> inf` |
| 69 | `04f644b9` | `Rule` | `Cauchy Problem` | `PDE with data u, normal derivatives on a noncharacteristic hypersurface; solvable (locally, analytic data) by Cauchy-Kovalevskaya` |
| 70 | `f3016784` | `Rule` | `Cauchy-Kovalevskaya Theorem` | `analytic coefficients, analytic data on a noncharacteristic analytic hypersurface => unique local analytic solution` |
| 71 | `7f3382bf` | `Rule` | `Holmgren Uniqueness Theorem` | `linear PDE with analytic coefficients: Cauchy problem has at most one solution (even in distributions) for noncharacteristic data` |
| 72 | `ad85e734` | `Rule` | `Lewy Example` | `the equation u_x + i*u_y - 2*i*(x + i*y)*u_t = f(t) has no local solution for f not analytic: smooth coefficients, no solvability` |
| 73 | `82e2a5c6` | `Rule` | `Cauchy Problem Types` | `Elliptic: boundary value (Dirichlet/Neumann) problems well-posed; Parabolic: initial-boundary value problem (forward time); Hyperbolic: initial value (Cauchy) problem with finite speed` |
| 74 | `38ee7e02` | `Rule` | `Dirichlet Condition` | `u = g on boundary` |
| 75 | `2a410802` | `Rule` | `Neumann Condition` | `du/dn = g on boundary (compatibility int_Omega f = int_(boundary) g for Poisson)` |
| 76 | `2844064c` | `Rule` | `Robin Condition` | `alpha*u + beta*du/dn = g on boundary` |
| 77 | `53d93069` | `Rule` | `Periodic Condition` | `u(x + L) = u(x), u_x(x + L) = u_x(x)` |
| 78 | `3355cafd` | `Rule` | `Mixed Condition` | `Dirichlet on part of boundary, Neumann on remainder` |
| 79 | `40686aae` | `Rule` | `Transmission / Interface Condition` | `continuity of u and of k*du/dn across an interface` |
| 80 | `8e34a387` | `Rule` | `Initial-Boundary Value Compatibility` | `data at corners must match at t = 0 for smoothness of solution` |
| 81 | `271552b0` | `Rule` | `Dirichlet-to-Neumann Map` | `Lambda g = du/dn\|_(boundary) where Delta u = 0, u = g; pseudodifferential operator of order 1` |
| 82 | `135cd9ce` | `Rule` | `Green's First Identity` | `int_Omega (v*Delta u + grad v . grad u) dx = int_(boundary) v*du/dn dS` |
| 83 | `14b658d8` | `Rule` | `Green's Second Identity` | `int_Omega (v*Delta u - u*Delta v) dx = int_(boundary) (v*du/dn - u*dv/dn) dS` |
| 84 | `a49c1909` | `Rule` | `Divergence Theorem` | `int_Omega div F dx = int_(boundary) F . n dS` |
| 85 | `3811f510` | `Rule` | `Mean Value Property` | `u harmonic => u(x) = average of u over any sphere (and ball) centered at x contained in the domain` |
| 86 | `3b22df56` | `Rule` | `Converse Mean Value` | `continuous u with the mean value property on all spheres is harmonic` |
| 87 | `e75cc066` | `Rule` | `Weyl's Lemma` | `a distribution (or L**1_loc function) with Delta u = 0 in the weak sense is a smooth harmonic function` |
| 88 | `5a35afa3` | `Rule` | `Quasilinear Characteristics` | `a*u_x + b*u_y = c with a, b, c depending on (x, y, u): characteristic ODEs dx/dt = a, dy/dt = b, du/dt = c` |
| 89 | `087ed653` | `Rule` | `Fully Nonlinear First Order (Charpit)` | `F(x, y, u, p, q) = 0: dx/dt = F_p, dy/dt = F_q, du/dt = p*F_p + q*F_q, dp/dt = -(F_x + p*F_u), dq/dt = -(F_y + q*F_u)` |
| 90 | `6d62a572` | `Rule` | `Complete Integral` | `two-parameter family u = phi(x, y, a, b) of solutions of first-order PDE; general integral by envelope of a one-parameter subfamily; singular integral by full envelope` |
| 91 | `99f56618` | `Rule` | `Lagrange-Charpit Compatibility` | `auxiliary equation G(x,y,u,p,q) = c compatible with F = 0 iff [F, G] = 0` |
| 92 | `ac16759f` | `Rule` | `Cauchy Data for First Order` | `data on a noncharacteristic curve: a*dy/ds - b*dx/ds != 0 gives local solution by characteristics` |
| 93 | `6a6d0d72` | `Rule` | `Method of Characteristics for Systems` | `strictly hyperbolic 2x2 system U_t + A(U) U_x = 0 has Riemann invariants constant along characteristics dx/dt = lambda_i` |
| 94 | `16610368` | `Rule` | `Riemann Invariants` | `scalar functions r_i(U) with grad r_i . A = lambda_i grad r_i: conserved along i-th characteristic` |
| 95 | `f3bb1707` | `Rule` | `Domain of Dependence (Hyperbolic)` | `value u(x, t) depends only on data in the backward characteristic cone (wave: ball of radius c*t)` |
| 96 | `defb8a32` | `Rule` | `Range of Influence` | `data at point x_0 affects only the forward cone abs(x - x_0) <= c*t` |
| 97 | `6986ee01` | `Rule` | `Duality` | `Distribution Solutions: u in D'(Omega) solves L u = f iff <u, L*phi> = <f, phi> for all test functions phi` |
| 98 | `1e1e028d` | `Rule` | `Hypoelliptic Operator` | `L u in C**inf => u in C**inf; elliptic and heat operators are hypoelliptic (Hormander condition), wave operator is not` |
| 99 | `f53479f9` | `Rule` | `Hormander Sum-of-Squares Theorem` | `X_0 + sum X_j**2 hypoelliptic if the X_j and iterated commutators span the tangent space` |
| 100 | `56581dd2` | `Rule` | `Fundamental Solution Definition` | `L E = delta; then u = E * f solves L u = f (compact support f)` |
| 101 | `35d5d52f` | `Rule` | `Malgrange-Ehrenpreis Theorem` | `every nonzero constant-coefficient linear PDE operator has a fundamental solution in D'` |
| 102 | `61cb6b08` | `Rule` | `Lewy-Mizohata` | `operators with non-analytic first-order terms may fail local solvability` |
| 103 | `b2e277b9` | `Rule` | `Superposition Principle` | `linear homogeneous PDE with homogeneous BC: sum c_n u_n and integral c(k) u_k dk are solutions` |
| 104 | `1750d9bf` | `Rule` | `Dimensional Analysis (Buckingham pi) for PDE` | `nondimensionalization reduces parameters; Reynolds, Peclet, Mach, Froude numbers as coefficients` |
| 105 | `fb562378` | `Rule` | `Scaling Invariance: u_t = u_xx invariant under (x, t)` | `(a*x, a**2*t); wave equation under (x, t) -> (a*x, a*t); similarity variable x/sqrt(t) or x/t` |


#### P03.C02 Classification Table  (leaves 106..141, 36 leaves)

| ord | key | kind | expression | type and canonical data |
|---:|:---|:---|:---|:---|
| | | | **Type by Discriminant** | |
| 106 | `2c21d1e2` | `Row` | `u_xx + u_yy = 0 (Laplace)` | `elliptic, B**2 - 4*A*C = -4 < 0` |
| 107 | `2d09d94f` | `Row` | `u_xx + u_yy = f (Poisson)` | `elliptic` |
| 108 | `1a414668` | `Row` | `u_xx + u_yy + k**2*u = 0 (Helmholtz)` | `elliptic; with k**2 > 0 not coercive (resonances)` |
| 109 | `2465c74f` | `Row` | `u_t = u_xx (heat)` | `parabolic, B**2 - 4*A*C = 0 (u_t first-order in time)` |
| 110 | `0ae7d249` | `Row` | `u_tt = c**2*u_xx (wave)` | `hyperbolic, discriminant 4*c**2 > 0` |
| 111 | `3bdf5157` | `Row` | `u_xy = 0` | `hyperbolic, general solution f(x) + g(y)` |
| 112 | `50743d39` | `Row` | `u_xx + 2*u_xy + u_yy = 0` | `parabolic; (d/dx + d/dy)**2 u = 0 => u = f(x - y) + x*g(x - y)` |
| 113 | `f34ec228` | `Row` | `u_xx - 2*u_xy - 3*u_yy = 0` | `hyperbolic, (d_x - 3*d_y)(d_x + d_y) u = 0 => u = F(x - y) + G(3*x + y)` |
| 114 | `0c59b97e` | `Row` | `u_xx + y*u_yy = 0` | `elliptic for y > 0, hyperbolic y < 0 (Tricomi type, mixed)` |
| 115 | `fc073fa0` | `Row` | `y*u_xx + u_yy = 0` | `Tricomi: elliptic y > 0, hyperbolic y < 0, degenerate parabolic y = 0` |
| 116 | `5b15e285` | `Row` | `u_xx - x*u_yy = 0` | `hyperbolic for x > 0, elliptic for x < 0` |
| 117 | `4b342bef` | `Row` | `u_xx + x*u_yy = 0` | `elliptic for x > 0, hyperbolic for x < 0` |
| 118 | `729420e3` | `Row` | `Keldysh equation x*u_xx + u_yy = 0` | `elliptic x > 0, hyperbolic x < 0` |
| 119 | `8d97d6e5` | `Row` | `Euler-Poisson-Darboux u_tt + (k/t)*u_t = c**2*Delta u` | `hyperbolic for t > 0 (singular at t = 0 for k != 0)` |
| 120 | `3b4da231` | `Row` | `Schrodinger i*u_t = -Delta u` | `dispersive (not classified; first order in t and complex)` |
| 121 | `10ae7e8f` | `Row` | `Biharmonic Delta**2 u = 0` | `elliptic of order 4` |
| 122 | `3397d5c8` | `Row` | `Beam / plate u_tt + Delta**2 u = 0` | `dispersive-type (no finite speed)` |
| 123 | `a784f1a7` | `Row` | `Kuramoto-Sivashinsky u_t + u*u_x + u_xx + u_xxxx = 0` | `parabolic fourth-order (anti-diffusive at low k)` |
| 124 | `bcd9900d` | `Row` | `Cahn-Hilliard u_t = Delta(f(u) - eps**2*Delta u)` | `parabolic fourth-order` |
| 125 | `6da1fb12` | `Row` | `Euler (fluids)` | `hyperbolic system (subsonic / supersonic: elliptic-hyperbolic mixed for steady flow)` |
| 126 | `ae76846e` | `Row` | `Stokes steady` | `elliptic system` |
| 127 | `7295874f` | `Row` | `Navier-Stokes incompressible` | `parabolic-elliptic (pressure constraint)` |
| 128 | `7d6faada` | `Row` | `Maxwell's equations` | `symmetric hyperbolic system` |
| 129 | `8e665bd2` | `Row` | `Elasticity (Navier-Cauchy) steady` | `elliptic system (strongly elliptic if mu > 0, 2*mu + lambda > 0)` |
| 130 | `c864592e` | `Row` | `Elastic waves` | `hyperbolic with P-wave speed sqrt((lambda + 2*mu)/rho), S-wave sqrt(mu/rho)` |
| 131 | `4c2d0e4c` | `Row` | `Hamilton-Jacobi u_t + H(grad u) = 0` | `first-order nonlinear, hyperbolic-type (characteristics)` |
| 132 | `1cf55cdd` | `Row` | `Monge-Ampere det D**2 u = f` | `elliptic when f > 0 and u convex` |
| 133 | `f28c1328` | `Row` | `p-Laplace div(abs(grad u)**(p-2)*grad u) = 0` | `degenerate (p > 2) or singular (p < 2) elliptic` |
| 134 | `1ae4647b` | `Row` | `Minimal surface` | `quasilinear elliptic` |
| 135 | `08a83ebd` | `Row` | `Eikonal abs(grad u) = n` | `first-order fully nonlinear` |
| 136 | `555111c0` | `Row` | `Burgers u_t + u*u_x = 0` | `first-order quasilinear hyperbolic` |
| | | | **Canonical Form Examples** | |
| 137 | `e8a2210e` | `Row` | `x**2*u_xx - y**2*u_yy = 0` | `hyperbolic: xi = x*y, eta = x/y gives mixed form u_(xi eta) + ... (x, y > 0)` |
| 138 | `40104802` | `Row` | `u_xx + 2*u_xy + 5*u_yy = 0` | `elliptic: characteristic y - (1 +- 2*i)*x = const; xi = y - x, eta = 2*x gives u_(xi xi) + u_(eta eta) = 0` |
| 139 | `17becc09` | `Row` | `u_xx + 4*u_xy + 4*u_yy = 0` | `parabolic: xi = 2*x - y, eta = x gives u_(eta eta) = 0` |
| 140 | `117e740b` | `Row` | `u_xx - u_yy = 0` | `hyperbolic: xi = x + y, eta = x - y gives u_(xi eta) = 0` |
| 141 | `ed83a6f6` | `Row` | `u_xx + 2*u_xy - 3*u_yy = 0` | `hyperbolic, (d_x - d_y)(d_x + 3*d_y) u = 0 => u = f(x + y) + g(3*x - y)` |


### Part P04 — CANONICAL EQUATIONS AND THEIR EXACT SOLUTIONS  (leaves 142..407)


#### P04.C01 Canonical Equation Rules  (leaves 142..196, 55 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 142 | `cf411a07` | `Rule` | `Laplace Equation` | `Delta u = 0; harmonic functions are real-analytic, satisfy mean value property, maximum principle` |
| 143 | `a3d0982a` | `Rule` | `Poisson Equation` | `Delta u = f; solution u = Phi * (-f) with Phi the fundamental solution (Delta Phi = delta)` |
| 144 | `06854808` | `Rule` | `Helmholtz Equation` | `Delta u + k**2*u = 0; time-harmonic waves` |
| 145 | `811d4f8f` | `Rule` | `Modified Helmholtz` | `Delta u - kappa**2*u = 0; screened Poisson / Yukawa` |
| 146 | `d6d20d49` | `Rule` | `Biharmonic Equation` | `Delta**2 u = 0; Airy stress functions and Stokes streamfunctions` |
| 147 | `ad152181` | `Rule` | `Heat (Diffusion) Equation` | `u_t = D*Delta u; irreversible, smoothing, infinite propagation speed` |
| 148 | `1ea1be62` | `Rule` | `Wave Equation` | `u_tt = c**2*Delta u; reversible, finite propagation speed c` |
| 149 | `fa4a57fe` | `Rule` | `Transport (Advection) Equation` | `u_t + b . grad u = 0; solution u(x, t) = g(x - b*t)` |
| 150 | `294b6464` | `Rule` | `Klein-Gordon` | `u_tt - c**2*Delta u + m**2*u = 0; dispersion w**2 = c**2*k**2 + m**2` |
| 151 | `97872d05` | `Rule` | `Telegraph Equation` | `u_tt + 2*a*u_t + b**2*u = c**2*u_xx; removes damping via u = e**(-a*t)*v: v_tt - c**2*v_xx + (b**2 - a**2)*v = 0` |
| 152 | `66c2005f` | `Rule` | `Schrodinger Equation` | `i*hbar*psi_t = -(hbar**2/(2*m))*Delta psi + V*psi; unitary evolution` |
| 153 | `c298c752` | `Rule` | `Dirac Equation` | `(i*gamma^mu*d_mu - m)*psi = 0 (natural units); first-order relativistic spinor equation, squares to Klein-Gordon` |
| 154 | `5f4ca638` | `Rule` | `Maxwell Equations` | `div E = rho/eps_0, div B = 0, curl E = -B_t, curl B = mu_0*J + mu_0*eps_0*E_t; each component satisfies the wave equation in vacuum with c = 1/sqrt(mu_0*eps_0)` |
| 155 | `3910742f` | `Rule` | `Burgers Equation` | `u_t + u*u_x = nu*u_xx; Cole-Hopf linearizes` |
| 156 | `f9b80522` | `Rule` | `KdV Equation` | `u_t + 6*u*u_x + u_xxx = 0; integrable soliton equation` |
| 157 | `6c26df41` | `Rule` | `mKdV Equation` | `u_t + 6*u**2*u_x + u_xxx = 0; focusing form u_t - 6*u**2*u_x + u_xxx = 0` |
| 158 | `e352c6ba` | `Rule` | `NLS Equation` | `i*psi_t + psi_xx + 2*abs(psi)**2*psi = 0 (focusing); integrable` |
| 159 | `9e620e54` | `Rule` | `Sine-Gordon Equation` | `u_tt - u_xx + sin(u) = 0; integrable` |
| 160 | `1cdad122` | `Rule` | `Fisher-KPP Equation` | `u_t = D*u_xx + r*u*(1 - u); minimal wave speed 2*sqrt(r*D)` |
| 161 | `5db778d6` | `Rule` | `Allen-Cahn Equation` | `u_t = eps**2*Delta u + u - u**3; L**2 gradient flow of Ginzburg-Landau energy` |
| 162 | `7edce00b` | `Rule` | `Cahn-Hilliard Equation` | `u_t = Delta(u**3 - u - eps**2*Delta u); H**(-1) gradient flow; mass conserved` |
| 163 | `af5b3ad5` | `Rule` | `Swift-Hohenberg Equation` | `u_t = r*u - (1 + Delta)**2*u - u**3; pattern formation near k = 1` |
| 164 | `eaf9d7ff` | `Rule` | `Complex Ginzburg-Landau` | `A_t = A + (1 + i*alpha)*A_xx - (1 + i*beta)*abs(A)**2*A; Benjamin-Feir unstable if 1 + alpha*beta < 0` |
| 165 | `b436f032` | `Rule` | `Porous Medium Equation` | `u_t = Delta(u**m), m > 1; finite speed of propagation, free boundary` |
| 166 | `872ed60c` | `Rule` | `p-Laplacian Evolution` | `u_t = div(abs(grad u)**(p-2)*grad u); p = 2 heat equation` |
| 167 | `42d7529a` | `Rule` | `Eikonal Equation` | `abs(grad u) = n(x); distance function for n = 1` |
| 168 | `110e0480` | `Rule` | `Hamilton-Jacobi Equation` | `u_t + H(x, grad u) = 0; viscosity solutions` |
| 169 | `0ff7dbba` | `Rule` | `Monge-Ampere Equation` | `det(D**2 u) = f; optimal transport` |
| 170 | `812bb14f` | `Rule` | `Stokes Equations` | `-nu*Delta u + grad p = f, div u = 0` |
| 171 | `2aa52a4f` | `Rule` | `Euler Equations (Incompressible)` | `u_t + (u . grad)u + grad p = 0, div u = 0` |
| 172 | `14c2821f` | `Rule` | `Navier-Stokes Equations` | `u_t + (u . grad)u + grad p = nu*Delta u + f, div u = 0` |
| 173 | `dd4c37dd` | `Rule` | `Navier-Cauchy (Linear Elasticity)` | `mu*Delta u + (lambda + mu)*grad(div u) + f = rho*u_tt` |
| 174 | `7aa254f8` | `Rule` | `Boltzmann Equation` | `f_t + v . grad_x f + F/m . grad_v f = Q(f, f); H-theorem, Maxwellian equilibria` |
| 175 | `31a1e2b4` | `Rule` | `Vlasov Equation` | `f_t + v . grad_x f + (q/m)*(E + v x B) . grad_v f = 0; collisionless plasma, coupled to Poisson/Maxwell` |
| 176 | `11062a2c` | `Rule` | `Landau Equation` | `f_t = div_v int A(v - v_*)*(f_* grad_v f - f grad_v* f_*) dv_*, A(z) = abs(z)**(gamma + 2)*(I - z (x) z/abs(z)**2); grazing limit of Boltzmann` |
| 177 | `f2152972` | `Rule` | `Liouville Equation (Phase Space)` | `rho_t + {rho, H} = 0; density transported by Hamiltonian flow` |
| 178 | `9676d847` | `Rule` | `Einstein Field Equations` | `G_(mu nu) + Lambda*g_(mu nu) = 8*pi*G*T_(mu nu)/c**4; quasilinear hyperbolic in harmonic gauge` |
| 179 | `475a91d5` | `Rule` | `Yang-Mills Equations` | `D_mu F^(mu nu) = 0 with F = dA + A ^ A; hyperbolic in Lorenz gauge, conformally invariant in 4D` |
| 180 | `574b0242` | `Rule` | `Black-Scholes Equation` | `V_t + (1/2)*sigma**2*S**2*V_SS + r*S*V_S - r*V = 0` |
| 181 | `147e79cc` | `Rule` | `Fokker-Planck / Kolmogorov Forward` | `p_t = -div(b*p) + (1/2)*sum_(ij) d_ij(a_ij*p)` |
| 182 | `e05ae667` | `Rule` | `Kolmogorov Backward` | `u_t + b . grad u + (1/2)*a : D**2 u = 0` |
| 183 | `033d9265` | `Rule` | `Korteweg-de Vries-Burgers` | `u_t + u*u_x = nu*u_xx - delta*u_xxx; shock-soliton transition` |
| 184 | `b825bc36` | `Rule` | `Kuramoto-Sivashinsky` | `u_t + u*u_x + u_xx + u_xxxx = 0; spatio-temporal chaos` |
| 185 | `ef2415c0` | `Rule` | `Kadomtsev-Petviashvili (KP)` | `(u_t + 6*u*u_x + u_xxx)_x + 3*sigma**2*u_yy = 0 (KP-I: sigma**2 = -1, KP-II: sigma**2 = +1)` |
| 186 | `029656ea` | `Rule` | `Benjamin-Ono` | `u_t + u*u_x + H(u_xx) = 0 (H Hilbert transform); algebraic solitons` |
| 187 | `8a38ce65` | `Rule` | `Camassa-Holm` | `u_t - u_xxt + 3*u*u_x = 2*u_x*u_xx + u*u_xxx; peakon u = c*e**(-abs(x - c*t))` |
| 188 | `48b91267` | `Rule` | `Boussinesq (Good)` | `u_tt - u_xx + u_xxxx = (u**2)_xx; dispersion w**2 = k**2 + k**4 (well-posed)` |
| 189 | `8a3bc611` | `Rule` | `Gross-Pitaevskii` | `i*psi_t = -(1/2)*Delta psi + V*psi + g*abs(psi)**2*psi` |
| 190 | `34ab4aab` | `Rule` | `Hartree and Schrodinger-Poisson` | `i*psi_t = -Delta psi + (K * abs(psi)**2)*psi` |
| 191 | `ccebab01` | `Rule` | `Thin-Film Equation` | `u_t + (u**n*u_xxx)_x = 0 (n = 3 lubrication); fourth-order degenerate parabolic, conserves mass` |
| 192 | `0f977bd2` | `Rule` | `Liouville Equation (PDE)` | `Delta u = e**u; solutions u = ln(8*abs(f')**2/(1 - abs(f)**2)**2)-type in 2D, f holomorphic (Liouville's general solution)` |
| 193 | `786ebf35` | `Rule` | `Maxwell-Vlasov, Euler-Poisson, Vlasov-Poisson` | `coupled kinetic-field systems` |
| 194 | `d55d50af` | `Rule` | `Boltzmann Collision Invariants` | `mass, momentum, energy; entropy H = int f ln f` |
| 195 | `ea71e2e3` | `Rule` | `Chapman-Enskog` | `Navier-Stokes from Boltzmann at small Knudsen number` |
| 196 | `ddbff7eb` | `Rule` | `Prandtl Boundary Layer` | `u*u_x + v*u_y = U*U' + nu*u_yy, u_x + v_y = 0; Blasius similarity solution` |


#### P04.C02 Exact Solutions Table  (leaves 197..220, 24 leaves)

| ord | key | kind | expression | closed-form solutions |
|---:|:---|:---|:---|:---|
| | | | **Transport and First-Order** | |
| 197 | `0790933f` | `Row` | `u_t + c*u_x = 0, u(x, 0) = g(x)` | `u = g(x - c*t)` |
| 198 | `e764c65f` | `Row` | `u_t + c*u_x = f(x, t)` | `u = g(x - c*t) + int_0^t f(x - c*(t - s), s) ds` |
| 199 | `9c80b33f` | `Row` | `u_t + c*u_x + a*u = 0` | `u = g(x - c*t)*e**(-a*t)` |
| 200 | `65248941` | `Row` | `u_t + a(x)*u_x = 0` | `characteristics dx/dt = a(x); u constant along them` |
| 201 | `c8dfdf9b` | `Row` | `u_t + x*u_x = 0` | `u = g(x*e**(-t))` |
| 202 | `ab0a7d77` | `Row` | `u_t + t*u_x = 0` | `u = g(x - t**2/2)` |
| 203 | `358b1086` | `Row` | `x*u_x + y*u_y = n*u` | `u = r**n*f(theta) homogeneous of degree n (Euler's theorem)` |
| 204 | `29560a53` | `Row` | `y*u_x - x*u_y = 0` | `u = f(x**2 + y**2) (rotation invariants)` |
| 205 | `2471b4e2` | `Row` | `u_x + u_y = 0` | `u = f(x - y)` |
| 206 | `c057d67f` | `Row` | `a*u_x + b*u_y = 0` | `u = f(b*x - a*y)` |
| 207 | `e1714b69` | `Row` | `u_x + u_y = u` | `u = e**x*f(x - y)` |
| 208 | `813dfb0c` | `Row` | `u_x + 2*x*u_y = 0` | `u = f(y - x**2)` |
| 209 | `c797c5bb` | `Row` | `x*u_x - y*u_y = 0` | `u = f(x*y)` |
| 210 | `0cfd5f15` | `Row` | `u_t + c*u_x = u**2` | `u = g(x - c*t)/(1 - t*g(x - c*t)) (blows up at t = 1/g)` |
| 211 | `44e8dd34` | `Row` | `u*u_x + u_y = 0 (Burgers)` | `implicit u = g(x - u*y)` |
| 212 | `6b7d6cc1` | `Row` | `u_t + u*u_x = 0, g(x) = x` | `u = x/(1 + t)` |
| 213 | `0263ea95` | `Row` | `u_t + u*u_x = 0, g = -x` | `u = -x/(1 - t), blow-up at t = 1 (gradient catastrophe)` |
| 214 | `7b66994e` | `Row` | `u_t + u*u_x = 0, step u_L > u_R` | `shock at x = (u_L + u_R)*t/2` |
| 215 | `53d6eb8e` | `Row` | `u_t + u*u_x = 0, u_L < u_R` | `rarefaction: u = u_L (x < u_L*t), x/t (u_L*t < x < u_R*t), u_R (x > u_R*t)` |
| 216 | `e7610fe9` | `Row` | `Eikonal abs(u_x) = 1 on (0, 1), u(0) = u(1) = 0` | `viscosity solution u = min(x, 1 - x) (distance to boundary)` |
| 217 | `62724525` | `Row` | `u_x**2 + u_y**2 = 1` | `complete integral u = a*x + sqrt(1 - a**2)*y + b; solution u = distance to a curve` |
| 218 | `fedacfa2` | `Row` | `u_t + u_x**2/2 = 0 (Hamilton-Jacobi)` | `Hopf-Lax: u = min_y (g(y) + (x - y)**2/(2*t))` |
| 219 | `3f3b0fa6` | `Row` | `u_t + abs(u_x) = 0` | `u(x,t) = min over abs(y - x) <= t of g(y)` |
| 220 | `a7ce7d67` | `Row` | `u = x*u_x + y*u_y + f(u_x, u_y) (Clairaut)` | `complete integral u = a*x + b*y + f(a, b)` |


#### P04.C03 Elliptic and Potential Theory Table  (leaves 221..278, 58 leaves)

| ord | key | kind | expression | solution / formula |
|---:|:---|:---|:---|:---|
| | | | **Fundamental Solutions of the Laplacian** | |
| 221 | `d465c2a8` | `Row` | `1D: u'' = delta` | `E(x) = abs(x)/2` |
| 222 | `06837c11` | `Row` | `2D: Delta u = delta` | `E(x) = (1/(2*pi))*ln(abs(x))` |
| 223 | `26419ff2` | `Row` | `3D: Delta u = delta` | `E(x) = -1/(4*pi*abs(x))` |
| 224 | `d10263a8` | `Row` | `nD (n >= 3): Delta u = delta` | `E(x) = -1/(n*(n - 2)*omega_n*abs(x)**(n-2)), omega_n = volume of unit n-ball` |
| 225 | `0b308264` | `Row` | `Newtonian potential` | `u = E * f solves Delta u = f for f in C_c**2 (or Holder) on R**n` |
| 226 | `227b8b9b` | `Row` | `Surface area of unit sphere` | `area(S**(n-1)) = 2*pi**(n/2)/Gamma(n/2): S**1: 2*pi, S**2: 4*pi, S**3: 2*pi**2` |
| | | | **Fundamental Solutions of Related Operators** | |
| 227 | `dfa82901` | `Row` | `Helmholtz (d_x**2 + k**2) 1D outgoing` | `G = -i*e**(i*k*abs(x))/(2*k) solves G'' + k**2*G = delta` |
| 228 | `651cdfb4` | `Row` | `Helmholtz 2D` | `G = (i/4)*H_0^(1)(k*abs(x)) solves (Delta + k**2)G = -delta` |
| 229 | `0b1e909d` | `Row` | `Helmholtz 3D` | `G = e**(i*k*abs(x))/(4*pi*abs(x)) solves (Delta + k**2)G = -delta` |
| 230 | `c9e99863` | `Row` | `Modified Helmholtz (Delta - m**2) 1D` | `G = -e**(-m*abs(x))/(2*m)` |
| 231 | `d68024f9` | `Row` | `Modified Helmholtz 2D` | `G = -K_0(m*abs(x))/(2*pi)` |
| 232 | `d511dc35` | `Row` | `Modified Helmholtz 3D (Yukawa)` | `G = -e**(-m*abs(x))/(4*pi*abs(x))` |
| 233 | `c3bf993e` | `Row` | `Biharmonic Delta**2 1D` | `E = abs(x)**3/12` |
| 234 | `b181e24d` | `Row` | `Biharmonic 2D` | `E = abs(x)**2*ln(abs(x))/(8*pi)` |
| 235 | `8b7f67e4` | `Row` | `Biharmonic 3D` | `E = -abs(x)/(8*pi)` |
| 236 | `49a3c865` | `Row` | `Poly-harmonic Delta**k in R**n (n odd or n > 2k)` | `E proportional to abs(x)**(2*k - n); even n <= 2k: abs(x)**(2*k - n)*ln abs(x)` |
| 237 | `187dbd2e` | `Row` | `Cauchy-Riemann operator d/d(zbar)` | `E = 1/(pi*z)` |
| 238 | `e5751741` | `Row` | `Laplace in half-space Green's function` | `G(x, y) = E(x - y) - E(x - y*), y* reflection of y across the boundary plane` |
| | | | **Disk, Ball, Half-Space** | |
| 239 | `25428752` | `Row` | `Poisson kernel unit disk` | `P(r, theta - phi) = (1 - r**2)/(1 - 2*r*cos(theta - phi) + r**2); u = (1/(2*pi)) int P(r, theta - phi)*g(phi) d phi` |
| 240 | `8ff7e9c5` | `Row` | `Poisson integral on disk radius a` | `u(r, theta) = (1/(2*pi)) int_0^(2*pi) (a**2 - r**2)/(a**2 - 2*a*r*cos(theta - phi) + r**2)*g(phi) d phi` |
| 241 | `97c9d22a` | `Row` | `Disk series solution` | `u = a_0/2 + sum_(n>=1) (r/a)**n*(a_n*cos(n*theta) + b_n*sin(n*theta)), Fourier coefficients of g` |
| 242 | `0f6f057a` | `Row` | `Exterior disk` | `u = a_0/2 + sum (a/r)**n*(a_n*cos(n*theta) + b_n*sin(n*theta)) bounded as r -> inf` |
| 243 | `bdc8419b` | `Row` | `Poisson kernel ball in R**n` | `K(x, y) = (R**2 - abs(x)**2)/(n*omega_n*R*abs(x - y)**n), u(x) = int_(abs(y)=R) K*g dS` |
| 244 | `921303f9` | `Row` | `Poisson kernel half-space R**n_+` | `K(x, y) = 2*x_n/(n*omega_n*abs(x - y)**n); in 2D half-plane: y/(pi*(x**2 + y**2))` |
| 245 | `043a99b3` | `Row` | `Half-plane Dirichlet` | `u(x, y) = (y/pi) int g(s)/((x - s)**2 + y**2) ds` |
| 246 | `a6e3dfd0` | `Row` | `Harnack Inequality` | `u >= 0 harmonic in B_R(x_0): (R - r)/(R + r)**(n-1)*R**(n-2)*u(x_0) <= u(x) <= R**(n-2)*(R + r)/(R - r)**(n-1)*u(x_0), r = abs(x - x_0) < R; disk: (R - r)/(R + r)*u(0) <= u <= (R + r)/(R - r)*u(0)` |
| 247 | `127f25d2` | `Row` | `Liouville Theorem` | `bounded (or one-sided bounded) harmonic functions on R**n are constant` |
| 248 | `bb39ed3c` | `Row` | `Harmonic gradient estimate` | `abs(grad u(x_0)) <= (n/R)*sup_(B_R(x_0)) abs(u) for harmonic u (higher derivatives: Cauchy-type bounds)` |
| 249 | `87b2e10a` | `Row` | `Bocher Theorem` | `u >= 0 harmonic in a punctured ball: u = a*abs(x)**(2 - n) + h (n >= 3; a*ln(1/abs(x)) + h in 2D), a >= 0, h harmonic in the whole ball` |
| 250 | `dc88e440` | `Row` | `Kelvin Transform` | `u*(x) = abs(x)**(2 - n)*u(x/abs(x)**2) harmonic if u is harmonic (inversion in unit sphere)` |
| 251 | `cc8ce6ba` | `Row` | `Hopf Lemma` | `u subharmonic, attains strict boundary max at x_0 with interior sphere => du/dn(x_0) > 0` |
| 252 | `dfc26e40` | `Row` | `Strong Maximum Principle` | `u harmonic (subharmonic) on connected Omega attaining interior max => constant` |
| 253 | `c024124f` | `Row` | `Weak Maximum Principle` | `Delta u >= 0 on bounded Omega => max_closure u = max_boundary u` |
| 254 | `889e6fb8` | `Row` | `Comparison Principle` | `Delta u <= Delta v in Omega, u >= v on boundary => u >= v inside` |
| 255 | `b58691c6` | `Row` | `Uniqueness for Dirichlet` | `difference of two solutions is harmonic with zero boundary values => zero (maximum principle or energy)` |
| 256 | `64e82f6e` | `Row` | `Energy Uniqueness (Neumann)` | `Dirichlet/Neumann energy int abs(grad w)**2 = 0 => w constant; Neumann unique up to constants` |
| 257 | `ed5d87d3` | `Row` | `Dirichlet Principle` | `u minimizes (1/2) int abs(grad v)**2 - int f*v over v with v = g on the boundary iff -Delta u = f` |
| 258 | `22a9e7b0` | `Row` | `Perron's Method` | `u(x) = sup of subharmonic functions below boundary data g; harmonic; attains g at regular boundary points` |
| 259 | `af3811d0` | `Row` | `Wiener Criterion` | `boundary point regular iff sum 2**(k*(n-2))*cap(B(x_0, 2**(-k)) minus Omega) diverges` |
| 260 | `2dbe94e1` | `Row` | `Exterior Cone Condition` | `boundary point satisfying exterior cone (or sphere) condition is regular for the Dirichlet problem` |
| 261 | `762bad6e` | `Row` | `Layer Potentials: single layer` | `S phi(x) = int_(boundary) E(x - y)*phi(y) dS_y; continuous across the boundary, normal derivative jumps by phi` |
| 262 | `642ea7a1` | `Row` | `Layer Potentials: double layer` | `D phi(x) = int_(boundary) dE(x - y)/dn_y*phi(y) dS_y; jumps by phi across the boundary; interior/exterior limits (+-1/2 I + K)phi (sign convention dependent)` |
| 263 | `a715ad4e` | `Row` | `Dirichlet Problem via Double Layer` | `u = D phi with (1/2 I + K) phi = g (sign convention dependent): Fredholm second kind, uniquely solvable for C**2 boundaries` |
| 264 | `c8405f69` | `Row` | `Neumann Problem via Single Layer` | `u = S phi with (-1/2 I + K*) phi = h (sign convention dependent); solvable iff int h = 0` |
| 265 | `ad596e6a` | `Row` | `Conformal Invariance 2D` | `Dirichlet problem transports under holomorphic maps: u o f harmonic if u harmonic and f holomorphic` |
| 266 | `3f1ad041` | `Row` | `Dirichlet Problem on Annulus` | `u = A + B*ln r + sum (c_n*r**n + d_n*r**(-n))*(cos n*theta, sin n*theta)` |
| 267 | `7ac9aa23` | `Row` | `Rectangle Dirichlet problem 0 < x < a, 0 < y < b` | `u = sum_n c_n*sin(n*pi*x/a)*sinh(n*pi*y/a), c_n = (2/(a*sinh(n*pi*b/a)))*int_0^a g(x)*sin(n*pi*x/a) dx for u(x, b) = g, others 0` |
| 268 | `eed2710c` | `Row` | `Strip 0 < y < pi, u(x, 0) = f, u(x, pi) = 0` | `Fourier transform: u^(k, y) = f^(k)*sinh(k*(pi - y))/sinh(k*pi); Poisson kernel (1/(2*pi))*sin(y)/(cosh(x) - cos(y))` |
| 269 | `08c7e81d` | `Row` | `Poisson on Disk with Green's function` | `G(x, y) = (1/(2*pi))*(ln abs(x - y) - ln(abs(y)*abs(x - y*))), y* = y/abs(y)**2` |
| 270 | `899a750f` | `Row` | `Torsion Function of Disk` | `u = (a**2 - r**2)/4 solves Delta u = -1, u = 0 at r = a` |
| 271 | `3c23afbf` | `Row` | `Eigenfunction Expansion Solution` | `-Delta u = f in Omega, u = 0: u = sum <f, phi_n>/lambda_n*phi_n` |
| 272 | `ae87648a` | `Row` | `Harmonic Measure` | `omega(x, A) = int_A K(x, y) dS_y on a ball; probability that Brownian motion from x exits through A` |
| 273 | `bc901fda` | `Row` | `Brownian Motion Representation` | `u(x) = E_x[g(B_tau)] solves Delta u = 0, u = g on boundary (Kakutani)` |
| 274 | `0712b10a` | `Row` | `Pizzetti Formula` | `average of analytic u over the sphere S_r(x) = sum_(k>=0) r**(2*k)/(2**k*k!*n*(n + 2)*...*(n + 2*k - 2))*Delta**k u(x)` |
| 275 | `fa658d3f` | `Row` | `Spherical Harmonics Decomposition` | `Delta = d_r**2 + (n-1)/r d_r + Delta_S/r**2; harmonic polynomials homogeneous degree l in R**3: r**l*Y_l^m with eigenvalue -l*(l + 1) of Delta_S` |
| 276 | `c972385f` | `Row` | `Exterior Laplace in 3D multipole expansion` | `u(x) = sum_(l,m) c_lm*Y_l^m(theta,phi)/r**(l+1)` |
| 277 | `0dd73c87` | `Row` | `Poisson's Formula (Sphere, 3D)` | `u(r,theta,phi) = (R**2 - r**2)/(4*pi*R) int g/(R**2 - 2*R*r*cos(gamma) + r**2)**(3/2) dS` |
| 278 | `e0fa7f50` | `Row` | `Legendre generating expansion for point source` | `1/abs(x - y) = sum_l r_<**l/r_>**(l+1)*P_l(cos gamma)` |


#### P04.C04 Parabolic Equation Table  (leaves 279..359, 81 leaves)

| ord | key | kind | expression | solution / formula |
|---:|:---|:---|:---|:---|
| | | | **Heat Kernel and Whole-Space Problems** | |
| 279 | `fa5130d3` | `Row` | `1D heat kernel` | `Phi(x, t) = (4*pi*D*t)**(-1/2)*e**(-x**2/(4*D*t)), t > 0; int Phi dx = 1` |
| 280 | `6aa29938` | `Row` | `nD heat kernel` | `Phi(x, t) = (4*pi*D*t)**(-n/2)*e**(-abs(x)**2/(4*D*t))` |
| 281 | `b9f1e352` | `Row` | `Cauchy problem u_t = D*u_xx, u(x, 0) = g` | `u = int Phi(x - y, t)*g(y) dy; smooth for t > 0 even for rough g` |
| 282 | `21a911df` | `Row` | `Inhomogeneous heat equation` | `u(x, t) = int_0^t int Phi(x - y, t - s)*f(y, s) dy ds (Duhamel)` |
| 283 | `1f956ac0` | `Row` | `Heat equation Fourier solution` | `u^(k, t) = g^(k)*e**(-D*k**2*t)` |
| 284 | `47ea7117` | `Row` | `Heat kernel semigroup` | `Phi(., t) * Phi(., s) = Phi(., t + s); T(t) = e**(t*D*Delta) contraction on L**p, 1 <= p <= inf` |
| 285 | `e93e8be7` | `Row` | `Heat kernel moments` | `int x**2*Phi dx = 2*D*t; int x**4*Phi dx = 12*D**2*t**2` |
| 286 | `5a4c894d` | `Row` | `Step initial data` | `u = (1/2)*(u_L + u_R) + ((u_R - u_L)/2)*erf(x/sqrt(4*D*t))` |
| 287 | `d99b1f17` | `Row` | `Delta initial data` | `u = Phi(x, t)` |
| 288 | `c9944d1d` | `Row` | `Gaussian initial data u_0 = e**(-x**2/(2*s**2))` | `u = s/sqrt(s**2 + 2*D*t)*e**(-x**2/(2*(s**2 + 2*D*t)))` |
| 289 | `e3b74f34` | `Row` | `Initial data cos(k*x)` | `u = e**(-D*k**2*t)*cos(k*x)` |
| 290 | `2a555dc1` | `Row` | `Initial data x**2` | `u = x**2 + 2*D*t` |
| 291 | `518784d0` | `Row` | `Polynomial solutions of heat equation` | `1, x, x**2 + 2*D*t, x**3 + 6*D*t*x, x**4 + 12*D*t*x**2 + 12*D**2*t**2 (heat polynomials)` |
| 292 | `39279ef2` | `Row` | `Appell transform (D = 1)` | `if u(x, t) solves u_t = u_xx then t**(-1/2)*e**(-x**2/(4*t))*u(x/t, -1/t) solves it too (t > 0)` |
| 293 | `94b0ed52` | `Row` | `Similarity solution (error function)` | `u = F(x/sqrt(4*D*t)), F'' + 2*eta*F' = 0 => F = A + B*erf(eta)` |
| 294 | `ce7079ee` | `Row` | `Half-line Dirichlet u(0, t) = 0` | `u = int_0^inf (Phi(x - y, t) - Phi(x + y, t))*g(y) dy (method of images, odd extension)` |
| 295 | `e25251cf` | `Row` | `Half-line Neumann u_x(0, t) = 0` | `u = int_0^inf (Phi(x - y, t) + Phi(x + y, t))*g(y) dy (even extension)` |
| 296 | `a84bb3ee` | `Row` | `Half-line constant boundary u(0, t) = T_0, u(x,0) = 0` | `u = T_0*erfc(x/sqrt(4*D*t))` |
| 297 | `18d2dbab` | `Row` | `Half-line flux boundary -k*u_x(0, t) = q` | `u(0, t) = 2*q*sqrt(D*t/pi)/k; u = (2*q*sqrt(D*t)/k)*(ierfc(x/sqrt(4*D*t)))` |
| 298 | `e66f37f8` | `Row` | `Stefan problem (one-phase, melting)` | `interface s(t) = 2*lambda*sqrt(D*t) with transcendental equation lambda*e**(lambda**2)*erf(lambda) = St/sqrt(pi)` |
| 299 | `88a348f7` | `Row` | `Heat equation with decay u_t = D*u_xx - a*u` | `u = e**(-a*t)*(Phi * g)` |
| 300 | `3222a60e` | `Row` | `Heat with drift u_t = D*u_xx - v*u_x` | `u = (Phi * g)(x - v*t, t) (Galilean shift)` |
| 301 | `64cfa439` | `Row` | `Advection-diffusion with reaction` | `u_t + v*u_x = D*u_xx - a*u: u = e**(-a*t)*(Phi * g)(x - v*t, t)` |
| 302 | `86ecbc5a` | `Row` | `Ornstein-Uhlenbeck PDE p_t = (x*p)_x + D*p_xx` | `stationary p_* = sqrt(1/(2*pi*D))*e**(-x**2/(2*D)); transient Gaussian with mean m*e**(-t), variance D*(1 - e**(-2*t))` |
| 303 | `06eef792` | `Row` | `Backward heat equation u_t = -u_xx` | `ill-posed (amplification e**(k**2*t)); needs regularization` |
| | | | **Bounded Domains and Eigenfunction Solutions** | |
| 304 | `4f35b3ce` | `Row` | `Rod [0, L], u(0) = u(L) = 0` | `u = sum_n b_n*sin(n*pi*x/L)*e**(-D*(n*pi/L)**2*t), b_n = (2/L)*int_0^L g*sin(n*pi*x/L) dx` |
| 305 | `5695b926` | `Row` | `Rod, insulated ends u_x = 0` | `u = a_0/2 + sum a_n*cos(n*pi*x/L)*e**(-D*(n*pi/L)**2*t)` |
| 306 | `a92a8e00` | `Row` | `Rod, mixed u(0) = 0, u_x(L) = 0` | `modes sin((n + 1/2)*pi*x/L), e**(-D*((n + 1/2)*pi/L)**2*t)` |
| 307 | `59647673` | `Row` | `Ring (periodic)` | `u = a_0/2 + sum (a_n*cos(2*pi*n*x/L) + b_n*sin(2*pi*n*x/L))*e**(-D*(2*pi*n/L)**2*t)` |
| 308 | `2cf96cd7` | `Row` | `Rod with fixed end temperatures u(0) = A, u(L) = B` | `u = A + (B - A)*x/L + transient sum with zero BC` |
| 309 | `be009c0f` | `Row` | `Rod with source f(x) (steady)` | `u_xx = -f/D, then transient decay with zero BC` |
| 310 | `30555d07` | `Row` | `Long-time asymptotics` | `u ~ b_1*sin(pi*x/L)*e**(-D*(pi/L)**2*t); decay rate = first Dirichlet eigenvalue` |
| 311 | `8d7c7fd6` | `Row` | `Disk (radial) u_t = D*(u_rr + u_r/r), u(a) = 0` | `u = sum c_k*J_0(j_(0,k)*r/a)*e**(-D*(j_(0,k)/a)**2*t), c_k = 2/(a**2*J_1(j_(0,k))**2) int_0^a g*J_0(j_(0,k) r/a) r dr` |
| 312 | `8d8252e7` | `Row` | `Ball (radial) 3D u_t = D*(u_rr + 2*u_r/r), u(a) = 0` | `u = (1/r) sum b_n*sin(n*pi*r/a)*e**(-D*(n*pi/a)**2*t)` |
| 313 | `21a2950b` | `Row` | `Cylinder (radial and axial)` | `u = J_0(alpha_m*r/a)*sin(n*pi*z/L)*e**(-D*(alpha_m**2/a**2 + n**2*pi**2/L**2)*t)` |
| 314 | `a7291799` | `Row` | `Rectangle [0,a]x[0,b] Dirichlet` | `u = sum b_mn*sin(m*pi*x/a)*sin(n*pi*y/b)*e**(-D*pi**2*(m**2/a**2 + n**2/b**2)*t)` |
| 315 | `28d50abb` | `Row` | `Product Solution` | `solutions of separable BC domains are products of 1D solutions: u(x,y,t) = u_1(x,t)*u_2(y,t)` |
| 316 | `c285d632` | `Row` | `Heat content decay` | `int u dx conserved with Neumann BC; decays with Dirichlet BC` |
| 317 | `fb1a8015` | `Row` | `Second Law / Entropy` | `d/dt int u*ln u = -int abs(grad u)**2/u <= 0 (u > 0, no flux)` |
| 318 | `7783bbe7` | `Row` | `Energy Estimate` | `d/dt int u**2 = -2*D*int abs(grad u)**2; norm(u(t))_2 <= norm(g)_2*e**(-D*lambda_1*t)` |
| 319 | `45c851ef` | `Row` | `Maximum Principle (Parabolic)` | `u_t - D*Delta u <= 0 in Omega_T => max over closure attained on parabolic boundary (bottom and sides)` |
| 320 | `65c9f916` | `Row` | `Strong Maximum Principle (Parabolic)` | `interior maximum at (x_0, t_0) implies u constant on Omega x [0, t_0] (connected Omega)` |
| 321 | `51002241` | `Row` | `Li-Yau Inequality` | `positive solution of heat equation on complete manifold Ric >= 0: abs(grad u)**2/u**2 - u_t/u <= n/(2*t)` |
| 322 | `fc682f77` | `Row` | `Gaussian Bounds` | `heat kernel on manifolds with Ric >= 0: c*V(x, sqrt(t))**(-1)*e**(-C*d**2/t) <= p_t(x, y) <= C*V(x, sqrt(t))**(-1)*e**(-c*d**2/t)` |
| 323 | `75bd4074` | `Row` | `Nash Inequality` | `norm(u)_2**(2 + 4/n) <= C*norm(grad u)_2**2*norm(u)_1**(4/n) gives L**1 -> L**inf decay t**(-n/2)` |
| 324 | `ce63a2f0` | `Row` | `Aronson Estimates` | `fundamental solution of divergence-form parabolic equations with bounded measurable coefficients has two-sided Gaussian bounds` |
| 325 | `7b4d1bc5` | `Row` | `De Giorgi-Nash-Moser Theorem` | `weak solutions of divergence-form uniformly elliptic/parabolic equations with measurable coefficients are Holder continuous and satisfy Harnack` |
| 326 | `57d699ae` | `Row` | `Black-Scholes Reduction to Heat` | `S = K*e**x, tau = (T - t)*sigma**2/2, V = K*e**(alpha*x + beta*tau)*u gives u_tau = u_xx with alpha = -(k - 1)/2, beta = -(k + 1)**2/4, k = 2*r/sigma**2` |
| 327 | `3fc85d15` | `Row` | `Black-Scholes European Call` | `C = S*N(d_1) - K*e**(-r*(T - t))*N(d_2), d_(1,2) = (ln(S/K) + (r +- sigma**2/2)*(T - t))/(sigma*sqrt(T - t))` |
| 328 | `96240872` | `Row` | `Black-Scholes European Put` | `P = K*e**(-r*(T - t))*N(-d_2) - S*N(-d_1); put-call parity C - P = S - K*e**(-r*(T - t))` |
| 329 | `ba97d609` | `Row` | `Black-Scholes Greeks` | `Delta = N(d_1), Gamma = N'(d_1)/(S*sigma*sqrt(T - t)), Vega = S*N'(d_1)*sqrt(T - t), Theta_call = -S*N'(d_1)*sigma/(2*sqrt(T - t)) - r*K*e**(-r*(T - t))*N(d_2)` |
| 330 | `88f7b13c` | `Row` | `Black-Scholes digital call` | `cash-or-nothing C = e**(-r*(T - t))*N(d_2)` |
| 331 | `2d1fcd4c` | `Row` | `Fokker-Planck Brownian motion with drift` | `p_t = -v*p_x + D*p_xx: Gaussian with mean v*t, variance 2*D*t` |
| 332 | `0066970e` | `Row` | `Fokker-Planck Gibbs stationary` | `b = -grad V, a = 2*T: p_* = Z**(-1)*e**(-V/T), detailed balance` |
| 333 | `922005d2` | `Row` | `Fokker-Planck Kramers equation` | `p_t + v*p_x - V'(x)*p_v = gamma*(v*p)_v + gamma*T*p_vv; stationary e**(-(v**2/2 + V)/T)` |
| 334 | `76e92993` | `Row` | `Smoluchowski Equation` | `p_t = d/dx(D*(p_x + V'*p/T)): overdamped limit of Kramers; spectral gap controls convergence (Bakry-Emery)` |
| 335 | `f3d9b06d` | `Row` | `Kolmogorov Backward Equation` | `u_t = L u, L generator of diffusion; u(x, t) = E_x g(X_t)` |
| 336 | `f01a02e6` | `Row` | `Kolmogorov Forward = Fokker-Planck` | `p_t = L* p, L* adjoint generator` |
| 337 | `7e7f3ec1` | `Row` | `Fisher-KPP Traveling Wave` | `u(x - c*t) with u(-inf) = 1, u(+inf) = 0 exists iff c >= c_* = 2*sqrt(r*D); minimal speed selected by compactly supported data` |
| 338 | `36b43bee` | `Row` | `Fisher-KPP Exact Wave (Ablowitz-Zeppetella)` | `c = 5*sqrt(r*D/6): u = (1 + C*exp(z*sqrt(r/(6*D))))**(-2), z = x - c*t, C > 0` |
| 339 | `6d56c364` | `Row` | `Fisher-KPP Bramson Log Correction` | `front position m(t) = c_*t - (3/(2*lambda_*))*ln t + O(1), lambda_* = sqrt(r/D)` |
| 340 | `0183d7e9` | `Row` | `Allen-Cahn Stationary Interface` | `eps**2*u'' = u**3 - u: u = tanh(x/(sqrt(2)*eps)); as eps -> 0 (suitable time scale) interfaces move by mean curvature` |
| 341 | `6acb8314` | `Row` | `Allen-Cahn Energy` | `E[u] = int (eps/2)*abs(grad u)**2 + W(u)/eps, W = (1 - u**2)**2/4; Gamma-converges to a constant multiple of perimeter (Modica-Mortola)` |
| 342 | `3ec660f4` | `Row` | `Cahn-Hilliard Linearized Dispersion` | `growth rate sigma(k) = k**2*(1 - eps**2*k**2) about u = 0 for f(u) = u**3 - u: unstable for 0 < k < 1/eps (spinodal)` |
| 343 | `4ffa23f0` | `Row` | `Cahn-Hilliard Equilibrium Profile` | `u = tanh(x/(sqrt(2)*eps)); interface width ~ eps; conserved total mass` |
| 344 | `ce0cd94a` | `Row` | `Swift-Hohenberg Linearization` | `sigma(k) = r - (1 - k**2)**2; critical wavenumber k = 1, threshold r = 0; amplitude equation A_T = A + 4*A_XX - 3*abs(A)**2*A` |
| 345 | `b758fe4c` | `Row` | `Ginzburg-Landau Plane Wave` | `A = sqrt(1 - q**2)*e**(i*(q*x - w*t)), w = beta*(1 - q**2) + alpha*q**2; Eckhaus-stable for q**2 < 1/3 (real GL)` |
| 346 | `aa0568ec` | `Row` | `Porous Medium Barenblatt Solution` | `u(x, t) = t**(-alpha)*(C - (alpha*(m - 1)/(2*m*n))*abs(x)**2/t**(2*alpha/n))_+**(1/(m-1)), alpha = n/(n*(m - 1) + 2)` |
| 347 | `8b1a7486` | `Row` | `Porous Medium Finite Speed` | `free boundary radius R(t) ~ t**(1/(n*(m - 1) + 2)); Darcy law u_t = div(u*grad p), p = m*u**(m-1)/(m-1)` |
| 348 | `9fa4a3c2` | `Row` | `Fast Diffusion m < 1` | `Barenblatt-type with algebraic tails for m_c = (n - 2)/n < m < 1; extinction in finite time for m < m_c` |
| 349 | `adc6b2f4` | `Row` | `p-Laplacian Barenblatt` | `u = t**(-alpha)*(C - kappa*(abs(x)/t**beta)**(p/(p-1)))_+**((p-1)/(p-2)), p > 2, alpha = n/(n*(p - 2) + p), beta = alpha/n, kappa = ((p - 2)/p)*beta**(1/(p-1))` |
| 350 | `1e1e6679` | `Row` | `Thin-Film Source-Type` | `u_t + (u**n u_xxx)_x = 0: compactly supported self-similar solutions, speed ~ t**(1/(n+4))` |
| 351 | `ee8164f9` | `Row` | `Mean Curvature Flow` | `x_t = -H*nu for hypersurfaces in R**n; round sphere R(t) = sqrt(R_0**2 - 2*(n - 1)*t), extinction time R_0**2/(2*(n - 1))` |
| 352 | `29c0c96f` | `Row` | `Curve Shortening Flow` | `circle shrinks R(t) = sqrt(R_0**2 - 2*t); Gage-Hamilton: convex curves shrink to round points; Grayson: embedded curves become convex` |
| 353 | `2da3fd11` | `Row` | `Ricci Flow` | `g_t = -2*Ric; round sphere S**n: g(t) = (1 - 2*(n - 1)*t/r_0**2)*g_0; Perelman entropy monotonic; Hamilton's theorem for positive Ricci in 3D` |
| 354 | `b7302bc5` | `Row` | `Gaussian Curvature / Harmonic Map Heat Flow` | `u_t = Delta u + A(u)(grad u, grad u); Eells-Sampson: converges for nonpositive target curvature` |
| 355 | `4be79e72` | `Row` | `Total Variation Flow` | `u_t = div(grad u/abs(grad u)); finite extinction time; ROF denoising` |
| 356 | `ab1d5c8b` | `Row` | `Perona-Malik` | `u_t = div(g(abs(grad u))*grad u), g(s) = 1/(1 + s**2/K**2): forward-backward diffusion, edge preserving` |
| 357 | `4a7b38d6` | `Row` | `Level-Set Equation` | `phi_t + F*abs(grad phi) = 0; curvature flow with F = -kappa` |
| 358 | `07cae835` | `Row` | `Hele-Shaw / Mullins-Sekerka` | `free boundary flows; Stefan problem with Gibbs-Thomson law` |
| 359 | `0d399370` | `Row` | `Kuramoto-Sivashinsky Linear Growth` | `sigma(k) = k**2 - k**4 for u_t + u_xx + u_xxxx = 0: unstable 0 < k < 1, max at k = 1/sqrt(2)` |


#### P04.C05 Hyperbolic Equation and Wave Table  (leaves 360..407, 48 leaves)

| ord | key | kind | expression | solution / formula |
|---:|:---|:---|:---|:---|
| | | | **Wave Equation Solution Formulas** | |
| 360 | `618078d0` | `Row` | `d'Alembert (1D)` | `u = (1/2)*(g(x - c*t) + g(x + c*t)) + (1/(2*c))*int_(x-c*t..x+c*t) h(s) ds for u(x,0) = g, u_t(x,0) = h` |
| 361 | `cacabebf` | `Row` | `Inhomogeneous 1D wave` | `add (1/(2*c))*int_0^t int_(x-c*(t-s)..x+c*(t-s)) f(y, s) dy ds (Duhamel)` |
| 362 | `0bfa2cbd` | `Row` | `Half-line wave Dirichlet u(0, t) = 0` | `odd extension of data about x = 0 (reflection with sign change)` |
| 363 | `aeef19b0` | `Row` | `Half-line wave Neumann u_x(0, t) = 0` | `even extension of data (reflection without sign change)` |
| 364 | `845a6c85` | `Row` | `Finite string [0, L] fixed ends` | `u = sum (A_n*cos(n*pi*c*t/L) + B_n*sin(n*pi*c*t/L))*sin(n*pi*x/L); A_n = (2/L) int g sin, B_n = (2/(n*pi*c)) int h sin` |
| 365 | `b8e887b3` | `Row` | `Plucked string (triangular initial shape, height h at x = a)` | `A_n = 2*h*L**2/(n**2*pi**2*a*(L - a))*sin(n*pi*a/L), B_n = 0` |
| 366 | `7a49f47e` | `Row` | `Wave frequencies on string` | `w_n = n*pi*c/L, c = sqrt(T/rho); fundamental f_1 = c/(2*L)` |
| 367 | `c7a594a4` | `Row` | `Wave on string fixed at x = 0, free at x = L` | `modes sin((n + 1/2)*pi*x/L), w_n = (n + 1/2)*pi*c/L` |
| 368 | `3ff37064` | `Row` | `Standing wave` | `u = A*sin(k*x)*cos(w*t), w = c*k` |
| 369 | `83f1d1de` | `Row` | `Traveling wave` | `u = f(k*x - w*t), phase speed c = w/k` |
| 370 | `52f6a499` | `Row` | `Energy of wave` | `E = (1/2) int (u_t**2 + c**2*u_x**2) dx conserved; local energy law e_t - div(c**2*u_t*grad u) = 0` |
| 371 | `60e42dd4` | `Row` | `Equipartition of energy` | `kinetic and potential energy approach each other for large times on R**n` |
| 372 | `d12e8c1b` | `Row` | `2D wave (Poisson / method of descent)` | `u(x, t) = (1/(2*pi*c))*(d/dt) iint_(abs(y - x) < c*t) g(y)/sqrt(c**2*t**2 - abs(y - x)**2) dy + (1/(2*pi*c)) iint h(y)/sqrt(c**2*t**2 - abs(y - x)**2) dy` |
| 373 | `75803f12` | `Row` | `3D wave (Kirchhoff)` | `u(x, t) = (1/(4*pi*c**2*t)) iint_(abs(y - x) = c*t) h(y) dS_y + d/dt[(1/(4*pi*c**2*t)) iint_(abs(y - x) = c*t) g(y) dS_y]` |
| 374 | `282201ad` | `Row` | `Spherical mean form (3D)` | `u = d/dt(t*M_g(x, c*t)) + t*M_h(x, c*t), M = average over sphere of radius c*t` |
| 375 | `296e6526` | `Row` | `Euler-Poisson-Darboux Equation` | `spherical means M(r, t) solve M_tt = c**2*(M_rr + ((n - 1)/r)*M_r)` |
| 376 | `9f3f088e` | `Row` | `Huygens Principle` | `for odd n >= 3 disturbances are supported on the sphere abs(x - y) = c*t (no wake); fails for n = 1, 2` |
| 377 | `6335bcd9` | `Row` | `Domain of Dependence` | `u(x, t) depends only on data on abs(y - x) <= c*t (ball), in 3D only on the sphere abs(y - x) = c*t` |
| 378 | `3cb5e180` | `Row` | `Radial 3D Wave` | `r*u satisfies the 1D wave equation: u = (F(r - c*t) + G(r + c*t))/r` |
| 379 | `709b2706` | `Row` | `Retarded Potential` | `u(x, t) = (1/(4*pi)) int f(y, t - abs(x - y)/c)/abs(x - y) dy solves u_tt/c**2 - Delta u = f (3D)` |
| 380 | `62874c18` | `Row` | `1D fundamental solution` | `E(x, t) = (1/(2*c))*H(c*t - abs(x)) for u_tt - c**2*u_xx = delta(x)*delta(t)` |
| 381 | `b9fc038d` | `Row` | `2D fundamental solution` | `E(x, t) = H(c*t - abs(x))/(2*pi*c*sqrt(c**2*t**2 - abs(x)**2))` |
| 382 | `0d1bce52` | `Row` | `3D fundamental solution` | `E(x, t) = delta(c*t - abs(x))/(4*pi*c*abs(x)) = delta(t - abs(x)/c)/(4*pi*c**2*abs(x))` |
| 383 | `f2a4e386` | `Row` | `Wave in 1D with moving boundary` | `Doppler reflection: frequency w' = w*(1 - v/c)/(1 + v/c)` |
| 384 | `0c5bb43b` | `Row` | `Reflection and Transmission at Interface` | `impedances Z_1, Z_2: R = (Z_1 - Z_2)/(Z_1 + Z_2), T = 2*Z_1/(Z_1 + Z_2) (displacement amplitude conventions vary)` |
| 385 | `959f3080` | `Row` | `Wave on circular membrane radius a (fixed edge)` | `u = J_m(j_(m,k)*r/a)*cos(m*theta)*cos(w*t), w = c*j_(m,k)/a; first frequency ratios 1 : 1.594 : 2.136 : 2.295` |
| 386 | `f7229b82` | `Row` | `Rectangular membrane` | `w_mn = c*pi*sqrt(m**2/a**2 + n**2/b**2); u = sin(m*pi*x/a)*sin(n*pi*y/b)*cos(w_mn*t)` |
| 387 | `33c8ef03` | `Row` | `Waves in cavity (3D box)` | `w = c*pi*sqrt(l**2/a**2 + m**2/b**2 + n**2/c_z**2)` |
| 388 | `3a27b7a3` | `Row` | `Spherical cavity (Dirichlet)` | `w = c*pi*n/R for l = 0: u = sin(n*pi*r/R)/r; general: j_l(k*r)*Y_l^m, k = zeros of j_l divided by R` |
| 389 | `3aaef6c7` | `Row` | `Wave equation in Fourier space` | `u^(k, t) = g^(k)*cos(c*abs(k)*t) + h^(k)*sin(c*abs(k)*t)/(c*abs(k))` |
| 390 | `25edddbf` | `Row` | `Klein-Gordon Fourier solution` | `u^ = g^*cos(w(k)*t) + h^*sin(w(k)*t)/w(k), w = sqrt(c**2*k**2 + m**2)` |
| 391 | `afa74e97` | `Row` | `Klein-Gordon fundamental (1D)` | `E(x, t) = (1/(2*c))*H(c*t - abs(x))*J_0((m/c)*sqrt(c**2*t**2 - x**2)) for u_tt - c**2*u_xx + m**2*u = delta delta` |
| 392 | `e70fd2c0` | `Row` | `Dispersion Relations` | `wave w = c*k; Klein-Gordon w**2 = c**2*k**2 + m**2; Schrodinger w = hbar*k**2/(2*m); KdV linear w = -k**3; water waves w**2 = g*k*tanh(k*h)` |
| 393 | `89a44c89` | `Row` | `Group vs Phase Velocity` | `v_p = w/k, v_g = dw/dk; Klein-Gordon v_p*v_g = c**2` |
| 394 | `d900f411` | `Row` | `Telegraph Equation (1D)` | `u_tt + 2*a*u_t = c**2*u_xx: u = e**(-a*t)*v with v_tt = c**2*v_xx + a**2*v; fundamental solution (1/(2*c))*e**(-a*t)*I_0((a/c)*sqrt(c**2*t**2 - x**2))*H(c*t - abs(x))` |
| 395 | `65153fff` | `Row` | `Heaviside Distortionless Line` | `telegraph equation with R/L = G/C: solutions e**(-a*t)*F(x +- c*t) propagate without distortion` |
| 396 | `dfc47ac3` | `Row` | `Damped Wave` | `u_tt + gamma*u_t = c**2*u_xx: Fourier modes decay like e**(-gamma*t/2) (for c*abs(k) > gamma/2); for gamma -> inf with t scaled, u_t = (c**2/gamma)*u_xx (diffusion limit)` |
| 397 | `5f5c2292` | `Row` | `Wave Decay` | `compactly supported data in odd n >= 3 give u(x, t) = 0 at fixed x for large t; in general norm(u(t))_inf <= C*t**(-(n-1)/2) (dispersive decay)` |
| 398 | `f7af5fbc` | `Row` | `Strichartz Estimates (wave)` | `norm(u)_(L**q_t L**r_x) <= C*(norm(g)_(H**s) + norm(h)_(H**(s-1))) for wave-admissible (q, r): 1/q + (n - 1)/(2*r) <= (n - 1)/4, s = n/2 - n/r - 1/q` |
| 399 | `10e65bc7` | `Row` | `Dispersive Decay Schrodinger` | `norm(e**(i*t*Delta) g)_(L**inf) <= (4*pi*abs(t))**(-n/2)*norm(g)_(L**1)` |
| 400 | `d58cb7ff` | `Row` | `Finite Propagation Speed` | `support of u(t) contained in supp(data) + B(0, c*t)` |
| 401 | `a84aaf9c` | `Row` | `Energy Inequality for Local Domain of Dependence` | `E(t; B(x_0, R - c*t)) nonincreasing for 0 <= t <= R/c` |
| 402 | `e0ba3a1d` | `Row` | `Uniqueness (Wave)` | `energy method: difference w has E(0) = 0 => E(t) = 0 => w constant => w = 0 (Dirichlet)` |
| 403 | `cf58389f` | `Row` | `Wave with Source: Duhamel Principle` | `u(t) = int_0^t S(t - s) f(s) ds where S(t) h solves homogeneous wave with data (0, h)` |
| 404 | `7026e9e0` | `Row` | `Wave Equation in Moving Medium` | `(d_t + v d_x)**2 u = c**2 u_xx; characteristics x = (v +- c)*t` |
| 405 | `be5c8610` | `Row` | `Nonlinear Wave: Burgers-like` | `u_tt = (c(u)**2 u_x)_x: shock formation in finite time for genuinely nonlinear c'(u) != 0 (Lax, John)` |
| 406 | `f13f091e` | `Row` | `John's Blow-Up (nonlinear wave)` | `u_tt - Delta u = abs(u)**p blows up for 1 < p <= p_S (Strauss exponent); p_S(3) = 1 + sqrt(2), solves (n-1)*p**2 - (n + 1)*p - 2 = 0` |
| 407 | `36cd0932` | `Row` | `Sine-Gordon Linear Limit` | `u_tt - u_xx + u = 0 for small u: Klein-Gordon with m = 1` |


### Part P05 — SOLITON, DISPERSIVE, FLUID, QUANTUM, ELASTIC AND KINETIC EQUATIONS  (leaves 408..561)


#### P05.C01 Nonlinear Equation Rules  (leaves 408..517, 110 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 408 | `bf413941` | `Rule` | `Cole-Hopf Transformation` | `u = -2*nu*phi_x/phi turns u_t + u*u_x = nu*u_xx into phi_t = nu*phi_xx` |
| 409 | `7d2c4c21` | `Rule` | `Burgers Rankine-Hugoniot` | `shock speed s = [f(u)]/[u] = (u_L + u_R)/2 for f = u**2/2` |
| 410 | `7a164f33` | `Rule` | `General Rankine-Hugoniot` | `u_t + f(u)_x = 0: s*(u_R - u_L) = f(u_R) - f(u_L) across a discontinuity` |
| 411 | `54ac7c74` | `Rule` | `Lax Entropy Condition` | `f'(u_L) > s > f'(u_R) (admissible shock for convex f)` |
| 412 | `d18d7368` | `Rule` | `Oleinik Entropy Condition` | `(u(x + a, t) - u(x, t))/a <= C/t for convex flux: unique entropy solution` |
| 413 | `9c1e066d` | `Rule` | `Kruzhkov Entropy Condition` | `d_t abs(u - k) + d_x(sgn(u - k)*(f(u) - f(k))) <= 0 in D' for all k: well-posedness in L**1 (contraction)` |
| 414 | `e933788e` | `Rule` | `Lax-Oleinik (Hopf-Lax) Formula` | `u_t + f(u)_x = 0 with f uniformly convex, u(x, t) = d/dx min_y [G(y) + t*L((x - y)/t)], G(y) = int_0^y g, L = Legendre transform of f` |
| 415 | `1761aeb4` | `Rule` | `Genuinely Nonlinear and Linearly Degenerate` | `field i genuinely nonlinear if grad lambda_i . r_i != 0 (shocks and rarefactions), linearly degenerate if = 0 (contact discontinuities)` |
| 416 | `b0e678d8` | `Rule` | `Riemann Problem` | `U_t + F(U)_x = 0 with step initial data; self-similar solution U(x/t) composed of shocks, rarefactions, contacts` |
| 417 | `555a6fc2` | `Rule` | `Lax Theorem (Riemann problem)` | `strictly hyperbolic, genuinely nonlinear or linearly degenerate fields: solvable for small jump` |
| 418 | `4f261451` | `Rule` | `Glimm Theorem` | `small-BV data for strictly hyperbolic genuinely nonlinear systems have global weak solutions (Glimm scheme)` |
| 419 | `5f1dae97` | `Rule` | `Bressan Theorem` | `uniqueness and stability of small-BV solutions for systems of conservation laws (SBV)` |
| 420 | `69af9b69` | `Rule` | `Entropy-Entropy Flux Pair` | `eta(U) convex, q'(U) = eta'(U)*F'(U); smooth solutions conserve eta, shocks dissipate: eta(U)_t + q(U)_x <= 0` |
| 421 | `7d045c82` | `Rule` | `Conservation Law Integral Form` | `d/dt int_a^b u dx = f(u(a)) - f(u(b))` |
| 422 | `7a7c4c4e` | `Rule` | `Weak Solution of Conservation Law` | `int int (u*phi_t + f(u)*phi_x) dx dt + int g*phi(x, 0) dx = 0 for test functions phi` |
| 423 | `8222bdd7` | `Rule` | `Inverse Scattering Transform` | `Lax pair L_t = [B, L]; scattering data (reflection coefficient r(k, t), eigenvalues kappa_n, norming constants c_n) evolves linearly: r(k, t) = r(k, 0)*e**(8*i*k**3*t) for KdV` |
| 424 | `d4d942d8` | `Rule` | `Lax Pair for KdV` | `L = -d_x**2 + u, B = -4*d_x**3 + 6*u*d_x + 3*u_x; L_t = [B, L] is equivalent to u_t - 6*u*u_x + u_xxx = 0` |
| 425 | `e6eb4e59` | `Rule` | `Gelfand-Levitan-Marchenko Equation` | `K(x, y) + F(x + y) + int_x^inf K(x, s)*F(s + y) ds = 0; u = -2*d/dx K(x, x) (potential reconstruction)` |
| 426 | `d30de76a` | `Rule` | `Reflectionless Potentials` | `u(x) = -2*sum d_x**2 ln det(I + A(x)); N-soliton solutions of KdV from N bound states` |
| 427 | `c965cb0c` | `Rule` | `KdV Conservation Laws` | `infinitely many: int u, int u**2, int (u**3 - u_x**2/2), ... (for u_t + 6*u*u_x + u_xxx = 0)` |
| 428 | `4f21537e` | `Rule` | `Miura Transformation` | `u = v**2 + v_x maps mKdV v_t - 6*v**2*v_x + v_xxx = 0 to KdV u_t - 6*u*u_x + u_xxx = 0` |
| 429 | `dad6908a` | `Rule` | `Hirota Bilinear Form (KdV)` | `u = 2*(ln f)_xx, (D_x*D_t + D_x**4) f.f = 0 for u_t + 6*u*u_x + u_xxx = 0; N-soliton f = sum_(mu in {0,1}**N) exp(sum mu_j*eta_j + sum_(j<k) mu_j*mu_k*A_jk)` |
| 430 | `b66af329` | `Rule` | `Hirota D-Operator` | `D_x**m D_t**n f.g = (d_x - d_x')**m (d_t - d_t')**n f(x,t) g(x',t')\|_(x'=x, t'=t)` |
| 431 | `fb73a371` | `Rule` | `Backlund Transformation for Sine-Gordon (light-cone form u_xt = sin u)` | `(u' + u)_x/2 = a*sin((u' - u)/2), (u' - u)_t/2 = (1/a)*sin((u' + u)/2); generates kinks from the vacuum` |
| 432 | `b113f725` | `Rule` | `Darboux Transformation: psi` | `psi_x - (phi_x/phi)*psi for Schrodinger operator L = -d_x**2 + u generates new potential u~ = u - 2*(ln phi)_xx` |
| 433 | `a387bb2f` | `Rule` | `Painleve Test for PDEs (Weiss-Tabor-Carnevale)` | `PDEs with Painleve property in all singularity manifolds are candidates for integrability` |
| 434 | `656478e6` | `Rule` | `Zero-Curvature Representation` | `U_t - V_x + [U, V] = 0 encodes compatibility of psi_x = U*psi, psi_t = V*psi` |
| 435 | `01c94569` | `Rule` | `Ablowitz-Kaup-Newell-Segur (AKNS) System` | `unifies KdV, mKdV, NLS, sine-Gordon via 2x2 spectral problem` |
| 436 | `3ecab5c6` | `Rule` | `Lie Symmetry of PDEs` | `one-parameter groups preserving the solution set; symmetry algebra from determining equations for infinitesimals (xi^i, eta)` |
| 437 | `0b64c6e7` | `Rule` | `Prolongation Formula` | `eta^(alpha) = D_alpha(eta - xi^j*u_j) + xi^j*u_(alpha j); infinitesimal criterion Pr(v)(Delta) = 0 when Delta = 0` |
| 438 | `7c2d6ccb` | `Rule` | `Similarity Reduction` | `invariants of a symmetry subgroup reduce a PDE in n variables to n - 1 variables (ODE for n = 2)` |
| 439 | `1a3abf27` | `Rule` | `Heat Equation Symmetries` | `translations in x, t; scaling x d_x + 2t d_t; Galilean-type 2t d_x - x u d_u; inversion t**2 d_t + t*x d_x - (x**2/4 + t/2) u d_u; u d_u; infinite superposition` |
| 440 | `a311b3be` | `Rule` | `Wave Equation Symmetries (1D): conformal group in light-cone coordinates: infinite-dimensional (u(x,t)` | `F(x - t), G(x + t) reparameterizations of null coordinates)` |
| 441 | `77c92547` | `Rule` | `Burgers Symmetries: translations, Galilean boost x` | `x + a*t, u -> u + a, scaling (x, t, u) -> (lambda*x, lambda**2*t, u/lambda), projective t**2 d_t + t*x d_x + (x - t*u) d_u` |
| 442 | `344e2f15` | `Rule` | `KdV Symmetries: translations, Galilean x` | `x + 6*lambda*t, u -> u + lambda; scaling x -> a*x, t -> a**3*t, u -> u/a**2` |
| 443 | `552808f2` | `Rule` | `NLS Symmetries: gauge phase psi` | `e**(i*a)*psi, translations, Galilean boost, scaling psi -> a*psi(a*x, a**2*t) (for the cubic power in the L**2-critical dimension n = 2 with the right amplitude scaling), pseudo-conformal (lens) transformation` |
| 444 | `dd377f5d` | `Rule` | `Noether Theorem for PDEs` | `variational symmetry => conserved current: d_t T + d_x X = 0; time translation: energy, space translation: momentum, phase: charge/mass` |
| 445 | `59dda167` | `Rule` | `Noether Currents of Wave/KG` | `stress-energy tensor T_(mu nu) with d**mu T_(mu nu) = 0; energy density (1/2)(u_t**2 + abs(grad u)**2 + m**2*u**2)` |
| 446 | `fb93689e` | `Rule` | `Pohozaev/Derrick Identities` | `stationary solutions of semilinear equations satisfy scaling identities that limit existence (no nontrivial solutions for supercritical powers)` |
| 447 | `4bac62f2` | `Rule` | `Critical Exponents for Semilinear Elliptic -Delta u = u**p` | `Sobolev critical p = (n + 2)/(n - 2); no positive solutions on R**n for 1 < p < (n + 2)/(n - 2) (Gidas-Spruck), Aubin-Talenti bubbles at the critical exponent` |
| 448 | `38233035` | `Rule` | `Fujita Exponent` | `u_t = Delta u + u**p: global solutions exist for small data iff p > 1 + 2/n; all positive solutions blow up for 1 < p <= 1 + 2/n` |
| 449 | `56715296` | `Rule` | `Local Well-Posedness (Schrodinger)` | `H**s theory; NLS cubic in R**3 is H**(1/2) critical, 1D cubic NLS is L**2 subcritical (global in L**2)` |
| 450 | `180f11e9` | `Rule` | `NLS Scaling and Criticality` | `psi_lambda = lambda**(2/(p-1))*psi(lambda*x, lambda**2*t) for i*psi_t + Delta psi = +-abs(psi)**(p-1)*psi: critical Sobolev index s_c = n/2 - 2/(p - 1)` |
| 451 | `240633bf` | `Rule` | `Focusing NLS Blow-Up (Glassey)` | `virial identity d**2/dt**2 int abs(x)**2*abs(psi)**2 = 16*E for critical NLS in 2D; E < 0 with finite variance => blow-up` |
| 452 | `e1f733da` | `Rule` | `Virial Identity` | `for i*psi_t + Delta psi + abs(psi)**(p-1)*psi = 0, d**2/dt**2 int abs(x)**2*abs(psi)**2 dx = 8*int abs(grad psi)**2 - (4*n*(p - 1)/(p + 1))*int abs(psi)**(p+1)` |
| 453 | `013ef676` | `Rule` | `Ground State (Weinstein)` | `sharp Gagliardo-Nirenberg inequality constant given by Q solving -Delta Q + Q = Q**p; mass threshold for critical focusing NLS in 2D is norm(Q)_2` |
| 454 | `aa10e114` | `Rule` | `Global Theory of Defocusing NLS` | `global in H**1 for energy-subcritical powers (Ginibre-Velo) with scattering for p > 1 + 4/n; energy-critical 3D quintic NLS scatters (Colliander-Keel-Staffilani-Takaoka-Tao)` |
| 455 | `8e1ab051` | `Rule` | `Euler Equations Local Well-Posedness` | `u_0 in H**s, s > n/2 + 1 gives a unique local solution (Kato)` |
| 456 | `f56f5103` | `Rule` | `Beale-Kato-Majda Criterion` | `solution of Euler continues past T iff int_0^T norm(omega(t))_(L**inf) dt < inf` |
| 457 | `6032646f` | `Rule` | `2D Euler Global Regularity` | `vorticity omega_t + u . grad omega = 0 conserved along flow; global smooth solutions (Yudovich for bounded omega)` |
| 458 | `e48de61c` | `Rule` | `Vorticity Equation (3D)` | `omega_t + (u . grad) omega = (omega . grad) u + nu*Delta omega; stretching term` |
| 459 | `57daaced` | `Rule` | `Kelvin Circulation Theorem` | `circulation around a material loop is conserved for inviscid barotropic flow` |
| 460 | `e213cf29` | `Rule` | `Bernoulli Equation (steady Euler)` | `p/rho + abs(u)**2/2 + g*z = const along streamlines (and everywhere for irrotational flow)` |
| 461 | `4a6f1430` | `Rule` | `Navier-Stokes Leray Theory` | `global weak solutions in L**2 with energy inequality; uniqueness and regularity open in 3D (Clay problem); 2D global smooth solutions (Ladyzhenskaya)` |
| 462 | `52304d9e` | `Rule` | `Prodi-Serrin Condition` | `weak solution u in L**q_t L**p_x with 2/q + 3/p <= 1, p > 3 is regular and unique` |
| 463 | `2831f622` | `Rule` | `Caffarelli-Kohn-Nirenberg Theorem` | `the singular set of suitable weak solutions has 1D parabolic Hausdorff measure zero` |
| 464 | `0b415dc5` | `Rule` | `Navier-Stokes Scaling` | `u_lambda = lambda*u(lambda*x, lambda**2*t), p_lambda = lambda**2*p(lambda*x, lambda**2*t); critical spaces L**3, H**(1/2), BMO**(-1) (Koch-Tataru)` |
| 465 | `2cffbe84` | `Rule` | `Reynolds Number` | `Re = U*L/nu measures inertia/viscosity; transition to turbulence for Re order 10**3 (pipe) to 10**5` |
| 466 | `7c0093e8` | `Rule` | `Kolmogorov 1941 Scaling` | `energy spectrum E(k) = C*eps**(2/3)*k**(-5/3) in inertial range; dissipation scale eta = (nu**3/eps)**(1/4)` |
| 467 | `3f427c26` | `Rule` | `Poiseuille/Hagen-Poiseuille Flow` | `pipe radius a, pressure gradient G: u = G*(a**2 - r**2)/(4*mu); flow rate Q = pi*G*a**4/(8*mu)` |
| 468 | `6f551ac0` | `Rule` | `Plane Poiseuille Flow` | `channel width h: u = (G/(2*mu))*y*(h - y); mean velocity G*h**2/(12*mu)` |
| 469 | `eb0c71dc` | `Rule` | `Couette Flow` | `u = U*y/h between plates; torque/shear stress mu*U/h; circular Couette: u_theta = A*r + B/r` |
| 470 | `45a4d849` | `Rule` | `Stokes First Problem (Rayleigh)` | `impulsively started plate: u = U*erfc(y/(2*sqrt(nu*t))); boundary layer thickness ~ sqrt(nu*t)` |
| 471 | `b2da4d8b` | `Rule` | `Stokes Second Problem` | `oscillating plate u = U*e**(-y/delta)*cos(w*t - y/delta), delta = sqrt(2*nu/w)` |
| 472 | `9d322ee5` | `Rule` | `Taylor-Green Vortex (2D)` | `u = e**(-2*nu*t)*(cos x*sin y, -sin x*cos y), exact NS solution with p = -(rho/4)*e**(-4*nu*t)*(cos 2x + cos 2y)` |
| 473 | `e435e69e` | `Rule` | `Lamb-Oseen Vortex` | `u_theta = (Gamma/(2*pi*r))*(1 - e**(-r**2/(4*nu*t))); core grows like sqrt(4*nu*t)` |
| 474 | `7e89ff3d` | `Rule` | `Burgers Vortex` | `u_r = -a*r/2, u_z = a*z, u_theta = (Gamma/(2*pi*r))*(1 - e**(-a*r**2/(4*nu))); stretching balances diffusion` |
| 475 | `0100ca66` | `Rule` | `Kolmogorov Flow` | `u = U*sin(k*y)*e_x solves steady Navier-Stokes with body force f = nu*k**2*U*sin(k*y)*e_x (laminar solution of sinusoidally forced flow)` |
| 476 | `7989bac5` | `Rule` | `Blasius Boundary Layer` | `f''' + f*f''/2 = 0, f(0) = f'(0) = 0, f'(inf) = 1; u = U*f'(eta), eta = y*sqrt(U/(nu*x)); f''(0) = 0.33206; delta_99 = 4.91*sqrt(nu*x/U)` |
| 477 | `21fbb406` | `Rule` | `Falkner-Skan Equation` | `f''' + f*f'' + beta*(1 - f'**2) = 0; wedge flows U = x**m, beta = 2*m/(m + 1); separation at beta = -0.1988` |
| 478 | `463e1eda` | `Rule` | `Stokes Law Drag` | `F = 6*pi*mu*a*U for a sphere at low Reynolds number; Oseen correction F ~ 6*pi*mu*a*U*(1 + 3*Re/8) with Re = a*U/nu` |
| 479 | `952bed79` | `Rule` | `Stokes Flow Past Sphere` | `stream function psi = (U/2)*r**2*sin**2(theta)*(1 - 3*a/(2*r) + a**3/(2*r**3))` |
| 480 | `0f2768f5` | `Rule` | `Stokeslet` | `u_i = (1/(8*pi*mu))*(delta_ij/r + x_i*x_j/r**3) F_j (fundamental solution of Stokes in 3D)` |
| 481 | `aac27987` | `Rule` | `Potential Flow Past Cylinder` | `psi = U*(r - a**2/r)*sin(theta); surface speed 2*U*sin(theta); d'Alembert paradox (zero drag)` |
| 482 | `6fe11128` | `Rule` | `Joukowski Lift` | `L = rho*U*Gamma (Kutta-Joukowski theorem); Joukowski map z = zeta + c**2/zeta` |
| 483 | `ecceb9a6` | `Rule` | `Water Waves` | `linear dispersion w**2 = g*k*tanh(k*h); deep water w**2 = g*k (v_g = v_p/2); shallow water w = sqrt(g*h)*k` |
| 484 | `af6f55a9` | `Rule` | `Shallow Water Equations` | `h_t + (h*u)_x = 0, (h*u)_t + (h*u**2 + g*h**2/2)_x = 0; hyperbolic with speeds u +- sqrt(g*h)` |
| 485 | `8f28d050` | `Rule` | `Dam-Break Solution (shallow water, dry bed)` | `rarefaction h = (2*sqrt(g*h_0) - x/t)**2/(9*g) for -sqrt(g*h_0)*t < x < 2*sqrt(g*h_0)*t` |
| 486 | `30642ba3` | `Rule` | `Euler Equations of Gas Dynamics` | `rho_t + (rho*u)_x = 0, (rho*u)_t + (rho*u**2 + p)_x = 0, E_t + ((E + p)*u)_x = 0; eigenvalues u, u +- c, c = sqrt(gamma*p/rho)` |
| 487 | `8e49c29f` | `Rule` | `Sod Shock Tube` | `Riemann data (rho, u, p) = (1, 0, 1) left and (0.125, 0, 0.1) right, gamma = 1.4: rarefaction, contact, shock; star-region p_* = 0.30313, u_* = 0.92745` |
| 488 | `2237596b` | `Rule` | `Prandtl-Meyer, Oblique Shock Relations` | `tan(theta) = 2*cot(beta)*(M**2*sin**2(beta) - 1)/(M**2*(gamma + cos(2*beta)) + 2)` |
| 489 | `5cfdab95` | `Rule` | `Normal Shock Relations` | `p_2/p_1 = 1 + 2*gamma*(M_1**2 - 1)/(gamma + 1); rho_2/rho_1 = (gamma + 1)*M_1**2/((gamma - 1)*M_1**2 + 2); M_2**2 = ((gamma - 1)*M_1**2 + 2)/(2*gamma*M_1**2 - (gamma - 1))` |
| 490 | `71ad46a5` | `Rule` | `Sedov-Taylor Blast Wave` | `R(t) = xi_0*(E*t**2/rho_0)**(1/5), self-similar solution of Euler equations` |
| 491 | `3967ebe0` | `Rule` | `Acoustic Equation` | `p_tt = c**2*Delta p with c = sqrt(gamma*p_0/rho_0); sound speed in air approx 343 m/s at 20 C` |
| 492 | `62f54e35` | `Rule` | `Linear Elasticity Waves` | `P-wave speed c_p = sqrt((lambda + 2*mu)/rho), S-wave speed c_s = sqrt(mu/rho); Helmholtz decomposition u = grad phi + curl psi` |
| 493 | `fabe5532` | `Rule` | `Rayleigh Surface Wave` | `speed c_R solves (2 - c_R**2/c_s**2)**2 = 4*sqrt(1 - c_R**2/c_p**2)*sqrt(1 - c_R**2/c_s**2); c_R approx 0.92*c_s for Poisson solid` |
| 494 | `e37530dd` | `Rule` | `Lame Parameters and Moduli` | `lambda = E*nu/((1 + nu)*(1 - 2*nu)), mu = E/(2*(1 + nu)), K = lambda + 2*mu/3` |
| 495 | `7d8de72a` | `Rule` | `Kirchhoff-Love Plate` | `D*Delta**2 w = q, D = E*h**3/(12*(1 - nu**2)); simply supported rectangular plate Navier solution w = sum w_mn*sin(m*pi*x/a)*sin(n*pi*y/b)` |
| 496 | `9ebb82f7` | `Rule` | `Euler-Bernoulli Beam PDE` | `rho*A*w_tt + E*I*w_xxxx = q; modes w = X_n(x)*cos(w_n*t) with X_n from clamped/free/pinned conditions` |
| 497 | `ccc94cd9` | `Rule` | `Schrodinger Free Particle` | `psi(x, t) = (m/(2*pi*i*hbar*t))**(1/2)*int e**(i*m*(x - y)**2/(2*hbar*t))*psi_0(y) dy; kernel in nD (m/(2*pi*i*hbar*t))**(n/2)` |
| 498 | `f34d53fa` | `Rule` | `Schrodinger Gaussian Packet` | `spreading width sigma(t) = sigma_0*sqrt(1 + (hbar*t/(2*m*sigma_0**2))**2)` |
| 499 | `f1c48bb5` | `Rule` | `Harmonic Oscillator Eigenfunctions` | `-(hbar**2/2m) psi'' + (m*w**2*x**2/2) psi = E psi: E_n = hbar*w*(n + 1/2), psi_n = (m*w/(pi*hbar))**(1/4)*(2**n*n!)**(-1/2)*H_n(sqrt(m*w/hbar)*x)*e**(-m*w*x**2/(2*hbar))` |
| 500 | `993be494` | `Rule` | `Mehler Kernel Propagator (Harmonic Oscillator)` | `K(x, y, t) = sqrt(m*w/(2*pi*i*hbar*sin(w*t)))*exp(i*m*w*((x**2 + y**2)*cos(w*t) - 2*x*y)/(2*hbar*sin(w*t)))` |
| 501 | `6e2a9208` | `Rule` | `Hydrogen Atom` | `E_n = -13.606 eV/n**2 (Rydberg), psi_(nlm) = R_(nl)(r)*Y_l^m, degeneracy n**2, Bohr radius a_0 = 0.529 angstrom` |
| 502 | `04df1ff3` | `Rule` | `Hydrogen Radial Functions` | `R_10 = 2*a_0**(-3/2)*e**(-r/a_0), R_20 = (1/(sqrt(2)*a_0**(3/2)))*(1 - r/(2*a_0))*e**(-r/(2*a_0)), R_21 = (1/(2*sqrt(6)*a_0**(3/2)))*(r/a_0)*e**(-r/(2*a_0))` |
| 503 | `7503bdca` | `Rule` | `Infinite Square Well` | `E_n = n**2*pi**2*hbar**2/(2*m*L**2), psi_n = sqrt(2/L)*sin(n*pi*x/L)` |
| 504 | `b0112413` | `Rule` | `Spherical Well/Free Particle in Sphere` | `radial solutions j_l(k*r), eigenvalues from zeros of j_l: l = 0: k*R = n*pi` |
| 505 | `43a744e8` | `Rule` | `Rigid Rotor` | `E_l = hbar**2*l*(l + 1)/(2*I), degeneracy 2*l + 1` |
| 506 | `63609dd6` | `Rule` | `Dirac Free Solutions` | `E = +- sqrt(p**2*c**2 + m**2*c**4); spin-1/2 spinors; Dirac hydrogen fine structure E_(nj) = mc**2*(1 + (alpha/(n - j - 1/2 + sqrt((j + 1/2)**2 - alpha**2)))**2)**(-1/2)` |
| 507 | `c9009ac6` | `Rule` | `Gross-Pitaevskii Ground State (Thomas-Fermi)` | `n(r) = (mu - V(r))/g for mu > V; harmonic trap radius R_TF = sqrt(2*mu/(m*w**2))` |
| 508 | `6af2c2aa` | `Rule` | `Maxwell Wave Equation` | `E_tt = c**2*Delta E (vacuum, div E = 0); plane wave E = E_0*e**(i*(k.x - w*t)), w = c*abs(k), transverse; Poynting vector S = E x B/mu_0` |
| 509 | `cacbd84a` | `Rule` | `Maxwell Potentials` | `B = curl A, E = -grad phi - A_t; Lorenz gauge: box A = -mu_0 J, box phi = -rho/eps_0 (retarded solutions)` |
| 510 | `6f4b01aa` | `Rule` | `Liénard-Wiechert Potentials` | `phi = q/(4*pi*eps_0)*1/(R*(1 - n.beta)) at retarded time; radiation field ~ 1/R` |
| 511 | `0b135e28` | `Rule` | `Poisson-Boltzmann` | `Delta phi = kappa**2*sinh(phi) (symmetric electrolyte); Debye length 1/kappa; linearized Yukawa` |
| 512 | `1b961eaf` | `Rule` | `Boltzmann H-Theorem` | `H(t) = int f ln f decreasing; equilibrium Maxwellian f = n*(m/(2*pi*k_B*T))**(3/2)*exp(-m*abs(v - u)**2/(2*k_B*T))` |
| 513 | `647c10df` | `Rule` | `Vlasov-Poisson Landau Damping` | `linearized electrostatic wave (Bohm-Gross) damps at rate approx sqrt(pi/8)*w_p/(k*lambda_D)**3*exp(-1/(2*(k*lambda_D)**2) - 3/2) for k*lambda_D << 1` |
| 514 | `3ef138ba` | `Rule` | `Bohm-Gross Dispersion` | `w**2 = w_p**2 + 3*k**2*v_th**2 for Langmuir waves; plasma frequency w_p = sqrt(n*e**2/(eps_0*m))` |
| 515 | `96221ee2` | `Rule` | `Jeans Instability` | `collapse for wavelength lambda > lambda_J = c_s*sqrt(pi/(G*rho_0)); dispersion w**2 = c_s**2*k**2 - 4*pi*G*rho_0` |
| 516 | `01666893` | `Rule` | `Rayleigh-Benard Linear Stability` | `critical Rayleigh number Ra_c = 27*pi**4/4 = 657.5 (free-free), 1707.8 (rigid-rigid)` |
| 517 | `ac11849e` | `Rule` | `Turing Instability` | `reaction-diffusion u_t = D_u*Delta u + f, v_t = D_v*Delta v + g unstable when stable kinetics and D_v/D_u large enough: d*f_u + g_v > 2*sqrt(d*det J)` |


#### P05.C02 Soliton and Nonlinear Wave Solution Table  (leaves 518..561, 44 leaves)

| ord | key | kind | expression | exact solutions |
|---:|:---|:---|:---|:---|
| | | | **KdV Family** | |
| 518 | `3d96a230` | `Row` | `KdV u_t + 6*u*u_x + u_xxx = 0, 1-soliton` | `u = (c/2)*sech**2((sqrt(c)/2)*(x - c*t - x_0)), c > 0; amplitude c/2, speed c` |
| 519 | `5d5acd4a` | `Row` | `KdV u_t - 6*u*u_x + u_xxx = 0, 1-soliton` | `u = -(c/2)*sech**2((sqrt(c)/2)*(x - c*t - x_0))` |
| 520 | `c34ce955` | `Row` | `KdV 2-soliton` | `u = 2*(ln f)_xx, f = 1 + e**(eta_1) + e**(eta_2) + A_12*e**(eta_1 + eta_2), eta_j = k_j*(x - k_j**2*t) - delta_j, A_12 = ((k_1 - k_2)/(k_1 + k_2))**2` |
| 521 | `ab29daa5` | `Row` | `KdV rational solution` | `u = -2/x**2 is a stationary solution of u_t + 6*u*u_x + u_xxx = 0 (limit of 2-soliton as k -> 0)` |
| 522 | `8faf7951` | `Row` | `KdV N-soliton asymptotics` | `solitons emerge ordered by speed; each acquires a position shift (phase shift) after collisions; no change of shape` |
| 523 | `0244cb71` | `Row` | `KdV soliton speed-amplitude` | `speed = 2*amplitude = 4*kappa**2 with width 1/kappa (u = 2*kappa**2*sech**2(kappa*(x - 4*kappa**2*t)))` |
| 524 | `81e04f97` | `Row` | `mKdV soliton` | `u_t + 6*u**2*u_x + u_xxx = 0: u = c**(1/2)*sech(c**(1/2)*(x - c*t))` |
| 525 | `db8334af` | `Row` | `BBM Equation u_t + u_x + u*u_x - u_xxt = 0` | `solitary waves u = 3*(c - 1)*sech**2(0.5*sqrt((c - 1)/c)*(x - c*t)) for c > 1` |
| 526 | `33f1e107` | `Row` | `KdV-Burgers` | `traveling wave oscillatory shock for small viscosity; monotone for large viscosity` |
| 527 | `691e12c8` | `Row` | `Benjamin-Ono soliton` | `u_t + 2*u*u_x + H(u_xx) = 0 with H f(x) = (1/pi) pv int f(y)/(y - x) dy: u = 2*c/(1 + c**2*(x - c*t)**2) (Lorentzian, algebraic decay)` |
| 528 | `ea1c12ab` | `Row` | `Camassa-Holm peakon` | `u = c*e**(-abs(x - c*t)); multi-peakons u = sum p_i(t)*e**(-abs(x - q_i(t))) with Hamiltonian dynamics` |
| 529 | `49876056` | `Row` | `Kadomtsev-Petviashvili` | `KP-II line soliton u = (c/2)*sech**2((sqrt(c)/2)*(x - c*t)); KP-I admits rational lump solutions decaying like 1/r**2` |
| | | | **Sine-Gordon and Klein-Gordon Family** | |
| 530 | `e955475d` | `Row` | `Sine-Gordon kink` | `u = 4*atan(exp(+-(x - v*t - x_0)/sqrt(1 - v**2))), abs(v) < 1; energy 8/sqrt(1 - v**2)` |
| 531 | `2927beb7` | `Row` | `Sine-Gordon breather` | `u = 4*atan((sqrt(1 - w**2)/w)*sin(w*t)/cosh(sqrt(1 - w**2)*x)), 0 < w < 1` |
| 532 | `069d32eb` | `Row` | `Sine-Gordon kink-antikink` | `u = 4*atan(sinh(v*gamma*t)/(v*cosh(gamma*x))), gamma = 1/sqrt(1 - v**2)` |
| 533 | `743714bf` | `Row` | `Sine-Gordon static kink` | `u'' = sin u: u = 4*atan(e**x); topological charge 1` |
| 534 | `e3a2ffdf` | `Row` | `phi**4 kink` | `phi_tt - phi_xx - phi + phi**3 = 0: kink phi = tanh(x/sqrt(2)), energy 2*sqrt(2)/3` |
| 535 | `95e741eb` | `Row` | `Sinh-Gordon` | `no kinks; u_tt - u_xx + sinh(u) = 0` |
| 536 | `fd7af17f` | `Row` | `Klein-Gordon plane wave` | `u = A*cos(k*x - w*t), w = sqrt(c**2*k**2 + m**2)` |
| 537 | `81db9e09` | `Row` | `Nonlinear Klein-Gordon: Q-balls and oscillons` | `long-lived localized lumps for phi**4-type potentials` |
| | | | **NLS Family** | |
| 538 | `2c426b0a` | `Row` | `Focusing NLS bright soliton` | `i*psi_t + psi_xx + 2*abs(psi)**2*psi = 0: psi = eta*sech(eta*(x - 2*xi*t - x_0))*e**(i*(xi*x + (eta**2 - xi**2)*t + theta_0))` |
| 539 | `a81ffc9c` | `Row` | `NLS stationary soliton` | `psi = eta*sech(eta*x)*e**(i*eta**2*t)` |
| 540 | `8aca1e8a` | `Row` | `Defocusing NLS black soliton` | `psi = rho*tanh(rho*x)*e**(-2*i*rho**2*t)` |
| 541 | `da1913dc` | `Row` | `NLS plane waves` | `psi = A*e**(i*(k*x - (k**2 - 2*sigma*A**2)*t)), sigma = +1 focusing: i*psi_t + psi_xx + 2*sigma*abs(psi)**2*psi = 0` |
| 542 | `2edde5fd` | `Row` | `Modulation (Benjamin-Feir) Instability` | `focusing NLS i*psi_t + psi_xx + 2*abs(psi)**2*psi = 0, plane wave amplitude A: perturbation wavenumber K grows at rate abs(K)*sqrt(4*A**2 - K**2) for abs(K) < 2*A, maximal 2*A**2 at K = sqrt(2)*A` |
| 543 | `3c5bac32` | `Row` | `Peregrine Soliton` | `psi = (1 - 4*(1 + 4*i*t)/(1 + 4*x**2 + 16*t**2))*e**(2*i*t): rogue wave rational solution of focusing NLS with unit background` |
| 544 | `03abf6e5` | `Row` | `Akhmediev Breather and Kuznetsov-Ma` | `periodic-in-x (Akhmediev) and periodic-in-t (Kuznetsov-Ma) breathers on the plane-wave background; Peregrine is the limit` |
| 545 | `2b3b190d` | `Row` | `NLS 2-soliton` | `bound states with breathing period for equal velocities (N-soliton formula, IST)` |
| 546 | `322c18af` | `Row` | `Davey-Stewartson, Zakharov-Shabat` | `2D generalizations; ZS spectral problem is the Lax operator of NLS` |
| 547 | `a9e65b95` | `Row` | `Gross-Pitaevskii vortex` | `2D radial: psi = f(r)*e**(i*theta), f(r) ~ r near 0, f -> 1; no closed form; healing length xi = 1/sqrt(2*g*n)` |
| | | | **Reaction-Diffusion and Front Solutions** | |
| 548 | `ed9cf765` | `Row` | `Fisher-KPP Ablowitz-Zeppetella` | `u = (1 + e**(z/sqrt(6)))**(-2), z = x - 5*t/sqrt(6) for u_t = u_xx + u*(1 - u)` |
| 549 | `b6704bd5` | `Row` | `Nagumo equation u_t = u_xx + u*(1 - u)*(u - a)` | `front u = 1/(1 + e**(-(x - c*t)/sqrt(2))) with c = -sqrt(2)*(1/2 - a) (the stable state u = 1 invades u = 0 when a < 1/2, moving to the left)` |
| 550 | `86f92ea8` | `Row` | `Zeldovich-Frank-Kamenetskii (Combustion)` | `u_t = u_xx + u**2*(1 - u): exact front u = 1/(1 + e**((x - c*t)/sqrt(2))), speed c = 1/sqrt(2)` |
| 551 | `10d17bb0` | `Row` | `Burgers-Huxley u_t + u*u_x = u_xx + u*(1 - u)*(u - a)` | `tanh-type traveling front` |
| 552 | `0630e0c3` | `Row` | `Newell-Whitehead-Segel A_t = A_XX + A - A**3` | `stationary kink A = tanh(X/sqrt(2))` |
| 553 | `1ca23566` | `Row` | `Sine-Gordon in Josephson junction` | `fluxon = kink, current-voltage steps (Fiske)` |
| 554 | `6d40b6f6` | `Row` | `Hodgkin-Huxley Cable` | `traveling action-potential pulse; conduction speed grows with axon radius a roughly like sqrt(a)` |
| 555 | `3337d24d` | `Row` | `FitzHugh-Nagumo Wave` | `u_t = u_xx + f(u) - w, w_t = eps*(u - gamma*w): fast and slow traveling pulses (Hastings, Carpenter)` |
| 556 | `b6ef6dbb` | `Row` | `Belousov-Zhabotinsky Waves` | `target patterns and spiral waves from excitable kinetics (Oregonator + diffusion)` |
| 557 | `18f7215b` | `Row` | `Spiral Wave Rotation` | `Archimedean spiral far field with wavelength lambda and rotation period T; core tip dynamics` |
| 558 | `9a542f53` | `Row` | `Turing Patterns` | `stripes, hexagons from instability of homogeneous state at wavenumber k_c; amplitude equations` |
| 559 | `2e85750c` | `Row` | `Gray-Scott` | `u_t = D_u*Delta u - u*v**2 + F*(1 - u), v_t = D_v*Delta v + u*v**2 - (F + k)*v: spots, stripes, self-replicating pulses` |
| 560 | `670b324c` | `Row` | `Keller-Segel Chemotaxis` | `u_t = Delta u - chi*div(u*grad v), -Delta v = u - mean: finite-time blow-up in 2D if mass > 8*pi/chi` |
| 561 | `126ec3f9` | `Row` | `Lotka-Volterra Diffusion Systems` | `competition with diffusion: traveling wave invasion speed bound` |


### Part P06 — SOLUTION METHODS: SEPARATION OF VARIABLES, TRANSFORMS, GREEN'S FUNCTIONS  (leaves 562..668)


#### P06.C01 Solution Method Rules  (leaves 562..601, 40 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 562 | `44c8a991` | `Rule` | `Separation of Variables` | `u = X(x)*T(t) in u_t = D*u_xx gives T'/(D*T) = X''/X = -lambda; spatial Sturm-Liouville problem selects lambda_n` |
| 563 | `862fc1a1` | `Rule` | `Fourier Series Solution` | `expand initial data in the eigenfunctions of the spatial operator; coefficients by orthogonality` |
| 564 | `6368c50b` | `Rule` | `Fourier Transform Method: u^(k, t) = int u e**(-i*k*x) dx; d_x` | `i*k; heat u^_t = -D*k**2*u^, wave u^_tt = -c**2*k**2*u^` |
| 565 | `2c9534a1` | `Rule` | `Laplace Transform in Time: U(x, s) = int_0^inf e**(-s*t)*u dt; d_t` | `s*U - u(x,0); converts heat and wave equations into ODEs in x` |
| 566 | `a7684a7c` | `Rule` | `Hankel Transform: H_nu f(k) = int_0^inf f(r)*J_nu(k*r)*r dr, inverse same form; diagonalizes radial Laplacian: (d_r**2 + d_r/r - nu**2/r**2)` | `-k**2` |
| 567 | `0c055578` | `Rule` | `Mellin Transform` | `M f(s) = int_0^inf x**(s-1)*f(x) dx; converts Euler-type (scale-invariant) PDEs such as Laplace in a wedge and Black-Scholes into algebraic equations` |
| 568 | `f60c1127` | `Rule` | `Sine and Cosine Transforms` | `half-line problems with Dirichlet use sine transform, Neumann use cosine transform` |
| 569 | `f70df97e` | `Rule` | `Finite Fourier Transform` | `expansion in eigenfunctions of bounded intervals (finite sine, cosine transforms)` |
| 570 | `a83569cf` | `Rule` | `Method of Images` | `reflections of source across boundary planes enforce Dirichlet (odd) or Neumann (even) conditions on half-spaces, wedges with angle pi/n` |
| 571 | `77023165` | `Rule` | `Wedge Images` | `Dirichlet wedge of angle pi/n: 2*n images with alternating signs` |
| 572 | `e15cf21d` | `Rule` | `Duhamel's Principle` | `inhomogeneous u_t = L u + f: u = int_0^t S(t - s) f(s) ds with S(t) the homogeneous propagator; for u_tt = L u + f: u = int_0^t W(t - s; f(s)) ds with W solving homogeneous problem with data (0, f(s))` |
| 573 | `cb09dbdd` | `Rule` | `Eigenfunction Expansion for Inhomogeneous Problems` | `u = sum a_n(t) phi_n(x) gives ODEs a_n' + D*lambda_n*a_n = f_n(t) (heat) or a_n'' + c**2*lambda_n*a_n = f_n (wave)` |
| 574 | `d23ab8cf` | `Rule` | `Subtraction of Steady State` | `inhomogeneous boundary data handled by u = v + w, w steady solution with the boundary data, v solves homogeneous BC` |
| 575 | `d97da2cd` | `Rule` | `Non-homogeneous BC via Shifting Function` | `u = v + (A + (B - A)*x/L) for u(0) = A, u(L) = B` |
| 576 | `673c3646` | `Rule` | `Resonance in Forced Wave Equation` | `forcing at an eigenfrequency produces a linearly growing response; the heat equation has no resonance (all modes decay)` |
| 577 | `e5b46446` | `Rule` | `Green's Function of Sturm-Liouville Operator` | `L G = delta; symmetric G(x, s) = G(s, x) for self-adjoint L` |
| 578 | `adcbb393` | `Rule` | `Green's Function Eigenfunction Expansion` | `G(x, y) = sum phi_n(x)*phi_n(y)/lambda_n for -Delta with Dirichlet BC` |
| 579 | `2ac55a4a` | `Rule` | `Method of Eigenfunction Expansion for Poisson` | `-Delta u = f: u = sum <f, phi_n>/lambda_n*phi_n` |
| 580 | `5af61721` | `Rule` | `Causal Green's Function` | `for u_t - L u = delta(x - y)*delta(t - s), G = H(t - s)*K(x, y, t - s)` |
| 581 | `4cd64f84` | `Rule` | `Reciprocity` | `G(x, y) = G(y, x) for self-adjoint problems; G(x, y; t - s) with time-reversal for adjoint problem` |
| 582 | `5e35cfeb` | `Rule` | `Characteristic Method for Quasilinear PDE` | `integrate the characteristic ODE system dx/dt = a, dy/dt = b, du/dt = c from data on an initial curve; the solution breaks down where the Jacobian of the characteristic map vanishes` |
| 583 | `21ab234b` | `Rule` | `Shock Fitting and Weak Solutions` | `add Rankine-Hugoniot jump along curve x = s(t) with ds/dt = [f]/[u]` |
| 584 | `b6877b6c` | `Rule` | `Rarefaction Fan` | `for u_L < u_R (convex flux) solution u = (f')**(-1)(x/t) between characteristics f'(u_L) t and f'(u_R) t` |
| 585 | `1a0aba7d` | `Rule` | `Equal-Area Rule` | `shock position for inviscid Burgers determined by equal-area construction on multivalued profile` |
| 586 | `77fe214d` | `Rule` | `N-Wave` | `inviscid Burgers with compactly supported data at large t: u ~ (x/t) on abs(x) < sqrt(2*A*t), shocks at +-sqrt(2*A*t)` |
| 587 | `592de0ae` | `Rule` | `Similarity Solutions of the First Kind` | `u = t**(-a)*F(x/t**b) with a, b fixed by symmetry or conservation (heat kernel a = n/2, b = 1/2)` |
| 588 | `f051679c` | `Rule` | `Similarity Solutions of the Second Kind` | `exponents determined by solvability (eigenvalue problem), not by dimensional analysis (e.g., Barenblatt filtration with absorption)` |
| 589 | `4fc12c13` | `Rule` | `Traveling Wave Ansatz` | `u = U(x - c*t) reduces the PDE to an ODE in z = x - c*t; phase-plane analysis for reaction-diffusion fronts` |
| 590 | `a584cb0e` | `Rule` | `Kirchhoff Transformation` | `v = int_0^u k(s) ds linearizes steady nonlinear conduction div(k(u) grad u) = 0 to Laplace's equation` |
| 591 | `1c292b4e` | `Rule` | `Hodograph Transformation` | `swaps dependent and independent variables to linearize 2D steady gas dynamics and some quasilinear systems` |
| 592 | `a4e48db0` | `Rule` | `Legendre Transformation` | `partial Legendre transform converts some 2D Monge-Ampere equations into linear equations` |
| 593 | `95254b3c` | `Rule` | `Lie Point Symmetry Reduction` | `find symmetries, form invariants, reduce to ODE (traveling waves from translations, similarity from scalings)` |
| 594 | `6f1c2a2b` | `Rule` | `Reduction to Heat Equation` | `Burgers by Cole-Hopf; Black-Scholes by logarithmic change; Fokker-Planck for linear drift by Gaussian ansatz` |
| 595 | `35b42b0a` | `Rule` | `Complex Variable Method` | `2D Laplace via analytic functions u = Re f(z); conformal map to simple domains transports Dirichlet problems` |
| 596 | `9e83bd54` | `Rule` | `Schwarz-Christoffel and Riemann Mapping` | `simply connected proper subdomain maps conformally to the disk; Dirichlet problem solved by Poisson integral composed with the map` |
| 597 | `a9fc220a` | `Rule` | `Fourier Series on Disk` | `u(r, theta) = sum r**n*(a_n cos n*theta + b_n sin n*theta) (interior harmonic), r**(-n) (exterior)` |
| 598 | `252cd9f0` | `Rule` | `Spherical Harmonic Expansion` | `u(r, theta, phi) = sum_(l,m) (A_lm*r**l + B_lm*r**(-l-1))*Y_l^m` |
| 599 | `39062225` | `Rule` | `Bessel Expansion in Cylinder` | `u(r, z) = sum A_k*J_0(alpha_k*r/a)*sinh(alpha_k*z/a)` |
| 600 | `775bdc74` | `Rule` | `Eigenfunction Orthogonality in Rectangle` | `sin(m*pi*x/a)*sin(n*pi*y/b) orthogonal with norm a*b/4` |
| 601 | `05fb98d9` | `Rule` | `Integral Equation Reformulation (BIE)` | `boundary integral equation for harmonic problems via layer potentials, reducing dimension by one` |


#### P06.C02 Separation of Variables Eigenfunction Table  (leaves 602..641, 40 leaves)

| ord | key | kind | expression | eigenvalues and eigenfunctions |
|---:|:---|:---|:---|:---|
| | | | **Rectangle and Box (Dirichlet -Delta phi = lambda phi)** | |
| 602 | `84b7d042` | `Row` | `Interval [0, L]` | `lambda_n = (n*pi/L)**2, phi_n = sin(n*pi*x/L), n >= 1` |
| 603 | `e68d701d` | `Row` | `Rectangle [0,a] x [0,b]` | `lambda_mn = pi**2*(m**2/a**2 + n**2/b**2), phi_mn = sin(m*pi*x/a)*sin(n*pi*y/b), m, n >= 1` |
| 604 | `c3198bc0` | `Row` | `Box [0,a] x [0,b] x [0,c]` | `lambda = pi**2*(l**2/a**2 + m**2/b**2 + n**2/c**2), product of sines` |
| 605 | `7d229467` | `Row` | `Square [0, pi]**2` | `lambda = m**2 + n**2; multiplicities r_2-type: lambda = 5 (m, n) = (1,2), (2,1) double; lambda = 50 has multiplicity 3 ((1,7), (7,1), (5,5))` |
| 606 | `4e12aaa4` | `Row` | `Rectangle Neumann` | `lambda_mn = pi**2*(m**2/a**2 + n**2/b**2), phi = cos(m*pi*x/a)*cos(n*pi*y/b), m, n >= 0, lowest lambda = 0 (constant)` |
| 607 | `d332aaed` | `Row` | `Rectangle periodic (torus)` | `lambda = (2*pi)**2*(m**2/a**2 + n**2/b**2), exponentials e**(2*pi*i*(m*x/a + n*y/b)), m, n in Z` |
| | | | **Disk (radius a)** | |
| 608 | `0e1be328` | `Row` | `Dirichlet disk` | `lambda_(m,k) = (j_(m,k)/a)**2, phi = J_m(j_(m,k)*r/a)*(cos(m*theta), sin(m*theta)); m = 0 simple, m >= 1 double` |
| 609 | `712cc5fa` | `Row` | `Dirichlet disk lowest` | `lambda_1 = (2.4048/a)**2 (m = 0), next (3.8317/a)**2 (m = 1, double), (5.1356/a)**2 (m = 2, double), (5.5201/a)**2 (m = 0, k = 2)` |
| 610 | `f8a09128` | `Row` | `Neumann disk` | `lambda = (j'_(m,k)/a)**2 with J_m'(j') = 0; lowest nonzero (1.8412/a)**2 (m = 1), then (3.0542/a)**2 (m = 2), (3.8317/a)**2 (m = 0)` |
| 611 | `67a36418` | `Row` | `Zeros of Bessel functions` | `j_(0,k): 2.4048, 5.5201, 8.6537, 11.7915; j_(1,k): 3.8317, 7.0156, 10.1735; j_(2,k): 5.1356, 8.4172; j_(3,1) = 6.3802` |
| 612 | `159cffa4` | `Row` | `Zeros of J_nu'` | `j'_(1,1) = 1.8412, j'_(2,1) = 3.0542, j'_(0,1) = 3.8317` |
| 613 | `bc17468c` | `Row` | `Annulus a < r < b` | `eigenvalues from J_m(k*a)*Y_m(k*b) - J_m(k*b)*Y_m(k*a) = 0 (Dirichlet)` |
| 614 | `2961ac05` | `Row` | `Sector of angle alpha (radius a)` | `phi = J_(n*pi/alpha)(j*r/a)*sin(n*pi*theta/alpha), eigenvalues (j_(n*pi/alpha,k)/a)**2` |
| 615 | `5a588a42` | `Row` | `Half-disk` | `sector with alpha = pi: orders n = 1, 2, ...` |
| | | | **Ball and Sphere** | |
| 616 | `86ac6413` | `Row` | `Dirichlet ball radius a (3D)` | `lambda = (z_(l,k)/a)**2 with z_(l,k) = zeros of spherical Bessel j_l, i.e. zeros of J_(l + 1/2); phi = j_l(z*r/a)*Y_l^m, degeneracy 2*l + 1` |
| 617 | `511d113d` | `Row` | `Ball l = 0` | `lambda = (n*pi/a)**2, phi = sin(n*pi*r/a)/r` |
| 618 | `19d8cfd7` | `Row` | `Lowest Dirichlet eigenvalue ball` | `lambda_1 = (pi/a)**2 in 3D; (2.4048/a)**2 in 2D; Faber-Krahn minimizer` |
| 619 | `ad379379` | `Row` | `Sphere S**2` | `-Delta_S Y = l*(l + 1)*Y, l = 0, 1, ...; multiplicity 2*l + 1; Y_l^m` |
| 620 | `89375acd` | `Row` | `Sphere S**n` | `eigenvalues l*(l + n - 1), multiplicity (2*l + n - 1)*(l + n - 2)!/(l!*(n - 1)!)` |
| 621 | `25802f79` | `Row` | `Circle S**1` | `eigenvalues m**2, eigenfunctions e**(i*m*theta) (multiplicity 2 for m >= 1)` |
| 622 | `425e4470` | `Row` | `Torus T**2 = R**2/(2*pi*Z)**2` | `eigenvalues m**2 + n**2, e**(i*(m*x + n*y))` |
| | | | **Cylinder and Other Domains** | |
| 623 | `d88bda53` | `Row` | `Solid cylinder radius a, height L (Dirichlet)` | `lambda = (j_(m,k)/a)**2 + (n*pi/L)**2, phi = J_m(j_(m,k)*r/a)*(cos, sin)(m*theta)*sin(n*pi*z/L)` |
| 624 | `061c1329` | `Row` | `Equilateral triangle side s (Dirichlet)` | `lambda = (16*pi**2/(9*s**2))*(m**2 + m*n + n**2), m, n >= 1; lowest 16*pi**2/(3*s**2)` |
| 625 | `166161e3` | `Row` | `Right isosceles triangle legs a` | `lambda = (pi**2/a**2)*(m**2 + n**2), m > n >= 1 (half of square modes antisymmetric about the diagonal)` |
| 626 | `b61e45f1` | `Row` | `Ellipse` | `Mathieu functions in elliptic coordinates (Dirichlet): radial Mathieu equation Ce, Se` |
| 627 | `12ef2671` | `Row` | `Parabolic cylinder coordinates` | `separation gives Weber equation; used for harmonic oscillator and parabolic geometry` |
| 628 | `71f87440` | `Row` | `Separable coordinate systems in R**3` | `Helmholtz equation separates in 11 orthogonal coordinate systems (Eisenhart): Cartesian, circular cylindrical, elliptic cylindrical, parabolic cylindrical, spherical, prolate spheroidal, oblate spheroidal, parabolic, conical, ellipsoidal, paraboloidal` |
| 629 | `b0d6de57` | `Row` | `Helmholtz in spherical coordinates` | `u = (A*j_l(k*r) + B*y_l(k*r))*Y_l^m(theta, phi)` |
| 630 | `8f620936` | `Row` | `Helmholtz in cylindrical coordinates` | `u = (A*J_m(k_r*r) + B*Y_m(k_r*r))*e**(i*m*theta)*e**(i*k_z*z), k_r**2 + k_z**2 = k**2` |
| 631 | `4e18069e` | `Row` | `Laplace in spherical coordinates (axisymmetric)` | `u = sum (A_l*r**l + B_l*r**(-l-1))*P_l(cos theta)` |
| 632 | `d19ba268` | `Row` | `Laplace in cylindrical (axisymmetric)` | `u = (A*I_0(k*r) + B*K_0(k*r))*(cos k*z, sin k*z) or J_0(k*r)*(e**(k*z), e**(-k*z))` |
| 633 | `c0b65e53` | `Row` | `Laplace in polar (2D)` | `u = (A + B*ln r) + sum (c_n*r**n + d_n*r**(-n))*(cos n*theta, sin n*theta)` |
| 634 | `972058fe` | `Row` | `Laplace in wedge 0 < theta < alpha` | `u = r**(n*pi/alpha)*sin(n*pi*theta/alpha); corner singularity r**(pi/alpha) (alpha > pi: reentrant corner singular gradient)` |
| 635 | `80b62191` | `Row` | `Heat on sphere (radial)` | `u = (1/r)*sum b_n*sin(n*pi*r/a)*e**(-D*(n*pi/a)**2*t)` |
| 636 | `a3183647` | `Row` | `Wave on sphere: vibration of sphere surface (S**2)` | `frequencies w_l = c*sqrt(l*(l + 1))/R` |
| 637 | `d9a4414b` | `Row` | `Charged conducting sphere in uniform field E_0` | `phi = -E_0*(r - a**3/r**2)*cos(theta)` |
| 638 | `b52ae30f` | `Row` | `Dielectric sphere in uniform field` | `inside uniform field 3*E_0/(eps_r + 2) (eps_r relative permittivity)` |
| 639 | `a91aa4e9` | `Row` | `Point charge near grounded plane` | `phi = (q/(4*pi*eps_0))*(1/abs(x - y) - 1/abs(x - y*))` |
| 640 | `7c327ae9` | `Row` | `Point charge and grounded sphere radius a at distance d from center` | `image charge -q*a/d at distance a**2/d from center` |
| 641 | `923ff7aa` | `Row` | `Conducting sphere capacitance` | `C = 4*pi*eps_0*a; disk capacitance 8*eps_0*a` |


#### P06.C03 Transform Pairs for PDE Table  (leaves 642..668, 27 leaves)

| ord | key | kind | expression | standard results |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 642 | `4623f647` | `Row` | `Fourier transform of Gaussian` | `e**(-a*x**2) <-> sqrt(pi/a)*e**(-k**2/(4*a))` |
| 643 | `a8199033` | `Row` | `Fourier transform of heat kernel` | `Phi(x, t) <-> e**(-D*k**2*t)` |
| 644 | `6d1e7ae9` | `Row` | `Fourier transform of wave kernel 1D` | `(1/(2c))*H(c*t - abs(x)) <-> sin(c*k*t)/(c*k)` |
| 645 | `5d82b318` | `Row` | `Fourier transform of Poisson kernel half-plane` | `y/(pi*(x**2 + y**2)) <-> e**(-abs(k)*y)` |
| 646 | `6facc28b` | `Row` | `Fourier transform of 1/abs(x) in 3D` | `4*pi/abs(k)**2` |
| 647 | `b11ab5ab` | `Row` | `Fourier transform of e**(-m*r)/(4*pi*r) in 3D` | `1/(k**2 + m**2)` |
| 648 | `596d8901` | `Row` | `Fourier transform of Newtonian kernel in 2D` | `-(1/(2*pi))*ln r <-> 1/abs(k)**2 (up to distribution regularization)` |
| 649 | `b22037af` | `Row` | `Fourier transform of sech` | `sech(x) <-> pi*sech(pi*k/2)` |
| 650 | `fff6aba7` | `Row` | `Fourier transform of sech**2` | `sech**2(x) <-> pi*k/sinh(pi*k/2)` |
| 651 | `5c0ed321` | `Row` | `Hankel transform of Gaussian (order 0)` | `e**(-a*r**2) <-> (1/(2*a))*e**(-k**2/(4*a))` |
| 652 | `caf4c71f` | `Row` | `Hankel transform of e**(-a*r)/r (order 0)` | `1/sqrt(a**2 + k**2)` |
| 653 | `6151328e` | `Row` | `Hankel transform of e**(-a*r) (order 0)` | `a/(a**2 + k**2)**(3/2)` |
| 654 | `f539a797` | `Row` | `Hankel transform of a ring delta (order 0)` | `delta(r - R)/r <-> J_0(k*R)` |
| 655 | `cd6a8ecb` | `Row` | `Laplace transform in time of heat kernel` | `L{Phi(x, t)} = e**(-abs(x)*sqrt(s/D))/(2*sqrt(D*s))` |
| 656 | `a147cdbe` | `Row` | `Laplace transform of erfc(x/(2*sqrt(D*t)))` | `e**(-x*sqrt(s/D))/s` |
| 657 | `612a63cf` | `Row` | `Laplace transform of 1D wave kernel` | `(1/(2c))*e**(-abs(x)*s/c)/s` |
| 658 | `af256822` | `Row` | `Laplace transform of 1/sqrt(pi*t)*e**(-a**2/(4*t))` | `e**(-a*sqrt(s))/sqrt(s)` |
| 659 | `6dc78b3e` | `Row` | `Laplace transform of a/(2*sqrt(pi*t**3))*e**(-a**2/(4*t))` | `e**(-a*sqrt(s))` |
| 660 | `36ed0bf4` | `Row` | `Mellin transform of e**(-x)` | `Gamma(s)` |
| 661 | `3e1942b0` | `Row` | `Mellin transform of 1/(1 + x)` | `pi/sin(pi*s), 0 < Re(s) < 1` |
| 662 | `71cd2f81` | `Row` | `Mellin transform of (1 + x)**(-a)` | `Gamma(s)*Gamma(a - s)/Gamma(a), 0 < Re(s) < a` |
| 663 | `9a740ef6` | `Row` | `Mellin convolution` | `M{f * g} = M f * M g for multiplicative convolution (f * g)(x) = int f(x/y) g(y) dy/y` |
| 664 | `73f271c2` | `Row` | `Dispersion relation from Fourier-Laplace` | `plane wave e**(i*(k*x - w*t)): w(k) from symbol; w real iff dispersive-conservative` |
| 665 | `f3d9e4e0` | `Row` | `Fourier multiplier solution of u_t = i*P(D)u` | `u^(k, t) = e**(i*P(k)*t)*g^(k): Schrodinger P = -k**2, Airy P = k**3 (linear KdV u_t + u_xxx = 0 -> w = -k**3)` |
| 666 | `cc290ac5` | `Row` | `Airy kernel solution of u_t + u_xxx = 0` | `u(x, t) = (3*t)**(-1/3)*int Ai((x - y)/(3*t)**(1/3))*g(y) dy` |
| 667 | `2eeb9220` | `Row` | `Poisson summation for periodic heat kernel` | `sum_n Phi(x + n*L, t) = (1/L)*sum_k e**(-D*(2*pi*k/L)**2*t)*e**(2*pi*i*k*x/L) (Jacobi theta identity)` |
| 668 | `d772e74d` | `Row` | `Jacobi Theta Function` | `theta_3(0, q) = sum q**(n**2); theta_3(0, e**(-pi*s)) = s**(-1/2)*theta_3(0, e**(-pi/s))` |


### Part P07 — QUALITATIVE THEORY, FUNCTIONAL ANALYSIS, SPECTRAL THEORY AND REGULARITY  (leaves 669..759)


#### P07.C01 Functional Analytic and Qualitative Rules  (leaves 669..759, 91 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 669 | `909e4d2c` | `Rule` | `Sobolev Space W^(k,p)(Omega)` | `functions with weak derivatives up to order k in L**p; H**k = W^(k,2); norm (sum_(abs(alpha) <= k) norm(D**alpha u)_p**p)**(1/p)` |
| 670 | `32ff7ee3` | `Rule` | `H_0**1(Omega)` | `closure of C_c**inf(Omega) in H**1; functions vanishing on the boundary in the trace sense` |
| 671 | `16a7fe7d` | `Rule` | `Weak Derivative Definition` | `v = D**alpha u weakly iff int u*D**alpha phi = (-1)**abs(alpha) int v*phi for all test functions phi in C_c**inf` |
| 672 | `0747703e` | `Rule` | `Sobolev Embedding (subcritical)` | `kp < n => W^(k,p) in L**q for p <= q <= p* = n*p/(n - k*p) (continuous), compact for q < p*` |
| 673 | `24d46030` | `Rule` | `Morrey Embedding` | `p > n => W^(1,p) in C^(0, 1 - n/p) (Holder); kp > n => W^(k,p) in C^(k - ceil(n/p), alpha)` |
| 674 | `17a21a6c` | `Rule` | `Gagliardo-Nirenberg-Sobolev Inequality` | `norm(u)_(L**(n/(n-1))) <= C*norm(grad u)_(L**1) for u in C_c**1(R**n), n >= 2; for 1 <= p < n: norm(u)_(p*) <= C*norm(grad u)_p` |
| 675 | `94643c19` | `Rule` | `Sobolev Constant (Talenti)` | `sharp norm(u)_(2*) <= S_n*norm(grad u)_2 with S_n**2 = (1/(pi*n*(n - 2)))*(Gamma(n)/Gamma(n/2))**(2/n), 2* = 2*n/(n - 2), n >= 3` |
| 676 | `ada8785f` | `Rule` | `Rellich-Kondrachov Compactness: bounded Omega with Lipschitz boundary: W^(1,p)` | `L**q compact for q < p*; H**1 -> L**2 compact` |
| 677 | `48f1d285` | `Rule` | `Poincare Inequality` | `norm(u - mean(u))_(L**p) <= C*diam(Omega)*norm(grad u)_p on convex Omega; for u in H_0**1: norm(u)_2 <= norm(grad u)_2/sqrt(lambda_1)` |
| 678 | `f6815eda` | `Rule` | `Optimal Poincare Constant (convex, Payne-Weinberger)` | `norm(u - mean)_2 <= (diam/pi)*norm(grad u)_2` |
| 679 | `27f1c3e3` | `Rule` | `Friedrichs Inequality` | `u in H_0**1(Omega): norm(u)_2 <= C*norm(grad u)_2 with C depending on width in one direction` |
| 680 | `c9ff03c8` | `Rule` | `Hardy Inequality` | `int abs(u)**2/abs(x)**2 <= (4/(n - 2)**2) int abs(grad u)**2 (n >= 3); 1D: int_0^inf (u/x)**2 <= 4 int u'**2` |
| 681 | `a1260a66` | `Rule` | `Trace Theorem: Omega Lipschitz, 1 <= p < inf: trace operator T: W^(1,p)(Omega)` | `L**p(boundary) bounded; T: H**1 -> H**(1/2)(boundary) onto` |
| 682 | `73c9b1e6` | `Rule` | `Extension Theorem: Lipschitz domain: bounded linear extension operator W^(k,p)(Omega)` | `W^(k,p)(R**n) (Stein)` |
| 683 | `266897aa` | `Rule` | `Meyers-Serrin Theorem` | `C**inf(Omega) intersect W^(k,p)(Omega) is dense in W^(k,p)(Omega)` |
| 684 | `98e57d8a` | `Rule` | `Fourier Characterization` | `H**s(R**n) = {u: (1 + abs(xi)**2)**(s/2)*u^ in L**2}; Sobolev embedding H**s in C**0 iff s > n/2` |
| 685 | `ef017cd8` | `Rule` | `Dual Space H**(-1)` | `dual of H_0**1; delta in H**(-s) for s > n/2` |
| 686 | `62de871a` | `Rule` | `Lax-Milgram Theorem` | `bounded coercive bilinear form B on Hilbert space H and f in H* => unique u with B(u, v) = f(v) for all v and norm(u) <= norm(f)/alpha` |
| 687 | `c99d27d9` | `Rule` | `Weak Formulation of Poisson` | `u in H_0**1: int grad u . grad v = int f*v for all v in H_0**1; unique by Riesz for f in H**(-1)` |
| 688 | `d1bd94a7` | `Rule` | `Galerkin Method` | `restrict to finite-dimensional V_h subset V: B(u_h, v_h) = f(v_h); Cea's lemma norm(u - u_h) <= (M/alpha)*inf_(v_h) norm(u - v_h)` |
| 689 | `bbff1c2e` | `Rule` | `Cea's Lemma` | `error of Galerkin solution is quasi-optimal with constant M/alpha (continuity over coercivity); symmetric case sqrt(M/alpha)` |
| 690 | `1ee8a1cb` | `Rule` | `Aubin-Nitsche Duality` | `L**2 error of FEM O(h**(k+1)) for H**1 error O(h**k) with elliptic regularity` |
| 691 | `99e7f777` | `Rule` | `Babuska-Lax-Milgram (Inf-Sup)` | `bilinear B with inf_u sup_v B(u, v)/(norm(u) norm(v)) >= beta > 0 and nondegeneracy => well-posed; basis for mixed methods (Stokes: LBB condition)` |
| 692 | `49129c78` | `Rule` | `Ladyzhenskaya-Babuska-Brezzi (LBB) Condition` | `inf_q sup_v b(v, q)/(norm(v) norm(q)) >= beta; required for stable mixed discretizations of Stokes` |
| 693 | `75034ea9` | `Rule` | `Fredholm Alternative (PDE)` | `for compact K, (I - K)u = f solvable iff f orthogonal to ker(I - K*); for -Delta u - lambda u = f with Dirichlet BC: unique solution iff lambda not an eigenvalue, otherwise solvable iff f orthogonal to eigenspace` |
| 694 | `5f658ccd` | `Rule` | `Dirichlet Eigenvalue Problem: -Delta u = lambda u in Omega, u = 0 on boundary: 0 < lambda_1 < lambda_2 <= ...` | `inf, eigenfunctions orthonormal basis of L**2, lambda_1 simple with positive eigenfunction` |
| 695 | `544815f4` | `Rule` | `Rayleigh-Ritz Principle` | `lambda_1 = min_(u in H_0**1) int abs(grad u)**2/int u**2; lambda_k = min over k-dimensional subspaces of max Rayleigh quotient (Courant-Fischer)` |
| 696 | `c9415096` | `Rule` | `Weyl's Law` | `N(lambda) = #{lambda_k <= lambda} ~ omega_n*vol(Omega)*lambda**(n/2)/(2*pi)**n, so lambda_k ~ 4*pi**2*(k/(omega_n*vol(Omega)))**(2/n)` |
| 697 | `d1e4ecbe` | `Rule` | `Weyl Law Second Term (Ivrii)` | `N(lambda) = (omega_n*vol/(2*pi)**n)*lambda**(n/2) -+ (omega_(n-1)*area(boundary)/(4*(2*pi)**(n-1)))*lambda**((n-1)/2) + o(lambda**((n-1)/2)), minus Dirichlet, plus Neumann` |
| 698 | `e103cbf5` | `Rule` | `Faber-Krahn Inequality` | `among domains of given volume the ball minimizes the first Dirichlet eigenvalue: lambda_1(Omega) >= lambda_1(Omega*) with equality iff ball` |
| 699 | `1d9a91b1` | `Rule` | `Krahn-Szego Inequality` | `among domains of given volume the union of two equal balls minimizes lambda_2 (Dirichlet)` |
| 700 | `abf25a63` | `Rule` | `Payne-Polya-Weinberger Conjecture (Ashbaugh-Benguria)` | `lambda_2/lambda_1 <= (lambda_2/lambda_1)(ball) for Dirichlet; for the disk the ratio is (j_(1,1)/j_(0,1))**2 = 2.539` |
| 701 | `50a73921` | `Rule` | `Szego-Weinberger Inequality` | `among domains of given volume the ball maximizes the first nonzero Neumann eigenvalue mu_1` |
| 702 | `b3ce4cd1` | `Rule` | `Cheeger Inequality` | `lambda_1 >= h**2/4 with h = inf area(boundary of A)/vol(A) (Cheeger constant)` |
| 703 | `0954d595` | `Rule` | `Hearing the Shape of a Drum` | `Weyl asymptotics determine area and perimeter; Kac's question answered negatively (Gordon-Webb-Wolpert isospectral nonisometric planar domains)` |
| 704 | `f30265a9` | `Rule` | `Heat Trace Expansion: sum e**(-lambda_k*t) ~ (4*pi*t)**(-n/2)*(vol + (sqrt(pi*t)/2)*(-area_boundary) + ...) as t` | `0 (Dirichlet minus sign; Minakshisundaram-Pleijel)` |
| 705 | `cc4921f6` | `Rule` | `Nodal Domain Theorem (Courant)` | `k-th eigenfunction has at most k nodal domains; first eigenfunction does not change sign` |
| 706 | `dc65809c` | `Rule` | `Eigenvalue Bounds on Domain Monotonicity` | `Omega_1 subset Omega_2 => lambda_k(Omega_1) >= lambda_k(Omega_2) (Dirichlet)` |
| 707 | `bd8efdba` | `Rule` | `Eigenvalues of Dirichlet Disk/Square Comparison` | `for unit area square lambda_1 = 2*pi**2 = 19.74; unit area disk lambda_1 = pi*j_(0,1)**2 = 18.17` |
| 708 | `d1663696` | `Rule` | `Dirichlet-Neumann Bracketing` | `lambda_k^N <= lambda_k^D, used for Weyl law proofs via cubes` |
| 709 | `a34ec7cb` | `Rule` | `Semigroup Theory` | `C_0-semigroup T(t) on Banach space with generator A = lim_(h->0+) (T(h) - I)/h; norm(T(t)) <= M*e**(w*t); u' = A u, u(0) = u_0 => u = T(t) u_0` |
| 710 | `68c8006d` | `Rule` | `Hille-Yosida Theorem` | `closed densely defined A generates a contraction semigroup iff (0, inf) in resolvent set and norm((lambda - A)**(-1)) <= 1/lambda for lambda > 0` |
| 711 | `6248d382` | `Rule` | `Lumer-Phillips Theorem` | `A dissipative (Re <Au, u> <= 0) with range(lambda - A) = X for some lambda > 0 generates a contraction semigroup` |
| 712 | `ba7ea90c` | `Rule` | `Stone's Theorem` | `A skew-adjoint iff A generates a strongly continuous unitary group e**(t*A); Schrodinger e**(-i*t*H) with H self-adjoint` |
| 713 | `71ad2e2c` | `Rule` | `Analytic Semigroups` | `Laplacian with Dirichlet BC generates an analytic contraction semigroup on L**p, 1 <= p < inf (smoothing)` |
| 714 | `ae174434` | `Rule` | `Trotter Product Formula` | `e**(t*(A + B)) = lim (e**(t*A/n)*e**(t*B/n))**n (strong sense), basis for operator splitting` |
| 715 | `d93d89ee` | `Rule` | `Sectorial Operators and Maximal Regularity` | `u' = A u + f in L**p(0, T; X) with A sectorial: solution norm bounded by norm(f) for Hilbert X (De Simon)` |
| 716 | `e9c0cc7b` | `Rule` | `Mild vs Classical Solutions` | `u(t) = T(t) u_0 + int_0^t T(t - s) f(s) ds is a mild solution; classical if u_0 in D(A) and f regular` |
| 717 | `cea7dbde` | `Rule` | `Lax Equivalence for Evolution PDEs` | `consistent finite-difference scheme for a well-posed linear IVP converges iff stable` |
| 718 | `527bb946` | `Rule` | `Elliptic Regularity (H**2)` | `Delta u = f in L**2, u in H_0**1, Omega convex or C**(1,1) => u in H**2 with norm(u)_(H**2) <= C*norm(f)_2` |
| 719 | `8549a1a0` | `Rule` | `Elliptic Regularity (Interior)` | `L u = f in H**k_loc => u in H**(k+2)_loc; coefficient smoothness required; elliptic regularity => C**inf for C**inf data` |
| 720 | `9a002fe5` | `Rule` | `Schauder Estimates` | `L u = f with Holder coefficients: norm(u)_(C**(2, alpha)) <= C*(norm(f)_(C**alpha) + norm(u)_(C**0)) (interior and boundary versions)` |
| 721 | `bd80994d` | `Rule` | `Calderon-Zygmund L^p Estimates` | `norm(D**2 u)_p <= C*norm(Delta u)_p for 1 < p < inf (fails for p = 1, inf)` |
| 722 | `f5e7240a` | `Rule` | `Agmon-Douglis-Nirenberg` | `L^p and Schauder estimates for elliptic systems up to the boundary` |
| 723 | `443f99ec` | `Rule` | `Harnack Chain` | `positive harmonic functions comparable on compact subsets of connected domains: sup_K u <= C(K, Omega) inf_K u` |
| 724 | `62337e8f` | `Rule` | `Liouville Theorem for Elliptic Systems` | `bounded entire solutions constant under ellipticity (scalar case); fails for some systems` |
| 725 | `a25e08c3` | `Rule` | `Unique Continuation (Carleman)` | `solution of Delta u = 0 vanishing on an open set vanishes identically (real analyticity); for Delta u = V*u with bounded V: weak and strong unique continuation (Aronszajn)` |
| 726 | `91d2d7e4` | `Rule` | `Aronszajn-Cordes` | `nontrivial solutions of abs(Delta u) <= C*(abs(u) + abs(grad u)) cannot vanish to infinite order at a point` |
| 727 | `e62dc047` | `Rule` | `Boundary Regularity` | `C**(1,alpha) domains yield C**(1,alpha) up to boundary; corners of angle alpha give u ~ r**(pi/alpha)` |
| 728 | `41046789` | `Rule` | `Singular Behavior at Reentrant Corner` | `Laplace in domain with interior angle omega > pi: u ~ r**(pi/omega)*sin(pi*theta/omega) so u not in H**2 (e.g. L-shape, omega = 3*pi/2, exponent 2/3)` |
| 729 | `b395cc5d` | `Rule` | `Elliptic Maximum Principle with Zeroth Order` | `L u = a_ij u_ij + b_i u_i + c*u with c <= 0: sup u <= sup boundary u^+ for L u >= 0` |
| 730 | `9c6d22a2` | `Rule` | `Alexandrov-Bakelman-Pucci Estimate` | `L u >= f with c <= 0 in bounded Omega: sup u <= sup_(boundary) u^+ + C*diam(Omega)*norm(f^-)_(L**n)` |
| 731 | `4a4c1625` | `Rule` | `Krylov-Safonov Harnack` | `nondivergence-form uniformly elliptic equations with measurable coefficients satisfy Harnack inequality and Holder regularity` |
| 732 | `ec605778` | `Rule` | `Evans-Krylov Theorem` | `C**(2, alpha) regularity for concave fully nonlinear uniformly elliptic equations F(D**2 u) = 0` |
| 733 | `171e0209` | `Rule` | `Caffarelli Theory` | `regularity for Monge-Ampere strictly convex solutions and fully nonlinear equations; obstacle problem free boundary regularity` |
| 734 | `a55034c3` | `Rule` | `Obstacle Problem` | `min over K = {v >= psi} of (1/2) int abs(grad v)**2 - int f*v; variational inequality; solution C**(1,1); free boundary regular except cusp/singular points (Caffarelli)` |
| 735 | `22628a01` | `Rule` | `Variational Inequality (Stampacchia)` | `B(u, v - u) >= f(v - u) for all v in closed convex K => unique u (Lions-Stampacchia theorem)` |
| 736 | `2af9a29e` | `Rule` | `Euler-Lagrange Equation` | `minimizer of int F(x, u, grad u) dx satisfies -div(F_p) + F_u = 0` |
| 737 | `9b699c43` | `Rule` | `Direct Method of Calculus of Variations` | `coercive weakly lower semicontinuous functional on reflexive Banach space attains its minimum; convex F in p gives weak lower semicontinuity` |
| 738 | `eafcf520` | `Rule` | `Mountain Pass Theorem (Ambrosetti-Rabinowitz)` | `coercive-type geometry plus Palais-Smale gives a critical point of positive energy level; semilinear elliptic existence` |
| 739 | `e0bb6345` | `Rule` | `Moser-Trudinger Inequality` | `n = 2: sup over norm(grad u)_2 <= 1 of int e**(4*pi*u**2) < inf for u in H_0**1(Omega)` |
| 740 | `0f4bca5f` | `Rule` | `Bernstein Theorem` | `entire minimal graphs in R**(n+1) are hyperplanes for n <= 7; counterexamples exist for n >= 8 (Bombieri-De Giorgi-Giusti)` |
| 741 | `0ac8a1dc` | `Rule` | `Ginzburg-Landau Energy Gamma-Limit` | `vortices with energy pi*abs(d)*ln(1/eps)` |
| 742 | `3f740de6` | `Rule` | `Energy Estimates (Hyperbolic)` | `d/dt E(t) <= C*E(t) => E(t) <= E(0)*e**(C*t) (Gronwall) gives uniqueness and continuous dependence` |
| 743 | `af7a4726` | `Rule` | `Energy Method for Parabolic` | `d/dt (1/2) norm(u)_2**2 + int abs(grad u)**2 = int f*u <= ... => bounds in L**inf_t L**2 cap L**2_t H**1` |
| 744 | `00c90246` | `Rule` | `Aubin-Lions Lemma` | `bounded in L**2_t H**1 with time derivative bounded in L**2_t H**(-1) => compact in L**2_t L**2; key for existence by Galerkin` |
| 745 | `cf707af3` | `Rule` | `Galerkin Existence Proof Scheme` | `finite-dimensional ODE approximations, a priori estimates, weak limit, identify nonlinear terms by compactness` |
| 746 | `00013773` | `Rule` | `Finite Speed of Propagation (Energy Proof)` | `E(t; B(x_0, R - c*t)) nonincreasing` |
| 747 | `2e1c4614` | `Rule` | `Decay of Solutions` | `heat kernel norm(u(t))_inf <= (4*pi*D*t)**(-n/2)*norm(g)_1; Strichartz for dispersive; Morawetz estimates for local decay` |
| 748 | `c315f97b` | `Rule` | `Conservation Laws and Entropy` | `d/dt int eta(u) dx <= 0 for convex entropy eta of scalar conservation law (Kruzhkov); dissipation at shocks` |
| 749 | `097926f3` | `Rule` | `Hamilton-Jacobi Viscosity Solutions` | `u continuous with u - phi local max => phi_t + H(grad phi) <= 0 (sub), min => >= 0 (super); comparison and uniqueness (Crandall-Lions)` |
| 750 | `0299c8cb` | `Rule` | `Free Wave Sobolev Conservation` | `norm(u(t))_(H**s) + norm(u_t(t))_(H**(s-1)) is conserved (equivalent norm) for the free wave equation` |
| 751 | `efef6818` | `Rule` | `Besov and Triebel-Lizorkin Spaces` | `refinement scales of function spaces; Littlewood-Paley decomposition used in nonlinear estimates` |
| 752 | `ccf19bbf` | `Rule` | `Kato-Ponce Commutator Estimate` | `norm(J**s(f*g) - f*J**s g)_p <= C*(norm(grad f)_inf*norm(J**(s-1) g)_p + norm(J**s f)_p*norm(g)_inf); used for quasilinear hyperbolic well-posedness` |
| 753 | `66ed2e06` | `Rule` | `Moser Calculus Inequality` | `norm(F(u))_(H**s) <= C(norm(u)_inf)*norm(u)_(H**s) for smooth F with F(0) = 0` |
| 754 | `6e187043` | `Rule` | `Leray Projection` | `P = I - grad Delta**(-1) div projects onto divergence-free fields; Navier-Stokes u_t = nu*Delta u - P(u . grad u)` |
| 755 | `2a1dee87` | `Rule` | `Hodge Decomposition` | `L**2 vector fields = gradient + divergence-free (tangential); Helmholtz-Weyl decomposition` |
| 756 | `817401ce` | `Rule` | `De Rham Theorem (PDE form)` | `vector field is a gradient iff curl-free on simply connected domain; weak form int f . phi = 0 for all div-free phi => f = grad p` |
| 757 | `698dc43a` | `Rule` | `Bogovskii Operator` | `right inverse of div: H_0**1 solution of div v = f for int f = 0, bounded Omega Lipschitz, norm(grad v)_p <= C*norm(f)_p` |
| 758 | `de6ec4fc` | `Rule` | `Korn Inequality` | `norm(grad u)_2**2 <= C*(norm(eps(u))_2**2 + norm(u)_2**2) for symmetric gradient eps; coercivity of elasticity` |
| 759 | `e5b2a769` | `Rule` | `Saint-Venant Principle` | `self-equilibrated load effects decay exponentially from the loaded region (elliptic decay estimate)` |


### Part P08 — NUMERICAL PDE, STOCHASTIC PDE AND PDE IN MACHINE LEARNING  (leaves 760..933)


#### P08.C01 Numerical PDE Rules  (leaves 760..844, 85 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 760 | `408a753a` | `Rule` | `Finite Difference Basics` | `D_+ u = (u_(j+1) - u_j)/h (order 1), D_- u (order 1), D_0 u = (u_(j+1) - u_(j-1))/(2h) (order 2)` |
| 761 | `4b504254` | `Rule` | `Second Derivative Stencil` | `u'' ~ (u_(j+1) - 2*u_j + u_(j-1))/h**2, order 2, truncation error (h**2/12)*u''''` |
| 762 | `38bc8e01` | `Rule` | `Fourth-Order Second Derivative` | `u'' ~ (-u_(j+2) + 16*u_(j+1) - 30*u_j + 16*u_(j-1) - u_(j-2))/(12*h**2), order 4` |
| 763 | `702db817` | `Rule` | `Fourth-Order First Derivative` | `u' ~ (-u_(j+2) + 8*u_(j+1) - 8*u_(j-1) + u_(j-2))/(12*h), order 4` |
| 764 | `76d902ef` | `Rule` | `One-Sided Second-Order Derivative` | `u' ~ (-3*u_j + 4*u_(j+1) - u_(j+2))/(2*h)` |
| 765 | `c4eeb1af` | `Rule` | `Five-Point Laplacian` | `Delta u ~ (u_(i+1,j) + u_(i-1,j) + u_(i,j+1) + u_(i,j-1) - 4*u_(i,j))/h**2, order 2; truncation (h**2/12)*(u_xxxx + u_yyyy)` |
| 766 | `f43e6fef` | `Rule` | `Nine-Point Laplacian` | `(4*(neighbors N,S,E,W) + (diagonals) - 20*u)/(6*h**2); order 4 for harmonic problems with corrected right-hand side f + (h**2/12)*Delta f` |
| 767 | `a38d9a8c` | `Rule` | `Biharmonic 13-Point Stencil` | `Delta**2 u ~ (20*u_0 - 8*(N + S + E + W) + 2*(NE + NW + SE + SW) + (NN + SS + EE + WW))/h**4` |
| 768 | `43d25aa0` | `Rule` | `Discrete Maximum Principle` | `five-point scheme for Poisson satisfies max principle; error O(h**2)` |
| 769 | `7ec2bc7b` | `Rule` | `Eigenvalues of 1D Discrete Laplacian` | `tridiagonal (-1, 2, -1)/h**2 on N interior points: lambda_k = (4/h**2)*sin**2(k*pi*h/2), k = 1..N, h = 1/(N + 1); eigenvectors sin(k*pi*j*h)` |
| 770 | `868b75f6` | `Rule` | `Condition Number of Discrete Laplacian` | `kappa ~ 4/(pi*h)**2 = O(h**-2)` |
| 771 | `667169ca` | `Rule` | `FTCS for Heat` | `u_j^(n+1) = u_j^n + r*(u_(j+1)^n - 2*u_j^n + u_(j-1)^n), r = D*dt/h**2; stable iff r <= 1/2; order O(dt) + O(h**2)` |
| 772 | `5cb08ad1` | `Rule` | `von Neumann Stability` | `substitute u_j^n = G**n*e**(i*k*j*h); stable if abs(G) <= 1 for all k (constant coefficients)` |
| 773 | `9ae4c0b2` | `Rule` | `FTCS Amplification Factor` | `G = 1 - 4*r*sin**2(k*h/2)` |
| 774 | `bf00fddd` | `Rule` | `BTCS (Implicit Euler) for Heat` | `(1 + 2*r)*u_j^(n+1) - r*(u_(j+1)^(n+1) + u_(j-1)^(n+1)) = u_j^n; G = 1/(1 + 4*r*sin**2(k*h/2)); unconditionally stable, O(dt) + O(h**2)` |
| 775 | `14883129` | `Rule` | `Crank-Nicolson for Heat` | `(I - (r/2)*L)u^(n+1) = (I + (r/2)*L)u^n; G = (1 - 2*r*sin**2(k*h/2))/(1 + 2*r*sin**2(k*h/2)); unconditionally stable, O(dt**2) + O(h**2); may oscillate for large r` |
| 776 | `35296b9f` | `Rule` | `Richardson Scheme` | `leapfrog in time for heat equation, unconditionally unstable` |
| 777 | `7db5b308` | `Rule` | `DuFort-Frankel Scheme: explicit unconditionally stable but inconsistent unless dt/h` | `0` |
| 778 | `53bdb07f` | `Rule` | `theta-Method` | `u^(n+1) - u^n = r*(theta*L u^(n+1) + (1 - theta)*L u^n); stable for theta >= 1/2 unconditionally, theta < 1/2 needs r <= 1/(2*(1 - 2*theta))` |
| 779 | `8ba42a5f` | `Rule` | `ADI (Peaceman-Rachford) for 2D Heat` | `half step implicit in x, explicit in y, then swap; unconditionally stable, second order` |
| 780 | `769589cc` | `Rule` | `Douglas-Gunn and Fractional-Step` | `splitting methods with factorized tridiagonal solves in each direction` |
| 781 | `5e9f6788` | `Rule` | `Method of Lines` | `discretize space to get ODE system u' = A_h u; apply an ODE integrator; stability requires h*lambda(A_h) in the stability region` |
| 782 | `ef651cc9` | `Rule` | `Upwind Scheme for u_t + a*u_x = 0 (a > 0)` | `u_j^(n+1) = u_j^n - nu*(u_j^n - u_(j-1)^n), nu = a*dt/h; stable iff 0 <= nu <= 1; first order; modified equation u_t + a*u_x = (a*h/2)*(1 - nu)*u_xx (numerical diffusion)` |
| 783 | `4110e3e7` | `Rule` | `Lax-Friedrichs Scheme` | `u_j^(n+1) = (u_(j+1)^n + u_(j-1)^n)/2 - (nu/2)*(u_(j+1)^n - u_(j-1)^n); stable iff abs(nu) <= 1; first order; G = cos(theta) - i*nu*sin(theta); dissipative` |
| 784 | `92e67bff` | `Rule` | `Lax-Wendroff Scheme` | `u_j^(n+1) = u_j^n - (nu/2)*(u_(j+1) - u_(j-1)) + (nu**2/2)*(u_(j+1) - 2*u_j + u_(j-1)); second order; stable iff abs(nu) <= 1; dispersive oscillations near discontinuities` |
| 785 | `efea1fb2` | `Rule` | `Lax-Wendroff Amplification` | `G = 1 - 2*nu**2*sin**2(theta/2) - i*nu*sin(theta); abs(G)**2 = 1 - 4*nu**2*(1 - nu**2)*sin**4(theta/2)` |
| 786 | `0bd4835f` | `Rule` | `Leapfrog for Advection` | `u_j^(n+1) = u_j^(n-1) - nu*(u_(j+1)^n - u_(j-1)^n); second order, stable for abs(nu) <= 1, non-dissipative, computational mode` |
| 787 | `2bf4ee87` | `Rule` | `Beam-Warming Scheme` | `second-order one-sided upwind (a > 0): involves u_(j-2), u_(j-1), u_j` |
| 788 | `8965b488` | `Rule` | `Courant-Friedrichs-Lewy (CFL) Condition` | `numerical domain of dependence must contain the physical one: abs(a)*dt/h <= 1 for explicit schemes of u_t + a*u_x = 0` |
| 789 | `58db14ac` | `Rule` | `CFL for Wave Equation` | `c*dt/h <= 1 (1D), c*dt/h <= 1/sqrt(n) in n dimensions for standard leapfrog scheme` |
| 790 | `1928348b` | `Rule` | `Leapfrog Wave Scheme` | `u_j^(n+1) = 2*u_j^n - u_j^(n-1) + nu**2*(u_(j+1)^n - 2*u_j^n + u_(j-1)^n); exact at nu = 1 in 1D; second order` |
| 791 | `b6adb95b` | `Rule` | `Numerical Dispersion Relation (Wave Leapfrog)` | `sin(w*dt/2) = nu*sin(k*h/2); phase error ~ (k*h)**2*(1 - nu**2)/24` |
| 792 | `c1a6d3f8` | `Rule` | `Godunov Scheme` | `u_j^(n+1) = u_j^n - (dt/h)*(F(u_j^n, u_(j+1)^n) - F(u_(j-1)^n, u_j^n)) with F from exact Riemann solution; first order, monotone, entropy satisfying` |
| 793 | `cf84391b` | `Rule` | `Godunov Flux for Convex Scalar Flux` | `F(u_l, u_r) = min_(u in [u_l, u_r]) f(u) if u_l <= u_r, max_(u in [u_r, u_l]) f(u) if u_l > u_r` |
| 794 | `a2f47fd6` | `Rule` | `Roe Flux` | `F = (f(u_l) + f(u_r))/2 - (1/2)*abs(A_roe)*(u_r - u_l)` |
| 795 | `681cb220` | `Rule` | `HLL Flux` | `F = (s_R*f_L - s_L*f_R + s_L*s_R*(u_R - u_L))/(s_R - s_L) for s_L < 0 < s_R` |
| 796 | `f746df3f` | `Rule` | `Lax-Friedrichs Flux` | `F = (f_L + f_R)/2 - (h/(2*dt))*(u_R - u_L); Rusanov: local maximal speed` |
| 797 | `19d2b304` | `Rule` | `Engquist-Osher Flux` | `upwind-type flux F = f(0) + int_0^(u_l) max(f', 0) + int_0^(u_r) min(f', 0)` |
| 798 | `45a6ef96` | `Rule` | `Monotone Schemes` | `u_j^(n+1) = H(u_(j-1), u_j, u_(j+1)) nondecreasing in each argument => TVD, L**1-contraction, converge to entropy solution, at most first order (Godunov)` |
| 799 | `efd403b4` | `Rule` | `Harten TVD Condition` | `total variation nonincreasing; Godunov theorem: linear monotone/TVD schemes are at most first order` |
| 800 | `30ecc3e4` | `Rule` | `Flux Limiters and MUSCL` | `second-order TVD via slope limiters minmod, van Leer, superbee: psi(r) = max(0, min(1, r)) (minmod)` |
| 801 | `396dc10a` | `Rule` | `WENO Reconstruction` | `weighted essentially non-oscillatory, fifth order in smooth regions; nonlinear weights from smoothness indicators` |
| 802 | `bde8fcb6` | `Rule` | `Conservative Schemes (Lax-Wendroff Theorem)` | `conservative consistent scheme with converging solutions converges to a weak solution` |
| 803 | `a8e74222` | `Rule` | `Modified Equation Analysis` | `truncation terms of the scheme give the PDE actually solved; even-order terms dissipate, odd-order disperse` |
| 804 | `ffb8b6e6` | `Rule` | `Numerical Viscosity of Upwind` | `nu_num = a*h*(1 - nu)/2` |
| 805 | `8c988373` | `Rule` | `Spectral Method (Fourier)` | `derivative via multiplication by i*k in Fourier space; error decays faster than any power for analytic periodic functions (spectral accuracy); aliasing removed by 2/3 dealiasing rule` |
| 806 | `ca8404e5` | `Rule` | `Chebyshev Collocation` | `nodes x_j = cos(pi*j/N); differentiation matrix D_ij = (c_i/c_j)*(-1)**(i+j)/(x_i - x_j) (i != j), D_ii = -x_i/(2*(1 - x_i**2)) (interior), D_00 = (2*N**2 + 1)/6, D_NN = -(2*N**2 + 1)/6` |
| 807 | `5b941f5e` | `Rule` | `Pseudospectral Method` | `nonlinear terms evaluated in physical space, derivatives in spectral space; split-step Fourier for NLS: apply e**(-i*k**2*dt/2) in Fourier, nonlinear phase in physical space` |
| 808 | `46b25b56` | `Rule` | `Split-Step Fourier for NLS` | `Strang splitting second order` |
| 809 | `6e876ce3` | `Rule` | `Gibbs Phenomenon` | `Fourier partial sums overshoot jump by about 8.95% of the jump (0.0895*jump)` |
| 810 | `77920cf3` | `Rule` | `Finite Element Method` | `weak form on piecewise polynomial space V_h; stiffness matrix K_ij = int grad phi_i . grad phi_j, load b_i = int f*phi_i` |
| 811 | `47778750` | `Rule` | `1D Linear Elements` | `stiffness (1/h)*[[1, -1], [-1, 1]] per element, mass (h/6)*[[2, 1], [1, 2]]; assembled stiffness tridiag (-1, 2, -1)/h, mass tridiag (1, 4, 1)*h/6` |
| 812 | `5c3642f9` | `Rule` | `Linear Triangle Element Stiffness` | `K^e_ij = (b_i*b_j + c_i*c_j)/(4*A_e) with b_i = y_j - y_k, c_i = x_k - x_j; mass (A_e/12)*[[2,1,1],[1,2,1],[1,1,2]]` |
| 813 | `05166d96` | `Rule` | `FEM Error Estimates` | `P_k elements: norm(u - u_h)_(H**1) <= C*h**k*abs(u)_(H**(k+1)), norm(u - u_h)_(L**2) <= C*h**(k+1)*abs(u)_(H**(k+1))` |
| 814 | `d1a16011` | `Rule` | `Superconvergence and Recovery` | `gradient recovery (Zienkiewicz-Zhu) gives O(h**(k+1)) at special points` |
| 815 | `2b989061` | `Rule` | `A Posteriori Error Estimators` | `residual estimator eta_T**2 = h_T**2*norm(f + Delta u_h)_T**2 + sum h_E*norm([d u_h/dn])_E**2; basis for adaptive mesh refinement` |
| 816 | `ab0ab5e5` | `Rule` | `Inverse Estimate and CFL for DG` | `norm(grad v_h) <= C*h**(-1)*norm(v_h); explicit DG time step restricted by dt ~ h/(2*k + 1)` |
| 817 | `cbb12fb5` | `Rule` | `Mass Lumping` | `row-sum diagonal mass matrix for explicit time stepping` |
| 818 | `ad57a364` | `Rule` | `Newmark-beta Method` | `structural dynamics integrator; beta = 1/4, gamma = 1/2 average acceleration is unconditionally stable second order` |
| 819 | `56993449` | `Rule` | `Finite Volume Method` | `cell averages u_i, d/dt u_i = -(F_(i+1/2) - F_(i-1/2))/h conservative; discrete conservation exact` |
| 820 | `090104ff` | `Rule` | `Discontinuous Galerkin (DG)` | `piecewise polynomial space with numerical fluxes at interfaces; for u_t + f(u)_x = 0 the semidiscrete scheme with upwind flux is stable (L**2); order k + 1/2 to k + 1 accuracy; RK-DG time stepping` |
| 821 | `31e168b3` | `Rule` | `Multigrid V-Cycle` | `smooth (Gauss-Seidel/Jacobi damped) then restrict residual, solve coarse, prolongate correction; convergence factor independent of h, cost O(N)` |
| 822 | `69693614` | `Rule` | `Jacobi Iteration for Poisson` | `spectral radius rho = cos(pi*h) (1D, 2D unit square), slow O(h**-2) iterations; Gauss-Seidel rho = cos**2(pi*h); SOR optimal omega = 2/(1 + sin(pi*h)), rho = omega - 1` |
| 823 | `9075620d` | `Rule` | `Conjugate Gradient` | `iterations ~ sqrt(kappa) = O(h**-1) for Poisson; preconditioning by multigrid or incomplete Cholesky reduces` |
| 824 | `62dfaad1` | `Rule` | `Fast Poisson Solver` | `FFT/DST diagonalization of discrete Laplacian on rectangles; O(N log N)` |
| 825 | `0c55ed13` | `Rule` | `Operator Splitting` | `Lie e**(dt*B)*e**(dt*A) first order; Strang second order; Yoshida fourth order` |
| 826 | `1d52994a` | `Rule` | `IMEX Schemes` | `implicit stiff (diffusion), explicit nonlinear (advection); ETD exponential integrators for stiff semilinear PDE` |
| 827 | `eb3d1f3e` | `Rule` | `Runge-Kutta in Time` | `SSP-RK3 (Shu-Osher): u1 = u + dt*L(u); u2 = (3/4)*u + (1/4)*(u1 + dt*L(u1)); u_new = (1/3)*u + (2/3)*(u2 + dt*L(u2)); preserves TVD with forward-Euler CFL` |
| 828 | `86e5dac7` | `Rule` | `Dissipation and Dispersion Analysis` | `scheme amplitude \|G\| vs exact 1 (dissipation), phase error arg G - (-w*dt) (dispersion); upwind dissipative, Lax-Wendroff dispersive-leading, leapfrog neutral` |
| 829 | `70ea1bd7` | `Rule` | `Equivalent Matrix Stability (Lax-Richtmyer)` | `consistent scheme converges iff stable (uniform boundedness of powers of the update operator)` |
| 830 | `0ad5673c` | `Rule` | `Non-reflecting and Absorbing Boundary Conditions` | `Engquist-Majda one-way approximations; perfectly matched layer (PML) with complex coordinate stretching` |
| 831 | `98b7f760` | `Rule` | `Boundary Conditions in FD` | `Neumann by ghost points u_(-1) = u_1 - 2*h*g; Robin by modification of end equation` |
| 832 | `3795a14e` | `Rule` | `Staggered Grids` | `Yee scheme for Maxwell (E and H offset in space and time), second order, divergence preserving; MAC grid for incompressible flow` |
| 833 | `bd3aaa1d` | `Rule` | `Projection Method (Chorin)` | `predict velocity, project to divergence-free by solving Poisson for pressure; first/second order in time` |
| 834 | `1c81dd5c` | `Rule` | `SIMPLE Algorithm` | `semi-implicit pressure-linked correction for steady incompressible flow` |
| 835 | `4ae7b317` | `Rule` | `Lattice Boltzmann Method` | `discrete-velocity BGK, recovers Navier-Stokes with nu = c_s**2*(tau - 1/2)*dt (c_s**2 = 1/3 for D2Q9)` |
| 836 | `5cf23e14` | `Rule` | `Particle-In-Cell and Smoothed Particle Hydrodynamics` | `Lagrangian discretizations for Vlasov and free-surface flows` |
| 837 | `d1981620` | `Rule` | `Level-Set and Fast Marching Methods` | `eikonal solver in O(N log N) by upwind ordered updates` |
| 838 | `93392717` | `Rule` | `Fast Sweeping` | `Gauss-Seidel sweeps in alternating directions for eikonal equation \|grad u\| = 1/f` |
| 839 | `a8ac147c` | `Rule` | `Boundary Element Method` | `discretization of boundary integral equations; dense matrices accelerated by fast multipole O(N)` |
| 840 | `2242ec57` | `Rule` | `Fast Multipole Method` | `Coulomb/Laplace potentials from N sources in O(N) via multipole expansions; error decays geometrically in expansion order` |
| 841 | `f49f8de7` | `Rule` | `Isogeometric and Meshfree Methods` | `NURBS basis in Galerkin; radial basis function collocation (Kansa) for scattered nodes` |
| 842 | `8c5bd9bd` | `Rule` | `Reduced Basis and POD` | `low-dimensional projection of parametrized PDE solutions; error certified by a posteriori bounds` |
| 843 | `e2e43d71` | `Rule` | `Verification Tools` | `convergence order from p = log(e_h/e_(h/2))/log(2); method of manufactured solutions: choose u, compute f = L u` |
| 844 | `148b1db5` | `Rule` | `Courant Number Dependence of Accuracy` | `Lax-Wendroff exact at nu = 1 for advection; upwind exact at nu = 1` |


#### P08.C02 Numerical PDE Table  (leaves 845..880, 36 leaves)

| ord | key | kind | expression | amplification factor, stability condition, order |
|---:|:---|:---|:---|:---|
| | | | **Heat Equation Schemes (r = D*dt/h**2)** | |
| 845 | `a8a1993d` | `Row` | `FTCS` | `G = 1 - 4*r*sin**2(k*h/2); stable r <= 1/2; order (1, 2)` |
| 846 | `6ef2cd69` | `Row` | `BTCS` | `G = 1/(1 + 4*r*sin**2(k*h/2)); unconditionally stable; order (1, 2)` |
| 847 | `095733ac` | `Row` | `Crank-Nicolson` | `G = (1 - 2*r*sin**2(k*h/2))/(1 + 2*r*sin**2(k*h/2)); unconditionally stable; order (2, 2)` |
| 848 | `d5574b9b` | `Row` | `FTCS 2D` | `stable iff r <= 1/4 (r_x + r_y <= 1/2)` |
| 849 | `4aacc0c4` | `Row` | `FTCS in nD` | `stable iff r <= 1/(2*n)` |
| 850 | `2d4aac23` | `Row` | `ADI Peaceman-Rachford` | `unconditionally stable in 2D, second order` |
| 851 | `252e4797` | `Row` | `DuFort-Frankel` | `G roots from (1 + 2*r)*G**2 - 4*r*cos(k*h)*G - (1 - 2*r) = 0; unconditionally stable, inconsistent if dt/h fixed` |
| 852 | `e98e56e9` | `Row` | `Richardson (leapfrog heat)` | `unconditionally unstable` |
| 853 | `07ed3b54` | `Row` | `Fourth-order spatial FTCS` | `stable iff r <= 3/8 (-1/12, 4/3, -5/2 stencil)` |
| | | | **Advection Schemes (nu = a*dt/h)** | |
| 854 | `e9c1f07e` | `Row` | `Upwind` | `G = 1 - nu*(1 - e**(-i*theta)); stable 0 <= nu <= 1; order (1, 1)` |
| 855 | `dcb56097` | `Row` | `Downwind` | `unconditionally unstable for a > 0` |
| 856 | `b995053c` | `Row` | `FTCS advection (central)` | `G = 1 - i*nu*sin(theta); abs(G) > 1 for all nu != 0; unconditionally unstable` |
| 857 | `7cf21740` | `Row` | `Lax-Friedrichs` | `G = cos(theta) - i*nu*sin(theta); stable abs(nu) <= 1; order 1` |
| 858 | `b1568d38` | `Row` | `Lax-Wendroff` | `G = 1 - 2*nu**2*sin**2(theta/2) - i*nu*sin(theta); stable abs(nu) <= 1; order 2` |
| 859 | `ff031f2d` | `Row` | `Leapfrog` | `G**2 + 2*i*nu*sin(theta)*G - 1 = 0; abs(G) = 1 for abs(nu) <= 1; order 2` |
| 860 | `13954d20` | `Row` | `Beam-Warming` | `stable 0 <= nu <= 2; order 2` |
| 861 | `76f0f568` | `Row` | `Fromm` | `average of Lax-Wendroff and Beam-Warming; stable 0 <= nu <= 1, order 2` |
| 862 | `ff78c32d` | `Row` | `Implicit upwind` | `G = 1/(1 + nu*(1 - e**(-i*theta))); unconditionally stable` |
| 863 | `68e6100d` | `Row` | `Box (Wendroff) scheme` | `implicit, unconditionally stable, second order, nondissipative` |
| 864 | `b5bdd568` | `Row` | `Semi-Lagrangian` | `unconditionally stable; trace characteristics back, interpolate; accuracy by interpolation degree` |
| | | | **Wave Equation Schemes** | |
| 865 | `ec21cf25` | `Row` | `Leapfrog (standard)` | `stable c*dt/h <= 1; exact on grid for nu = 1 in 1D` |
| 866 | `13c86c08` | `Row` | `Newmark (beta = 1/4, gamma = 1/2)` | `unconditionally stable, second order, no numerical damping` |
| 867 | `666ca701` | `Row` | `Lax-Wendroff on first-order system` | `stable abs(nu) <= 1` |
| 868 | `8a3fc7b7` | `Row` | `Yee scheme (Maxwell 3D)` | `stable c*dt <= 1/sqrt(1/dx**2 + 1/dy**2 + 1/dz**2)` |
| | | | **Reference Values** | |
| 869 | `ec827097` | `Row` | `Gibbs overshoot` | `approx 8.95% of jump (1.0895 for unit jump partial sums)` |
| 870 | `4ecffc12` | `Row` | `Optimal SOR parameter` | `omega_opt = 2/(1 + sqrt(1 - rho_J**2))` |
| 871 | `142d844b` | `Row` | `Discrete Poisson eigenvalues 2D` | `lambda_(jk) = (4/h**2)*(sin**2(j*pi*h/2) + sin**2(k*pi*h/2))` |
| 872 | `2e07ecea` | `Row` | `Spectral radius of Jacobi 2D` | `cos(pi*h)` |
| 873 | `86cbc92d` | `Row` | `Gauss-Seidel` | `spectral radius cos**2(pi*h), twice as fast as Jacobi` |
| 874 | `e35a2a67` | `Row` | `Stencil table: u_x` | `forward (u_1 - u_0)/h order 1; central (u_1 - u_(-1))/(2h) order 2; (-u_2 + 8u_1 - 8u_(-1) + u_(-2))/(12h) order 4` |
| 875 | `05f04ecd` | `Row` | `Stencil table: u_xx` | `(u_1 - 2u_0 + u_(-1))/h**2 order 2; (-u_2 + 16u_1 - 30u_0 + 16u_(-1) - u_(-2))/(12h**2) order 4` |
| 876 | `0e4be6ef` | `Row` | `Stencil table: u_xxx` | `(u_2 - 2u_1 + 2u_(-1) - u_(-2))/(2h**3) order 2` |
| 877 | `187bffb5` | `Row` | `Stencil table: u_xxxx` | `(u_2 - 4u_1 + 6u_0 - 4u_(-1) + u_(-2))/h**4 order 2` |
| 878 | `a13b0b89` | `Row` | `FEM 1D P1 on uniform mesh (Poisson)` | `reproduces the three-point finite-difference stencil for constant f` |
| 879 | `faed9f78` | `Row` | `Courant number for 2D advection` | `dt <= h/(abs(a) + abs(b)) for upwind-type schemes` |
| 880 | `c6ba8030` | `Row` | `Mesh Peclet number` | `Pe_h = a*h/(2*D); central scheme for advection-diffusion oscillates for Pe_h > 1` |


#### P08.C03 Stochastic PDE and Machine-Learning PDE Rules  (leaves 881..933, 53 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 881 | `03260125` | `Rule` | `Stochastic Heat Equation (Additive Noise)` | `u_t = u_xx + xi(x, t) (space-time white noise): mild solution u = P_t u_0 + int_0^t int p_(t-s)(x - y) W(ds dy); Holder 1/4 - eps in time, 1/2 - eps in space (1D)` |
| 882 | `2c10932c` | `Rule` | `Stochastic Heat Equation Dimension` | `function-valued solution only for n = 1; in n >= 2 white-noise forcing requires colored noise or renormalization` |
| 883 | `c3ac8882` | `Rule` | `Mild Solution (Walsh)` | `u(t, x) = int p_t(x - y) u_0(y) dy + int_0^t int p_(t-s)(x - y) sigma(u(s, y)) W(ds, dy)` |
| 884 | `02a7261c` | `Rule` | `Stochastic Burgers and KPZ Equation` | `h_t = nu*h_xx + (lambda/2)*h_x**2 + sqrt(D)*xi; Cole-Hopf Z = e**(lambda*h/(2*nu)) solves the stochastic heat equation with multiplicative noise` |
| 885 | `a53b7c81` | `Rule` | `KPZ Scaling` | `height fluctuations of size t**(1/3) with Tracy-Widom statistics (GUE or GOE depending on geometry); growth exponent 1/3, roughness exponent 1/2, dynamic exponent 3/2` |
| 886 | `4d9cb65c` | `Rule` | `Hairer Regularity Structures / Gubinelli Paracontrolled Calculus` | `well-posedness of singular SPDEs (KPZ, Phi**4_3, generalized PAM) by renormalization` |
| 887 | `677ad397` | `Rule` | `Phi**4_2 and Phi**4_3 Models` | `dynamic Phi**4: u_t = Delta u - u**3 + xi with Wick renormalization (mass counterterm infinite in 2D logarithmically, 3D needs second-order counterterms)` |
| 888 | `78a97b8d` | `Rule` | `Zakai Equation` | `filtering: dp = L* p dt + p*h dY (unnormalized conditional density); linear SPDE; Kushner-Stratonovich is the normalized nonlinear version` |
| 889 | `06c4a43b` | `Rule` | `Kalman-Bucy as Zakai` | `Gaussian solution with mean and covariance following Riccati and linear equations` |
| 890 | `e20c319f` | `Rule` | `Stochastic Navier-Stokes` | `du = (nu*Delta u - P(u . grad u)) dt + dW; ergodicity with degenerate noise (Hairer-Mattingly)` |
| 891 | `23aec000` | `Rule` | `Stochastic Allen-Cahn / Ginzburg-Landau` | `noise-driven nucleation; Freidlin-Wentzell large deviation action int abs(u_t - F(u))**2` |
| 892 | `0aec15e2` | `Rule` | `Dean-Kawasaki Equation` | `density of interacting Brownian particles: rho_t = (1/2)*Delta rho + div(rho*grad(V * rho)) + div(sqrt(rho)*xi)/sqrt(N)` |
| 893 | `a9e97274` | `Rule` | `McKean-Vlasov Equation` | `dX = b(X, mu_t) dt + sigma dW, mu_t = law(X_t): nonlinear Fokker-Planck p_t = -div(b(x, p)*p) + (sigma**2/2)*Delta p; propagation of chaos` |
| 894 | `ecccdcc8` | `Rule` | `Wiener Chaos Expansion` | `Cameron-Martin decomposition of L**2 functionals of white noise by Hermite polynomials; used for SPDE solutions` |
| 895 | `8919d664` | `Rule` | `Karhunen-Loeve Expansion` | `random field u(x, omega) = sum sqrt(lambda_k)*phi_k(x)*xi_k(omega) with covariance eigenpairs; truncation for uncertainty quantification` |
| 896 | `8ef950c0` | `Rule` | `Polynomial Chaos / Stochastic Galerkin` | `expand in orthogonal polynomials of random inputs (Hermite-Gaussian, Legendre-uniform: Wiener-Askey scheme)` |
| 897 | `5d8efcc2` | `Rule` | `Monte Carlo Convergence` | `error O(M**(-1/2)) in number of samples independent of dimension; multilevel Monte Carlo reduces cost to O(eps**-2)` |
| 898 | `3e7584a7` | `Rule` | `Feynman-Kac for PDE` | `u(x, t) = E[g(X_T) \| X_t = x] for u_t + b.grad u + (1/2) tr(a D**2 u) = 0; Monte Carlo for high-dimensional PDE` |
| 899 | `c8b7154c` | `Rule` | `Backward SDE (BSDE) and Semilinear PDE` | `Y_t = u(t, X_t), Z_t = sigma^T grad u: nonlinear Feynman-Kac (Pardoux-Peng) for u_t + L u + f(u, sigma grad u) = 0` |
| 900 | `0fd7bd3d` | `Rule` | `Deep BSDE Method (Han-Jentzen-E)` | `neural network approximates Z_t at time steps; trains to match terminal condition; solves PDEs in 100 dimensions` |
| 901 | `c4f4e0c6` | `Rule` | `Physics-Informed Neural Network (PINN)` | `u_theta; loss L = L_data + lambda_r*(1/N_r)*sum abs(F[u_theta](x_i))**2 + lambda_b*(1/N_b)*sum abs(B[u_theta](x_j) - g_j)**2 with F residual of PDE and B boundary operator` |
| 902 | `68e8ac16` | `Rule` | `PINN Residual Examples` | `heat F = u_t - D*u_xx; Burgers F = u_t + u*u_x - nu*u_xx; Poisson F = Delta u + f; derivatives by automatic differentiation` |
| 903 | `e335529c` | `Rule` | `PINN Failure Modes` | `spectral bias, loss imbalance, stiff or high-frequency problems; remedies: adaptive weights, causal training, Fourier features` |
| 904 | `3ea2a001` | `Rule` | `Deep Ritz Method` | `minimize variational energy (E[u] = int (1/2) abs(grad u)**2 - f*u) with neural network ansatz, Dirichlet BC by penalty` |
| 905 | `4d714c26` | `Rule` | `Weak Adversarial Network (WAN)` | `min-max over u and test function network for weak formulation` |
| 906 | `1ad4424d` | `Rule` | `Fourier Neural Operator (FNO): v_(t+1)(x) = sigma(W*v_t(x) + F**(-1)(R_phi . F(v_t))(x)); learns solution operator a` | `u between function spaces; resolution-invariant; keeps lowest k_max Fourier modes` |
| 907 | `7412f96b` | `Rule` | `DeepONet` | `G(u)(y) ~ sum_k b_k(u(x_1), ..., u(x_m)) t_k(y) (branch and trunk networks); universal approximation theorem for operators (Chen-Chen)` |
| 908 | `d2be6d2a` | `Rule` | `Neural Operator Universal Approximation` | `continuous operators between Banach spaces approximated on compact sets by FNO/DeepONet architectures` |
| 909 | `13f0fcdc` | `Rule` | `Graph Neural PDE Solvers and Mesh Networks` | `message passing as discretized operators (MeshGraphNets)` |
| 910 | `d0eba191` | `Rule` | `Diffusion Models and Fokker-Planck` | `forward SDE dx = f dt + g dW gives p_t solving Fokker-Planck p_t = -div(f*p) + (g**2/2)*Delta p; score s = grad log p_t; reverse SDE uses score` |
| 911 | `d11b623d` | `Rule` | `Score Matching Objective` | `E_t E_(x_0) E_(x_t \| x_0) lambda(t)*abs(s_theta(x_t, t) - grad_(x_t) log p_(t\|0)(x_t \| x_0))**2 (denoising score matching)` |
| 912 | `68355149` | `Rule` | `Variance-Preserving Diffusion` | `dx = -(1/2)*beta(t)*x dt + sqrt(beta(t)) dW; perturbation kernel N(x_0*e**(-(1/2) int beta), (1 - e**(-int beta)) I)` |
| 913 | `70a23c2c` | `Rule` | `Variance-Exploding Diffusion` | `dx = sqrt(d sigma**2/dt) dW; kernel N(x_0, (sigma(t)**2 - sigma(0)**2) I)` |
| 914 | `12c11c1f` | `Rule` | `Optimal Transport Monge-Ampere` | `Brenier map T = grad phi with phi convex, det(D**2 phi(x)) = rho_0(x)/rho_1(grad phi(x)); Monge cost c = abs(x - y)**2/2` |
| 915 | `0c3626d6` | `Rule` | `Benamou-Brenier Formula` | `W_2**2(rho_0, rho_1) = min int_0^1 int rho*abs(v)**2 dx dt s.t. rho_t + div(rho*v) = 0; fluid-mechanics formulation of optimal transport` |
| 916 | `d3df8751` | `Rule` | `Kantorovich Duality` | `sup over (phi, psi) with phi(x) + psi(y) <= c(x, y) of int phi d rho_0 + int psi d rho_1 = min over couplings of int c d pi` |
| 917 | `055c25a4` | `Rule` | `Sinkhorn Algorithm` | `entropic regularized OT solved by alternating scaling u = a./(K*v), v = b./(K^T*u) with Gibbs kernel K = e**(-C/eps)` |
| 918 | `765c3626` | `Rule` | `Wasserstein Gradient Flows` | `rho_t = div(rho*grad(delta F/delta rho)): F = int rho ln rho gives heat equation; F = int V rho gives drift; F = (1/(m - 1)) int rho**m gives porous medium` |
| 919 | `d09cd56e` | `Rule` | `Mean-Field Games (Lasry-Lions)` | `-u_t - nu*Delta u + H(x, grad u) = F(x, m), m_t - nu*Delta m - div(m*H_p(x, grad u)) = 0, m(0) = m_0, u(T) = G(x, m(T)); backward HJB coupled to forward Fokker-Planck` |
| 920 | `f752e6c2` | `Rule` | `Hamilton-Jacobi-Bellman Equation` | `-V_t = inf_u {L(x, u) + grad V . f(x, u) + (1/2) tr(sigma sigma^T D**2 V)}; V(T) = g; optimal feedback u* attains inf` |
| 921 | `993aeced` | `Rule` | `Linear-Quadratic HJB` | `V = x^T*P(t)*x + c(t): Riccati ODE for P; closed-form feedback u = -R**(-1) B^T P x` |
| 922 | `87f69cab` | `Rule` | `Merton Problem` | `HJB for power utility has power-form value function; optimal constant risky fraction (mu - r)/(gamma*sigma**2)` |
| 923 | `bff94424` | `Rule` | `Hopf-Lax and Neural Solvers for Hamilton-Jacobi` | `u(x, t) = min_y (g(y) + t*L((x - y)/t)); neural/Hopf-based solvers avoid the curse of dimensionality for convex Hamiltonians` |
| 924 | `9dabec45` | `Rule` | `Neural Tangent Kernel for PDEs` | `PINN training dynamics linearized: d theta/dt = -grad L; eigenvalue disparities between boundary and residual kernels explain slow convergence` |
| 925 | `68da4162` | `Rule` | `Physics-Constrained Priors` | `Hamiltonian / Lagrangian neural networks enforce conservation; symmetry-equivariant architectures encode PDE symmetries` |
| 926 | `9f7343ef` | `Rule` | `Lie Symmetry Data Augmentation` | `apply group transformations preserving the PDE (translations, scalings, Galilean boosts) to augment datasets` |
| 927 | `135bf7e2` | `Rule` | `Koopman and Dynamic Mode Decomposition for PDE` | `spatial discretizations approximated by linear operators on observables; eigenvalues give growth/decay/frequency` |
| 928 | `2ab05d35` | `Rule` | `Sparse Regression PDE-FIND` | `u_t = Theta(u, u_x, u_xx, ...) Xi with sparse Xi recovers Burgers, KdV, Navier-Stokes from data` |
| 929 | `82e6037a` | `Rule` | `Neural Closure and Super-Resolution Models` | `learn subgrid terms for coarse PDE solvers` |
| 930 | `f972dd64` | `Rule` | `Differentiable Physics and Adjoint PDE Optimization` | `gradients through PDE solvers by adjoint equation; shape optimization with adjoint of Poisson/Stokes/Navier-Stokes` |
| 931 | `26087153` | `Rule` | `Adjoint Method for PDE-Constrained Optimization` | `min J(u, m) s.t. F(u, m) = 0: Lagrangian L = J + <lambda, F>; adjoint F_u^T lambda = -J_u; gradient dJ/dm = J_m + F_m^T lambda` |
| 932 | `a6be1980` | `Rule` | `Inverse Problems and Regularization` | `Tikhonov min norm(A m - d)**2 + alpha*norm(m)**2; Bayesian posterior exp(-misfit - prior); ill-posedness of backward heat and Cauchy problem for Laplace` |
| 933 | `bbe5a9d2` | `Rule` | `Calderon Problem` | `determining conductivity from the Dirichlet-to-Neumann map; unique in n >= 3 (Sylvester-Uhlmann), 2D (Astala-Paivarinta); Calderon-type EIT` |


# 17. REGENERATION
Rebuild `.vpde` from `pde.md` whenever the embedded SHA-256 (§16.3) changes.
