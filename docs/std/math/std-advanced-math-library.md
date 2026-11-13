# STANDARD ADVANCED MATHEMATICS PACKAGE SPECIFICATION ($std::advmath / pkg: std-advmath)

- **NOTE**: This specification defines the **`std-advmath` (`$std::advmath`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.advmath" get .` or `$import: $std::advmath;`).
- **NOTE**: **`std-advmath`** is a **6-member Standard Library Package Collection plus this umbrella file** (7 spec files in total) sharing a single `$pkg` manifest, unified IEEE/arbitrary-precision solver tolerances, a common convergence/diagnostic vocabulary and `$stmac` convergence orchestration across **17 sub-namespaces**: `limits`, `diff`, `integrate` (limits/continuity, forward/reverse auto-diff & fractional calculus, 1D/ND/oscillatory/QMC integration), `geometry_measure`, `fields`, `spatial` (mensuration, scalar/vector/tensor fields, `scipy.spatial`), `diff_eq` (ODE/stiff/DAE/BVP/PDE/DDE/SDE), `roots`, `optimize`, `odr` (root finding, deterministic/constrained/global optimisation, orthogonal distance regression), `series_expansions`, `sequences_series`, `approx`, `special` (power series, Faulhaber sums, interpolation/approximation, special functions), `combinatorics_prob`, `cluster` (permutations/combinations, `scipy.stats`, `scipy.cluster`), and the umbrella-owned `validated` (interval/affine/multiprecision, Section 5).
- **NOTE (execution model)**: numerical kernels are pure-local `COMPUTE` (they never park the calling routine and are never one of the minimal `SYNC-GATE`s). Every long-running solver entry point additionally has an `*_async` form that returns `$handle[T]` and completes through `$intr` / `$intr_cycle` (Section 3.3). The only `SYNC-GATE`s a solver can touch are engine-owned: the atomic `__pipeline__` slot commit when a `$pl` stage hands a buffer over, and the TLB/page-table commit when a `$vmem` slab grows. Neither is user-callable. See Section 3.3 for the per-class table.
- **NOTE (memory)**: `$vmem` has six canonical tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`); tier aliases resolve per [`containers-and-constants.md`](../../conventions/containers-and-constants.md). Solver workspaces default to `$tier2_dram`; inner loops (stage buffers, Krylov bases below 256 KiB, L-BFGS history) are placed in `$tier0_cache`; GPU-resident batches use `$tier1_vram`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders are never used in library code.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`, [`state-machines.md`](../../conventions/state-machines.md) Section 14).
- > **PENDING CONVENTION (R2-D1-05)**: examples in this package use matrix/array helper names (`Mat::from_rows`, `Mat.at(i, j)`, `linspace`, `eye`, `zeros_mat`, `$arr.map`, `clamp`) whose exact std spellings are owned by [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) and the `std-linalg-*` members; they are used consistently here and must be reconciled in the audit.

---

## Table of Contents

1. [Package manifest, member collection & `$default` registration](#1-package-manifest-pkg-member-file-collection--default-registration)
2. [Shared solver precision, diagnostics & convergence types](#2-shared-solver-precision-diagnostics--convergence-types)
3. [Package solver state machine, execution classes & `$export` manifest](#3-package-solver-state-machine-stmac-execution-classes--unified-export-manifest)
4. [Package-wide end-to-end worked examples](#4-package-wide-end-to-end-worked-examples)
5. [Validated interval arithmetic, affine forms & arbitrary-precision promotion](#5-validated-interval-arithmetic-affine-forms--arbitrary-precision-promotion-stdadvmathvalidated)
6. [Complete API reference addendum: multiprecision context, interval transcendentals, errors, determinism & benchmarks](#6-complete-api-reference-addendum--multiprecision-context-interval-transcendentals-errors--benchmarks)
7. [Migration table and parity ledger summary](#7-migration-table-c--c--java--python--rust---vetra)

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER FILE COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-advmath Package Architecture ($default Scope -> AVX-512/SVE2, $vmem.$tier0_cache/$tier1_vram, $pl)   |
|                                                                                                          |
|  [std-advanced-math-library.md]          Umbrella $pkg: "std-advmath", SolverContext, $stmac FSM, $export|
|   ├── std-advmath-calculus-limits-library.md   ::limits, ::diff, ::integrate                             |
|   ├── std-advmath-geometry-fields-library.md   ::geometry_measure, ::fields, ::spatial                   |
|   ├── std-advmath-diffeq-library.md            ::diff_eq (IVP, Stiff BDF/Radau, DAE, BVP, PDE, DDE, SDE) |
|   ├── std-advmath-roots-optimize-library.md    ::roots, ::optimize, ::odr (L-BFGS/SLSQP/LP/CMA-ES/ODR)   |
|   ├── std-advmath-series-approx-library.md     ::series_expansions, ::sequences_series, ::approx, ::special|
|   └── std-advmath-combinatorics-prob-library.md::combinatorics_prob, ::cluster (P/C, Bayes, stats)       |
|  [umbrella-owned]                            ::validated (Interval64, AffineForm, MultiPrecisionContext)  |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-advmath`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | Package Umbrella (`$std::advmath`), `validated` | `$pkg` manifest, `SolverPrecision`, `SolverTolerance`, `SolverReport`, `ConvergenceStatus`, `CancelToken`, `$stmac: advmath_solver_convergence_fsm`, package `$export`, `Interval64`/`AffineForm`/`MultiPrecisionContext`, multi-module worked examples |
| **2** | [`std-advmath-calculus-limits-library.md`](std-advmath-calculus-limits-library.md) | `limits`, `diff`, `integrate` | Directional/infinite limits, L'Hôpital/Laurent/Wynn–Epsilon, continuity/path-limits; `Dual64`/`HyperDual`/`RevTape` Auto-Diff, finite/complex-step diff, Fractional calculus; `GK15`/`21`/`61`, Romberg, Chebyshev/Hermite/Laguerre, Tanh–Sinh, Filon/Levin, `dblquad`/`nquad`, Smolyak, `Sobol`/`VEGAS`, flux/contour |
| **3** | [`std-advmath-geometry-fields-library.md`](std-advmath-geometry-fields-library.md) | `geometry_measure`, `fields`, `spatial` | Arc length, curvature/torsion, Frenet–Serret; 2D Shoelace/Green area; Surface/Mesh volume; Vector fields & Helmholtz–Hodge; Full `scipy.spatial` (`KDTree`, `Delaunay`, `Voronoi`, `ConvexHull`, `distance`, `Rotation`/`Slerp`/`RigidTransform`) |
| **4** | [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) | `diff_eq` | `Euler`, `RK4`, `RK23`/`RK45`/`DOP853`/`LSODA`, Symplectic, Stiff `BDF(1..5)`/`RadauIIA5`/`Rodas4`, Index-1 `DAE`, `solve_ivp`/`odeint`/`solve_bvp`, `PDE`, `DDE`, `SDE` |
| **5** | [`std-advmath-roots-optimize-library.md`](std-advmath-roots-optimize-library.md) | `roots`, `optimize`, `odr` | `Bisection`..`TOMS748`, `AberthEhrlich`, `Broyden`/`PowellHybrid`; Full `scipy.optimize` (`minimize`, `least_squares`, `curve_fit`, `linprog`, `milp`, `CMAES`/`SHGO`/`DE`), and full `scipy.odr` (`ODR`, `Model`, `Data`, `RealData`) |
| **6** | [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) | `series_expansions`, `sequences_series`, `approx`, `special` | `taylor_series`/`maclaurin_series`/`laurent_series`; Faulhaber summations; Full `scipy.interpolate` (`interp1d`, `CubicSpline`, `BSpline`, `RegularGridInterpolator`, `RBFInterpolator`, `PCHIP`/`Akima`/`AAA`) & full `scipy.special` |
| **7** | [`std-advmath-combinatorics-prob-library.md`](std-advmath-combinatorics-prob-library.md) | `combinatorics_prob`, `cluster` | Factorials, `P(n,k)`, `C(n,k)`, `Stirling`/`Catalan`, `BayesUpdater`, full `scipy.stats` (`rv_continuous`/`discrete`/`histogram`, `qmc`, hypothesis tests, KDE/bootstrap), and full `scipy.cluster` (`vq`/`kmeans`, `hierarchy`/`linkage`/`dendrogram`) |

Sibling packages the collection builds on (not part of it): [`std-math-library.md`](std-math-library.md) (scalar elementary/special functions, `MathError`), [`std-numerics-library.md`](std-numerics-library.md) (float/decimal/fraction/rounding primitives), [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) and the `std-linalg-*` members (matrices, decompositions, sparse), [`std-transforms-library.md`](std-transforms-library.md) (FFT, Laplace, Z), [`std-signals-library.md`](std-signals-library.md), [`std-science-library.md`](../science/std-science-library.md) and the consumer [`std-control-library.md`](std-control-library.md).

## 1.2 Declarative `$pkg` Manifest & Prelude Registration
```vetra
$pkg: {
    $name: "std-advmath",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language & Scientific Computing Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-advmath-calculus-limits-library.md",
            "std-advmath-geometry-fields-library.md",
            "std-advmath-diffeq-library.md",
            "std-advmath-roots-optimize-library.md",
            "std-advmath-series-approx-library.md",
            "std-advmath-combinatorics-prob-library.md"
        ]
    },

    $dependencies: {
        "std-math":       "$default",
        "std-linalg":     "$default",  # Bridged as $std::advmath::linalg, tensors & poly
        "std-science":    "$default",  # Physical sciences consumer (kinematics/EM/thermo/EE/optics/quantum)
        "std-numerics":   "$default",
        "std-simd":       "$default",
        "std-transforms": "$default",
        "std-signals":    "$default"
    },

    $features: {
        "default":    ["autodiff", "quadrature", "fields", "diffeq", "roots", "optimize", "series", "prob"],
        "validated":  ["interval", "affine", "multiprecision"],      # opt-in: Interval64, AffineForm, MultiPrecisionContext
        "gpu_accel":  ["$tier1_vram", "mc_vegas_parallel", "fem_sparse_cuda_rocm"],
        "bitexact":   ["fixed_reduction_order", "no_fma_contraction"] # Reproducibility::BitExact is the default for $test
    }
}

# Importing either the entire std-advmath package or individual member sub-libraries:
at $env:$path::$default <- "std.advmath" get .
at $env:$path::$default <- "std.advmath.calculus" get { "Dual64", "RevTape", "limit_eval", "quad_gk" }
at $env:$path::$default <- "std.advmath.fields" get { "VectorField", "curl", "divergence", "helmholtz_hodge_decompose" }
at $env:$path::$default <- "std.advmath.diffeq" get { "DormandPrinceRK45", "RadauIIA5", "BvpCollocation" }
at $env:$path::$default <- "std.advmath.roots_opt" get { "BrentQ", "AberthEhrlich", "LBFGS", "SLSQP", "CMAES" }
at $env:$path::$default <- "std.advmath.series_approx" get { "taylor_series", "maclaurin_series", "ExpansionCatalog", "sum_powers_faulhaber", "AAA" }
at $env:$path::$default <- "std.advmath.prob" get { "permutations_count", "combinations_count", "BayesUpdater", "NormalDist" }
at $env:$path::$default <- "std.advmath.validated" get { "Interval64", "AffineForm", "MultiPrecisionContext", "ValidatedNumericsEngine" }
```

### 1.2.1 Import-key to namespace map

The `at $env:$path::$default <- "<key>"` import keys are flat file-level keys; the `$std::advmath::<ns>` paths are the namespace names used inside code. They are different spellings of the same sub-library and must not be mixed in one `$export`.

| Import key | Namespace path(s) | Member file |
| :--- | :--- | :--- |
| `std.advmath` | `$std::advmath` (all) | all |
| `std.advmath.calculus` | `$std::advmath::limits`, `::diff`, `::integrate` | #2 |
| `std.advmath.fields` | `$std::advmath::geometry_measure`, `::fields`, `::spatial` | #3 |
| `std.advmath.diffeq` | `$std::advmath::diff_eq` | #4 |
| `std.advmath.roots_opt` | `$std::advmath::roots`, `::optimize`, `::odr` | #5 |
| `std.advmath.series_approx` | `$std::advmath::series_expansions`, `::sequences_series`, `::approx`, `::special` | #6 |
| `std.advmath.prob` | `$std::advmath::combinatorics_prob`, `::cluster` | #7 |
| `std.advmath.validated` | `$std::advmath::validated` | this file |

> **PENDING CONVENTION (R2-D1-01)**: the corpus uses both the flat import keys above and `$std::advmath::<ns>` paths (and the diffeq/roots files' own examples use `$import: {...} $from "$std::advmath::diff_eq"` / `"$std::advmath::roots_opt"`). `imports-and-exports.md` defines the `$from` string form but not the dotted `at $env:$path::$default <- "std.x.y"` sub-key resolution rules (`std.advmath.roots_opt` vs `$std::advmath::roots`). The map above documents the intended resolution; the owner of `imports-and-exports.md` must confirm that a flat key may name several namespaces.

---

# 2. SHARED SOLVER PRECISION, DIAGNOSTICS & CONVERGENCE TYPES

- All 6 member libraries share common convergence statuses, condition-number telemetry, cancellation tokens and tolerance descriptors defined at the `std-advmath` package root. The member files must not redefine these names (the diffeq member's ODE-specific step tolerances are the separately named `OdeTolerance`, see [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) Section 4.1).

```vetra
$enum: SolverPrecision   { Float32, Float64, Float128Quad, Complex64, Complex128, ArbitraryMpFloat, DoubleDouble }

# ConvergenceStatus is a classification, not an error type: registered in the provisional external range (error doc Section 8.13).
@error_band("E13670..E13689", discr: "external")
$enum: ConvergenceStatus : i32 {
    Converged                      = 0,
    MaxIterationsReached           = 1,
    StepSizeUnderflow              = 2,
    SingularJacobianOrDivisionZero = 3,
    DivergedOrNaN                  = 4,
    StiffFallbackTriggered         = 5,
    InfeasibleConstraints          = 6,
    Cancelled                      = 7,    # CancelToken fired (cooperative, checked once per outer iteration)
    BudgetExhausted                = 8,    # max_evals / wall-clock budget reached before max_iters
    Stalled                        = 9     # no progress in estimated_error for stall_window iterations
}

$enum: NormKind { Inf, L1, L2, Rms, WeightedRms }   # error norm used in the acceptance test
$enum: Reproducibility { BitExact, Fast }            # BitExact = fixed reduction order + no FMA re-association (Section 6.4)

$struct: SolverTolerance {
    float64 abs_tol <- 1e-12;
    float64 rel_tol <- 1e-9;
    u64 max_iters   <- 10000u;
    u64 max_evals   <- 1000000u;
    SolverPrecision precision <- SolverPrecision::Float64;
    NormKind norm   <- NormKind::Inf;
    u32 stall_window <- 50u;                     # 0 disables Stalled detection
    Reproducibility repro <- Reproducibility::BitExact;

    $mtd: "validate"($self_ref) -> Result[$void, AdvMathError];   # checks the table in Section 2.1; every solver calls it first
    $mtd: "default"() -> SolverTolerance;
}

$struct: SolverReport[T <- float64] {
    T result;
    ConvergenceStatus status;
    u64 iterations;
    u64 fn_evals;
    u64 jac_evals;
    float64 estimated_error;
    float64 residual_norm;
    float64 condition_number_est;
    bool converged;
}
```

## 2.1 `SolverTolerance`: acceptance test, validity and defaults

A scalar iterate `x_k` with error estimate `e_k` is **accepted** when `norm(e_k) <= abs_tol + rel_tol * norm(x_k)` (the same mixed test as `scipy.integrate.solve_ivp`'s `atol + rtol*|y|`, `numpy.isclose`, and Boost.Math's `eps_tolerance`/`relative_difference`). Vector problems apply `norm` (`NormKind`) to the componentwise-scaled error; `WeightedRms` scales component `i` by `abs_tol + rel_tol * |x_i|` (Hairer–Nørsett–Wanner), which is what the ODE solvers use.

| Field | Default | Valid range | Violation -> |
| :--- | :--- | :--- | :--- |
| `abs_tol` | `1e-12` | `>= 0`, finite | `ERR_ADV_MATH_INVALID_TOLERANCE` |
| `rel_tol` | `1e-9` | `>= 4 * eps(precision)`; a smaller value can never pass the acceptance test, so it is **clamped upward** (not an error) and the clamp is recorded as a `$std::profiler` counter `advmath.tol_clamped` | clamp |
| `max_iters` | `10000` | `>= 1` | `ERR_ADV_MATH_INVALID_TOLERANCE` |
| `max_evals` | `1_000_000` | `>= 1` | `ERR_ADV_MATH_INVALID_TOLERANCE` |
| `stall_window` | `50` | `0` or `>= 2` | `ERR_ADV_MATH_INVALID_TOLERANCE` |

Machine epsilon per precision (`eps` = spacing at 1.0): `Float32` `2^-23 ~ 1.19e-7`, `Float64` `2^-52 ~ 2.22e-16`, `DoubleDouble` `2^-104 ~ 4.9e-32` (about 106 significant bits, but with a non-IEEE exponent range equal to `Float64`), `Float128Quad` `2^-112 ~ 1.93e-34` (IEEE-754 binary128, software on x86-64 and ARM64), `ArbitraryMpFloat` `2^(1-mantissa_bits)`.

## 2.2 `ConvergenceStatus`: meaning, mapping to upstream status codes

| Variant | Meaning | `scipy.integrate.solve_ivp.status` | `scipy.optimize.OptimizeResult.status` (`minimize` / `linprog`) | Typical producer |
| :--- | :--- | :-: | :-: | :--- |
| `Converged` | acceptance test satisfied | `0` (reached `t_end`) / `1` (terminal event) | `0` | all |
| `MaxIterationsReached` | `max_iters` exhausted, last iterate returned | `-1` (integration failed) | `1` | roots, optimize |
| `StepSizeUnderflow` | `|h| < min_step` or step rejected 8 times in a row | `-1` | `2`/`3` (precision loss) | ODE, line search |
| `SingularJacobianOrDivisionZero` | pivot `< eps * ||J||`, `0/0`, or structurally singular system | `-1` | `4`(numerical difficulties, `linprog`) | Newton, BDF, collocation |
| `DivergedOrNaN` | non-finite iterate or residual grew `> 1e8x` for 5 iterations | `-1` | `2` | all |
| `StiffFallbackTriggered` | informational: explicit solver switched to `RadauIIA5`/`BDF`; the run may still end `Converged` | n/a | n/a | `StiffnessDetector` |
| `InfeasibleConstraints` | no point satisfies the constraint set | n/a | `2` (`linprog`: infeasible) | LP/QP/SLSQP/MILP |
| `Cancelled` | `CancelToken::is_cancelled()` observed true | n/a | n/a | any `*_async` solver |
| `BudgetExhausted` | `max_evals` or `deadline` reached | `-1` | `1` | all |
| `Stalled` | `estimated_error` did not drop by `>= 1%` over `stall_window` iterations | n/a | n/a | optimize |

`SolverReport.converged == (status == Converged)`; `StiffFallbackTriggered` never sets `converged` on its own. A non-`Converged` status is **data, not an error**: the call returns `Ok(report)` with the best iterate so that callers can inspect partial results. A call returns `Err(AdvMathError)` only for misuse (bad tolerance, dimension mismatch, non-finite input) or when the caller selected `FailurePolicy::Strict` (Section 2.4).

## 2.3 Cooperative cancellation, budgets and callbacks

```vetra
$struct: CancelToken {
    $atomic[bool] flag;                              # relaxed load once per outer iteration; set with release store
    $mtd: "new"() -> CancelToken;
    $mtd: "cancel"($self_ref) -> void;               # COMPUTE: a single atomic store, never blocks
    $mtd: "is_cancelled"($self_ref) -> bool;
    $mtd: "child"($self_ref) -> CancelToken;         # cancelled when the parent is; used by nested solvers (e.g. DE inside a shooting loop)
}

$struct: SolverBudget {
    u64 max_wall_ns <- 0u;                           # 0 = unlimited; measured with $std::time monotonic clock at iteration boundaries
    Option[CancelToken] cancel <- None;
}

$trait: SolverCallback {
    # Called once per accepted outer iteration on the solver's own routine; must be COMPUTE and short (< 50 us typical).
    $fn:"on_iteration"($self_mut, u64 iter, float64 estimated_error, &$arr[float64] x) -> bool;   # return false to stop with Cancelled
}

$enum: FailurePolicy { ReturnReport, Strict }        # Strict converts any non-Converged status into Err(ERR_ADV_MATH_CONVERGENCE_FAILED)
```

> **PENDING CONVENTION (R2-D1-04)**: conventions define cancellation only for handles (`$handle::cancel() -> Option[T]`, [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md), `enqueue_async` row). `CancelToken` is a *library* type layered on `$atomic[bool]` for cooperative cancellation of long `COMPUTE` loops that have no suspension point; the owner may prefer to express it as `$handle::cancel()` plus a `$yield`-style poll. Until decided, both are accepted: dropping/cancelling the `*_async` `$handle` also sets the internal `CancelToken`.

Cancellation is **cooperative**, checked at iteration boundaries only (never inside an inner kernel), so a cancelled solve overshoots by at most one outer iteration. The flag is a plain atomic bool; it is not a `SYNC-GATE`.

## 2.4 Jacobian and derivative sources

All solvers that need `J` or `grad f` accept a `JacobianSource`. Exact sources use `Dual64`/`HyperDual`/`RevTape` from [`std-advmath-calculus-limits-library.md`](std-advmath-calculus-limits-library.md).

```vetra
$enum: JacobianSource {
    Analytic,            # user supplies J
    ForwardAD,           # Dual64 sweep, cost ~ n * f
    ReverseAD,           # RevTape sweep, cost ~ m * f (use when m << n)
    FiniteDiff2,         # (f(x+h)-f(x-h))/2h, h = cbrt(eps)*max(|x|,1), error O(h^2)
    FiniteDiff1,         # forward difference, h = sqrt(eps)*max(|x|,1), error O(h)
    ComplexStep,         # Im f(x+ih)/h, h = 1e-20 : subtraction-free, requires f analytic and written over cmplx-float64
    SparseColored        # forward difference with Curtis-Powell-Reid column grouping from a user sparsity pattern
}
```

| Source | Cost in `f` evaluations | Truncation error | Requirement |
| :--- | :--- | :--- | :--- |
| `Analytic` | 0 (plus user `J`) | none | user code correct |
| `ForwardAD` | `n` seeds (or `colors` with `SparseColored` seeding) | none (machine) | `f` generic over `Dual64` |
| `ReverseAD` | `m` sweeps, memory `O(tape)` in `$tier2_dram` (spills to `$tier3_cxl` above a tape limit) | none | `f` records on `RevTape` |
| `FiniteDiff2` | `2n` | `O(h^2)` | `f` smooth, evaluated at `x +- h` |
| `FiniteDiff1` | `n` | `O(h)` | cheapest, least accurate |
| `ComplexStep` | `n` (complex evals, ~2-4x real cost) | none | `f` is analytic and built from complex-safe ops (no `abs`, no comparison on the imaginary part) |
| `SparseColored` | `colors <= n` | as `FiniteDiff1` | sparsity pattern supplied |

---

# 3. PACKAGE SOLVER STATE MACHINE (`$stmac`), EXECUTION CLASSES & UNIFIED `$export` MANIFEST

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.
- The machine below uses the edge-list form (Form E, [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1) and the `finite-state-machines` model. It is a **description of the shared control flow** that every member solver instantiates (member files declare their own domain machines, e.g. `DifferentialEquationStateMachine`); it is not a runtime singleton.

## 3.1 The state machine

```vetra
$struct: $state_math_init               { u32 active_sublibrary_id; float64 target_abs_tol; float64 target_rel_tol; bool autodiff_enabled; }
$struct: $state_autodiff_jacobian       { u64 tape_nodes; u32 dim_n; u32 dim_m; float64 jac_cond_est; }
$struct: $state_quad_or_ode_step        { float64 current_t_or_a; float64 step_h; float64 err_ratio; bool stiff_detected; }
$struct: $state_root_or_opt_iterate     { u64 iter_count; float64 residual_norm; float64 trust_radius; float64 step_alpha; }
$struct: $state_mesh_pde_relax          { u32 grid_cells; float64 cfl_number; float64 max_residual; }
$struct: $state_field_helmholtz_eval    { float64 div_norm; float64 curl_norm; float64 hodge_orthogonality_err; }
$struct: $state_math_converged          { float64 final_error; u64 total_evals; bool certificate_valid; }
$struct: $state_math_diverged_fallback  { u32 fallback_code; bool switched_to_robust_mode; $string reason; }

$stmac: ($name <- "advmath_solver_convergence_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_math_init, $struct:$state_autodiff_jacobian,
        $struct:$state_quad_or_ode_step, $struct:$state_root_or_opt_iterate,
        $struct:$state_mesh_pde_relax, $struct:$state_field_helmholtz_eval,
        $struct:$state_math_converged, $struct:$state_math_diverged_fallback
    ];
    $init: $struct:$state_math_init;
    $transition: (from: $state_math_init,            to: $state_autodiff_jacobian,      on: trigger, if: $state_math_init.autodiff_enabled === true);
    $transition: (from: $state_math_init,            to: $state_quad_or_ode_step,       on: clock);
    $transition: (from: $state_autodiff_jacobian,   to: $state_root_or_opt_iterate,    on: clock,   if: $state_autodiff_jacobian.jac_cond_est < 1e14);
    $transition: (from: $state_quad_or_ode_step,    to: $state_mesh_pde_relax,         on: trigger, if: $state_quad_or_ode_step.stiff_detected === true);
    $transition: (from: $state_quad_or_ode_step,    to: $state_math_converged,         on: clock,   if: $state_quad_or_ode_step.err_ratio <= 1.0);
    $transition: (from: $state_root_or_opt_iterate, to: $state_math_converged,         on: clock,   if: $state_root_or_opt_iterate.residual_norm <= 1e-10);
    $transition: (from: $state_mesh_pde_relax,      to: $state_field_helmholtz_eval,   on: clock,   if: $state_mesh_pde_relax.cfl_number <= 1.0);
    $transition: (from: $state_field_helmholtz_eval,to: $state_math_converged,         on: clock,   if: $state_field_helmholtz_eval.hodge_orthogonality_err <= 1e-9);
    $transition: (from: *,                          to: $state_math_diverged_fallback, on: fault);
    $transition: (from: $state_math_diverged_fallback, to: $state_math_init,           on: reset);
}
```

**Reading the machine.** `$state_autodiff_jacobian -> $state_root_or_opt_iterate` is only taken while `jac_cond_est < 1e14`; at or above that threshold no transition is enabled, so the event is discarded (run-to-completion rule, [`state-machines.md`](../../conventions/state-machines.md) Section 1.7) and the *caller-side* promotion rule of Section 5.2 fires (raise to `Float128Quad` / `ArbitraryMpFloat`, then re-enter `$state_math_init` via `reset`). The wildcard `fault` edge is how `ConvergenceStatus::DivergedOrNaN`, `StepSizeUnderflow`, `SingularJacobianOrDivisionZero` and `InfeasibleConstraints` are routed to `$state_math_diverged_fallback`, whose `fallback_code` carries the `AdvMathError` registry number or the `ConvergenceStatus` ordinal.

## 3.2 Per-solver machine ownership

| Solver family | Own `$stmac` (declared in) | Terminal states |
| :--- | :--- | :--- |
| ODE/DAE/BVP | `DifferentialEquationStateMachine` ([diffeq](std-advmath-diffeq-library.md) Section 2.2) | `$state_ode_trajectory_converged`, `$state_ode_step_underflow_or_blowup` |
| Roots / optimisation | `RootAndOptimizationStateMachine` ([roots-optimize](std-advmath-roots-optimize-library.md) Section 3.1) | `$state_opt_kkt_stationary_converged`, `$state_opt_infeasible_or_unbounded_fault` |
| Validated numerics | `$state_math_interval_validated`, `$state_math_arbitrary_mp_promoted` (Section 5) | enclosure certified / precision promoted |
| Integration, limits, series | implemented as `$state_quad_or_ode_step` instances (no separate declaration) | `$state_math_converged` |

## 3.3 Execution classes (Hyper-Async rules for the whole package)

| Class | Applies to | Mechanism |
| :--- | :--- | :--- |
| `COMPUTE` | every scalar/vector kernel, `Interval64`/`AffineForm` ops, `MultiPrecisionContext` arithmetic, Jacobian assembly, one solver iteration | runs on the calling routine; never parks; no gate |
| `ASYNC` | every method named `*_async` (`solve_ivp_async`, `minimize_async`, `quad_gk_async`, ...) and every `$pl`-staged pipeline | returns `$handle[T]`; completes via `$intr` / `$intr_cycle`; the work runs on the `$worker_pool` chosen by `~>` or the default `$tc` |
| `SYNC-GATE` | **none** user-callable. Engine-owned only: atomic `__pipeline__` slot commit at `$pl` stage hand-off; TLB/page-table commit when a workspace slab grows | not reachable from library code |

Rules: (1) a blocking-looking call such as "solve to `t = 1e5`" is `COMPUTE` for the caller's routine: if it is expected to exceed ~100 us the caller either places it on a `$worker_pool` (`pool ~> solver_routine(...)`) or uses the `*_async` twin, which is the same code behind a spawn; (2) population solvers (`cma_es`, `differential_evolution`, `nsga2_multiobjective`) evaluate candidates in parallel across the pool and join with a `$wait_group`, never with a thread-parking lock; (3) results cross routine boundaries by move (`$move`), never by shared mutable state; (4) cancellation is the `CancelToken` of Section 2.3.

```vetra
# ASYNC twin usage: spawn a long stiff solve, keep the routine responsive, cancel on timeout.
$fn:"stiff_with_timeout"(Fn[$arr[float64](float64, &$arr[float64])] rhs, &$arr[float64] y0) -> Result[OdeResult, AdvMathError] {
    $var: CancelToken tok <- CancelToken::new();
    $var: $handle[Result[OdeResult, DiffEqError]] h <- OdeSolver::solve_ivp_async(rhs, [0.0, 1e5], y0, OdeMethod::RadauIIA5, OdeTolerance::default(), [], Some(tok.child()));
    $var: Option[Result[OdeResult, DiffEqError]] done <- $await ($std::time::timeout(h, 2_000_000_000u));   # 2 s, parks the routine only
    if (done.is_none()) { tok.cancel(); $ret Err(AdvMathError::ERR_ADV_MATH_CANCELLED); }
    $ret done.unwrap().map_err(|e| -> AdvMathError { AdvMathError::ERR_ADV_MATH_CONVERGENCE_FAILED });
}
```

> **PENDING CONVENTION (R2-D1-02)**: `$std::time::timeout(handle, ns)` returning `$handle[Option[T]]` is used here as a std-time library function; confirm the name in [`std-time-library.md`](../core/std-time-library.md) (R2-B3 recorded the sibling `sleep_async` as unverified).

## 3.4 `$export` manifest

```vetra
$export: {
    SolverPrecision, ConvergenceStatus, NormKind, Reproducibility, SolverTolerance, SolverReport,
    CancelToken, SolverBudget, SolverCallback, FailurePolicy, JacobianSource, AdvMathError,
    advmath_solver_convergence_fsm, $std::advmath::limits, $std::advmath::diff, $std::advmath::integrate,
    $std::advmath::geometry_measure, $std::advmath::fields, $std::advmath::spatial, $std::advmath::diff_eq, $std::advmath::roots,
    $std::advmath::optimize, $std::advmath::odr, $std::advmath::series_expansions, $std::advmath::sequences_series, $std::advmath::approx,
    $std::advmath::special, $std::advmath::combinatorics_prob, $std::advmath::cluster, $std::advmath::validated,
    Interval64, AffineForm, IntervalDecoration, DecoratedInterval, ValidatedNumericsEngine, MultiPrecisionContext, ArbitraryMpFloat,
    MpRounding, MpFlags, $state_math_interval_validated, $state_math_arbitrary_mp_promoted
};
```

---

# 4. PACKAGE-WIDE END-TO-END WORKED EXAMPLES

Closures use the canonical `|T x| -> R { ... }` form ([`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) Section 30).

## 4.1 Example 1 — Limits, Forward/Reverse Auto-Diff, `Taylor`/`Maclaurin` + Adaptive `GK21` & 3D Mesh Volume
```vetra
at $env:$path::$default <- "std.advmath" get .

# 1. Resolve indeterminate limits (sin(x) - x)/x^3 -> -1/6 and (1 + 1/n)^n -> e via Wynn-Epsilon
$var: LimitReport lim_sinc3 <- limits.limit_eval(|float64 x| -> float64 { $ret (sin(x) - x) / (x * x * x); }, 0.0);
$var: float64 e_approx <- limits.limit_sequence_accel(|u64 n| -> float64 { $ret pow(1.0 + 1.0 / (n as float64), n as float64); });
assert_true(abs(lim_sinc3.value + 1.0 / 6.0) < 1e-6);   # direct evaluation near 0 cancels catastrophically; the extrapolation does not

# 2. Extract exact 9th-order Maclaurin series of sin(x) and Padé [4/4] acceleration + Reverse-Mode Auto-Diff gradient
$var: PowerSeries sin_mac <- series_expansions.ExpansionCatalog::maclaurin_sin(9u);
$var: PadeRational pade_sin <- series_expansions.taylor_to_pade(&sin_mac, 4u, 4u);

# 3. Adaptive Gauss-Kronrod GK21 improper integral + 3D Closed Mesh Divergence Volume & Area
$var: SolverReport[float64] gauss_int <- integrate.quad_gk(|float64 x| -> float64 { $ret exp(-x * x); }, -f64::INFINITY, f64::INFINITY);
assert_true(abs(gauss_int.result - 1.7724538509055159) < 1e-12);     # sqrt(pi)
$var: (float64 vol, float64 surf_area) <-- geometry_measure.mesh_signed_volume_area(&closed_turbine_mesh);
```

## 4.2 Example 2 — Curvilinear Vector Fields (`Curl`, `Div`, `Laplacian`, Helmholtz–Hodge) & Probability
```vetra
at $env:$path::$default <- "std.advmath" get .

# 1. Exact analytical Faulhaber summations (sum 1..n, squares, cubes) & Euler-Maclaurin Basel series
$var: u128 s1 <- sequences_series.sum_natural_numbers(1000u);   # 500500
$var: u128 s2 <- sequences_series.sum_squares(1000u);           # 333833500
$var: u128 s3 <- sequences_series.sum_cubes(1000u);             # 250500250000 == s1^2
$var: float64 basel <- sequences_series.euler_maclaurin_sum(|float64 k| -> float64 { $ret 1.0 / (k * k); }, 1u);

# 2. Vector field divergence, curl & Helmholtz-Hodge decomposition F = -grad(phi) + curl(A) + h
$var: HelmholtzResult hh <- fields.helmholtz_hodge_decompose(&velocity_grid_3d);
$var: bool irrotational <- fields.is_conservative(&potential_grid_3d, 1e-8);

# 3. Permutations, Combinations & Bayesian Posterior update on Binomial observations
$var: u128 ways <- combinatorics_prob.combinations_count(52u, 5u);   # 2_598_960
$var: BetaDist prior <- BetaDist { alpha <- 2.0, beta <- 2.0 };
$var: BetaDist post <- combinatorics_prob.BayesUpdater::beta_binomial(prior, successes <- 14u, trials <- 20u);   # Beta(16, 8)
```

## 4.3 Example 3 — Stiff Robertson Chemical `BDF` ODE, Non-Linear `BVP` & 2D `MOL` Heat PDE
```vetra
at $env:$path::$default <- "std.advmath.diffeq" get .

# Stiff Robertson kinetics (scales 0.04, 1e4, 3e7 -> RadauIIA5 / Gear BDF); conservation y0 + y1 + y2 == 1 is the check
$var: OdeResult stiff_sol <- OdeSolver::solve_ivp(
    |float64 t, &$arr[float64] y| -> $arr[float64] {
        $ret [-0.04*y[0] + 1e4*y[1]*y[2], 0.04*y[0] - 1e4*y[1]*y[2] - 3e7*y[1]*y[1], 3e7*y[1]*y[1]];
    },
    [0.0, 1e5], [1.0, 0.0, 0.0], OdeMethod::RadauIIA5
);
$var: $arr[float64] y_end <- stiff_sol.y[stiff_sol.y.len() - 1u];
assert_true(abs(y_end[0] + y_end[1] + y_end[2] - 1.0) < 1e-8);
```

## 4.4 Example 4 — `Aberth–Ehrlich` Polynomial Roots, Constrained `SLSQP` + Global `CMA-ES` & `AAA` Rational
```vetra
at $env:$path::$default <- "std.advmath.roots_opt" get .
at $env:$path::$default <- "std.advmath.series_approx" get .

$var: $arr[cmplx-float64] poly_roots <- roots.PolyRootSolver::aberth_ehrlich([1.0, 0.0, -3.5, 0.0, 1.0]);
$var: OptResult cma <- optimize.GlobalOptimizer::cma_es(rosenbrock_nd, bounds_lo <- [-5.0; 10], bounds_hi <- [5.0; 10]);
$var: AaaRational rat_fn <- approx.RationalApprox::aaa(&z_pts, &f_vals, tol <- 1e-13);
```

## 4.5 Example 5 — Cross-member pipeline: certified root of an optimiser's stationarity condition

This example chains four members: `optimize` finds a local minimiser, `diff` supplies the exact Hessian by forward-over-reverse AD, `roots` polishes the stationarity system `grad f(x) = 0` to machine precision, and `validated` proves that the polished point is an isolated stationary point.

```vetra
at $env:$path::$default <- "std.advmath" get .

$fn:"certified_minimum_rosenbrock"() -> Result[(Interval64, Interval64), AdvMathError] {
    $var: auto f <- |&$arr[float64] p| -> float64 {
        $var: float64 a <- 1.0 - p[0];
        $var: float64 b <- p[1] - p[0] * p[0];
        $ret a * a + 100.0 * b * b;
    };

    # 1. Local solve (COMPUTE on this routine; 2-D, a few dozen iterations)
    $var: OptResult loc <- LocalOptimizer::minimize(f, [-1.2, 1.0], LocalOptMethod::LBFGS);

    # 2. Polish grad f = 0 with a damped Newton on the AD gradient (quadratic convergence near the minimiser)
    $var: SolverReport[$arr[float64]] pol <- RootFinderND::solve_system(
        |&$arr[float64] p| -> $arr[float64] { $ret DiffEngine::grad(f, p); },
        &loc.x_opt, RootMethodND::MultivarNewtonArmijo, SolverTolerance { abs_tol <- 1e-14, rel_tol <- 1e-12, max_iters <- 50u }
    );
    if (!pol.converged) { $ret Err(AdvMathError::ERR_ADV_MATH_CONVERGENCE_FAILED); }

    # 3. Rigorous enclosure of each coordinate: Krawczyk on the 1-D reductions p0 -> d/dp0 f(p0, p1*) over a 1e-6 box
    $var: ValidatedNumericsEngine eng <- ValidatedNumericsEngine::new();
    $var: (bool ok0, Interval64 enc0) <-- eng.krawczyk_root_enclosure(
        |Interval64 x| -> Interval64 { $ret interval_stationarity_d0(x, pol.result[1]); },
        |Interval64 x| -> Interval64 { $ret interval_stationarity_d0_prime(x, pol.result[1]); },
        Interval64::hull(pol.result[0] - 1e-6, pol.result[0] + 1e-6)
    );
    if (!ok0) { $ret Err(AdvMathError::ERR_ADV_MATH_CERTIFICATE_FAILED); }
    $ret Ok((enc0, Interval64::hull(pol.result[1] - 1e-6, pol.result[1] + 1e-6)));
}
```

---

# 5. VALIDATED INTERVAL ARITHMETIC, AFFINE FORMS & ARBITRARY-PRECISION PROMOTION (`$std::advmath::validated`)

## 5.1 IEEE-1788 Rigorous Interval Arithmetic (`Interval64`) & Affine Forms (`AffineForm`)
- **Directed-Rounding Interval Enclosure (`Interval64`)**: Tracks guaranteed lower and upper bounds $[\underline{x}, \overline{x}]$ with hardware FPU directed rounding (`FE_DOWNWARD` / `FE_UPWARD`), Interval Newton–Krawczyk root existence/uniqueness verification, and dependency-free **Affine Arithmetic (`AffineForm`)** $\hat{x} = x_0 + \sum_{i=1}^m x_i \epsilon_i$ ($\epsilon_i \in [-1, 1]$) that eliminates the interval wrapping effect.
- **Automatic Precision Promotion (`MultiPrecisionContext`)**: When `SolverReport.condition_number_est > 1e14`, `std-advmath` automatically promotes ill-conditioned inner products, polynomial roots, or stiff ODE steps from `Float64` to `DoubleDouble` (about 106 bits), `Float128Quad` (IEEE binary128, 113 bits) or arbitrary-mantissa `ArbitraryMpFloat` (Section 5.2).
- **Standard conformance**: the model is IEEE 1788-2015 (set-based flavor, with the `Interval64` bare type + `DecoratedInterval` for the decorated flavor); empty set is represented by `inf_lo = +inf, sup_hi = -inf` (the canonical empty interval), the entire line by `[-inf, +inf]`. Operations satisfy the *tightness* property of the standard only for the basic operations `+ - * /`, `sqrt`, `sqr`, `abs`, `min`, `max` (correctly-rounded endpoints); transcendental functions are *accurate to 1 ulp outward* (the endpoint is rounded outward after a 0.52-ulp-accurate evaluation), which is the standard's `accurate` level, not `tightest`.

```vetra
$enum: IntervalDecoration { Com, Dac, Def, Trv, Ill }   # IEEE 1788-2015 decorations, ordered com > dac > def > trv > ill

$struct: Interval64 {
    float64 inf_lo;
    float64 sup_hi;

    $mtd: "hull"(float64 a, float64 b) -> Interval64;
    $mtd: "point"(float64 x) -> Interval64;                    # [x, x]
    $mtd: "empty"() -> Interval64;
    $mtd: "entire"() -> Interval64;
    $mtd: "width"($self_ref) -> float64;                        # sup_hi - inf_lo rounded up
    $mtd: "radius"($self_ref) -> float64;                       # width / 2 rounded up
    $mtd: "midpoint"($self_ref) -> float64;
    $mtd: "mig"($self_ref) -> float64;                          # smallest |x|, x in interval
    $mtd: "mag"($self_ref) -> float64;                          # largest |x|
    $mtd: "contains"($self_ref, float64 x) -> bool;
    $mtd: "subset_of"($self_ref, &Interval64 other) -> bool;
    $mtd: "interior_of"($self_ref, &Interval64 other) -> bool; # strict containment (Krawczyk test)
    $mtd: "is_empty"($self_ref) -> bool;
    $mtd: "intersect"($self_ref, &Interval64 other) -> Interval64;
    $mtd: "hull_with"($self_ref, &Interval64 other) -> Interval64;
    $mtd: "bisect"($self_ref) -> (Interval64, Interval64);
    $fn:"add"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"sub"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"mul"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"div"($self_ref, &Interval64 rhs) -> Result[Interval64, AdvMathError];
    $fn:"div_extended"($self_ref, &Interval64 rhs) -> (Interval64, Option[Interval64]);   # Kaucher/two-interval split when 0 is interior
    $fn:"sqr"($self_ref) -> Interval64;                         # tighter than mul(self, self): [0, ...] when 0 inside
    $fn:"pow_int"($self_ref, i32 n) -> Result[Interval64, AdvMathError];
    $fn:"abs"($self_ref) -> Interval64;
    $fn:"min"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"max"($self_ref, &Interval64 rhs) -> Interval64;
}

$struct: DecoratedInterval {
    Interval64 x;
    IntervalDecoration dec;      # propagated as min over operands and over the operation's own domain test
    $mtd: "from_bare"(Interval64 x) -> DecoratedInterval;   # decoration Com if bounded & non-empty, else Dac/Trv/Ill per the standard
}

$struct: AffineForm {
    float64 central_x0;
    $arr[(u32 noise_id, float64 coeff)] noise_terms;
    float64 rounding_rad;
    $mtd: "from_interval"(Interval64 x, u32 fresh_noise_id) -> AffineForm;
    $mtd: "to_interval"($self_ref) -> Interval64;
    $mtd: "add"($self_ref, &AffineForm rhs) -> AffineForm;                  # exact on shared noise symbols
    $mtd: "mul"($self_ref, &AffineForm rhs) -> AffineForm;                  # nonlinear residual -> one fresh noise symbol
    $mtd: "compact"($self_mut, u32 max_terms <- 64u) -> void;               # merge smallest terms into rounding_rad
}

$struct: $state_math_interval_validated {
    Interval64 enclosure_box;
    bool krawczyk_unique_root_certified;
}

$struct: $state_math_arbitrary_mp_promoted {
    u32 mantissa_bits;
    float64 achieved_residual;
}

$cls: "ValidatedNumericsEngine" {
    $mtd: "new"() -> ValidatedNumericsEngine;
    $mtd: "krawczyk_root_enclosure"(Fn[Interval64(Interval64)] f_int, Fn[Interval64(Interval64)] df_int, Interval64 search_box) -> (bool unique_root_proven, Interval64 tight_enclosure);
    $mtd: "quad_validated_rigorous"(Fn[Interval64(Interval64)] f_int, float64 a, float64 b, u32 subdivisions <- 256u) -> Interval64;
    $mtd: "interval_newton"(Fn[Interval64(Interval64)] f_int, Fn[Interval64(Interval64)] df_int, Interval64 box, float64 tol <- 1e-14, u32 max_depth <- 64u) -> $arr[Interval64];   # all isolated roots in box
    $mtd: "range_bound_affine"(Fn[AffineForm(AffineForm)] f_aff, Interval64 domain) -> Interval64;
}
```

## 5.2 Interval operation semantics (exhaustive rules)

| Operation | Result rule on `[a,b]`, `[c,d]` | Special cases |
| :--- | :--- | :--- |
| `add` | `[RD(a+c), RU(b+d)]` | empty absorbs |
| `sub` | `[RD(a-d), RU(b-c)]` | empty absorbs |
| `mul` | `[min(RD(ac,ad,bc,bd)), max(RU(ac,ad,bc,bd))]` | `0 * inf` in an endpoint product is defined as `0` (IEEE 1788 convention) so `[0,1] * [-inf, inf] = [-inf, inf]` instead of NaN |
| `div` | `[a,b] * [1/d, 1/c]` if `0 notin [c,d]` | `0 in [c,d]` -> `Err(ERR_ADV_MATH_INTERVAL_DIV_BY_ZERO)`; `div_extended` returns up to two rays |
| `sqr` | `[min(RD(a*a), RD(b*b)) or 0, RU(max(a*a, b*b))]` | `0 in [a,b]` -> lower bound `0` (tighter than `mul(x,x)`) |
| `sqrt` | `[RD(sqrt(max(a,0))), RU(sqrt(b))]` | `b < 0` -> `Err(ERR_ADV_MATH_INTERVAL_DOMAIN)`; `a < 0 <= b` -> clipped (decoration `Trv`/`Def`) |
| `exp` | `[RD(exp a), RU(exp b)]` | overflow endpoint -> `+inf` upper |
| `log` | `[RD(log a), RU(log b)]` | `b <= 0` -> `Err(ERR_ADV_MATH_INTERVAL_DOMAIN)`; `a <= 0 < b` -> lower `-inf` |
| `sin`/`cos` | reduce modulo `2*pi` with a 128-bit `pi` enclosure; if the interval contains `pi/2 + k*pi` the corresponding extremum `+-1` is used | width `>= 2*pi` -> `[-1, 1]` |
| `tan` | monotone between poles | interval containing a pole `pi/2 + k*pi` -> `[-inf, +inf]` (decoration `Trv`) |
| `atan`, `tanh`, `sinh`, `cosh`, `asin`, `acos` | monotone or unimodal; endpoint evaluation + outward rounding | `asin`/`acos` domain `[-1,1]`, clipped with decoration |
| `pow_int` | even `n` handled via `sqr`, odd `n` monotone | `n < 0` and `0 in x` -> `Err(ERR_ADV_MATH_INTERVAL_DIV_BY_ZERO)` |
| `abs`, `min`, `max` | exact (endpoint selection) | |
| `hull_with`, `intersect` | `[min(a,c), max(b,d)]` / `[max(a,c), min(b,d)]` | `intersect` empty -> canonical empty |

**Rounding implementation.** `RD`/`RU` mean *round toward -inf / +inf*. Three strategies are used, chosen at build time per target:

1. **Embedded rounding (x86-64 AVX-512)**: `{rd-sae}`/`{ru-sae}` per instruction (`vaddsd xmm0, xmm1, xmm2, {rd-sae}`), no MXCSR write, no pipeline serialisation; used by the vectorised box kernels.
2. **Mode switch (x86-64 SSE2, ARM64)**: `$fenv: ($round <- FE_UPWARD) { ... }` around a block of `RU` operations. On x86-64 this writes MXCSR bits 14:13 (`00` nearest, `01` down, `10` up, `11` toward zero); on ARM64 it writes `FPCR.RMode` (bits 23:22: `00` RN, `01` RP toward +inf, `10` RM toward -inf, `11` RZ). ARM64 has **no per-instruction rounding override** for scalar arithmetic, so interval code is blocked into `RU`-runs and `RD`-runs (one mode write per run, not per op). The compiler barrier of `$fenv` forbids moving FP operations across the boundary.
3. **Portable fallback (any IEEE-754 target)**: round-to-nearest op, then widen outward by one ulp with `next_down` / `next_up` (cost: one extra add per endpoint, result is `<= 1 ulp` wider than directed rounding; still a valid enclosure because round-to-nearest error is `<= 0.5 ulp`).

`Interval64` operations are `COMPUTE`, allocation-free, `O(1)`; typical cost is 2-4x the scalar `float64` operation on mode-switch targets (strategy 2 amortised) and about 1.3x on AVX-512 (strategy 1).

**Interval Newton and Krawczyk.** For `f: R -> R` with interval extension `F` and derivative extension `F'`:

- Interval Newton operator `N(X) = c - f(c) / F'(X)` with `c = mid(X)`; any zero of `f` in `X` lies in `N(X) intersect X`. If `0 in F'(X)` the extended division splits `N(X)` into two rays and the recursion bisects (`interval_newton` returns every isolated root box, depth bounded by `max_depth`).
- Krawczyk operator `K(X) = c - Y f(c) + (I - Y F'(X)) (X - c)` with `Y ~ f'(c)^-1` (a real preconditioner, avoids interval division). If `K(X) subset_of interior(X)` then `f` has **exactly one** zero in `X` and the Newton iteration converges to it; if `K(X) intersect X = empty` there is no zero. The 1-D `krawczyk_root_enclosure` returns `(unique_root_proven, K(X) intersect X)` and iterates `X <- K(X) intersect X` until the width stops shrinking (at most 40 iterations; contraction factor typically `~ 0.1`).

**Wrapping effect and affine arithmetic.** An interval evaluation of `f(x) = x - x` over `[-1, 1]` gives `[-2, 2]` (dependency problem); the affine form `x = 0 + 1*eps_1` evaluates `x - x` to exactly `0 + 0*eps_1`, so the enclosure is `[0, 0]`. Nonlinear operations (`mul`, `sqrt`, `exp`, ...) use the Chebyshev (min-range) linear approximation with the approximation error moved to one **fresh noise symbol** (`noise_id` from a per-computation counter, so independent computations never alias). `compact(max_terms)` merges the smallest `|coeff|` terms into `rounding_rad` to bound memory at `O(max_terms)`; over-compaction loses correlation but never validity.

## 5.3 Automatic precision promotion (`MultiPrecisionContext`)

Promotion policy (applies to `diff_eq`, `roots`, `optimize`, `linalg` consumers; implemented by `PromotionPolicy` in the shared solver context):

| Trigger | Action | Cost multiple vs `Float64` |
| :--- | :--- | :-: |
| `condition_number_est > auto_promote_cond` (default `1e14`) and `precision == Float64` | re-run the failing inner kernel in `DoubleDouble` | ~10-20x |
| still `> 1e28` (about `eps_dd^-1/4`) | `Float128Quad` | ~50-100x (software) |
| still ill-conditioned or user asked for `> 113` bits | `ArbitraryMpFloat` with `mantissa_bits = 2 * ceil(log2(cond)) + 64` rounded up to a multiple of 64 | `O(w^1.6)`..`O(w log w)` in `w` limbs |
| residual below `abs_tol` at lower precision | stop; never promote needlessly | 1x |

The promotion is a state transition `$state_math_arbitrary_mp_promoted { mantissa_bits, achieved_residual }`; its `achieved_residual` is what `SolverReport.residual_norm` reports. Promotion never changes the algorithm, only the working type of the inner product / factorisation / Newton step, so results are reproducible across promotion levels.

---

# 6. COMPLETE API REFERENCE ADDENDUM — MULTIPRECISION CONTEXT, INTERVAL TRANSCENDENTALS, ERRORS & BENCHMARKS

## 6.1 `MultiPrecisionContext`, `ArbitraryMpFloat`, `AdvMathError` & Interval Transcendentals

```vetra
@error_band("E12020..E12039")
$enum: AdvMathError : u16 {
    ERR_ADV_MATH_INVALID_TOLERANCE        = 12020,   # abs_tol < 0, rel_tol < 0, max_iters == 0 (legacy InvalidTolerance)
    ERR_ADV_MATH_INTERVAL_DIV_BY_ZERO     = 12021,   # Interval64::div where rhs.contains(0.0) (legacy IntervalDivisionByZero)
    ERR_ADV_MATH_INTERVAL_EMPTY_OR_NAN    = 12022,   # inf_lo > sup_hi (non-canonical empty) or NaN endpoint (legacy IntervalEmptyOrNaN)
    ERR_ADV_MATH_MP_PRECISION_OUT_OF_RANGE = 12023,  # mantissa_bits < 64 or > 1_048_576 (legacy MpPrecisionOutOfRange)
    ERR_ADV_MATH_CONVERGENCE_FAILED       = 12024,   # solver exhausted max_iters / max_evals, or FailurePolicy::Strict (legacy ConvergenceFailed)
    ERR_ADV_MATH_CANCELLED                = 12025,   # CancelToken fired
    ERR_ADV_MATH_BUDGET_EXHAUSTED         = 12026,   # SolverBudget.max_wall_ns elapsed
    ERR_ADV_MATH_INTERVAL_DOMAIN          = 12027,   # sqrt/log/asin argument interval entirely outside the real domain
    ERR_ADV_MATH_MP_OVERFLOW              = 12028,   # ArbitraryMpFloat exponent exceeds i64 range
    ERR_ADV_MATH_DECORATION_INVALID       = 12029,   # DecoratedInterval constructed with a decoration stronger than its content allows
    ERR_ADV_MATH_AFFINE_NOISE_LIMIT       = 12030,   # AffineForm exceeded max noise terms and compaction was disabled
    ERR_ADV_MATH_DIM_MISMATCH             = 12031,   # array/matrix arguments with incompatible shapes
    ERR_ADV_MATH_NONFINITE_INPUT          = 12032,   # NaN/inf in an argument that must be finite
    ERR_ADV_MATH_CERTIFICATE_FAILED       = 12033    # Krawczyk/Newton could not prove existence/uniqueness within max iterations
}

$enum: MpRounding { Nearest, TowardZero, TowardPosInf, TowardNegInf, AwayFromZero }   # MPFR RNDN/RNDZ/RNDU/RNDD/RNDA

$struct: MpFlags { bool inexact; bool underflow; bool overflow; bool invalid; bool divzero; }   # sticky, per context (MPFR flags parity)

$struct: ArbitraryMpFloat {
    bool sign_negative;
    i64  exponent;                 # value = 0.1b * 2^exponent * mantissa (normalised, top limb MSB set); special values via exponent sentinels
    $arr[u64] limbs;               # little-endian limbs, length = ceil(mantissa_bits / 64); allocated in the context arena
    u8   special;                  # 0 finite, 1 +-0, 2 +-inf, 3 NaN
}

$cls: "MultiPrecisionContext" {
    $attr: mantissa_bits: u32;     # e.g. 128, 256, 512, 1024
    $attr: auto_promote_cond: float64; # condition_number_est threshold (default: 1e14)
    $attr: rounding: MpRounding;       # default MpRounding::Nearest
    $attr: flags: MpFlags;             # sticky; cleared by clear_flags()

    $mtd: "new"(u32 mantissa_bits <- 256u) -> Result[MultiPrecisionContext, AdvMathError];
    $mtd: "with_rounding"($self_ref, MpRounding r) -> MultiPrecisionContext;
    $mtd: "clear_flags"($self_mut) -> void;
    $mtd: "from_f64"($self_ref, float64 x) -> ArbitraryMpFloat;          # exact
    $mtd: "from_str"($self_ref, &str decimal) -> Result[ArbitraryMpFloat, AdvMathError];
    $mtd: "to_f64"($self_ref, &ArbitraryMpFloat x) -> float64;           # correctly rounded
    $mtd: "to_decimal"($self_ref, &ArbitraryMpFloat x, u32 digits) -> $string;
    $mtd: "add"($self_ref, &ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;   # all arithmetic correctly rounded to mantissa_bits
    $mtd: "sub"($self_ref, &ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;
    $mtd: "mul"($self_ref, &ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;
    $mtd: "div"($self_ref, &ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;   # x/0 sets flags.divzero and returns +-inf
    $mtd: "fma"($self_ref, &ArbitraryMpFloat a, &ArbitraryMpFloat b, &ArbitraryMpFloat c) -> ArbitraryMpFloat;   # single rounding
    $mtd: "sqrt"($self_ref, &ArbitraryMpFloat a) -> ArbitraryMpFloat;
    $mtd: "exp"($self_ref, &ArbitraryMpFloat a) -> ArbitraryMpFloat;
    $mtd: "log"($self_ref, &ArbitraryMpFloat a) -> ArbitraryMpFloat;
    $mtd: "sin_cos"($self_ref, &ArbitraryMpFloat a) -> (ArbitraryMpFloat, ArbitraryMpFloat);
    $mtd: "pi"($self_ref) -> ArbitraryMpFloat;                           # Chudnovsky / binary splitting, cached per precision
    $mtd: "euler_e"($self_ref) -> ArbitraryMpFloat;
    $mtd: "cmp"($self_ref, &ArbitraryMpFloat a, &ArbitraryMpFloat b) -> i32;
    $mtd: "dot_exact"($self_ref, &$arr[float64] a, &$arr[float64] b) -> float64;   # accumulate in mantissa_bits, round once
}

# Directed-rounding IEEE-1788 Interval64 transcendentals
$fn:"interval_sqrt"(Interval64 x) -> Result[Interval64, AdvMathError];
$fn:"interval_exp"(Interval64 x) -> Interval64;
$fn:"interval_log"(Interval64 x) -> Result[Interval64, AdvMathError];
$fn:"interval_sin"(Interval64 x) -> Interval64;
$fn:"interval_cos"(Interval64 x) -> Interval64;
$fn:"interval_tan"(Interval64 x) -> Interval64;
$fn:"interval_atan"(Interval64 x) -> Interval64;
$fn:"interval_hypot"(Interval64 x, Interval64 y) -> Interval64;
$fn:"interval_pow"(Interval64 x, Interval64 y) -> Result[Interval64, AdvMathError];   # x^y = exp(y log x), x must be > 0
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `AdvMathError` -> `@error_band("E12020..E12039")` (14 of 20 codes used; `E12034..E12039` are free headroom). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. `ConvergenceStatus` is registered separately in the provisional external range (§8.13).

## 6.2 Execution class, complexity and memory of the validated API

| API | Exec | Complexity | Memory / tier |
| :--- | :--- | :--- | :--- |
| `Interval64` ops, `interval_*` transcendentals | `COMPUTE` | `O(1)` (transcendentals ~2-3x scalar libm) | value types, registers |
| `AffineForm` add/mul | `COMPUTE` | `O(k)` / `O(k^2)` in noise terms `k`, bounded by `compact` | noise array in the caller arena, `$tier0_cache` for `k <= 64` |
| `ValidatedNumericsEngine::krawczyk_root_enclosure` | `COMPUTE` (iterates <= 40 times) | `O(iters)` evaluations of `F`, `F'` | none beyond the stack |
| `quad_validated_rigorous` | `COMPUTE`; `*_async` form via `$worker_pool` | `O(subdivisions)` interval evals; error enclosure `sum width(F(X_i)) * h_i` | none |
| `MultiPrecisionContext` arithmetic | `COMPUTE` | see Section 6.3 | limbs in an arena in `$tier0_cache` (<= 4 KiB values) or `$tier2_dram` |
| `MultiPrecisionContext::pi`/`exp`/`log` | `COMPUTE` (can exceed 100 us at > 10^5 bits: use `*_async` or a pool) | `O(M(w) log w)` | cached constants in `$tier2_dram` |

## 6.3 Multiprecision multiplication thresholds (tunable defaults)

`ArbitraryMpFloat` multiplication switches algorithm by limb count `w = ceil(bits / 64)`. The thresholds below are **defaults measured on the reference x86-64/ARM64 CI machines and re-tuned by `vetra bench --tune mp_mul`**; they are not language guarantees.

| Limbs `w` | Algorithm | Complexity |
| :-: | :--- | :--- |
| `w < 32` (< 2048 bits) | schoolbook (comba, `mulx`/`umulh`) | `O(w^2)` |
| `32 <= w < 128` | Karatsuba | `O(w^1.585)` |
| `128 <= w < 1500` | Toom-3 | `O(w^1.465)` |
| `w >= 1500` (> ~96k bits) | NTT (three 64-bit-prime) or Schönhage–Strassen | `O(w log w log log w)` |

Division and square root are Newton iterations over multiplication (`~2-3 M(w)`); `exp`/`log` use argument reduction + Taylor with binary splitting; `pi` uses the Chudnovsky series (14.18 decimal digits per term).

## 6.4 Determinism, reproducibility and numerics notes

- `Reproducibility::BitExact` (the default for `$test`/`$bench`) fixes **reduction order** (pairwise tree with a fixed leaf size of 8, independent of vector width), disables FMA contraction across statement boundaries (blocks run inside `$fenv: ($round <- FE_TONEAREST)`), and uses a fixed seed derivation (`seed -> Philox4x32_10 stream id`) so results are bit-identical on x86-64 AVX-512, ARM64 SVE2 and the scalar fallback. `Fast` allows lane-width-dependent reductions and FMA, trading the last 1-2 ulps of reproducibility for up to ~1.6x throughput.
- GPU kernels (`$tier1_vram`) are `Fast` only; `BitExact` falls back to the CPU path or to a fixed-order segmented reduction when the `bitexact` feature is on.
- Directed-rounding interval code never runs under `Fast`: the compiler rejects `Interval64` ops inside a `Fast` region with the `E5000`-range hardware-arch diagnostic.

## 6.5 Edge Cases, Thread-Safety, Memory Ownership & Testing

- **Interval Division & NaN**: `Interval64::div` with `0.0 in [rhs.inf_lo, rhs.sup_hi]` returns `Err(AdvMathError::ERR_ADV_MATH_INTERVAL_DIV_BY_ZERO)` (extended Kaucher/two-interval splitting is opt-in via `div_extended`). An interval with a NaN endpoint is rejected at construction (`ERR_ADV_MATH_INTERVAL_EMPTY_OR_NAN`) by `hull`; the unchecked struct literal form can hold it and every operation propagates the empty interval.
- **Thread-Safety & Ownership**: `SolverTolerance`, `SolverReport`, `Interval64`, and `AffineForm` are value/owned types; `MultiPrecisionContext` is immutable after construction apart from the sticky `flags` (use one context per routine, or `with_rounding` to clone) and is `$sync`-safe for concurrent *reads* across `$worker_pool` threads. Temporary `ArbitraryMpFloat` limbs are arena-allocated in `$vmem.$tier0_cache` / `$tier2_dram`. `CancelToken` is shared by reference between routines.
- **Complexity**: `Interval64` ops are `O(1)` (~2–4x scalar `f64`); `MultiPrecisionContext` arithmetic follows Section 6.3.
- **Platform**: x86-64 AVX-512 gives embedded rounding; ARM64 requires `FPCR.RMode` blocks (Section 5.2); `Float128Quad` is software on both; GPU targets provide `{rd,ru}` per-op rounding in PTX (`add.rd.f64`, `add.ru.f64`) and CDNA/RDNA via the mode register, so box kernels may run on `$tier1_vram`.

```vetra
$test: "advmath_interval_and_multiprecision_smoke" {
    $var: Interval64 a <- Interval64::hull(1.0, 2.0);
    $var: Interval64 b <- Interval64::hull(-1.0, 1.0);
    assert_true(a.contains(1.5));
    assert_true(a.div(&b).is_err());

    $var: MultiPrecisionContext mp <- MultiPrecisionContext::new(256u).unwrap();
    $var: float64 cancelled <- mp.dot_exact(&[1e16, 1.0, -1e16], &[1.0, 1.0, 1.0]);
    assert_true(abs(cancelled - 1.0) < 1e-15);
}

$test: "advmath_interval_dependency_and_affine" {
    # dependency problem: interval x - x over [-1, 1] is [-2, 2]; affine form is exactly 0
    $var: Interval64 x <- Interval64::hull(-1.0, 1.0);
    $var: Interval64 d <- x.sub(&x);
    assert_true(d.inf_lo == -2.0 && d.sup_hi == 2.0);
    $var: AffineForm ax <- AffineForm::from_interval(x, 1u);
    $var: Interval64 da <- ax.sub(&ax).to_interval();
    assert_true(da.width() == 0.0);
}

$test: "advmath_krawczyk_sqrt2" {
    $var: ValidatedNumericsEngine eng <- ValidatedNumericsEngine::new();
    $var: (bool unique, Interval64 enc) <-- eng.krawczyk_root_enclosure(
        |Interval64 x| -> Interval64 { $ret x.sqr().sub(&Interval64::point(2.0)); },
        |Interval64 x| -> Interval64 { $ret x.mul(&Interval64::point(2.0)); },
        Interval64::hull(1.0, 2.0)
    );
    assert_true(unique && enc.contains(1.4142135623730951) && enc.width() < 1e-12);
}

$test: "advmath_tolerance_validation" {
    $var: SolverTolerance bad <- SolverTolerance { abs_tol <- -1.0 };
    $var: Result[$void, AdvMathError] r <- bad.validate();
    assert_eq(r.unwrap_err(), AdvMathError::ERR_ADV_MATH_INVALID_TOLERANCE);
}

$bench: "interval_mul_1m"(iterations: 1_000_000, warmup: 10_000) {
    $var: Interval64 p <- Interval64::hull(0.5, 0.75);
    $var: Interval64 q <- Interval64::hull(-1.25, 3.0);
    black_box(p.mul(&q));       # target: <= 4x scalar f64 multiply on mode-switch targets; <= 1.5x on AVX-512
}

$bench: "mp_mul_4096bit"(iterations: 100_000, warmup: 1_000) {
    $var: MultiPrecisionContext mp <- MultiPrecisionContext::new(4096u).unwrap();
    $var: ArbitraryMpFloat a <- mp.from_f64(1.0000001);
    black_box(mp.mul(&a, &a));  # Karatsuba region (w = 64)
}
```

---

# 7. MIGRATION TABLE (C / C++ / Java / Python / Rust -> VETRA)

| Capability | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Tolerance pair | `epsabs/epsrel` (GSL) | `boost::math::tools::eps_tolerance` | Commons Math `absoluteAccuracy/relativeAccuracy` | `atol/rtol` | `approx::relative_eq!(max_relative)` | `SolverTolerance { abs_tol, rel_tol, max_iters, max_evals }` |
| Convergence status | GSL `GSL_SUCCESS/GSL_EMAXITER/GSL_ENOPROG` | `std::optional` + status struct | `TooManyEvaluationsException` | `OptimizeResult.status/success/message` | `Result<_, argmin::Error>` | `SolverReport.status: ConvergenceStatus` (data) + `AdvMathError` (misuse) |
| Cancellation | none | `std::stop_token` | `Thread.interrupt()` | `KeyboardInterrupt`/`callback` returning `StopIteration` | `AtomicBool` flag | `CancelToken`, `SolverCallback::on_iteration -> false` |
| Rounded intervals | `fesetround` + `volatile` | `boost::numeric::interval<double>` | none (JInterval libs) | `mpmath.iv` | `inari`, `rug::float::Round` | `Interval64` (+ `DecoratedInterval`, `AffineForm`) |
| Arbitrary precision | MPFR `mpfr_t`, GMP `mpf_t` | Boost.Multiprecision `cpp_bin_float`, `mpfr_float` | `BigDecimal`, `MathContext` | `mpmath.mp.dps`, `decimal.Context.prec` | `rug::Float`, `num-bigfloat` | `MultiPrecisionContext` + `ArbitraryMpFloat` |
| Quad / double-double | `__float128`, `libquadmath` | `std::float128_t` (C++23, optional), `boost::multiprecision::float128` | none | `numpy.longdouble` (platform) | `f128` (unstable) | `Float128Quad`, `DoubleDouble` |
| Rigorous root proof | none | `boost::interval` Newton by hand | none | `mpmath.findroot` (non-rigorous) | none | `krawczyk_root_enclosure`, `interval_newton` |
| Complex-step derivative | manual | manual | manual | `numpy` complex trick | manual | `JacobianSource::ComplexStep` |
| Reproducible reductions | none | `std::reduce` (unordered) / `std::accumulate` (ordered) | `DoubleStream.sum` (Kahan) | `math.fsum` | `iter().sum()` (ordered) | `Reproducibility::BitExact` pairwise fixed-leaf tree |

## 7.1 Parity ledger summary

The full line-by-line ledger (every upstream module/function triaged) is in `/root/projects/Vetra/.dmp/.oth/round2/ledgers/std__math__std-advanced-math-library.md.md`. Items consciously not provided here: Taylor models (Berz–Makino) and ball arithmetic (Arb) are future extensions of `validated` (not in 1.0); `scipy.integrate.ode` (legacy VODE/ZVODE class interface) is superseded by `OdeSolver`; GIL-style global solver locks are not applicable (`$sync`-safe value types).
