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
|   ├── std-advanced-math-library.md   ::limits, ::diff, ::integrate                             |
|   ├── std-advanced-math-library.md   ::geometry_measure, ::fields, ::spatial                   |
|   ├── std-advanced-math-library.md            ::diff_eq (IVP, Stiff BDF/Radau, DAE, BVP, PDE, DDE, SDE) |
|   ├── std-advanced-math-library.md    ::roots, ::optimize, ::odr (L-BFGS/SLSQP/LP/CMA-ES/ODR)   |
|   ├── std-advanced-math-library.md     ::series_expansions, ::sequences_series, ::approx, ::special|
|   └── std-advanced-math-library.md::combinatorics_prob, ::cluster (P/C, Bayes, stats)       |
|  [umbrella-owned]                            ::validated (Interval64, AffineForm, MultiPrecisionContext)  |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-advmath`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | Package Umbrella (`$std::advmath`), `validated` | `$pkg` manifest, `SolverPrecision`, `SolverTolerance`, `SolverReport`, `ConvergenceStatus`, `CancelToken`, `$stmac: advmath_solver_convergence_fsm`, package `$export`, `Interval64`/`AffineForm`/`MultiPrecisionContext`, multi-module worked examples |
| **2** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | `limits`, `diff`, `integrate` | Directional/infinite limits, L'Hôpital/Laurent/Wynn–Epsilon, continuity/path-limits; `Dual64`/`HyperDual`/`RevTape` Auto-Diff, finite/complex-step diff, Fractional calculus; `GK15`/`21`/`61`, Romberg, Chebyshev/Hermite/Laguerre, Tanh–Sinh, Filon/Levin, `dblquad`/`nquad`, Smolyak, `Sobol`/`VEGAS`, flux/contour |
| **3** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | `geometry_measure`, `fields`, `spatial` | Arc length, curvature/torsion, Frenet–Serret; 2D Shoelace/Green area; Surface/Mesh volume; Vector fields & Helmholtz–Hodge; Full `scipy.spatial` (`KDTree`, `Delaunay`, `Voronoi`, `ConvexHull`, `distance`, `Rotation`/`Slerp`/`RigidTransform`) |
| **4** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | `diff_eq` | `Euler`, `RK4`, `RK23`/`RK45`/`DOP853`/`LSODA`, Symplectic, Stiff `BDF(1..5)`/`RadauIIA5`/`Rodas4`, Index-1 `DAE`, `solve_ivp`/`odeint`/`solve_bvp`, `PDE`, `DDE`, `SDE` |
| **5** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | `roots`, `optimize`, `odr` | `Bisection`..`TOMS748`, `AberthEhrlich`, `Broyden`/`PowellHybrid`; Full `scipy.optimize` (`minimize`, `least_squares`, `curve_fit`, `linprog`, `milp`, `CMAES`/`SHGO`/`DE`), and full `scipy.odr` (`ODR`, `Model`, `Data`, `RealData`) |
| **6** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | `series_expansions`, `sequences_series`, `approx`, `special` | `taylor_series`/`maclaurin_series`/`laurent_series`; Faulhaber summations; Full `scipy.interpolate` (`interp1d`, `CubicSpline`, `BSpline`, `RegularGridInterpolator`, `RBFInterpolator`, `PCHIP`/`Akima`/`AAA`) & full `scipy.special` |
| **7** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | `combinatorics_prob`, `cluster` | Factorials, `P(n,k)`, `C(n,k)`, `Stirling`/`Catalan`, `BayesUpdater`, full `scipy.stats` (`rv_continuous`/`discrete`/`histogram`, `qmc`, hypothesis tests, KDE/bootstrap), and full `scipy.cluster` (`vq`/`kmeans`, `hierarchy`/`linkage`/`dendrogram`) |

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
            "std-advanced-math-library.md",
            "std-advanced-math-library.md",
            "std-advanced-math-library.md",
            "std-advanced-math-library.md",
            "std-advanced-math-library.md",
            "std-advanced-math-library.md"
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

- All 6 member libraries share common convergence statuses, condition-number telemetry, cancellation tokens and tolerance descriptors defined at the `std-advmath` package root. The member files must not redefine these names (the diffeq member's ODE-specific step tolerances are the separately named `OdeTolerance`, see [`std-advanced-math-library.md`](std-advanced-math-library.md) Section 4.1).

```vetra
$enum: SolverPrecision   { Float32, Float64, Float128Quad, Complex64, Complex128, ArbitraryMpFloat, DoubleDouble }

# ConvergenceStatus is a classification, not an error type (exempt, error doc Section 8.13).
# classification enum — exempt from @error_band (registry §8.13)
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

    $mtd: "validate"() -> Result[$void, AdvMathError];   # checks the table in Section 2.1; every solver calls it first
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
    $mtd: "cancel"() -> void;               # COMPUTE: a single atomic store, never blocks
    $mtd: "is_cancelled"() -> bool;
    $mtd: "child"() -> CancelToken;         # cancelled when the parent is; used by nested solvers (e.g. DE inside a shooting loop)
}

$struct: SolverBudget {
    u64 max_wall_ns <- 0u;                           # 0 = unlimited; measured with $std::time monotonic clock at iteration boundaries
    Option[CancelToken] cancel <- None;
}

$trait: SolverCallback {
    # Called once per accepted outer iteration on the solver's own routine; must be COMPUTE and short (< 50 us typical).
    $fn:"on_iteration"(u64 iter, float64 estimated_error, &$arr[float64] x) -> bool;   # return false to stop with Cancelled
}

$enum: FailurePolicy { ReturnReport, Strict }        # Strict converts any non-Converged status into Err(ERR_ADV_MATH_CONVERGENCE_FAILED)
```

> **PENDING CONVENTION (R2-D1-04)**: conventions define cancellation only for handles (`$handle::cancel() -> Option[T]`, [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md), `enqueue_async` row). `CancelToken` is a *library* type layered on `$atomic[bool]` for cooperative cancellation of long `COMPUTE` loops that have no suspension point; the owner may prefer to express it as `$handle::cancel()` plus a `$yield`-style poll. Until decided, both are accepted: dropping/cancelling the `*_async` `$handle` also sets the internal `CancelToken`.

Cancellation is **cooperative**, checked at iteration boundaries only (never inside an inner kernel), so a cancelled solve overshoots by at most one outer iteration. The flag is a plain atomic bool; it is not a `SYNC-GATE`.

## 2.4 Jacobian and derivative sources

All solvers that need `J` or `grad f` accept a `JacobianSource`. Exact sources use `Dual64`/`HyperDual`/`RevTape` from [`std-advanced-math-library.md`](std-advanced-math-library.md).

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
| ODE/DAE/BVP | `DifferentialEquationStateMachine` ([diffeq](std-advanced-math-library.md) Section 2.2) | `$state_ode_trajectory_converged`, `$state_ode_step_underflow_or_blowup` |
| Roots / optimisation | `RootAndOptimizationStateMachine` ([roots-optimize](std-advanced-math-library.md) Section 3.1) | `$state_opt_kkt_stationary_converged`, `$state_opt_infeasible_or_unbounded_fault` |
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
    $var: auto lam_5 <- $lambda(e): AdvMathError::ERR_ADV_MATH_CONVERGENCE_FAILED;
    $ret done.unwrap().map_err(lam_5);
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

Closures are one-line `$lambda(T x): expr` values bound to a variable before they are passed as arguments (the body runs to the end of the line); multi-statement bodies are named `$fn`s; lambda return types are inferred in these examples (PENDING R3-LAM-02) ([`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) Section 30).

## 4.1 Example 1 — Limits, Forward/Reverse Auto-Diff, `Taylor`/`Maclaurin` + Adaptive `GK21` & 3D Mesh Volume
```vetra
at $env:$path::$default <- "std.advmath" get .

# 1. Resolve indeterminate limits (sin(x) - x)/x^3 -> -1/6 and (1 + 1/n)^n -> e via Wynn-Epsilon
$var: auto lam_1 <- $lambda(float64 x): (sin(x) - x) / (x * x * x);
$var: LimitReport lim_sinc3 <- limits.limit_eval(lam_1, 0.0);
$var: auto lam_2 <- $lambda(u64 n): pow(1.0 + 1.0 / (n as float64), n as float64);
$var: float64 e_approx <- limits.limit_sequence_accel(lam_2);
assert_true(abs(lim_sinc3.value + 1.0 / 6.0) < 1e-6);   # direct evaluation near 0 cancels catastrophically; the extrapolation does not

# 2. Extract exact 9th-order Maclaurin series of sin(x) and Padé [4/4] acceleration + Reverse-Mode Auto-Diff gradient
$var: PowerSeries sin_mac <- series_expansions.ExpansionCatalog::maclaurin_sin(9u);
$var: PadeRational pade_sin <- series_expansions.taylor_to_pade(&sin_mac, 4u, 4u);

# 3. Adaptive Gauss-Kronrod GK21 improper integral + 3D Closed Mesh Divergence Volume & Area
$var: auto lam_3 <- $lambda(float64 x): exp(-x * x);
$var: SolverReport[float64] gauss_int <- integrate.quad_gk(lam_3, -f64::INFINITY, f64::INFINITY);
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
$var: auto lam_4 <- $lambda(float64 k): 1.0 / (k * k);
$var: float64 basel <- sequences_series.euler_maclaurin_sum(lam_4, 1u);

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
    $fn:"rosenbrock"(&$arr[float64] p) -> float64 {     # multi-statement body: a named $fn bound to a variable, not a $lambda
        $var: float64 a <- 1.0 - p[0];
        $var: float64 b <- p[1] - p[0] * p[0];
        $ret a * a + 100.0 * b * b;
    }
    $var: auto f <- rosenbrock;

    # 1. Local solve (COMPUTE on this routine; 2-D, a few dozen iterations)
    $var: OptResult loc <- LocalOptimizer::minimize(f, [-1.2, 1.0], LocalOptMethod::LBFGS);

    # 2. Polish grad f = 0 with a damped Newton on the AD gradient (quadratic convergence near the minimiser)
    $var: auto lam_6 <- $lambda(&$arr[float64] p): DiffEngine::grad(f, p);
    $var: SolverReport[$arr[float64]] pol <- RootFinderND::solve_system(
        lam_6,
        &loc.x_opt, RootMethodND::MultivarNewtonArmijo, SolverTolerance { abs_tol <- 1e-14, rel_tol <- 1e-12, max_iters <- 50u }
    );
    if (!pol.converged) { $ret Err(AdvMathError::ERR_ADV_MATH_CONVERGENCE_FAILED); }

    # 3. Rigorous enclosure of each coordinate: Krawczyk on the 1-D reductions p0 -> d/dp0 f(p0, p1*) over a 1e-6 box
    $var: ValidatedNumericsEngine eng <- ValidatedNumericsEngine::new();
    $var: auto lam_7 <- $lambda(Interval64 x): interval_stationarity_d0(x, pol.result[1]);
    $var: auto lam_8 <- $lambda(Interval64 x): interval_stationarity_d0_prime(x, pol.result[1]);
    $var: (bool ok0, Interval64 enc0) <-- eng.krawczyk_root_enclosure(
        lam_7,
        lam_8,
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
    $mtd: "width"() -> float64;                        # sup_hi - inf_lo rounded up
    $mtd: "radius"() -> float64;                       # width / 2 rounded up
    $mtd: "midpoint"() -> float64;
    $mtd: "mig"() -> float64;                          # smallest |x|, x in interval
    $mtd: "mag"() -> float64;                          # largest |x|
    $mtd: "contains"(float64 x) -> bool;
    $mtd: "subset_of"(&Interval64 other) -> bool;
    $mtd: "interior_of"(&Interval64 other) -> bool; # strict containment (Krawczyk test)
    $mtd: "is_empty"() -> bool;
    $mtd: "intersect"(&Interval64 other) -> Interval64;
    $mtd: "hull_with"(&Interval64 other) -> Interval64;
    $mtd: "bisect"() -> (Interval64, Interval64);
    $fn:"add"(&Interval64 rhs) -> Interval64;
    $fn:"sub"(&Interval64 rhs) -> Interval64;
    $fn:"mul"(&Interval64 rhs) -> Interval64;
    $fn:"div"(&Interval64 rhs) -> Result[Interval64, AdvMathError];
    $fn:"div_extended"(&Interval64 rhs) -> (Interval64, Option[Interval64]);   # Kaucher/two-interval split when 0 is interior
    $fn:"sqr"() -> Interval64;                         # tighter than mul(x, x): [0, ...] when 0 inside
    $fn:"pow_int"(i32 n) -> Result[Interval64, AdvMathError];
    $fn:"abs"() -> Interval64;
    $fn:"min"(&Interval64 rhs) -> Interval64;
    $fn:"max"(&Interval64 rhs) -> Interval64;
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
    $mtd: "to_interval"() -> Interval64;
    $mtd: "add"(&AffineForm rhs) -> AffineForm;                  # exact on shared noise symbols
    $mtd: "mul"(&AffineForm rhs) -> AffineForm;                  # nonlinear residual -> one fresh noise symbol
    $mtd: "compact"(u32 max_terms <- 64u) -> void;               # merge smallest terms into rounding_rad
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
    $mtd: "with_rounding"(MpRounding r) -> MultiPrecisionContext;
    $mtd: "clear_flags"() -> void;
    $mtd: "from_f64"(float64 x) -> ArbitraryMpFloat;          # exact
    $mtd: "from_str"(&str decimal) -> Result[ArbitraryMpFloat, AdvMathError];
    $mtd: "to_f64"(&ArbitraryMpFloat x) -> float64;           # correctly rounded
    $mtd: "to_decimal"(&ArbitraryMpFloat x, u32 digits) -> $string;
    $mtd: "add"(&ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;   # all arithmetic correctly rounded to mantissa_bits
    $mtd: "sub"(&ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;
    $mtd: "mul"(&ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;
    $mtd: "div"(&ArbitraryMpFloat a, &ArbitraryMpFloat b) -> ArbitraryMpFloat;   # x/0 sets flags.divzero and returns +-inf
    $mtd: "fma"(&ArbitraryMpFloat a, &ArbitraryMpFloat b, &ArbitraryMpFloat c) -> ArbitraryMpFloat;   # single rounding
    $mtd: "sqrt"(&ArbitraryMpFloat a) -> ArbitraryMpFloat;
    $mtd: "exp"(&ArbitraryMpFloat a) -> ArbitraryMpFloat;
    $mtd: "log"(&ArbitraryMpFloat a) -> ArbitraryMpFloat;
    $mtd: "sin_cos"(&ArbitraryMpFloat a) -> (ArbitraryMpFloat, ArbitraryMpFloat);
    $mtd: "pi"() -> ArbitraryMpFloat;                           # Chudnovsky / binary splitting, cached per precision
    $mtd: "euler_e"() -> ArbitraryMpFloat;
    $mtd: "cmp"(&ArbitraryMpFloat a, &ArbitraryMpFloat b) -> i32;
    $mtd: "dot_exact"(&$arr[float64] a, &$arr[float64] b) -> float64;   # accumulate in mantissa_bits, round once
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

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `AdvMathError` -> `@error_band("E12020..E12039")` (14 of 20 codes used; `E12034..E12039` are free headroom). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. `ConvergenceStatus` is a classification enum exempt from `@error_band` (§8.13).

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
    $var: auto lam_9 <- $lambda(Interval64 x): x.sqr().sub(&Interval64::point(2.0));
    $var: auto lam_10 <- $lambda(Interval64 x): x.mul(&Interval64::point(2.0));
    $var: (bool unique, Interval64 enc) <-- eng.krawczyk_root_enclosure(
        lam_9,
        lam_10,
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

# 8. LIMITS, CONTINUITY, DIFFERENTIATION & INTEGRATION ($std::advmath::limits, diff, integrate)

- **NOTE**: Member #2 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::limits`, `$std::advmath::diff` (with **`scipy.differentiate`** parity), and `$std::advmath::integrate` (with full **`scipy.integrate`** quadrature parity).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`); the machine below uses the edge-list form (Form E) of [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1.
- **NOTE (execution classes)**: every entry states one of `COMPUTE` (pure inline compute, neither `ASYNC` nor a gate; the user callback runs on the caller's stack and the call is bounded by `SolverTolerance.max_evals`), `ASYNC` (returns a `$handle[Result[T, CalculusError]]`, completes through `$intr`/`$intr_cycle`, cooperatively cancellable with the `CancelToken` of the package umbrella) or `SYNC-GATE`. This library contains **no** `SYNC-GATE`; the only gate it touches is the TLB/page-table commit when a `RevTape` arena grows (owned by `$vmem`, see 6.3).
- **NOTE (shared types)**: `SolverTolerance`, `SolverReport[T]`, `ConvergenceStatus` and `CancelToken` are defined once in [`std-advanced-math-library.md`](std-advanced-math-library.md) Section 2 and are never redefined here. A non-`Converged` status is data (`Ok(report)`); `Err(CalculusError)` is returned only for misuse, non-finite callbacks or when `FailurePolicy::Strict` is selected. `SolverReport.result` is the value field (not `.value`).

## Contents
| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Limits, continuity, sequence acceleration (1.1 API, 1.2 algorithms and worked results, 1.3 series sums `nsum`) | 5 | End-to-end worked example |
| 2 | Differentiation (2.1 modes, 2.2 stencils and step choice, 2.3 forward/reverse/Taylor-mode AD, 2.4 fractional) | 6 | Addendum: `Dual128`, quadrature tables, errors, edge cases, tests |
| 3 | Integration (3.1 rule catalog, 3.2 QUADPACK mapping, 3.3 multi-dimensional, 3.4 vector calculus) | 7 | Execution classes, async twins, migration tables |
| 4 | Sparse colouring, Taylor jets, `$stmac` | 8 | Gaps and cross-references |

---

# 9. LIMITS, CONTINUITY & SEQUENCE ACCELERATION (`$std::advmath::limits`)

## 9.1 Directional Limits, Indeterminate Forms & Asymptotes
- Resolves `0/0`, `inf/inf`, `0*inf`, `inf-inf`, `1^inf`, `0^0`, `inf^0` automatically via a cascaded symbolic/numerical solver: **Dual-Jet L'Hôpital Iteration** -> **Laurent/Taylor Local Extraction** -> **Richardson Extrapolation** ($h \to h/2^k$) -> **Wynn–Epsilon / Aitken $\Delta^2$ / Levin-$u$ Acceleration**.
- Supports **Multivariate Path Limits** ($\lim_{\mathbf{x}\to\mathbf{x}_0} f(\mathbf{x})$ along linear rays, parabolic curves $y = k x^2$, and polar $r\to 0$ sweeps) to certify path independence or prove non-existence, plus Big-$O$/$\Theta$/$o$/$\sim$ asymptotic ratio checks and Squeeze-Theorem bracket verification.

```vetra
$enum: LimitDirection     { TwoSided, LeftHandMinus, RightHandPlus, PlusInfinity, MinusInfinity, ComplexModulusZero }
$enum: ContinuityClass    { Continuous, RemovableDiscontinuity, JumpDiscontinuity, InfiniteAsymptoticPole, EssentialOscillatory }
$enum: LimitMethod        { AutoCascade, DualJetLHopital, RichardsonHalving, WynnEpsilonSeq, LevinUTransform, LaurentExtract }

$struct: LimitReport {
    bool exists;
    float64 value;
    float64 left_limit;
    float64 right_limit;
    float64 estimated_error;
    ContinuityClass continuity;
    $string indeterminate_form_resolved;    # e.g. "0/0", "1^inf", "none"
}

$struct: AsymptoteReport {
    $arr[float64] vertical_poles_x;
    $opt[float64] horizontal_pos_inf_y;
    $opt[float64] horizontal_neg_inf_y;
    $opt[(float64 m, float64 c)] oblique_line_y_mx_c;
}

$cls: "LimitsEngine" {
    $mtd: "limit_eval"(Fn[float64(float64)] f, float64 target_a, LimitDirection dir <- LimitDirection::TwoSided, LimitMethod method <- LimitMethod::AutoCascade) -> LimitReport;
    $mtd: "limit_sequence_accel"(Fn[float64(u64)] a_n, u64 max_terms <- 64u) -> (bool converged, float64 limit_val, float64 err_est);
    $mtd: "limit_multivariate_path_check"(Fn[float64(&$arr[float64])] f_nd, &$arr[float64] x0, u32 angular_probes <- 16u) -> (bool path_independent, float64 common_limit, float64 min_val, float64 max_val);
    $mtd: "check_continuity"(Fn[float64(float64)] f, float64 x0) -> ContinuityClass;
    $mtd: "find_asymptotes"(Fn[float64(float64)] f, float64 x_min, float64 x_max) -> AsymptoteReport;
    $mtd: "verify_squeeze"(Fn[float64(float64)] lower_g, Fn[float64(float64)] mid_f, Fn[float64(float64)] upper_h, float64 a) -> LimitReport;
    $mtd: "asymptotic_equivalence"(Fn[float64(float64)] f, Fn[float64(float64)] g, LimitDirection dir <- LimitDirection::PlusInfinity) -> ($string notation, float64 ratio_limit);
}
```

## 9.2 Limit Algorithms, Failure Modes & Worked Results

`limit_eval` never evaluates `f` at the target point `a` itself (a removable singularity such as `sin(x)/x` at 0 would return `NaN`); it samples the punctured neighbourhood `a +- h_k` with `h_k = h_0 / 2^k` and applies the cascade below. Each stage returns `(estimate, error_estimate)`; the cascade stops at the first stage whose error estimate satisfies `err <= abs_tol + rel_tol * |estimate|`.

| Stage | Applies when | Formula | Error behaviour |
| :--- | :--- | :--- | :--- |
| 1. Dual-jet L'Hôpital | `f = p/q` with `p(a) = q(a) = 0` (or both `+-inf`) and `p`, `q` are jet-evaluable | `lim p/q = p^(m)(a) / q^(m)(a)` for the first `m <= max_lhopital_depth` with `q^(m)(a) != 0`, derivatives from `TaylorJet` | exact up to jet rounding; stops with `ERR_CALC_INDETERMINATE_ESSENTIAL_SINGULARITY` when every order up to the depth is `0/0` |
| 2. Richardson halving | smooth one-sided approach, `f(a+h) = L + c_p h^p + O(h^(p+1))` | `T_(k,m) = T_(k,m-1) + (T_(k,m-1) - T_(k-1,m-1)) / (2^(p m) - 1)`, tableau of `richardson_levels` rows | error estimate `|T_(k,k) - T_(k,k-1)|`; breaks down when the roundoff floor `eps * |f| / h` exceeds the truncation term (the algorithm stops at the row where the estimate stops decreasing) |
| 3. Wynn-epsilon (Shanks) | sequence `s_n = f(a + h_n)` with geometric `h_n` (linear convergence) | `eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1 / (eps_k^(n+1) - eps_k^(n))`, `eps_0^(n) = s_n`, `eps_(-1)^(n) = 0`; even columns `eps_(2j)` are the accelerated estimates | exact for sequences that are sums of `j` geometric terms; guarded against `0` denominators by dropping the column (reports `Stalled`) |
| 4. Aitken `Delta^2` / Levin-`u` | sequence limit (`limit_sequence_accel`) | `a_n - (a_(n+1) - a_n)^2 / (a_(n+2) - 2 a_(n+1) + a_n)`; Levin-`u` uses remainder estimate `omega_n = n a_n` (Levin 1973) | Aitken doubles the order of linearly convergent sequences; useless for logarithmic convergence (`a_n = 1/n`), where Levin-`u` or Richardson in `1/n` is used |
| 5. Laurent extraction | `f` is meromorphic near `a` | residue/Laurent coefficients from `TaylorJet` of `(x - a)^m f(x)`; `m` = pole order | pole order detected by the slope of `log|f|` vs `log|x - a|` |

**Indeterminate-form rewrites** (`indeterminate_form_resolved` reports the form that was rewritten):

| Form | Rewrite before stage 1-3 |
| :--- | :--- |
| `0 * inf` | `f g = f / (1/g)` -> `0/0` |
| `inf - inf` | common-denominator / conjugate form `f - g = (1/g - 1/f) / (1/(f g))` |
| `1^inf`, `0^0`, `inf^0` | `exp(g ln f)` with the exponent form re-evaluated as `0 * inf` |

**Worked results the implementation must reproduce** (used as `$test` oracles, absolute error `<= 1e-10` unless noted):

| Limit | Value | Notes |
| :--- | :---: | :--- |
| `lim_(x->0) sin(x)/x` | `1` | stage 1 (`p'/q' = cos(0)/1`) |
| `lim_(x->0) (e^x - 1 - x)/x^2` | `1/2` | stage 1, depth 2 |
| `lim_(x->0) (1 - cos x)/x^2` | `1/2` | cancellation-free in stage 1 (stage 2 alone loses ~8 digits at `h = 1e-4`) |
| `lim_(x->0+) x^x` | `1` | `0^0` rewrite to `exp(x ln x)`, `x ln x -> 0` |
| `lim_(x->inf) (1 + 1/x)^x` | `e = 2.718281828459045` | `1^inf` rewrite; `PlusInfinity` direction maps `x = 1/t`, `t -> 0+` |
| `lim_(x->0) 1/x` two-sided | does not exist | `left_limit = -inf`, `right_limit = +inf`, `exists = false`, class `InfiniteAsymptoticPole` |
| `lim_(x->0) sin(1/x)` | does not exist | class `EssentialOscillatory`; `min_val = -1`, `max_val = 1` from path sampling |
| `lim_((x,y)->(0,0)) x y / (x^2 + y^2)` | does not exist | rays `y = k x` give `k/(1+k^2)`; `limit_multivariate_path_check` returns `path_independent = false`, `min_val = -0.5`, `max_val = 0.5` |

> **Multivariate caveat**: path probing (`angular_probes` rays plus the parabolas `y = k x^2`) can *refute* a limit but never *prove* one. `path_independent = true` therefore means "no tested path disagrees"; the report's `estimated_error` is the spread over probes and the result is only certified when the callback additionally provides a polar bound through `verify_squeeze`.

```vetra
$struct: LimitOptions {
    SolverTolerance tol            <- default;    # abs_tol 1e-12, rel_tol 1e-9 unless overridden
    float64 initial_step_h         <- 1e-2;       # h_0, scaled by max(1, |a|)
    u32     richardson_levels      <- 12u;
    u32     max_lhopital_depth     <- 4u;
    u32     wynn_columns           <- 10u;
    bool    certify_two_sided      <- true;       # evaluate both sides even for TwoSided requests with a continuous f
}

$cls: "LimitsEngineEx" {
    # COMPUTE; bounded by tol.max_evals callback invocations
    $mtd: "limit_eval_ex"(Fn[float64(float64)] f, float64 target_a, LimitDirection dir, &LimitOptions opts) -> Result[LimitReport, CalculusError];
    # COMPUTE; a_n is evaluated for n = 1..max_terms, one callback per term
    $mtd: "limit_sequence_levin"(Fn[float64(u64)] a_n, u64 max_terms <- 64u) -> Result[SolverReport[float64], CalculusError];
    # ASYNC twin for expensive callbacks: completes through $intr, cancellable
    $async $mtd: "limit_eval_async"(Fn[float64(float64)] f, float64 target_a, LimitDirection dir, &LimitOptions opts, &CancelToken cancel) -> Result[LimitReport, CalculusError];
}
```

## 9.3 Series Sums and Products (`nsum`, `nprod`)

Closed-form summations (Faulhaber, geometric, harmonic) live in [`std-advanced-math-library.md`](std-advanced-math-library.md) Section 2; the entries here are the *numerical* sums of an arbitrary term function, i.e. `scipy.integrate.nsum` and `mpmath.nsum`/`nprod`.

| Entry | Method | Notes |
| :--- | :--- | :--- |
| `nsum(f, lo, hi, tol)` finite `hi` | pairwise (cascade) summation + Neumaier compensation | error `O(eps log n)` instead of `O(eps n)`; result independent of thread count when `Reproducibility::BitExact` |
| `nsum(f, lo, +inf, tol)` | direct partial sums to a tail test, then Euler-Maclaurin tail `sum_(k>=N) f(k) ~= integral_N^inf f + f(N)/2 - sum B_(2j)/(2j)! f^(2j-1)(N)`; alternating series use Euler transform / Levin-`u` | convergence test is performed first (ratio, root, integral); divergent input returns `status = DivergedOrNaN` |
| `nprod(f, lo, hi)` | `exp(nsum(ln f))` with sign tracking; zero factors short-circuit to `0` | `f(k) <= 0` handled by sign counter, never by `ln` of a negative |

```vetra
$cls: "SeriesSum" {
    # COMPUTE
    $mtd: "nsum"(Fn[float64(i64)] term, i64 lo, Option[i64] hi, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
    $mtd: "nprod"(Fn[float64(i64)] factor, i64 lo, Option[i64] hi, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
}
```

---

# 10. AUTOMATIC, NUMERICAL & FRACTIONAL DIFFERENTIATION (`$std::advmath::diff`)

| Differentiation Mode | Mathematical Basis | Derivative Precision | Primary Use Case |
| :--- | :--- | :---: | :--- |
| **Forward Auto-Diff (`Dual64`, `Dual128`)** | Dual number algebra $a + b\varepsilon$ ($\varepsilon^2 = 0$); `HyperDual` adds $\varepsilon_1\varepsilon_2$ | **Machine exact** ($10^{-16}$) | 1st/2nd derivs, JVP $J\mathbf{v}$, ODE/DAE stiff Jacobians |
| **Reverse Auto-Diff (`RevTape`)** | Operator-overloaded Wengert DAG + adjoint backpropagation | **Machine exact** ($O(1)$ per scalar loss) | Full gradients $\nabla f \in \mathbb{R}^n$, VJP $\mathbf{v}^T J$, optimization |
| **Complex-Step (`ComplexStep`)** | $f'(x) \approx \text{Im}(f(x + i h)) / h$ ($h \sim 10^{-20}$) | **Zero cancellation error!** | Analytic real functions supporting `cmplx-float64` |
| **Finite Differences + Richardson** | Forward/Backward/Central ($O(h^2)/O(h^4)/O(h^6)$) + $h$-halving extrapolation | $O(h^p)$ controllable | Black-box legacy functions, verification |
| **Fractional Derivatives (`Caputo`, `RL`)** | ${}^C D_t^\alpha f(t)$, Grünwald–Letnikov ($\alpha \in \mathbb{R}^+$) | $O(h)$ / Spectral | Viscoelasticity, anomalous diffusion, fractional control |

```vetra
$enum: FiniteDiffScheme { ForwardO1, BackwardO1, CentralO2, CentralO4, CentralO6, RichardsonExtrap, ComplexStepDeriv }
$enum: FractionalDef    { Caputo, RiemannLiouville, GrunwaldLetnikov }

$struct: Dual64 {
    float64 val;
    float64 deriv;
    $fn:"constant"(float64 c) -> Dual64;
    $fn:"variable"(float64 x) -> Dual64;
}

$struct: HyperDual {                        # Exact f(x), df/dx, df/dy, and mixed d^2f/dxdy!
    float64 f0; float64 f1; float64 f2; float64 f12;
}

$cls: "RevTape" {                           # Reverse-Mode Automatic Differentiation Tape
    $fn:"new"() -> RevTape;
    $fn:"var"(float64 init_val) -> u64;
    $fn:"backward"(u64 scalar_output_id) -> $arr[float64]; # Full gradient vector d(out)/d(vars)
    $fn:"clear"() -> void;
}

$cls: "DiffEngine" {
    $mtd: "deriv_forward_dual"(Fn[Dual64(Dual64)] f, float64 x) -> (float64 val, float64 df);
    $mtd: "deriv_numeric"(Fn[float64(float64)] f, float64 x, u32 order <- 1u, FiniteDiffScheme scheme <- FiniteDiffScheme::CentralO4, float64 h <- 1e-5) -> float64;
    $mtd: "grad"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> $arr[float64];
    $mtd: "jacobian"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x) -> Mat[float64];
    $mtd: "hessian"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> Mat[float64];
    $mtd: "jvp"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, &$arr[float64] v) -> ($arr[float64] y, $arr[float64] Jv);
    $mtd: "directional_deriv"(Fn[float64(&$arr[float64])] f, &$arr[float64] x, &$arr[float64] unit_dir_v) -> float64;
    $mtd: "fractional_deriv"(Fn[float64(float64)] f, float64 alpha, float64 t_eval, float64 t0 <- 0.0, FractionalDef def <- FractionalDef::Caputo) -> float64;
}
```

## 10.1 Finite-Difference Stencils, Optimal Step and Accuracy

With machine epsilon `eps = 2^-52 = 2.22e-16` the total error of a `p`-th order stencil is `C h^p |f^(p+1)| + eps |f| / h`, minimised at `h* ~ (eps |f| / (p C |f^(p+1)|))^(1/(p+1))`. The defaults below are those used when the caller passes `h = NaN` (recommended; the explicit `h <- 1e-5` default of `deriv_numeric` is a fixed compromise for `CentralO4`).

| Scheme | Stencil for `f'(x)` | Truncation error | `h*` (relative to `max(|x|, 1)`) | Best attainable error |
| :--- | :--- | :--- | :---: | :---: |
| `ForwardO1` | `(f(x+h) - f(x)) / h` | `-h f''/2` | `sqrt(eps) = 1.5e-8` | `~ 1e-8` |
| `BackwardO1` | `(f(x) - f(x-h)) / h` | `+h f''/2` | `1.5e-8` | `~ 1e-8` |
| `CentralO2` | `(f(x+h) - f(x-h)) / (2h)` | `-h^2 f^(3)/6` | `eps^(1/3) = 6.1e-6` | `~ 1e-11` |
| `CentralO4` | `(-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h)) / (12h)` | `h^4 f^(5)/30` | `eps^(1/5) = 7.4e-4` | `~ 1e-13` |
| `CentralO6` | `(f(x+3h) - 9 f(x+2h) + 45 f(x+h) - 45 f(x-h) + 9 f(x-2h) - f(x-3h)) / (60h)` | `-h^6 f^(7)/140` | `eps^(1/7) = 4.2e-3` | `~ 1e-14` |
| `ComplexStepDeriv` | `Im f(x + i h) / h` | `-h^2 f^(3)/6` | `h = 1e-20` (no cancellation, so `h` may be arbitrarily small) | `~ eps` |
| Second derivative, central O2 | `(f(x+h) - 2 f(x) + f(x-h)) / h^2` | `h^2 f^(4)/12` | `eps^(1/4) = 1.2e-4` | `~ 1e-8` |

`deriv_numeric(f, x, order >= 3)` builds the stencil with **Fornberg's algorithm** (weights of any derivative order on arbitrary node sets, `O(n^2)` per stencil) instead of tabulated coefficients; `order` is limited to `1..=8` (`ERR_CALC_STEP_SIZE_INVALID` otherwise). **Complex step restrictions**: `f` must be analytic and must not use `abs`, `max`, comparisons or `conj` on the perturbed argument (`ERR_CALC_NON_ANALYTIC_COMPLEX_STEP` when the imaginary part of a branch-free probe `f(x + i 1e-30)` differs from the real-path derivative by more than `1e-6` relative).

```vetra
$struct: StencilWeights {
    $arr[float64] nodes;                  # offsets in units of h, e.g. [-2, -1, 0, 1, 2]
    $arr[float64] weights;                # sum_i w_i f(x + nodes_i h) / h^deriv_order
    u32 deriv_order;
    u32 accuracy_order;                   # p in O(h^p)
}

$cls: "FiniteDifferenceTools" {
    # COMPUTE, O(n^2); Fornberg 1988 recurrence, exact rational weights for integer nodes
    $mtd: "fornberg_weights"(&$arr[float64] nodes, u32 deriv_order, float64 x0 <- 0.0) -> Result[StencilWeights, CalculusError];
    # numpy.gradient: second-order interior, edge_order 1 or 2 at the ends; non-uniform spacing supported
    $mtd: "gradient_samples"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0, u8 edge_order <- 1u) -> Result[$arr[float64], CalculusError];
    # numpy.diff: n-th discrete difference, output length len - n
    $mtd: "diff_samples"(&$arr[float64] y, u32 n <- 1u) -> Result[$arr[float64], CalculusError];
    # scipy.misc.derivative / findiff: optimal-step derivative of order 1..8 using Richardson on the chosen scheme
    $mtd: "derivative_richardson"(Fn[float64(float64)] f, float64 x, u32 order <- 1u, float64 h0 <- 0.5, u32 levels <- 6u) -> SolverReport[float64];
    # Complex step, requires analytic f; COMPUTE
    $mtd: "deriv_complex_step"(Fn[cmplx-float64(cmplx-float64)] f, float64 x, float64 h <- 1e-20) -> Result[float64, CalculusError];
}
```

## 10.2 Forward, Reverse and Taylor-Mode Automatic Differentiation

**Choosing the mode** (`DiffEngine::jacobian` picks automatically, `JacobianMode::Auto`): for `f: R^n -> R^m` forward mode costs `n` passes (one per column), reverse mode `m` passes (one per row), each `c * cost(f)` with `c ~ 2-3` forward and `c ~ 3-4` reverse (Griewank-Walther). Forward is chosen when `n <= m`, reverse otherwise; with a sparsity pattern the pass count is the colouring number `p` of Section 4.1 instead of `n` or `m`.

| Quantity | Cost (in evaluations of `f`) | Memory | Method |
| :--- | :--- | :--- | :--- |
| gradient of scalar `f: R^n -> R` | `~ 4` (independent of `n`) | `O(ops)` tape | reverse (`RevTape::backward`) |
| directional derivative / `jvp` | `~ 2.5` | `O(1)` extra | forward (`Dual64`) |
| `vjp` (`v^T J`) | `~ 4` | `O(ops)` | reverse |
| dense Jacobian `m x n` | `min(n, m) * c` | forward `O(1)`, reverse `O(ops)` | `JacobianMode::{Forward, Reverse, Auto}` |
| Hessian-vector product `H v` | `~ 10` | `O(ops)` | forward-over-reverse (`hvp`) |
| dense Hessian | `n` hvp = `~ 10 n` | `O(ops)` | forward-over-reverse; symmetric colouring when sparse |
| `k`-th order Taylor coefficients of a univariate `f` | `O(k^2)` per elementary op (naive), `O(k log k)` with FFT convolution for `k > 64` | `O(k)` per node | Taylor mode (`TaylorJet[N]`) |

**Taylor-mode propagation** (the algebra behind `TaylorJet`): for jets `x = sum x_j t^j` the product is the Cauchy convolution `(x y)_k = sum_(j=0..k) x_j y_(k-j)`, and elementary functions use the recurrences
- `y = exp(x)`: `y_k = (1/k) sum_(j=1..k) j x_j y_(k-j)`, `y_0 = exp(x_0)`;
- `y = ln(x)`: `y_k = (x_k - (1/k) sum_(j=1..k-1) j y_j x_(k-j)) / x_0`;
- `s = sin(x), c = cos(x)`: `s_k = (1/k) sum_(j=1..k) j x_j c_(k-j)`, `c_k = -(1/k) sum_(j=1..k) j x_j s_(k-j)`;
- `y = x^a`: `y_k = (1/(k x_0)) sum_(j=1..k) (a j - (k - j)) x_j y_(k-j)`.
The `k`-th derivative is `k! * c_k` (exact to rounding; no step size and no cancellation, unlike repeated finite differences). This is the engine of the `limit_eval` L'Hôpital stage (Section 1.2) and of `series_expansions::taylor_series` in the series member.

**Reverse-tape memory control.** `RevTape` stores one node (`value`, `parent ids`, `partials`, 40 bytes for binary ops) per elementary operation in a `$vmem.$tier2_dram` arena that spills to `$tier3_cxl` above `tape_spill_bytes`. `RevTape::checkpointed(segments)` applies Griewank's binomial *revolve* schedule: with `s` snapshots a program of `L` steps is reversed with `O(L^(1+1/s))` recomputation and `O(s)` live segments instead of `O(L)` tape; `segments = 0` disables it. Exhausting the arena budget returns `ERR_CALC_TAPE_MEMORY_EXHAUSTED`. The tensor-scale autograd used by `$std::ml` is the separate WUBE engine ([`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)); `RevTape` is the scalar-loss tape for numerical analysis code and does **not** share state with WUBE.

```vetra
$enum: JacobianMode { Auto, Forward, Reverse, Sparse }

$struct: Dual2 {                          # second-order forward: f, f', f'' (num-dual `Dual2`, JAX `jet` order 2)
    float64 v0; float64 v1; float64 v2;   # value, first, second derivative (NOT divided by 2)
    $fn:"variable"(float64 x) -> Dual2;
    $fn:"constant"(float64 c) -> Dual2;
    $operator: "+"(const &Dual2 r) -> Dual2 { $ret Dual2 { v0: $cslf.v0 + r.v0, v1: $cslf.v1 + r.v1, v2: $cslf.v2 + r.v2 }; }
    $operator: "*"(const &Dual2 r) -> Dual2 {
        # (fg)'' = f'' g + 2 f' g' + f g''
        $ret Dual2 { v0: $cslf.v0 * r.v0, v1: $cslf.v1 * r.v0 + $cslf.v0 * r.v1,
                     v2: $cslf.v2 * r.v0 + 2.0 * $cslf.v1 * r.v1 + $cslf.v0 * r.v2 };
    }
}

$cls: "RevTapeEx" {
    # COMPUTE; records 40-byte nodes; growth beyond arena budget -> ERR_CALC_TAPE_MEMORY_EXHAUSTED
    $mtd: "checkpointed"(u32 segments, u64 tape_spill_bytes <- 268435456u) -> Result[RevTape, CalculusError];
    $mtd: "vjp"(&$arr[u64] outputs, &$arr[float64] cotangent) -> $arr[float64];
}

$cls: "DiffEngineEx" {
    # COMPUTE unless suffixed _async
    $mtd: "jacobian_mode"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, JacobianMode mode <- JacobianMode::Auto) -> Result[Mat[float64], CalculusError];
    $mtd: "vjp"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, &$arr[float64] v) -> ($arr[float64] y, $arr[float64] vTJ);
    $mtd: "hvp"(Fn[float64(&$arr[float64])] f, &$arr[float64] x, &$arr[float64] v) -> $arr[float64];     # forward-over-reverse
    $mtd: "linearize"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x) -> (Fn[$arr[float64](&$arr[float64])] jvp_at_x, $arr[float64] y);
    $mtd: "taylor_coeffs"(Fn[float64(float64)] f, float64 x0, u32 order) -> Result[$arr[float64], CalculusError]; # c_k = f^(k)(x0)/k!, order <= 64
    $mtd: "laplacian"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> float64;                         # trace of Hessian via n hvp
    $mtd: "divergence"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x) -> float64;
    $mtd: "curl3"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x) -> Result[Arr[float64:3], CalculusError];
    # Register a hand-written derivative rule (JAX custom_jvp/custom_vjp, PyTorch autograd.Function):
    $mtd: "register_custom_rule"($string op_name, Fn[$arr[float64](&$arr[float64])] forward, Fn[$arr[float64](&$arr[float64], &$arr[float64])] backward) -> Result[$void, CalculusError];
    $async $mtd: "jacobian_async"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, JacobianMode mode, &CancelToken cancel) -> Result[Mat[float64], CalculusError];
}
```

> **PENDING CONVENTION (R2-D5-01)**: `$operator: "+"(const &T r)` (no explicit receiver; the instance is reached as `$cslf`) is the conventions' spelling (oop-and-meta-programming.md Section 10.1); the struct-literal form `Dual2 { v0: .., v1: .. }` with `name: value` fields follows the dominant usage of the std docs (the conventions only show `$cslf`/`$build` forms). Both are used here as written elsewhere in `std/`.

## 10.3 Fractional Derivatives: Definitions and Schemes

For `0 < alpha < 1` (extended to `n-1 < alpha < n` by `n = ceil(alpha)`):
- Riemann-Liouville: `D^alpha f(t) = (1/Gamma(n - alpha)) d^n/dt^n integral_(t0)^t (t - tau)^(n-alpha-1) f(tau) d tau`.
- Caputo: `D^alpha f(t) = (1/Gamma(n - alpha)) integral_(t0)^t (t - tau)^(n-alpha-1) f^(n)(tau) d tau`; relates to RL by `D^alpha_C f = D^alpha_RL f - sum_(k<n) f^(k)(t0) (t - t0)^(k-alpha) / Gamma(k - alpha + 1)`, so the two agree only when `f^(k)(t0) = 0` for `k < n`. Caputo is the right choice for initial-value problems with ordinary initial data.
- Grunwald-Letnikov (the discrete scheme): `D^alpha f(t) ~= h^(-alpha) sum_(k=0..N) w_k f(t - k h)`, `w_0 = 1`, `w_k = w_(k-1) (1 - (alpha + 1)/k)`; first-order accurate (`O(h)`), equal to RL for sufficiently smooth `f`.
- **L1 scheme** used for Caputo with `0 < alpha < 1` on grid `t_j = t0 + j h`: `D^alpha f(t_N) ~= (h^(-alpha) / Gamma(2 - alpha)) sum_(j=0..N-1) b_j (f(t_(N-j)) - f(t_(N-j-1)))`, `b_j = (j+1)^(1-alpha) - j^(1-alpha)`; error `O(h^(2-alpha))`.
Test oracle: `D^alpha t^p = Gamma(p + 1)/Gamma(p + 1 - alpha) t^(p-alpha)` (RL with `t0 = 0`, `p > -1`); `alpha = 1/2`, `f = t`, `t = 1` gives `Gamma(2)/Gamma(1.5) = 1.1283791670955126`. Cost is `O(N)` per evaluation point (memory kernel), `O(N log N)` per full grid with FFT convolution; the history kernel makes fractional operators non-local: `fractional_deriv` must be given the whole grid and cannot be restarted from a mid-point without `t0`.

---

# 11. NUMERICAL, OSCILLATORY, CONTOUR & HIGH-DIMENSIONAL INTEGRATION (`$std::advmath::integrate`)

| Quadrature / Integral Engine | Domain & Weight Function | Strength / Specialty |
| :--- | :---: | :--- |
| **`Midpoint` / `Trapezoidal` / `Simpson` / `Boole`** | Tabular or analytic $[a,b]$ | Fast composite fixed-grid rules for sampled curves |
| **`Romberg`** | Smooth $[a,b]$ | Richardson extrapolation on dyadic trapezoidal refinements |
| **Adaptive `GaussKronrod` (`GK15`, `GK21`, `GK61`)** | $[a,b]$ or $[a, \pm\infty]$ (`quad_gk`) | General-purpose gold-standard adaptive integrator with tight error bound |
| **`GaussLegendre` / `GaussChebyshev` / `GaussHermite` / `GaussLaguerre`** | Weights $1$, $1/\sqrt{1-x^2}$, $e^{-x^2}$, $e^{-x}$ | Exponential convergence for orthogonal weight integrals |
| **`ClenshawCurtis` & `TanhSinh` (Double Exponential)** | Endpoint singularities $(x-a)^{-\alpha}$ | Integrates cusp/logarithmic endpoint blowups smoothly |
| **Oscillatory `Filon` / `Levin` / `QAWO`** | $\int f(x)\cos(\omega x)dx$, $\sin(\omega x)$ | Rapid oscillations $\omega \gg 1$ without requiring $\omega$-dense grids |
| **`dblquad` / `tplquad` / `nquad` & Sparse `Smolyak`** | Bounded/Curved $2\text{D}$–$8\text{D}$ regions | Variable inner limits $g_1(x) \le y \le g_2(x)$ |
| **Quasi-Monte Carlo (`Sobol`, `Halton`) & `VEGAS` MC** | $d > 8$ hypercubes $[a_i, b_i]^d$ | High-dimensional integrals with importance-sampling variance reduction |
| **Line, Surface Flux & Complex Contour** | $\int_C f ds$, $\int_C \mathbf{F}\cdot d\mathbf{r}$, $\iint_S \mathbf{F}\cdot d\mathbf{S}$, $\oint_\gamma f(z)dz$ | Vector calculus & complex residue integration |

```vetra
$enum: QuadRule1D   { GK15, GK21, GK61, Romberg, TanhSinhDoubleExp, ClenshawCurtis, GaussLegendre, GaussHermite, GaussLaguerre, PattersonNonAdaptive, DoublyAdaptiveClenshawCurtis }
$enum: OscWeight    { CosineOmegaX, SineOmegaX }
$enum: McEngineKind { SobolQmc, HaltonQmc, VegasAdaptiveImportance, PlainPseudoRandom }

$cls: "IntegrateEngine" {
    $mtd: "quad_gk"(Fn[float64(float64)] f, float64 a, float64 b, QuadRule1D rule <- QuadRule1D::GK21, SolverTolerance tol <- default) -> SolverReport[float64];
    $mtd: "quad_oscillatory"(Fn[float64(float64)] f, float64 a, float64 b, OscWeight weight, float64 omega) -> SolverReport[float64];
    $mtd: "cauchy_principal_value"(Fn[float64(float64)] f, float64 a, float64 b, float64 pole_c) -> SolverReport[float64];
    $mtd: "quad_samples"(&$arr[float64] x_grid, &$arr[float64] y_vals, $string rule <- "Simpson") -> float64;
    $mtd: "dblquad"(Fn[float64(float64, float64)] f, float64 ax, float64 bx, Fn[float64(float64)] y_lo, Fn[float64(float64)] y_hi) -> SolverReport[float64];
    $mtd: "tplquad"(Fn[float64(float64, float64, float64)] f, float64 ax, float64 bx, Fn[float64(float64)] y_lo, Fn[float64(float64)] y_hi, Fn[float64(float64, float64)] z_lo, Fn[float64(float64, float64)] z_hi) -> SolverReport[float64];
    $mtd: "monte_carlo_nd"(Fn[float64(&$arr[float64])] f_nd, &$arr[float64] lo, &$arr[float64] hi, u64 samples <- 100000u, McEngineKind kind <- McEngineKind::VegasAdaptiveImportance) -> SolverReport[float64];
    $mtd: "line_integral_scalar"(Fn[float64(&$arr[float64])] f, Fn[$arr[float64](float64)] curve_r, float64 t0, float64 t1) -> float64;
    $mtd: "line_integral_vector"(Fn[$arr[float64](&$arr[float64])] F, Fn[$arr[float64](float64)] curve_r, float64 t0, float64 t1) -> float64;
    $mtd: "flux_surface"(Fn[$arr[float64](&$arr[float64])] F, Fn[$arr[float64](float64, float64)] surf_r, float64 u0, float64 u1, float64 v0, float64 v1) -> float64;
    $mtd: "contour_complex"(Fn[cmplx-float64(cmplx-float64)] f_z, Fn[cmplx-float64(float64)] gamma_t, float64 t0, float64 t1) -> cmplx-float64;
}

$export: {
    LimitDirection, ContinuityClass, LimitMethod, LimitReport,
    AsymptoteReport, LimitsEngine, FiniteDiffScheme, FractionalDef,
    Dual64, HyperDual, RevTape, DiffEngine, SciPyIntegrateDifferentiateParity,
    QuadRule1D, OscWeight, McEngineKind, IntegrateEngine,
    TaylorJet, SparseJacobianColoring, KronrodNodeTable, CalculusError,
    $state_calc_expr_uninitialized, $state_calc_limit_extrapolating, $state_calc_autodiff_forward_sweep, $state_calc_autodiff_reverse_adjoint,
    $state_calc_quad_adaptive_bisect, $state_calc_converged_certified, $state_calc_singularity_or_nan_fault, CalculusQuadStateMachine,
    execute_adaptive_gk_pipeline
};

# Complete scipy.integrate & scipy.differentiate Functional Parity:
$cls: "SciPyIntegrateDifferentiateParity" {
    # Integration: quad, quad_vec, dblquad, tplquad, nquad, fixed_quad, trapezoid, simpson, romb,
    # cumulative_trapezoid, cumulative_simpson, tanhsinh, cubature, qmc_quad, lebedev_rule, newton_cotes,
    # roots_legendre, roots_chebyt, roots_chebyu, roots_jacobi, roots_laguerre, roots_hermite, roots_gegenbauer
    $mtd: "quad"(Fn[float64(float64)] func, float64 a, float64 b, float64 epsabs <- 1.49e-8, float64 epsrel <- 1.49e-8) -> (float64 y, float64 abserr);
    $mtd: "quad_vec"(Fn[$arr[float64](float64)] f, float64 a, float64 b, float64 epsabs <- 1e-200, float64 epsrel <- 1e-8) -> ($arr[float64] res, float64 err);
    $mtd: "nquad"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] ranges) -> (float64 y, float64 abserr);
    $mtd: "fixed_quad"(Fn[float64(float64)] func, float64 a, float64 b, usize n <- 5u) -> (float64 val, Option[float64] none);
    $mtd: "trapezoid"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0) -> float64;
    $mtd: "simpson"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0) -> float64;
    $mtd: "romb"(&$arr[float64] y, float64 dx <- 1.0) -> float64;
    $mtd: "cumulative_trapezoid"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0, Option[float64] initial <- None) -> $arr[float64];
    $mtd: "cumulative_simpson"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0, Option[float64] initial <- None) -> $arr[float64];
    $mtd: "tanhsinh"(Fn[float64(float64)] f, float64 a, float64 b) -> SolverReport[float64];
    $mtd: "cubature"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, str rule <- "gk21") -> SolverReport[$arr[float64]];
    $mtd: "qmc_quad"(Fn[float64(&$arr[float64])] func, &$arr[float64] a, &$arr[float64] b, u32 n_estimates <- 8u, u32 n_points <- 1024u) -> (float64 integral, float64 standard_error);
    # scipy.differentiate: derivative, jacobian, hessian
    $mtd: "derivative"(Fn[float64(float64)] f, float64 x, float64 initial_step <- 0.5) -> SolverReport[float64];
    $mtd: "jacobian"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x) -> SolverReport[Mat[float64]];
    $mtd: "hessian"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> SolverReport[Mat[float64]];
}
```

## 11.1 Rule Catalog: Nodes, Exactness and Error Terms

| Rule | Nodes / formula | Exact for degree | Error term |
| :--- | :--- | :---: | :--- |
| Midpoint (composite, `n` panels, `h = (b-a)/n`) | `h sum f(a + (i - 1/2) h)` | 1 | `(b-a) h^2 f''/24` |
| Trapezoid | `h (f_0/2 + f_1 + .. + f_(n-1) + f_n/2)` | 1 | `-(b-a) h^2 f''/12`; spectrally accurate for smooth periodic integrands |
| Simpson 1/3 (`n` even) | `h/3 (f_0 + 4 f_1 + 2 f_2 + .. + f_n)` | 3 | `-(b-a) h^4 f^(4)/180` |
| Simpson 3/8 | `3h/8 (f_0 + 3 f_1 + 3 f_2 + f_3)` per 3 panels | 3 | `-(b-a) h^4 f^(4)/80` |
| Boole (`n` multiple of 4) | `2h/45 (7 f_0 + 32 f_1 + 12 f_2 + 32 f_3 + 7 f_4)` | 5 | `-8 (b-a) h^6 f^(6)/945` |
| Romberg `R(k, m)` | `R(k,m) = R(k,m-1) + (R(k,m-1) - R(k-1,m-1)) / (4^m - 1)`, `R(k,0)` trapezoid with `2^k` panels | `2m + 1` at column `m` | needs `2^k + 1` samples (`romb` requires that sample count) |
| Gauss-Legendre `n` points | roots of `P_n`, `w_i = 2 / ((1 - x_i^2) P_n'(x_i)^2)` | `2n - 1` | `(b-a)^(2n+1) (n!)^4 / ((2n+1) ((2n)!)^3) f^(2n)` |
| Gauss-Kronrod `G_n K_(2n+1)` | Kronrod extension reusing the `n` Gauss nodes; pairs `G7K15`, `G10K21`, `G30K61` | `3n + 1` (Kronrod) | QUADPACK estimate `err = |K - G|` rescaled (Section 3.2) |
| Clenshaw-Curtis | Chebyshev extrema `cos(k pi / n)`, weights by DCT-I | `n` (but comparable to Gauss in practice) | nested (reuses nodes when `n` doubles) |
| Tanh-sinh (double exponential) | `x = tanh((pi/2) sinh t)`, `w = (pi/2) cosh t / cosh^2((pi/2) sinh t)`, step `h` halved per level | analytic integrands with endpoint singularities | doubly-exponential: digits roughly double per level |
| Exp-sinh / sinh-sinh | `x = exp((pi/2) sinh t)` on `[0, inf)`; `x = sinh((pi/2) sinh t)` on `(-inf, inf)` | analytic integrands | double-exponential decay of the transformed integrand |
| Gauss-Hermite / Laguerre / Jacobi | roots of `H_n`, `L_n^(a)`, `P_n^(a,b)` via Golub-Welsch eigenproblem of the Jacobi matrix | `2n - 1` | weights `e^(-x^2)`, `x^a e^(-x)`, `(1-x)^a (1+x)^b` |

Nodes and weights for `n <= 100` (Legendre) / `n <= 512` (others) are generated by Golub-Welsch (`O(n^2)`) with Newton polishing, or by Bogaert's asymptotic `O(n)` method for Legendre `n > 100`; **tables are never hard-coded** except the pairs `G7K15`, `G10K21`, `G30K61`, `G15K31`, which are stored as `KronrodNodeTable` constants (Section 6.1) so the adaptive loop has no start-up cost.

## 11.2 QUADPACK / GSL Mapping and the Adaptive Loop

| QUADPACK / GSL | Vetra | Purpose |
| :--- | :--- | :--- |
| `QNG` / `gsl_integration_qng` | `quad_gk` with `QuadRule1D::GK21` and `max_subdivisions = 1` (Patterson 10/21/43/87 non-adaptive family: `QuadRule1D::PattersonNonAdaptive`) | smooth integrands, no subdivision |
| `QAG` / `gsl_integration_qag` | `quad_gk` (GK15/GK21/GK61 selected by the `rule` argument) | adaptive bisection |
| `QAGS` / `gsl_integration_qags` | `quad_gk` with `extrapolate = true` (epsilon algorithm on the bisection sequence) | endpoint singularities |
| `QAGP` | `quad_points(f, a, b, &breakpoints)` | known interior singularities / discontinuities |
| `QAGI` | `quad_gk` with infinite bounds (maps `x = a + (1-t)/t`) | `(a, inf)`, `(-inf, b)`, `(-inf, inf)` |
| `QAWC` | `cauchy_principal_value` | `PV integral f(x)/(x - c) dx` |
| `QAWS` | `quad_algebraic_log` | weights `(x-a)^alpha (b-x)^beta log^mu` |
| `QAWO` | `quad_oscillatory` | `integral f(x) cos(omega x) dx`, modified Clenshaw-Curtis with Chebyshev moments |
| `QAWF` | `quad_fourier_infinite` | `integral_a^inf f(x) cos/sin(omega x) dx` by summing half-period integrals with the epsilon algorithm |
| `gsl_integration_cquad` | `QuadRule1D::DoublyAdaptiveClenshawCurtis` | robust against NaN/Inf at isolated points |
| `gsl_integration_glfixed` / `fixed_quad` | `quad_gauss_fixed(n)` | fixed-order Gauss-Legendre |
| `gsl_integration_romberg` | `QuadRule1D::Romberg` | smooth |

**Adaptive loop (`GK21`)**: maintain a max-heap keyed on each interval's error `e_i`; repeatedly pop the worst interval, bisect it, evaluate both halves, push them, update `I = sum I_i`, `E = sum e_i` until `E <= max(abs_tol, rel_tol |I|)`, `subdivisions == max_subdivisions` (default 50 for QUADPACK parity, 1000 here) or the roundoff detector fires. **Error scaling** (QUADPACK): with `resasc = integral |f - I/(b-a)|` from the Kronrod nodes, `err = |K - G|`, `err <- resasc * min(1, (200 err / resasc)^(3/2))` when `resasc != 0`, then `err <- max(err, 50 eps * resabs)`; this is why the reported error is almost always conservative and why a computed `err` below `50 eps * resabs` is never returned. Returned statuses: `Converged`, `MaxIterationsReached` (subdivision limit; `ERR_CALC_SUBDIVISION_LIMIT_EXCEEDED` only under `FailurePolicy::Strict`), `DivergedOrNaN` (non-finite value; `ERR_CALC_NON_INTEGRABLE_POLE_DETECTED` when the bisection concentrates at one abscissa while `e_i` grows), `Stalled` (roundoff detected: integrand noisy at the requested tolerance).

```vetra
$cls: "IntegrateEngineEx" {
    # COMPUTE: bounded by max_subdivisions * 21 callback calls per level
    $mtd: "quad_points"(Fn[float64(float64)] f, float64 a, float64 b, &$arr[float64] breakpoints, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
    $mtd: "quad_algebraic_log"(Fn[float64(float64)] f, float64 a, float64 b, float64 alpha, float64 beta, u8 log_mode <- 0u, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];   # log_mode: 0 none, 1 ln(x-a), 2 ln(b-x), 3 both
    $mtd: "quad_fourier_infinite"(Fn[float64(float64)] f, float64 a, OscWeight weight, float64 omega, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
    $mtd: "quad_gauss_fixed"(Fn[float64(float64)] f, float64 a, float64 b, u32 n <- 5u) -> float64;
    $mtd: "exp_sinh"(Fn[float64(float64)] f, float64 a, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];            # [a, inf)
    $mtd: "sinh_sinh"(Fn[float64(float64)] f, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];                         # (-inf, inf)
    $mtd: "newton_cotes_composite"(&$arr[float64] y, float64 dx, u8 points <- 5u) -> Result[float64, CalculusError];                                   # 2..=9 point closed formulas
    $async $mtd: "quad_gk_async"(Fn[float64(float64)] f, float64 a, float64 b, QuadRule1D rule, SolverTolerance tol, &CancelToken cancel) -> Result[SolverReport[float64], CalculusError];
}
```

## 11.3 Multi-Dimensional Integration: Method Selection

| Dimension / region | Method | Convergence | Cost | Notes |
| :--- | :--- | :--- | :--- | :--- |
| 2-3, curved limits | nested adaptive GK (`dblquad`, `tplquad`) | as 1-D per level | `(21 s)^d` worst case | inner tolerance is tightened by `1/ (b-a)` of the outer level so the outer sum stays within budget |
| `d <= 8`, smooth, box | `cubature` (adaptive Genz-Malik / GK product rule) | `O(2^-m)` per refinement | `(2^d + 2d^2 + 2d + 1)` nodes per Genz-Malik cell | `scipy.integrate.cubature` parity; vector-valued integrands supported |
| `d <= ~10`, sparse smooth | Smolyak sparse grid (Clenshaw-Curtis / Gauss-Patterson) level `L` | `O(N^-r (log N)^((d-1)(r+1)))` | `O(2^L L^(d-1))` points | beats the tensor grid's `O(N^d)` |
| `d > ~8` | quasi-Monte Carlo (Sobol with Owen scrambling, Halton with Faure-Tezuka) | `O((log N)^d / N)` | `O(N d)` | randomised QMC gives a standard error from `n_estimates` independent scramblings (`qmc_quad`) |
| any `d`, rough / peaked | VEGAS adaptive importance sampling (Lepage) | `O(1/sqrt(N))` with reduced variance | `O(N d)` | grid adaptation over `iterations`; report includes `chi2/dof` consistency check (values `>> 1` mean the iterations disagree) |
| any `d`, few samples | plain MC | `O(1/sqrt(N))` | `O(N d)` | error `sigma_f V / sqrt(N)` |
| spherical `S^2` | Lebedev rules (orders 3..131, octahedral symmetry) | exact to degree = order | tabulated | `lebedev_rule` |

All MC/QMC engines are **deterministic given a seed** (counter-based `Philox4x32-10` streams, one independent stream per worker; sample count is rounded up to a multiple of the lane count). `monte_carlo_nd_async` runs worker lanes under `$pl` with `SIME` and reduces with a fixed tree order, so the result is bit-identical for any number of workers when `Reproducibility::BitExact`.

## 11.4 Vector Calculus Integrals (definitions)
- Scalar line integral: `integral_C f ds = integral_(t0)^(t1) f(r(t)) |r'(t)| dt` (`line_integral_scalar`; `|r'|` from `Dual64` forward derivative of the curve).
- Work/circulation: `integral_C F . dr = integral F(r(t)) . r'(t) dt`.
- Flux: `iint_S F . dS = iint F(r(u,v)) . (r_u x r_v) du dv`; orientation follows the sign of `r_u x r_v` (flip by swapping `(u, v)`); the engine reports `ERR_CALC_DIMENSION_MISMATCH` when `F` or the curve are not 3-vectors (flux) or `n`-vectors of equal length (line integrals).
- Complex contour: `oint f(z) dz = integral f(gamma(t)) gamma'(t) dt`; for periodic `gamma` the trapezoid rule on `t` is spectrally accurate (exponential in the number of nodes), so `contour_complex` uses `contour_pts = 2^k` trapezoid nodes with doubling until stable. Test oracle: `oint_(|z|=1) dz/z = 2 pi i`, `oint_(|z|=1) z^n dz = 0` for `n != -1`.

---

# 12. SPARSE JACOBIAN COLORING, HIGH-ORDER TAYLOR JETS & FORMAL `$stmac` SPECIFICATION

## 12.1 Graph-Colored Sparse Jacobians/Hessians & Multi-Scale Quadrature Pipelines
- **Coleman–More Distance-2 Graph Coloring (`SparseJacobianColoring`)**: Compresses sparse $m \times n$ Jacobians and symmetric Hessians into $p \ll n$ compressed seed directions, evaluating the full sparse Jacobian in $p$ batched SIMD `Dual64` passes!
- **Adaptive Gauss–Kronrod Subdivision Queue (`$pl: parallel, SIME`)**: Maintains a max-heap priority queue of sub-intervals $[a_k, b_k]$ ranked by local Kronrod–Gauss error discrepancy $|I_{K21} - I_{G10}|$, bisecting the top-$K$ worst intervals in parallel across SIMD lanes.

```vetra
@error_band("E12060..E12079")
$enum: CalculusError : u16 {
    ERR_CALC_INDETERMINATE_ESSENTIAL_SINGULARITY = 12060,   # legacy IndeterminateEssentialSingularity: every L'Hopital order up to max_lhopital_depth is 0/0
    ERR_CALC_TAPE_MEMORY_EXHAUSTED               = 12061,   # legacy TapeMemoryExhausted: RevTape arena + spill budget exceeded
    ERR_CALC_SUBDIVISION_LIMIT_EXCEEDED          = 12062,   # legacy SubdivisionLimitExceeded (FailurePolicy::Strict only)
    ERR_CALC_NON_INTEGRABLE_POLE_DETECTED        = 12063,   # legacy NonIntegrablePoleDetected: NaN/inf concentrated at one abscissa
    ERR_CALC_INVALID_BOUNDS                      = 12064,   # NaN bound, or a == b == +-inf, or break point outside (a, b)
    ERR_CALC_DIMENSION_MISMATCH                  = 12065,   # vector/curve/surface/grid lengths incompatible
    ERR_CALC_NON_ANALYTIC_COMPLEX_STEP           = 12066,   # complex-step probe found a non-analytic operation in f
    ERR_CALC_STEP_SIZE_INVALID                   = 12067,   # h <= 0, non-finite h, or derivative order outside 1..=8
    ERR_CALC_INVALID_FRACTIONAL_ORDER            = 12068,   # alpha <= 0 (or alpha integer with a non-integer-order scheme requested)
    ERR_CALC_JET_ORDER_OVERFLOW                  = 12069,   # taylor order > 64 or exceeds TaylorJet[N] capacity
    ERR_CALC_COLORING_PATTERN_INCONSISTENT       = 12070,   # supplied sparsity pattern misses a structural non-zero found at run time
    ERR_CALC_CALLBACK_NON_FINITE                 = 12071,   # user callback returned NaN/inf where finite required (not an isolated singular point)
    ERR_CALC_OSCILLATORY_PARAM_INVALID           = 12072,   # omega == 0 or non-finite for QAWO/QAWF weights
    ERR_CALC_PATH_LIMIT_INCONCLUSIVE             = 12073,   # multivariate probing exhausted without agreement or refutation
    ERR_CALC_CUSTOM_RULE_CONFLICT                = 12074    # register_custom_rule for an op name that already has a rule
}

$struct: TaylorJet[N <- 8u] {
    Arr[float64:N] jet_coeffs;              # c_k = f^(k)(x0) / k!
}

$struct: SparseJacobianColoring {
    u32 num_colors_p;
    $arr[u32] column_color_map;
    Mat[float64] compressed_seed_matrix;
}

$struct: $state_calc_expr_uninitialized {
    u64 task_id;
}

$struct: $state_calc_limit_extrapolating {
    u32 richardson_tableau_row;
    float64 wynn_epsilon_est;
    float64 step_delta;
}

$struct: $state_calc_autodiff_forward_sweep {
    u64 primal_ops_count;
    u32 directional_seeds_active;
}

$struct: $state_calc_autodiff_reverse_adjoint {
    u64 adjoint_nodes_remaining;
    float64 grad_l2_norm;
}

$struct: $state_calc_quad_adaptive_bisect {
    u32 active_subintervals;
    float64 global_integral_sum;
    float64 global_error_bound;
}

$struct: $state_calc_converged_certified {
    float64 final_value;
    float64 certified_abs_error;
    u64 total_fn_evals;
}

$struct: $state_calc_singularity_or_nan_fault {
    CalculusError error_code;
    float64 offending_abscissa_x;
}

# Edge-list form (Form E, state-machines.md 1.6.1). Execution class: ASYNC actor; the active-state commit is the single SYNC-GATE CAS.
$stmac: ($name <- "CalculusQuadStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_calc_expr_uninitialized, $struct:$state_calc_limit_extrapolating,
        $struct:$state_calc_autodiff_forward_sweep, $struct:$state_calc_autodiff_reverse_adjoint,
        $struct:$state_calc_quad_adaptive_bisect, $struct:$state_calc_converged_certified,
        $struct:$state_calc_singularity_or_nan_fault
    ];
    $init: $struct:$state_calc_expr_uninitialized;

    $transition: (from: $state_calc_expr_uninitialized,        to: $state_calc_limit_extrapolating,       on: trigger);   # begin_wynn_epsilon_or_lhopital_limit
    $transition: (from: $state_calc_limit_extrapolating,       to: $state_calc_converged_certified,       on: clock, if: $state_calc_limit_extrapolating.step_delta <= 1e-12);
    $transition: (from: $state_calc_expr_uninitialized,        to: $state_calc_autodiff_forward_sweep,    on: trigger);   # trace_wengert_primal_graph
    $transition: (from: $state_calc_autodiff_forward_sweep,    to: $state_calc_autodiff_reverse_adjoint,  on: clock);     # propagate_cotangent_adjoints_backward
    $transition: (from: $state_calc_autodiff_reverse_adjoint,  to: $state_calc_converged_certified,       on: clock, if: $state_calc_autodiff_reverse_adjoint.adjoint_nodes_remaining == 0u);
    $transition: (from: $state_calc_expr_uninitialized,        to: $state_calc_quad_adaptive_bisect,      on: trigger);   # seed_gauss_kronrod_21_root_interval
    $transition: (from: $state_calc_quad_adaptive_bisect,      to: $state_calc_singularity_or_nan_fault,  on: fault);     # non_integrable_pole_or_nan_encountered
    $transition: (from: $state_calc_quad_adaptive_bisect,      to: $state_calc_converged_certified,       on: clock, if: $state_calc_quad_adaptive_bisect.global_error_bound <= 1e-10);
}

# Working set: stack + $vmem.$tier0_cache (one 21-node panel per lane); heap of intervals in $vmem.$tier2_dram.
# Execution class: ASYNC (returns $handle); the callback `f` must be reentrant and is invoked from SIME lanes.
$pl: ($name <- "adaptive_gk_pipeline"; $threading <- SIME; $pipelining <- parallel; $issue_width <- 2) {
    $stage: 1 <- $fn:"evaluate_21_point_kronrod_abscissas"(Fn[float64(float64)] f, &KronrodNodeTable tbl, float64 lo, float64 hi) -> (float64 k21, float64 g10, float64 resabs, float64 resasc) {
        # 21 independent callback evaluations (SIME lanes); symmetric pairs f(c-dx), f(c+dx) summed before weighting
        $ret quad_panel_gk21(f, &tbl, lo, hi);
    };
    $stage: 2 <- $fn:"accumulate_gauss10_kronrod21_error"(float64 k21, float64 g10, float64 resabs, float64 resasc) -> float64 {
        # QUADPACK scaling of |K21 - G10| (Section 3.2)
        float64 e <- abs(k21 - g10);
        e <- (resasc != 0.0 && e != 0.0) ? resasc * min(1.0, pow(200.0 * e / resasc, 1.5)) : e;
        $ret max(e, 50.0 * 2.220446049250313e-16 * resabs);
    };
}

$fn: "execute_adaptive_gk_pipeline"(Fn[float64(float64)] f, float64 a, float64 b) -> Result[SolverReport[float64], CalculusError] {
    $ret IntegrateEngine::quad_gk(f, a, b, QuadRule1D::GK21, default);
}
```

---

# 13. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    LimitsEngine, LimitDirection, LimitMethod,
    DiffEngine, Dual64, IntegrateEngine, QuadRule1D
} $from "$std::advmath::calculus";

$fn: "entry_calculus_limits_demo"() -> i32 {
    # 1. Limit of sin(x)/x as x -> 0
    $var: auto lam_1 <- $lambda(float64 x): sin(x) / x;
    LimitReport lim <- LimitsEngine::limit_eval(lam_1, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);

    # 2. Second derivative of e^x at 1 by the 4th-order central stencil (expected 2.718281828459045, |err| < 1e-8)
    $var: auto lam_2 <- $lambda(float64 x): exp(x);
    float64 d2f <- DiffEngine::deriv_numeric(lam_2, 1.0, 2u);
    # 3. int_-1^1 dx/(1+x^2) = 2 atan(1) = pi/2 = 1.5707963267948966 by GK61
    $var: auto lam_3 <- $lambda(float64 x): 1.0 / (1.0 + x * x);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(lam_3, -1.0, 1.0, QuadRule1D::GK61);
    assert_close(q.result, 1.5707963267948966, 1e-14, 0.0, "atan integral");
    assert_close(d2f, 2.718281828459045, 1e-8, 0.0, "d2/dx2 exp");
    $ret 0;
}

# Worked example 2: exact gradient and Hessian-vector product by AD, GK on a singular integrand, nsum
$fn: "entry_calculus_ad_and_singular_demo"() -> i32 {
    # Rosenbrock f(x, y) = (1-x)^2 + 100 (y - x^2)^2, minimum at (1, 1)
    $var: $arr[float64] x <- [-1.2, 1.0];
    $var: auto lam_rosen <- $lambda(&$arr[float64] p): (1.0 - p[0]) * (1.0 - p[0]) + 100.0 * (p[1] - p[0] * p[0]) * (p[1] - p[0] * p[0]);
    $var: $arr[float64] g <- DiffEngine::grad(lam_rosen, &x);
    # analytic gradient at (-1.2, 1): [2(x-1) - 400 x (y - x^2), 200 (y - x^2)] = [-215.6, -88.0]
    assert_close(g[0], -215.6, 1e-13, 0.0, "grad_x");
    assert_close(g[1],  -88.0, 1e-13, 0.0, "grad_y");

    # Endpoint singularity: int_0^1 ln(x) dx = -1 (tanh-sinh handles the log blow-up at 0 without help)
    $var: auto lam_4 <- $lambda(float64 t): log(t);
    SolverReport[float64] ln_int <- IntegrateEngine::quad_gk(lam_4, 0.0, 1.0, QuadRule1D::TanhSinhDoubleExp);
    assert_close(ln_int.result, -1.0, 1e-13, 0.0, "int ln");

    # Basel sum sum_{k>=1} 1/k^2 = pi^2/6 = 1.6449340668482264 (Euler-Maclaurin tail)
    $var: auto lam_5 <- $lambda(i64 k): 1.0 / ((k as float64) * (k as float64));
    SolverReport[float64] basel <- SeriesSum::nsum(lam_5, 1, None, default).unwrap();
    assert_close(basel.result, 1.6449340668482264, 1e-12, 0.0, "basel");
    $ret 0;
}
```

---

# 14. COMPLETE API REFERENCE ADDENDUM — DUAL128, ORTHOGONAL QUADRATURE, EDGE CASES & BENCHMARKS

## 14.1 Missing Structs, `Dual64` Algebra & Orthogonal Quadrature Rules

```vetra
$struct: Dual128 {
    float128 val;
    float128 deriv;
    $fn:"constant"(float128 c) -> Dual128;
    $fn:"variable"(float128 x) -> Dual128;
}

$struct: KronrodNodeTable {
    u32 order_n;                   # e.g. 15, 21, 61
    $arr[float64] abscissas_x;
    $arr[float64] kronrod_weights;
    $arr[float64] gauss_weights;
}

# Dual64 elementary & transcendental overloads (chain rule: f(a+b*eps) = f(a) + f'(a)*b*eps)
$fn:"dual_sin"(Dual64 x) -> Dual64;
$fn:"dual_cos"(Dual64 x) -> Dual64;
$fn:"dual_exp"(Dual64 x) -> Dual64;
$fn:"dual_log"(Dual64 x) -> Dual64;
$fn:"dual_sqrt"(Dual64 x) -> Dual64;
$fn:"dual_pow"(Dual64 base, float64 exp) -> Dual64;

# Orthogonal quadrature nodes & weights (scipy.special.roots_* parity)
$fn:"roots_legendre"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_chebyt"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_chebyu"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_jacobi"(u32 n, float64 alpha, float64 beta) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_laguerre"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_hermite"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_gegenbauer"(u32 n, float64 alpha) -> ($arr[float64] x, $arr[float64] w);
$fn:"lebedev_rule"(u32 order) -> ($arr[Arr[float64:3]] unit_pts, $arr[float64] weights);
$fn:"newton_cotes"(u32 rn, i32 equal <- 0) -> ($arr[float64] weights, float64 error_coeff);
```

## 14.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `quad_gk(f, a, b)` with `a == b` | Returns `0.0` with `0.0` error in `O(1)` | Zero function evaluations |
| `quad_gk(f, a, b)` with `a > b` | Returns `-quad_gk(f, b, a)` | Signed Riemann orientation |
| Infinite bounds `(-inf, +inf)` or `[a, +inf)` | Automatic algebraic / `tanh-sinh` coordinate map | No manual substitution required |
| Integrand returns `NaN` or non-integrable pole | `CalculusError::ERR_CALC_NON_INTEGRABLE_POLE_DETECTED` | Halts via `$state_calc_singularity_or_nan_fault` |
| `RevTape` exceeds `$vmem` arena budget | `CalculusError::ERR_CALC_TAPE_MEMORY_EXHAUSTED` | Call `tape.clear()` between optimization steps, or use `RevTapeEx::checkpointed` |
| `a` or `b` is `NaN` | `Err(ERR_CALC_INVALID_BOUNDS)` | checked before any callback call |
| `f` returns `NaN` at one isolated abscissa (e.g. `sin(x)/x` at `0.0`) | the point is dropped and the interval re-bisected; `status = Converged` with a `fn_evals` penalty | the QUADPACK nodes never hit an endpoint, so interior singular points are met only by chance; tanh-sinh never evaluates endpoints |
| `f` returns `+-inf` / `NaN` on a whole sub-interval | `Err(ERR_CALC_CALLBACK_NON_FINITE)` | distinguishes a bad callback from a genuine pole |
| non-integrable pole, e.g. `1/x` on `[-1, 1]` | `status = DivergedOrNaN` (`Err(ERR_CALC_NON_INTEGRABLE_POLE_DETECTED)` when strict) | use `cauchy_principal_value` for the PV |
| `omega == 0` in `quad_oscillatory` | `Err(ERR_CALC_OSCILLATORY_PARAM_INVALID)` | for `cos` weight reduce to `quad_gk`; for `sin` the integral is `0` |
| `deriv_numeric(order = 0)` | returns `f(x)` | `order > 8` -> `ERR_CALC_STEP_SIZE_INVALID` |
| `fractional_deriv` with integer `alpha` | falls back to the integer-order stencil (Caputo and RL coincide up to the initial-data terms) | `alpha <= 0` -> `ERR_CALC_INVALID_FRACTIONAL_ORDER` |
| Jacobian with a user sparsity pattern that misses a non-zero | `Err(ERR_CALC_COLORING_PATTERN_INCONSISTENT)` after a one-pass verification probe with a random dense seed | pattern is verified once per colouring, cached in the `SparseJacobianColoring` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CalculusError` -> `@error_band("E12060..E12079")` (15 of 20 codes used: `E12060..E12074`; `E12075..E12079` free headroom). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Complexity**: `Dual64` forward mode is `O(1)` per scalar input (`O(N)` for full gradient); `RevTape` reverse mode is `O(1)` backward sweeps for scalar outputs regardless of `N`; `GK21` is `O(21 * subdivisions)`.
- **Thread-safety & Memory ownership**: `LimitsEngine`, `DiffEngine`, and `IntegrateEngine` methods are reentrant and `$sync`-safe provided the user callback is; `RevTape` is thread-local / single-owner (mutating operations). Result structs (`SolverReport`, `LimitReport`, `Mat`) own their `$vmem` buffers (default `$tier2_dram`; `Mat` results of GPU callbacks stay in `$tier1_vram`). Quadrature scratch (21-node panels, Fornberg stencils) lives on the stack / `$tier0_cache`; the interval heap and `RevTape` arena are `$tier2_dram` (tape spill `$tier3_cxl`).
- **Determinism / numerics**: `Reproducibility::BitExact` (default) fixes the reduction order (pairwise summation over a fixed tree, no FMA re-association across panel boundaries), so results are identical on x86-64 (AVX2/AVX-512) and ARM64 (NEON/SVE2) and for any worker count; `Reproducibility::Fast` allows lane-width-dependent reduction and FMA contraction (differences stay within `a few ulp` of the sum). Callbacks are never evaluated speculatively beyond the nodes the rule defines, so a user callback with side effects sees a deterministic call sequence (per lane).

```vetra
$test: "advmath_calculus_dual_and_quad_smoke" {
    # d/dx (sin(x^2)) at x = 1.0 == 2 * cos(1.0)
    $var: auto lam_13 <- $lambda(Dual64 x): dual_sin(x * x);
    (float64 v, float64 dv) <- DiffEngine::deriv_forward_dual(
        lam_13, 1.0
    );
    assert_close(dv, 2.0 * cos(1.0), 1e-13, 0.0, "forward dual derivative");

    # int_0^pi sin(x) dx == 2.0
    $var: auto lam_14 <- $lambda(float64 x): sin(x);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(
        lam_14, 0.0, 3.141592653589793, QuadRule1D::GK21
    );
    assert_close(q.result, 2.0, 1e-12, 0.0, "int_0^pi sin");
}

$test: "advmath_calculus_edge_cases" {
    # a == b: zero evaluations
    $var: auto lam_6 <- $lambda(float64 x): 1.0 / 0.0;
    SolverReport[float64] z <- IntegrateEngine::quad_gk(lam_6, 2.0, 2.0, QuadRule1D::GK21);
    assert_eq(z.result, 0.0); assert_eq(z.fn_evals, 0u64);
    # reversed bounds flip the sign
    $var: auto lam_7 <- $lambda(float64 x): x;
    SolverReport[float64] r <- IntegrateEngine::quad_gk(lam_7, 1.0, 0.0, QuadRule1D::GK21);
    assert_close(r.result, -0.5, 1e-14, 0.0, "reversed bounds");
    # limits: sin(x)/x -> 1, and 1/x two-sided does not exist
    $var: auto lam_8 <- $lambda(float64 x): sin(x) / x;
    LimitReport l1 <- LimitsEngine::limit_eval(lam_8, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);
    assert_true(l1.exists); assert_close(l1.value, 1.0, 1e-10, 0.0, "sinc limit");
    $var: auto lam_9 <- $lambda(float64 x): 1.0 / x;
    LimitReport l2 <- LimitsEngine::limit_eval(lam_9, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);
    assert_false(l2.exists);
    assert_eq(l2.continuity, ContinuityClass::InfiniteAsymptoticPole);
    # fractional derivative oracle: D^{1/2} t at t = 1 is Gamma(2)/Gamma(1.5)
    $var: auto lam_10 <- $lambda(float64 t): t;
    float64 fd <- DiffEngine::fractional_deriv(lam_10, 0.5, 1.0, 0.0, FractionalDef::RiemannLiouville);
    assert_close(fd, 1.1283791670955126, 5e-3, 0.0, "RL half derivative (O(h) scheme)");
}

$bench: "quad_gk21_smooth_exp"(iterations: 1000, warmup: 50) {
    $var: auto lam_11 <- $lambda(float64 x): exp(-x * x);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(lam_11, -4.0, 4.0, QuadRule1D::GK21);
    black_box(&q);
}

$bench: "revtape_grad_rosenbrock_1000d"(iterations: 100, warmup: 10) {
    $var: $arr[float64] x <- $arr::filled(1000u64, 1.0);
    $var: $arr[float64] g <- DiffEngine::grad(rosenbrock_nd, &x);   # one reverse sweep, cost independent of n
    black_box(&g);
}
```

## 14.3 Helper Definitions, `$vmem` Behaviour and Additive Export

```vetra
# Single-panel Gauss-Kronrod (used by the GK21 pipeline of Section 4.1); COMPUTE, 21 callback calls
$fn:"quad_panel_gk21"(Fn[float64(float64)] f, &KronrodNodeTable tbl, float64 lo, float64 hi) -> (float64 k21, float64 g10, float64 resabs, float64 resasc);

# Gamma-weighted L1 scheme weights for Caputo with 0 < alpha < 1: b_j = (j+1)^(1-alpha) - j^(1-alpha)
$fn:"caputo_l1_weights"(float64 alpha, u64 n) -> Result[$arr[float64], CalculusError];

# Grunwald-Letnikov weights w_k = (-1)^k C(alpha, k); recurrence, O(n)
$fn:"gl_weights"(float64 alpha, u64 n) -> Result[$arr[float64], CalculusError];

$export: {
    LimitOptions, LimitsEngineEx, SeriesSum, StencilWeights, FiniteDifferenceTools,
    JacobianMode, Dual2, RevTapeEx, DiffEngineEx, IntegrateEngineEx,
    quad_panel_gk21, caputo_l1_weights, gl_weights
};
```

`$vmem` summary: stack/`$tier0_cache` for panels, Taylor jets (`TaylorJet[N]`, `N <= 64` = 512 B) and Fornberg weights; `$tier2_dram` for the interval heap (`O(max_subdivisions)` entries of 32 B), tapes and result matrices; `$tier3_cxl` only for tape spill and Smolyak grids above `2^26` points; `$tier1_vram` only when the callback itself is a GPU kernel. No call in this library allocates inside the inner node loop.

---

# 15. EXECUTION CLASSES, ASYNC TWINS & MIGRATION TABLES

## 15.1 Execution Class of Every API Group

| API group | Class | Complexity | Memory / tier | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `limit_eval`, `check_continuity`, `find_asymptotes`, `verify_squeeze`, `asymptotic_equivalence` | `COMPUTE` | `O(levels * 2^levels)` callbacks worst case, typically `< 200` | stack | bounded by `tol.max_evals` |
| `limit_multivariate_path_check` | `COMPUTE` (`ASYNC` twin for expensive `f_nd`) | `O(angular_probes * levels)` | stack | refutation-only (see 1.2) |
| `limit_sequence_accel`, `limit_sequence_levin`, `nsum`, `nprod` | `COMPUTE` | `O(max_terms^2)` for Wynn, `O(N)` for sums | `$tier0_cache` table `O(max_terms^2)` | Neumaier/pairwise summation |
| `Dual64`/`Dual128`/`HyperDual`/`Dual2` algebra, `dual_*` functions | `COMPUTE` (inline, no call overhead after inlining) | `O(1)` per op, 2-4x primal cost | registers | `Dual64` is a 16-byte POD that vectorises as 2 lanes |
| `deriv_numeric`, `derivative_richardson`, `gradient_samples`, `diff_samples`, `fornberg_weights` | `COMPUTE` | `O(order)`..`O(order^2)` callbacks | stack | |
| `grad`, `jvp`, `vjp`, `hvp`, `jacobian`, `hessian` (user callback not `$async`) | `COMPUTE` | see 2.2 | tape in `$tier2_dram` | `RevTape` allocation grows by TLB/page-table commit (the only gate, owned by `$vmem`) |
| `*_async` twins (`limit_eval_async`, `quad_gk_async`, `jacobian_async`, `monte_carlo_nd_async`, `dblquad_async`) | `ASYNC` | as the sync form | as above | return `$handle[Result[..]]`, complete via `$intr_cycle`, check `CancelToken` once per outer iteration (`ERR_ADV_MATH_CANCELLED` when it fires) |
| `quad_gk`, `quad_points`, `quad_oscillatory`, `cauchy_principal_value`, `tanhsinh`, `romb`, `trapezoid`, `simpson`, `cumulative_*` | `COMPUTE` | `O(21 * subdivisions)` | `$tier2_dram` heap | |
| `dblquad`, `tplquad`, `nquad`, `cubature`, `monte_carlo_nd`, `qmc_quad`, `flux_surface` | `COMPUTE` for `<= 2^16` evaluations, otherwise the runtime routes to the `ASYNC` twin and the sync form returns `Err(ERR_ADV_MATH_BUDGET_EXHAUSTED)` | `O(evals)` | `$tier2_dram` | the `2^16` threshold is `SolverTolerance.max_evals` default scaled by `$tc` priority; blocking on a big integral inside a routine would violate the Hyper-Async rule |
| `roots_*`, `lebedev_rule`, `newton_cotes` | `COMPUTE` (table lookup / `O(n^2)` Golub-Welsch) | `O(n^2)` | `$tier2_dram` result | cached per `(family, n)` in a lock-free table (`$sync`-safe) |
| `$stmac` / `$pl` pipeline | `ASYNC` | n/a | state arena in `$tier0_cache` | state-pointer commit is the one SYNC-GATE |

```vetra
# ASYNC integration of an expensive callback with cancellation; the caller never blocks
$async $fn:"integrate_with_deadline"(Fn[float64(float64)] f) -> Result[float64, CalculusError] {
    $var: CancelToken tok <- CancelToken::new();
    $var: $handle[Result[SolverReport[float64], CalculusError]] h <- ~> IntegrateEngineEx::quad_gk_async(f, 0.0, 1.0e3, QuadRule1D::GK61, default, &tok);
    $var: Result[SolverReport[float64], CalculusError] r <- await h;
    $var: auto lam_12 <- $lambda(SolverReport[float64] rep): rep.result;
    $ret r.map(lam_12);
}
```

## 15.2 Migration Table: Upstream Equivalent -> Vetra

| Source | Upstream call | Vetra |
| :--- | :--- | :--- |
| C (GSL) | `gsl_integration_qags`, `qagi`, `qawo`, `qawf`, `qaws`, `qawc`, `qagp`, `qng`, `cquad`, `glfixed` | Section 3.2 table |
| C (GSL) | `gsl_deriv_central/forward/backward` | `deriv_numeric(.., CentralO4 / ForwardO1 / BackwardO1)` (GSL's adaptive `h` = `h = NaN`) |
| C (GSL) | `gsl_monte_plain / miser / vegas` | `monte_carlo_nd` with `PlainPseudoRandom` / `VegasAdaptiveImportance` (`MISER` recursive stratified: `McEngineKind::MiserStratified` PENDING, see Section 8) |
| C (GSL) | `gsl_sum_levin_u_accel / utrunc_accel` | `limit_sequence_levin` / `nsum` |
| C++ (Boost.Math) | `quadrature::tanh_sinh / exp_sinh / sinh_sinh / gauss<double, N> / gauss_kronrod / trapezoidal / naive_monte_carlo` | `TanhSinhDoubleExp`, `exp_sinh`, `sinh_sinh`, `quad_gauss_fixed`, `GK15/21/61`, `Romberg`/`trapezoid`, `monte_carlo_nd` |
| C++ (Boost.Math) | `differentiation::finite_difference_derivative`, `complex_step_derivative`, `autodiff::make_fvar<T, N>` | `deriv_numeric`, `deriv_complex_step`, `TaylorJet[N]` / `taylor_coeffs` |
| C++ (Eigen unsupported) | `AutoDiffScalar`, `NumericalDiff` | `Dual64` / `jacobian_mode(Forward)`, `deriv_numeric` |
| Java (Commons Math) | `SimpsonIntegrator`, `RombergIntegrator`, `TrapezoidIntegrator`, `LegendreGaussIntegrator`, `IterativeLegendreGaussIntegrator` | `quad_samples("Simpson")` / `Romberg` / `quad_gauss_fixed` / `GaussLegendre` |
| Java (Commons Math) | `DerivativeStructure`, `FiniteDifferencesDifferentiator`, `SparseGradient` | `TaylorJet[N]`, `deriv_numeric`, sparse colouring |
| Python (SciPy) | `quad`, `quad_vec`, `dblquad`, `tplquad`, `nquad`, `fixed_quad`, `trapezoid`, `simpson`, `romb`, `cumulative_trapezoid`, `cumulative_simpson`, `qmc_quad`, `cubature`, `tanhsinh`, `nsum`, `lebedev_rule`, `newton_cotes` | `SciPyIntegrateDifferentiateParity` (Section 3) + `SeriesSum::nsum` (1.3) |
| Python (SciPy) | `solve_ivp`, `odeint`, `ode`, `solve_bvp` | N-A here: owned by [`std-advanced-math-library.md`](std-advanced-math-library.md) |
| Python (SciPy) | `differentiate.derivative / jacobian / hessian`, `misc.derivative` (removed), `numpy.gradient`, `numpy.diff` | `derivative`/`jacobian`/`hessian` (Section 3), `derivative_richardson`, `gradient_samples`, `diff_samples` |
| Python (JAX) | `grad`, `value_and_grad`, `jacfwd`, `jacrev`, `hessian`, `jvp`, `vjp`, `linearize`, `custom_jvp`, `custom_vjp`, `experimental.jet` | `RevTape::backward`, `jacobian_mode(Forward / Reverse)`, `hessian`, `jvp`, `vjp`, `linearize`, `register_custom_rule`, `taylor_coeffs` |
| Python (PyTorch) | `autograd.functional.jacobian / hessian / jvp / vjp / hvp`, `torch.autograd.grad` | `DiffEngineEx` for scalar-parameter numerical code; tensor autograd is WUBE (`$std::ml`) |
| Python (mpmath / SymPy) | `mpmath.diff`, `taylor`, `limit`, `nsum`, `nprod`, `quad`, `quadts`, `quadgl`, `richardson`, `shanks`, `levin`; `sympy.limit` (Gruntz) | `taylor_coeffs`, `limit_eval`, `nsum`/`nprod`, `quad_gk` with `TanhSinhDoubleExp` / `GaussLegendre`, Richardson/Wynn/Levin stages. Symbolic Gruntz limits: Not provided (numerical certification only, with the jet-based `0/0` resolution) |
| Rust | `num-dual` (`Dual`, `Dual2`, `Dual3`, `HyperDual`), `autodiff`, `peroxide`, `gauss-quad`, `quadrature`, `tanh-sinh` | `Dual64`, `Dual2`, `HyperDual`, `TaylorJet[N]`, `GaussLegendre`/`GK*`, `TanhSinhDoubleExp` |
| Not provided | GIL-bound `ctypes` QUADPACK callbacks; interactive `Mathematica`-style symbolic integration (Risch) | integrands are Vetra closures (no FFI trampoline); symbolic integration is outside the numerical library |

---

# 16. GAPS AND CROSS-REFERENCES

> **PENDING CONVENTION (R2-D5-02)**: `$@Hod: "vmem_tier"(...)` (seed spelling) is not defined in `conventions/`; it was removed here and the working-set tier is stated in prose/comments. A per-function tier placement decorator would be `$@vmem_tier($tier0_cache)`; until the conventions define it, tier placement is decided by the allocator at the declaration site (containers-and-constants.md Section 5, `$vmem` tier rules).

> **PENDING CONVENTION (R2-D5-03)**: `McEngineKind::MiserStratified` (GSL `MISER` recursive stratified sampling) is listed in the migration table but not added to the `McEngineKind` enum; proposed as an additive variant after the registry/enum freeze of the owner of `std-advmath`.

- Cross-links: [`std-advanced-math-library.md`](std-advanced-math-library.md) (`SolverReport`, `CancelToken`), [`std-advanced-math-library.md`](std-advanced-math-library.md) (closed-form sums, `taylor_series`, Wynn/Levin in `sequences_series`), [`std-advanced-math-library.md`](std-advanced-math-library.md) (`solve_ivp`), [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) (`Mat`, QR/SVD used by `lstsq` stencils), [`std-transforms-library.md`](std-transforms-library.md) (FFT convolution for fractional kernels and Filon weights), [`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md) (WUBE tensor autograd), [`state-machines.md`](../../conventions/state-machines.md).

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `derivative`, `gradient`, `jacobian`, `hessian` | expr, vars | expr | `DomainError` | finite differences | [grad](../../adv-math-calc/calculus/grad/derivatives.md) |
| `integrate`, `integrate_definite` | expr, var, bounds | expr + domain + C | `NonElementary`, `Diverges` | adaptive quadrature | [integral](../../adv-math-calc/calculus/integral/integrals.md) |
| `limit` | expr, point, side | value/Inf | `Undetermined` | series hand-off | [limits](../../adv-math-calc/calculus/limits/limits.md) |
| `residue`, `contour_integral` | f, pole/contour | complex | `EssentialSingularity` | numeric contour | [residues](../../adv-math-calc/calculus/residues/residues.md) |


## Additional source libraries: symbolic math (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `gmpy2` | arbitrary precision numbers | decimal and fraction modules (big integers) |

# 17. PERMUTATIONS, COMBINATIONS & PROBABILITY THEORY ($std::advmath::combinatorics_prob)

- **NOTE**: Member #7 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::combinatorics_prob` (complete **`scipy.stats`** parity) and `$std::advmath::cluster` (complete **`scipy.cluster`** `vq` & `hierarchy` parity), pairing directly with `<random>` PRNG hardware engines in [`$std::numerics`](std-numerics-library.md) and [`$std::linalg::random`](std-matrix-tensor-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: counting, density/CDF/quantile evaluation, descriptive statistics and closed-form tests are pure computation: **COMPUTE** (no `$handle`, never blocks). Long-running or data-parallel operations (`sample_mcmc_nuts`, `bootstrap`, `permutation_test`, `monte_carlo_test`, `fit` by numerical MLE, `kmeans`, `linkage`, `GaussianMixtureKernel` EM loops, `iter_*` over more than `2^20` items) have an `_async` form returning `$handle[Result[T, CombinatoricsProbError]]`; completion arrives through `$intr`/`$intr_cycle` and is cancellable through a `CancelToken`. Nothing in this document is a SYNC-GATE.

## 17.0 Sub-table of contents

18. Enumerative & Algorithmic Combinatorics (1.1 table, 1.2 exact-range limits, 1.3 checked family, 1.4 iteration & ranking)
19. Probability Calculus, Distributions & Markov Chains (2.1 axioms/information, 2.2 distributions + moment table, 2.3 conjugate updates, 2.4 Markov chains, 2A scipy.stats / scipy.cluster parity, 2B distribution catalog, 2C sampling algorithms)
20. Hamiltonian Monte Carlo, Copulas & Hypothesis Tests
21. Bayesian & MCMC Sampling Pipeline (`$stmac`)
22. Errors, Copulas, HMM, Edge Cases, Execution Classes, Tests, Benchmarks & Migration

---

# 18. ENUMERATIVE & ALGORITHMIC COMBINATORICS (`Combinatorics`)

## 18.1 Primitive table

| Combinatorial Primitive | Mathematical Definition | Capabilities & Overflow/Modulo Safety |
| :--- | :--- | :--- |
| **`factorial` / `double_factorial` / `derangements`** | $n!$, $n!!$, $!n = n!\sum_{k=0}^n \frac{(-1)^k}{k!}$ | Exact `u128` up to $34!$, log-space `lgamma(n+1)`, zero-fixed-point derangement count |
| **Permutations (`permutations_count`, `iter_permutations`)** | $P(n, k) = \frac{n!}{(n-k)!}$; Multiset $\frac{n!}{\prod k_i!}$; Circular $(n-1)!$ | Overflow-safe multiplicative product, lexicographic rank/unrank, lazy **Heap** & **Steinhaus–Johnson–Trotter** iterators |
| **Combinations (`combinations_count`, `iter_combinations`)** | $C(n, k) = \binom{n}{k}$; With-rep **Stars-and-Bars** $\binom{n+k-1}{k}$; Multinomial | Symmetry $k \leftarrow \min(k, n-k)$, exact `u128`, modular **Lucas Theorem mod prime $p$** (`comb_mod_prime`) |
| **Special Counting Numbers** | Stirling 1st $s(n,k)$ & 2nd $S(n,k)$, Bell $B_n$, Catalan $C_n = \frac{1}{n+1}\binom{2n}{n}$, Partitions $p(n)$ | Pascal triangle DP, Euler pentagonal theorem for $p(n)$, Inclusion–Exclusion & Burnside orbit counting |

```vetra
$cls: "Combinatorics" {
    $mtd: "factorial_exact"(u64 n) -> u128;
    $mtd: "double_factorial"(u64 n) -> u128;
    $mtd: "derangements"(u64 n) -> u128;
    $mtd: "falling_pochhammer"(float64 x, u32 k) -> float64;
    $mtd: "rising_pochhammer"(float64 x, u32 k) -> float64;
    $mtd: "permutations_count"(u64 n, u64 k) -> u128;
    $mtd: "multiset_permutations_count"(&$arr[u64] group_counts_ki) -> u128;
    $mtd: "circular_permutations_count"(u64 n, bool reflection_symmetric <- false) -> u128;
    $mtd: "combinations_count"(u64 n, u64 k) -> u128;
    $mtd: "combinations_with_rep_count"(u64 n, u64 k) -> u128; # Stars-and-bars C(n+k-1, k)
    $mtd: "multinomial_coeff"(&$arr[u64] ks) -> u128;
    $mtd: "comb_mod_prime"(u64 n, u64 k, u64 prime_p) -> u64; # Lucas Theorem!
    $mtd: "stirling_first"(u32 n, u32 k, bool signed_kind <- false) -> i128;
    $mtd: "stirling_second"(u32 n, u32 k) -> u128;
    $mtd: "bell_number"(u32 n) -> u128;
    $mtd: "catalan_number"(u32 n) -> u128;
    $mtd: "integer_partitions_count"(u32 n) -> u128;
    $mtd: "next_permutation"[T]($mut $arr[T] seq) -> bool;
    $mtd: "nth_permutation"[T](&$arr[T] sorted_items, u128 lex_rank) -> $arr[T];
    $mtd: "iter_permutations"[T](&$arr[T] items, u64 r) -> $iter[$arr[T]];
    $mtd: "iter_combinations"[T](&$arr[T] items, u64 r, bool with_replacement <- false) -> $iter[$arr[T]];
}
```

---

## 18.2 Exact-range limits (`u128` / `i128`) — verified table

Every counting function is exact in `u128` (`i128` for signed Stirling numbers) inside the ranges below and returns `Err(ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128)` from its `*_checked` form beyond them (the plain forms panic under `$dev` and wrap-check under `$release` like all unchecked arithmetic of the language; use `*_checked` or `lgamma`-based `log_*` forms for larger arguments). The limits are exact boundaries: the first excluded argument is the first whose value is `>= 2^128 = 3.4028e38`.

| Function | Largest exact argument | Value at the limit / first overflow |
| :--- | :-: | :--- |
| `factorial_exact(n)` | `n = 34` | `34! = 295232799039604140847618609643520000000`; `35! = 1.03e40` |
| `double_factorial(n)` | `n = 56` | `57!! = 495179769008019818390136611716089140625` is `2^128.54` |
| `derangements(n)` | `n = 34` | `!34 = n!/e` rounded, `1.086e38`; `!35 = 3.8e39` |
| `catalan_number(n)` | `n = 69` | `C_70` overflows |
| `bell_number(n)` | `n = 42` | `B_42 = 35742549198872617291353508656626642567`; `B_43` overflows |
| `integer_partitions_count(n)` | `n = 1458` | `p(1458) = 336988065393447621514574974879775699372`; `p(1459)` overflows |
| `stirling_second(n, k)` | `n = 43` for every `k` | the maximum over `k` of `S(44, k)` overflows |
| `combinations_count(n, k)` | every `k` for `n <= 131`; `C(132, 66)` is the first central binomial `>= 2^128` | beyond `n = 131` the answer depends on `k`; use `combinations_checked` |
| `permutations_count(n, k)` | `n!/(n-k)!` while the running product `< 2^128` | `P(34, 34) = 34!` |
| `multinomial_coeff(ks)` | while `(sum ks)! / prod ks_i!` fits | computed as a product of binomials `C(k_1+...+k_j, k_j)` so intermediates never exceed the result |
| `stirling_first(n, k, signed)` | `|s(n, k)|` fits `i128` | `|s(n,k)| <= n!`, hence always for `n <= 34`; larger `n` depends on `k` |

Reference values used by the tests of 5.2: `factorial_exact(20) = 2432902008176640000`, `double_factorial(7) = 105`, `derangements(5) = 44`, `combinations_count(52, 5) = 2598960`, `combinations_with_rep_count(5, 3) = 35` (`= C(7, 3)`), `multinomial_coeff([3, 2, 1]) = 60`, `catalan_number(10) = 16796`, `bell_number(5) = 52`, `stirling_second(5, 3) = 25`, `stirling_first(5, 2, false) = 50`, `integer_partitions_count(10) = 42`, `circular_permutations_count(5, false) = 24`, `circular_permutations_count(5, true) = 12` (reflection halves it for `n >= 3`), `comb_mod_prime(1000, 500, 13)` by Lucas (digits `1000 = 5*169 + 11*13 + 12` base 13 is `(5, 11, 12)`, `500 = 2*169 + 12*13 + 6` is `(2, 12, 6)`; since the middle digit `k_1 = 12 > n_1 = 11` one factor `C(11, 12) = 0`, so the result is `0`).

## 18.3 Checked and logarithmic families

```vetra
$cls: "CombinatoricsChecked" {
    $mtd: "factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "double_factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "derangements_checked"(u64 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "permutations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];          # k > n -> Ok(0)
    $mtd: "combinations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];          # k > n -> Ok(0)
    $mtd: "multinomial_checked"(&$arr[u64] ks) -> Result[u128, CombinatoricsProbError];
    $mtd: "catalan_checked"(u32 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "bell_checked"(u32 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "partitions_checked"(u32 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "log_factorial"(u64 n) -> float64;                   # lgamma(n+1); exact table for n <= 170, Stirling series with Bernoulli corrections above (<= 1 ulp)
    $mtd: "log_combinations"(u64 n, u64 k) -> float64;         # lgamma(n+1) - lgamma(k+1) - lgamma(n-k+1) without cancellation (uses log1p for k << n)
    $mtd: "nth_combination"(u64 n, u64 k, u128 lex_rank) -> Result[$arr[u64], CombinatoricsProbError];   # lexicographic unranking via the combinatorial number system
    $mtd: "rank_combination"(u64 n, &$arr[u64] sorted_subset) -> Result[u128, CombinatoricsProbError];
    $mtd: "rank_permutation"[T](&$arr[T] sorted_items, &$arr[T] perm) -> Result[u128, CombinatoricsProbError];   # Lehmer code, O(n log n) with a Fenwick tree
    $mtd: "integer_partitions_iter"(u32 n) -> $iter[$arr[u32]];                 # lexicographically decreasing, Kelleher-Cordova ascending-composition algorithm, O(1) amortised per partition
    $mtd: "set_partitions_iter"(u32 n) -> $iter[$arr[u32]];                      # restricted-growth strings, Bell(n) items
    $mtd: "gray_code"(u64 i) -> u64;                                             # i ^ (i >> 1)
    $mtd: "burnside_orbit_count"(&$arr[u128] fixed_point_counts, u128 group_order) -> Result[u128, CombinatoricsProbError];   # (1/|G|) sum fix(g), exact division check
    $mtd: "inclusion_exclusion"(u32 n_sets, Fn[i128(u64)] intersection_size) -> i128;     # over all non-empty subset masks, n_sets <= 40
}
```

## 18.4 Iteration, ranking and execution class

`next_permutation` is Narayana's algorithm (the C++ `std::next_permutation` contract: rearranges to the lexicographically next permutation and returns `false`, leaving the sequence sorted ascending, when none exists). `iter_permutations(items, r)` yields `r`-permutations in lexicographic index order (`itertools.permutations` order); `iter_combinations` yields `itertools.combinations` / `combinations_with_replacement` order. The Heap and Steinhaus–Johnson–Trotter generators yield adjacent-transposition order and are selected by `PermutationOrder::{Lexicographic, Heap, SteinhausJohnsonTrotter, MinimalChange}` through `iter_permutations_ordered`. All generators are lazy `$iter[...]` (generators use `$yld`), allocate `O(r)` scratch, and are COMPUTE; to feed a `$worker_pool`, split the lexicographic rank space `[0, n!)` into chunks with `nth_permutation(rank)`.

# 19. PROBABILITY CALCULUS, BAYESIAN INFERENCE, DISTRIBUTIONS & MARKOV CHAINS (`ProbabilitySuite`)

## 19.1 Probability Axioms, Information Theory & Concentration Bounds
- **Bayes & Conditional Probability**: Exact Bayes' rule $P(A|B) = \frac{P(B|A)P(A)}{\sum_i P(B|A_i)P(A_i)}$, Conjugate Bayesian updaters (`Beta–Binomial`, `Gamma–Poisson`, `Dirichlet–Multinomial`, `Normal–Normal`), Conditional Independence checkers, Law of Total Probability.
- **Information & Distance Metrics**: Shannon Entropy $H(X)$, Joint/Conditional Entropy, Mutual Information $I(X;Y)$, **Kullback–Leibler Divergence** $D_{\text{KL}}(P \| Q)$, **Jensen–Shannon Distance**, and Bhattacharyya / Total Variation distance.
- **Probability Concentration Inequalities**: Exact analytical tail bounds via **Markov**, **Chebyshev**, **Chernoff**, and **Hoeffding** inequalities, plus Law of Large Numbers (LLN) & Berry–Esseen Central Limit Theorem (CLT) error bounds!

Exact formulas used by `ProbabilitySuite` (all COMPUTE, `float64`):

| Method | Definition | Edge behaviour |
| :--- | :--- | :--- |
| `conditional_prob(p_ab, p_b)` | `P(A given B) = P(A and B) / P(B)` | `p_b == 0` -> `NaN`; `p_ab > p_b` or any argument outside `[0,1]` -> `ERR_COMBINATORICS_PROB_NEGATIVE_PROBABILITY_OR_UNNORMALIZED` (checked form `conditional_prob_checked`) |
| `shannon_entropy(probs, base)` | `-sum p_i log_base p_i`, terms with `p_i == 0` contribute `0` | probs must sum to `1 +- 1e-9`; `H([0.5, 0.25, 0.25]) = 1.5` bits |
| `kl_divergence(P, Q)` | `sum P_i log(P_i / Q_i)` in nats | `P_i > 0, Q_i == 0` -> `+Inf`; asymmetric; `>= 0` (Gibbs); computed as `sum P_i (log P_i - log Q_i)` with `xlogy` to avoid `0 * -Inf` |
| `jensen_shannon_distance(P, Q, base)` | `sqrt(( KL(P, M) + KL(Q, M) ) / 2)`, `M = (P + Q) / 2` | symmetric, finite for disjoint supports, `<= sqrt(log 2)` nats (`<= 1` in base 2); it is a metric |
| `chebyshev_tail_bound(k)` | `P(abs(X - mu) >= k sigma) <= 1 / k^2` | returns `1.0` for `k <= 1` (vacuous), `0.25` at `k = 2` |
| `hoeffding_bound(n, eps, range)` | two-sided `P(abs(mean - E mean) >= eps) <= 2 exp(-2 n eps^2 / range^2)`, clipped to `<= 1` | `n = 0` -> `1.0`; `eps <= 0` -> `ERR_COMBINATORICS_PROB_INVALID_PARAMETER` in the checked form; `hoeffding_bound(100, 0.1, 1.0) = 0.2707` |
| `markov_bound(mean, a)` | `P(X >= a) <= mean / a` for `X >= 0` | `a <= 0` -> `ERR_COMBINATORICS_PROB_INVALID_PARAMETER` |
| `chernoff_bound_binomial(n, p, delta)` | upper tail `P(X >= (1+delta) n p) <= exp(-delta^2 n p / (2 + delta))`; lower tail `P(X <= (1-delta) n p) <= exp(-delta^2 n p / 2)` | `delta` in `(0, 1]` for the lower tail |
| `mutual_information(joint)` | `sum_{x,y} p(x,y) log( p(x,y) / (p(x) p(y)) )` | `>= 0`, `= 0` iff independent |
| `berry_esseen_bound(rho3, sigma, n)` | `sup_x abs(F_n(x) - Phi(x)) <= C rho3 / (sigma^3 sqrt(n))` with `C = 0.4748` (Shevtsova 2011) | `rho3 = E abs(X - mu)^3` |


## 19.2 Analytical Discrete & Continuous Distributions (`Distribution`)
Every distribution implements a uniform interface exposing exact analytical `pmf`/`pdf`, `log_pmf`/`log_pdf`, cumulative `cdf`, survival `sf` ($1 - F(x)$ without cancellation), inverse quantile `ppf`, moment-generating `mgf`, characteristic `cf`, analytical `mean`/`variance`/`skewness`/`kurtosis`/`entropy`, MLE fitting (`fit_mle`), and PRNG sampling bound to `$std::numerics::random`:
- **Discrete**: `BernoulliDist(p)`, `BinomialDist(n, p)`, `MultinomialDist(n, probs)`, `PoissonDist(lambda)`, `GeometricDist(p)`, `NegativeBinomialDist(r, p)`, `HypergeometricDist(N, K, n)`, `DiscreteUniformDist(a, b)`, `ZipfDist(s)`, `CategoricalDist(probs)`.
- **Continuous**: `UniformDist(a, b)`, `NormalDist(mu, sigma)`, `MultivariateNormalDist(mu_vec, cov_mat)`, `LogNormalDist(mu, sigma)`, `ExponentialDist(rate)`, `GammaDist(alpha, beta)`, `BetaDist(alpha, beta)`, `ChiSquaredDist(df)`, `StudentTDist(df)`, `SnedecorFDist(d1, d2)`, `WeibullDist(k, scale)`, `CauchyDist(x0, gamma)`, `LaplaceDist(mu, b)`, `ParetoDist(xm, alpha)`, `RayleighDist(sigma)`, `DirichletDist(alphas)`, `VonMisesDist(mu, kappa)`.

Parameter domains and closed-form moments (the contract every `Distribution` implementation must satisfy; undefined moments return `NaN`, never an error; invalid parameters are rejected by the constructor with `ERR_COMBINATORICS_PROB_INVALID_PARAMETER`):

| Distribution (parameters) | Support | Mean | Variance | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `BernoulliDist(p)`, `p` in `[0,1]` | `{0,1}` | `p` | `p(1-p)` | `entropy = -p log p - (1-p) log(1-p)` |
| `BinomialDist(n, p)` | `0..n` | `n p` | `n p (1-p)` | `pmf` via saddle-point (Loader) for `n > 1000`, no overflow |
| `PoissonDist(lambda)`, `lambda >= 0` | `0..inf` | `lambda` | `lambda` | `pmf(k) = exp(k ln lambda - lambda - lgamma(k+1))` |
| `GeometricDist(p)`, `p` in `(0,1]` | `1,2,...` (trials to first success) | `1/p` | `(1-p)/p^2` | `scipy.stats.geom` convention |
| `NegativeBinomialDist(r, p)`, `r > 0` | `0..inf` (failures before `r`-th success) | `r(1-p)/p` | `r(1-p)/p^2` | real-valued `r` allowed |
| `HypergeometricDist(N, K, n)` | `max(0, n+K-N)..min(n, K)` | `n K / N` | `n (K/N)(1-K/N)(N-n)/(N-1)` | `N, K, n` integers, `K, n <= N` |
| `DiscreteUniformDist(a, b)` | `a..b` | `(a+b)/2` | `((b-a+1)^2 - 1)/12` | |
| `ZipfDist(s)`, `s > 1` | `1,2,...` | `zeta(s-1)/zeta(s)` for `s > 2` else `NaN` | `zeta(s-2)/zeta(s) - mean^2` for `s > 3` else `NaN` | `scipy.stats.zipf` |
| `UniformDist(a, b)` | `[a, b]` | `(a+b)/2` | `(b-a)^2 / 12` | |
| `NormalDist(mu, sigma)`, `sigma > 0` | `R` | `mu` | `sigma^2` | `entropy = 0.5 ln(2 pi e sigma^2)`; `ppf` by Wichura AS241 (relative error `< 1e-16`) |
| `LogNormalDist(mu, sigma)` | `(0, inf)` | `exp(mu + sigma^2/2)` | `(exp(sigma^2) - 1) exp(2 mu + sigma^2)` | |
| `ExponentialDist(rate)` | `[0, inf)` | `1/rate` | `1/rate^2` | memoryless; `sf = exp(-rate x)` |
| `GammaDist(alpha, beta)` (shape, **rate**) | `(0, inf)` | `alpha/beta` | `alpha/beta^2` | `cdf` = regularised lower incomplete gamma `P(alpha, beta x)` |
| `BetaDist(alpha, beta)` | `[0, 1]` | `alpha/(alpha+beta)` | `alpha beta / ((alpha+beta)^2 (alpha+beta+1))` | `cdf` = regularised incomplete beta `I_x(alpha, beta)` |
| `ChiSquaredDist(df)` | `[0, inf)` | `df` | `2 df` | `= GammaDist(df/2, 1/2)` |
| `StudentTDist(df)` | `R` | `0` for `df > 1` else `NaN` | `df/(df-2)` for `df > 2`, `+Inf` for `1 < df <= 2`, else `NaN` | heavy tails; `cdf` via `I_x(df/2, 1/2)` |
| `SnedecorFDist(d1, d2)` | `[0, inf)` | `d2/(d2-2)` for `d2 > 2` | `2 d2^2 (d1+d2-2) / (d1 (d2-2)^2 (d2-4))` for `d2 > 4` | |
| `WeibullDist(k, scale)` | `[0, inf)` | `scale Gamma(1+1/k)` | `scale^2 (Gamma(1+2/k) - Gamma(1+1/k)^2)` | |
| `CauchyDist(x0, gamma)` | `R` | undefined (`NaN`) | undefined (`NaN`) | `median = x0`; moments and `mgf` do not exist, `cf = exp(i x0 t - gamma abs(t))` |
| `LaplaceDist(mu, b)` | `R` | `mu` | `2 b^2` | |
| `ParetoDist(xm, alpha)` | `[xm, inf)` | `alpha xm/(alpha-1)` for `alpha > 1` | `xm^2 alpha / ((alpha-1)^2 (alpha-2))` for `alpha > 2` | |
| `RayleighDist(sigma)` | `[0, inf)` | `sigma sqrt(pi/2)` | `(4 - pi) sigma^2 / 2` | |
| `VonMisesDist(mu, kappa)` | circle `[-pi, pi)` | circular mean `mu` | circular variance `1 - I1(kappa)/I0(kappa)` | |
| `DirichletDist(alphas)` | simplex | `alpha_i / alpha_0` | `alpha_i (alpha_0 - alpha_i) / (alpha_0^2 (alpha_0 + 1))` | |

`pdf`/`pmf` are evaluated in log space (`log_pdf`, `log_pmf`) and exponentiated last, so no intermediate overflows; `sf(x)` is computed directly (e.g. `0.5 * erfc(x / sqrt(2))` for the normal), never as `1 - cdf(x)`; `ppf(q)` for `q` outside `[0,1]` returns `NaN`, `ppf(0)`/`ppf(1)` return the support endpoints; `cdf` at a point outside the support is `0` or `1`; `log_pdf` outside the support is `-Inf`. `fit_mle` uses the closed form when one exists (normal: sample mean and `1/n` variance; exponential: `1/mean`; Poisson: mean; Bernoulli/binomial: proportion; uniform: min/max; Laplace: median and mean absolute deviation) and otherwise Newton–Raphson on the score with the method-of-moments start, returning `ERR_COMBINATORICS_PROB_NO_CONVERGENCE` after `max_iter = 100`. The returned `$arr[float64]` is in the constructor-argument order.

```vetra
$trait: Distribution {
    $fn:"mean"() -> float64;
    $fn:"variance"() -> float64;
    $fn:"entropy"() -> float64;
    $fn:"cdf"(float64 x) -> float64;
    $fn:"sf"(float64 x) -> float64;
    $fn:"ppf"(float64 q) -> float64;
    $fn:"mgf"(float64 t) -> float64;
}

$struct: BetaDist     { float64 alpha; float64 beta; } # Implements Distribution + pdf(x)
$struct: NormalDist   { float64 mu; float64 sigma; }   # Implements Distribution + pdf(x), z_score(x)
$struct: BinomialDist { u64 n; float64 p; }            # Implements Distribution + pmf(k)
$struct: PoissonDist  { float64 lambda; }              # Implements Distribution + pmf(k)

$cls: "BayesUpdater" {
    $mtd: "discrete_posterior"(&$arr[float64] prior_probs, &$arr[float64] likelihoods) -> ($arr[float64] posterior, float64 marginal_evidence);
    $mtd: "beta_binomial"(BetaDist prior, u64 successes, u64 trials) -> BetaDist;
    $mtd: "gamma_poisson"(float64 alpha0, float64 beta0, &$arr[u64] counts) -> (float64 alpha_post, float64 beta_post);
    $mtd: "dirichlet_multinomial"(&$arr[float64] alphas0, &$arr[u64] obs_counts) -> $arr[float64];
}

$cls: "MarkovChain" {
    $field: Mat[float64] transition_P;      # Row-stochastic transition matrix P[i, j]
    $mtd: "n_step_transition"(u64 steps_n) -> Mat[float64];   # P^n by repeated squaring, O(d^3 log n)
    $mtd: "stationary_distribution"() -> Result[$arr[float64], CombinatoricsProbError]; # solves pi P = pi, sum pi = 1 by the GTH (Grassmann-Taksar-Heyman) elimination: no subtractions, backward stable; non-unique (reducible) chains return ERR_COMBINATORICS_PROB_NO_CONVERGENCE
    $mtd: "absorbing_fundamental_matrix"() -> (Mat[float64] N_fundamental, $arr[float64] expected_steps_to_absorb);  # N = (I - Q)^-1 over the transient block Q; expected steps t = N * 1; absorption probabilities B = N * R
}

$cls: "ProbabilitySuite" {
    $mtd: "conditional_prob"(float64 p_a_and_b, float64 p_b) -> float64;
    $mtd: "shannon_entropy"(&$arr[float64] probs, float64 log_base <- 2.0) -> float64;
    $mtd: "kl_divergence"(&$arr[float64] P, &$arr[float64] Q) -> float64;
    $mtd: "jensen_shannon_distance"(&$arr[float64] P, &$arr[float64] Q) -> float64;
    $mtd: "chebyshev_tail_bound"(float64 k_stddevs) -> float64;
    $mtd: "hoeffding_bound"(u64 n_samples, float64 eps, float64 range_b_minus_a <- 1.0) -> float64;
    $mtd: "clt_normal_approx"(float64 sample_mean_target, float64 pop_mu, float64 pop_sigma, u64 n) -> NormalDist;
}

$export: {
    Combinatorics, Distribution, BetaDist, NormalDist,
    BinomialDist, PoissonDist, BayesUpdater, MarkovChain,
    RvContinuous, RvDiscrete, RvHistogram, CensoredData, QmcEngine, Sobol, Halton, LatinHypercube, PoissonDisk,
    GaussianKDE, SciPyStatsSuite, ClusterVQ, ClusterHierarchy, ClusterNode, DisjointSet,
    GaussianMixtureKernel, ClusteringEvalMetrics, FeatureStatScorer, KernelDensityKernel,
    TorchDistributionEngine, BijectorTransform, KlRegistry,
    ProbabilitySuite, CopulaModel, McmcSamplerMethod, HypothesisTestReport,
    HiddenMarkovModel, CombinatoricsProbError, CombinatoricsChecked, NutsConfig, ConvergenceDiagnostics, McmcChainSummary, StatisticalInferenceEngine, CopulaFamily, $state_prob_model_uninitialized, $state_prob_combinatorial_enumerating,
    $state_prob_bayesian_conjugate_updating, $state_prob_mcmc_hmc_leapfrog, $state_prob_markov_ergodic_power, $state_prob_posterior_converged,
    $state_prob_improper_distribution_fault, ProbabilityAndMcmcStateMachine, execute_nuts_hmc_posterior_pipeline
};
```

## 19A. Complete `scipy.stats` (`$std::advmath::combinatorics_prob`) & `scipy.cluster` (`$std::advmath::cluster`) Parity


```vetra
$trait: RvContinuous { $fn:"pdf"(float64 x) -> float64; $fn:"logpdf"(float64 x) -> float64; $fn:"cdf"(float64 x) -> float64; $fn:"sf"(float64 x) -> float64; $fn:"ppf"(float64 q) -> float64; $fn:"isf"(float64 q) -> float64; $fn:"moment"(u32 n) -> float64; $fn:"stats"(str moments <- "mv") -> $arr[float64]; $fn:"fit"(&$arr[float64] data) -> $arr[float64]; }
$trait: RvDiscrete   { $fn:"pmf"(i64 k) -> float64; $fn:"logpmf"(i64 k) -> float64; $fn:"cdf"(i64 k) -> float64; $fn:"ppf"(float64 q) -> i64; $fn:"expect"() -> float64; }
$struct: RvHistogram { $arr[float64] hist; $arr[float64] bin_edges; } # Empirical distribution over binned histogram
$struct: CensoredData { $arr[float64] uncensored; $arr[float64] left; $arr[float64] right; $arr[(float64, float64)] interval; }

# Full scipy.stats Distribution Families:
# - Continuous (100+): norm, t, chi2, f, gamma, beta, expon, lognorm, weibull_min/max, pareto, cauchy, laplace, logistic,
#   gumbel_l/r, genextreme, skewnorm, studentized_range, dirichlet, wishart, invwishart, multivariate_normal, multivariate_t, matrix_normal
# - Discrete (20+): binom, poisson, geom, nbinom, hypergeom, randint, bernoulli, boltzmann, planck, skellam, zipf, multinomial

$trait: QmcEngine { $fn:"random"(usize n <- 1u) -> Mat[float64]; $fn:"fast_forward"(usize n) -> &$cslf; $fn:"reset"() -> &$cslf; }
$cls: ($name <- "Sobol"; $impl <- "QmcEngine") { $mtd: "random_base2"(u32 m) -> Mat[float64]; }
$cls: ($name <- "Halton"; $impl <- "QmcEngine") {}
$cls: ($name <- "LatinHypercube"; $impl <- "QmcEngine") {}
$cls: ($name <- "PoissonDisk"; $impl <- "QmcEngine") { $mtd: "fill_space"() -> Mat[float64]; }

$cls: ($name <- "GaussianKDE") {
    $static $method: "new"(&Mat[float64] dataset, Option[float64] bw_method <- None) -> GaussianKDE;
    $mtd: "evaluate"(&Mat[float64] points) -> $arr[float64];
    $mtd: "resample"(usize size) -> Mat[float64];
}

$cls: "SciPyStatsSuite" {
    # Summary & Distances: describe, gmean, hmean, pmean, tmean, tvar, tstd, tsem, trimboth, trim1, mode, moment,
    # skew, kurtosis, kstat, zscore, gzscore, iqr, sem, median_abs_deviation, variation, entropy, differential_entropy,
    # wasserstein_distance, wasserstein_distance_nd, energy_distance, rankdata, binned_statistic, binned_statistic_2d, binned_statistic_dd
    $mtd: "describe"(&$arr[float64] a) -> (usize nobs, (float64 min, float64 max), float64 mean, float64 variance, float64 skewness, float64 kurtosis);
    $mtd: "wasserstein_distance"(&$arr[float64] u_values, &$arr[float64] v_values) -> float64;
    $mtd: "energy_distance"(&$arr[float64] u_values, &$arr[float64] v_values) -> float64;
    # Correlation & Hypothesis Tests: pearsonr, spearmanr, kendalltau, pointbiserialr, somersd, linregress, theilslopes, siegelslopes,
    # ttest_1samp, ttest_ind, ttest_ind_from_stats, ttest_rel, chisquare, power_divergence, mannwhitneyu, wilcoxon, kruskal, friedmanchisquare,
    # f_oneway, alexandergovern, tukey_hsd, dunnett, ks_1samp, ks_2samp, anderson, anderson_ksamp, cramervonmises, epps_singleton_2samp,
    # shapiro, normaltest, jarque_bera, levene, bartlett, fligner, ansari, mood, brunnermunzel, fisher_exact, barnard_exact, boschloo_exact, chi2_contingency
    $mtd: "pearsonr"(&$arr[float64] x, &$arr[float64] y, str alternative <- "two-sided") -> (float64 statistic, float64 pvalue);
    $mtd: "spearmanr"(&$arr[float64] a, &$arr[float64] b) -> (float64 statistic, float64 pvalue);
    $mtd: "ttest_ind"(&$arr[float64] a, &$arr[float64] b, bool equal_var <- true) -> HypothesisTestReport;
    $mtd: "ks_2samp"(&$arr[float64] data1, &$arr[float64] data2, str alternative <- "two-sided") -> HypothesisTestReport;
    $mtd: "mannwhitneyu"(&$arr[float64] x, &$arr[float64] y) -> HypothesisTestReport;
    $mtd: "chi2_contingency"(&Mat[float64] observed, bool correction <- true) -> (float64 chi2, float64 p, u64 dof, Mat[float64] expected_freq);
    # Resampling & Goodness-of-Fit: ecdf, bootstrap, permutation_test, monte_carlo_test, fit, goodness_of_fit, qmc.discrepancy
    $mtd: "bootstrap"(&$arr[float64] data, Fn[float64(&$arr[float64])] statistic, u32 n_resamples <- 9999u, float64 confidence_level <- 0.95) -> (float64 low, float64 high, float64 standard_error);
    $mtd: "permutation_test"(&$arr[float64] x, &$arr[float64] y, Fn[float64(&$arr[float64], &$arr[float64])] statistic, u32 n_resamples <- 9999u) -> HypothesisTestReport;
}

# $std::advmath::cluster — Complete scipy.cluster.vq & scipy.cluster.hierarchy Parity
$cls: "ClusterVQ" {
    $mtd: "whiten"(&Mat[float64] obs, bool check_finite <- true) -> Mat[float64];
    $mtd: "vq"(&Mat[float64] obs, &Mat[float64] code_book) -> ($arr[usize] code, $arr[float64] dist);
    $mtd: "kmeans"(&Mat[float64] obs, usize k_or_guess, u32 iter <- 20u, float64 thresh <- 1e-5) -> (Mat[float64] codebook, float64 distortion);
    $mtd: "kmeans2"(&Mat[float64] data, usize k, u32 iter <- 10u, str minit <- "random") -> (Mat[float64] centroid, $arr[usize] label);
}

$cls: ($name <- "ClusterNode") {
    $attr: id: usize; $attr: left: Option[Box[ClusterNode]]; $attr: right: Option[Box[ClusterNode]]; $attr: dist: float64; $attr: count: usize;
    $mtd: "is_leaf"() -> bool;
    $mtd: "pre_order"() -> $arr[usize];
}

$cls: ($name <- "DisjointSet") {
    $mtd: "add"(usize x) -> void;
    $mtd: "merge"(usize x, usize y) -> bool;
    $mtd: "connected"(usize x, usize y) -> bool;
    $mtd: "subsets"() -> $arr[$arr[usize]];
}

$cls: "ClusterHierarchy" {
    $mtd: "linkage"(&Mat[float64] y, str method <- "single", str metric <- "euclidean") -> Mat[float64];
    # Specialized shortcuts: single, complete, average, weighted, centroid, median, ward
    $mtd: "fcluster"(&Mat[float64] Z, float64 t, str criterion <- "inconsistent") -> $arr[i32];
    $mtd: "fclusterdata"(&Mat[float64] X, float64 t, str criterion <- "inconsistent", str metric <- "euclidean", str method <- "single") -> $arr[i32];
    $mtd: "leaders"(&Mat[float64] Z, &$arr[i32] T) -> ($arr[usize] L, $arr[i32] M);
    $mtd: "dendrogram"(&Mat[float64] Z, u32 p <- 30u, Option[str] truncate_mode <- None, bool no_plot <- true) -> $dict;
    $mtd: "to_tree"(&Mat[float64] Z) -> ClusterNode;
    $mtd: "leaves_list"(&Mat[float64] Z) -> $arr[usize];
    $mtd: "cut_tree"(&Mat[float64] Z, Option[&$arr[usize]] n_clusters <- None, Option[&$arr[float64]] height <- None) -> Mat[i32];
    $mtd: "optimal_leaf_ordering"(&Mat[float64] Z, &$arr[float64] y) -> Mat[float64];
    $mtd: "cophenet"(&Mat[float64] Z, &$arr[float64] Y) -> (float64 c, $arr[float64] coph_dists);
    $mtd: "inconsistent"(&Mat[float64] Z, u32 d <- 2u) -> Mat[float64];
    $mtd: "is_valid_linkage"(&Mat[float64] Z) -> bool;
    $mtd: "is_monotonic"(&Mat[float64] Z) -> bool;
    $mtd: "correspond"(&Mat[float64] Z, &$arr[float64] Y) -> bool;
}

# Machine Learning Probabilistic, Feature Scoring & Cluster Validity Extensions (backing $std::ml)
$cls: "GaussianMixtureKernel" {
    $mtd: "em_step"(&Mat[float64] X, &$arr[float64] weights, &Mat[float64] means, &$arr[Mat[float64]] covs, str cov_type <- "full", float64 reg_covar <- 1e-6) -> (Mat[float64] log_resp, float64 lower_bound);
    $mtd: "variational_dirichlet_process_step"(&Mat[float64] X, float64 weight_concentration_prior, str prior_type <- "dirichlet_process") -> ($arr[float64] weights, Mat[float64] means, float64 lower_bound);
}

$cls: "KernelDensityKernel" {
    $mtd: "evaluate_log_density"(&Mat[float64] train_X, &Mat[float64] eval_X, float64 bandwidth, str kernel <- "gaussian") -> $arr[float64];
}

$cls: "FeatureStatScorer" {
    $mtd: "f_classif"(&Mat[float64] X, &$arr[i64] y) -> ($arr[float64] f_stat, $arr[float64] pvalues);
    $mtd: "f_regression"(&Mat[float64] X, &$arr[float64] y, bool center <- true) -> ($arr[float64] f_stat, $arr[float64] pvalues);
    $mtd: "r_regression"(&Mat[float64] X, &$arr[float64] y, bool center <- true) -> $arr[float64];
    $mtd: "mutual_info_classif"(&Mat[float64] X, &$arr[i64] y, u32 n_neighbors <- 3u) -> $arr[float64];
    $mtd: "mutual_info_regression"(&Mat[float64] X, &$arr[float64] y, u32 n_neighbors <- 3u) -> $arr[float64];
}

$cls: "ClusteringEvalMetrics" {
    $mtd: "silhouette_samples"(&Mat[float64] X, &$arr[i64] labels, str metric <- "euclidean") -> $arr[float64];
    $mtd: "silhouette_score"(&Mat[float64] X, &$arr[i64] labels, str metric <- "euclidean") -> float64;
    $mtd: "calinski_harabasz_score"(&Mat[float64] X, &$arr[i64] labels) -> float64;
    $mtd: "davies_bouldin_score"(&Mat[float64] X, &$arr[i64] labels) -> float64;
    $mtd: "adjusted_rand_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred) -> float64;
    $mtd: "adjusted_mutual_info_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred, str average_method <- "arithmetic") -> float64;
    $mtd: "normalized_mutual_info_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred, str average_method <- "arithmetic") -> float64;
    $mtd: "homogeneity_completeness_v_measure"(&$arr[i64] labels_true, &$arr[i64] labels_pred, float64 beta <- 1.0) -> (float64 homogeneity, float64 completeness, float64 v_measure);
    $mtd: "fowlkes_mallows_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred) -> float64;
    $mtd: "contingency_matrix"(&$arr[i64] labels_true, &$arr[i64] labels_pred) -> Mat[usize];
}

# Reparameterized Deep Learning Distribution & Bijector Kernels ($std::advmath::dl_distributions — torch.distributions & TFP parity)
$trait: BijectorTransform {
    $fn:"forward"(&Mat[float64] x) -> Mat[float64];
    $fn:"inverse"(&Mat[float64] y) -> Mat[float64];
    $fn:"log_abs_det_jacobian"(&Mat[float64] x, &Mat[float64] y) -> $arr[float64]; # Exp, Sigmoid, Affine, StickBreaking, Tanh, Softplus, LowerCholesky, ComposeTransform
}

$cls: "TorchDistributionEngine" {
    # Supports: Bernoulli, Categorical, OneHotCategorical, Multinomial, Dirichlet, Beta, Gamma, Normal, MultivariateNormal,
    # LowRankMultivariateNormal, StudentT, Laplace, Cauchy, Exponential, Poisson, RelaxedBernoulli/GumbelSoftmax, ContinuousBernoulli,
    # VonMises, Wishart, LKJCholesky, HalfNormal, HalfCauchy, LogNormal, Uniform, Gumbel, Independent, MixtureSameFamily, TransformedDistribution
    $mtd: "rsample_reparameterized"(str family, &$preg[float64] params, &$arr[usize] sample_shape) -> $preg[float64];
    $mtd: "log_prob"(str family, &$arr[float64] params, &Mat[float64] value) -> $arr[float64];
    $mtd: "entropy"(str family, &$arr[float64] params) -> $arr[float64];
    $mtd: "gumbel_softmax_sample"(&$preg[float64] logits, float64 tau <- 1.0, bool hard <- false) -> $preg[float64];
}

$cls: "KlRegistry" {
    $mtd: "kl_divergence"(str family_p, &$arr[float64] params_p, str family_q, &$arr[float64] params_q) -> $arr[float64];
    $mtd: "register_kl"(str family_p, str family_q, Fn[$arr[float64](&$arr[float64], &$arr[float64])] formula) -> void;
}
```

## 19B. Distribution catalog (`scipy.stats` families provided by `RvContinuous` / `RvDiscrete`)

Every name below is a `$struct` implementing the matching trait (`pdf/logpdf/cdf/sf/ppf/isf/moment/stats/fit` or `pmf/logpmf/cdf/ppf/expect`) with the parameter names of `scipy.stats` (`loc`, `scale`, shape parameters); parameter domains follow the table of 2.2 and the SciPy documentation. The generic fallback for a family without a closed-form `ppf` is bracketed Brent root-finding on `cdf` (`ERR_COMBINATORICS_PROB_NO_CONVERGENCE` if `max_iter = 200` is exhausted).

| Group | Families |
| :--- | :--- |
| Continuous, location-scale core | `norm`, `lognorm`, `t`, `chi`, `chi2`, `f`, `gamma`, `erlang`, `invgamma`, `beta`, `betaprime`, `expon`, `weibull_min`, `weibull_max`, `invweibull`, `pareto`, `lomax`, `genpareto`, `cauchy`, `halfcauchy`, `laplace`, `logistic`, `gumbel_r`, `gumbel_l`, `genextreme`, `rayleigh`, `maxwell`, `rice`, `nakagami`, `uniform`, `triang`, `trapezoid`, `loguniform` |
| Continuous, skew / heavy tail / generalised | `skewnorm`, `skewcauchy`, `exponnorm`, `norminvgauss`, `genhyperbolic`, `geninvgauss`, `invgauss`, `wald`, `recipinvgauss`, `johnsonsu`, `johnsonsb`, `levy`, `levy_l`, `levy_stable`, `pearson3`, `gennorm`, `genlogistic`, `genexpon`, `gengamma`, `exponweib`, `exponpow`, `burr`, `burr12`, `fisk`, `kappa3`, `kappa4`, `tukeylambda`, `crystalball`, `argus`, `moyal`, `landau`, `rel_breitwigner`, `jf_skew_t` |
| Continuous, bounded / folded / truncated / circular | `arcsine`, `anglit`, `cosine`, `semicircular`, `bradford`, `powerlaw`, `powerlognorm`, `powernorm`, `rdist`, `foldnorm`, `foldcauchy`, `halfnorm`, `halflogistic`, `halfgennorm`, `hypsecant`, `truncnorm`, `truncexpon`, `truncpareto`, `truncweibull_min`, `vonmises`, `vonmises_line`, `wrapcauchy`, `dgamma`, `dweibull`, `loggamma`, `loglaplace`, `laplace_asymmetric`, `gompertz`, `gibrat`, `mielke`, `fatiguelife`, `irwinhall`, `gausshyper` |
| Continuous, test-statistic distributions | `ksone`, `kstwo`, `kstwobign`, `studentized_range`, `nct`, `ncx2`, `ncf` |
| Multivariate | `multivariate_normal`, `multivariate_t`, `matrix_normal`, `dirichlet`, `dirichlet_multinomial`, `wishart`, `invwishart`, `multinomial`, `multivariate_hypergeometric`, `normal_inverse_gamma`, `random_correlation`, `special_ortho_group`, `ortho_group`, `unitary_group`, `random_table`, `vonmises_fisher` |
| Discrete | `bernoulli`, `binom`, `betabinom`, `betanbinom`, `boltzmann`, `dlaplace`, `geom`, `hypergeom`, `logser`, `nbinom`, `nchypergeom_fisher`, `nchypergeom_wallenius`, `nhypergeom`, `planck`, `poisson`, `poisson_binom`, `randint`, `skellam`, `yulesimon`, `zipf`, `zipfian` |

Bridge (`RvHistogram`, `rv_histogram`) and user-defined families (`rv_continuous` / `rv_discrete` subclassing) are `RvHistogram` and a user type implementing `RvContinuous`/`RvDiscrete` (only `pdf` or `cdf` is mandatory; the trait provides defaults for the rest, as SciPy's `_pdf`/`_cdf` fallbacks). `rv.freeze(...)` is the constructor of the corresponding `$struct`.

## 19C. Sampling algorithms and RNG binding

Sampling binds to a `$std::numerics::random` engine passed explicitly (`&mut Rng`), never to a hidden global; the same engine state and the same method give the same stream on every ISA (fixed algorithm, fixed draw order). Algorithms: normal — ziggurat (Marsaglia–Tsang, 256 strips, tail by Marsaglia's method); exponential — ziggurat; gamma — Marsaglia–Tsang squeeze for `alpha >= 1`, boost `alpha < 1` by `U^(1/alpha)`; beta — ratio of gammas (Cheng's BB for `alpha, beta > 1`); chi-squared/t/F — from gamma/normal; binomial — inversion for `n p < 10`, BTPE (Kachitvichyanukul–Schmeiser) otherwise; Poisson — multiplication (Knuth) for `lambda < 10`, PTRS (Hörmann) otherwise; hypergeometric — HIN/H2PE; multinomial — conditional binomials; Dirichlet — normalised gammas; multivariate normal — `mu + L z` with `L` the Cholesky factor (`ERR_COMBINATORICS_PROB_NOT_POSITIVE_DEFINITE`, or SVD when `method = "svd"`); categorical — Walker/Vose alias table, `O(1)` per draw after `O(k)` setup. Draws from `n` iid items split across `$worker_pool` lanes use `jumped()` sub-streams so the result is independent of the lane count only when the caller fixes `lane_count`.

---

# 20. HAMILTONIAN MONTE CARLO (`NUTS`), COPULAS, HYPOTHESIS TESTS & FORMAL `$stmac` SPECIFICATION

## 20.1 No-U-Turn Sampler (`NUTS` / `HMC`), Copulas & Frequentist/Bayesian Hypothesis Testing
- **Hamiltonian Monte Carlo (`NUTS`) & Sequential Monte Carlo (`SMC`)**: Uses `RevTape` reverse-mode automatic differentiation gradients $\nabla_\theta \ln p(\theta | \mathcal{D})$ with symplectic leapfrog integration and Gelman–Rubin $\hat{R}$ / Effective Sample Size (`ESS`) diagnostics!
- **Copulas (`CopulaModel`) & Hypothesis Testing (`HypothesisTestReport`)**: Gaussian, Student-$t$, Clayton, Gumbel, and Frank copulas (Sklar's theorem); Welch's $t$-test, Mann–Whitney $U$, Kolmogorov–Smirnov two-sample test, Pearson $\chi^2$, and Shapiro–Wilk normality test.

```vetra
$enum: McmcSamplerMethod      { MetropolisHastings, SliceSampler, HamiltonianHMC, NoUTurnNuts, AffineInvariantEnsemble }
$enum: CopulaFamily           { GaussianCopula, StudentTCopula, ClaytonArchimedean, GumbelArchimedean, FrankArchimedean }
@error_band("E12080..E12099")
$enum: CombinatoricsProbError : uint16 {
    ERR_COMBINATORICS_PROB_NEGATIVE_PROBABILITY_OR_UNNORMALIZED = 12080,   # a probability < 0 or > 1, or a pmf/row/prior whose sum differs from 1 by more than 1e-9 (legacy NegativeProbabilityOrUnnormalized)
    ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128              = 12081,   # exact count does not fit u128 (legacy FactorialOverflowU128; used by every *_checked count, not only factorial)
    ERR_COMBINATORICS_PROB_NON_STOCHASTIC_TRANSITION_ROW        = 12082,   # MarkovChain / HMM row with a negative entry or sum != 1 +- 1e-9 (legacy NonStochasticTransitionRow)
    ERR_COMBINATORICS_PROB_MCMC_DIVERGENT_ENERGY_TRANSITION     = 12083,   # NUTS: |delta H| > 1000 on every attempt of a transition, or non-finite log density at theta_init (legacy McmcDivergentEnergyTransition)
    ERR_COMBINATORICS_PROB_INVALID_PARAMETER                    = 12084,   # distribution parameter outside its domain (sigma <= 0, p not in [0,1], df <= 0, ...)
    ERR_COMBINATORICS_PROB_EMPTY_INPUT                          = 12085,   # empty sample / empty weight vector / n_resamples == 0
    ERR_COMBINATORICS_PROB_DIM_MISMATCH                         = 12086,   # incompatible lengths or matrix shapes
    ERR_COMBINATORICS_PROB_NOT_PRIME_MODULUS                    = 12087,   # comb_mod_prime with a non-prime modulus
    ERR_COMBINATORICS_PROB_SINGULAR_COVARIANCE                  = 12088,   # covariance rank-deficient where a Cholesky factor is required
    ERR_COMBINATORICS_PROB_NOT_POSITIVE_DEFINITE                = 12089,   # matrix not symmetric positive definite (copula correlation, MVN covariance)
    ERR_COMBINATORICS_PROB_NO_CONVERGENCE                       = 12090,   # numerical MLE / EM / root-finding for ppf exhausted max_iter
    ERR_COMBINATORICS_PROB_RANK_OUT_OF_RANGE                    = 12091,   # nth_permutation rank >= n!, nth_combination rank >= C(n, k)
    ERR_COMBINATORICS_PROB_UNSUPPORTED_FAMILY                   = 12092,   # family string not in the 2B catalog (TorchDistributionEngine / KlRegistry)
    ERR_COMBINATORICS_PROB_DEGENERATE_SAMPLE                    = 12093,   # zero variance where a statistic divides by it (t-test, pearsonr, zscore with ddof)
    ERR_COMBINATORICS_PROB_CANCELLED                            = 12094,   # CancelToken fired on an _async operation
    ERR_COMBINATORICS_PROB_CENSORING_INCONSISTENT               = 12095    # CensoredData with an interval whose lower bound exceeds its upper bound
}

$struct: HypothesisTestReport {
    float64 test_statistic;
    float64 p_value;
    float64 degrees_of_freedom;
    Arr[float64:2] confidence_interval_95;
    bool reject_null_at_0_05;
}

$struct: McmcChainSummary {
    Mat[float64] posterior_draws;           # (num_samples x dim_params)
    Vec[float64] posterior_mean;
    Vec[float64] r_hat_gelman_rubin;
    Vec[float64] effective_sample_size_ess;
    u32 divergent_transitions;
}

$cls: "StatisticalInferenceEngine" {
    $mtd: "sample_mcmc_nuts"(Fn[float64(&$arr[float64])] log_posterior_fn, &$arr[float64] theta_init, u32 num_draws <- 2000u, u32 warmup <- 1000u) -> Result[McmcChainSummary, CombinatoricsProbError];
    $mtd: "welch_t_test"(&$arr[float64] sample_a, &$arr[float64] sample_b) -> HypothesisTestReport;
    $mtd: "kolmogorov_smirnov_test"(&$arr[float64] sample, &Distribution ref_dist) -> HypothesisTestReport;
}
```

## 20.2 NUTS configuration, diagnostics and test formulas

```vetra
$struct: NutsConfig {
    u32 num_draws <- 1000u;
    u32 warmup <- 1000u;                      # step-size dual averaging (Nesterov, gamma 0.05, t0 10, kappa 0.75) + diagonal mass-matrix windows (75, 25, 50 ... 50 iterations)
    float64 target_accept <- 0.8;             # Stan adapt_delta
    u32 max_tree_depth <- 10u;                # at most 2^10 - 1 leapfrog steps per transition
    float64 divergence_threshold <- 1000.0;   # |delta H| above this marks a divergent transition
    u32 num_chains <- 4u;                     # chains run as independent $routine lanes, each with its own jumped RNG stream
    u64 seed <- 0u;
    $arr[float64] mass_diag <- [];            # empty: adapt
}

$struct: ConvergenceDiagnostics {
    Vec[float64] split_r_hat;                 # Vehtari et al. 2021 rank-normalised split-R-hat; threshold 1.01
    Vec[float64] ess_bulk;                    # effective sample size, threshold >= 400 (100 per chain) per parameter
    Vec[float64] ess_tail;
    float64 max_energy_bfmi_deficit;          # E-BFMI < 0.3 flags a poorly adapted momentum resampling
    u32 divergent_transitions;
    u32 max_treedepth_hits;
}
```

`sample_mcmc_nuts(log_posterior_fn, theta_init, num_draws, warmup)` keeps its positional form and runs `NutsConfig` defaults; `sample_mcmc_nuts_with(log_posterior_fn, theta_init, &NutsConfig)` and `sample_mcmc_nuts_async(...) -> $handle[Result[McmcChainSummary, CombinatoricsProbError]]` are the configurable/async forms. The gradient `grad log p` comes from the reverse-mode tape (`RevTape`) of `$std::tensor`/WUBE; a non-finite log density or gradient at `theta_init` returns `ERR_COMBINATORICS_PROB_MCMC_DIVERGENT_ENERGY_TRANSITION` immediately, while a divergent transition mid-run is counted in `divergent_transitions` and the transition is rejected (the chain continues). The leapfrog integrator is symplectic and reversible: `p <- p + (eps/2) grad(q); q <- q + eps M^-1 p; p <- p + (eps/2) grad(q)`. Memory: `posterior_draws` is `num_chains * num_draws * dim * 8 B` in `$tier2_dram`, written once.

Closed-form test statistics (COMPUTE):

| Test | Statistic | Degrees of freedom / reference | Verified example |
| :--- | :--- | :--- | :--- |
| `welch_t_test(a, b)` | `t = (mean_a - mean_b) / sqrt(s_a^2/n_a + s_b^2/n_b)` (`s^2` unbiased) | Welch–Satterthwaite `nu = (s_a^2/n_a + s_b^2/n_b)^2 / ((s_a^2/n_a)^2/(n_a-1) + (s_b^2/n_b)^2/(n_b-1))`; `p = 2 sf_t(abs(t), nu)` | `a = [27.5, 21.0, 19.0, 23.6, 17.0, 17.9, 16.9, 20.1, 21.9, 22.6, 23.1, 19.6, 19.0, 21.7, 21.4]`, `b = [27.1, 22.0, 20.8, 23.4, 23.4, 23.5, 25.8, 22.0, 24.8, 20.2, 21.9, 22.1, 22.9, 20.5, 24.4]`: `mean_a = 20.82`, `mean_b = 22.9867`, `t = -2.4554`, `nu = 24.9885` |
| `ttest_ind(a, b, equal_var <- true)` | pooled `t = (mean_a - mean_b) / (s_p sqrt(1/n_a + 1/n_b))` | `nu = n_a + n_b - 2` | same data, pooled `nu = 28` |
| `kolmogorov_smirnov_test`, `ks_2samp` | `D = sup_x abs(F_a(x) - F_b(x))` | exact distribution for `n_a n_b <= 10000`, asymptotic Kolmogorov otherwise | `ks_2samp([1,2,3], [1.1,2.1,3.1])`: `D = 1/3`, exact `p = 1.0` |
| `chi2_contingency` | `sum (O - E)^2 / E`, `E = row_i col_j / total` | `(r-1)(c-1)`; Yates correction when `dof == 1` and `correction` | |
| `mannwhitneyu` | `U = R_1 - n_1(n_1+1)/2` with mid-ranks | exact for `n < 8` without ties, normal approximation with tie correction otherwise | |
| `pearsonr` | `r = cov(x, y) / (sd_x sd_y)` | `t = r sqrt((n-2)/(1-r^2))`, `n-2` dof; zero variance -> `ERR_COMBINATORICS_PROB_DEGENERATE_SAMPLE` | |

---

# 21. BAYESIAN & MCMC SAMPLING PIPELINE (`$stmac`)

```vetra
$struct: $state_prob_model_uninitialized {
    u64 session_id;
}

$struct: $state_prob_combinatorial_enumerating {
    u128 current_lex_rank;
    u128 total_cardinality;
}

$struct: $state_prob_bayesian_conjugate_updating {
    u64 observations_assimilated;
    float64 log_marginal_evidence;
}

$struct: $state_prob_mcmc_hmc_leapfrog {
    u32 chain_draw_idx;
    u32 tree_depth;
    float64 step_size_eps;
    float64 hamiltonian_delta_H;
}

$struct: $state_prob_markov_ergodic_power {
    u64 power_iteration;
    float64 spectral_gap_1_minus_lambda2;
}

$struct: $state_prob_posterior_converged {
    float64 max_r_hat;
    float64 min_ess;
    float64 posterior_entropy_bits;
}

$struct: $state_prob_improper_distribution_fault {
    CombinatoricsProbError error_code;
}

$stmac: ($name <- "ProbabilityAndMcmcStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_prob_model_uninitialized,
        $struct:$state_prob_combinatorial_enumerating,
        $struct:$state_prob_bayesian_conjugate_updating,
        $struct:$state_prob_mcmc_hmc_leapfrog,
        $struct:$state_prob_markov_ergodic_power,
        $struct:$state_prob_posterior_converged,
        $struct:$state_prob_improper_distribution_fault
    ];
    $init: $struct:$state_prob_model_uninitialized;
    $terminal: [ $struct:$state_prob_posterior_converged, $struct:$state_prob_improper_distribution_fault ];

    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_improper_distribution_fault,   on: probabilities_negative_or_sum_not_unity);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_combinatorial_enumerating,     on: init_steinhaus_johnson_trotter_or_lucas);
    $transition: (from: $state_prob_combinatorial_enumerating,     to: $state_prob_posterior_converged,           on: enumeration_or_exact_count_completed);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_bayesian_conjugate_updating,   on: apply_exact_conjugate_prior_update);
    $transition: (from: $state_prob_bayesian_conjugate_updating,   to: $state_prob_posterior_converged,           on: posterior_hyperparameters_updated);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_mcmc_hmc_leapfrog,             on: warmup_dual_averaging_mass_matrix);
    $transition: (from: $state_prob_mcmc_hmc_leapfrog,             to: $state_prob_posterior_converged,           on: r_hat_below_1_01_and_ess_sufficient);
    $transition: (from: $state_prob_mcmc_hmc_leapfrog,             to: $state_prob_improper_distribution_fault,   on: divergent_energy_transition);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_markov_ergodic_power,          on: solve_stationary_left_eigenvector_pi);
    $transition: (from: $state_prob_markov_ergodic_power,          to: $state_prob_posterior_converged,           on: ergodic_stationary_distribution_converged);
    $transition: (from: $state_prob_markov_ergodic_power,          to: $state_prob_improper_distribution_fault,   on: non_stochastic_row_detected);
}

@tier_hint(sram)
$fn: "execute_nuts_hmc_posterior_pipeline"(Fn[float64(&$arr[float64])] log_prob, &$arr[float64] init_theta) -> Result[McmcChainSummary, CombinatoricsProbError] {
    $ret StatisticalInferenceEngine::sample_mcmc_nuts(log_prob, init_theta, 1000u, 500u);
}
```

---

# 22. ERRORS, COPULAS, HMM, EDGE CASES, EXECUTION CLASSES, TESTS & MIGRATION

## 22.1 Copulas, Hidden Markov Models & Checked Combinatorics

```vetra
$cls: "CopulaModel" {
    $attr: family: CopulaFamily;
    $attr: dim: u32;
    $attr: theta_or_corr: Mat[float64];
    $mtd: "fit"(&Mat[float64] u_uniform, CopulaFamily family) -> Result[CopulaModel, CombinatoricsProbError];
    $mtd: "pdf"(&Mat[float64] u) -> $arr[float64];
    $mtd: "sample"(u64 n_samples, u64 seed <- 0u) -> Mat[float64];
}

$cls: "HiddenMarkovModel" {
    $attr: start_prob: $arr[float64];
    $attr: trans_mat: Mat[float64];
    $attr: emission_params: Mat[float64];
    $mtd: "viterbi"(&$arr[u32] obs) -> ($arr[u32] state_seq, float64 log_prob);
    $mtd: "forward_backward"(&$arr[u32] obs) -> (Mat[float64] gamma_posteriors, float64 log_likelihood);
}

$fn:"factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError]; # Err(FactorialOverflowU128) for n > 34
$fn:"combinations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];
```

Copula definitions (`u, v` in `(0, 1)`, bivariate form; `CopulaModel` generalises Archimedean families by the generator `phi`):

| Family | `C(u, v)` | Parameter | Kendall `tau` | Tail dependence |
| :--- | :--- | :--- | :--- | :--- |
| `GaussianCopula` | `Phi_rho( Phi^-1(u), Phi^-1(v) )` | correlation `rho` in `(-1, 1)`, matrix SPD | `(2/pi) asin(rho)` | none (`0`) |
| `StudentTCopula` | `t_{rho, nu}( t_nu^-1(u), t_nu^-1(v) )` | `rho`, `nu > 2` | `(2/pi) asin(rho)` | symmetric `2 t_{nu+1}( -sqrt((nu+1)(1-rho)/(1+rho)) )` |
| `ClaytonArchimedean` | `(u^-theta + v^-theta - 1)^(-1/theta)` | `theta > 0`, `phi(t) = (t^-theta - 1)/theta` | `theta / (theta + 2)` | lower `2^(-1/theta)` |
| `GumbelArchimedean` | `exp( -( (-ln u)^theta + (-ln v)^theta )^(1/theta) )` | `theta >= 1`, `phi(t) = (-ln t)^theta` | `1 - 1/theta` | upper `2 - 2^(1/theta)` |
| `FrankArchimedean` | `-(1/theta) ln( 1 + (e^(-theta u) - 1)(e^(-theta v) - 1)/(e^(-theta) - 1) )` | `theta != 0` | `1 - 4/theta (1 - D_1(theta))` (`D_1` Debye) | none |

`fit` estimates by inversion of Kendall `tau` (Archimedean, `O(n^2)` or `O(n log n)` Knight algorithm) or by maximum pseudo-likelihood on rank-transformed data `u_i = rank_i / (n + 1)`; `sample` uses the conditional-distribution method (Archimedean) or `z = L g`, `u = Phi(z)` (Gaussian). An invalid correlation (`not SPD`) is `ERR_COMBINATORICS_PROB_NOT_POSITIVE_DEFINITE`; `theta` outside the family domain is `ERR_COMBINATORICS_PROB_INVALID_PARAMETER`.

HMM numerics: `forward_backward` uses per-step scaling `c_t = 1 / sum_i alpha_t(i)` (so `log P(obs) = - sum_t log c_t`) and `viterbi` runs in log space (`O(T N^2)` time, `O(T N)` back-pointers); rows must satisfy the stochastic invariant, else `ERR_COMBINATORICS_PROB_NON_STOCHASTIC_TRANSITION_ROW`. `baum_welch(obs, max_iter, tol) -> Result[HiddenMarkovModel, CombinatoricsProbError]` (EM; `ERR_COMBINATORICS_PROB_NO_CONVERGENCE`) is the training entry point.


## 22.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / `CombinatoricsProbError` | Notes |
| :--- | :--- | :--- |
| `factorial_checked(n > 34)` | `Err(FactorialOverflowU128)` | `34! < 2^128 < 35!`; use `lgamma(n + 1.0)` for `n > 34` |
| `MarkovChain` row sum `!= 1.0 +- 1e-9` or `< 0` | `NonStochasticTransitionRow` | Audited on construction |
| `kl_divergence(P, Q)` where `P[i] > 0 && Q[i] == 0` | `+Inf` | `0 * log(0 / q) == 0` by convention |
| `Combinatorics::comb_mod_prime` | `O(p_digits * log p)` via Lucas theorem | Exact for arbitrarily large `n, k` |
| `ClusterVQ::kmeans` | `O(N * K * D * iter)` | SIMD-accelerated Euclidean distance in `$vmem.$tier0_cache` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CombinatoricsProbError` -> `@error_band("E12080..E12099")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Combinatorics`, `ProbabilitySuite`, `SciPyStatsSuite`, and `ClusterHierarchy` are stateless & `$sync`-safe; `QmcEngine` (`Sobol`, `Halton`) mutates its internal counter (mutating operation) and should be cloned/fast-forwarded per `$worker_pool` lane.

```vetra
$test: "advmath_combinatorics_and_stats_smoke" {
    assert_eq(Combinatorics::combinations_count(52u, 5u), 2598960u128);
    assert_eq(Combinatorics::catalan_number(5u), 42u128);
    $var: BetaDist post <- BayesUpdater::beta_binomial(BetaDist { alpha: 1.0, beta: 1.0 }, 7u, 10u);
    assert_true(abs(post.alpha - 8.0) < 1e-12 && abs(post.beta - 4.0) < 1e-12);
    $var: HypothesisTestReport ks <- SciPyStatsSuite::ks_2samp(&[1.0, 2.0, 3.0], &[1.1, 2.1, 3.1]);
    assert_true(ks.p_value > 0.5);
}
```

## 22.3 Execution class, errors and memory by API group

| API group | Class | Errors (`CombinatoricsProbError::`) | Memory / tier | Concurrency |
| :--- | :--- | :--- | :--- | :--- |
| `Combinatorics` counts, `*_checked`, `log_*` | COMPUTE | `ERR_..._FACTORIAL_OVERFLOW_U128`, `ERR_..._RANK_OUT_OF_RANGE`, `ERR_..._NOT_PRIME_MODULUS` | none (Pascal/Stirling rows `O(n)` scratch, `$tier0_cache`) | pure, `$sync` |
| `iter_*`, `next_permutation` | COMPUTE lazy `$iter` | none (`r > n` yields an empty iterator) | `O(r)` | one iterator per routine |
| `Distribution` / `RvContinuous` / `RvDiscrete` evaluation | COMPUTE | `ERR_..._INVALID_PARAMETER` (constructor), `NaN` for out-of-domain arguments | none; precomputed constants in the struct | pure |
| `fit` / `fit_mle` | COMPUTE (closed form) or ASYNC (iterative) | `ERR_..._NO_CONVERGENCE`, `ERR_..._DEGENERATE_SAMPLE`, `ERR_..._EMPTY_INPUT` | `O(n)` | pure |
| sampling (`rvs`) | COMPUTE per draw; ASYNC for bulk `n >= 2^20` | none | caller buffer | `&mut Rng` exclusive |
| `HypothesisTestReport` closed-form tests | COMPUTE | `ERR_..._DEGENERATE_SAMPLE`, `ERR_..._DIM_MISMATCH`, `ERR_..._EMPTY_INPUT` | `O(n)` ranks/sorts | pure |
| `bootstrap`, `permutation_test`, `monte_carlo_test`, `sample_mcmc_nuts*`, `kmeans`, `linkage` | ASYNC (`$handle`) when `n_resamples * n >= 2^22` else COMPUTE | adds `ERR_..._CANCELLED`, `ERR_..._MCMC_DIVERGENT_ENERGY_TRANSITION` | resample buffers `$tier2_dram`; `linkage` condensed matrix `n(n-1)/2 * 8 B` | lanes use `jumped()` RNG streams |
| `GaussianKDE`, `QmcEngine` | COMPUTE (`evaluate` is `O(n m d)`; ASYNC above `2^26` kernel evaluations) | `ERR_..._SINGULAR_COVARIANCE` (KDE bandwidth) | dataset borrowed | `QmcEngine` has mutating operations |

## 22.4 Additional tests and benchmarks

```vetra
$test: "advmath_combinatorics_exact_limits" {
    assert_eq(Combinatorics::factorial_exact(20u), 2432902008176640000u128);
    assert_eq(CombinatoricsChecked::factorial_checked(34u).unwrap(), 295232799039604140847618609643520000000u128);
    assert_eq(CombinatoricsChecked::factorial_checked(35u).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128);
    assert_eq(Combinatorics::double_factorial(7u), 105u128);
    assert_eq(Combinatorics::derangements(5u), 44u128);
    assert_eq(Combinatorics::bell_number(42u), 35742549198872617291353508656626642567u128);
    assert_eq(CombinatoricsChecked::bell_checked(43u).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128);
    assert_eq(Combinatorics::integer_partitions_count(10u), 42u128);
    assert_eq(Combinatorics::stirling_second(5u, 3u), 25u128);
    assert_eq(Combinatorics::multinomial_coeff(&[3u, 2u, 1u]), 60u128);
    assert_eq(Combinatorics::comb_mod_prime(1000u, 500u, 13u), 0u);          # Lucas: C(11, 12) = 0
    assert_eq(CombinatoricsChecked::combinations_checked(132u, 66u).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128);
}

$test: "advmath_distribution_moments_and_tests" {
    assert_close(BinomialDist { n: 10u, p: 0.5 }.pmf(3u), 0.1171875, 1e-15, 1e-18);
    assert_close(PoissonDist { lambda: 2.0 }.pmf(3u), 0.18044704431548356, 1e-15, 1e-18);
    assert_close(NormalDist { mu: 0.0, sigma: 1.0 }.cdf(1.96), 0.9750021048517795, 1e-14, 1e-17);
    assert_close(ProbabilitySuite::shannon_entropy(&[0.5, 0.25, 0.25], 2.0), 1.5, 1e-15, 1e-18);
    assert_close(ProbabilitySuite::hoeffding_bound(100u, 0.1, 1.0), 0.2706705664732254, 1e-15, 1e-18);
    assert_close(ProbabilitySuite::chebyshev_tail_bound(2.0), 0.25, 0.0, 1e-15);
    $var: MarkovChain mc <- MarkovChain::new(Mat::from([[0.9, 0.1], [0.5, 0.5]])).unwrap();
    $var: $arr[float64] pi <- mc.stationary_distribution().unwrap();
    assert_close(pi[0], 5.0 / 6.0, 1e-12, 1e-15);
    $var: HypothesisTestReport w <- StatisticalInferenceEngine::welch_t_test(&WELCH_A, &WELCH_B);   # fixtures of 3.2
    assert_close(w.test_statistic, -2.4554, 1e-4, 1e-7);
    assert_close(w.degrees_of_freedom, 24.9885, 1e-4, 1e-7);
    assert_eq(MarkovChain::new(Mat::from([[0.9, 0.2], [0.5, 0.5]])).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_NON_STOCHASTIC_TRANSITION_ROW);
}

$bench: "advmath_comb_mod_prime_lucas_1e18"(iterations: 100_000, warmup: 1_000) { }
$bench: "advmath_normal_ppf_1m"(iterations: 100, warmup: 5) { }            # AS241, expected < 25 ns/call
$bench: "advmath_nuts_100d_gaussian"(iterations: 5, warmup: 1) { }         # reports ESS/sec and gradient evaluations per draw
```

## 22.5 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Notes |
| :--- | :--- | :--- |
| Python `math.factorial/comb/perm`, `itertools.permutations/combinations(_with_replacement)`, `sympy.functions.combinatorial` | `factorial_exact/combinations_count/permutations_count`, `iter_permutations/iter_combinations`, `stirling_*`, `bell_number`, `catalan_number` | exact `u128` window with `*_checked` instead of unbounded ints |
| C++ `std::next_permutation`, Rust `itertools::permutations/combinations`, Java Guava `Collections2.permutations`, Commons Math `CombinatoricsUtils` | `next_permutation`, `iter_*`, `CombinatoricsChecked::*` | lazy generators with `$yld` |
| `scipy.stats.<dist>` (`.pdf/.cdf/.ppf/.rvs/.fit/.stats`) | `RvContinuous`/`RvDiscrete` (2A, 2B) | explicit `&mut Rng` instead of `random_state` |
| `scipy.stats.ttest_*`, `mannwhitneyu`, `ks_2samp`, `pearsonr`, `chi2_contingency`, `bootstrap`, `permutation_test` | `SciPyStatsSuite` (2A) | results in `HypothesisTestReport` |
| C++ `<random>` distributions, Rust `rand_distr`, Boost.Math distributions, Java Commons Math `distribution.*`, Apache `RealDistribution` | `Distribution` trait + 2C samplers | quantile/survival functions included, not only sampling |
| Stan / PyMC / `emcee` / `blackjax` NUTS | `sample_mcmc_nuts*`, `NutsConfig`, `ConvergenceDiagnostics` | split-R-hat and bulk/tail ESS as in ArviZ |
| `sklearn.mixture.GaussianMixture`, `sklearn.neighbors.KernelDensity`, `sklearn.metrics.cluster`, `sklearn.feature_selection` | `GaussianMixtureKernel`, `KernelDensityKernel`, `ClusteringEvalMetrics`, `FeatureStatScorer` | kernels only; estimators live in `$std::ml` |
| `scipy.cluster.vq/hierarchy` | `ClusterVQ`, `ClusterHierarchy` | identical linkage-matrix layout (`n-1` rows of `idx1, idx2, dist, count`) |
| `torch.distributions`, TensorFlow Probability `Bijector` | `TorchDistributionEngine`, `BijectorTransform`, `KlRegistry` | reparameterised sampling through the WUBE tape |
| `hmmlearn`, `statsmodels` HMM, `copulas`/`copulae` | `HiddenMarkovModel`, `CopulaModel` | 5.1 |

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `binomial`, `stirling`, `partition_count`, `genfunc_coeff` | n,k | bigint | `Overflow` | float log-gamma | [combinatorics](../../adv-math-calc/discrete/math/combinatorics/) , [recurrences-genfuncs](../../adv-math-calc/discrete/math/recurrences-genfuncs/) |
| `discrete_distribution` | params | pmf/cdf | `BadParam` | sampling | [discrete-probability](../../adv-math-calc/discrete/math/discrete-probability/) |

# 23. DIFFERENTIAL EQUATIONS — ODE, STIFF, DAE, BVP, PDE & SDE ($std::advmath::diff_eq)

- **NOTE**: Member #4 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::diff_eq` (with complete **`scipy.integrate` ODE/IVP/BVP** parity: `solve_ivp`, `OdeSolver`, `RK23`, `RK45`, `DOP853`, `Radau`, `BDF`, `LSODA`, `DenseOutput`, `OdeSolution`, `odeint`, `solve_bvp`), directly powering continuous state-space dynamics in [`state-machines.md`](../../conventions/state-machines.md) and [`$std::signals`](std-signals-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders are never used in library code.
- **NOTE (execution model)**: every solver method below is pure-local `COMPUTE` on the calling routine (no parking, no gate). Each *entry point* (`solve_ivp`, `solve_dae_mass_matrix`, `solve_bvp`, `solve_dde`, `solve_sde`, `solve_sde_ensemble`, `solve_mol_*`) additionally has an `*_async` twin that returns `$handle[Result[T, DiffEqError]]`, completes through `$intr`/`$intr_cycle`, and accepts an optional `CancelToken` ([umbrella Section 2.3](std-advanced-math-library.md)). There is no `SYNC-GATE` in this package; the engine-owned gates (atomic `__pipeline__` slot commit, TLB/page-table commit on workspace growth) are reached only indirectly.
- **NOTE (memory)**: workspaces (Jacobians, LU factors, Krylov bases, stage vectors, dense-output segments) live in `$vmem.$tier2_dram` by default; stage vectors for `N <= 4096` states are placed in `$tier0_cache`; FEM/PDE meshes beyond host RAM use `$tier3_cxl` or `$tier1_vram` (GPU assembly). Dense-output history is bounded by `OdeTolerance.max_steps` and can be spilled with `place_async($tier5_storage)` for very long runs.

---

## 23.0 Sub-table of contents

24. [IVP, stiff, symplectic, DAE, BVP, PDE, DDE & SDE solver suite](#1-ivp-stiff-symplectic-dae-bvp-pde-dde--sde-solver-suite-stdadvmathdiff_eq)
25. [IMEX Runge–Kutta, stiffness auto-detection, FEM/WENO5 PDEs & formal `$stmac`](#2-imex-rungekutta-stiffness-auto-detection-femweno5-pdes--formal-stmac-specification)
26. [Numerical-method reference: step control, stability, convergence orders](#3-numerical-method-reference-step-control-stability-convergence-orders)
27. [Complete API reference addendum](#4-complete-api-reference-addendum--struct-definitions-error-semantics--benchmarks)
28. [End-to-end worked examples](#5-end-to-end-worked-examples)
29. [Migration table](#6-migration-table-c--c--java--python--rust---vetra)

---

# 24. IVP, STIFF, SYMPLECTIC, DAE, BVP, PDE, DDE & SDE SOLVER SUITE (`$std::advmath::diff_eq`)

| Problem Class | Solver Methods (`OdeMethod` / `PdeMethod`) | Stability & Conservation Properties |
| :--- | :--- | :--- |
| **Non-Stiff Explicit IVP** | `Euler`, `Midpoint`, `Heun`, `RK4`, `BogackiShampine23` (`RK23`), **`DormandPrinceRK45`** (`RK45`), `Tsit5`, `Verner6`, **`DOP853`**, `AdamsBashforthMoulton`, `BulirschStoerGBS` | Dense continuous Hermite output (`t_eval` free), adaptive PI step-size control |
| **Hamiltonian / Symplectic** | **`VelocityVerlet`**, `Yoshida4`, `Yoshida6`, `BlanesMoan6`, `SymplecticEulerPQ`, **`GaussLegendreIRK4`/`6`** | Preserves symplectic 2-form & bounded energy drift over $10^7$+ orbits |
| **Stiff ODEs & Index-1 DAEs** | **Variable-Order `BDF(1..5)`**, **L-Stable `RadauIIA5`**, **`Rodas4`/`Rodas5` (Rosenbrock)**, **`ESDIRK4`**, `LSODA` (Adams/BDF auto-switch) | A-stable / L-stable for eigenvalue stiffness ratios $> 10^{12}$, sparse Newton-Krylov / Auto-Diff Jacobian, Mass-matrix $M\dot{y}=f(t,y)$ DAE |
| **Two-Point & Multipoint `BVP`** | **`Bvp4c` / `Bvp5c` (Lobatto IIIA Collocation)**, **`MultipleShooting`**, **`SturmLiouvilleEigen`** | Automatic mesh adaptation across steep boundary layers + unknown parameters $p$ |
| **Partial Differential Eq. (`PDE`)**| **Method of Lines (`MOL`)** (links PDE grid to `BDF`/`RK45`), **FDM (1D–3D)**, **Galerkin `FEM`**, **Chebyshev/FFT Pseudospectral** | Solves Elliptic (Poisson/Helmholtz), Parabolic (Heat/Diffusion), Hyperbolic (Wave/Advection/Burgers) with WENO/TVD limiters & CFL guards |
| **Delay (`DDE`) & Stochastic (`SDE`)** | `BM23`/`BM32` (constant & state-dependent delays $\tau$), **`EulerMaruyama`**, **`Milstein`**, **`StochasticRK` (`SRK`)** | Strong & weak convergence modes for Itô and Stratonovich Wiener processes |

## 24.1 Unified Differential Equation APIs
```vetra
$enum: OdeMethod : u8 {
    # explicit, non-stiff
    EulerExplicit, MidpointRK2, HeunRK2, RK4Classic, BogackiShampine23, DormandPrinceRK45, DOP853,
    Tsit5, Verner6, AdamsBashforthMoulton, BulirschStoerGBS,
    # symplectic / geometric
    VelocityVerlet, Yoshida4, Yoshida6, BlanesMoan6, SymplecticEulerPQ, GaussLegendreIRK4, GaussLegendreIRK6,
    # implicit / stiff
    BDF1to5, RadauIIA5, ESDIRK4, Rodas4, Rodas5, LSODA
}
$enum: PdeClass        { EllipticPoissonHelmholtz, ParabolicDiffusion, HyperbolicAdvectionWave, MixedNavierBurgers }
$enum: PdeDiscretize   { MethodOfLinesBDF, FiniteDiffCentral, FiniteDiffWENO5, GalerkinFemP1P2, SpectralChebyshevFFT }
$enum: PdeBoundary     { Dirichlet, Neumann, Robin, Periodic, Outflow }
$enum: SdeFormulation  { Ito, Stratonovich }
$enum: SdeScheme       { EulerMaruyama, Milstein, StochasticHeun, SRA1, SRI1, DriftImplicitTheta }
$enum: SdeNoiseKind    { Diagonal, Commutative, General, Additive }

$struct: ZeroCrossingEvent {
    $string name;
    Fn[float64(float64, &$arr[float64])] event_fn; # Root g(t, y) == 0 located accurately via BrentQ on the dense-output interpolant (no extra rhs evaluations)
    i32 direction;                          # -1 falling, 0 either, +1 rising
    bool is_terminal;
    u32 count;                              # terminate after the count-th crossing (scipy: terminal as an integer); 1 by default
}

$struct: OdeResult {
    $arr[float64] t;                        # accepted step times (or exactly t_eval when given)
    $arr[$arr[float64]] y;                  # y[i] = state at t[i]  (time-major; scipy.integrate.solve_ivp stores y[component][i], the transpose)
    $arr[$arr[float64]] event_t;            # event_t[k] = times at which event k fired
    $arr[$arr[$arr[float64]]] event_y;      # event_y[k][j] = state at event_t[k][j]
    Option[OdeSolution] sol;                # present when dense_output = true
    ConvergenceStatus status;
    bool success;                           # status == Converged (reached t_end) or a terminal event fired
    $string message;
    u64 nfev; u64 njev; u64 nlu;
    $fn:"eval_dense"(float64 t_query) -> Result[$arr[float64], DiffEqError];
}

$struct: BvpResult {
    $arr[float64] x_mesh;
    $arr[$arr[float64]] y_sol;              # y_sol[i] = state at x_mesh[i]
    $arr[float64] unknown_params;
    $arr[float64] rms_residuals;            # per-interval relative collocation residual (Lobatto IIIA)
    Option[OdeSolution] sol;                # C1-continuous cubic spline interpolant
    float64 max_residual;
    u32 niter;                              # Newton iterations of the final mesh
    ConvergenceStatus status;
    bool converged;
}

$cls: "OdeSolver" {
    $mtd: "solve_ivp"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0, OdeMethod method <- OdeMethod::DormandPrinceRK45, OdeTolerance tol <- default, $arr[ZeroCrossingEvent] events <- [], Option[&$arr[float64]] t_eval <- None, bool dense_output <- false, JacobianSpec jac <- default) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_ivp_async"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0, OdeMethod method <- OdeMethod::DormandPrinceRK45, OdeTolerance tol <- default, $arr[ZeroCrossingEvent] events <- [], Option[CancelToken] cancel <- None) -> $handle[Result[OdeResult, DiffEqError]];
    $mtd: "solve_dae_mass_matrix"(Mat[float64] mass_M, Fn[$arr[float64](float64, &$arr[float64])] f_dae, Arr[float64:2] t_span, &$arr[float64] y0, &$arr[float64] yp0, OdeTolerance tol <- default) -> Result[OdeResult, DiffEqError];
    $mtd: "consistent_initial_conditions"(Mat[float64] mass_M, Fn[$arr[float64](float64, &$arr[float64])] f_dae, float64 t0, &$arr[float64] y_guess) -> Result[($arr[float64] y0, $arr[float64] yp0), DiffEqError];
    $mtd: "solve_symplectic_hamiltonian"(Fn[$arr[float64](&$arr[float64])] grad_T_p, Fn[$arr[float64](&$arr[float64])] grad_V_q, &$arr[float64] q0, &$arr[float64] p0, Arr[float64:2] t_span, float64 dt, OdeMethod method <- OdeMethod::Yoshida4) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_bvp"(Fn[$arr[float64](float64, &$arr[float64])] ode_rhs, Fn[$arr[float64](&$arr[float64], &$arr[float64])] bc_residual, &$arr[float64] x_init, &$arr[$arr[float64]] y_guess, OdeTolerance tol <- default, BvpOptions opts <- default) -> Result[BvpResult, DiffEqError];
    $mtd: "solve_sturm_liouville"(Fn[float64(float64)] p_x, Fn[float64(float64)] q_x, Fn[float64(float64)] w_x, float64 a, float64 b, u32 num_modes) -> Result[($arr[float64] eigenvalues, $arr[$arr[float64]] eigenfunctions), DiffEqError];
    $mtd: "solve_dde"(Fn[$arr[float64](float64, &$arr[float64], &$arr[$arr[float64]])] f_delay, &$arr[float64] lags, Fn[$arr[float64](float64)] history_phi, Arr[float64:2] t_span, OdeTolerance tol <- default) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_sde"(Fn[$arr[float64](float64, &$arr[float64])] drift_f, Fn[Mat[float64](float64, &$arr[float64])] diffusion_g, Arr[float64:2] t_span, &$arr[float64] y0, float64 dt, SdeFormulation form <- SdeFormulation::Ito, u64 seed <- 0u, SdeScheme scheme <- SdeScheme::EulerMaruyama) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_sde_ensemble"(Fn[$arr[float64](float64, &$arr[float64])] drift_f, Fn[Mat[float64](float64, &$arr[float64])] diffusion_g, Arr[float64:2] t_span, &$arr[float64] y0, float64 dt, u32 paths, u64 seed <- 0u, SdeScheme scheme <- SdeScheme::Milstein) -> $handle[Result[SdeEnsemble, DiffEqError]];
}

$cls: "PdeSolver" {
    $mtd: "solve_poisson_2d"(Fn[float64(float64, float64)] rhs_source_f, Arr[float64:2] domain_x, Arr[float64:2] domain_y, u32 nx, u32 ny, PdeDiscretize disc <- PdeDiscretize::SpectralChebyshevFFT) -> Result[Mat[float64], DiffEqError];
    $mtd: "solve_helmholtz_2d"(Fn[float64(float64, float64)] rhs_source_f, float64 k_squared, Arr[float64:2] domain_x, Arr[float64:2] domain_y, u32 nx, u32 ny) -> Result[Mat[float64], DiffEqError];
    $mtd: "solve_mol_parabolic_hyperbolic"(PdeClass pde_type, Fn[$arr[float64](float64, &$arr[float64], &$arr[float64], &$arr[float64])] pde_flux, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, PdeBoundary bc_left <- PdeBoundary::Dirichlet, PdeBoundary bc_right <- PdeBoundary::Dirichlet) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_heat_1d"(float64 diffusivity_nu, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, float64 theta <- 0.5) -> Result[OdeResult, DiffEqError];   # theta = 0 explicit, 0.5 Crank-Nicolson, 1 implicit
    $mtd: "solve_advection_weno5"(float64 speed_c, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, PdeBoundary bc <- PdeBoundary::Periodic) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_burgers_1d"(float64 viscosity_nu, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_wave_1d"(float64 speed_c, &$arr[float64] x_grid, &$arr[float64] u0, &$arr[float64] v0, Arr[float64:2] t_span) -> Result[OdeResult, DiffEqError];
    $mtd: "fem_poisson"(&FemMesh2D mesh, Fn[float64(float64, float64)] source_f, FemOrder order <- FemOrder::P1) -> Result[$arr[float64], DiffEqError];
    $mtd: "compute_cfl_limit"(float64 max_wave_speed_c, float64 diffusivity_nu, float64 dx, float64 safety <- 0.8) -> float64;
}

$export: {
    OdeMethod, PdeClass, PdeDiscretize, PdeBoundary, SdeFormulation, SdeScheme, SdeNoiseKind,
    ZeroCrossingEvent, OdeResult, BvpResult, OdeSolver, DenseOutput, OdeSolution, SciPyIntegrateOdeParity,
    OdeStepper, OdeTolerance, JacobianSpec, BvpOptions, SdeEnsemble, BrownianPath,
    PdeSolver, FemOrder, ButcherTableau, StiffnessDetector, ImexRungeKuttaSpec, LSODAOptions,
    FemMesh2D, DiffEqError, $state_ode_ivp_uninitialized, $state_ode_explicit_rk_stepping,
    $state_ode_stiff_bdf_newton, $state_ode_event_root_locating, $state_ode_bvp_collocation_relax, $state_ode_trajectory_converged,
    $state_ode_step_underflow_or_blowup, DifferentialEquationStateMachine, execute_stiff_imex_pde_pipeline
};

# Complete scipy.integrate IVP/BVP Wrapper Parity:
$trait: DenseOutput { $fn:"eval"(float64 t) -> $arr[float64]; }
$cls: ($name <- "OdeSolution") {
    $attr: t_min: float64; $attr: t_max: float64;
    $mtd: "eval"(float64 t) -> $arr[float64];            # t outside [t_min, t_max] extrapolates the last segment (flagged in debug builds)
    $mtd: "eval_many"(&$arr[float64] ts) -> $arr[$arr[float64]];   # vectorised, SIME over ts
    $mtd: "derivative"(float64 t) -> $arr[float64];      # analytic derivative of the interpolant
}
$cls: "SciPyIntegrateOdeParity" {
    # Stepper classes: RK23, RK45, DOP853, Radau, BDF, LSODA
    $mtd: "solve_ivp"(Fn[$arr[float64](float64, &$arr[float64])] fun, (float64, float64) t_span, &$arr[float64] y0, str method <- "RK45", bool dense_output <- false) -> Result[OdeResult, DiffEqError];
    $mtd: "odeint"(Fn[$arr[float64](&$arr[float64], float64)] func, &$arr[float64] y0, &$arr[float64] t) -> Result[Mat[float64], DiffEqError];   # LSODA-based, (y, t) argument order as scipy.integrate.odeint
    $mtd: "solve_bvp"(Fn[$arr[float64](&$arr[float64], &$arr[float64])] fun, Fn[$arr[float64](&$arr[float64], &$arr[float64])] bc, &$arr[float64] x, &Mat[float64] y) -> Result[BvpResult, DiffEqError];
}
```

## 24.2 Stepper-level API (`scipy.integrate.OdeSolver` class parity)

`OdeStepper` exposes one-step-at-a-time integration to callers that need custom control flow (co-simulation, interactive plotting, hybrid systems with discrete resets). The high-level `solve_ivp` is a loop over `step()` plus event location and dense-output bookkeeping.

```vetra
$trait: OdeStepper {
    $fn:"t"() -> float64;
    $fn:"y"() -> &$arr[float64];
    $fn:"step_size"() -> float64;                       # h of the last accepted step
    $fn:"direction"() -> i32;                           # +1 forward, -1 backward
    $fn:"step"() -> Result[ConvergenceStatus, DiffEqError];   # one accepted step; Err on rejection loop failure
    $fn:"dense_output"() -> Result[OdeSolution, DiffEqError]; # interpolant over the last accepted step only
    $fn:"nfev"() -> u64;
}
$struct: JacobianSpec {
    JacobianSource source <- JacobianSource::ForwardAD;           # umbrella Section 2.4
    Option[$arr[(u32, u32)]] sparsity <- None;                    # (row, col) nonzero pattern -> SparseColored, sparse LU / GMRES
    Option[(u32, u32)] band <- None;                              # (lband, uband) -> banded LU (LSODA/BDF legacy `ml/mu`)
    u32 refresh_every <- 20u;                                     # Jacobian age limit in steps (reused LU factors in between)
}
$struct: BvpOptions {
    u32 max_nodes <- 1000u;
    u32 max_newton_iters <- 10u;
    Option[Fn[$arr[float64](float64, &$arr[float64], &$arr[float64])]] singular_term_S <- None;  # y' = f + S y / (x - a) at the singular endpoint
    Option[&$arr[float64]] params_p0 <- None;                     # initial guess of unknown parameters p
    $arr[Fn[Mat[float64](float64, &$arr[float64])]] analytic_jac <- [];   # df/dy, optional
}
```

---

# 25. IMEX RUNGE–KUTTA, STIFFNESS AUTO-DETECTION, FEM/WENO5 PDEs & FORMAL `$stmac` SPECIFICATION

## 25.1 Implicit–Explicit (`IMEX`) Additive Runge–Kutta & Automatic Stiffness Switching
- **Automatic Non-Stiff $\leftrightarrow$ Stiff Switching (`StiffnessDetector`)**: Monitors the dominant Lipschitz spectral radius estimate $\|\partial f/\partial y\|$ during `DormandPrinceRK45` integration; if stiffness is detected over 15 consecutive steps, seamlessly switches to L-stable **`RadauIIA5`** or **`BDF(1..5)`** without losing dense Hermite output continuity. The stiffness test is Shampine's: `h * rho(J) > spectral_radius_limit` where `rho(J)` is estimated cheaply from the difference of the last two stage derivatives, `|k7 - k6| / |y7 - y6|` (power-iteration style, no Jacobian formed).
- **IMEX (Implicit–Explicit) Splitting (`ImexRungeKuttaSpec`)**: Integrates $\dot{y} = f_{\text{nonstiff}}(t, y) + g_{\text{stiff}}(t, y)$ by treating advection/nonlinear terms explicitly (5th-order WENO) and stiff diffusion/reaction terms implicitly (L-stable ESDIRK). Built-in pairs: `ARK3(2)4L[2]SA` (Kennedy–Carpenter, 3rd order, 4 stages), `ARK4(3)6L[2]SA` (4th order, 6 stages), `IMEX-SSP3(4,3,3)` (strong-stability-preserving, for hyperbolic limiters). Order conditions couple both tableaux (coupling conditions up to order `p`), so the two `ButcherTableau` values in `ImexRungeKuttaSpec` must be a matched pair; unmatched pairs reduce the order to 1 and are rejected by `ImexRungeKuttaSpec::validate()` with `ERR_DIFF_EQ_UNSUPPORTED_METHOD`.

```vetra
@error_band("E12100..E12119")
$enum: DiffEqError : u16 {
    ERR_DIFF_EQ_STEP_SIZE_UNDERFLOW_MIN_H          = 12100,   # legacy StepSizeUnderflowMinH
    ERR_DIFF_EQ_STIFF_NEWTON_DIVERGENCE            = 12101,   # legacy StiffNewtonDivergence
    ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE              = 12102,   # legacy DaeIndexExceedsOne
    ERR_DIFF_EQ_CFL_HYPERBOLIC_INSTABILITY         = 12103,   # legacy CflHyperbolicInstability
    ERR_DIFF_EQ_BOUNDARY_VALUE_SINGULAR_JACOBIAN   = 12104,   # legacy BoundaryValueSingularJacobian
    ERR_DIFF_EQ_INVALID_SPAN_OR_TOLERANCE          = 12105,   # t_span non-finite, atol/rtol invalid
    ERR_DIFF_EQ_NONFINITE_RHS                      = 12106,   # rhs returned NaN/inf and h could not be reduced
    ERR_DIFF_EQ_BVP_MESH_EXHAUSTED                 = 12107,   # BvpOptions.max_nodes reached without meeting tol
    ERR_DIFF_EQ_INCONSISTENT_INITIAL_CONDITIONS    = 12108,   # DAE y0/yp0 violate the algebraic constraints
    ERR_DIFF_EQ_EVENT_ROOT_FAILED                  = 12109,   # event bracket found but BrentQ did not converge
    ERR_DIFF_EQ_DELAY_NONPOSITIVE                  = 12110,   # DDE lag <= 0 (use ODE) or history undefined
    ERR_DIFF_EQ_DIM_MISMATCH                       = 12111,   # y0/mass/jac/sparsity dimensions disagree
    ERR_DIFF_EQ_UNSUPPORTED_METHOD                 = 12112,   # method not valid for the problem class (e.g. symplectic on non-separable H)
    ERR_DIFF_EQ_SDE_NOISE_DIM                      = 12113,   # diffusion matrix shape incompatible with noise kind
    ERR_DIFF_EQ_SPARSE_JACOBIAN_PATTERN            = 12114,   # sparsity pattern missing a true nonzero (detected by probe)
    ERR_DIFF_EQ_CANCELLED                          = 12115    # CancelToken fired in an *_async solve
}

$struct: ButcherTableau {
    u32 stages_s;
    u32 order_p;
    u32 embedded_order_p_hat;
    Mat[float64] a_matrix;
    Vec[float64] b_weights;
    Vec[float64] b_hat_embedded;
    Vec[float64] c_nodes;
    bool is_fsal;
    bool is_l_stable;
}

$struct: $state_ode_ivp_uninitialized {
    u64 solver_id;
}

$struct: $state_ode_explicit_rk_stepping {
    float64 t_current;
    float64 dt_step;
    float64 local_error_ratio;
    u32 stiffness_counter;
}

$struct: $state_ode_stiff_bdf_newton {
    u32 bdf_order_k;
    u32 newton_iters;
    float64 lu_jacobian_age;
}

$struct: $state_ode_event_root_locating {
    u32 triggered_event_idx;
    float64 bracket_a_t;
    float64 bracket_b_t;
}

$struct: $state_ode_bvp_collocation_relax {
    u32 mesh_intervals;
    float64 max_collocation_defect;
}

$struct: $state_ode_trajectory_converged {
    u64 accepted_steps;
    u64 rejected_steps;
    float64 final_t;
}

$struct: $state_ode_step_underflow_or_blowup {
    DiffEqError error_code;
    float64 failed_t;
}

# Edge-list form (Form E, state-machines.md Section 1.6.1). Event names are payload-free signals raised by the solver loop itself.
$stmac: ($name <- "DifferentialEquationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_ode_ivp_uninitialized,
        $struct:$state_ode_explicit_rk_stepping,
        $struct:$state_ode_stiff_bdf_newton,
        $struct:$state_ode_event_root_locating,
        $struct:$state_ode_bvp_collocation_relax,
        $struct:$state_ode_trajectory_converged,
        $struct:$state_ode_step_underflow_or_blowup
    ];
    $init: $struct:$state_ode_ivp_uninitialized;

    $transition: (from: $state_ode_ivp_uninitialized,      to: $state_ode_explicit_rk_stepping,    on: initialize_rk45_or_dop853_fsal);
    $transition: (from: $state_ode_explicit_rk_stepping,   to: $state_ode_stiff_bdf_newton,        on: spectral_stiffness_threshold_exceeded);
    $transition: (from: $state_ode_explicit_rk_stepping,   to: $state_ode_event_root_locating,     on: zero_crossing_sign_change_detected);
    $transition: (from: $state_ode_event_root_locating,    to: $state_ode_explicit_rk_stepping,    on: refine_event_time_via_hermite_brentq);
    $transition: (from: $state_ode_stiff_bdf_newton,       to: $state_ode_step_underflow_or_blowup, on: step_size_below_machine_eps_or_nan);
    $transition: (from: $state_ode_stiff_bdf_newton,       to: $state_ode_trajectory_converged,    on: reach_t_end_or_terminal_event);
    $transition: (from: $state_ode_explicit_rk_stepping,   to: $state_ode_trajectory_converged,    on: reach_t_end_horizon);
    $transition: (from: $state_ode_ivp_uninitialized,      to: $state_ode_bvp_collocation_relax,   on: initialize_lobatto_iiia_bvp_mesh);
    $transition: (from: $state_ode_bvp_collocation_relax,  to: $state_ode_trajectory_converged,    on: collocation_defect_below_tolerance);
    $transition: (from: $state_ode_bvp_collocation_relax,  to: $state_ode_step_underflow_or_blowup, on: mesh_exhausted_or_singular_jacobian);
}

# Terminal states: $state_ode_trajectory_converged, $state_ode_step_underflow_or_blowup (no outgoing edge; `restart` re-enters $init).
$fn: "execute_stiff_imex_pde_pipeline"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0) -> Result[OdeResult, DiffEqError] {
    # `$mem` block places the stage buffers; N <= 4096 states stay in $tier0_cache, larger meshes spill to $tier2_dram / $tier1_vram.
    $pl: ($name <- "imex_weno5_radau"; $threading <- SISE) {
        $mem: {$size: "64 KB";};
        $stage: 1 <- $fn:"evaluate_explicit_weno5_advection"(){
            # Compute 5th-order WENO hyperbolic flux reconstruction
        };
        $stage: 2 <- $fn:"solve_implicit_radau_diffusion"(){
            # Factor sparse (M - h*gamma*J) and back-substitute stage increments
        };
    }
    $ret OdeSolver::solve_ivp(rhs_f, t_span, y0, OdeMethod::RadauIIA5, OdeTolerance::default(), []);
}
```

> **Note on the original two-stage pipeline**: the `$pl` above only declares the staging/placement structure; the numerical work of both stages is performed by the registered solver (`ImexRungeKuttaSpec` + `PdeSolver`) when a spec is attached. `execute_stiff_imex_pde_pipeline` is the zero-configuration fallback that runs `RadauIIA5` over the whole right-hand side.

## 25.2 Finite-difference, WENO5, spectral and FEM spatial discretisations

| Discretisation | Formula / basis | Order | Where used | Limiter / guard |
| :--- | :--- | :-: | :--- | :--- |
| Central FD 2nd derivative | `(u_{i+1} - 2u_i + u_{i-1}) / dx^2` | 2 | diffusion, Poisson | none; non-uniform grids use the 3-point variable stencil |
| Central FD 4th/6th order | 5- / 7-point stencils (`-1/12, 4/3, -5/2, 4/3, -1/12`) | 4 / 6 | smooth wave problems | boundary closures via one-sided stencils |
| Upwind FD advection | `(u_i - u_{i-1})/dx` for `c > 0` | 1 | diagnostics only | stable for `c dt/dx <= 1` |
| **WENO5-JS** | three 3rd-order candidate stencils with smoothness indicators `beta_k`, nonlinear weights `w_k = alpha_k / sum(alpha)`, `alpha_k = d_k / (eps + beta_k)^2`, `eps = 1e-6`, ideal weights `d = (1/10, 6/10, 3/10)` | 5 (smooth), 3 near shocks | hyperbolic fluxes, Burgers, advection | Lax–Friedrichs flux splitting; time integration by SSP-RK3 (`strong-stability-preserving`) |
| Chebyshev collocation | nodes `x_j = cos(j*pi/N)`, differentiation matrix `D_N` | spectral (`O(exp(-cN))`) | smooth elliptic problems | dealiasing 2/3 rule for nonlinear terms |
| Fourier pseudospectral | FFT derivative `ik u_hat` | spectral | periodic domains | 2/3 dealiasing |
| Galerkin FEM P1 | hat functions on triangles, stiffness `K_ij = int grad(phi_i)·grad(phi_j)`, mass `M_ij` | 2 (`L2`), 1 (`H1`) | irregular domains | element quality check (min angle) |
| Galerkin FEM P2 | quadratic Lagrange (6-node triangle) | 3 (`L2`), 2 (`H1`) | smoother solutions | same |

**CFL / stability constants** used by `compute_cfl_limit(c, nu, dx, safety)` (returns the maximal explicit `dt`): advection `dt <= dx / |c|`; explicit diffusion in `d` dimensions `dt <= dx^2 / (2 d nu)`; the combined limit is the *minimum*, multiplied by `safety` (default `0.8`). With `c = 0` or `nu = 0` the corresponding term is dropped (not `inf` arithmetic). WENO5 + SSP-RK3 has CFL number `1.0`; RK4 central-FD wave `~2.8/2 = 1.4` (`dt <= 1.4 dx / c`). Violating the limit with an explicit method raises `ERR_DIFF_EQ_CFL_HYPERBOLIC_INSTABILITY` when the growth monitor (`||u||` doubling in 10 steps) trips; implicit methods ignore it.

## 25.3 Boundary conditions

| `PdeBoundary` | Imposed | Implementation |
| :--- | :--- | :--- |
| `Dirichlet` | `u(boundary) = g` | eliminate DOF (FEM: lifting, row replacement with symmetric elimination) / overwrite ghost value |
| `Neumann` | `du/dn = g` | one-sided stencil or ghost point `u_{-1} = u_1 - 2 dx g`; FEM natural BC (boundary integral) |
| `Robin` | `a u + b du/dn = g` | combination of the above; reduces to Neumann for `a = 0` |
| `Periodic` | `u(0) = u(L)` | wrap-around indexing (cyclic stencil) or Fourier basis |
| `Outflow` | zero-gradient extrapolation | for hyperbolic problems; ghost = last interior value |

---

# 26. NUMERICAL-METHOD REFERENCE: STEP CONTROL, STABILITY, CONVERGENCE ORDERS

## 26.1 Method table

| `OdeMethod` | Order (embedded) | Stages (FSAL) | Dense-output order | Stability / class | Notes |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `EulerExplicit` | 1 | 1 | 1 (linear) | real-axis limit `-2` | fixed step only |
| `MidpointRK2` / `HeunRK2` | 2 | 2 | 2 | `-2` | fixed step |
| `RK4Classic` | 4 | 4 | 3 (Hermite) | `-2.785` | fixed step |
| `BogackiShampine23` (`RK23`) | 3 (2) | 4 (FSAL) | 3 | `-2.5` | low accuracy, cheap; scipy default for `rtol ~ 1e-3` |
| `DormandPrinceRK45` (`RK45`) | 5 (4) | 7 (FSAL, 6 effective) | 4 (Shampine) | `-3.3066` | **default** non-stiff |
| `Tsit5` | 5 (4) | 7 (FSAL) | 4 | `-3.5` | smaller error constants than DP5 |
| `Verner6` | 6 (5) | 9 | 6 | | high-accuracy non-stiff |
| `DOP853` | 8 (5,3) | 12 (+4 for dense) | 7 | `-6.1` | `rtol <= 1e-8` smooth problems |
| `AdamsBashforthMoulton` | variable 1..12 | 1 `f` eval / step (PECE) | 1..k | non-stiff, multistep | cheap per step, bad for frequent events |
| `BulirschStoerGBS` | extrapolation 2..18 | variable | Hermite | non-stiff, very high accuracy | `rtol <= 1e-12` |
| `VelocityVerlet` | 2 | 1 `grad_V` per step (FSAL) | 2 | symplectic, time-reversible | requires separable `H = T(p) + V(q)` |
| `Yoshida4` | 4 | 3 force evals (composition of 3 Verlet steps) | 4 | symplectic | coefficients below |
| `Yoshida6` / `BlanesMoan6` | 6 | 7 / 6 | 6 | symplectic | `BlanesMoan6` has the smallest error constant |
| `SymplecticEulerPQ` | 1 | 1 | 1 | symplectic | cheap, bounded energy drift only to `O(h)` |
| `GaussLegendreIRK4` / `6` | 4 / 6 | 2 / 3 (implicit) | 4 / 6 | A-stable, symplectic, `|R(∞)| = 1` (not L-stable) | any Hamiltonian (non-separable too) |
| `BDF1to5` | 1..5 variable (NDF) | multistep | 3rd-order quasi-constant interpolant | A-stable only for orders 1, 2; `A(alpha)`: order 3 `86.03 deg`, 4 `73.35 deg`, 5 `51.84 deg` | stiff default for large sparse `N` |
| `RadauIIA5` | 5 | 3 (implicit, stiffly accurate) | 3 (collocation polynomial) | A- and **L-stable** | stiff default for `rtol <= 1e-6`, small/medium `N`; handles index-1 DAE |
| `ESDIRK4` | 4 (3) | 6 | 3 | L-stable, first stage explicit | IMEX base |
| `Rodas4` / `Rodas5` | 4 (3) / 5 (4) | 6 / 8 (linearly implicit) | 3 / 4 | L-stable Rosenbrock; no Newton iteration | cheap when `J` is cheap; DAE index-1 |
| `LSODA` | Adams 1..12 / BDF 1..5, auto | variable | order-dependent | non-stiff -> stiff auto-switching | `odeint` backend, `LSODAOptions` |

Yoshida 4th-order composition: with `w1 = 1/(2 - 2^(1/3))`, `w0 = -2^(1/3)/(2 - 2^(1/3))`, the step is `S(w1 h) o S(w0 h) o S(w1 h)` where `S` is one Verlet step; equivalently drift/kick coefficients `c1 = c4 = w1/2`, `c2 = c3 = (w0 + w1)/2`, `d1 = d3 = w1`, `d2 = w0`. The negative sub-step (`w0 < 0`) is intrinsic to compositions beyond order 2.

## 26.2 Step-size control

Adaptive explicit steppers use the error estimate `err = ||(y_hi - y_lo) / (atol + rtol * max(|y_n|, |y_{n+1}|))||_rms` (`WeightedRms`). A step is accepted iff `err <= 1`. The next step uses the **PI controller** (Gustafsson/Söderlind):

`h_new = h * clamp( safety * err^(-alpha) * err_prev^(beta),  min_factor,  max_factor )`

with `alpha = 0.7 / (q + 1)`, `beta = 0.4 / (q + 1)` (`q` = lower order of the pair), `safety = 0.9`, `min_factor = 0.2`, `max_factor = 10`; after a rejection `max_factor` is forced to `1` and `err_prev` is not updated. The first step (`first_step = 0`) uses the Hairer–Nørsett–Wanner estimator: `d0 = ||y0||`, `d1 = ||f(t0, y0)||`, `h0 = d0, d1 < 1e-5 ? 1e-6 : 0.01 d0/d1`; take an explicit Euler step of size `h0`, `d2 = ||f(t0 + h0, y1) - f(t0, y0)|| / h0`; `h1 = (0.01 / max(d1, d2))^(1/(q+1))` (or `max(1e-6, h0 * 1e-3)` when both are tiny); `h = min(100 h0, h1)`. Implicit methods (`Radau`, `BDF`) additionally bound the step growth by Newton convergence (`max_factor = 1.2` if more than 3 Newton iterations were needed).

**Stiffness-ratio guidance**: explicit methods are limited by `h <= C_stab / rho(J)` (see the "real-axis limit" column); when the estimated number of steps `t_span / h_stab` exceeds `1e5` with `rho(J) * |t_span| > 1e3`, `solve_ivp` returns `StiffFallbackTriggered` and switches (if `StiffnessDetector.allow_switch_back` is false it never returns).

## 26.3 Newton and linear algebra inside implicit steps

- **Simplified Newton**: the Jacobian `J` and the LU factors of `(I - h gamma J)` (BDF) or the 3-stage real/complex-pair factorisation of `RadauIIA5` (one `N x N` real LU and one `N x N` complex LU per Jacobian refresh) are reused across steps until the Newton contraction factor exceeds `0.8` or the step size changes by more than a factor `[0.8, 1.2]` outside the reuse window. Newton tolerance for `RadauIIA5`: `max(10 * eps / rtol, min(0.03, sqrt(rtol)))`; maximal 7 iterations; divergence is declared when the iteration norm increases by more than `1/(1-theta_max)`.
- **Linear solver choice** (automatic by `JacobianSpec`): dense LU `O(N^3)` for `N <= 500`; banded LU `O(N (lband + uband)^2)` when `band` is set; sparse LU (multifrontal) with `sparsity`; matrix-free **Newton–Krylov (GMRES(30) + ILU(0))** when `N > 5000` and only `J*v` products are available (computed by the AD directional derivative `JacobianSource::ForwardAD`, one `f` cost per matvec).
- **DAE index 1**: `M y' = f(t, y)` with singular `M` is handled by `RadauIIA5`, `Rodas4/5` and `BDF`; index detection uses the rank of the `(M - h gamma J)` pencil. Index `>= 2` (pendulum in Cartesian coordinates with the position constraint) is rejected with `ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE`; reduce the index by differentiating the constraint (Baumgarte stabilisation or a projection step are the standard remedies) before calling.

## 26.4 Event location

For each accepted step `[t_n, t_{n+1}]` the sign of every `event_fn(t, y)` is compared at the endpoints; on a sign change in the requested `direction` the solver finds the root with `BrentQ` on the **dense-output interpolant** (so no additional `rhs` evaluation is needed), to a time tolerance of `4 eps * max(|t|, 1)`. Several events in one step are ordered by `t`. A `is_terminal` event truncates `OdeResult` at the event point and sets `success`. Grazing contacts (`g` touching zero without a sign change) are not detected (same limitation as `scipy.integrate.solve_ivp`); use a smaller `max_step` or an event on `g'`.

## 26.5 BVP collocation (`solve_bvp`) algorithm

The default is the 4th-order **Lobatto IIIA** 3-point collocation (the algorithm of MATLAB `bvp4c` / `scipy.integrate.solve_bvp`) on a mesh `x_0 < ... < x_m`, giving a C1 cubic-spline solution. The nonlinear collocation system (size `n(m+1) + k`, `k` unknown parameters) is solved by a damped Newton method with a sparse (block-bordered) Jacobian. The residual-control rule is the relative collocation residual `r_i = ||y' - f(x, y)|| / (1 + ||f||)` in `L2` over each interval. **Mesh refinement**: an interval with `tol < r_i <= 100 tol` gets **one** new node, with `r_i > 100 tol` gets **two** nodes (trisection); the iteration stops when all `r_i <= tol` (`Converged`), or `m` would exceed `max_nodes` (`ERR_DIFF_EQ_BVP_MESH_EXHAUSTED`, status `BudgetExhausted`), or the Jacobian is singular (`ERR_DIFF_EQ_BOUNDARY_VALUE_SINGULAR_JACOBIAN`). Singular terms `y' = S y / x + f` at `x = a` use `singular_term_S`. `Bvp5c` uses 5th-order Lobatto with the same refinement. `MultipleShooting` integrates IVPs on `K` sub-intervals (each with `RadauIIA5` or `DOP853`) and solves the matching conditions with `PowellHybridTrustRegion` ([roots-optimize Section 1](std-advanced-math-library.md)); it is the fallback for problems whose collocation Newton does not converge from the given `y_guess`. Continuation in a parameter (`lambda`) uses `RootFinderND::track_homotopy`.

## 26.6 Sturm–Liouville eigenproblems

For `-(p y')' + q y = lambda w y` on `[a, b]` with separated boundary conditions, `solve_sturm_liouville` (a) discretises with Chebyshev collocation (`N = 64` to `256`), producing a generalised matrix eigenproblem solved by `QZ`; (b) refines the lowest `num_modes` eigenvalues by shooting with Prüfer variables (the number of zeros of the eigenfunction identifies the mode index, guaranteeing none is skipped); eigenvalues are returned ascending, `lambda_0 < lambda_1 < ...`, eigenfunctions are normalised in the `w`-weighted `L2` norm. Asymptotics (`lambda_n ~ (n pi / integral sqrt(w/p) dx)^2`) are used as a consistency check, failing with `ERR_DIFF_EQ_UNSUPPORTED_METHOD` for singular endpoint problems (use the Legendre/Bessel special-case helpers in [`std-advanced-math-library.md`](std-advanced-math-library.md)).

## 26.7 Delay differential equations

`solve_dde` uses the **method of steps**: on each lag interval the DDE reduces to an ODE with the previously computed dense output providing `y(t - tau_j)`. Requirements and rules: every lag must be `> 0` (`ERR_DIFF_EQ_DELAY_NONPOSITIVE` otherwise); a **discontinuity tree** is propagated (a derivative jump at `t0` reappears at `t0 + tau_j`, `t0 + 2 tau_j`, ... with the order increasing by one at each level), and the integrator is forced to place a mesh point on every tracked breaking point up to order `p + 1`, otherwise the local-error estimate is polluted and the step size collapses. Vanishing delays (`tau(t, y) -> 0`, neutral or state-dependent) are detected and reported through `StepSizeUnderflow`. History is the callable `history_phi(t)` for `t <= t_span[0]`.

## 26.8 Stochastic differential equations

`dX = a(t, X) dt + B(t, X) dW`. Convergence (`h` = step, strong = `E|X_T - X_h|` order, weak = error in `E[phi(X_T)]`):

| `SdeScheme` | Strong order | Weak order | Noise kinds supported | Extra cost / needs |
| :--- | :-: | :-: | :--- | :--- |
| `EulerMaruyama` | 0.5 | 1.0 | all | one `a`, one `B` per step |
| `Milstein` | 1.0 | 1.0 | `Diagonal`, `Additive`, `Commutative` (no Lévy area) | needs `dB/dX` (AD via `Dual64`) |
| `StochasticHeun` | 1.0 (Stratonovich, additive: 1.0) | 1.0 | Stratonovich form | predictor-corrector, 2 `a`,`B` evals |
| `SRA1` | 1.5 (additive noise) | 2.0 | `Additive` | Rößler stochastic RK |
| `SRI1` | 1.0 (general), 1.5 (commutative) | 2.0 | `Diagonal`, `Commutative` | Rößler stochastic RK |
| `DriftImplicitTheta` | 0.5 | 1.0 | stiff drift | Newton solve of the drift term per step |

**Itô vs Stratonovich**: `solve_sde(form <- Stratonovich)` converts to Itô internally by the drift correction `a_Ito_i = a_i + 0.5 * sum_{j,k} B_{kj} dB_{ij}/dX_k`, so `Ito` and `Stratonovich` runs of the same drift/diffusion pair differ by exactly that term. **Reproducible Brownian paths**: `BrownianPath::new(seed, dim)` is a *Virtual Brownian Tree* (Lévy bisection with a counter-based `Philox4x32_10` generator keyed by interval), so `W(t)` is a deterministic function of `(seed, t)` independent of the step sequence; it allows adaptive and rejected steps without re-drawing noise (required for consistent strong convergence) and bit-identical ensembles across CPU/GPU. `solve_sde_ensemble` evaluates `paths` independent paths on the `$worker_pool` (path `i` uses stream `(seed, i)`), returns `SdeEnsemble { mean, variance, sample_paths }` and supports antithetic pairing. Noise dimension mismatch -> `ERR_DIFF_EQ_SDE_NOISE_DIM`.

---

# 27. COMPLETE API REFERENCE ADDENDUM — STRUCT DEFINITIONS, ERROR SEMANTICS & BENCHMARKS

## 27.1 Referenced Structs & Solver Configuration (`OdeTolerance`, `StiffnessDetector`, `ImexRungeKuttaSpec`, `FemMesh2D`)

`OdeTolerance` replaces the diffeq-local `SolverTolerance` of earlier drafts: the package-wide `SolverTolerance` (`abs_tol`, `rel_tol`, `max_iters`, ...) is defined in the umbrella file ([Section 2](std-advanced-math-library.md)) and the two field sets are not compatible. `OdeTolerance::from(&SolverTolerance)` maps `abs_tol -> atol`, `rel_tol -> rtol`, `max_evals / 8 -> max_steps`.

```vetra
$struct: OdeTolerance {
    float64 rtol;                  # Relative tolerance (default: 1e-6)
    float64 atol;                  # Absolute tolerance (default: 1e-9)
    float64 first_step;            # 0.0 = automatic Hairer-Norsett-Wanner initial step estimator
    float64 max_step;              # inf = unbounded
    float64 min_step;              # default: 16.0 * machine_eps
    u64 max_steps;                 # hard step budget (default: 1_000_000)
    $arr[float64] atol_vec;        # optional per-component atol (empty = scalar atol)
    Reproducibility repro;         # umbrella Section 2; default BitExact
    $mtd: "default"() -> OdeTolerance;
    $mtd: "from"(&SolverTolerance t) -> OdeTolerance;
    $mtd: "validate"() -> Result[$void, DiffEqError];   # rtol >= 4 eps (clamped), atol >= 0, max_step >= min_step
}

$struct: StiffnessDetector {
    float64 spectral_radius_limit; # Hairer dominant-eigenvalue * h threshold (default: 3.3 for RK45)
    u32 consecutive_hits;          # steps above threshold before switching to RadauIIA5/BDF (default: 15)
    bool allow_switch_back;        # LSODA-style return to Adams/RK when stiffness subsides
}

$struct: ImexRungeKuttaSpec {
    ButcherTableau explicit_tableau;
    ButcherTableau implicit_tableau;
    bool stiffly_accurate;
    $mtd: "validate"() -> Result[$void, DiffEqError];  # coupling order conditions
    $mtd: "ark3_2_4l"() -> ImexRungeKuttaSpec;
    $mtd: "ark4_3_6l"() -> ImexRungeKuttaSpec;
}

$enum: FemOrder { P1, P2 }

$struct: FemMesh2D {
    $arr[Arr[float64:2]] vertices;
    $arr[Arr[u32:3]] triangles;
    $arr[u32] dirichlet_nodes;
    $arr[u32] neumann_edges;
}

$struct: LSODAOptions {
    u32 max_adams_order;           # up to 12
    u32 max_bdf_order;             # up to 5
    StiffnessDetector detector;
}

$struct: SdeEnsemble { $arr[float64] times; $arr[$arr[float64]] mean; $arr[$arr[float64]] variance; $arr[$arr[$arr[float64]]] sample_paths; u32 paths; }
$cls: "BrownianPath" {
    $mtd: "new"(u64 seed, u32 dim) -> BrownianPath;
    $mtd: "increment"(float64 t0, float64 t1) -> $arr[float64];   # W(t1) - W(t0), deterministic in (seed, t0, t1)
}
```

## 27.2 Execution class, complexity, memory of each entry point

| Entry point | Exec class | Complexity | Workspace / tier |
| :--- | :--- | :--- | :--- |
| `solve_ivp` explicit | `COMPUTE`; `solve_ivp_async` = `ASYNC` | `O(s N)` per step (`s` = stages) | stage matrix `s x N` in `$tier0_cache` for `s N <= 32 KiB`, else `$tier2_dram` |
| `solve_ivp` stiff | same | `O(N^3)` dense LU per refresh, `O(nnz)` sparse, `O(k N)` GMRES | `J`, LU, preconditioner in `$tier2_dram` (`$tier3_cxl` for `N > 10^5` with dense bands) |
| `solve_dae_mass_matrix` | same | as stiff + one `N x N` rank test per refresh | same |
| `solve_symplectic_hamiltonian` | `COMPUTE` | `O(stages * N)` per step, zero allocation per step | `$tier0_cache` |
| `solve_bvp` | same | `O(m n^3)` block-bordered solve per Newton iteration | mesh arrays, spline coefficients `$tier2_dram` |
| `solve_dde` | same | ODE cost + `O(lags * log steps)` dense-output lookups | history ring (dense output) bounded by `max(lags) / h` |
| `solve_sde` / `solve_sde_ensemble` | `COMPUTE` / `ASYNC` (ensemble) | `O(steps * N * m_noise)` per path | path state `$tier0_cache`; ensembles on `$worker_pool` |
| `PdeSolver::solve_poisson_2d` (spectral) | `COMPUTE` | `O(nx ny log(nx ny))` via [`$std::transforms`](std-transforms-library.md) | grids `$tier2_dram`, GPU `$tier1_vram` when `feature gpu_accel` |
| `PdeSolver::fem_poisson` | `COMPUTE` (assembly parallel via `$worker_pool`) | assembly `O(n_elements)`, sparse CG with AMG preconditioner `O(n)` | CSR `$tier2_dram` |

## 27.3 Edge Cases, Error Semantics & Complexity

| Failure / Edge Case | Behaviour / `DiffEqError` | Notes |
| :--- | :--- | :--- |
| `t_span[0] == t_span[1]` | Immediate `OdeResult` with 1 point `(t0, y0)` | Matches `scipy.integrate.solve_ivp` |
| `t_span[1] < t_span[0]` | Backward integration (`dt < 0`) | Supported by all explicit, symplectic, and BDF/Radau solvers |
| `t_span` or `y0` contains NaN/inf | `ERR_DIFF_EQ_INVALID_SPAN_OR_TOLERANCE` | validated before the first rhs call |
| Step size `|h| < min_step` or `NaN` in RHS | `DiffEqError::ERR_DIFF_EQ_STEP_SIZE_UNDERFLOW_MIN_H` (or `..._NONFINITE_RHS` when rhs returns non-finite) | Halts via `$state_ode_step_underflow_or_blowup` |
| Newton fails to converge after `max_iters` | `DiffEqError::ERR_DIFF_EQ_STIFF_NEWTON_DIVERGENCE` | Halves `h` up to 8 times before failing |
| Index >= 2 DAE passed to `solve_dae_mass_matrix` | `DiffEqError::ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE` | Detected via singular `(M - h*gamma*J)` pencil |
| Inconsistent DAE initial values | `ERR_DIFF_EQ_INCONSISTENT_INITIAL_CONDITIONS` | call `consistent_initial_conditions` first |
| Explicit hyperbolic PDE violates CFL | `DiffEqError::ERR_DIFF_EQ_CFL_HYPERBOLIC_INSTABILITY` | Guarded by `compute_cfl_limit` |
| Singular BVP collocation Jacobian | `DiffEqError::ERR_DIFF_EQ_BOUNDARY_VALUE_SINGULAR_JACOBIAN` | Suggests better initial `y_guess` or continuation |
| BVP mesh needs more than `max_nodes` | `ERR_DIFF_EQ_BVP_MESH_EXHAUSTED` (status `BudgetExhausted`) | increase `max_nodes` or relax `tol` |
| DDE lag `<= 0` | `ERR_DIFF_EQ_DELAY_NONPOSITIVE` | use `solve_ivp` for lag-free problems |
| Event bracket without convergence | `ERR_DIFF_EQ_EVENT_ROOT_FAILED` | non-smooth `event_fn`; use `max_step` |
| Symplectic method on non-separable `H` | `ERR_DIFF_EQ_UNSUPPORTED_METHOD` | use `GaussLegendreIRK4/6` |
| `*_async` cancelled | `ERR_DIFF_EQ_CANCELLED` (data: status `Cancelled`) | |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DiffEqError` -> `@error_band("E12100..E12119")` (16 of 20 codes used). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Complexity & Scaling**:
  - Explicit RK (`RK45`, `DOP853`): `O(s * N)` per step (`s = 6` or `12` stages, `N` = state dimension).
  - Stiff `BDF` / `RadauIIA5`: `O(N^3)` dense LU per Jacobian refresh, or `O(nnz)` with `jac_sparsity` + sparse LU / GMRES Krylov.
  - Spectral Chebyshev-FFT Poisson 2D: `O(nx * ny * log(nx * ny))` using [`$std::transforms`](std-transforms-library.md).
- **Thread-Safety & Memory Ownership**: `OdeSolver` and `PdeSolver` methods are reentrant and `$sync`-safe; each invocation allocates its workspace and `OdeResult` dense Hermite segments in `$vmem.$tier0_cache` / `$tier2_dram` and frees temporary stage buffers on return. Parallel parameter sweeps can run across `$worker_pool` lanes with zero shared mutable state. SDE integration uses `Philox4x32_10` / `Xoshiro256StarStar` seeded deterministically via `seed` (Section 3.8). `OdeResult` owns its arrays; `sol` (dense output) owns its coefficient segments and may outlive the solver.
- **Determinism**: with `Reproducibility::BitExact` the step sequence, Newton iteration counts and results are bit-identical on x86-64 and ARM64 (fixed reduction order in norms and LU updates, FMA contraction disabled between statements).

## 27.4 Testing & Benchmark Guidance

```vetra
$test: "advmath_diffeq_rk45_and_symplectic_smoke" {
    # Harmonic oscillator y'' = -y, y(0)=1, y'(0)=0 -> y(2*pi) == 1
    $var: auto lam_3 <- $lambda(float64 t, &$arr[float64] y): [y[1], -y[0]];
    $var: OdeResult res <- OdeSolver::solve_ivp(
        lam_3,
        [0.0, 6.283185307179586], [1.0, 0.0], OdeMethod::DOP853
    ).unwrap();
    $var: $arr[float64] y_end <- res.y[res.y.len() - 1];
    assert_true(abs(y_end[0] - 1.0) < 1e-7);
    assert_true(abs(y_end[1]) < 1e-7);
}

$test: "advmath_diffeq_event_bouncing_ball" {
    # y'' = -9.81, bounce detection by event y == 0 falling, terminal after first hit: t* = sqrt(2 h / g)
    $var: auto lam_4 <- $lambda(float64 t, &$arr[float64] y): y[0];
    $var: ZeroCrossingEvent ground <- ZeroCrossingEvent {
        name <- "ground", event_fn <- lam_4,
        direction <- -1, is_terminal <- true, count <- 1u
    };
    $var: auto lam_5 <- $lambda(float64 t, &$arr[float64] y): [y[1], -9.81];
    $var: OdeResult r <- OdeSolver::solve_ivp(
        lam_5,
        [0.0, 10.0], [10.0, 0.0], OdeMethod::DormandPrinceRK45, OdeTolerance { rtol <- 1e-10, atol <- 1e-12 }, [ground]
    ).unwrap();
    assert_true(abs(r.event_t[0][0] - 1.4278431229270645) < 1e-8);   # sqrt(2*10/9.81)
}

$test: "advmath_diffeq_symplectic_energy_bound" {
    # pendulum H = p^2/2 - cos(q): Yoshida4, h = 0.05, 10^5 steps -> |dH| stays O(h^4), no secular drift
    $var: auto lam_6 <- $lambda(&$arr[float64] p): [p[0]];
    $var: auto lam_7 <- $lambda(&$arr[float64] q): [sin(q[0])];
    $var: OdeResult r <- OdeSolver::solve_symplectic_hamiltonian(
        lam_6,
        lam_7,
        [1.0], [0.0], [0.0, 5000.0], 0.05, OdeMethod::Yoshida4
    ).unwrap();
    $var: float64 h0 <- -cos(1.0);       # p0 = 0, q0 = 1
    $var: float64 worst <- 0.0;
    for (i in 0..r.t.len()) {
        $var: float64 e <- 0.5 * r.y[i][1] * r.y[i][1] - cos(r.y[i][0]);
        worst <- max(worst, abs(e - h0));
    }
    assert_true(worst < 1e-6);
}

$test: "advmath_diffeq_dae_index2_rejected" {
    $var: Result[OdeResult, DiffEqError] r <- OdeSolver::solve_dae_mass_matrix(singular_mass_index2, pendulum_cartesian_rhs, [0.0, 1.0], [1.0, 0.0, 0.0, 0.0, 0.0], [0.0; 5]);
    assert_eq(r.unwrap_err(), DiffEqError::ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE);
}

$bench: "robertson_bdf_vs_radau"(iterations: 200, warmup: 10) {
    # Robertson stiff chemical kinetics on [0, 1e5]; record nfev, njev, nlu and wall time for BDF1to5 vs RadauIIA5
    black_box(OdeSolver::solve_ivp(robertson_rhs, [0.0, 1e5], [1.0, 0.0, 0.0], OdeMethod::BDF1to5).unwrap());
    black_box(OdeSolver::solve_ivp(robertson_rhs, [0.0, 1e5], [1.0, 0.0, 0.0], OdeMethod::RadauIIA5).unwrap());
}
```

- **Benchmark**: measure `solve_ivp` on Robertson stiff chemical kinetics (`[0, 1e5]`) comparing `BDF1to5` vs `RadauIIA5` with `nfev`, `njev`, `nlu`, and wall-clock time via [`$std::profiler`](../core/std-profiler-library.md). Reference expectations (scipy 1.x on the same problem, `rtol = 1e-6`): `BDF` ~ 0.6-1.0k `nfev`, `Radau` ~ 0.3-0.5k `nfev` with ~0.1k LU; Vetra targets are `<= 1.0x` of these counts (identical algorithms) and wall time `<= 0.5x` of CPython+NumPy because the RHS is compiled.

---

# 28. END-TO-END WORKED EXAMPLES

```vetra
$import: {
    OdeSolver, OdeMethod, OdeResult, OdeTolerance, ZeroCrossingEvent, PdeSolver, PdeDiscretize, BvpResult, BvpOptions
} $from "$std::advmath::diff_eq";

$fn: "entry_diffeq_demo"() -> i32 {
    # 1. Van der Pol oscillator (mu = 10.0) solved with Dormand-Prince DOP853
    $var: OdeResult vdp <- OdeSolver::solve_ivp(
        |float64 t, &$arr[float64] y| -> $arr[float64] {
            $ret [y[1], 10.0 * (1.0 - y[0] * y[0]) * y[1] - y[0]];
        },
        [0.0, 20.0], [2.0, 0.0], OdeMethod::DOP853
    ).unwrap();

    # 2. 2D Spectral Chebyshev-FFT Poisson solver on [-1, 1]^2
    $var: auto lam_8 <- $lambda(float64 x, float64 y): -2.0 * 3.141592653589793 * 3.141592653589793 * sin(3.141592653589793 * x) * sin(3.141592653589793 * y);
    $var: Mat[float64] u_poisson <- PdeSolver::solve_poisson_2d(
        lam_8,
        [-1.0, 1.0], [-1.0, 1.0], 32u, 32u, PdeDiscretize::SpectralChebyshevFFT
    ).unwrap();
    $ret 0;
}
```

## 28.1 Lorenz attractor with a Poincare-section event and dense output
```vetra
$fn: "lorenz_section"() -> Result[OdeResult, DiffEqError] {
    $var: float64 sigma <- 10.0; $var: float64 rho <- 28.0; $var: float64 beta <- 8.0 / 3.0;
    $var: auto lam_9 <- $lambda(float64 t, &$arr[float64] y): y[2] - (28.0 - 1.0);
    $var: ZeroCrossingEvent section <- ZeroCrossingEvent {
        name <- "z_eq_rho_minus_1", event_fn <- lam_9,
        direction <- 1, is_terminal <- false, count <- 1u
    };
    $var: auto lam_10 <- $lambda(float64 t, &$arr[float64] y): [sigma * (y[1] - y[0]), y[0] * (rho - y[2]) - y[1], y[0] * y[1] - beta * y[2]];
    $ret OdeSolver::solve_ivp(
        lam_10,
        [0.0, 200.0], [1.0, 1.0, 1.0], OdeMethod::DOP853, OdeTolerance { rtol <- 1e-10, atol <- 1e-12 }, [section], None, true
    );
    # r.event_t[0] holds ~ 400 crossings; chaotic: trajectories at t = 200 depend on rtol beyond ~10 digits, the *event statistics* do not.
}
```

## 28.2 Boundary-value problem: Bratu equation (two solutions, continuation from a guess)
```vetra
$fn: "bratu_lower_branch"() -> Result[BvpResult, DiffEqError] {
    # y'' + exp(y) = 0, y(0) = y(1) = 0. Lower branch y(1/2) ~ 0.1411; upper branch y(1/2) ~ 4.4 (needs a large guess).
    $var: $arr[float64] x <- linspace(0.0, 1.0, 11u);
    $var: auto lam_1 <- $lambda(float64 xi): [0.0, 0.0];
    $var: $arr[$arr[float64]] y_guess <- x.map(lam_1);   # y = [u, u']
    $var: auto lam_11 <- $lambda(float64 xi, &$arr[float64] y): [y[1], -exp(y[0])];
    $var: auto lam_12 <- $lambda(&$arr[float64] ya, &$arr[float64] yb): [ya[0], yb[0]];
    $var: BvpResult sol <- OdeSolver::solve_bvp(
        lam_11,
        lam_12,
        &x, &y_guess, OdeTolerance { rtol <- 1e-8, atol <- 1e-10 }, BvpOptions { max_nodes <- 2000u }
    )?;
    assert_true(sol.converged && abs(sol.sol.unwrap().eval(0.5)[0] - 0.1411) < 2e-3);
    $ret Ok(sol);
}
```

## 28.3 Method of lines: heat equation with analytic check, and a stochastic ensemble
```vetra
$fn: "heat_and_gbm"() -> Result[(float64, float64), DiffEqError] {
    # u_t = nu u_xx on (0, 1), u(0,t) = u(1,t) = 0, u(x,0) = sin(pi x): u(x,t) = exp(-nu pi^2 t) sin(pi x)
    $var: $arr[float64] xg <- linspace(0.0, 1.0, 101u);
    $var: auto lam_2 <- $lambda(float64 x): sin(3.141592653589793 * x);
    $var: $arr[float64] u0 <- xg.map(lam_2);
    $var: OdeResult heat <- PdeSolver::solve_heat_1d(0.1, &xg, &u0, [0.0, 1.0], 0.5)?;
    $var: float64 centre <- heat.y[heat.y.len() - 1][50];
    $var: float64 exact <- exp(-0.1 * 3.141592653589793 * 3.141592653589793);
    assert_true(abs(centre - exact) < 5e-5);                         # 2nd order in dx (1e-4) and in dt

    # Geometric Brownian motion dS = mu S dt + sigma S dW, E[S_T] = S0 exp(mu T): Monte-Carlo with 20_000 Milstein paths
    $var: auto lam_13 <- $lambda(float64 t, &$arr[float64] s): [0.05 * s[0]];
    $var: auto lam_14 <- $lambda(float64 t, &$arr[float64] s): Mat::from_rows([[0.2 * s[0]]]);
    $var: SdeEnsemble ens <- ($await OdeSolver::solve_sde_ensemble(
        lam_13,
        lam_14,
        [0.0, 1.0], [100.0], 1.0 / 252.0, 20_000u, 42u, SdeScheme::Milstein
    ))?;
    $var: float64 mc_mean <- ens.mean[ens.mean.len() - 1][0];
    $ret Ok((centre, mc_mean));      # mc_mean within ~0.5 (3 sigma of the MC error) of 105.127
}
```

## 28.4 Delay differential equation (Hutchinson/Wright) with propagated discontinuities
```vetra
$fn: "hutchinson_dde"() -> Result[OdeResult, DiffEqError] {
    # y'(t) = r y(t) (1 - y(t - tau)), r = 1.8, tau = 1, history phi(t) = 0.5 (t <= 0): limit cycle for r tau > pi/2
    $var: auto lam_15 <- $lambda(float64 t, &$arr[float64] y, &$arr[$arr[float64]] yl): [1.8 * y[0] * (1.0 - yl[0][0])];
    $var: auto lam_16 <- $lambda(float64 t): [0.5];
    $ret OdeSolver::solve_dde(
        lam_15,
        &[1.0], lam_16, [0.0, 60.0], OdeTolerance { rtol <- 1e-8, atol <- 1e-10 }
    );
}
```

---

# 29. MIGRATION TABLE (C / C++ / Java / Python / Rust -> VETRA)

| Capability | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Explicit adaptive RK | GSL `gsl_odeiv2_step_rkf45/rk8pd` | Boost.Odeint `runge_kutta_dopri5` + `controlled/dense_output` | Commons Math `DormandPrince54/853Integrator` | `scipy.integrate.solve_ivp(method="RK45"/"DOP853")` | `ode_solvers::Dopri5/Dop853`, `diffsol` | `OdeMethod::DormandPrinceRK45`/`DOP853` |
| Stiff / implicit | SUNDIALS CVODE (BDF), GSL `msbdf` | Boost.Odeint `rosenbrock4` | Commons Math (none), `ode4j` | `solve_ivp("BDF"/"Radau")`, `LSODA` | `diffsol` BDF/SDIRK | `BDF1to5`, `RadauIIA5`, `Rodas4/5`, `LSODA` |
| Symplectic | none (hand written) | Boost.Odeint `symplectic_rkn_sb3a_mclachlan` | none | none (`scipy`), `sympy` mechanics | `ode_solvers` (no), `dyn` | `VelocityVerlet`, `Yoshida4/6`, `BlanesMoan6`, `GaussLegendreIRK` |
| DAE | SUNDIALS IDA | none | none | `scikits.odes`, `scipy` (index-1 via `Radau` mass) | `diffsol` mass matrix | `solve_dae_mass_matrix`, `consistent_initial_conditions` |
| Events | GSL has none; CVODE rootfinding | Boost.Odeint observers | `EventHandler` | `events=[g]` with `terminal`, `direction` | `ode_solvers` events | `ZeroCrossingEvent { direction, is_terminal, count }` |
| Dense output | CVODE `CVodeGetDky` | `dense_output_runge_kutta` | `StepInterpolator` | `sol=` / `dense_output=True` | `ode_solvers` dense out | `OdeSolution`, `DenseOutput` |
| BVP | none | none | none | `solve_bvp`, MATLAB `bvp4c` | `bvp` crates (immature) | `solve_bvp` (Lobatto IIIA), `MultipleShooting` |
| PDE (MOL/FEM) | FEniCS/deal.II (C++) | FEniCS, deal.II | Gridap, JFEM | `py-pde`, FEniCS, `findiff` | `fenris`, `pde-rs` | `PdeSolver`, `FemMesh2D`, `PdeDiscretize` |
| SDE | none | `SDE` (Boost.Odeint stochastic) | none | `sdeint`, `torchsde`, `diffrax` | `stochastic-rs`, `diffsol` | `solve_sde`, `solve_sde_ensemble`, `BrownianPath` |
| Cancellation | none | `std::stop_token` | `Thread.interrupt` | `KeyboardInterrupt` | `AtomicBool` | `CancelToken` + `*_async` |
| Array layout of solution | row-major `y[i][n]` | `std::vector<state>` | `double[][]` | `y.shape = (n, nt)` (column per time) | `Vec<Vec<f64>>` time-major | `y[i_t][component]` (time-major; the transpose of scipy) |

Not provided: `scipy.integrate.ode` (legacy VODE/ZVODE/DOPRI5 class interface, superseded by `OdeSolver` + `OdeStepper`); `scipy.integrate.complex_ode` (complex-valued states are integrated by splitting into real and imaginary parts: the solvers are `float64`-state only in 1.0); Python-callable `jac=` arguments are the typed `JacobianSpec`.

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ode_classify`, `ode_solve_symbolic` | ode | class/solution | `Unsolvable` | `ode_solve_numeric` | [ode](../../adv-math-calc/calculus/differential-equations/ode/ode.md) |
| `pde_classify`, `pde_solve_separable` | pde, bc | solution | `NotSeparable` | finite difference | [pde](../../adv-math-calc/calculus/differential-equations/pde/pde.md) |

# 30. STANDARD DISCRETE CALCULUS LIBRARY ($std::advmath::discrete_calculus)

- **NOTE**: host for `adv-math-calc/discrete/calculus/*`; module `advmath_discrete_calculus.vtra`. `COMPUTE`, snake_case; errors `MathError` (numbers PENDING in `E12000`..`E12999`). Complements [`std-advanced-math-library.md`](std-advanced-math-library.md) and [`std-numerics-library.md`](std-numerics-library.md).

| method | inputs | outputs | errors | fallback | catalog dir |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `diff_forward`, `diff_backward`, `diff_central`, `fd_weights` (Fornberg) | samples, grid, order | stencil/values | `GridTooShort`, `NonMonotoneGrid` | lower order | `finite-differences` |
| `antidifference`, `sum_closed_form`, `gosper_sum` | term | closed form | `NotSummable` | numeric sum, Euler-Maclaurin | `discrete-sums` |
| `recurrence_solve`, `map_fixed_points`, `schur_jury_stable` | coefficients | solution/verdict | `Singular` | iterate | `difference-equations` |
| `lattice_pde_step`, `von_neumann_stable` | scheme | field/verdict | `CflViolated` | smaller step | `partial-difference-equations` |
| `dec_grad`, `dec_div`, `dec_curl`, `hodge_star`, `cotan_laplacian` | mesh/graph | cochains | `NotManifold` | combinatorial Laplacian | `discrete-vector-calculus` |
| `q_derivative`, `q_integral`, `timescale_delta` | f, q/mu | value | `QOutOfRange` | q->1 limit | `q-time-scale` |
| `symplectic_step`, `discrete_euler_lagrange` | action | trajectory | `NonConvergent` | implicit solve | `discrete-variational` |
| `asymptotic_of`, `stolz_cesaro`, `saddle_point_coeff` | sequence | expansion | `NoAsymptotic` | numeric extrapolation | `discrete-asymptotics` |

# 31. STANDARD DISCRETE MATH LIBRARY ($std::advmath::discrete_math)

- **NOTE**: signature-level host for `adv-math-calc/discrete/math/*` ([`DISCRETE-INDEX.md`](../../adv-math-calc/discrete/DISCRETE-INDEX.md)); module `advmath_discrete_math.vtra`. snake_case identifiers; all `COMPUTE` on caller buffers; errors `MathError` in `E12000`..`E12999` slice (PENDING exact numbers); big values via `$std::numerics` bigint. Rule lookup via tree containers; every method has an exact path and a `*_approx`/fallback where noted.

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `gcd_ext`, `mod_inverse`, `crt_solve` | ints/moduli | `Result[(g,x,y)]` | `NotCoprime`, `ZeroModulus` | none | `number-theory` |
| `is_prime`, `factorize`, `euler_phi`, `mobius`, `jacobi` | `bigint` | bool/factors/int | `Overflow` | probabilistic test above bound | `number-theory` |
| `bool_simplify`, `walsh_spectrum`, `anf_of` | truth table | minimal form/spectrum | `TooManyVars` | heuristic minimiser | `boolean-algebra` |
| `sat_solve`, `proof_check` | CNF / proof term | model / verdict | `Unsat`, `Timeout` | incomplete search | `logic-proofs` |
| `relation_closure`, `partial_order_info` | relation | closure/Hasse | `NotRelation` | none | `sets-relations-functions` |
| `dfa_minimize`, `nfa_to_dfa`, `regex_to_nfa`, `cfg_parse` | automaton/grammar | automaton/tree | `StateLimit` | lazy subset | `automata-languages` |
| `rs_encode`, `rs_decode`, `bch_decode`, `hamming_code` | symbols | codeword | `Uncorrectable` | erasure-only | `coding-crypto` |
| `master_theorem`, `big_o_of` | recurrence | bound | `NotApplicable` | numeric fit | `algorithm-complexity` |
| `group_order`, `ring_ideal`, `field_poly_irreducible` | structure | invariants | `NotFinite` | none | `algebraic-structures` |

Cross-hosted (see index): combinatorics/probability/genfuncs -> combinatorics-prob; graph theory/optimisation -> graphs; discrete linear algebra -> linalg; geometry -> geometry-fields.

# 32. STANDARD DISCRETE TRANSFORMS CATALOG LIBRARY ($std::advmath::discrete_transforms)

- **NOTE**: host for `adv-math-calc/discrete/transformations/*` topics not in [`std-transforms-library.md`](std-transforms-library.md); module `advmath_discrete_transforms.vtra`; DFT/FFT/DCT/STFT/DTFT stay in transforms/signals (see its Catalog methods). `COMPUTE` (+ `_async` above `2^20` points); errors `TransformError` (PENDING numbers).

| method | inputs | outputs | errors | fallback | catalog dir |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ntt`, `intt`, `ntt_convolve` | `[u64]`, modulus | values | `NoRootOfUnity`, `LengthNotPow2` | CRT multi-prime | `ntt` |
| `wht`, `fwht_sequency`, `haar` | `[f64]` | spectrum | `LengthNotPow2` | O(n^2) matrix | `walsh-hadamard` |
| `dwt`, `idwt`, `swt`, `wavelet_packet` | signal, family | coeffs | `UnknownWavelet`, `BadLength` | periodised | `dwt` |
| `graph_fourier`, `graph_filter` | Laplacian, signal | spectrum | `NotSymmetric` | Chebyshev polynomial | `graph-signal` |
| `hilbert_discrete`, `radon_discrete`, `fbp` | signal/image | analytic/sinogram | `BadAngles` | regularised inverse | `hilbert-radon` |
| `qdht`, `fftlog`, `klt` | grid/data | transform | `GridMismatch` | direct quadrature | `hankel-mellin-kl` |
| `conv_linear`, `conv_cyclic`, `conv_overlap_add`, `karatsuba` | arrays | array | `ShapeMismatch` | direct O(n^2) | `convolution` |
| `discrete_laplace`, `timescale_laplace` | sequence, h | transform | `RocEmpty` | z-form via transforms | `discrete-laplace` |

# 33. MENSURATION (AREA / VOLUME) & SCALAR/VECTOR FIELDS ($std::advmath::geometry_measure, fields)

- **NOTE**: Member #3 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::geometry_measure`, `$std::advmath::fields`, and `$std::advmath::spatial` (complete **`scipy.spatial`** parity: `KDTree`/`cKDTree`, `Delaunay`/`Voronoi`/`ConvexHull`/`HalfspaceIntersection`, `distance`, and `Rotation`/`Slerp`/`RigidTransform`), integrating natively with [`$std::linalg`](std-matrix-tensor-library.md), [`$std::graphics`](../graphics-flow/std-graphics-library.md) meshes/SDFs, and [`$std::advmath::integrate`](std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: every function here is pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE) unless Section 5.2 marks it `ASYNC`. Large builds/solves (`KDTree::new` above 2^22 points, `Delaunay`/`ConvexHull`/`Voronoi` above 2^20 points, `helmholtz_hodge_decompose` on grids above 256^3, `sdf_implicit_volume_area` above 512^3 cells) have `*_async` twins returning `$handle[Result[T, E]]` that complete via `$intr_cycle` and yield to the `$tc` between work chunks. Large grids/point sets live in `$tier2_dram` (the FFT Poisson solver stages slabs in `$tier1_vram` when a GPU target is active); small working sets stay in `$tier0_cache`.
- **NOTE (conventions)**: matrices are row-major `Mat[float64]`; `p` in distance functions is the Minkowski exponent; `Rotation` quaternions are scalar-last `(x, y, z, w)` by default (SciPy), with `scalar_first` switches; Euler sequences follow SciPy: lowercase = extrinsic, UPPERCASE = intrinsic.

## 33.0 Sub-table of contents

34. Mensuration, Arc Length, Area & Volume Finding (1.1 primitives, 1.2 algorithms and numerics, 1.3 computational geometry)
35. Scalar Fields, Vector Fields, Tensor Operators & Helmholtz–Hodge (2.1 operators, 2.2 decompositions, 2.3 stencils and boundary conditions); 2A. Complete `scipy.spatial` Parity
36. Exterior Differential Forms, Curvilinear Metrics & Formal `$stmac` Specification (3.1 DEC, 3.2 mesh operators)
37. End-to-End Worked Example
38. Complete API Reference Addendum (5.1 structs, 5.2 errors/execution/edge cases/tests, 5.3 parity table)

---

# 34. MENSURATION, ARC LENGTH, AREA & VOLUME FINDING (`$std::advmath::geometry_measure`)

## 34.1 Comprehensive Geometric Measure & Integral Mensuration Primitives
- **1D Curves & Differential Geometry**: Exact adaptive arc length $L = \int_a^b \|\gamma'(t)\| dt$, signed curvature $\kappa(t)$, torsion $\tau(t)$, and **Frenet–Serret moving frame** $(\mathbf{T}, \mathbf{N}, \mathbf{B})$.
- **2D Planar Areas & Moments**:
  - **Shoelace (Gauss Area)** formula for simple & holed planar polygons ($A = \frac{1}{2}|\sum (x_i y_{i+1} - x_{i+1} y_i)|$),
  - **Green's Theorem boundary area** $\frac{1}{2}\oint_\partial (x\,dy - y\,dx)$,
  - Signed/unsigned area between curves $\int_a^b |f(x) - g(x)|dx$, Polar sector area $\frac{1}{2}\int_{\theta_1}^{\theta_2} r(\theta)^2 d\theta$,
  - 2D Convex Hull area, Polygon Centroid $(C_x, C_y)$, and **Second Moments of Inertia** $(I_x, I_y, I_{xy}, I_{\text{polar}})$.
- **3D Surface Area, Solids & $N$-Dimensional Volumes**:
  - **Surface Area & Volume of Revolution** (Disk/Washer/Cylindrical Shell around any axis, Pappus–Guldinus Centroid theorems),
  - **Parametric Surface Area** $S = \iint \|\mathbf{r}_u \times \mathbf{r}_v\|\,du\,dv$,
  - **Closed 3D Triangle Mesh Signed Volume & Surface Area via Gauss Divergence Theorem** ($V = \frac{1}{6}\sum_i \mathbf{v}_{i0} \cdot (\mathbf{v}_{i1} \times \mathbf{v}_{i2})$) + Inertia Tensor $3\times 3$,
  - **Implicit SDF / Voxel Iso-Surface Volume & Surface Area** (Marching Cubes / Gauss-grid integration),
  - **$N$-D Polytope / Simplex / `QuickHull` Volume** ($\frac{1}{n!}|\det[\mathbf{v}_1-\mathbf{v}_0, \dots, \mathbf{v}_n-\mathbf{v}_0]|$) & **Hausdorff / Wasserstein-1** shape metrics.

```vetra
$enum: RevolutionAxis { AxisX, AxisY, CustomLine2D }

$struct: FrenetFrame3D {
    Arr[float64:3] T_tangent;
    Arr[float64:3] N_normal;
    Arr[float64:3] B_binormal;
    float64 curvature_kappa;
    float64 torsion_tau;
}

$struct: PlanarMoments2D {
    float64 area;
    float64 perimeter;
    Arr[float64:2] centroid;
    float64 Ix; float64 Iy; float64 Ixy;
    bool self_intersecting <- false;       # set only when validate <- true was requested
}

$struct: MeshVolumeMoments3D {
    float64 signed_volume;
    float64 surface_area;
    Arr[float64:3] center_of_mass;
    Mat[float64] inertia_tensor_3x3;
    bool is_watertight_manifold;
}

$cls: "GeometryMeasure" {
    $mtd: "arc_length_frenet"(Fn[$arr[float64](float64)] curve_r, float64 t0, float64 t1) -> (float64 length, FrenetFrame3D mid_frame);
    $mtd: "polygon_shoelace_area"(&$arr[Arr[float64:2]] vertices_ccw) -> PlanarMoments2D;
    $mtd: "area_between_curves"(Fn[float64(float64)] f, Fn[float64(float64)] g, float64 a, float64 b, bool signed_area <- false) -> float64;
    $mtd: "polar_area"(Fn[float64(float64)] r_theta, float64 theta1, float64 theta2) -> float64;
    $mtd: "green_boundary_area"(Fn[Arr[float64:2](float64)] boundary_t, float64 t0, float64 t1) -> float64;
    $mtd: "revolution_volume_and_area"(Fn[float64(float64)] y_x, float64 a, float64 b, RevolutionAxis axis <- RevolutionAxis::AxisX) -> (float64 volume, float64 lateral_area);
    $mtd: "parametric_surface_area"(Fn[Arr[float64:3](float64, float64)] r_uv, float64 u0, float64 u1, float64 v0, float64 v1) -> float64;
    $mtd: "mesh_signed_volume_area"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tri_indices) -> MeshVolumeMoments3D;
    $mtd: "sdf_implicit_volume_area"(Fn[float64(Arr[float64:3])] phi_sdf, Arr[float64:3] box_min, Arr[float64:3] box_max, Arr[u32:3] res) -> (float64 vol, float64 area);
    $mtd: "nd_quickhull_volume"(&$arr[$arr[float64]] points_nd) -> float64;
    $mtd: "hausdorff_distance"(&$arr[Arr[float64:3]] cloud_a, &$arr[Arr[float64:3]] cloud_b) -> float64;
    $mtd: "mesh_signed_volume_area_async"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tri_indices) -> $handle[Result[MeshVolumeMoments3D, GeometryFieldError]];
}
```

## 34.2 Algorithms, numerics and edge semantics of the measure primitives

| Primitive | Algorithm | Cost | Accuracy / notes |
| :--- | :--- | :--- | :--- |
| `arc_length_frenet` | adaptive Gauss–Kronrod G7K15 on $\|\gamma'\|$, derivatives by WUBE forward-mode autodiff of the curve closure (no finite differences); frame at the parameter midpoint | $O(\text{evals})$, default tolerance `rtol 1e-10` | $\kappa=\|\gamma'\times\gamma''\|/\|\gamma'\|^3$, $\tau=(\gamma'\times\gamma'')\cdot\gamma'''/\|\gamma'\times\gamma''\|^2$; a straight segment has $\kappa=0$ and an undefined normal: `N_normal` and `B_binormal` are returned as the zero vector with `torsion_tau = NaN` (documented, no error); helix $(\cos t,\sin t,t)$ has $\kappa=\tau=1/2$ |
| `polygon_shoelace_area` | Gauss area with Kahan-compensated summation; centroid $C=\frac1{6A}\sum(x_i+x_{i+1})(x_iy_{i+1}-x_{i+1}y_i)$, inertia via the same cross-term form ($I_x=\frac1{12}\sum(y_i^2+y_iy_{i+1}+y_{i+1}^2)c_i$) | $O(n)$ | polygon must be simple; self-intersecting input returns the signed (winding-weighted) area and sets `PlanarMoments2D.self_intersecting <- true` (checked by an $O(n\log n)$ Bentley–Ottmann sweep only when `validate <- true`); clockwise input gives a negative signed area, the API returns `abs` and records orientation; fewer than 3 vertices -> `ERR_GEOMETRY_FIELD_DEGENERATE` |
| `area_between_curves` | adaptive Gauss–Kronrod, root-splitting at crossings of $f-g$ (sign changes detected on a 64-point probe grid, then refined by Brent) so the absolute-area integral is not smeared across kinks | $O(\text{evals})$ | `signed_area <- false` integrates $|f-g|$ |
| `polar_area` | $\tfrac12\int r^2d\theta$ | | requires $|\theta_2-\theta_1|\le 2\pi$ unless `allow_multiwind <- true` |
| `revolution_volume_and_area` | Pappus–Guldinus checked disk/shell integrals: $V=\pi\int y^2dx$ (about $x$), lateral $A=2\pi\int y\sqrt{1+y'^2}dx$ | | sphere of radius $R$ from $y=\sqrt{R^2-x^2}$ gives $V=\tfrac43\pi R^3$, $A=4\pi R^2$ (endpoint derivative singularity handled by the Gauss–Kronrod endpoint-clustering transform) |
| `parametric_surface_area` | tensor Gauss–Legendre (adaptive per patch) on $\|\mathbf r_u\times\mathbf r_v\|$ | $O(\text{patches}\cdot 15^2)$ | singular parametrisations (poles) flagged when $\|\mathbf r_u\times\mathbf r_v\|<10^{-14}$ at a node |
| `mesh_signed_volume_area` | divergence theorem sum $\frac16\sum\mathbf v_0\cdot(\mathbf v_1\times\mathbf v_2)$ (origin translated to the vertex centroid first to avoid cancellation), area $\frac12\sum\|(\mathbf v_1-\mathbf v_0)\times(\mathbf v_2-\mathbf v_0)\|$; inertia tensor via Mirtich/Eberly canonical-tetrahedra integrals (10 volume integrals) | $O(T)$ | watertight check: every undirected edge occurs exactly twice with opposite orientation (hash of directed edges); inconsistent orientation flips sign of the volume contributions |
| `sdf_implicit_volume_area` | volume by smoothed Heaviside quadrature $\int H_\epsilon(-\phi)dV$ ($\epsilon=1.5\,\Delta x$), area by Marching Cubes triangle area or $\int\delta_\epsilon(\phi)\|\nabla\phi\|dV$ | $O(N^3)$ | second-order accurate for smooth $\phi$; sphere of radius 1 on a 128^3 grid gives volume relative error $<2\times10^{-4}$ |
| `nd_quickhull_volume` | Quickhull in $d$ dimensions, volume as sum of cone volumes from an interior point | $O(n\log n)$ for $d\le3$, $O(n^{\lfloor d/2\rfloor})$ worst | fewer than $d+1$ affinely independent points -> `ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR` |
| `hausdorff_distance` | directed $h(A,B)=\max_a\min_b\|a-b\|$ via early-break scan (Taha–Hanbury) with KD-tree acceleration; $H=\max(h(A,B),h(B,A))$ | $O(n\log m)$ | `directed_hausdorff` in `SpatialDistanceOps` returns the witness indices |

Wasserstein-1 between 1-D empirical measures is `SpatialDistanceOps::wasserstein_1d` (sort + CDF difference integral, $O(n\log n)$); the higher-dimensional optimal-transport solvers live in the ML packages.

## 34.3 Computational geometry (new; upstream: CGAL, Boost.Geometry, Shapely/GEOS, JTS, SciPy, `geo` crate, `clipper2`)

| Area | Operations | API |
| :--- | :--- | :--- |
| Robust predicates | `orient2d`, `orient3d`, `incircle`, `insphere` with Shewchuk adaptive-precision arithmetic (floating-point filter -> expansion arithmetic): exact sign for any finite `float64` input | `GeometryPredicates` |
| Point location | point-in-polygon (winding number, handles holes, boundary reported as `OnBoundary`), point-in-triangle, point-in-convex-polytope | `point_in_polygon` |
| Triangulation | ear-clipping (simple polygon, $O(n^2)$), Hertel–Mehlhorn convex decomposition, constrained Delaunay (CDT) | `triangulate_polygon`, `constrained_delaunay` |
| Boolean/offset | polygon union/intersection/difference/xor (Vatti sweep, integer-snapped coordinates optional), polygon offset (round/miter/square joins) | `polygon_boolean`, `polygon_offset` |
| Bounding volumes | axis-aligned and oriented minimum bounding box (rotating calipers, $O(n\log n)$), minimum enclosing circle/sphere (Welzl, expected $O(n)$) | `min_bounding_box_2d`, `min_enclosing_ball` |
| Proximity | closest pair (divide and conquer, $O(n\log n)$), farthest pair (diameter via calipers), nearest segment | `closest_pair`, `convex_diameter` |
| Convex collision | GJK distance/intersection + EPA penetration depth for convex shapes (support-function interface), Minkowski sum of convex polygons ($O(n+m)$) | `gjk_distance`, `epa_penetration`, `minkowski_sum_convex` |
| Segments | segment-segment intersection (exact predicates), all-pairs segment intersections (Bentley–Ottmann) | `segment_intersection`, `all_segment_intersections` |
| Spherical/geodesic | great-circle distance (haversine, with the `atan2` stable form), initial bearing, Vincenty and Karney geodesics on an ellipsoid (WGS-84 $a=6378137$ m, $1/f=298.257223563$), geometric slerp | `haversine_m`, `geodesic_inverse_karney`, `geometric_slerp` |
| Spatial indexes | R-tree (STR bulk load, R*-split) for rectangles, `KDTree`, `BallTree` | `RTree`, Section 2A |

```vetra
$enum: PointLocation { Inside, OnBoundary, Outside }
$enum: PolyBoolOp { Union, Intersection, Difference, Xor }
$enum: JoinStyle { Round, Miter, Square }

$cls: "GeometryPredicates" {
    $mtd: "orient2d"(Arr[float64:2] a, Arr[float64:2] b, Arr[float64:2] c) -> i8;                  # +1 ccw, 0 collinear, -1 cw, exact
    $mtd: "orient3d"(Arr[float64:3] a, Arr[float64:3] b, Arr[float64:3] c, Arr[float64:3] d) -> i8;
    $mtd: "incircle"(Arr[float64:2] a, Arr[float64:2] b, Arr[float64:2] c, Arr[float64:2] d) -> i8;  # +1 if d inside circumcircle of ccw abc
    $mtd: "insphere"(Arr[float64:3] a, Arr[float64:3] b, Arr[float64:3] c, Arr[float64:3] d, Arr[float64:3] e) -> i8;
}

$cls: "ComputationalGeometry" {
    $mtd: "point_in_polygon"(&$arr[Arr[float64:2]] outer, &$arr[$arr[Arr[float64:2]]] holes, Arr[float64:2] pt) -> PointLocation;
    $mtd: "triangulate_polygon"(&$arr[Arr[float64:2]] outer, &$arr[$arr[Arr[float64:2]]] holes) -> Result[$arr[Arr[u32:3]], GeometryFieldError];
    $mtd: "polygon_boolean"(&$arr[Arr[float64:2]] a, &$arr[Arr[float64:2]] b, PolyBoolOp op) -> Result[$arr[$arr[Arr[float64:2]]], GeometryFieldError];
    $mtd: "polygon_offset"(&$arr[Arr[float64:2]] poly, float64 delta, JoinStyle join <- JoinStyle::Round, float64 miter_limit <- 2.0) -> Result[$arr[$arr[Arr[float64:2]]], GeometryFieldError];
    $mtd: "min_bounding_box_2d"(&$arr[Arr[float64:2]] pts) -> Result[(Arr[float64:2] center, Arr[float64:2] half_extents, float64 angle_rad), GeometryFieldError];
    $mtd: "min_enclosing_ball"(&$arr[$arr[float64]] pts) -> Result[($arr[float64] center, float64 radius), GeometryFieldError];
    $mtd: "closest_pair"(&$arr[Arr[float64:2]] pts) -> Result[(u32 i, u32 j, float64 dist), GeometryFieldError];
    $mtd: "gjk_distance"(Fn[Arr[float64:3](Arr[float64:3])] support_a, Fn[Arr[float64:3](Arr[float64:3])] support_b) -> (float64 dist, Arr[float64:3] pa, Arr[float64:3] pb);
    $mtd: "haversine_m"(float64 lat1_deg, float64 lon1_deg, float64 lat2_deg, float64 lon2_deg, float64 radius_m <- 6371008.8) -> float64;
    $mtd: "geodesic_inverse_karney"(float64 lat1_deg, float64 lon1_deg, float64 lat2_deg, float64 lon2_deg) -> Result[(float64 dist_m, float64 az1_deg, float64 az2_deg), GeometryFieldError];
}
```

Algorithm notes: `orient2d` evaluates the determinant in `float64` with the error bound $(3+16\varepsilon)\varepsilon\cdot(|ax\,by|+\ldots)$ and falls back to exact expansion arithmetic only when the filter fails (about 1 in $10^5$ random inputs), so the average cost is two multiplications. `polygon_offset` of a polygon by negative `delta` may split into several rings or vanish (empty result, not an error). The Karney geodesic converges for every antipodal-ish case (Vincenty fails near antipodes; Vetra provides only Karney); `haversine_m` uses mean Earth radius 6371008.8 m by default (error up to 0.5% versus the ellipsoid). Known value: haversine from (0N,0E) to (0N,1E) = 111.195 km (mean radius).

```vetra
$fn: "polygon_area_and_containment_example"() -> Result[f64, GeometryFieldError] {
    $arr[Arr[float64:2]] square <- [[0.0, 0.0], [10.0, 0.0], [10.0, 10.0], [0.0, 10.0]];
    $arr[Arr[float64:2]] hole   <- [[4.0, 4.0], [4.0, 6.0], [6.0, 6.0], [6.0, 4.0]];     # clockwise hole
    PointLocation loc <- ComputationalGeometry::point_in_polygon(&square, &[hole], [5.0, 5.0]);
    $if (loc != PointLocation::Outside) { $ret Err(GeometryFieldError::ERR_GEOMETRY_FIELD_INVALID_PARAMETER); }   # inside the hole counts as Outside
    # area of the holed polygon = 100 - 4 = 96
    PlanarMoments2D outer <- GeometryMeasure::polygon_shoelace_area(&square);
    PlanarMoments2D inner <- GeometryMeasure::polygon_shoelace_area(&hole);
    $ret Ok(outer.area - inner.area);
}
```

---

# 35. SCALAR FIELDS, VECTOR FIELDS, TENSOR OPERATORS & HELMHOLTZ–HODGE (`$std::advmath::fields`)

## 35.1 Curvilinear Coordinates & Exact Differential Operators
All field differential operators support **Cartesian** $(x,y,z)$, **Cylindrical** $(\rho,\varphi,z)$ with $(h_1,h_2,h_3)=(1,\rho,1)$, **Spherical** $(r,\theta,\varphi)$ with $(1,r,r\sin\theta)$, and **General Orthogonal Curvilinear Metrics $(h_1,h_2,h_3)$**, evaluated either pointwise analytically (via `AutoDiff`/finite diff) or on discrete staggered/collocated structured grids (`4th-order` central / spectral FFT derivatives):

| Operator | Mathematical Expression (Curvilinear Orthogonal $(h_1,h_2,h_3)$) | Physical / Structural Meaning |
| :--- | :--- | :--- |
| **Gradient (`grad`)** | $\nabla \phi = \sum_{i=1}^3 \frac{1}{h_i}\frac{\partial \phi}{\partial q_i}\hat{\mathbf{e}}_i$ | Direction & rate of steepest ascent of scalar potential $\phi$ |
| **Divergence (`divergence`)** | $\nabla \cdot \mathbf{F} = \frac{1}{h_1 h_2 h_3}\left[\partial_1(h_2 h_3 F_1) + \partial_2(h_1 h_3 F_2) + \partial_3(h_1 h_2 F_3)\right]$ | Local volumetric source/sink flux density ($\nabla\cdot\mathbf{F}=0$ Solenoidal) |
| **Curl (`curl`, 3D & 2D scalar)** | $\nabla \times \mathbf{F} = \frac{1}{h_i h_j}\left[\partial_i(h_j F_j) - \partial_j(h_i F_i)\right]\hat{\mathbf{e}}_k$ | Local circulation / vorticity ($\nabla\times\mathbf{F}=\mathbf{0}$ Irrotational / Conservative) |
| **Scalar Laplacian (`laplacian`)** | $\nabla^2 \phi = \nabla\cdot(\nabla\phi) = \frac{1}{h_1 h_2 h_3}\sum \partial_i\left(\frac{h_j h_k}{h_i}\partial_i \phi\right)$ | Steady-state diffusion / electrostatics ($\nabla^2\phi = 0$ Harmonic) |
| **Vector Laplacian** | $\nabla^2 \mathbf{F} = \nabla(\nabla\cdot\mathbf{F}) - \nabla\times(\nabla\times\mathbf{F})$ | Viscous momentum diffusion (Navier–Stokes / Maxwell waves) |
| **Biharmonic (`biharmonic`)** | $\nabla^4 \phi = \nabla^2(\nabla^2 \phi)$ | Thin elastic plate bending & Stokes creeping flow streamfunctions |
| **Advection / Material Deriv.** | $(\mathbf{F}\cdot\nabla)\mathbf{G}$, $\nabla\mathbf{F}$ Jacobian, Strain $S=\frac{1}{2}(\nabla\mathbf{F}+\nabla\mathbf{F}^T)$, Spin $\Omega$ | Continuum mechanics, fluid kinematics & Q-criterion vortex core detection |

## 35.2 Field Decompositions, Potential Recovery & Integral Theorems
- **Helmholtz–Hodge Decomposition (`helmholtz_hodge_decompose`)**: Decomposes any smooth 3D/2D vector field $\mathbf{F}$ cleanly into mutually orthogonal components:
  $$\mathbf{F} = -\nabla \phi_{\text{irrotational}} + \nabla \times \mathbf{A}_{\text{solenoidal}} + \mathbf{h}_{\text{harmonic}}$$
- **Gauss Divergence, Stokes & Green Theorem Verifiers**: Directly cross-checks volume integrals of $\nabla\cdot\mathbf{F}$ against boundary surface flux $\iint \mathbf{F}\cdot d\mathbf{S}$, and surface curl flux $\iint(\nabla\times\mathbf{F})\cdot d\mathbf{S}$ against boundary circulation $\oint \mathbf{F}\cdot d\mathbf{r}$.

## 35.3 Discretisations, boundary conditions and accuracy

| Aspect | Specification |
| :--- | :--- |
| Finite-difference stencils | central, order 2/4/6/8 on uniform grids (coefficients for order 4: $\{1,-8,0,8,-1\}/12\Delta x$ first derivative, $\{-1,16,-30,16,-1\}/12\Delta x^2$ second); one-sided stencils of the same order at boundaries; non-uniform grids by Fornberg weights |
| Spectral derivatives | FFT (periodic) and Chebyshev (non-periodic) differentiation matrices; error decays geometrically for analytic fields |
| Staggered (MAC) vs collocated | `grid_shape`/`spacing_dx` describe collocated nodes; `StaggeredGrid` mode places face-centred components so $\nabla\cdot$ is exact in the discrete sense ($d\circ d=0$) |
| Boundary conditions | `Dirichlet`, `Neumann`, `Periodic`, `Robin` for Poisson/Helmholtz; Neumann problems require the compatibility condition $\oint\partial_n\phi\,dS=\int f\,dV$ (else `ERR_GEOMETRY_FIELD_POISSON_NEUMANN_COMPATIBILITY`) and fix the additive constant by zero-mean |
| Poisson solvers | periodic: FFT in $O(N\log N)$; Dirichlet: DST/DCT-based in $O(N\log N)$; general: geometric multigrid V-cycle (red-black Gauss–Seidel smoothing, 2 pre/2 post) $O(N)$ |
| Singular coordinates | cylindrical $\rho=0$, spherical $r=0$ or $\sin\theta=0$: pointwise operators raise `ERR_GEOMETRY_FIELD_SINGULAR_COORDINATE_JACOBIAN`; grid operators use the regularised pole stencil (average over the pole ring) and report `pole_regularised: true` |
| Q-criterion | $Q=\tfrac12(\|\Omega\|^2-\|S\|^2)$ with Frobenius norms; $Q>0$ marks vortex cores |

Helmholtz–Hodge: periodic domains use the FFT projection $\hat{\mathbf F}_\parallel=\mathbf k(\mathbf k\cdot\hat{\mathbf F})/k^2$ (irrotational part), the solenoidal part is the remainder, the harmonic part is the $\mathbf k=0$ mode (mean flow); bounded domains use the Neumann-Dirichlet formulation with $\phi$ from $\nabla^2\phi=\nabla\cdot\mathbf F$, and the harmonic component is the residual (non-zero only with non-trivial cohomology or boundary flux). `orthogonality_residual` is $\max(|\langle F_{irr},F_{sol}\rangle|,\ldots)/\|F\|^2$ and is $<10^{-12}$ for periodic grids. Example check: $\mathbf F=\nabla(x^2+y^2)+\nabla\times(0,0,\sin x\sin y)$ on $[0,2\pi)^2$ separates exactly.

```vetra
$enum: CoordSystem       { Cartesian, CylindricalRhoPhiZ, SphericalRThetaPhi, GeneralOrthogonalH123 }
$enum: CriticalPointType { SourceRepeller, SinkAttractor, SaddlePoint, EllipticCenter, DegenerateParabolic }

$struct: ScalarField[N <- 3] {
    Option[Fn[float64(&$arr[float64])]] analytic_fn;
    Option[$arr[float64]] grid_values;        # Flat tensor row-major for discrete grids
    $arr[u32] grid_shape;
    $arr[float64] spacing_dx;
    CoordSystem coords <- CoordSystem::Cartesian;
}

$struct: VectorField[N <- 3] {
    Option[Fn[$arr[float64](&$arr[float64])]] analytic_fn;
    Option[$arr[float64]] grid_components;    # Interleaved or AoS vector grid
    $arr[u32] grid_shape;
    $arr[float64] spacing_dx;
    CoordSystem coords <- CoordSystem::Cartesian;
}

$struct: HelmholtzResult {
    VectorField gradient_component;         # Curl-free: -grad(phi)
    VectorField curl_component;             # Div-free:  +curl(A)
    VectorField harmonic_component;         # Laplace:   grad(h) == 0 & div(h) == 0
    ScalarField scalar_potential_phi;
    VectorField vector_potential_A;
    float64 orthogonality_residual;
}

$cls: "FieldOperators" {
    $mtd: "grad"(ScalarField[3] phi, &$arr[float64] pos) -> $arr[float64];
    $mtd: "divergence"(VectorField[3] F, &$arr[float64] pos) -> float64;
    $mtd: "curl"(VectorField[3] F, &$arr[float64] pos) -> $arr[float64];
    $mtd: "curl_2d_scalar"(VectorField[2] F, Arr[float64:2] pos) -> float64;
    $mtd: "laplacian"(ScalarField[3] phi, &$arr[float64] pos) -> float64;
    $mtd: "vector_laplacian"(VectorField[3] F, &$arr[float64] pos) -> $arr[float64];
    $mtd: "biharmonic"(ScalarField[3] phi, &$arr[float64] pos) -> float64;
    $mtd: "advection"(VectorField[3] F, VectorField[3] G, &$arr[float64] pos) -> $arr[float64];
    $mtd: "strain_and_vorticity_tensors"(VectorField[3] F, Arr[float64:3] pos) -> (Mat[float64] sym_S, Mat[float64] skew_Omega, float64 q_criterion);
    $mtd: "is_solenoidal"(VectorField[3] F, float64 tol <- 1e-8) -> bool;
    $mtd: "is_conservative"(VectorField[3] F, float64 tol <- 1e-8) -> bool;
    $mtd: "recover_scalar_potential"(VectorField[3] conservative_F, &$arr[float64] ref_point) -> ScalarField[3];
    $mtd: "helmholtz_hodge_decompose"(VectorField[3] F_grid) -> HelmholtzResult;
    $mtd: "helmholtz_hodge_decompose_checked"(VectorField[3] F_grid) -> Result[HelmholtzResult, GeometryFieldError];
    $mtd: "helmholtz_hodge_decompose_async"(VectorField[3] F_grid) -> $handle[Result[HelmholtzResult, GeometryFieldError]];
    $mtd: "trace_streamline"(VectorField[3] F, Arr[float64:3] seed, float64 arc_max, float64 step_ds <- 0.01) -> $arr[Arr[float64:3]];
    $mtd: "classify_critical_point"(VectorField[3] F, &$arr[float64] equilibrium_x) -> (CriticalPointType kind, $arr[cmplx-float64] jacobian_eigs);
    $mtd: "verify_gauss_divergence_theorem"(VectorField[3] F, Arr[float64:3] box_min, Arr[float64:3] box_max) -> (float64 triple_div_int, float64 surface_flux, float64 diff);
}

$export: {
    RevolutionAxis, FrenetFrame3D, PlanarMoments2D, MeshVolumeMoments3D,
    GeometryMeasure, CoordSystem, CriticalPointType, ScalarField,
    VectorField, HelmholtzResult, FieldOperators, CurvilinearMetricTensor,
    KDTree, cKDTree, BallTree, PairwiseKernelOps, Rectangle, Delaunay, Voronoi, SphericalVoronoi, ConvexHull, HalfspaceIntersection,
    SpatialDistanceOps, Rotation, Slerp, RotationSpline, RigidTransform, QhullError,
    DifferentialFormExterior, PoissonHelmholtzEllipticSolver, GeometryFieldError,
    QhullOptions, PointLocation, PolyBoolOp, JoinStyle, GeometryPredicates, ComputationalGeometry, MeshOperators,
    $state_field_grid_uninitialized,
    $state_field_metric_christoffel_ready, $state_field_stencil_diff_evaluating, $state_field_poisson_fft_solving, $state_field_helmholtz_hodge_split,
    $state_field_theorem_verified, $state_field_non_manifold_or_singular_fault, GeometryAndFieldsStateMachine, execute_helmholtz_hodge_pipeline
};
```

## 35A. Complete `scipy.spatial` Parity (`$std::advmath::spatial`, `distance` & `transform`)

```vetra
@error_band("E12120..E12139")
$enum: QhullError : uint16 {
    ERR_QHULL_TOPOLOGY_ERROR            = 12120,   # legacy: QhullTopologyError
    ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR = 12121, # legacy: PointsCollinearOrCoplanar
    ERR_QHULL_PRECISION_DEGENERACY      = 12122,   # legacy: PrecisionDegeneracy
    ERR_QHULL_INVALID_INPUT             = 12123,   # NaN/Inf coordinate, empty point set, ndim < 2
    ERR_QHULL_DIMENSION_MISMATCH        = 12124,   # query dimension != tree dimension
    ERR_QHULL_UNBOUNDED_INTERSECTION    = 12125,   # HalfspaceIntersection region unbounded
    ERR_QHULL_INTERIOR_POINT_INVALID    = 12126    # supplied interior point not strictly interior
}

$struct: QhullOptions {
    bool triangulated <- true;     # Qt
    bool joggle <- false;          # QJ
    bool scale_last <- false;      # Qbb
    bool keep_coplanar <- false;   # Qc
    bool point_at_infinity <- false; # Qz
    bool furthest_site <- false;   # Qu
}

$struct: Rectangle {
    $arr[float64] mins; $arr[float64] maxes;
    $mtd: "volume"() -> float64;
    $mtd: "min_distance_point"(&$arr[float64] x, float64 p <- 2.0) -> float64;
    $mtd: "max_distance_point"(&$arr[float64] x, float64 p <- 2.0) -> float64;
}

$cls: ($name <- "KDTree") { # Also aliased as cKDTree (O(log N) balanced spatial tree)
    $attr: data: Mat[float64]; $attr: n: usize; $attr: m: usize; $attr: leafsize: usize;
    $static $method: "new"(&Mat[float64] data, usize leafsize <- 10) -> KDTree;
    $mtd: "query"(&Mat[float64] x, usize k <- 1, float64 eps <- 0.0, float64 p <- 2.0) -> ($arr[float64] dd, $arr[i64] ii);
    $mtd: "query_ball_point"(&Mat[float64] x, float64 r, float64 p <- 2.0) -> $arr[$arr[usize]];
    $mtd: "query_ball_tree"(&KDTree other, float64 r, float64 p <- 2.0) -> $arr[$arr[usize]];
    $mtd: "query_pairs"(float64 r, float64 p <- 2.0) -> $arr[(usize, usize)];
    $mtd: "count_neighbors"(&KDTree other, &$arr[float64] r, float64 p <- 2.0) -> $arr[usize];
    $mtd: "sparse_distance_matrix"(&KDTree other, float64 max_distance, float64 p <- 2.0) -> SparseMat[float64];
    $mtd: "query_async"(&Mat[float64] x, usize k <- 1, float64 eps <- 0.0, float64 p <- 2.0) -> $handle[Result[($arr[float64] dd, $arr[i64] ii), QhullError]]; # ASYNC above 2^20 query points, parallel over $worker_pool
    $attr: boxsize: Option[$arr[float64]];                 # periodic topology (cKDTree boxsize)
    $attr: balanced_tree: bool; $attr: compact_nodes: bool; $attr: copy_data: bool;
}
# Alias: cKDTree = KDTree

$cls: ($name <- "BallTree") { # Metric-tree N-D spatial indexing backing $std::ml::neighbors & KDE
    $attr: data: Mat[float64]; $attr: leaf_size: usize; $attr: metric_name: str;
    $static $method: "new"(&Mat[float64] X, usize leaf_size <- 40, str metric <- "minkowski", float64 p <- 2.0) -> BallTree;
    $mtd: "query"(&Mat[float64] X, usize k <- 1, bool return_distance <- true, bool dualtree <- false) -> ($arr[float64] dist, $arr[i64] ind);
    $mtd: "query_radius"(&Mat[float64] X, &$arr[float64] r, bool return_distance <- false, bool count_only <- false) -> ($arr[$arr[usize]] ind, Option[$arr[$arr[float64]]] dist);
    $mtd: "kernel_density"(&Mat[float64] X, float64 h, str kernel <- "gaussian", float64 atol <- 0.0, float64 rtol <- 0.0) -> $arr[float64];
    $mtd: "two_point_correlation"(&Mat[float64] X, &$arr[float64] r, bool dualtree <- false) -> $arr[usize];
}

$cls: "PairwiseKernelOps" { # Mercer kernels & chunked pairwise distances for SVM/KernelPCA/GP
    $mtd: "rbf_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None) -> Mat[float64];
    $mtd: "poly_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, u32 degree <- 3, Option[float64] gamma <- None, float64 coef0 <- 1.0) -> Mat[float64];
    $mtd: "sigmoid_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None, float64 coef0 <- 1.0) -> Mat[float64];
    $mtd: "linear_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None) -> Mat[float64];
    $mtd: "laplacian_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None) -> Mat[float64];
    $mtd: "cosine_similarity"(&Mat[float64] X, Option[&Mat[float64]] Y <- None) -> Mat[float64];
    $mtd: "chi2_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, float64 gamma <- 1.0) -> Mat[float64];
    $mtd: "additive_chi2_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None) -> Mat[float64];
    $mtd: "pairwise_distances_argmin_min"(&Mat[float64] X, &Mat[float64] Y, str metric <- "euclidean") -> ($arr[usize] argmin, $arr[float64] min_dist);
}

$cls: ($name <- "Delaunay") {
    $attr: points: Mat[float64]; $attr: simplices: Mat[i32]; $attr: neighbors: Mat[i32]; $attr: convex_hull: Mat[i32];
    $static $method: "new"(&Mat[float64] points) -> Result[Delaunay, QhullError];
    $mtd: "find_simplex"(&Mat[float64] xi, bool bruteforce <- false, float64 tol <- 0.0) -> $arr[i32];
    $mtd: "add_points"(&Mat[float64] points, bool restart <- false) -> Result[$void, QhullError];   # incremental
    $mtd: "plane_distance"(&Mat[float64] xi) -> Mat[float64];
    $mtd: "lift_points"(&Mat[float64] x) -> Mat[float64];
    $attr: transform: Mat[float64]; $attr: vertex_to_simplex: $arr[i32]; $attr: equations: Mat[float64];
    $attr: paraboloid_scale: float64; $attr: paraboloid_shift: float64; $attr: coplanar: Mat[i32];
    $attr: vertex_neighbor_vertices: ($arr[i32] indptr, $arr[i32] indices); $attr: furthest_site: bool;
}

$cls: ($name <- "ConvexHull") {
    $attr: points: Mat[float64]; $attr: vertices: $arr[i32]; $attr: simplices: Mat[i32]; $attr: volume: float64; $attr: area: float64;
    $static $method: "new"(&Mat[float64] points, bool incremental <- false) -> Result[ConvexHull, QhullError];
    $mtd: "add_points"(&Mat[float64] points, bool restart <- false) -> Result[$void, QhullError];
    $mtd: "contains"(&Mat[float64] xi, float64 tol <- 1e-12) -> $arr[bool];     # via facet equations
    $attr: equations: Mat[float64]; $attr: neighbors: Mat[i32]; $attr: good: $arr[bool]; $attr: coplanar: Mat[i32];
}

$cls: ($name <- "Voronoi") {
    $attr: points: Mat[float64]; $attr: vertices: Mat[float64]; $attr: ridge_points: Mat[i32]; $attr: regions: $arr[$arr[i32]];
    $static $method: "new"(&Mat[float64] points, bool furthest_site <- false, bool incremental <- false) -> Result[Voronoi, QhullError];
    $attr: ridge_vertices: $arr[$arr[i32]]; $attr: point_region: $arr[i32]; $attr: max_bound: $arr[float64]; $attr: min_bound: $arr[float64];
    $mtd: "add_points"(&Mat[float64] points, bool restart <- false) -> Result[$void, QhullError];
}

$cls: ($name <- "SphericalVoronoi") {
    $attr: points: Mat[float64]; $attr: radius: float64; $attr: vertices: Mat[float64]; $attr: regions: $arr[$arr[i32]];
    $static $method: "new"(&Mat[float64] points, float64 radius <- 1.0, $arr[float64] center <- [0.0, 0.0, 0.0]) -> Result[SphericalVoronoi, QhullError];
    $mtd: "calculate_areas"() -> $arr[float64];
}

$cls: ($name <- "HalfspaceIntersection") {
    $attr: halfspaces: Mat[float64]; $attr: interior_point: $arr[float64]; $attr: intersections: Mat[float64];
    $static $method: "new"(&Mat[float64] halfspaces, &$arr[float64] interior_point, bool incremental <- false) -> Result[HalfspaceIntersection, QhullError];
    $mtd: "add_halfspaces"(&Mat[float64] halfspaces, bool restart <- false) -> Result[$void, QhullError];
    $attr: dual_facets: $arr[$arr[i32]]; $attr: dual_equations: Mat[float64]; $attr: dual_points: Mat[float64]; $attr: dual_volume: float64; $attr: dual_area: float64;
}

$cls: ($name <- "SpatialDistanceOps") { # Complete scipy.spatial & scipy.spatial.distance
    $mtd: "distance_matrix"(&Mat[float64] x, &Mat[float64] y, float64 p <- 2.0) -> Mat[float64];
    $mtd: "minkowski_distance"(&Mat[float64] x, &Mat[float64] y, float64 p <- 2.0) -> $arr[float64];
    $mtd: "minkowski_distance_p"(&Mat[float64] x, &Mat[float64] y, float64 p <- 2.0) -> $arr[float64];
    $mtd: "procrustes"(&Mat[float64] data1, &Mat[float64] data2) -> (Mat[float64] mtx1, Mat[float64] mtx2, float64 disparity);
    $mtd: "tsearch"(&Delaunay tri, &Mat[float64] xi) -> $arr[i32];
    $mtd: "pdist"(&Mat[float64] X, str metric <- "euclidean", float64 p <- 2.0) -> $arr[float64];
    $mtd: "cdist"(&Mat[float64] XA, &Mat[float64] XB, str metric <- "euclidean", float64 p <- 2.0) -> Mat[float64];
    $mtd: "squareform"(&$arr[float64] X) -> Mat[float64];
    $mtd: "directed_hausdorff"(&Mat[float64] u, &Mat[float64] v) -> (float64 dist, usize idx_u, usize idx_v);
    $mtd: "wasserstein_1d"(&$arr[float64] u_values, &$arr[float64] v_values, Option[&$arr[float64]] u_weights <- None, Option[&$arr[float64]] v_weights <- None) -> float64;
    $mtd: "is_valid_dm"(&Mat[float64] D) -> bool;
    $mtd: "is_valid_y"(&$arr[float64] y) -> bool;
    $mtd: "num_obs_y"(&$arr[float64] y) -> usize;
    $mtd: "num_obs_dm"(&Mat[float64] D) -> usize;
    $mtd: "pdist_into"(&Mat[float64] X, &mut $arr[float64] out, str metric <- "euclidean", float64 p <- 2.0) -> Result[$void, QhullError];
    $mtd: "geometric_slerp"(&$arr[float64] start, &$arr[float64] end, &$arr[float64] t, float64 tol <- 1e-7) -> Result[Mat[float64], QhullError];
    $mtd: "cdist_async"(&Mat[float64] XA, &Mat[float64] XB, str metric <- "euclidean", float64 p <- 2.0) -> $handle[Result[Mat[float64], QhullError]];    # chunked, ASYNC above 2^28 output entries
    $mtd: "cdist_weighted"(&Mat[float64] XA, &Mat[float64] XB, str metric, &$arr[float64] w) -> Result[Mat[float64], QhullError];
    # Supported distance metrics: euclidean, minkowski, cityblock, sqeuclidean, cosine, correlation,
    # hamming, jaccard, jensenshannon, chebyshev, canberra, braycurtis, mahalanobis, seuclidean,
    # yule, matching, dice, kulczynski1, rogerstanimoto, russellrao, sokalmichener, sokalsneath
}

# $std::advmath::spatial::transform — Rotation, Slerp, RotationSpline & RigidTransform
$cls: ($name <- "Rotation") {
    $static $method: "from_quat"(&$arr[float64] quat, bool scalar_first <- false) -> Rotation;
    $static $method: "from_matrix"(&Mat[float64] matrix) -> Rotation;
    $static $method: "from_rotvec"(&$arr[float64] rotvec) -> Rotation;
    $static $method: "from_euler"(str seq, &$arr[float64] angles, bool degrees <- false) -> Rotation;
    $static $method: "identity"(usize num <- 1) -> Rotation;
    $static $method: "random"(Option[u64] num <- None) -> Rotation;
    $mtd: "as_quat"(bool scalar_first <- false) -> $arr[float64];
    $mtd: "as_matrix"() -> Mat[float64];
    $mtd: "as_rotvec"() -> $arr[float64];
    $mtd: "as_euler"(str seq, bool degrees <- false) -> $arr[float64];
    $mtd: "as_euler_checked"(str seq, bool degrees <- false) -> ($arr[float64] angles, bool gimbal_lock);
    $mtd: "apply"(&Mat[float64] vectors, bool inverse <- false) -> Mat[float64];
    $mtd: "inv"() -> Rotation;
    $mtd: "magnitude"() -> float64;
    $mtd: "mean"(Option[&$arr[float64]] weights <- None) -> Rotation;
    $static $method: "from_mrp"(&$arr[float64] mrp) -> Rotation;                       # modified Rodrigues parameters
    $static $method: "from_davenport"(&Mat[float64] axes, str order, &$arr[float64] angles, bool degrees <- false) -> Rotation;
    $static $method: "align_vectors"(&Mat[float64] a, &Mat[float64] b, Option[&$arr[float64]] weights <- None, bool return_sensitivity <- false) -> Result[(Rotation rot, float64 rssd), QhullError];   # Kabsch/Wahba
    $static $method: "concatenate"(&$arr[Rotation] rotations) -> Rotation;
    $static $method: "create_group"(str group, str axis <- "Z") -> Result[Rotation, QhullError];   # 'I','O','T','Dn','Cn'
    $mtd: "as_mrp"() -> $arr[float64];
    $mtd: "as_davenport"(&Mat[float64] axes, str order, bool degrees <- false) -> $arr[float64];
    $mtd: "compose"(&Rotation other) -> Rotation;       # numpy: this * other (apply other first)
    $mtd: "pow"(float64 n) -> Rotation;                 # fractional powers by rotation-vector scaling
    $mtd: "approx_equal"(&Rotation other, float64 atol <- 1e-8, bool degrees <- false) -> $arr[bool];
    $mtd: "reduce"(Option[&Rotation] left <- None, Option[&Rotation] right <- None) -> (Rotation r, $arr[usize] left_idx, $arr[usize] right_idx);
    $mtd: "len"() -> usize;
    $mtd: "is_single"() -> bool;
    $mtd: "index"(usize i) -> Rotation;
}

$cls: ($name <- "Slerp") {
    $static $method: "new"(&$arr[float64] times, &$arr[Rotation] rotations) -> Slerp;
    $mtd: "eval"(&$arr[float64] times) -> $arr[Rotation];
}

$cls: ($name <- "RotationSpline") {
    $static $method: "new"(&$arr[float64] times, &$arr[Rotation] rotations) -> RotationSpline;
    $mtd: "eval"(&$arr[float64] times, u32 order <- 0) -> $arr[Rotation];
}

$cls: ($name <- "RigidTransform") {
    $static $method: "from_matrix"(&Mat[float64] matrix_4x4) -> RigidTransform;
    $static $method: "from_components"(&$arr[float64] translation, &Rotation rotation) -> RigidTransform;
    $mtd: "as_matrix"() -> Mat[float64];
    $mtd: "inv"() -> RigidTransform;
    $mtd: "apply"(&Mat[float64] vectors, bool inverse <- false) -> Mat[float64];
    $static $method: "from_rotation"(&Rotation rotation) -> RigidTransform;
    $static $method: "from_translation"(&$arr[float64] translation) -> RigidTransform;
    $static $method: "from_exp_coords"(&$arr[float64] exp_coords) -> RigidTransform;     # 6-vector twist (se(3) exponential)
    $static $method: "from_dual_quat"(&$arr[float64] dual_quat, bool scalar_first <- false) -> RigidTransform;
    $static $method: "identity"(usize num <- 1) -> RigidTransform;
    $static $method: "concatenate"(&$arr[RigidTransform] transforms) -> RigidTransform;
    $mtd: "as_components"() -> ($arr[float64] translation, Rotation rotation);
    $mtd: "as_exp_coords"() -> $arr[float64];
    $mtd: "as_dual_quat"(bool scalar_first <- false) -> $arr[float64];
    $mtd: "compose"(&RigidTransform other) -> RigidTransform;     # this * other
    $mtd: "translation"() -> $arr[float64];
    $mtd: "rotation"() -> Rotation;
}
```

### 35A.1 Distance metrics (`pdist`/`cdist`) and their definitions

| Metric | Definition for $u,v\in\mathbb R^n$ | Notes |
| :--- | :--- | :--- |
| `euclidean` / `sqeuclidean` | $\sqrt{\sum(u_i-v_i)^2}$ / squared | computed by the BLAS-3 identity $\|u\|^2+\|v\|^2-2u\cdot v$ only when `fast_path <- true` (clamped at 0); default is the direct form (no cancellation) |
| `minkowski` | $(\sum|u_i-v_i|^p)^{1/p}$ | `p>=1` metric; `0<p<1` allowed but not a metric; `p = inf` equals `chebyshev` |
| `cityblock` | $\sum|u_i-v_i|$ | |
| `chebyshev` | $\max|u_i-v_i|$ | |
| `cosine` | $1-\dfrac{u\cdot v}{\|u\|\|v\|}$ | zero vector -> `NaN` |
| `correlation` | cosine distance of mean-centred vectors | |
| `mahalanobis` | $\sqrt{(u-v)^TV^{-1}(u-v)}$ | `VI` (inverse covariance) supplied or estimated; singular covariance -> pseudo-inverse |
| `seuclidean` | $\sqrt{\sum (u_i-v_i)^2/V_i}$ | |
| `canberra` | $\sum\dfrac{|u_i-v_i|}{|u_i|+|v_i|}$ | terms with 0/0 are 0 |
| `braycurtis` | $\dfrac{\sum|u_i-v_i|}{\sum|u_i+v_i|}$ | |
| `hamming`, `jaccard`, `dice`, `yule`, `matching`, `kulczynski1`, `rogerstanimoto`, `russellrao`, `sokalmichener`, `sokalsneath` | boolean/set dissimilarities from the contingency counts $(c_{TT},c_{TF},c_{FT},c_{FF})$ | inputs coerced to bool; `kulczynski1` $=c_{TT}/(c_{TF}+c_{FT})$ similarity form as in SciPy |
| `jensenshannon` | $\sqrt{\tfrac12(KL(p\|m)+KL(q\|m))}$, $m=\tfrac{p+q}{2}$ | `base` selectable; inputs normalised |
| callable | user closure `Fn[float64(&$arr[float64], &$arr[float64])]` | executed on the `$worker_pool`, $O(n^2)$ closure calls |

SciPy-removed/deprecated names (`kulsinski`, `wminkowski`) are intentionally **not provided**.

#### 2A.2 Algorithms and complexity

| Structure | Build | Query | Notes |
| :--- | :--- | :--- | :--- |
| `KDTree` (sliding-midpoint split, `leafsize` 10, `balanced_tree` true -> median split) | $O(N\log N)$ | `query` $O(\log N)$ (low $d$), `query_ball_point` $O(\log N+k)$ | exact; `eps > 0` returns $(1+\epsilon)$-approximate neighbours; `p` may be any Minkowski $p\ge1$ or `inf`; brute-force SIMD scan for $d>20$; periodic `boxsize` supported |
| `BallTree` | $O(N\log N)$ | similar, better for non-Euclidean metrics | metrics: `euclidean`, `manhattan`, `chebyshev`, `minkowski`, `haversine` (2-D lat/lon radians), `mahalanobis`, `hamming`, `jaccard`, `canberra`, `braycurtis` |
| `Delaunay`, `ConvexHull`, `Voronoi`, `HalfspaceIntersection` | Qhull-class Quickhull with joggle fallback: $O(N\log N)$ in 2D/3D, $O(N^{\lfloor d/2\rfloor})$ output size worst-case | `find_simplex`: walking algorithm from the last simplex, $O(\sqrt[d]{N})$ | built on the exact predicates of Section 1.3; coincident points are merged and reported through `coplanar` |

Qhull option parity: `Qt` (triangulated output), `QJ` (joggle), `Qbb`, `Qc`, `Qz`, `Qx`, `QbB`, `Pp`, `Qs` are exposed as the typed `QhullOptions { triangulated, joggle, scale_last, keep_coplanar, point_at_infinity, ... }` struct rather than a string; unknown option strings are *not* accepted (no string-typed option parser in Vetra).

`Rotation` compositions follow SciPy: `r2 * r1` applies `r1` first. Gimbal lock in `as_euler` is reported by returning `Err`-free angles and setting the third angle to 0 together with a `gimbal_lock: true` flag in `as_euler_checked` (SciPy only warns). Quaternions are normalised on input; zero-norm quaternion -> `ERR_QHULL_INVALID_INPUT`.

---

# 36. EXTERIOR DIFFERENTIAL FORMS, CURVILINEAR METRICS & FORMAL `$stmac` SPECIFICATION

## 36.1 Discrete Exterior Calculus (`DEC`) & Curvilinear Scale Factors $(h_1, h_2, h_3)$
- **Curvilinear Metric & Scale Factor Engine (`CurvilinearMetricTensor`)**: Computes orthogonal scale factors $h_i = \|\partial \mathbf{r}/\partial q^i\|$, covariant metric $g_{ij}$, contravariant inverse $g^{ij}$, volume element $dV = \sqrt{\det g}\,dq^1 dq^2 dq^3$, and Levi–Civita permutation density.
- **Discrete Exterior Calculus (`DifferentialFormExterior`)**: Discrete $0$-forms (vertex scalars), $1$-forms (edge circulations), $2$-forms (face fluxes), and $3$-forms (cell volumes) with exact discrete exterior derivative $d$ ($d \circ d \equiv 0$) and Hodge star $\star$ on primal/dual Voronoi–Delaunay meshes!

```vetra
@error_band("E12140..E12159")
$enum: GeometryFieldError : uint16 {
    ERR_GEOMETRY_FIELD_OPEN_NON_WATERTIGHT_MESH        = 12140,   # legacy: OpenNonWatertightMesh
    ERR_GEOMETRY_FIELD_SINGULAR_COORDINATE_JACOBIAN    = 12141,   # legacy: SingularCoordinateJacobian
    ERR_GEOMETRY_FIELD_NON_CONSERVATIVE_CURL_NONZERO   = 12142,   # legacy: NonConservativeCurlNonZero
    ERR_GEOMETRY_FIELD_POISSON_NEUMANN_COMPATIBILITY   = 12143,   # legacy: PoissonNeumannCompatibilityViolated
    ERR_GEOMETRY_FIELD_INVALID_PARAMETER               = 12144,   # NaN, negative radius/tolerance, bad enum combination
    ERR_GEOMETRY_FIELD_GRID_SHAPE_MISMATCH             = 12145,   # grid_shape vs data length / spacing length
    ERR_GEOMETRY_FIELD_NO_CONVERGENCE                  = 12146,   # multigrid/Brent/Karney iteration limit
    ERR_GEOMETRY_FIELD_DEGENERATE                      = 12147,   # < 3 vertices, zero-area polygon, zero-length tangent where required
    ERR_GEOMETRY_FIELD_SELF_INTERSECTING               = 12148,   # simple polygon required (triangulation/offset)
    ERR_GEOMETRY_FIELD_EMPTY_INPUT                     = 12149
}

$struct: CurvilinearMetricTensor {
    CoordSystem system;
    Arr[float64:3] scale_factors_h123;
    Mat[float64] metric_g_3x3;
    Mat[float64] inv_metric_g_3x3;
    float64 jacobian_sqrt_det_g;
}

$struct: $state_field_grid_uninitialized {
    u64 field_id;
}

$struct: $state_field_metric_christoffel_ready {
    CoordSystem coords;
    float64 min_jacobian_det;
}

$struct: $state_field_stencil_diff_evaluating {
    u32 stencil_order;
    float64 max_div_magnitude;
    float64 max_curl_magnitude;
}

$struct: $state_field_poisson_fft_solving {
    Arr[u32:3] spectral_grid_dims;
    float64 poisson_residual_l2;
}

$struct: $state_field_helmholtz_hodge_split {
    float64 irrotational_energy_fraction;
    float64 solenoidal_energy_fraction;
    float64 harmonic_energy_fraction;
}

$struct: $state_field_theorem_verified {
    float64 stokes_or_gauss_discrepancy;
    bool integral_identity_satisfied;
}

$struct: $state_field_non_manifold_or_singular_fault {
    GeometryFieldError error_code;
}

$stmac: ($name <- "GeometryAndFieldsStateMachine"; $model <- "finite-state-machines") {
    $states: [$struct:$state_field_grid_uninitialized, $struct:$state_field_metric_christoffel_ready, $struct:$state_field_stencil_diff_evaluating, $struct:$state_field_poisson_fft_solving, $struct:$state_field_helmholtz_hodge_split, $struct:$state_field_theorem_verified, $struct:$state_field_non_manifold_or_singular_fault];
    $init: $struct:$state_field_grid_uninitialized;
    # terminal states (no outgoing transition; events are named signals delivered with `trigger`): $state_field_theorem_verified, $state_field_non_manifold_or_singular_fault

    $transition: (from: $state_field_grid_uninitialized, to: $state_field_metric_christoffel_ready, on: evaluate_curvilinear_scale_factors_h123);
    $transition: (from: $state_field_metric_christoffel_ready, to: $state_field_non_manifold_or_singular_fault, on: coordinate_jacobian_vanishes_at_pole);
    $transition: (from: $state_field_metric_christoffel_ready, to: $state_field_stencil_diff_evaluating, on: compute_4th_order_grad_div_curl);
    $transition: (from: $state_field_stencil_diff_evaluating, to: $state_field_poisson_fft_solving, on: invert_scalar_and_vector_poisson_laplacians);
    $transition: (from: $state_field_poisson_fft_solving, to: $state_field_helmholtz_hodge_split, on: project_irrotational_and_solenoidal_subspaces);
    $transition: (from: $state_field_helmholtz_hodge_split, to: $state_field_theorem_verified, on: verify_orthogonality_and_gauss_stokes_flux);
}

# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_helmholtz_hodge_pipeline"(VectorField[3] F_grid) -> Result[HelmholtzResult, GeometryFieldError] {
    $pl: (serial, SIME) {
        $stage: "compute_divergence_and_curl_sources" {
            # Evaluate div(F) and curl(F) over 3D grid
        }
        $stage: "spectral_poisson_inversion" {
            # Solve laplacian(phi) = -div(F) and laplacian(A) = -curl(F) via 3D FFT
        }
    }
    $ret Ok(FieldOperators::helmholtz_hodge_decompose(F_grid));
}

# F_grid with grid_shape of length != 3 or components not matching grid_shape returns
# Err(GeometryFieldError::ERR_GEOMETRY_FIELD_GRID_SHAPE_MISMATCH) from helmholtz_hodge_decompose_checked (same math, validated entry).
```

## 36.2 Discrete differential geometry on triangle meshes (new; upstream: libigl, CGAL `Surface_mesh`, `trimesh`, `geometry-central`, `PyDEC`)

| Operator | Definition | API |
| :--- | :--- | :--- |
| Cotangent Laplacian | $(Lf)_i=\tfrac12\sum_{j\in N(i)}(\cot\alpha_{ij}+\cot\beta_{ij})(f_j-f_i)$, mass matrix $M$ (barycentric or Voronoi areas) | `cotan_laplacian`, `mass_matrix` |
| Mean/Gaussian curvature | $H_i=\tfrac1{2A_i}\|(Lx)_i\|$ (signed by normal), Gaussian by angle defect $K_i=(2\pi-\sum\theta_{ij})/A_i$ | `mean_curvature`, `gaussian_curvature` |
| Vertex/face normals | area- or angle-weighted | `vertex_normals` |
| Geodesic distance | heat method (Crane et al.): solve $(M-tL)u=\delta$, normalise $-\nabla u$, solve $Lφ=\nabla\cdot X$ | `geodesic_heat_method` |
| Hodge decomposition on meshes | discrete $d_0,d_1$, $\star_0,\star_1,\star_2$; $\mathbf F=d\alpha+\star d\beta+h$ | `hodge_decompose_mesh` |
| Euler characteristic / genus | $\chi=V-E+F$, genus $g=1-\chi/2$ for closed orientable surfaces | `euler_characteristic` |
| Smoothing / remeshing | Laplacian/Taubin smoothing, isotropic remeshing, quadric-error decimation | `taubin_smooth`, `decimate_qem` |

The invariants `d_1 d_0 = 0` and `d_2 d_1 = 0` hold *exactly* (integer incidence matrices), which `DifferentialFormExterior::exterior_derivative` relies on; the Hodge star carries the metric and is the only place where floating-point error enters. Cotangent weights can be negative for non-Delaunay edges; `cotan_laplacian` offers `intrinsic_delaunay <- true` (edge flips on the intrinsic triangulation) to restore positive weights and a maximum principle.

```vetra
$cls: "MeshOperators" {
    $mtd: "cotan_laplacian"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris, bool intrinsic_delaunay <- false) -> Result[SparseMat[float64], GeometryFieldError];
    $mtd: "mass_matrix"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris, bool voronoi <- true) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "mean_curvature"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "gaussian_curvature"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "geodesic_heat_method"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris, &$arr[u32] sources, float64 t_scale <- 1.0) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "euler_characteristic"(&$arr[Arr[u32:3]] tris) -> i64;
}
```

Check values for tests: closed icosphere with 642 vertices has $\chi=2$ ($V=642,E=1920,F=1280$); the integral of Gaussian curvature $\sum K_iA_i=4\pi$ (Gauss–Bonnet) to 1e-12 (angle defect is exact); a unit sphere's mean curvature converges to 1 with $O(h^2)$ error on well-shaped meshes.

---

# 37. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    GeometryMeasure, PlanarMoments2D, FieldOperators, VectorField, CoordSystem
} $from "$std::advmath::fields";

$fn: "entry_geometry_fields_demo"() -> i32 {
    # 1. Exact 2D polygon Shoelace area, perimeter, centroid & moments of inertia
    PlanarMoments2D rect <- GeometryMeasure::polygon_shoelace_area([[0.0, 0.0], [4.0, 0.0], [4.0, 3.0], [0.0, 3.0]]);

    # 2. Verify Gauss Divergence Theorem on a 3D radial vector field F(x,y,z) = [x, y, z] (div F == 3)
    $var: auto lam_1 <- $lambda(p): [p[0], p[1], p[2]];
    VectorField[3] radial_F <- VectorField {
        analytic_fn: Some(lam_1),
        grid_components: None, grid_shape: [], spacing_dx: [], coords: CoordSystem::Cartesian
    };
    (float64 vol_int, float64 surf_flux, float64 err) <- FieldOperators::verify_gauss_divergence_theorem(radial_F, [-1.0, -1.0, -1.0], [1.0, 1.0, 1.0]);
    # Expected: triple integral of div F = 3 * volume(cube side 2) = 24 and outward flux = 6 faces * (1 * area 4) * 1 = 24 -> err ~ 1e-13
    $ret 0;
}
```

### 37.1 Realistic example: KD-tree neighbourhoods feeding a mesh volume, and a Delaunay point-location sweep

```vetra
$import: { KDTree, Delaunay, ConvexHull, Rotation, RigidTransform } $from "$std::advmath::spatial";
$import: { GeometryMeasure } $from "$std::advmath::geometry_measure";

$fn: "scan_registration_demo"(&Mat[float64] scan_a, &Mat[float64] scan_b) -> Result[float64, QhullError] {
    # 1. one Kabsch-aligned rotation estimate between matched point sets
    (Rotation rot, float64 rssd) <- Rotation::align_vectors(scan_a, scan_b, None, false)?;
    RigidTransform t <- RigidTransform::from_components(&[0.0, 0.0, 0.0], &rot);

    # 2. nearest-neighbour residual with a KD-tree: 1 query per point, exact
    Mat[float64] aligned <- t.apply(scan_a, false);
    KDTree tree <- KDTree::new(scan_b, 16);
    ($arr[float64] dd, $arr[i64] ii) <- tree.query(&aligned, 1, 0.0, 2.0);
    $var: auto lam_2 <- $lambda(d): d * d;
    float64 rms <- sqrt(dd.map(lam_2).sum() / dd.len() as float64);

    # 3. convex hull volume of the aligned cloud as a sanity bound
    ConvexHull hull <- ConvexHull::new(&aligned, false)?;
    $if (hull.volume <= 0.0) { $ret Err(QhullError::ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR); }
    $ret Ok(rms);
}
```


---

# 38. COMPLETE API REFERENCE ADDENDUM — DEC EXTERIOR FORMS, EDGE CASES & BENCHMARKS

## 38.1 Missing Structs (`DifferentialFormExterior`, `PoissonHelmholtzEllipticSolver`, `cKDTree`)

```vetra
$type: cKDTree <- KDTree;

$cls: "DifferentialFormExterior" {
    $attr: degree_k: u8;           # 0-form (vertex), 1-form (edge), 2-form (face), 3-form (cell)
    $attr: cochains: $arr[float64];
    $mtd: "exterior_derivative"() -> DifferentialFormExterior;  # d(d(omega)) == 0 identically
    $mtd: "hodge_star"() -> DifferentialFormExterior;
    $mtd: "wedge"(&DifferentialFormExterior rhs) -> DifferentialFormExterior;
}

$cls: "PoissonHelmholtzEllipticSolver" {
    $mtd: "solve_poisson_3d"(&ScalarField[3] rhs, $string bc <- "Dirichlet") -> Result[ScalarField[3], GeometryFieldError];
    $mtd: "solve_helmholtz_3d"(&ScalarField[3] rhs, float64 k_wave) -> Result[ScalarField[3], GeometryFieldError];
}
```

## 38.2 Errors, Execution Classes, Edge Cases, Ownership & Testing

### 38.2.1 Error model

The two error enums are declared where first used: `QhullError` (`@error_band("E12120..E12139")`, 7 variants E12120-E12126) in Section 2A and `GeometryFieldError` (`@error_band("E12140..E12159")`, 10 variants E12140-E12149) in Section 3.1. The former bare names map to codes: `QhullTopologyError` -> E12120, `PointsCollinearOrCoplanar` -> E12121, `PrecisionDegeneracy` -> E12122, `OpenNonWatertightMesh` -> E12140, `SingularCoordinateJacobian` -> E12141, `NonConservativeCurlNonZero` -> E12142, `PoissonNeumannCompatibilityViolated` -> E12143.

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `QhullError` -> `@error_band("E12120..E12139")`; `GeometryFieldError` -> `@error_band("E12140..E12159")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

### 38.2.2 Execution classes

| API group | Class | Complexity | Memory tier |
| :--- | :--- | :--- | :--- |
| Mensuration closed forms, shoelace, predicates, point-in-polygon, `Rotation`/`RigidTransform` ops | `COMPUTE` | $O(1)$..$O(n)$ | stack / `$tier0_cache` |
| `KDTree`/`BallTree` build and query, distance matrices | `COMPUTE` (sync entry); `KDTree::query_async`, `cdist_async` are `ASYNC` | build $O(N\log N)$ | `$tier2_dram` for data, `$tier0_cache` for the top tree levels |
| `Delaunay`/`ConvexHull`/`Voronoi`/`HalfspaceIntersection` | `COMPUTE`; async twins above 2^20 points | as Section 2A.2 | `$tier2_dram` |
| Field operators pointwise | `COMPUTE` | $O(1)$ per point (stencil) | stack |
| Grid operators, `helmholtz_hodge_decompose`, Poisson/Helmholtz solves | `COMPUTE`; `*_async` above 256^3 | $O(N\log N)$ FFT / $O(N)$ multigrid | `$tier2_dram`, slabs in `$tier1_vram` on GPU targets |
| `mesh_signed_volume_area_async`, `sdf_implicit_volume_area` huge grids | `ASYNC` | $O(T)$ / $O(N^3)$ | `$tier2_dram` |
| SYNC-GATE | none | - | - |

### 38.2.3 Edge cases

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `mesh_signed_volume_area` on open/non-manifold mesh | `is_watertight_manifold = false` (or `GeometryFieldError::ERR_GEOMETRY_FIELD_OPEN_NON_WATERTIGHT_MESH` when `strict <- true`) | Checks every edge has exactly 2 oppositely oriented half-edges |
| `CylindricalRhoPhiZ` at `rho == 0` / `SphericalRThetaPhi` at `sin(theta) == 0` | `GeometryFieldError::ERR_GEOMETRY_FIELD_SINGULAR_COORDINATE_JACOBIAN` | Guarded via `min_jacobian_det > 1e-15` |
| `Delaunay` / `ConvexHull` on collinear/coplanar points | `Err(QhullError::ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR)` | Pass `QhullOptions.joggle <- true` if degenerate input is expected |
| `KDTree::new` / `query` | `O(N log N)` build, `O(log N)` query (low `d`) | Falls back to brute-force SIMD scan for `d > 20` |
| `KDTree::query` with `k > n` | missing neighbours reported as `ii = n` and `dd = +Inf` (SciPy convention) | no error |
| Query dimension mismatch | `Err(ERR_QHULL_DIMENSION_MISMATCH)` | |
| NaN coordinate in any build | `Err(ERR_QHULL_INVALID_INPUT)` | queries with NaN return `+Inf` distance and index `n` |
| `Voronoi` of < d+1 points | `Err(ERR_QHULL_INVALID_INPUT)` | unbounded regions use index `-1` in `regions` (SciPy) |
| `HalfspaceIntersection` with an interior point on a boundary | `Err(ERR_QHULL_INTERIOR_POINT_INVALID)` | |
| `Rotation::from_matrix` non-orthogonal | orthogonalised by SVD polar decomposition (closest rotation), `det < 0` -> `Err(ERR_QHULL_INVALID_INPUT)` | |
| `Slerp` times outside the key range | `Err(ERR_QHULL_INVALID_INPUT)` unless `extrapolate <- clamp` | |
| `polygon_shoelace_area` with `< 3` vertices | `Err(ERR_GEOMETRY_FIELD_DEGENERATE)` for the `Result` entry points; the plain-struct API returns area 0 | |
| `solve_poisson_3d` Neumann with incompatible RHS | `Err(ERR_GEOMETRY_FIELD_POISSON_NEUMANN_COMPATIBILITY)` | |
| `is_conservative` on a field with non-zero curl | returns `false`; `recover_scalar_potential` returns `Err(ERR_GEOMETRY_FIELD_NON_CONSERVATIVE_CURL_NONZERO)` | |

### 38.2.4 Thread-safety, ownership and determinism

`KDTree`, `BallTree`, `Delaunay`, `Voronoi`, `ConvexHull`, and `Rotation` are immutable after construction and `$sync`-safe for concurrent queries across `$worker_pool` threads (`add_points` requires `&mut` and is single-writer). Field operators are stateless. Qhull-class construction is deterministic for a fixed input order and option set (Quickhull outermost-point selection uses index tie-breaks, and the exact predicates remove any floating-point branching difference between x86-64 and ARM64).

### 38.2.5 Tests and benchmarks

```vetra
$test: "advmath_geometry_fields_and_spatial_smoke" {
    $var: PlanarMoments2D sq <- GeometryMeasure::polygon_shoelace_area([[0.0, 0.0], [2.0, 0.0], [2.0, 2.0], [0.0, 2.0]]);
    assert_true(abs(sq.area - 4.0) < 1e-12);
    assert_true(abs(sq.centroid[0] - 1.0) < 1e-12 && abs(sq.centroid[1] - 1.0) < 1e-12);

    $var: Rotation r <- Rotation::from_euler("z", [1.5707963267948966]);
    $var: Mat[float64] v_out <- r.apply(&Mat::from_rows([[1.0, 0.0, 0.0]]), false);
    assert_true(abs(v_out[0, 1] - 1.0) < 1e-12);
}

$test: "advmath_geometry_orient2d_exact" {
    # nearly collinear points where naive float evaluation returns the wrong sign
    assert_eq(GeometryPredicates::orient2d([0.5, 0.5], [12.0, 12.0], [24.0, 24.0]), 0);
    assert_eq(GeometryPredicates::orient2d([0.0, 0.0], [1.0, 0.0], [0.0, 1.0]), 1);
}

$test: "advmath_geometry_mesh_cube_volume" {
    ($arr[Arr[float64:3]] v, $arr[Arr[u32:3]] t) <- unit_cube_mesh();
    MeshVolumeMoments3D m <- GeometryMeasure::mesh_signed_volume_area(&v, &t);
    assert_true(abs(m.signed_volume - 1.0) < 1e-14 && abs(m.surface_area - 6.0) < 1e-14 && m.is_watertight_manifold);
}

$test: "advmath_kdtree_matches_bruteforce" {
    Mat[float64] pts <- random_mat(5000, 3, 11);
    KDTree tree <- KDTree::new(&pts, 10);
    ($arr[float64] dd, $arr[i64] ii) <- tree.query(&pts, 2, 0.0, 2.0);   # k = 2: nearest is the point itself
    $var: auto lam_3 <- $lambda(d): d == 0.0;
    assert_true(dd.iter().take_every(2).all(lam_3));
}

$test: "advmath_hodge_periodic_orthogonality" {
    HelmholtzResult r <- FieldOperators::helmholtz_hodge_decompose_checked(test_periodic_field(64)).unwrap();
    assert_true(r.orthogonality_residual < 1e-12);
}

$bench: "kdtree_build_1m_3d"(iterations: 5, warmup: 1) {
    black_box(KDTree::new(&pts_1m_3d, 10));
}

$bench: "kdtree_query_1m_k8"(iterations: 5, warmup: 1) {
    black_box(tree_1m.query(&queries_1m, 8, 0.0, 2.0));
}

$bench: "orient2d_filtered"(iterations: 100_000_000, warmup: 1_000_000) {
    black_box(GeometryPredicates::orient2d(a_pt, b_pt, c_pt));
}
```

### 38.3 Upstream parity table and migration

| Upstream | Item | Vetra |
| :--- | :--- | :--- |
| Python `scipy.spatial` | `KDTree`, `cKDTree`, `Delaunay`, `ConvexHull`, `Voronoi`, `SphericalVoronoi`, `HalfspaceIntersection`, `Rectangle`, `distance_matrix`, `minkowski_distance(_p)`, `procrustes`, `tsearch`, `geometric_slerp` | Section 2A (complete) |
| Python `scipy.spatial.distance` | `pdist`, `cdist`, `squareform`, `is_valid_dm/y`, `num_obs_*`, 22 metrics, `directed_hausdorff` | Section 2A, 2A.1 (`kulsinski`, `wminkowski` removed upstream: not provided) |
| Python `scipy.spatial.transform` | `Rotation` (all constructors/converters), `Slerp`, `RotationSpline`, `RigidTransform` | Section 2A |
| Python `sklearn.neighbors` | `KDTree`, `BallTree`, `KernelDensity` | Section 2A (`BallTree`) |
| Python Shapely/GEOS, Java JTS, C++ Boost.Geometry, CGAL, Rust `geo` | predicates, polygon booleans, offsets, triangulation, min bounding, distances | Section 1.3 (3D Nef polyhedra, arrangements, alpha shapes: not provided) |
| C++ libigl / Rust `geometry-central` / Python `trimesh` | cotan Laplacian, curvature, heat-method geodesics, normals | Section 3.2 |
| C++ Eigen `Geometry`, Boost.QVM | quaternion/rotation utilities | `Rotation`, `RigidTransform` |
| Python `numpy`/`scipy.integrate`/`scipy.ndimage` | arc length by `quad`, `ndimage.laplace`, `np.gradient` | `arc_length_frenet`, `FieldOperators::laplacian`, stencils of Section 2.3 |
| Python `findiff`, Dedalus, `pyfftw`-based projections | Helmholtz-Hodge, spectral derivatives | Sections 2.2, 2.3 |
| Python SymPy `vector`, `sympy.diffgeom` | curvilinear operators, differential forms | Section 2.1, 3 (symbolic form algebra not provided; numeric DEC) |
| Java Apache Commons Math `geometry`, JTS `DistanceOp` | Euclidean/spherical geometry | Section 1.3 |
| Not provided | mesh generation (TetGen/gmsh class), 3D polyhedral booleans (CGAL Nef), alpha-shapes, persistent homology | out of scope |

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `curl`, `divergence` | field, coords | field | `DimMismatch` | numeric stencil | [curl](../../adv-math-calc/calculus/vector-calc/curl/curl.md), [divergence](../../adv-math-calc/calculus/vector-calc/divergence/divergence.md) |
| `polytope_info`, `matroid_rank` | structure | invariants | `Degenerate` | none | [discrete-geometry](../../adv-math-calc/discrete/math/discrete-geometry/discrete-geometry-matroids.md) |

# 39. ROOT FINDING, SEARCHING & OPTIMIZATION ($std::advmath::roots, optimize)

- **NOTE**: Member #5 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::roots`, `$std::advmath::optimize` (complete **`scipy.optimize`** parity), and `$std::advmath::odr` (complete **`scipy.odr`** orthogonal distance regression).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders are never used in library code.
- **NOTE (execution model)**: every solver method is pure-local `COMPUTE` on the calling routine (no parking, no gate); every entry point named in Section 6.1 has an `*_async` twin returning `$handle[Result[T, RootsOptimizeError]]` that completes through `$intr`/`$intr_cycle` and honours a `CancelToken`/`SolverBudget` ([umbrella Section 2.3](std-advanced-math-library.md)). Population solvers (`cma_es`, `differential_evolution`, `particle_swarm`, `nsga2_multiobjective`) evaluate candidates in parallel on the `$worker_pool` and join with a `$wait_group`; they never park an OS thread. There is no user-callable `SYNC-GATE` in this package.
- **NOTE (memory)**: iterates, gradients and L-BFGS history (`2 m n` floats) live in `$vmem.$tier0_cache` when they fit in 32 KiB and in `$tier2_dram` otherwise; DL-optimizer state (`$preg` buffers) is owned by the `$param` placement (`$tier1_vram` / `$tier0_cache`, [`containers-and-constants.md`](../../conventions/containers-and-constants.md)); MILP node pools and BayesOpt Gram matrices use `$tier2_dram` (spilling to `$tier3_cxl` above a configurable cap).
- > **PENDING CONVENTION (R2-D1-06)**: parameter-borrow spelling `$mut T x` and `$static $mtd:` follow the dominant corpus usage; the owner has not yet fixed the receiver/borrow notation. See `gaps/D1.md` (also R2-D1-05 for matrix helper names).

---

## 39.0 Sub-table of contents

40. [Root finding: 1D bracketed, open/high-order, polynomial & multivariate](#1-root-finding--1d-bracketed-openhigh-order-polynomial--multivariate-stdadvmathroots)
41. [Deterministic, constrained & global search / optimisation](#2-deterministic-constrained--global-search--optimization-stdadvmathoptimize)
42. [KKT certificates, strong Wolfe line search & formal `$stmac`](#3-kkt-optimality-certificates-strong-wolfe-line-search--formal-stmac-specification)
43. [End-to-end worked examples](#4-end-to-end-worked-examples)
44. [Algorithm reference tables](#5-algorithm-reference-tables-orders-defaults-stopping-rules)
45. [Complete API reference addendum: trust-region, MILP, elementwise finders, errors, benchmarks](#6-complete-api-reference-addendum--trust-region-milp-edge-cases--benchmarks)
46. [Migration table](#7-migration-table-c--c--java--python--rust---vetra)

---

# 40. ROOT FINDING — 1D BRACKETED, OPEN/HIGH-ORDER, POLYNOMIAL & MULTIVARIATE (`$std::advmath::roots`)

| Root-Finding Class | Available Algorithms | Convergence Order / Guarantees |
| :--- | :--- | :--- |
| **1D Bracketed ($f(a)f(b)\le 0$)** | `Bisection` ($p=1$), `RegulaFalsiIllinois`, `RegulaFalsiAndersonBjorck`, `Ridders`, **`BrentQ`**, **`TOMS748`** | Guaranteed convergence; `BrentQ` / `TOMS748` achieve superlinear $\approx 1.84$–$2.7\times$ with zero failures |
| **1D Open & High-Order** | `Secant` ($1.618$), **`NewtonRaphson`** ($p=2$), **`Halley`** ($p=3$, uses $f, f', f''$), **`Householder`** ($p=d+1$), `Steffensen` ($p=2$ deriv-free), `Muller` (complex) | Rapid local convergence with safe guarded step fallback; supports `Dual64`/`HyperDual` exact derivs |
| **All-Roots Polynomial Solvers** | `CompanionQR` (Francis eigen), **`AberthEhrlich`**, **`Laguerre`**, `Bairstow` (real quad factors), **`SturmRealIsolation`** | Finds *all* $N$ complex/real roots simultaneously (cubic local convergence in `AberthEhrlich`) |
| **Multivariate Non-Linear $F(\mathbf{x})=\mathbf{0}$**| `MultivarNewton` (Armijo damped), **`BroydenGood` / `BroydenBad`**, **`PowellHybrid` (`hybr`/`hybrj`)**, **`LevenbergMarquardt`**, `AndersonMixing`, `NewtonKrylov`, `DfSane`, **`ArcLengthHomotopy`** | Trust-region dogleg globalized convergence + continuation tracking past turning-point bifurcations |
| **Fixed point $x = g(x)$** | `Picard`, `AitkenDelta2`, `SteffensenFixedPoint` (the `scipy.optimize.fixed_point` accelerator) | linear / quadratic (Steffensen) |

```vetra
$enum: RootMethod1D   {
    Bisection, RegulaFalsiIllinois, RegulaFalsiAndersonBjorck, Ridders, BrentQ, TOMS748,
    Secant, NewtonRaphson, SafeguardedNewton, Halley, HouseholderOrder4, Steffensen, MullerComplex
}
$enum: PolyRootMethod { AberthEhrlich, CompanionMatrixQR, LaguerreDeflate, BairstowRealQuad, JenkinsTraub }
$enum: RootMethodND   {
    MultivarNewtonArmijo, BroydenGood, BroydenBad, PowellHybridTrustRegion, LevenbergMarquardtSystem,
    AndersonMixing, NewtonKrylov, DfSane, ArcLengthContinuation
}
$enum: FixedPointMethod { Picard, AitkenDelta2, SteffensenFixedPoint }

$struct: RootResults {                          # scipy.optimize.RootResults parity
    float64 root;
    u64 iterations;
    u64 function_calls;
    bool converged;
    ConvergenceStatus flag;
}

$cls: "RootFinder1D" {
    $mtd: "solve_bracket"(Fn[float64(float64)] f, float64 a, float64 b, RootMethod1D method <- RootMethod1D::BrentQ, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_bracket_async"(Fn[float64(float64)] f, float64 a, float64 b, RootMethod1D method <- RootMethod1D::BrentQ, SolverTolerance tol <- default, Option[CancelToken] cancel <- None) -> $handle[Result[SolverReport[float64], RootsOptimizeError]];
    $mtd: "solve_newton_dual"(Fn[Dual64(Dual64)] f_dual, float64 x0, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_newton_safeguarded"(Fn[Dual64(Dual64)] f_dual, float64 a, float64 b, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];   # Newton step inside the bracket, bisection when it leaves (rtsafe)
    $mtd: "solve_halley"(Fn[HyperDual(HyperDual)] f_hdual, float64 x0, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_secant"(Fn[float64(float64)] f, float64 x0, float64 x1, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_muller"(Fn[cmplx-float64(cmplx-float64)] f, cmplx-float64 x0, cmplx-float64 x1, cmplx-float64 x2, SolverTolerance tol <- default) -> Result[SolverReport[cmplx-float64], RootsOptimizeError];
    $mtd: "isolate_all_brackets"(Fn[float64(float64)] f, float64 x_min, float64 x_max, u32 subdivisions <- 256u) -> $arr[(float64 a, float64 b)];
    $mtd: "expand_bracket"(Fn[float64(float64)] f, float64 x0, float64 initial_step <- 0.1, float64 growth <- 1.6, u32 max_expansions <- 60u) -> Result[(float64, float64), RootsOptimizeError];   # outward geometric search for a sign change
    $mtd: "fixed_point"(Fn[float64(float64)] g, float64 x0, FixedPointMethod method <- FixedPointMethod::SteffensenFixedPoint, SolverTolerance tol <- default) -> Result[RootResults, RootsOptimizeError];
}

# Coefficient order: every `coeffs_desc` argument below is DESCENDING (highest degree first, as numpy.roots); the ascending-order `Poly[T]` of std-linalg-polynomials-library.md converts with `Poly::to_desc()` / `Poly::from_desc()` (O(d) reverse).
$cls: "PolyRootSolver" {
    $mtd: "solve_all"(&$arr[cmplx-float64] coeffs_desc, PolyRootMethod method <- PolyRootMethod::AberthEhrlich) -> Result[$arr[cmplx-float64], RootsOptimizeError];
    $mtd: "aberth_ehrlich"(&$arr[float64] real_coeffs_desc) -> Result[$arr[cmplx-float64], RootsOptimizeError];
    $mtd: "sturm_real_root_count"(&$arr[float64] coeffs_desc, float64 a, float64 b) -> u32;
    $mtd: "descartes_sign_changes"(&$arr[float64] coeffs_desc) -> u32;              # upper bound on positive real roots
    $mtd: "root_bounds"(&$arr[cmplx-float64] coeffs_desc) -> (float64 cauchy_upper, float64 fujiwara_upper, float64 lower_bound);
    $mtd: "squarefree_part"(&$arr[float64] coeffs_desc) -> $arr[float64];            # Yun: p / gcd(p, p'); detects multiplicities
    $mtd: "polish_roots"(&$arr[cmplx-float64] coeffs_desc, &$arr[cmplx-float64] approx_roots, u32 newton_steps <- 3u) -> $arr[cmplx-float64];
    $mtd: "solve_in_precision"(&$arr[float64] coeffs_desc, MultiPrecisionContext ctx) -> Result[$arr[cmplx-float64], RootsOptimizeError];   # for Wilkinson-type ill-conditioning
}

$cls: "RootFinderND" {
    $mtd: "solve_system"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x0, RootMethodND method <- RootMethodND::PowellHybridTrustRegion, SolverTolerance tol <- default, JacobianSource jac <- JacobianSource::ForwardAD) -> Result[SolverReport[$arr[float64]], RootsOptimizeError];
    $mtd: "solve_system_async"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x0, RootMethodND method <- RootMethodND::PowellHybridTrustRegion, SolverTolerance tol <- default, Option[CancelToken] cancel <- None) -> $handle[Result[SolverReport[$arr[float64]], RootsOptimizeError]];
    $mtd: "track_homotopy"(Fn[$arr[float64](&$arr[float64], float64)] H_x_lambda, &$arr[float64] x0_at_0, float64 lambda_end <- 1.0) -> Result[$arr[(float64 lambda, $arr[float64] x)], RootsOptimizeError];
}
```

## 40.1 1D method details and selection

| Method | Order `p` / evals per iter -> efficiency index | Needs | Failure modes | Defaults |
| :--- | :--- | :--- | :--- | :--- |
| `Bisection` | 1 (halves the bracket) / 1 eval -> 1 | bracket | none | iteration count `ceil(log2((b - a) / tol_x))`, `tol_x = abs_tol + rel_tol |x|` |
| `RegulaFalsiIllinois` | 1.442 / 1 | bracket | none (Illinois halves the stale endpoint's `f` weight) | |
| `RegulaFalsiAndersonBjorck` | ~1.7 / 1 | bracket | none | |
| `Ridders` | 2 per iter, 2 evals -> `sqrt(2) = 1.414` | bracket | none; requires `f` real-valued | |
| `BrentQ` | superlinear (inverse quadratic interpolation + secant + bisection safeguard) | bracket | none; worst case `<= (log2((b-a)/tol))^2` evals | `xtol = abs_tol`, `rtol = max(rel_tol, 4 eps)` |
| `TOMS748` | asymptotic efficiency `1.6511` (4 evals per 3.. cycle: Alefeld–Potra–Shi) | bracket | none; fewest evals of bracketing methods on smooth `f` | |
| `Secant` | `(1 + sqrt 5)/2 = 1.618` / 1 | two starts | divergence, `f(x1) = f(x0)` -> `ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE` | |
| `NewtonRaphson` | 2 / 1 `f` + 1 `f'` (AD: dual number, `~2x` cost) -> `1.414` | `f'` (`Dual64`) | overshoot, `f' = 0`, cycles | |
| `SafeguardedNewton` | 2 locally, bisection fallback | bracket + `f'` | none | |
| `Halley` | 3 / `f`, `f'`, `f''` (`HyperDual` gives both in one pass) -> `1.442` | `f''` | as Newton | |
| `HouseholderOrder4` | 4 / `f, f', f'', f'''` | derivatives | as Newton | `d` selectable (`p = d + 1`) |
| `Steffensen` | 2 / 2 evals, derivative-free -> `1.414` | start | stalls when `g'(x*) = 1` | |
| `MullerComplex` | `1.839` / 1 | three starts | complex arithmetic only; real roots may drift off axis -> polished | |

**Multiple roots.** For a root of multiplicity `m > 1`, Newton degrades to linear convergence with rate `(m-1)/m`; the library detects this when successive error ratios stay `> 0.45` over 5 iterations, estimates `m = round(1 / (1 - r))`, switches to the modified step `x - m f/f'` (restores order 2), and reports `RootResults.flag = Converged` with a warning counter `roots.multiplicity_detected`. Bracketing methods cannot find an even-multiplicity root (no sign change): `solve_bracket` then returns `ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN`; use `expand_bracket` on `f'` or `squarefree_part` for polynomials.

**Bracket validity.** `solve_bracket(f, a, b)` evaluates `f(a)`, `f(b)`: `f(a) == 0` or `f(b) == 0` returns that endpoint after exactly 2 evaluations; same signs (`f(a) f(b) > 0`) -> `ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN`; NaN at an endpoint -> `ERR_ROOTS_OPTIMIZE_NONFINITE_OBJECTIVE`; `a > b` is swapped silently. Discontinuous `f` with a sign change (e.g. `1/x` on `[-1, 1]`) converges to the *discontinuity*, which is reported with `residual_norm > tol` and `estimated_error` small - callers must check `residual_norm`.

## 40.2 Polynomial roots: algorithms, bounds and conditioning

- **`AberthEhrlich`** (default for all-roots): simultaneous iteration `z_i <- z_i - w_i / (1 - w_i * sum_{j != i} 1/(z_i - z_j))`, `w_i = p(z_i)/p'(z_i)`; local order 3; initial approximations on a circle of radius from the Cauchy/Fujiwara bound with a non-symmetric angular offset (avoids symmetric stagnation); `O(n^2)` per sweep, `~10-20` sweeps for well-separated roots; stopping when every `|p(z_i)| <= 4 n eps * sum |a_k| |z_i|^k` (a backward-error criterion, tighter than the residual test).
- **`CompanionQR`**: eigenvalues of the balanced companion matrix by Francis double-shift QR (`O(n^3)`, backward stable in the coefficient norm); robust default for `n <= 20`; the balancing step is mandatory (accuracy of small roots).
- **`LaguerreDeflate`**: cubic convergence for simple real roots, almost globally convergent; deflation error growth is mitigated by forward/backward deflation chosen by root magnitude and by final polishing against the original polynomial.
- **`JenkinsTraub`** (three-stage `CPOLY`/`RPOLY`): the production general-purpose solver for large degree (`n > 50`), `O(n^2)`.
- **`BairstowRealQuad`**: real quadratic factors of real polynomials, locally quadratic; fails near complex conjugate multiple roots.
- **Counting/isolation**: `sturm_real_root_count(p, a, b)` is exact (Sturm sequence with sign counting on the squarefree part); `descartes_sign_changes` gives an upper bound for positive roots with equal parity.
- **Bounds**: Cauchy `1 + max |a_k / a_n|`, Fujiwara `2 max(|a_{n-1}/a_n|, |a_{n-2}/a_n|^{1/2}, ..., |a_0/(2 a_n)|^{1/n})` (the latter is sharper); the lower bound is the Cauchy bound of the reversed polynomial.
- **Ill-conditioning**: the Wilkinson polynomial `prod_{k=1}^{20} (x - k)` has root condition numbers of order `10^13`-`10^14` (largest near roots 14-16); `Float64` retains almost no correct digits in the middle roots for `n = 20` when the coefficients are rounded. `solve_in_precision` runs the solver in `MultiPrecisionContext` (`>= 128` bits recommended) and rounds at the end. A `SolverReport.condition_number_est > 1e14` triggers the umbrella's automatic promotion ([umbrella Section 5.3](std-advanced-math-library.md)).
- **Multiplicities**: `squarefree_part` (Yun) and `polish_roots` cluster roots with `|z_i - z_j| < 10 * (n eps)^{1/m}` into multiplicity-`m` groups; the clustered root is reported with its multiplicity in `SolverReport` metadata.

## 40.3 Multivariate methods

| `RootMethodND` | Update / step | Jacobian | Globalisation | Best for |
| :--- | :--- | :--- | :--- | :--- |
| `MultivarNewtonArmijo` | solve `J dx = -F`, backtrack `||F(x + a dx)|| <= (1 - c a)||F||`, `c = 1e-4` | exact/AD/FD | Armijo line search on `||F||^2` | smooth, good start |
| `BroydenGood` / `BroydenBad` | rank-1 secant update of `J` (good) or `J^-1` (bad) | initial FD/AD, then updates | line search | expensive `F`, moderate `n` |
| `PowellHybridTrustRegion` (`hybr`/`hybrj`) | dogleg between Newton and steepest-descent (Cauchy) steps, `MINPACK` | FD (`hybr`) or exact (`hybrj`), Broyden updates | trust region `delta` | **default**, `n <= 1000` |
| `LevenbergMarquardtSystem` (`lm`) | `(J^T J + mu D^T D) dx = -J^T F` | exact/FD | adaptive `mu` | over/under-determined, rank-deficient |
| `AndersonMixing` (`anderson`) | `x_{k+1} = x_k + beta F_k - sum gamma_i ...` over a window `m = 5` | none | none | fixed-point style maps, large `n` |
| `NewtonKrylov` (`krylov`) | inexact Newton with GMRES, forcing term `eta_k` (Eisenstat–Walker) | matrix-free `J v` (AD directional) | line search | `n > 10^4`, PDE discretisations |
| `DfSane` | spectral residual method, derivative-free, nonmonotone line search | none | nonmonotone | very large `n`, no `J` |
| `ArcLengthContinuation` | pseudo-arclength predictor-corrector (Keller) on `H(x, lambda) = 0` | exact/AD | step control on arclength | turning points, bifurcations |

`track_homotopy(H, x0, lambda_end)` returns the branch as `(lambda, x)` pairs; `lambda` is non-monotone at fold points, which is why the interface is arclength-parameterised. Termination: `lambda_end` crossed, a singular `[H_x | H_lambda]` (branch point -> `ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE`), or the step size underflows.

---

# 41. DETERMINISTIC, CONSTRAINED & GLOBAL SEARCH / OPTIMIZATION (`$std::advmath::optimize`)

## 41.1 Optimization Families & Mathematical Programming
| Optimization Category | Algorithms & Methods | Handles |
| :--- | :--- | :--- |
| **1D & Derivative-Free N-D** | `GoldenSection`, `Brent1D`, `BoundedBrent`, **`NelderMead`**, **`Powell`**, `COBYLA`, `COBYQA` | Unimodal 1D & noisy non-differentiable functions |
| **First-Order & Quasi-Newton** | `GradientDescent` (Armijo/Wolfe), `ConjugateGradient` (`FR`/`PR`/`HS`), **`L-BFGS`** / **`BFGS`**, `NewtonCG`, `TrustRegionNewton` (`dogleg`, `trust-ncg`, `trust-exact`, `trust-krylov`), **`AdamW`** | Smooth & large-scale $n \sim 10^6$ problems with `RevTape` gradients |
| **Non-Linear Least Squares** | **`GaussNewton`**, **`LevenbergMarquardt`** (`curve_fit` with `Linear`, `Huber`, `SoftL1`, `Cauchy` robust losses), `TrustRegionReflective` (`trf`), `Dogbox` | Curve/surface model fitting & sensor calibration |
| **Linear, Convex & Constrained** | **`LP`** (`RevisedSimplex` / `MehrotraInteriorPoint`), **`QP` / `ADMM`**, **`SLSQP`**, **`ALM`** (Augmented Lagrangian), `InteriorPoint`, `trust-constr`, `MILP` Branch-and-Bound, `NNLS`, `BoundedLSQ` | Linear/quadratic equality $h(x)=0$, inequality $g(x)\le 0$, box & integer vars |
| **Combinatorial** | `LinearSumAssignment` (Jonker–Volgenant), `QuadraticAssignment` (`FAQ`, `2opt`), `IsotonicRegressionPAVA` | assignment, matching, monotone fits |
| **Global Search & Metaheuristics**| `MultistartSobol`, **`SimulatedAnnealing` (Dual)**, **`DifferentialEvolution`**, **`CMAES`**, **`ParticleSwarm` (`PSO`)**, **`NSGA2` (Multi-Objective Pareto)**, **`BayesianOpt` (GP + EI/UCB)**, `Basinhopping`, `SHGO`, `DIRECT`, `Brute` | Non-convex multi-modal black-box search & Pareto trade-off fronts |

```vetra
$enum: LocalOptMethod  {
    NelderMead, Powell, ConjugateGradPR, ConjugateGradFR, ConjugateGradHS, BFGS, LBFGS, NewtonCG,
    TrustRegionNewton, TrustRegionExact, TrustRegionKrylov, TrustConstr, AdamW, SLSQP, AugmentedLagrangian,
    COBYLA, COBYQA, TNC
}
$enum: RobustLossKind  { L2Standard, Huber, SoftL1, Cauchy, Arctan }
$enum: LeastSquaresMethod { TrustRegionReflective, Dogbox, LevenbergMarquardtMinpack }
$enum: GlobalOptMethod { MultistartSobol, DualSimulatedAnnealing, DifferentialEvolution, CMAES, ParticleSwarmPSO, Nsga2Pareto, BayesianGaussianProcess, Basinhopping, Shgo, Direct, Brute }
$enum: DeStrategy { Best1Bin, Best1Exp, Rand1Bin, Rand1Exp, RandToBest1Bin, Best2Bin, Rand2Bin, CurrentToBest1Bin }
$enum: AcquisitionFn { ExpectedImprovement, UpperConfidenceBound, ProbabilityOfImprovement, LogEi }
$enum: LinprogMethod { HighsAuto, HighsDualSimplex, HighsInteriorPoint }

$struct: OptConstraints {
    $arr[Fn[float64(&$arr[float64])]] eq_h;         # h_i(x) == 0
    $arr[Fn[float64(&$arr[float64])]] ineq_g;       # g_j(x) <= 0
    $opt[$arr[float64]] lower_bounds;
    $opt[$arr[float64]] upper_bounds;
}

$struct: OptResult {
    $arr[float64] x_opt;
    float64 fun_val;
    $arr[float64] grad_at_opt;
    $arr[float64] lagrange_multipliers;
    ConvergenceStatus status;
    u64 nit; u64 nfev;
    u64 njev; u64 nhev;                              # gradient / Hessian(-vector) evaluations
    Option[Mat[float64]] hess_inv;                   # BFGS dense inverse Hessian estimate (L-BFGS: operator form via LbfgsInvHessProduct)
}

$cls: "LocalOptimizer" {
    $mtd: "minimize_1d"(Fn[float64(float64)] f, float64 a, float64 b, $string method <- "Brent1D") -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "minimize"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, LocalOptMethod method <- LocalOptMethod::LBFGS, OptConstraints cons <- default, SolverTolerance tol <- default, JacobianSource grad <- JacobianSource::ReverseAD) -> Result[OptResult, RootsOptimizeError];
    $mtd: "minimize_async"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, LocalOptMethod method <- LocalOptMethod::LBFGS, OptConstraints cons <- default, SolverTolerance tol <- default, Option[CancelToken] cancel <- None) -> $handle[Result[OptResult, RootsOptimizeError]];
    $mtd: "least_squares"(Fn[$arr[float64](&$arr[float64])] residual_r, &$arr[float64] x0, RobustLossKind loss <- RobustLossKind::L2Standard, float64 f_scale <- 1.0, LeastSquaresMethod method <- LeastSquaresMethod::TrustRegionReflective, Option[&Bounds] bounds <- None) -> Result[OptResult, RootsOptimizeError];
    $mtd: "linprog"(&$arr[float64] c, Mat[float64] A_ub, &$arr[float64] b_ub, Mat[float64] A_eq <- default, &$arr[float64] b_eq <- default, LinprogMethod method <- LinprogMethod::HighsAuto) -> Result[OptResult, RootsOptimizeError];
    $mtd: "quadprog"(Mat[float64] H_psd, &$arr[float64] c, Mat[float64] A_ineq, &$arr[float64] b_ineq, $string solver <- "ADMM") -> Result[OptResult, RootsOptimizeError];
}

$cls: "GlobalOptimizer" {
    $mtd: "cma_es"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, float64 sigma0 <- 0.3, u64 max_evals <- 10000u, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "differential_evolution"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, u32 pop_mult <- 15u, DeStrategy strategy <- DeStrategy::Best1Bin, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "simulated_annealing"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, &$arr[float64] lo, &$arr[float64] hi, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "particle_swarm"(Fn[float64(&$arr[float64])] f, &$arr[float64] lo, &$arr[float64] hi, u32 swarm_size <- 64u, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "bayesian_optimize"(Fn[float64(&$arr[float64])] expensive_f, &$arr[float64] lo, &$arr[float64] hi, u32 budget_evals <- 50u, AcquisitionFn acq <- AcquisitionFn::ExpectedImprovement, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "nsga2_multiobjective"(Fn[$arr[float64](&$arr[float64])] objectives_f, &$arr[float64] lo, &$arr[float64] hi, u32 pop_size <- 100u, u32 generations <- 250u, u64 seed <- 0u) -> Result[($arr[$arr[float64]] pareto_x, $arr[$arr[float64]] pareto_objs), RootsOptimizeError];
    $mtd: "cma_es_async"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, float64 sigma0 <- 0.3, u64 max_evals <- 10000u, u64 seed <- 0u, Option[CancelToken] cancel <- None) -> $handle[Result[OptResult, RootsOptimizeError]];
}

$export: {
    RootMethod1D, PolyRootMethod, RootMethodND, FixedPointMethod, RootResults, RootFinder1D,
    PolyRootSolver, RootFinderND, LocalOptMethod, RobustLossKind, LeastSquaresMethod,
    GlobalOptMethod, DeStrategy, AcquisitionFn, LinprogMethod, OptConstraints, OptResult, LocalOptimizer,
    OptimizeResult, Bounds, LinearConstraint, NonlinearConstraint, HessianUpdateStrategy, BFGS, SR1, LbfgsInvHessProduct,
    SciPyOptimizeSuite, ODR, OdrModel, OdrData, OdrRealData, OdrOutput, OdrJob, OdrError,
    CoordinateDescentMl, StochasticGradientSolver, LiblinearDualCd, SmoQuadraticSolver,
    FirstOrderDlOptimizerKernels, LrScheduleMathKernels,
    GlobalOptimizer, LineSearchStrategy, TrustRegionSubproblem, KktOptimalityCertificate,
    MilpBranchAndBoundSpec, RootsOptimizeError, $state_opt_uninitialized, $state_opt_bracket_narrowing,
    $state_opt_wolfe_line_searching, $state_opt_quasi_newton_lbfgs, $state_opt_sqp_kkt_active_set, $state_opt_kkt_stationary_converged,
    $state_opt_infeasible_or_unbounded_fault, RootAndOptimizationStateMachine, execute_constrained_slsqp_pipeline
};
```

## 41.2 Canonical `scipy.optimize` & `scipy.odr` Parity (`$std::advmath::optimize`, `$std::advmath::odr`)

```vetra
$struct: OptimizeResult { $arr[float64] x; bool success; i32 status; str message; float64 fun; $arr[float64] jac; usize nfev; usize njev; usize nhev; usize nit; Option[Mat[float64]] hess_inv; }
$struct: Bounds { $arr[float64] lb; $arr[float64] ub; bool keep_feasible <- false; }   # keep_feasible: iterates never leave the box (interior-point projections)
$struct: LinearConstraint { Mat[float64] A; $arr[float64] lb; $arr[float64] ub; }       # lb <= A x <= ub
$struct: NonlinearConstraint { Fn[$arr[float64](&$arr[float64])] fun; $arr[float64] lb; $arr[float64] ub; Option[Fn[Mat[float64](&$arr[float64])]] jac <- None; }
$trait: HessianUpdateStrategy { $fn:"initialize"(usize n, str approx_type) -> void; $fn:"update"(&$arr[float64] delta_x, &$arr[float64] delta_grad) -> void; }
$struct: BFGS { float64 exception_strategy_min_curvature <- 1e-8; bool skip_update_on_small_curvature <- true; }   # damped BFGS (Powell damping) when y^T s < 0.2 s^T B s in constrained mode
$struct: SR1 { float64 min_denominator <- 1e-8; }     # symmetric rank-one update, skipped when |s^T (y - B s)| < min_denominator * ||s|| ||y - B s||
$struct: LbfgsInvHessProduct { usize m; $arr[$arr[float64]] sk; $arr[$arr[float64]] yk; $mtd: "matvec"(&$arr[float64] v) -> $arr[float64]; }

$cls: "SciPyOptimizeSuite" {
    # All minimize methods: Nelder-Mead, Powell, CG, BFGS, Newton-CG, L-BFGS-B, TNC, COBYLA, COBYQA, SLSQP, trust-constr, dogleg, trust-ncg, trust-exact, trust-krylov
    $mtd: "minimize"(Fn[float64(&$arr[float64])] fun, &$arr[float64] x0, str method <- "BFGS", Option[&Bounds] bounds <- None, float64 tol <- 1e-8) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "minimize_scalar"(Fn[float64(float64)] fun, Option[(float64, float64)] bounds <- None, str method <- "brent") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "root"(Fn[$arr[float64](&$arr[float64])] fun, &$arr[float64] x0, str method <- "hybr") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "root_scalar"(Fn[float64(float64)] f, (float64, float64) bracket, str method <- "brentq") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "least_squares"(Fn[$arr[float64](&$arr[float64])] fun, &$arr[float64] x0, str loss <- "linear") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "nnls"(&Mat[float64] A, &$arr[float64] b) -> Result[($arr[float64] x, float64 rnorm), RootsOptimizeError];
    $mtd: "lsq_linear"(&Mat[float64] A, &$arr[float64] b, &Bounds bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "curve_fit"(Fn[float64(float64, &$arr[float64])] f, &$arr[float64] xdata, &$arr[float64] ydata, &$arr[float64] p0) -> Result[($arr[float64] popt, Mat[float64] pcov), RootsOptimizeError];
    $mtd: "linprog"(&$arr[float64] c, Option[&Mat[float64]] A_ub <- None, Option[&$arr[float64]] b_ub <- None, str method <- "highs") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "milp"(&$arr[float64] c, &$arr[uint8] integrality, Option[&Bounds] bounds <- None) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "linear_sum_assignment"(&Mat[float64] cost_matrix, bool maximize <- false) -> Result[($arr[usize] row_ind, $arr[usize] col_ind), RootsOptimizeError];
    $mtd: "quadratic_assignment"(&Mat[float64] A, &Mat[float64] B, str method <- "faq") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "isotonic_regression"(&$arr[float64] y, bool increasing <- true) -> OptimizeResult;
    $mtd: "basinhopping"(Fn[float64(&$arr[float64])] func, &$arr[float64] x0, u32 niter <- 100u) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "shgo"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "dual_annealing"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "direct"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "brute"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64, float64)] ranges_with_step, bool polish <- true) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "fixed_point"(Fn[float64(float64)] func, float64 x0, float64 xtol <- 1e-8) -> Result[float64, RootsOptimizeError];
    $mtd: "check_grad"(Fn[float64(&$arr[float64])] func, Fn[$arr[float64](&$arr[float64])] grad, &$arr[float64] x0) -> float64;
    $mtd: "approx_fprime"(&$arr[float64] xk, Fn[float64(&$arr[float64])] f, float64 eps <- 1.49e-8) -> $arr[float64];
    $mtd: "rosen"(&$arr[float64] x) -> float64;            # scipy.optimize.rosen / rosen_der / rosen_hess helpers (test functions)
    # Vectorized elementwise root/minimum finders: elementwise.find_minimum, find_root, bracket_root, bracket_minimum (Section 6.1)
}

# $std::advmath::odr — Complete scipy.odr (Orthogonal Distance Regression)
@error_band("E12160..E12179")
$enum: OdrError : u16 {
    ERR_ODR_INPUT_ERROR            = 12160,   # legacy OdrInputError: inconsistent data/model/beta dimensions
    ERR_ODR_STOP                   = 12161,   # legacy OdrStop: ODRPACK info code indicating a stopping condition (see table in 2.3)
    ERR_ODR_WARNING                = 12162,   # legacy OdrWarning: converged with a warning (info 1..3 of ODRPACK)
    ERR_ODR_DIM_MISMATCH           = 12163,   # x/y/we/wd/sx/sy lengths disagree
    ERR_ODR_SINGULAR_COVARIANCE    = 12164,   # J^T W J singular: parameters not identifiable from the data
    ERR_ODR_NONFINITE_MODEL        = 12165    # model function returned NaN/inf at a data point
}
$struct: OdrModel {
    Fn[float64(&$arr[float64], &$arr[float64])] fcn;
    bool implicit <- false;
    Option[Fn[$arr[float64](&$arr[float64], &$arr[float64])]] fjacb <- None;
    Option[Fn[$arr[float64](&$arr[float64], &$arr[float64])]] fjacd <- None;
    $static $mtd: "unilinear"() -> OdrModel;                   # beta0 + beta1 x
    $static $mtd: "multilinear"() -> OdrModel;
    $static $mtd: "polynomial"(u32 order) -> OdrModel;
    $static $mtd: "exponential"() -> OdrModel;                  # beta0 + exp(beta1 x)
    $static $mtd: "quadratic"() -> OdrModel;
}
$struct: OdrData  { $arr[float64] x; $arr[float64] y; Option[$arr[float64]] we; Option[$arr[float64]] wd; $mtd: "from_real"(&OdrRealData r) -> OdrData; }   # we = 1/sy^2, wd = 1/sx^2
$struct: OdrRealData { $arr[float64] x; $arr[float64] y; $arr[float64] sx; $arr[float64] sy; }   # weights derived as 1/sx^2, 1/sy^2
$struct: OdrOutput { $arr[float64] beta; $arr[float64] sd_beta; Mat[float64] cov_beta; $arr[float64] delta; $arr[float64] eps; float64 res_var; float64 sum_square; float64 sum_square_delta; float64 sum_square_eps; i32 info; $arr[$string] stopreason; }
$enum: OdrJob { ExplicitOdr, ExplicitOls, ImplicitOdr, FullFit, RestartFromPrevious }   # scipy `set_job(fit_type, deriv, var_calc, ...)` condensed

$cls: ($name <- "ODR") {
    $static $mtd: "new"(&OdrData data, &OdrModel model, &$arr[float64] beta0) -> Result[ODR, OdrError];
    $mtd: "set_job"(OdrJob job) -> void;
    $mtd: "run"() -> Result[OdrOutput, OdrError];
    $mtd: "restart"(u32 iter <- 10u) -> Result[OdrOutput, OdrError];
}

# Large-Scale Machine Learning Convex, Coordinate-Descent, SGD/SAGA & SMO QP Solvers (backing $std::ml)
$cls: "CoordinateDescentMl" {
    $mtd: "solve_elastic_net"(&Mat[float64] X, &$arr[float64] y, float64 l1_reg, float64 l2_reg, u32 max_iter <- 1000u, float64 tol <- 1e-4, bool positive <- false) -> ($arr[float64] w, float64 dual_gap, u32 n_iter);
    $mtd: "solve_multitask_enet"(&Mat[float64] X, &Mat[float64] Y, float64 l1_reg, float64 l2_reg, u32 max_iter <- 1000u, float64 tol <- 1e-4) -> (Mat[float64] W, float64 dual_gap, u32 n_iter);
    $mtd: "lasso_path"(&Mat[float64] X, &$arr[float64] y, &$arr[float64] alphas, float64 tol <- 1e-4) -> Mat[float64];   # warm-started coordinate descent along a decreasing alpha grid
}

$cls: "StochasticGradientSolver" {
    $mtd: "fit_sgd_epoch"(&Mat[float64] X, &$arr[float64] y, str loss <- "hinge", str penalty <- "l2", float64 alpha <- 0.0001, str learning_rate <- "optimal", float64 eta0 <- 0.01) -> ($arr[float64] w, float64 intercept);
    $mtd: "fit_sag_saga"(&Mat[float64] X, &$arr[float64] y, str solver <- "saga", float64 C <- 1.0, float64 l1_ratio <- 0.0, u32 max_iter <- 100u) -> (Mat[float64] coef, $arr[float64] intercept);
}

$cls: "LiblinearDualCd" {
    $mtd: "solve_l1_l2_linear"(&Mat[float64] X, &$arr[i64] y, str loss <- "squared_hinge", str penalty <- "l2", float64 C <- 1.0, bool dual <- true, float64 tol <- 1e-4) -> (Mat[float64] w, $arr[float64] b);
}

$cls: "SmoQuadraticSolver" {
    # Platt Sequential Minimal Optimization for C-SVC, Nu-SVC, Epsilon-SVR & OneClassSVM
    $mtd: "solve_svc_dual"(&Mat[float64] K_gram, &$arr[float64] y_pm1, float64 C <- 1.0, float64 tol <- 1e-3) -> ($arr[float64] dual_coef, float64 bias_b, $arr[usize] support_idx);
    $mtd: "solve_svr_dual"(&Mat[float64] K_gram, &$arr[float64] y, float64 C <- 1.0, float64 epsilon <- 0.1, float64 tol <- 1e-3) -> ($arr[float64] dual_coef, float64 bias_b, $arr[usize] support_idx);
}

# Deep Learning First-Order Optimizer & LR Schedule Numerical Kernels (backing $std::dl::optim over $param/$preg/$pslice/$pbuf)
$cls: "FirstOrderDlOptimizerKernels" {
    # Decoupled & adaptive parameter update kernels operating ONLY on $param/$preg/$pslice/$pbuf containers
    $mtd: "sgd_momentum_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] momentum_buf, float64 lr, float64 momentum <- 0.0, float64 dampening <- 0.0, float64 weight_decay <- 0.0, bool nesterov <- false) -> void;
    $mtd: "adam_adamw_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] exp_avg, $mut $preg[float32] exp_avg_sq, Option[$mut $preg[float32]] max_exp_avg_sq, u64 step_t, float64 lr, float64 beta1 <- 0.9, float64 beta2 <- 0.999, float64 eps <- 1e-8, float64 weight_decay <- 0.01, bool decoupled <- true, bool amsgrad <- false) -> void;
    $mtd: "nadam_radam_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] exp_avg, $mut $preg[float32] exp_avg_sq, u64 step_t, float64 lr, float64 beta1 <- 0.9, float64 beta2 <- 0.999, float64 eps <- 1e-8, bool rectified <- false) -> void;
    $mtd: "rmsprop_adagrad_adadelta_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] sq_avg, $mut $preg[float32] acc_delta, float64 lr, float64 alpha <- 0.99, float64 eps <- 1e-8, str variant <- "rmsprop") -> void;
    $mtd: "lion_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] exp_avg, float64 lr, float64 beta1 <- 0.9, float64 beta2 <- 0.99, float64 weight_decay <- 0.0) -> void;
    $mtd: "sophia_hutchinson_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] m_t, $mut $preg[float32] hessian_diag, u64 step_t, float64 lr, float64 rho <- 0.04, float64 beta1 <- 0.965, float64 beta2 <- 0.99) -> void;
    $mtd: "muon_newton_schulz_step"($mut $param[float32] w_2d, &$preg[float32] grad_2d, $mut $preg[float32] momentum_buf, float64 lr, float64 momentum <- 0.95, u32 ns_steps <- 5u) -> void;
    $mtd: "lamb_lars_trust_ratio"(&$param[float32] w, &$preg[float32] update, float64 min_trust <- 0.0) -> float64;
    $mtd: "ftrl_proximal_step"($mut $param[float32] w, &$pslice[float32] sparse_grad, $mut $preg[float32] accum, $mut $preg[float32] linear, float64 lr, float64 lr_power <- -0.5, float64 l1 <- 0.0, float64 l2 <- 0.0) -> void;
    $mtd: "clip_grad_norm_preg"(&$arr[$mut $preg[float32]] grads, float64 max_norm, float64 norm_type <- 2.0) -> float64;
    $mtd: "polyak_ema_update"($mut $pbuf[float32] shadow, &$param[float32] current_w, float64 decay <- 0.999) -> void;
}

$cls: "LrScheduleMathKernels" {
    $mtd: "cosine_annealing_lr"(float64 base_lr, float64 eta_min, u64 step_t, u64 t_max) -> float64;
    $mtd: "one_cycle_lr"(float64 max_lr, u64 step_t, u64 total_steps, float64 pct_start <- 0.3, float64 div_factor <- 25.0, float64 final_div_factor <- 1e4) -> float64;
    $mtd: "polynomial_decay_lr"(float64 base_lr, float64 end_lr, u64 step_t, u64 total_iters, float64 power <- 1.0) -> float64;
    $mtd: "linear_warmup_cosine_lr"(float64 base_lr, u64 step_t, u64 warmup_steps, u64 total_steps, float64 min_lr <- 0.0) -> float64;
    $mtd: "step_decay_lr"(float64 base_lr, u64 step_t, u64 step_size, float64 gamma <- 0.1) -> float64;
    $mtd: "exponential_decay_lr"(float64 base_lr, u64 step_t, float64 gamma) -> float64;
    $mtd: "cosine_warm_restarts_lr"(float64 base_lr, float64 eta_min, u64 step_t, u64 t_0, u32 t_mult <- 1u) -> float64;
}
```

## 41.3 ODR (`scipy.odr`) details

Orthogonal distance regression minimises `sum_i [ w_eps_i (y_i - f(x_i + delta_i; beta))^2 + w_delta_i delta_i^2 ]` over `beta` *and* the input corrections `delta` (errors-in-variables), using the trust-region Levenberg–Marquardt of ODRPACK95 on the augmented parameter vector (`p + n` unknowns, exploiting the arrow-head sparsity so the cost is `O(n p^2)`, not `O((n+p)^3)`). `OdrData.we`/`wd` are the weights (inverse variances); `OdrRealData` derives them from `sx`, `sy`. `cov_beta = res_var * (J^T W J)^-1` (unscaled by `res_var` when `OdrJob::FullFit` requests the covariance as-is), `sd_beta = sqrt(diag(cov_beta))`. Setting `wd = 0` reduces to ordinary least squares (`OdrJob::ExplicitOls`). Stopping information (`OdrOutput.info`, ODRPACK convention, read as `info mod 10` first): `1` sum-of-squares convergence, `2` parameter convergence, `3` both, `4` iteration limit reached (`max_iter` default 50); `5` and above are stops: problem-specific errors map to `ERR_ODR_STOP` with `stopreason` explaining which (e.g. "numerical error detected", "singular covariance matrix"). Built-in models: `unilinear` (`beta0 + beta1 x`), `multilinear`, `polynomial(order)`, `exponential` (`beta0 + exp(beta1 x)`), `quadratic`.

---

# 42. KKT OPTIMALITY CERTIFICATES, STRONG WOLFE LINE SEARCH & FORMAL `$stmac` SPECIFICATION

## 42.1 Strong Wolfe Line Search, Dogleg / Steihaug–Toint Trust Region & KKT Verification
- **Strong Wolfe & More–Thuente Line Search (`LineSearchStrategy`)**: Certifies both Armijo sufficient decrease $f(x_k + \alpha p_k) \le f(x_k) + c_1 \alpha \nabla f_k^T p_k$ and curvature $|\nabla f(x_k + \alpha p_k)^T p_k| \le c_2 |\nabla f_k^T p_k|$ ($0 < c_1 < c_2 < 1$), guaranteeing positive-definite BFGS/L-BFGS secant updates $y_k^T s_k > 0$! Defaults: `c1 = 1e-4`; `c2 = 0.9` for quasi-Newton, `c2 = 0.1` for nonlinear CG (needs a more exact line search); initial step `alpha_0 = 1` for quasi-Newton, `alpha_0 = min(1, 1.01 * 2 (f_k - f_{k-1}) / (g_k^T p_k))` for the first iteration of CG/steepest descent; bracketing growth factor `2`..`10`, then `zoom` with cubic interpolation safeguarded to `[0.1, 0.9]` of the interval; at most 20 function evaluations per search (`ERR_ROOTS_OPTIMIZE_LINE_SEARCH_STEP_UNDERFLOW` beyond it or when `alpha < 1e-16`).
- **Karush–Kuhn–Tucker (`KKT`) Certificate (`KktOptimalityCertificate`)**: Audits primal feasibility, dual feasibility ($\lambda_j \ge 0$), complementary slackness ($\lambda_j g_j(x^*) = 0$), and stationarity $\|\nabla \mathcal{L}(x^*, \nu^*, \lambda^*)\|_\infty \le \epsilon$.

```vetra
$enum: LineSearchStrategy { ArmijoBacktracking, StrongWolfeMoreThuente, HagerZhangNonMonotone, TrustRegionDogleg, TrustRegionSteihaugCG }
@error_band("E12180..E12199")
$enum: RootsOptimizeError : u16 {
    ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN           = 12180,   # legacy BracketSameSignError
    ERR_ROOTS_OPTIMIZE_UNBOUNDED_OBJECTIVE_BELOW   = 12181,   # legacy UnboundedObjectiveBelow
    ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET   = 12182,   # legacy InfeasibleConstraintSet
    ERR_ROOTS_OPTIMIZE_LINE_SEARCH_STEP_UNDERFLOW  = 12183,   # legacy LineSearchStepUnderflow
    ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE = 12184,  # legacy JacobianSingularAtIterate
    ERR_ROOTS_OPTIMIZE_NONFINITE_OBJECTIVE         = 12185,   # f/F/grad returned NaN/inf at the start point or an endpoint
    ERR_ROOTS_OPTIMIZE_DIM_MISMATCH                = 12186,   # x0/bounds/constraint dimensions disagree
    ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD          = 12187,   # e.g. BFGS requested with general constraints, CG with bounds
    ERR_ROOTS_OPTIMIZE_MILP_NODE_LIMIT             = 12188,   # MilpBranchAndBoundSpec.max_nodes exhausted
    ERR_ROOTS_OPTIMIZE_POLY_NONCONVERGENCE         = 12189,   # all-roots solver did not converge (report carries partial roots)
    ERR_ROOTS_OPTIMIZE_ASSIGNMENT_INFEASIBLE       = 12190,   # cost matrix has a row/column with no finite entry
    ERR_ROOTS_OPTIMIZE_INVALID_PROBLEM             = 12191,   # negative swarm/population size, empty bounds, NaN bounds
    ERR_ROOTS_OPTIMIZE_CANCELLED                   = 12192,   # CancelToken fired in an *_async solve
    ERR_ROOTS_OPTIMIZE_HESSIAN_INDEFINITE          = 12193    # trust-region exact / Newton-CG detected negative curvature with no direction of descent
}

$struct: KktOptimalityCertificate {
    float64 stationarity_grad_lagrangian_norm;
    float64 primal_eq_violation_max;
    float64 primal_ineq_violation_max;
    float64 complementary_slackness_max;
    bool second_order_sosc_satisfied;
}

$struct: $state_opt_uninitialized {
    u64 problem_id;
}

$struct: $state_opt_bracket_narrowing {
    float64 a_left;
    float64 b_right;
    float64 f_mid;
}

$struct: $state_opt_wolfe_line_searching {
    float64 trial_alpha;
    float64 directional_deriv;
    u32 zoom_iters;
}

$struct: $state_opt_quasi_newton_lbfgs {
    u32 history_pairs_m;
    float64 grad_inf_norm;
    float64 secant_curvature_ys;
}

$struct: $state_opt_sqp_kkt_active_set {
    u32 active_ineq_constraints;
    float64 merit_function_val;
}

$struct: $state_opt_kkt_stationary_converged {
    KktOptimalityCertificate kkt_cert;
    float64 optimal_objective;
}

$struct: $state_opt_infeasible_or_unbounded_fault {
    RootsOptimizeError error_code;
}

# Edge-list form (Form E); events are payload-free signals raised by the solver loop.
$stmac: ($name <- "RootAndOptimizationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_opt_uninitialized,
        $struct:$state_opt_bracket_narrowing,
        $struct:$state_opt_wolfe_line_searching,
        $struct:$state_opt_quasi_newton_lbfgs,
        $struct:$state_opt_sqp_kkt_active_set,
        $struct:$state_opt_kkt_stationary_converged,
        $struct:$state_opt_infeasible_or_unbounded_fault
    ];
    $init: $struct:$state_opt_uninitialized;

    $transition: (from: $state_opt_uninitialized,           to: $state_opt_bracket_narrowing,            on: verify_opposite_signs_and_start_brentq);
    $transition: (from: $state_opt_bracket_narrowing,       to: $state_opt_infeasible_or_unbounded_fault, on: endpoints_have_same_sign);
    $transition: (from: $state_opt_bracket_narrowing,       to: $state_opt_kkt_stationary_converged,     on: bracket_width_at_machine_ulp);
    $transition: (from: $state_opt_uninitialized,           to: $state_opt_quasi_newton_lbfgs,           on: initialize_two_loop_lbfgs_recursion);
    $transition: (from: $state_opt_quasi_newton_lbfgs,      to: $state_opt_wolfe_line_searching,         on: compute_search_direction_and_probe_alpha);
    $transition: (from: $state_opt_wolfe_line_searching,    to: $state_opt_quasi_newton_lbfgs,           on: strong_wolfe_accepted_append_sy_pair);
    $transition: (from: $state_opt_wolfe_line_searching,    to: $state_opt_infeasible_or_unbounded_fault, on: step_underflow_or_nonfinite);
    $transition: (from: $state_opt_quasi_newton_lbfgs,      to: $state_opt_kkt_stationary_converged,     on: gradient_norm_below_tolerance);
    $transition: (from: $state_opt_uninitialized,           to: $state_opt_sqp_kkt_active_set,           on: form_quadratic_programming_subproblem);
    $transition: (from: $state_opt_sqp_kkt_active_set,      to: $state_opt_kkt_stationary_converged,     on: kkt_primal_dual_feasibility_certified);
    $transition: (from: $state_opt_sqp_kkt_active_set,      to: $state_opt_infeasible_or_unbounded_fault, on: qp_subproblem_infeasible);
}

# Terminal states: $state_opt_kkt_stationary_converged, $state_opt_infeasible_or_unbounded_fault.
$fn: "execute_constrained_slsqp_pipeline"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, OptConstraints cons) -> Result[OptResult, RootsOptimizeError] {
    $pl: ($name <- "slsqp_autodiff_qp"; $threading <- SISE) {
        $mem: {$size: "128 KB";};
        $stage: 1 <- $fn:"evaluate_revtape_grad_and_constraint_jacobian"(){
            # Compute objective gradient and active constraint Jacobian via AutoDiff
        };
        $stage: 2 <- $fn:"solve_active_set_qp_subproblem"(){
            # Solve damped BFGS QP subproblem + L1 exact penalty line search
        };
    }
    $ret LocalOptimizer::minimize(f, x0, LocalOptMethod::SLSQP, cons, SolverTolerance::default(), JacobianSource::ReverseAD);
}
```

## 42.2 Constrained methods: contracts

| Method | Constraints accepted | Hessian info | Notes |
| :--- | :--- | :--- | :--- |
| `SLSQP` (Kraft) | bounds + equality + inequality | damped BFGS of the Lagrangian | L1 merit function; QP via least-squares (LSQ) subproblem; `ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET` when the linearised system is inconsistent |
| `TrustConstr` | all | BFGS / SR1 / exact | equality-only -> Byrd–Omojokun trust-region SQP; inequalities -> barrier/interior point; returns multipliers |
| `AugmentedLagrangian` | equality + inequality | any unconstrained inner method | `rho` growth `x10` while violation does not drop `x4`; multiplier update `lambda <- lambda + rho h` |
| `LBFGS` (`L-BFGS-B`) | bounds only | limited memory `m = 10` | projected gradient (Cauchy point) + subspace minimisation; `ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD` for general constraints |
| `TNC` | bounds | truncated Newton | gradient required |
| `COBYLA`/`COBYQA` | inequality (+ bounds) | none (linear / quadratic models) | derivative-free; `COBYQA` builds quadratic models from `(n+1)(n+2)/2` points |
| `BFGS`, `NewtonCG`, CG, `NelderMead`, `Powell` | none (bounds for `Powell`, `NelderMead`) | | `ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD` when general constraints given |

---

# 43. END-TO-END WORKED EXAMPLES

```vetra
$import: {
    RootFinder1D, RootMethod1D, PolyRootSolver,
    LocalOptimizer, LocalOptMethod, OptConstraints, OptResult
} $from "$std::advmath::roots_opt";

$fn: "entry_roots_optimize_demo"() -> i32 {
    # 1. Solve x - cos(x) == 0 on [0, 1] via TOMS748 (Dottie number ~ 0.7390851332151607)
    $var: auto lam_1 <- $lambda(float64 x): x - cos(x);
    $var: SolverReport[float64] dottie <- RootFinder1D::solve_bracket(lam_1, 0.0, 1.0, RootMethod1D::TOMS748).unwrap();

    # 2. Minimize 2D Rosenbrock function via L-BFGS
    $var: OptResult res <- LocalOptimizer::minimize(
        |&$arr[float64] x| -> float64 {
            $var: float64 d0 <- 1.0 - x[0];
            $var: float64 d1 <- x[1] - x[0] * x[0];
            $ret d0 * d0 + 100.0 * d1 * d1;
        },
        [-1.2, 1.0], LocalOptMethod::LBFGS
    ).unwrap();
    $ret 0;
}
```

## 43.1 Linear programming, assignment, and a certified constrained minimum
```vetra
$fn: "lp_assignment_kkt"() -> Result[$void, RootsOptimizeError] {
    # LP: minimize -x - 2y  s.t.  x + y <= 4, x <= 3, y <= 3, x,y >= 0  -> optimum (1, 3), objective -7
    $var: OptResult lp <- LocalOptimizer::linprog(
        &[-1.0, -2.0], Mat::from_rows([[1.0, 1.0], [1.0, 0.0], [0.0, 1.0]]), &[4.0, 3.0, 3.0]
    )?;
    assert_true(abs(lp.fun_val + 7.0) < 1e-9 && abs(lp.x_opt[0] - 1.0) < 1e-9 && abs(lp.x_opt[1] - 3.0) < 1e-9);

    # Linear sum assignment: the classic 3x3 cost matrix, optimum 5 with assignment (0->1, 1->0, 2->2)
    $var: SciPyOptimizeSuite suite <- SciPyOptimizeSuite {};
    $var: ($arr[usize] rows, $arr[usize] cols) <-- suite.linear_sum_assignment(&Mat::from_rows([[4.0, 1.0, 3.0], [2.0, 0.0, 5.0], [3.0, 2.0, 2.0]]), false)?;
    assert_true(cols == [1u, 0u, 2u]);

    # SLSQP: minimize (x - 1)^2 + (y - 2.5)^2  s.t.  x - 2y + 2 >= 0, -x - 2y + 6 >= 0, -x + 2y + 2 >= 0, x,y >= 0  (scipy tutorial) -> (1.4, 1.7)
    $var: auto lam_7 <- $lambda(&$arr[float64] p): -(p[0] - 2.0 * p[1] + 2.0);
    $var: auto lam_8 <- $lambda(&$arr[float64] p): -(-p[0] - 2.0 * p[1] + 6.0);
    $var: auto lam_9 <- $lambda(&$arr[float64] p): -(-p[0] + 2.0 * p[1] + 2.0);
    $var: OptConstraints cons <- OptConstraints {
        ineq_g <- [
            lam_7,
            lam_8,
            lam_9
        ],
        lower_bounds <- Some([0.0, 0.0])
    };
    $var: auto lam_2 <- $lambda(&$arr[float64] p): (p[0] - 1.0) * (p[0] - 1.0) + (p[1] - 2.5) * (p[1] - 2.5);
    $var: OptResult sq <- execute_constrained_slsqp_pipeline(lam_2, &[2.0, 0.0], cons)?;
    assert_true(abs(sq.x_opt[0] - 1.4) < 1e-6 && abs(sq.x_opt[1] - 1.7) < 1e-6);
    $ret Ok(());
}
```

## 43.2 Robust nonlinear fit, global search and polynomial roots
```vetra
$fn: "fit_global_roots"() -> Result[$void, RootsOptimizeError] {
    # curve_fit y = a exp(-b x), noiseless data from (a, b) = (2.5, 1.3)
    $var: $arr[float64] xs <- linspace(0.0, 4.0, 40u);
    $var: auto lam_3 <- $lambda(float64 x): 2.5 * exp(-1.3 * x);
    $var: $arr[float64] ys <- xs.map(lam_3);
    $var: SciPyOptimizeSuite suite <- SciPyOptimizeSuite {};
    $var: auto lam_4 <- $lambda(float64 x, &$arr[float64] p): p[0] * exp(-p[1] * x);
    $var: ($arr[float64] popt, Mat[float64] pcov) <-- suite.curve_fit(lam_4, &xs, &ys, &[1.0, 1.0])?;
    assert_true(abs(popt[0] - 2.5) < 1e-8 && abs(popt[1] - 1.3) < 1e-8);

    # Global: 5-D Rastrigin (global minimum 0 at the origin, ~10^5 local minima) by CMA-ES, 4 restarts handled internally (IPOP)
    $var: OptResult g <- GlobalOptimizer::cma_es(
        |&$arr[float64] x| -> float64 { $var: float64 s <- 10.0 * (x.len() as float64); for (xi in x) { s <- s + xi * xi - 10.0 * cos(6.283185307179586 * xi); } $ret s; },
        &[-5.12; 5], &[5.12; 5], 2.0, 60000u, 7u
    )?;
    assert_true(g.fun_val < 1e-6);

    # Polynomial: x^4 - 3.5 x^2 + 1 -> +-1.78497, +-0.56023
    $var: $arr[cmplx-float64] r <- PolyRootSolver::aberth_ehrlich(&[1.0, 0.0, -3.5, 0.0, 1.0])?;
    assert_true(r.len() == 4u);
    $ret Ok(());
}
```

## 43.3 Orthogonal distance regression with errors in both variables
```vetra
$fn: "odr_line"() -> Result[OdrOutput, OdrError] {
    $var: OdrRealData d <- OdrRealData { x <- [0.0, 0.9, 1.8, 2.6, 3.3, 4.4, 5.2, 6.1, 6.5, 7.4], y <- [5.9, 5.4, 4.4, 4.6, 3.5, 3.7, 2.8, 2.8, 2.4, 1.5],
                                          sx <- [0.03, 0.03, 0.04, 0.035, 0.07, 0.11, 0.13, 0.22, 0.74, 1.0], sy <- [1.0, 0.74, 0.5, 0.35, 0.22, 0.22, 0.12, 0.12, 0.1, 0.04] };
    $var: OdrData data <- OdrData::from_real(&d);
    $var: ODR odr <- ODR::new(&data, &OdrModel::unilinear(), &[1.0, 0.0])?;
    $ret odr.run();     # Pearson/York classical data set: reference solution beta ~ (5.48, -0.48)
}
```

---

# 44. ALGORITHM REFERENCE TABLES (ORDERS, DEFAULTS, STOPPING RULES)

## 44.1 Local unconstrained methods

| `LocalOptMethod` | Per-iteration cost | Memory | Convergence | Default stopping (`SolverTolerance` mapped) |
| :--- | :--- | :--- | :--- | :--- |
| `NelderMead` | 1-2 `f` (n+1 simplex vertices); coefficients reflection `1`, expansion `2`, contraction `0.5`, shrink `0.5`; adaptive (Gao–Han) `alpha=1, beta=1+2/n, gamma=0.75-1/(2n), delta=1-1/n` when `n > 2` | `O(n^2)` | none proven (McKinnon counterexample) | simplex `xtol` and `ftol` both `<= abs_tol` / `rel_tol` |
| `Powell` | line searches along conjugate directions (Brent), `~n` line searches per cycle | `O(n^2)` | quadratic termination in `n` cycles | `ftol` |
| `ConjugateGradPR/FR/HS` | 1 `f`+`grad` per line-search trial; `beta_PR = max(0, g_{k+1}^T(g_{k+1}-g_k)/||g_k||^2)` (PR+ guarantees descent) | `O(n)` | superlinear with restarts every `n` | `||g||_inf <= gtol` (`1e-5` default) |
| `BFGS` | `O(n^2)` update of the inverse Hessian `H_{k+1} = (I - rho s y^T) H (I - rho y s^T) + rho s s^T`, `rho = 1/(y^T s)`; skip when `y^T s <= eps ||s|| ||y||` | `O(n^2)` | superlinear | `||g||_inf <= gtol` |
| `LBFGS` | two-loop recursion `O(m n)`, `m = 10` | `O(m n)` | linear-superlinear | `ftol = 2.2e-9`, `gtol = 1e-5`, `max_ls = 20` |
| `NewtonCG` | Hessian-vector products (`HyperDual` or `FD of grad`) per CG step; truncated by forcing term `min(0.5, sqrt(||g||))` | `O(n)` | quadratic (inexact) | `avextol = 1e-5` |
| `TrustRegionNewton` (`dogleg`) | one Cholesky per iteration; dogleg path between Cauchy and Newton points | `O(n^2)` | quadratic, global | `gtol`, `trust radius < 1e-12` |
| `TrustRegionExact` | Moré–Sorensen secular equation, Cholesky with shifts | `O(n^3)` | quadratic, handles negative curvature | |
| `TrustRegionKrylov` / `Steihaug` | Lanczos / truncated CG on the trust-region subproblem, `O(k n)` | `O(k n)` | large-scale | `max_cg_iters` |
| `AdamW` | `O(n)` | `O(2n)` | stochastic | fixed `max_iters` (no stationarity test) |

## 44.2 Least squares and robust losses

For residual vector `f(x)` and scale `f_scale = s`: `rho(z)` with `z = (f_i/s)^2` and the per-residual cost `0.5 s^2 rho(z)`:

| `RobustLossKind` | `rho(z)` | Behaviour |
| :--- | :--- | :--- |
| `L2Standard` (`linear`) | `z` | ordinary LS |
| `Huber` | `z` if `z <= 1`, else `2 sqrt(z) - 1` | linear for large residuals |
| `SoftL1` | `2 (sqrt(1 + z) - 1)` | smooth `L1`-`L2` blend |
| `Cauchy` | `ln(1 + z)` | strong outlier suppression, non-convex |
| `Arctan` | `arctan(z)` | bounded influence, non-convex |

`TrustRegionReflective` (`trf`) handles bounds with affine scaling (Coleman–Li); `Dogbox` is a rectangular-trust-region dogleg for small bounded problems; `LevenbergMarquardtMinpack` (MINPACK `lmder`) is unbounded and requires `m >= n`. `curve_fit` returns `pcov = (J^T J)^-1 * s^2` with `s^2 = ||r||^2 / (m - n)` (`absolute_sigma = false`); a singular `J^T J` yields `pcov = inf` (flagged by `SolverReport.condition_number_est`).

## 44.3 Linear, quadratic, mixed-integer and combinatorial solvers

| Solver | Algorithm | Complexity | Defaults / limits |
| :--- | :--- | :--- | :--- |
| `linprog` `HighsDualSimplex` | revised dual simplex with Devex pricing, bound flipping | exponential worst case, near `O((m+n)^2.5)` typical | presolve on, `primal/dual_feasibility_tolerance = 1e-7` |
| `linprog` `HighsInteriorPoint` | Mehrotra predictor-corrector, optional crossover | `O(sqrt(n) L)` iterations (~15-60 in practice) | `ipm_optimality_tolerance = 1e-8` |
| `quadprog` `ADMM` | OSQP: `rho` adaptive (init `0.1`), `sigma = 1e-6`, `alpha = 1.6`, factorisation reused | `O(nnz)` per iter after one LDL | `eps_abs = eps_rel = 1e-3` -> map from `SolverTolerance` |
| `milp` | branch-and-cut (HiGHS): presolve, cuts (Gomory, MIR, cover), strong branching, node LP warm start | exponential worst case | `mip_rel_gap = 1e-4`, `time_limit_sec`, `max_nodes` ([6.1](#61-missing-structs--elementwise-vectorized-rootminimum-finders)) |
| `linear_sum_assignment` | Jonker–Volgenant shortest augmenting path | `O(n^3)` | rectangular matrices supported; `+inf` entries mark forbidden pairs |
| `quadratic_assignment` `faq` | Frank–Wolfe on the doubly-stochastic relaxation + LSAP projection | `O(n^3)` per iteration | local optimum; `2opt` refinement |
| `isotonic_regression` | pool-adjacent-violators (PAVA) | `O(n)` | weights supported |
| `nnls` | Lawson–Hanson active set | `O(n^3)` worst | |

## 44.4 Global and metaheuristic methods

| Method | Key parameters and defaults | Notes |
| :--- | :--- | :--- |
| `cma_es` | `lambda = 4 + floor(3 ln n)`, `mu = lambda/2`, log-weights, `c_sigma`, `d_sigma`, `c_c`, `c_1`, `c_mu` from Hansen's default formulas; `sigma0 = 0.3 * (hi - lo)` scaled; IPOP restarts doubling `lambda` | invariant to rotation and monotone transforms; boundary handling by resampling/penalty; stops at `tolfun = 1e-12`, `tolx = 1e-11` or `max_evals` |
| `differential_evolution` | `F in [0.5, 1.0]` dithered, `CR = 0.7`, `popsize = pop_mult * n` (15n), `Best1Bin` default | `Rand1Bin` more exploratory; deferred (generation) updating for parallel evaluation, immediate for serial |
| `particle_swarm` | Clerc constriction `w = 0.7298`, `c1 = c2 = 1.49618`, `swarm_size = 64`, ring or global topology | no convergence proof; good on smooth multimodal |
| `simulated_annealing` (Dual) | generalised SA: visiting `q_v = 2.62`, acceptance `q_a = -5.0`, `T_0 = 5230`, restart ratio `2e-5`, local search by L-BFGS-B | `scipy.optimize.dual_annealing` parity |
| `bayesian_optimize` | GP with Matérn-5/2 kernel + ARD length scales, marginal likelihood by L-BFGS, acquisition `ExpectedImprovement` (`xi = 0.01`) / `UCB (kappa = 2)`, Sobol initial design `max(2n, 8)` points | cost `O(t^3)` in evaluations `t` (Cholesky); best for `n <= 20`, `budget <= ~500` |
| `nsga2_multiobjective` | fast non-dominated sort `O(M N^2)`, crowding distance, SBX crossover (`eta_c = 15`), polynomial mutation (`eta_m = 20`, `p_m = 1/n`) | returns the rank-0 Pareto front |
| `basinhopping` | random displacement `stepsize = 0.5` adaptive to 50% acceptance, Metropolis `T = 1.0`, local `minimize` | `niter` hops |
| `shgo` | simplicial homology global optimisation: Sobol/simplicial sampling, minimiser pool from the homology complex | finds all local minima for Lipschitz problems; constraint support |
| `direct` | DIviding RECTangles, deterministic, `eps = 1e-4`, `locally_biased` variant | Lipschitz-free; converges as `eval` budget grows |
| `brute` | grid evaluation then local polish | `O(prod ranges)` |

All stochastic methods draw from `Philox4x32_10` keyed by `(seed, worker_lane)`; with `Reproducibility::BitExact` results are bit-identical regardless of the number of pool threads (population evaluated in fixed index order, reduced in fixed order).

## 44.5 DL optimizer update equations (reference for the kernels)

`g` gradient, `lr` learning rate, `wd` weight decay, step `t`:

| Kernel | Update |
| :--- | :--- |
| `sgd_momentum_step` | `v <- mu v + (1 - dampening) g`; Nesterov: `g' = g + mu v`; `w <- w - lr (v or g')`; coupled `wd`: `g <- g + wd w` |
| `adam_adamw_step` | `m <- b1 m + (1 - b1) g`; `v <- b2 v + (1 - b2) g^2`; `m_hat = m/(1 - b1^t)`, `v_hat = v/(1 - b2^t)`; `w <- w - lr m_hat / (sqrt(v_hat) + eps)`; AdamW (`decoupled`): additionally `w <- w - lr wd w`; `amsgrad`: `v_max <- max(v_max, v)` used in place of `v` |
| `nadam_radam_step` | NAdam: Nesterov-corrected `m`; RAdam: `rho_inf = 2/(1 - b2) - 1`, `rho_t = rho_inf - 2 t b2^t / (1 - b2^t)`; rectified step when `rho_t > 5` else SGD-with-momentum step |
| `rmsprop_adagrad_adadelta_step` | RMSprop `s <- a s + (1 - a) g^2`, `w <- w - lr g/(sqrt(s) + eps)`; Adagrad `s <- s + g^2`; Adadelta uses `acc_delta` (`dx = sqrt(acc_delta + eps)/sqrt(s + eps) g`) |
| `lion_step` | `c = b1 m + (1 - b1) g`; `w <- w - lr (sign(c) + wd w)`; `m <- b2 m + (1 - b2) g` |
| `sophia_hutchinson_step` | `m <- b1 m + (1 - b1) g`; `w <- w - lr clip(m / max(rho h, eps), 1)` with Hutchinson diagonal-Hessian estimate `h` refreshed every `k` steps |
| `muon_newton_schulz_step` | momentum `B <- mu B + g`; orthogonalise by `ns_steps` of the quintic Newton–Schulz iteration `X <- a X + b (X X^T) X + c (X X^T)^2 X` with `(a, b, c) = (3.4445, -4.7750, 2.0315)` on `X = B / ||B||_F`; `w <- w - lr * scale * X` (2-D weights only; others fall back to AdamW) |
| `lamb_lars_trust_ratio` | `r = ||w|| / ||update||` (1 when either is 0), clipped below by `min_trust`; step `lr * r * update` |
| `ftrl_proximal_step` | `n <- n + g^2`; `sigma = (n_new^(-lr_power) - n_old^(-lr_power))/lr`; `z <- z + g - sigma w`; `w = -(z - sign(z) l1) / ((beta + sqrt(n))/lr + l2)` if `|z| > l1`, else `0` |
| schedules | cosine annealing `eta = eta_min + 0.5 (base - eta_min)(1 + cos(pi t / T_max))`; one-cycle: warm-up from `max_lr/div_factor` to `max_lr` over `pct_start * total_steps` then cosine to `max_lr/(div_factor * final_div_factor)`; polynomial `eta = (base - end)(1 - t/T)^power + end`; warm restarts `T_i = T_0 * T_mult^i` |

---

# 45. COMPLETE API REFERENCE ADDENDUM — TRUST-REGION, MILP, EDGE CASES & BENCHMARKS

## 45.1 Missing Structs & Elementwise Vectorized Root/Minimum Finders

```vetra
$struct: TrustRegionSubproblem {
    float64 trust_radius_delta;
    float64 max_radius;
    float64 eta_accept;            # step acceptance ratio threshold (default: 0.1)
    u32 max_cg_iters;              # Steihaug-Toint CG iteration cap
}

$struct: MilpBranchAndBoundSpec {
    $arr[uint8] integrality;       # 0 = continuous, 1 = integer, 2 = semi-continuous
    float64 mip_rel_gap;           # default: 1e-4
    float64 time_limit_sec;
    u64 max_nodes;
}

# scipy.optimize.elementwise vectorized SIMD/batch finders (SIME across the lane dimension; one independent problem per lane)
$fn:"elementwise_find_root"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, float64 rtol <- 1e-12) -> ($arr[float64] x, $arr[bool] success);
$fn:"elementwise_find_minimum"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, float64 tol <- 1e-8) -> ($arr[float64] x, $arr[float64] f_val, $arr[bool] success);
$fn:"elementwise_bracket_root"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] xl, &$arr[float64] xr) -> ($arr[float64] a, $arr[float64] b, $arr[bool] valid);
$fn:"elementwise_bracket_minimum"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] xl, &$arr[float64] xm, &$arr[float64] xr) -> ($arr[float64] a, $arr[float64] b, $arr[float64] c, $arr[bool] valid);
```

Elementwise finders evaluate `f` on the whole lane vector per iteration (one call advances all problems); converged lanes are masked off (predication), and the call returns when all lanes have converged or failed. Execution class `COMPUTE`; with a GPU-resident `f` the lane arrays live in `$tier1_vram`.

## 45.2 Execution class, complexity, memory

| Entry point | Exec | Cost per iteration | Memory |
| :--- | :--- | :--- | :--- |
| `solve_bracket` / `solve_secant` / ... | `COMPUTE` (`*_async` = `ASYNC`) | 1-2 `f` evals (+ derivative) | `O(1)` |
| `PolyRootSolver::aberth_ehrlich` | `COMPUTE` | `O(n^2)` | `O(n)` |
| `PolyRootSolver::solve_all` `CompanionQR` | `COMPUTE` | `O(n^3)` total | `O(n^2)` |
| `RootFinderND::solve_system` Powell hybrid | `COMPUTE` | `O(n^3)` LU/QR per Jacobian + `n` evals (FD) | `O(n^2)` |
| `LocalOptimizer::minimize` L-BFGS | `COMPUTE` | `O(m n)` + line-search evals | `O(m n)` |
| `LocalOptimizer::minimize` SLSQP | `COMPUTE` | `O(n^3)` QP per iter | `O((n + m_c)^2)` |
| `GlobalOptimizer::*` | `COMPUTE`; `*_async` / pool-parallel evaluation = `ASYNC` internally | `lambda` evals per generation | `O(lambda n)` (CMA: `O(n^2)` covariance) |
| `milp` | `COMPUTE`; `time_limit_sec` bounds wall time | LP per node | node pool in `$tier2_dram` |
| `FirstOrderDlOptimizerKernels::*` | `COMPUTE` (device kernels `ASYNC` through `$ppl`) | `O(n)` elementwise, fused | `$param/$preg` tier of the parameter |

## 45.3 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / `RootsOptimizeError` | Notes |
| :--- | :--- | :--- |
| `solve_bracket(f, a, b)` with `f(a)*f(b) > 0` | `ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN` | If `f(a) == 0` or `f(b) == 0`, returns endpoint immediately in 2 evals |
| NaN/inf `f` at start or endpoint | `ERR_ROOTS_OPTIMIZE_NONFINITE_OBJECTIVE` | later non-finite values are handled by the line search (step shrinks) |
| `linprog` with unbounded objective | `ERR_ROOTS_OPTIMIZE_UNBOUNDED_OBJECTIVE_BELOW` (`status = 3`) | Dual infeasibility detected by HiGHS/Mehrotra presolve |
| `Bounds.lb[i] > Bounds.ub[i]` | `ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET` (`status = 2`) | Audited before first iteration |
| Constraint set infeasible (LP/QP/SLSQP/MILP) | `ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET` | `OptResult.status = InfeasibleConstraints` returned as data for `minimize`/`linprog` unless `FailurePolicy::Strict` |
| Strong-Wolfe search fails (`alpha < 1e-16` or 20 evals) | `ERR_ROOTS_OPTIMIZE_LINE_SEARCH_STEP_UNDERFLOW` | L-BFGS resets history once, then fails |
| Singular Jacobian at the iterate (Newton/hybr/Secant) | `ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE` | LM fallback is attempted first for `PowellHybridTrustRegion` |
| Method incompatible with constraints | `ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD` | table in 3.2 |
| `max_nodes` exhausted (MILP) | `ERR_ROOTS_OPTIMIZE_MILP_NODE_LIMIT` | incumbent and bound returned in `OptResult` |
| All-roots solver does not converge | `ERR_ROOTS_OPTIMIZE_POLY_NONCONVERGENCE` | partial roots in the report; retry with `CompanionQR` |
| `L-BFGS(m)` memory & time | `O(m * n)` per iteration (`m = 10` default) | Two-loop recursion in `$vmem.$tier0_cache` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OdrError` -> `@error_band("E12160..E12179")` (6 of 20 used); `RootsOptimizeError` -> `@error_band("E12180..E12199")` (14 of 20 used). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `RootFinder1D`, `LocalOptimizer`, and `GlobalOptimizer` are stateless & `$sync`-safe; `GlobalOptimizer` parallelizes population evaluations (`cma_es`, `differential_evolution`, `nsga2_multiobjective`) across `$worker_pool`. `OptResult` and `OptimizeResult` own their output arrays. The user objective is called concurrently by population solvers: it must be `Fn` (shared borrow, no captured `&mut`), enforced by the borrow checker (`E2000`-range).
- **Determinism**: `Reproducibility::BitExact` (default) makes every solver's iterate sequence bit-identical on x86-64/ARM64/scalar fallback and independent of pool size (Section 5.4).

```vetra
$test: "advmath_roots_and_lbfgs_smoke" {
    $var: auto lam_10 <- $lambda(float64 x): x * x - 2.0;
    $var: SolverReport[float64] r <- RootFinder1D::solve_bracket(
        lam_10, 1.0, 2.0, RootMethod1D::BrentQ
    ).unwrap();
    assert_true(abs(r.result - 1.4142135623730951) < 1e-12);

    $var: auto lam_11 <- $lambda(&$arr[float64] x): (x[0] - 3.0) * (x[0] - 3.0) + (x[1] + 2.0) * (x[1] + 2.0);
    $var: OptResult opt <- LocalOptimizer::minimize(
        lam_11,
        [0.0, 0.0], LocalOptMethod::LBFGS
    ).unwrap();
    assert_true(abs(opt.x_opt[0] - 3.0) < 1e-6 && abs(opt.x_opt[1] + 2.0) < 1e-6);
}

$test: "advmath_bracket_same_sign_error" {
    $var: auto lam_5 <- $lambda(float64 x): x * x + 1.0;
    $var: Result[SolverReport[float64], RootsOptimizeError] r <- RootFinder1D::solve_bracket(lam_5, -1.0, 1.0);
    assert_eq(r.unwrap_err(), RootsOptimizeError::ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN);
}

$test: "advmath_newton_multiple_root_detection" {
    # f = (x - 1)^3 has a triple root: plain Newton is linear (rate 2/3); the solver must still converge to 1e-8 within 60 evals
    $var: auto lam_6 <- $lambda(Dual64 x): (x - 1.0) * (x - 1.0) * (x - 1.0);
    $var: SolverReport[float64] r <- RootFinder1D::solve_newton_dual(lam_6, 3.0).unwrap();
    assert_true(abs(r.result - 1.0) < 1e-5 && r.fn_evals <= 60u);
}

$test: "advmath_strong_wolfe_rosenbrock_iterations" {
    # L-BFGS on 2-D Rosenbrock from (-1.2, 1): <= 45 iterations to ||g||_inf < 1e-8, reaches (1, 1) within 1e-6
    $var: OptResult o <- LocalOptimizer::minimize(rosenbrock, [-1.2, 1.0], LocalOptMethod::LBFGS, OptConstraints::default(), SolverTolerance { abs_tol <- 1e-8, rel_tol <- 0.0 }).unwrap();
    assert_true(o.nit <= 45u && abs(o.x_opt[0] - 1.0) < 1e-6 && abs(o.x_opt[1] - 1.0) < 1e-6);
}

$test: "advmath_cmaes_reproducible_for_equal_seed" {
    # BitExact: stream per (seed, lane index) and fixed reduction order -> identical iterate sequences on every run and pool size
    $var: OptResult a <- GlobalOptimizer::cma_es(sphere_5d, &[-5.0; 5], &[5.0; 5], 1.0, 20000u, 3u).unwrap();
    $var: OptResult b <- GlobalOptimizer::cma_es(sphere_5d, &[-5.0; 5], &[5.0; 5], 1.0, 20000u, 3u).unwrap();
    assert_true(a.x_opt == b.x_opt && a.nfev == b.nfev);
}

$bench: "lbfgs_rosenbrock_1000d"(iterations: 50, warmup: 5) {
    black_box(LocalOptimizer::minimize(rosenbrock_nd, &linspace(-1.2, 1.0, 1000u), LocalOptMethod::LBFGS));
}

$bench: "aberth_ehrlich_degree_200"(iterations: 20, warmup: 2) {
    black_box(PolyRootSolver::aberth_ehrlich(&chebyshev_t_coeffs(200u)));   # compare against CompanionQR (O(n^3)) and JenkinsTraub
}
```

---

# 46. MIGRATION TABLE (C / C++ / Java / Python / Rust -> VETRA)

| Capability | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Bracketed root | GSL `gsl_root_fsolver_brent` | `boost::math::tools::toms748_solve`, `bracket_and_solve_root` | Commons Math `BrentSolver` | `scipy.optimize.brentq`, `toms748`, `root_scalar` | `roots::find_root_brent` | `RootFinder1D::solve_bracket(..., BrentQ/TOMS748)` |
| Newton / Halley | GSL `gsl_root_fdfsolver_newton` | `boost::math::tools::newton_raphson_iterate`, `halley_iterate`, `schroder_iterate` | `NewtonRaphsonSolver` | `scipy.optimize.newton` | `roots::find_root_newton_raphson` | `solve_newton_dual`, `solve_halley`, `solve_newton_safeguarded` |
| Polynomial roots | GSL `gsl_poly_complex_solve` (companion QR) | Boost `polynomial` roots (Eigen), `boost::math::tools::quartic_roots` | Commons Math `LaguerreSolver` | `numpy.roots`, `numpy.polynomial.Polynomial.roots` | `polynomen`, `nalgebra` eigenvalues | `PolyRootSolver` (Aberth, CompanionQR, JenkinsTraub, ...) |
| System of equations | MINPACK `hybrd`, GSL `gsl_multiroot_fsolver_hybrid` | Eigen `unsupported/NonLinearOptimization` | Commons Math `NewtonSolver` (none) | `scipy.optimize.root/fsolve` | `argmin` Newton, `nalgebra` | `RootFinderND::solve_system` |
| Unconstrained min | GSL `gsl_multimin_fdfminimizer_vector_bfgs2`, `nlopt` | `dlib::find_min`, `LBFGS++`, `ceres` | Commons Math `NonLinearConjugateGradientOptimizer`, `BOBYQAOptimizer` | `scipy.optimize.minimize` | `argmin::solver::quasinewton::LBFGS`, `optimization` | `LocalOptimizer::minimize`, `SciPyOptimizeSuite::minimize` |
| Least squares | MINPACK `lmder`, GSL `gsl_multifit_nlinear` | Ceres, `Eigen::LevenbergMarquardt` | Commons Math `LevenbergMarquardtOptimizer` | `scipy.optimize.least_squares`, `curve_fit` | `levenberg-marquardt`, `argmin` | `least_squares`, `curve_fit` |
| LP / MILP | GLPK, lp_solve, HiGHS C API | HiGHS, OR-Tools, CLP | Commons Math `SimplexSolver`, `ojAlgo` | `scipy.optimize.linprog/milp` (HiGHS) | `good_lp`, `highs`, `minilp` | `linprog`, `milp`, `MilpBranchAndBoundSpec` |
| QP | OSQP, qpOASES | `OSQP-eigen`, `qpmad` | `ojAlgo` | `cvxopt`, `osqp` | `osqp`, `clarabel` | `quadprog` (ADMM), `SLSQP`, `TrustConstr` |
| Global | NLopt `GN_DIRECT`, `ISRES` | `libcmaes`, `pagmo2` | Commons Math `CMAESOptimizer` | `scipy.optimize.differential_evolution/shgo/dual_annealing/basinhopping`, `cma`, `pyswarms`, `scikit-optimize` | `argmin::solver::particleswarm`, `cmaes` | `GlobalOptimizer::*`, `SciPyOptimizeSuite::{shgo, dual_annealing, direct, basinhopping}` |
| Multi-objective | none | `pagmo2` NSGA-II | `MOEA Framework` | `pymoo`, `deap` | `moors`, `nsga` | `nsga2_multiobjective` |
| Assignment | none | `lemon`, `dlib::max_cost_assignment` | `jgrapht` Hungarian | `scipy.optimize.linear_sum_assignment` | `pathfinding::kuhn_munkres` | `linear_sum_assignment` (Jonker–Volgenant) |
| Orthogonal distance regression | ODRPACK95 (Fortran) | none | none | `scipy.odr` | none | `ODR`, `OdrModel`, `OdrData`, `OdrRealData` |
| Autodiff gradients | manual | `ceres::Jet`, `autodiff` | none | `jax.grad`, `torch.autograd` | `autodiff`, `num-dual` | `JacobianSource::{ForwardAD, ReverseAD}` via `Dual64`/`RevTape` |
| DL optimizers | none | `libtorch` `torch::optim` | DL4J updaters | `torch.optim.*`, `optax` | `burn::optim`, `candle-nn::optim` | `FirstOrderDlOptimizerKernels`, `LrScheduleMathKernels` |

Not provided: `scipy.optimize.minimize(method="Custom")` / Python callback objects (replaced by `SolverCallback`); GIL-bound `multiprocessing` workers in `differential_evolution(workers=)` (replaced by the `$worker_pool`); `scipy.optimize.show_options` and the `OptimizeWarning` machinery (statuses are `ConvergenceStatus` data); `scipy.optimize.LbfgsInvHessProduct` is provided as `LbfgsInvHessProduct`; `scipy.optimize.Bounds`/`LinearConstraint`/`NonlinearConstraint`/`BFGS`/`SR1`/`HessianUpdateStrategy` are provided as in Section 2.2.

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `solve_equation` | eq(s), vars | solutions | `NoSolution`, `Underdetermined` | numeric root finder | [solve](../../adv-math-calc/math/algebra/solve/solve.md) |

# 47. POWER SERIES, SUMMATIONS, APPROXIMATIONS & SPECIAL FUNCTIONS ($std::advmath::series_expansions, sequences_series, approx, special)

- **NOTE**: Member #6 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::series_expansions`, `$std::advmath::sequences_series`, `$std::advmath::approx` (with full **`scipy.interpolate`** parity), and `$std::advmath::special` (with full **`scipy.special`** parity).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (round 2)**: every error is the typed `$enum` [`SeriesApproxError`](#12-error-model-seriesapproxerror-band-e12200e12219) (`@error_band("E12200..E12219")`); bare variant names of the earlier draft are retired. Methods take no explicit receiver parameter (owner decision R3-1); read-only versus mutating behaviour is stated in each method contract. Every blocking-looking API states its execution class in section 6 (`COMPUTE`, `ASYNC`; no `SYNC-GATE`).

## 47.0 Sub-table of contents

48. Power series, Taylor/Maclaurin/Laurent expansions (`series_expansions`)
49. Sequences, closed-form sums, convergence tests & acceleration (`sequences_series`)
50. Function, rational, spline & special-function core (`approx`, `special`) and the `scipy.interpolate` suite
51. Continued fractions, hypergeometric `pFq` & the formal `$stmac`
52. Typed signatures, edge cases, error banding & smoke test
53. Execution model, tier policy & numeric contracts
54. Taylor jets, power-series algebra & Laurent series
55. Sequence transformations, convergence acceleration & summation formulas
56. Chebyshev series, minimax (Remez), Padé & AAA rational approximation
57. Interpolation & splines: full `scipy.interpolate` surface
58. Special functions: algorithms, identities, accuracy & full `scipy.special` triage
59. Error model (`SeriesApproxError`)
60. Migration table
61. Golden tests & benchmarks
62. Cross-references

---

# 48. POWER SERIES, TAYLOR / MACLAURIN / LAURENT EXPANSIONS & NUMERICAL APPROXIMATIONS (`$std::advmath::series_expansions`)

## 48.1 Automated Taylor/Maclaurin Extraction, Series Algebra & Laurent Residues
- **`taylor_series(f, x0, order_N)`** and **`maclaurin_series(f, order_N)`** ($x_0 = 0$): Computes exact $N$-th degree power series $P_N(x) = \sum_{k=0}^{N} \frac{f^{(k)}(x_0)}{k!}(x - x_0)^k$ automatically via truncated Taylor polynomial arithmetic (`TaylorJet[N]`), alongside **Lagrange Remainder Error Bound** $\left|R_N(x)\right| \le \frac{M}{(N+1)!}|x - x_0|^{N+1}$, Cauchy product multiplication, division, composition, **Lagrange Series Reversion** (`series_revert`), term-by-term differentiation/integration, **Laurent Series** around poles ($k \in [-M \dots +N]$, extracting residue $c_{-1}$), **Chebyshev Power-Series Economization** (collapsing degree without exceeding error tolerance), and direct **Taylor-to-Padé** rational acceleration (`taylor_to_pade`).

## 48.2 Canonical Analytic Expansions & Expansion-Driven Numerical Approximations (`ExpansionCatalog`)
| Analytic Function | Canonical Maclaurin / Taylor Series Representation | Radius $R$ / Acceleration |
| :--- | :--- | :---: |
| **$\sin(x)$ (`maclaurin_sin`)** | $\sum_{k=0}^{\infty} \frac{(-1)^k x^{2k+1}}{(2k+1)!} = x - \frac{x^3}{3!} + \frac{x^5}{5!} - \frac{x^7}{7!} + \cdots$ | $R = \infty$; range-reduced $\bmod 2\pi$ + Horner |
| **$\cos(x)$ (`maclaurin_cos`)** | $\sum_{k=0}^{\infty} \frac{(-1)^k x^{2k}}{(2k)!} = 1 - \frac{x^2}{2!} + \frac{x^4}{4!} - \frac{x^6}{6!} + \cdots$ | $R = \infty$; Payne–Hanek range reduction |
| **$\tan(x)$ (`maclaurin_tan`)** | $\sum_{k=1}^{\infty} \frac{(-1)^{k-1} 2^{2k}(2^{2k}-1) B_{2k}}{(2k)!} x^{2k-1}$ | $|x| < \frac{\pi}{2}$; Bernoulli numbers $B_{2k}$ |
| **$e^x$ & $a^x$ (`maclaurin_exp`)** | $\sum_{k=0}^{\infty} \frac{x^k}{k!} = 1 + x + \frac{x^2}{2!} + \frac{x^3}{3!} + \cdots$ | $R = \infty$; $2^k e^r$ scaling & squaring |
| **$\ln(1+x)$ & $\ln(x)$ (`maclaurin_ln1p`)** | $\sum_{k=1}^{\infty} \frac{(-1)^{k-1} x^k}{k}$; $\ln(x) = 2\sum_{k=0}^{\infty}\frac{1}{2k+1}\left(\frac{x-1}{x+1}\right)^{2k+1}$ | $-1 < x \le 1$ (diverges at $x=-1$) / $x > 0$ globally via `artanh` |
| **Binomial $(1+x)^\alpha$ (`maclaurin_binomial`)**| $\sum_{k=0}^{\infty} \binom{\alpha}{k} x^k = 1 + \alpha x + \frac{\alpha(\alpha-1)}{2!}x^2 + \cdots$ | $|x| < 1$ for any real $\alpha \in \mathbb{R}$ |
| **$\arctan(x)$, $\arcsin(x)$, $\sinh$, $\cosh$, $\text{erf}(x)$** | Odd/even alternating power series; argument reduction for $\arctan$ by $\arctan x = 2\arctan\frac{x}{1+\sqrt{1+x^2}}$ (Gregory–Leibniz series; Machin-type identities for $\pi$) | $|x|\le 1$ / $R=\infty$ |

```vetra
$struct: PowerSeries {
    float64 center_x0;
    $arr[float64] coeffs;                   # c_k multiplying (x - x0)^k for k = 0..N
    $opt[float64] radius_of_convergence;

    $mtd:"eval_horner"(float64 x) -> float64;
    $mtd:"lagrange_error_bound"(float64 x, float64 max_deriv_N1) -> float64;
    $mtd:"derivative"() -> PowerSeries;
    $mtd:"antiderivative"(float64 const_c <- 0.0) -> PowerSeries;
    $mtd:"compose"(&PowerSeries inner_g) -> PowerSeries;
    $mtd:"invert_revert"() -> PowerSeries; # Lagrange Inversion Theorem
}

$struct: LaurentSeries {
    float64 center_z0;
    i32 min_power_neg_m;
    $arr[cmplx-float64] coeffs;
    $mtd:"residue_c_minus_1"() -> cmplx-float64;
    $mtd:"eval"(cmplx-float64 z) -> cmplx-float64;
}

$cls: "ExpansionCatalog" {
    $mtd: "taylor_series"(Fn[TaylorJet(TaylorJet)] f_jet, float64 x0, u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_series"(Fn[TaylorJet(TaylorJet)] f_jet, u32 order_N) -> PowerSeries;
    $mtd: "multivar_taylor_quadratic"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0) -> (float64 f0, $arr[float64] grad, Mat[float64] hessian);
    $mtd: "maclaurin_sin"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_cos"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_tan"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_exp"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_ln1p"(u32 order_N) -> PowerSeries;
    $mtd: "taylor_ln_at_1"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_arctan"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_binomial"(float64 alpha, u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_erf"(u32 order_N) -> PowerSeries;
    $mtd: "eval_maclaurin_approx"($string fn_name, float64 x, float64 target_tol <- 1e-15) -> (float64 val, u32 terms_used, float64 est_rem);
    $mtd: "economize_chebyshev"(&PowerSeries p, float64 domain_halfwidth_L, float64 drop_tol) -> PowerSeries;
    $mtd: "taylor_to_pade"(&PowerSeries s, u32 num_deg_L, u32 den_deg_M) -> PadeRational;
}
```

---

# 49. SEQUENCES, CLOSED-FORM SUMMATIONS & INFINITE SERIES APPROXIMATION (`$std::advmath::sequences_series`)

## 49.1 Arithmetic, Geometric, Harmonic & Faulhaber Closed-Form Summations (`$O(1)` Exact)
| Sequence / Series Family | $n$-th Term Formula ($a_n$) | Exact Finite Sum ($S_n$) / Asymptotic Limit |
| :--- | :--- | :--- |
| **Arithmetic (`ArithmeticProgression`)** | $a_n = a_1 + (n-1)d$ | $S_n = \frac{n}{2}(2a_1 + (n-1)d)$ |
| **Geometric (`GeometricProgression`)** | $a_n = a_1 r^{n-1}$ | $S_n = a_1 \frac{1-r^n}{1-r}$ ($r\ne 1$); $S_\infty = \frac{a_1}{1-r}$ for $|r| < 1$ |
| **Arithmetico-Geometric (`AGP`)** | $a_n = (a + (n-1)d)r^{n-1}$ | Exact rational closed-form $S_n$ & $S_\infty$ ($|r|<1$) |
| **Harmonic (`HarmonicSeries`)** | $h_n = \frac{1}{a + (n-1)d}$ / $\frac{1}{n^p}$ | $H_n = \sum_{k=1}^n \frac{1}{k} = \ln n + \gamma + \frac{1}{2n} - \frac{1}{12n^2} + \cdots$, generalized $H_n^{(p)}$ |
| **First $n$ Natural Numbers (`sum_natural_numbers`)** | $k = 1, 2, \dots, n$ | $\sum_{k=1}^n k = \frac{n(n+1)}{2}$ (`u128` exact); Odd: $n^2$; Even: $n(n+1)$ |
| **Squares of First $n$ Naturals (`sum_squares`)** | $k^2 = 1^2, 2^2, \dots, n^2$ | $\sum_{k=1}^n k^2 = \frac{n(n+1)(2n+1)}{6}$ |
| **Cubes of First $n$ Naturals (`sum_cubes`)** | $k^3 = 1^3, 2^3, \dots, n^3$ | $\sum_{k=1}^n k^3 = \left[\frac{n(n+1)}{2}\right]^2$ |
| **Arbitrary $p$-th Powers (`sum_powers_faulhaber`)** | $k^p$ ($p \in \mathbb{N}_0$) | $\frac{1}{p+1}\sum_{j=0}^p \binom{p+1}{j} B_j\, n^{p+1-j}$ (Faulhaber, Bernoulli convention $B_1 = +\tfrac12$; $p=4$, $n=10$ gives $25333$) |
| **Linear Recurrences (`solve_linear_recurrence`)**| $x_n = \sum_{i=1}^k c_i x_{n-i}$ | $O(k^3 \log n)$ companion matrix exponentiation (Fibonacci, Lucas, Tribonacci) |

## 49.2 Convergence Tests & Infinite Series Resummation / Acceleration
- **Convergence Test Engine (`test_series_convergence`)**: Automatically applies $n$-th term divergence test, **d'Alembert Ratio Test**, **Cauchy Root Test**, **Integral Test**, **$p$-Series & Limit Comparison**, **Leibniz Alternating Series Test** (returning guaranteed remainder bound $|S - S_N| \le |a_{N+1}|$), and Dirichlet/Abel tests.
- **High-Precision Infinite Series Approximation**: **Euler–Maclaurin Summation** (`euler_maclaurin_sum`), **Wynn–Epsilon (`eps_table`)**, **Shanks Transformation**, **Levin-$u$/$t$/$v$**, **van Wijngaarden–Euler Alternating Transform**, and **Borel Resummation** for divergent asymptotic expansions!

```vetra
$enum: SeriesConvergenceClass { AbsolutelyConvergent, ConditionallyConvergent, Divergent, InconclusiveHigherOrder }
$enum: InfiniteSumAccel       { Auto, EulerMaclaurin, WynnEpsilon, ShanksIterated, LevinU, VanWijngaardenEuler, BorelResum, CohenVillegasZagier, Richardson }

$struct: ArithmeticProgression {
    float64 first_a1;
    float64 diff_d;
    $mtd:"nth_term"(u64 n) -> float64;
    $mtd:"sum_first_n"(u64 n) -> float64;
}

$struct: GeometricProgression {
    float64 first_a1;
    float64 ratio_r;
    $mtd:"nth_term"(u64 n) -> float64;
    $mtd:"sum_first_n"(u64 n) -> float64;
    $mtd:"sum_infinite"() -> $opt[float64]; # None if |r| >= 1
}

$struct: HarmonicSeries {
    $mtd:"harmonic_hn"(u64 n) -> float64;
    $mtd:"generalized_harmonic_hnp"(u64 n, float64 power_p) -> float64;
    $mtd:"nth_hp_term"(float64 a, float64 d, u64 n) -> float64;
}

$cls: "SequenceSumEngine" {
    $mtd: "sum_natural_numbers"(u64 n) -> u128;         # n*(n+1)/2
    $mtd: "sum_odd_naturals"(u64 n) -> u128;            # n^2
    $mtd: "sum_even_naturals"(u64 n) -> u128;           # n*(n+1)
    $mtd: "sum_squares"(u64 n) -> u128;                 # n*(n+1)*(2n+1)/6
    $mtd: "sum_cubes"(u64 n) -> u128;                   # [n*(n+1)/2]^2
    $mtd: "sum_powers_faulhaber"(u64 n, u32 power_p) -> float64;
    $mtd: "sum_agp_finite"(float64 a, float64 d, float64 r, u64 n) -> float64;
    $mtd: "sum_agp_infinite"(float64 a, float64 d, float64 r) -> $opt[float64];
    $mtd: "solve_linear_recurrence"(&$arr[float64] coeffs, &$arr[float64] init_vals, u64 n) -> float64;
    $mtd: "test_series_convergence"(Fn[float64(u64)] term_a_k) -> (SeriesConvergenceClass status, float64 ratio_limit, $string rule_applied);
    $mtd: "euler_maclaurin_sum"(Fn[float64(float64)] f_k, u64 start_k, u8 bernoulli_order <- 8u) -> SolverReport[float64];
    $mtd: "approximate_infinite_series"(Fn[float64(u64)] term_a_k, u64 start_k <- 1u, InfiniteSumAccel method <- InfiniteSumAccel::LevinU, SolverTolerance tol <- default) -> SolverReport[float64];
}
```

---

# 50. FUNCTION, RATIONAL, SPLINE & SPECIAL FUNCTIONS (`$std::advmath::approx`, `special`)

## 50.1 Rational, spline and special-function core

```vetra
$enum: SplineBoundary { NaturalZeroSecondDeriv, ClampedFirstDeriv, NotAKnot, Periodic }
$enum: RbfKernel      { ThinPlateSpline, Gaussian, Multiquadric, PolyharmonicSpline3 }

$struct: PadeRational {
    $arr[float64] num_p;
    $arr[float64] den_q;
    $mtd:"eval"(float64 x) -> float64;
}

$struct: AaaRational {                      # Adaptive Antoulas-Anderson barycentric rational approximant
    $arr[cmplx-float64] support_pts_z;
    $arr[cmplx-float64] func_vals_f;
    $arr[cmplx-float64] weights_w;
    $mtd:"eval"(cmplx-float64 z) -> cmplx-float64;
    $mtd:"poles_and_residues"() -> ($arr[cmplx-float64] poles, $arr[cmplx-float64] residues);
}

$cls: "BarycentricChebyshev" {
    $mtd: "fit"(Fn[float64(float64)] f, float64 a, float64 b, u32 degree_N <- 32u) -> BarycentricChebyshev;
    $mtd: "fit_adaptive"(Fn[float64(float64)] f, float64 a, float64 b, float64 tol <- 1e-13) -> BarycentricChebyshev; # Automatic chop!
    $mtd: "eval"(float64 x) -> float64;
    $mtd: "roots"() -> $arr[float64];
    $mtd: "integrate_domain"() -> float64;
}

$cls: "RationalApprox" {
    $mtd: "minimax_remez"(Fn[float64(float64)] f, float64 a, float64 b, u32 poly_deg) -> Result[(PowerSeries best_poly, float64 max_err_E), SeriesApproxError];
    $mtd: "pade_from_series"(&PowerSeries s, u32 L, u32 M) -> PadeRational;
    $mtd: "aaa"(&$arr[cmplx-float64] z_samples, &$arr[cmplx-float64] f_vals, float64 tol <- 1e-13) -> AaaRational;
}

$cls: "SplineAndSurrogate" {
    $mtd: "cubic_spline"(&$arr[float64] x, &$arr[float64] y, SplineBoundary bc <- SplineBoundary::NotAKnot) -> Fn[float64(float64)];
    $mtd: "pchip_monotone"(&$arr[float64] x, &$arr[float64] y) -> Fn[float64(float64)];
    $mtd: "akima_spline"(&$arr[float64] x, &$arr[float64] y) -> Fn[float64(float64)];
    $mtd: "rbf_interpolate"(&$arr[$arr[float64]] pts, &$arr[float64] vals, RbfKernel kernel, float64 smooth <- 0.0) -> Fn[float64(&$arr[float64])];
    $mtd: "kriging_gp_fit"(&$arr[$arr[float64]] X, &$arr[float64] y, float64 noise_var <- 1e-8) -> Fn[(float64 mean, float64 std)(&$arr[float64])];
}

$cls: "SpecialFunctions" {
    $mtd: "digamma"(float64 x) -> float64;
    $mtd: "zeta"(float64 s) -> float64;
    $mtd: "bessel_j"(float64 nu, float64 x) -> float64;
    $mtd: "bessel_y"(float64 nu, float64 x) -> float64;
    $mtd: "bessel_i"(float64 nu, float64 x) -> float64;
    $mtd: "bessel_k"(float64 nu, float64 x) -> float64;
    $mtd: "airy_ai_bi"(float64 x) -> (float64 ai, float64 aip, float64 bi, float64 bip);
    $mtd: "spherical_harmonic_y"(u32 l, i32 m, float64 theta, float64 phi) -> cmplx-float64;
    $mtd: "elliptic_k_e"(float64 m) -> (float64 K_first, float64 E_second);
    $mtd: "lambert_w"(cmplx-float64 z, i32 branch_k <- 0) -> cmplx-float64;
    $mtd: "faddeeva_w"(cmplx-float64 z) -> cmplx-float64;
    # Complete scipy.special Parity Coverage:
    # - Airy & Bessel/Hankel/Struve/Kelvin/Mathieu: airy, airye, ai_zeros, bi_zeros, itairy, jv, yv, iv, kv,
    #   hankel1, hankel2, spherical_jn/yn/in/kn, riccati_jn/yn, struve, modstruve, mathieu_a/b/cem/sem, kelvin, ber, bei
    # - Elliptic Integrals & Jacobian Functions: ellipj, ellipk, ellipkm1, ellipkinc, ellipe, ellipeinc, elliprc, elliprd, elliprf, elliprg, elliprj
    # - Gamma, Beta & Psi/Pochhammer: gamma, gammaln, loggamma, rgamma, gammainc, gammaincinv, gammaincc, gammainccinv, beta, betaln, betainc, betaincinv, psi, digamma, polygamma, poch
    # - Error, Dawson, Fresnel & Voigt: erf, erfc, erfcx, erfi, erfinv, erfcinv, dawsn, fresnel, voigt_profile, wofz
    # - Orthogonal Polynomial Evaluators: eval_legendre, eval_chebyt, eval_chebyu, eval_jacobi, eval_laguerre, eval_genlaguerre, eval_hermite, eval_hermitenorm, eval_gegenbauer
    # - Hypergeometric, Parabolic, Zeta & Logistic/Entropy/CDF: hyp2f1, hyp1f1, hyperu, hyp0f1, pbdv, pbvv, zeta, zetac, spence, wrightomega,
    #   expit, logit, log_expit, softmax, log_softmax, logsumexp, entr, rel_entr, kl_div, huber, pseudo_huber, boxcox, boxcox1p, inv_boxcox,
    #   ndtr, ndtri, stdtr, chdtr, fdtr, gdtr, pdtr, bdtr, nbdtr, kolmogorov, kolmogi, smirnov, smirnovi, comb, perm, stirling2
}

$export: {
    PowerSeries, LaurentSeries, ExpansionCatalog, SeriesConvergenceClass,
    InfiniteSumAccel, ArithmeticProgression, GeometricProgression, HarmonicSeries,
    SequenceSumEngine, SplineBoundary, RbfKernel, PadeRational,
    AaaRational, BarycentricChebyshev, RationalApprox, SplineAndSurrogate,
    Interp1d, BarycentricInterpolator, KroghInterpolator, CubicSpline, PchipInterpolator, Akima1DInterpolator,
    CubicHermiteSpline, BSpline, NdBSpline, BPoly, PPoly, NdPPoly, RegularGridInterpolator,
    LinearNDInterpolator, NearestNDInterpolator, CloughTocher2DInterpolator, RBFInterpolator,
    UnivariateSpline, LSQUnivariateSpline, BivariateSpline, RectBivariateSpline, SmoothBivariateSpline,
    InterpolateOps, SpecialFunctions, ContinuedFraction, HypergeometricPfq, AsymptoticStirlingSeries,
    SeriesApproxError, $state_series_uninitialized, $state_series_jet_propagating, $state_series_wynn_levin_table,
    $state_series_remez_exchange_iter, $state_series_aaa_loewner_svd, $state_series_approximant_certified, $state_series_divergent_or_pole_fault,
    SeriesAndApproximationStateMachine, execute_remez_aaa_approx_pipeline,
    TaylorJet, WynnEpsilonTable, ChebyshevSeries, Fitpack, FitpackSpline, PPolyOps, FloaterHormannInterpolator,
    InterpolatedUnivariateSpline, InterpExtrapolation, PiecewisePolyBasis,
    sum_powers_faulhaber_exact, bernoulli_number, cohen_villegas_zagier, aitken_delta2, wynn_epsilon, richardson_extrapolate,
    unit_circle_samples, pchip_interpolate, barycentric_interpolate, krogh_interpolate, approximate_taylor_polynomial,
    make_splrep, make_splprep, gamma, gammaln, loggamma, rgamma, polygamma, beta, betaln, betaincinv, gammaincinv,
    erfcx, erfi, dawsn, wofz, exp1, expn, sici, spence, lpmv, sph_harm_y, ellipkinc, ellipeinc, ellipj, elliprf,
    owens_t, ndtri, log_ndtr, xlogy, xlog1py, exprel, cosm1, powm1, comb_exact,
    roots_legendre, roots_hermite, roots_laguerre, roots_jacobi, try_gammaln, try_hyp2f1
};
```

## 50.2 Complete `scipy.interpolate` Suite (`$std::advmath::approx`)

```vetra
$cls: ($name <- "Interp1d") {
    $mtd: "new"(&$arr[float64] x, &$arr[float64] y, str kind <- "linear", bool bounds_error <- true) -> Interp1d;
    $mtd: "eval"(&$arr[float64] x_new) -> $arr[float64];
}

$cls: ($name <- "BSpline") {
    $attr: t: $arr[float64]; $attr: c: $arr[float64]; $attr: k: u32;
    $static $method: "new"(&$arr[float64] knots_t, &$arr[float64] coef_c, u32 k, bool extrapolate <- true) -> BSpline;
    $static $method: "make_interp_spline"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u) -> BSpline;
    $static $method: "make_lsq_spline"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] t, u32 k <- 3u) -> BSpline;
    $static $method: "make_smoothing_spline"(&$arr[float64] x, &$arr[float64] y, Option[float64] lam <- None) -> BSpline;
    $mtd: "eval"(&$arr[float64] x, u32 nu <- 0u) -> $arr[float64];
    $mtd: "derivative"(u32 nu <- 1u) -> BSpline;
    $mtd: "antiderivative"(u32 nu <- 1u) -> BSpline;
    $mtd: "integrate"(float64 a, float64 b) -> float64;
}

# Full scipy.interpolate Classes & Functions:
# - 1D Piecewise & Polynomial Interpolators: CubicSpline, PchipInterpolator, Akima1DInterpolator,
#   CubicHermiteSpline, BarycentricInterpolator, KroghInterpolator, BPoly, PPoly, FloaterHormannInterpolator
# - N-D Grid & Scattered Interpolators: RegularGridInterpolator, NdBSpline, NdPPoly,
#   LinearNDInterpolator, NearestNDInterpolator, CloughTocher2DInterpolator, RBFInterpolator
# - FITPACK Splines: UnivariateSpline, InterpolatedUnivariateSpline, LSQUnivariateSpline,
#   BivariateSpline, SmoothBivariateSpline, LSQBivariateSpline, RectBivariateSpline, RectSphereBivariateSpline
$cls: "InterpolateOps" {
    $mtd: "interpn"(&$arr[$arr[float64]] points, &Tensor[float64, 0u] values, &Mat[float64] xi, str method <- "linear") -> $arr[float64];
    $mtd: "griddata"(&Mat[float64] points, &$arr[float64] values, &Mat[float64] xi, str method <- "linear") -> $arr[float64];
    $mtd: "lagrange"(&$arr[float64] x, &$arr[float64] w) -> Polynomial[float64];
    $mtd: "pade"(&$arr[float64] an, usize m, Option[usize] n <- None) -> (Polynomial[float64] p, Polynomial[float64] q);
}
```

---

# 51. CONTINUED FRACTIONS, GENERALIZED HYPERGEOMETRIC ${}_pF_q$ & FORMAL `$stmac` SPECIFICATION

## 51.1 Lentz Continued Fractions (`ContinuedFraction`) & Generalized Hypergeometric ${}_pF_q$
- **Modified Lentz Continued Fraction Evaluator (`ContinuedFraction`)**: Evaluates $f(z) = b_0 + \cfrac{a_1}{b_1 + \cfrac{a_2}{b_2 + \cdots}}$ with $10^{-30}$ tiny-pivot protection for incomplete gamma, incomplete beta, exponential integrals $E_n(z)$, and Bessel ratio $J_\nu(z)/J_{\nu-1}(z)$.
- **Generalized Hypergeometric Function ${}_pF_q(a_1,\dots,a_p; b_1,\dots,b_q; z)$**: Adaptive Taylor series, analytic continuation $z \to 1/z$, and Padé/Levin acceleration for Gauss ${}_2F_1$, Kummer ${}_1F_1$, and Meijer $G$-functions.

```vetra
@error_band("E12200..E12219")
$enum: SeriesApproxError : uint16 {
    ERR_SERIES_APPROX_OUTSIDE_RADIUS_OF_CONVERGENCE = 12200,
    ERR_SERIES_APPROX_REMEZ_NON_ALTERNATING_EXTREMA = 12201,
    ERR_SERIES_APPROX_LOEWNER_MATRIX_SINGULAR = 12202,
    ERR_SERIES_APPROX_POLE_ON_INTERVAL = 12203,
    ERR_SERIES_APPROX_KNOTS_NOT_INCREASING = 12204,
    ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM = 12205,
    ERR_SERIES_APPROX_ORDER_TOO_LARGE = 12206,
    ERR_SERIES_APPROX_NOT_CONVERGED = 12207,
    ERR_SERIES_APPROX_DOMAIN = 12208,
    ERR_SERIES_APPROX_OVERFLOW = 12209,
    ERR_SERIES_APPROX_SINGULAR_PADE = 12210,
    ERR_SERIES_APPROX_LENGTH_MISMATCH = 12211,
    ERR_SERIES_APPROX_INVALID_PARAMETER = 12212,
    ERR_SERIES_APPROX_DIVERGENT_SERIES = 12213,
    ERR_SERIES_APPROX_NO_BRANCH = 12214
}

$struct: ContinuedFraction {
    Fn[(float64 a_k, float64 b_k)(u32)] coeff_generator;
    $mtd: "eval_modified_lentz"(float64 b0, float64 tol <- 1e-15, u32 max_depth <- 1000u) -> Result[float64, SeriesApproxError];
}

$struct: $state_series_uninitialized {
    u64 job_id;
}

$struct: $state_series_jet_propagating {
    u32 current_degree_k;
    float64 estimated_radius_R;
}

$struct: $state_series_wynn_levin_table {
    u32 tableau_diagonal;
    float64 accelerated_partial_sum;
    float64 delta_estimate;
}

$struct: $state_series_remez_exchange_iter {
    u32 exchange_sweep;
    float64 equioscillation_deviation;
    float64 minimax_error_E;
}

$struct: $state_series_aaa_loewner_svd {
    u32 barycentric_degree_m;
    float64 max_greedy_residual;
}

$struct: $state_series_approximant_certified {
    float64 uniform_inf_norm_error;
    u32 final_degree_or_terms;
}

$struct: $state_series_divergent_or_pole_fault {
    SeriesApproxError error_code;
}

$stmac: ($name <- "SeriesAndApproximationStateMachine"; $model <- finite-state-machines) {
    $states: [$struct:$state_series_uninitialized, $struct:$state_series_jet_propagating, $struct:$state_series_wynn_levin_table, $struct:$state_series_remez_exchange_iter, $struct:$state_series_aaa_loewner_svd, $struct:$state_series_approximant_certified, $struct:$state_series_divergent_or_pole_fault];
    $init: $struct:$state_series_uninitialized;
    # terminal states (no outgoing transition): $state_series_approximant_certified, $state_series_divergent_or_pole_fault

    $transition: (from: $state_series_uninitialized, to: $state_series_jet_propagating, on: trigger);   # "propagate_truncated_taylor_jet"
    $transition: (from: $state_series_jet_propagating, to: $state_series_divergent_or_pole_fault, on: trigger);   # "evaluation_point_exceeds_cauchy_hadamard_radius"
    $transition: (from: $state_series_jet_propagating, to: $state_series_approximant_certified, on: trigger);   # "lagrange_remainder_within_tolerance"
    $transition: (from: $state_series_uninitialized, to: $state_series_wynn_levin_table, on: trigger);   # "feed_partial_sums_to_levin_u_or_epsilon"
    $transition: (from: $state_series_wynn_levin_table, to: $state_series_approximant_certified, on: trigger);   # "sequence_transformation_stabilized"
    $transition: (from: $state_series_uninitialized, to: $state_series_remez_exchange_iter, on: trigger);   # "seed_chebyshev_extrema_reference_nodes"
    $transition: (from: $state_series_remez_exchange_iter, to: $state_series_approximant_certified, on: trigger);   # "chebyshev_alternation_theorem_satisfied"
    $transition: (from: $state_series_uninitialized, to: $state_series_aaa_loewner_svd, on: trigger);   # "greedy_support_point_loewner_svd_step"
    $transition: (from: $state_series_aaa_loewner_svd, to: $state_series_approximant_certified, on: trigger);   # "aaa_barycentric_rational_converged"
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_remez_aaa_approx_pipeline"(Fn[float64(float64)] f, float64 a, float64 b, u32 deg) -> Result[(PowerSeries, float64), SeriesApproxError] {
    $ret RationalApprox::minimax_remez(f, a, b, deg);
}
```

---

# 52. TYPED SIGNATURES, EDGE CASES, ERROR BANDING & SMOKE TEST

## 52.1 Missing Structs, `scipy.interpolate` Classes & `scipy.special` Signatures

```vetra
$struct: HypergeometricPfq {
    $arr[float64] upper_a;
    $arr[float64] lower_b;
    $mtd: "eval"(cmplx-float64 z, float64 tol <- 1e-14) -> Result[cmplx-float64, SeriesApproxError];
}

$struct: AsymptoticStirlingSeries {
    u32 max_terms;
    $mtd: "log_gamma_asymp"(float64 x) -> float64;
    $mtd: "factorial_ratio"(u64 n, u64 k) -> float64;
}

# Core scipy.interpolate classes
$cls: ($name <- "CubicSpline") {
    $attr: c: Mat[float64]; $attr: x: $arr[float64];
    $static $method: "new"(&$arr[float64] x, &$arr[float64] y, SplineBoundary bc <- SplineBoundary::NotAKnot, bool extrapolate <- true) -> Result[CubicSpline, SeriesApproxError];
    $mtd: "eval"(&$arr[float64] x_new, u32 nu <- 0u) -> $arr[float64];
    $mtd: "integrate"(float64 a, float64 b) -> float64;
}
$cls: ($name <- "PchipInterpolator")   { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, bool extrapolate <- true) -> PchipInterpolator; $mtd: "eval"(&$arr[float64] x_new) -> $arr[float64]; }
$cls: ($name <- "Akima1DInterpolator") { $static $method: "new"(&$arr[float64] x, &$arr[float64] y) -> Akima1DInterpolator; $mtd: "eval"(&$arr[float64] x_new) -> $arr[float64]; }
$cls: ($name <- "RegularGridInterpolator") { $static $method: "new"(&$arr[$arr[float64]] points, &Tensor[float64, 0u] values, str method <- "linear") -> RegularGridInterpolator; $mtd: "eval"(&Mat[float64] xi) -> $arr[float64]; }
$cls: ($name <- "RBFInterpolator")     { $static $method: "new"(&Mat[float64] y, &$arr[float64] d, RbfKernel kernel <- RbfKernel::ThinPlateSpline, float64 smoothing <- 0.0) -> RBFInterpolator; $mtd: "eval"(&Mat[float64] x) -> $arr[float64]; }
$cls: ($name <- "PPoly")               { $attr: c: Mat[float64]; $attr: x: $arr[float64]; $mtd: "eval"(&$arr[float64] x_new, u32 nu <- 0u) -> $arr[float64]; }

# Key scipy.special typed signatures
$fn:"gammainc"(float64 a, float64 x) -> float64;
$fn:"gammaincc"(float64 a, float64 x) -> float64;
$fn:"betainc"(float64 a, float64 b, float64 x) -> float64;
$fn:"erfinv"(float64 y) -> float64;
$fn:"erfcinv"(float64 y) -> float64;
$fn:"fresnel"(float64 x) -> (float64 ssa, float64 csa);
$fn:"hyp2f1"(float64 a, float64 b, float64 c, float64 z) -> float64;
$fn:"hyp1f1"(float64 a, float64 b, float64 x) -> float64;
$fn:"expit"(float64 x) -> float64;
$fn:"logit"(float64 p) -> float64;
$fn:"logsumexp"(&$arr[float64] a) -> float64;
$fn:"voigt_profile"(float64 x, float64 sigma, float64 gamma) -> float64;
```

## 52.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `PowerSeries::invert_revert` with `c[1] == 0.0` | `Err(SeriesApproxError::ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM)` (E12205) | Lagrange inversion requires `f'(x0) != 0` |
| `CubicSpline` with non-strictly-increasing `x` | `Err(SeriesApproxError::ERR_SERIES_APPROX_KNOTS_NOT_INCREASING)` (E12204) | Knots must satisfy `x[0] < x[1] < ... < x[n-1]` |
| `logsumexp` on empty array | Returns `-inf` | Uses max-shift trick to prevent overflow/underflow |
| `expit(x)` for very negative / positive `x` | No `exp` overflow; subnormal for `-745.13 < x < -708.4` (`expit(-709) = 1.2e-308`), exactly `0.0` for `x <= -745.13`, exactly `1.0` for `x >= 36.74` | Sign-split `exp(x)/(1+exp(x))` vs `1/(1+exp(-x))`, branch-free SIMD kernel (details in section 11.3) |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SeriesApproxError` -> `@error_band("E12200..E12219")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `PowerSeries`, `AaaRational`, `CubicSpline`, and `BSpline` own their coefficient arrays in `$vmem.$tier0_cache` / `$tier2_dram`; all `.eval()` and `SpecialFunctions` calls are pure and `$sync`-safe.

```vetra
$test: "advmath_series_approx_and_special_smoke" {
    $var: PowerSeries s <- ExpansionCatalog::maclaurin_sin(7u);
    assert_true(abs(s.eval_horner(0.5) - sin(0.5)) < 1e-8);
    assert_eq(SequenceSumEngine::sum_cubes(10u), 3025u128);
    assert_true(abs(erfinv(erf(0.75)) - 0.75) < 1e-12);
    assert_true(abs(logsumexp(&[0.0, 0.0]) - ln2_v) < 1e-12);
}
```

---

# 53. EXECUTION MODEL, TIER POLICY & NUMERIC CONTRACTS

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| Evaluation kernels (`eval`, `eval_horner`, `derivative`, closed-form sums, every scalar `SpecialFunctions` entry, `ContinuedFraction::eval_modified_lentz`) | COMPUTE (synchronous on the calling `$routine`, never parks, never takes a lock) | Loops longer than `2^14` element-steps insert a cooperative `$yield` so a long `eval` over a million points never starves peers on the same `$tc` lane. |
| Fitting / table construction (`BarycentricChebyshev::fit_adaptive`, `RationalApprox::minimax_remez`, `RationalApprox::aaa`, `SplineAndSurrogate::rbf_interpolate`, `kriging_gp_fit`, `approximate_infinite_series`, `BSpline::make_smoothing_spline`, `RBFInterpolator::new`) | COMPUTE for `n <= 4096` samples or `deg <= 64`; larger problems use the `*_async` variants | Every `*_async` variant returns `$handle[Result[T, SeriesApproxError]]` immediately; completion is delivered through `$intr_cycle`; `await h` parks only the awaiting routine. The blocking-looking synchronous call of NumPy/SciPy never blocks an OS thread here. |
| Batched evaluation on `$tier1_vram` (`eval` over `&Tensor` / `$arr` of `>= 65 536` points when a `$gpu` target is present) | ASYNC (`$handle[$arr[float64]]`) | Kernel launch is asynchronous; the only gate is the device-side completion `$intr`. |
| SYNC-GATE | none | This library owns no top-half ISR, page-table commit, capability trap or durability fence. Scratch memory comes from the caller's `$tc` arena; the TLB commit of a fresh slab is the allocator's gate. |

**Memory and tier policy.** Coefficient/knot/weight arrays of `PowerSeries`, `PadeRational`, `ChebyshevSeries`, `CubicSpline`, `BSpline`, `PPoly`, `AaaRational` live in `$vmem.$tier0_cache` while the total is `<= 32 KiB` (fits L1d with the evaluation vector) and in `$tier2_dram` otherwise; `RBFInterpolator` / `kriging_gp_fit` dense systems (`n^2` doubles) are placed in `$tier2_dram` and promoted to `$tier1_vram` when a GPU target is available and `n >= 2048`. `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` are never selected implicitly; a caller may pin a table with the `@Hod: "vmem_tier"(...)` decorator exactly as in section 4.

**Floating-point contract.**
- All kernels are IEEE-754 binary64 unless the signature says `float32`/`cmplx-float64`. Unchecked scalar forms follow C99 Annex F: domain errors return `nan`, poles return `+-inf`, and no `Result` is allocated; the `try_*` companion (e.g. `try_gammaln`, `try_hyp2f1`) returns `Result[float64, SeriesApproxError]` with `ERR_SERIES_APPROX_DOMAIN`.
- `nan` in, `nan` out without an error. `-0.0` is preserved (`erf(-0.0) == -0.0`, `expit(-0.0) == 0.5`).
- Reproducibility: kernels are evaluated under `$fenv: ($round <- FE_TONEAREST)`; the compiler barrier forbids FMA re-association across a kernel boundary, so results are bit-identical on x86-64 (AVX2/AVX-512) and ARM64 (NEON/SVE2) for a fixed compiler version. Parallel reductions (`logsumexp` on a tensor, `sum_powers_faulhaber` over a batch) use a fixed pairwise tree whose shape depends only on `n`, never on the thread count.
- Accuracy targets (design targets verified by the golden tests of section 14, not guarantees of the hardware): `exp`-class, `gamma`, `erf`, `expit`, `logit` `<= 2 ulp`, `erfc` `<= 3 ulp` (`gamma`, `gammaln`, `erf`, `erfc` delegate to the verified kernels of [`std-numerics-library.md`](std-numerics-library.md) Section 19, whose measured maxima are `1.67`, `2.52`, `1.19`, `2.69` ulp); Bessel/Airy/Struve `<= 8 ulp` for `|x| <= 1000`, relative error `<= 1e-13` beyond; elliptic and Carlson integrals `<= 4 ulp`; incomplete gamma/beta `<= 1e-14` relative; `hyp2f1`/`hyp1f1` `<= 1e-12` relative away from the unit circle and Stokes lines (documented per row in section 11).

---

# 54. TAYLOR JETS, POWER-SERIES ALGEBRA & LAURENT SERIES

## 54.1 `TaylorJet`: truncated power-series arithmetic

`TaylorJet` (referenced by `ExpansionCatalog::taylor_series`) is the value type of forward-mode Taylor arithmetic: a pair `(x0, c[0..=N])` representing `sum_k c[k] (x - x0)^k + O((x - x0)^{N+1})`, with `c[k] = f^{(k)}(x0) / k!`. A user function written against `TaylorJet` is differentiated to order `N` in one forward pass at `O(N^2)` per multiplication (no symbolic expansion, no finite differences).

```vetra
$struct: TaylorJet {
    float64 x0;
    $arr[float64] c;                                   # c[k] = f^(k)(x0) / k!; length N + 1

    $mtd:"variable"(float64 x0, u32 order_N) -> TaylorJet;            # c = [x0, 1, 0, ...]
    $mtd:"constant"(float64 v, u32 order_N) -> TaylorJet;
    $mtd:"degree"() -> u32;
    $mtd:"add"(&TaylorJet o) -> TaylorJet;                 # O(N)
    $mtd:"neg"() -> TaylorJet;
    $mtd:"mul"(&TaylorJet o) -> TaylorJet;                 # truncated Cauchy product, O(N^2)
    $mtd:"div"(&TaylorJet o) -> Result[TaylorJet, SeriesApproxError];   # ERR_SERIES_APPROX_POLE_ON_INTERVAL if o.c[0] == 0
    $mtd:"exp"() -> TaylorJet;
    $mtd:"ln"() -> Result[TaylorJet, SeriesApproxError];     # c[0] > 0 required
    $mtd:"powf"(float64 alpha) -> Result[TaylorJet, SeriesApproxError];
    $mtd:"sqrt"() -> Result[TaylorJet, SeriesApproxError];
    $mtd:"sin_cos"() -> (TaylorJet sin, TaylorJet cos);      # coupled recurrence, one pass
    $mtd:"atan"() -> TaylorJet;
    $mtd:"derivative"() -> TaylorJet;                        # drops one order of accuracy
    $mtd:"eval"(float64 x) -> float64;                     # Horner, O(N)
}
```

The recurrences used by the kernels (`a`, `b` input jets, `e`, `l`, `s`, `c` output jets, all `O(N^2)` total):

| Operation | Recurrence for `k = 0..N` | Requirement |
| :--- | :--- | :--- |
| Product `a*b` | `p_k = sum_{i=0}^{k} a_i b_{k-i}` | none |
| Quotient `a/b` | `q_k = (a_k - sum_{i=1}^{k} b_i q_{k-i}) / b_0` | `b_0 != 0` |
| `e = exp(a)` | `e_0 = exp(a_0)`, `e_k = (1/k) sum_{j=1}^{k} j a_j e_{k-j}` | none |
| `l = ln(a)` | `l_0 = ln(a_0)`, `l_k = (a_k - (1/k) sum_{j=1}^{k-1} j l_j a_{k-j}) / a_0` | `a_0 > 0` |
| `p = a^alpha` | `p_0 = a_0^alpha`, `p_k = (1/(k a_0)) sum_{j=1}^{k} (alpha j - (k - j)) a_j p_{k-j}` | `a_0 > 0` (or `alpha` integer) |
| `r = sqrt(a)` | `p = a^{1/2}` special case; `r_k = (a_k - sum_{j=1}^{k-1} r_j r_{k-j}) / (2 r_0)` | `a_0 > 0` |
| `(s, c) = (sin a, cos a)` | `s_k = (1/k) sum_{j=1}^{k} j a_j c_{k-j}`, `c_k = -(1/k) sum_{j=1}^{k} j a_j s_{k-j}` | none |
| `t = atan(a)` | `d = 1 + a*a` (product), `t_k = (k a_k - sum_{j=1}^{k-1} j t_j d_{k-j}) / (k d_0)` | none |

Composition `f(g(x))` of two jets uses Brent-Kung (`O(N^2 sqrt(N))`) for `N > 32` and the Horner-by-Cauchy-product method (`O(N^3)`) below; `series_revert` uses the Lagrange inversion formula `[x^n] f^{-1}(x) = (1/n) [w^{n-1}] (w / f(w))^n` (valid when `f(0) = 0`, `f'(0) != 0`; `c[1] == 0` returns `ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM`).

## 54.2 Radius of convergence, truncation bounds and economisation

| Quantity | Formula / method | Notes |
| :--- | :--- | :--- |
| Cauchy–Hadamard radius | `1/R = limsup |c_k|^{1/k}` | `radius_of_convergence` is `None` when the jet is too short to certify; the estimate from the last 8 coefficients is reported with its Domb–Sykes slope as `estimated_radius_R` (state `$state_series_jet_propagating`). |
| Ratio / Domb–Sykes | `c_k / c_{k-1} ~ (1/R)(1 - (1+g)/k)` | Linear fit of the ratio against `1/k` gives `R` and the singularity exponent `g`. |
| Cauchy estimate | `|c_k| <= M(r) / r^k`, `M(r) = max_{|z-x0|=r} |f|` | Used to bound the tail of complex-analytic functions. |
| Lagrange remainder | `|R_N(x)| <= M_{N+1} |x - x0|^{N+1} / (N+1)!` | `M_{N+1} >= max |f^{(N+1)}|` on the interval is supplied by the caller. |
| Alternating tail | `|R_N| <= |c_{N+1} (x - x0)^{N+1}|` when terms decrease in magnitude | Checked by `eval_maclaurin_approx`. |
| Economisation | replace `x^k` by the Chebyshev polynomial identity `x^k = 2^{1-k} T_k + ...`, drop trailing `T_j` while the sum of dropped `|a_j|` stays `<= drop_tol` | `economize_chebyshev`; the result has degree `<= N`, error `<= drop_tol + R_N`. |

Additional canonical expansions (beyond the table of section 1.2); every row is checked by the `$test` in section 14:

| Function | Series (first terms) | Radius |
| :--- | :--- | :---: |
| `tan x` | `x + x^3/3 + 2x^5/15 + 17x^7/315 + 62x^9/2835 + ...` | `pi/2` |
| `tanh x` | `x - x^3/3 + 2x^5/15 - 17x^7/315 + ...` | `pi/2` |
| `sec x` | `1 + x^2/2 + 5x^4/24 + 61x^6/720 + ...` (Euler numbers) | `pi/2` |
| `arcsin x` | `x + x^3/6 + 3x^5/40 + 5x^7/112 + ...` | `1` |
| `W(x)` (Lambert, principal) | `sum_{n>=1} (-n)^{n-1} x^n / n!` | `1/e` |
| `erf x` | `(2/sqrt(pi)) sum_{k>=0} (-1)^k x^{2k+1} / (k! (2k+1))` | `inf` |
| `J_0(x)` | `sum_{k>=0} (-1)^k (x/2)^{2k} / (k!)^2` | `inf` |
| `1/Gamma(x)` | `x + gamma x^2 + (gamma^2/2 - pi^2/12) x^3 + ...` | `inf` |

## 54.3 `LaurentSeries` and residues

`LaurentSeries` stores `c_k` for `k in [-m, N]` around `z0`. `residue_c_minus_1` returns `c_{-1}`; for a pole of known order `p`, `ExpansionCatalog::laurent_at_pole(f_jet, z0, p, N)` multiplies by `(z - z0)^p`, Taylor-expands the regular part in one jet pass and shifts the index, so no contour integral is needed. When `p` is unknown the contour method `c_k = (1/(2 pi i)) oint f(z) (z - z0)^{-k-1} dz` is evaluated with the trapezoid rule on `M = 64` points of a circle of radius `r` (exponentially convergent for analytic annuli), at `O(M N)` cost. A pole on the circle gives `ERR_SERIES_APPROX_POLE_ON_INTERVAL`.

```vetra
# Taylor jets: differentiate g(x) = exp(x) - sin(x)/x to order 6 at x0 = 0.5 in one forward pass.
$fn:"g_demo"(TaylorJet x) -> Result[TaylorJet, SeriesApproxError] {
    $var: auto sc <- x.sin_cos();
    $var: TaylorJet q <- sc.sin.div(&x)?;               # ERR_SERIES_APPROX_POLE_ON_INTERVAL if x.c[0] == 0
    $ret x.exp().add(&q.neg());
}

$fn:"jet_demo"() -> Result[float64, SeriesApproxError] {
    $var: TaylorJet x <- TaylorJet::variable(0.5, 6u);
    $var: TaylorJet y <- g_demo(x)?;
    # y.c[k] = g^(k)(0.5) / k!, so the third derivative is 3! * y.c[3]
    $ret 6.0 * y.c[3];
}
```

---

# 55. SEQUENCE TRANSFORMATIONS, CONVERGENCE ACCELERATION & SUMMATION FORMULAS

## 55.1 Convergence tests (`test_series_convergence`)

| Test | Condition | Verdict |
| :--- | :--- | :--- |
| `n`-th term | `lim a_n != 0` | Divergent |
| Ratio (d'Alembert) | `L = lim |a_{n+1}/a_n|` | `L < 1` absolutely convergent, `L > 1` divergent, `L == 1` inconclusive |
| Root (Cauchy) | `L = limsup |a_n|^{1/n}` | same thresholds, strictly stronger than the ratio test |
| Raabe | `R = lim n (|a_n/a_{n+1}| - 1)` | `R > 1` convergent, `R < 1` divergent |
| Gauss | `|a_n/a_{n+1}| = 1 + h/n + O(n^{-1-e})` | `h > 1` convergent, `h <= 1` divergent |
| Integral | `a_n = f(n)`, `f` positive decreasing | converges iff `int_1^inf f` finite; remainder `int_{N+1}^inf f <= R_N <= int_N^inf f` |
| Comparison / limit comparison | `a_n / b_n -> c in (0, inf)` | same class as `sum b_n` |
| Leibniz | `a_n` decreasing to 0, alternating | convergent; `|S - S_N| <= |a_{N+1}|` |
| Dirichlet / Abel | bounded partial sums times monotone null sequence | conditionally convergent |
| Condensation (Cauchy) | `a_n` decreasing | `sum a_n` and `sum 2^k a_{2^k}` have the same class |

The numerical limit for the ratio/root tests is estimated from `n = 2^8 .. 2^16` by Richardson extrapolation of `|a_{n+1}/a_n|`; `InconclusiveHigherOrder` is returned (no error) when `|L - 1| < 1e-6` and Raabe/Gauss do not decide.

## 55.2 Sequence transformations and their domains

| Method | Formula | Best for | Cost |
| :--- | :--- | :--- | :--- |
| Aitken `Delta^2` | `A_n = S_n - (S_{n+1} - S_n)^2 / (S_{n+2} - 2 S_{n+1} + S_n)` | linearly convergent `S_n - S ~ r^n` | `O(1)` per term |
| Shanks `e_k` | ratio of Hankel determinants of `S_n .. S_{n+2k}`; `e_1 =` Aitken | sums of `k` exponentials | `O(k^3)` direct, `O(k^2)` via Wynn |
| Wynn epsilon | `eps_{-1}^{(n)} = 0`, `eps_0^{(n)} = S_n`, `eps_{k+1}^{(n)} = eps_{k-1}^{(n+1)} + 1 / (eps_k^{(n+1)} - eps_k^{(n)})`; even columns `eps_{2k}^{(n)} = e_k(S_n)` | linear + alternating | `O(m^2)` for `m` terms |
| Richardson | `R_n = (2^p S_{2n} - S_n) / (2^p - 1)` for `S_n = S + c n^{-p} + ...` | logarithmic convergence with known power `p` | `O(1)` per level |
| Levin `u` | `L_k^{(n)} = sum_{j=0}^{k} (-1)^j C(k,j) ((b+n+j)/(b+n+k))^{k-1} S_{n+j}/w_{n+j}  /  sum_j (-1)^j C(k,j) ((b+n+j)/(b+n+k))^{k-1} / w_{n+j}` with `w_n = (b+n) a_n` | logarithmic (`zeta(2)`-like) and mixed | `O(k)` per column |
| Levin `t` / `v` | `w_n = a_n` (`t`), `w_n = a_n a_{n+1} / (a_n - a_{n+1})` (`v`) | alternating (`t`), both (`v`) | `O(k)` |
| Euler / van Wijngaarden | repeated averaging of partial sums of an alternating series | alternating, monotone terms | `O(m^2)` |
| Cohen–Villegas–Zagier | Chebyshev-weighted sum, error `~ (3 + 2 sqrt(2))^{-n}` after `n` terms | alternating `sum (-1)^k a_k` with `a_k` a moment sequence | `O(n)` |
| Euler–Maclaurin | `sum_{k=a}^{b} f(k) = int_a^b f + (f(a) + f(b))/2 + sum_{j=1}^{p} B_{2j}/(2j)! (f^{(2j-1)}(b) - f^{(2j-1)}(a)) + R_p` | smooth `f` (tail sums, `zeta`, `psi`) | `O(p)` after one integral |
| Padé-Borel | Borel transform `B(t) = sum a_k t^k / k!`, Padé `[L/M]`, Laplace integral | divergent asymptotic series | `O(n^3)` |

`approximate_infinite_series` selects the accelerator from the measured convergence class when `method` is the sentinel `InfiniteSumAccel::Auto`; the enum values `Auto`, `CohenVillegasZagier` and `Richardson` are appended to `InfiniteSumAccel` (declaration in section 2.2).

**Worked numbers (reproduced by the `$test` of section 14).**
- `ln 2 = 1 - 1/2 + 1/3 - ...`: the 9th raw partial sum is `0.7456349206`, error `5.2e-2`; Wynn `eps_8` built from the same nine partial sums is `0.69314733235`, error `1.5e-7`; Cohen–Villegas–Zagier with `n = 8` terms gives `0.6931471987`, error `1.8e-8`.
- `zeta(2) = sum 1/k^2`: Euler–Maclaurin with the default direct-sum cutoff `N = 10` (first nine terms summed directly), tail from `N = 10`, `p = 3` gives `1.6449340668808`, error `3.3e-11` (raw partial sum error `1.05e-1`).
- `H_100 = 5.187377517639621`; the asymptotic form `ln n + gamma + 1/(2n) - 1/(12 n^2)` gives `5.18737751755629`, the difference `8.3e-11` equals the next term `1/(120 n^4)`.

## 55.3 Closed-form power sums

`sum_powers_faulhaber(n, p) = (1/(p+1)) sum_{j=0}^{p} C(p+1, j) B_j n^{p+1-j}` uses the Bernoulli numbers with the convention **`B_1 = +1/2`** (the convention that makes the formula sum `1^p + ... + n^p`; with `B_1 = -1/2` the sum would run `0 .. n-1`). Exact check: `p = 4`, `n = 10` gives `25333`. `B_0 = 1`, `B_2 = 1/6`, `B_4 = -1/30`, `B_6 = 1/42`, `B_8 = -1/30`, `B_10 = 5/66`, `B_12 = -691/2730`; odd `B_j = 0` for `j >= 3`. The table is stored as exact `Ratio` pairs up to `B_60`; larger `p` returns `ERR_SERIES_APPROX_ORDER_TOO_LARGE`.

```vetra
$fn:"sum_powers_faulhaber_exact"(u64 n, u32 power_p) -> Result[u128, SeriesApproxError];   # ERR_SERIES_APPROX_OVERFLOW when the sum exceeds 2^128 - 1
$fn:"bernoulli_number"(u32 j) -> Result[(i128 num, u128 den), SeriesApproxError];           # exact, j <= 60
$fn:"cohen_villegas_zagier"(Fn[float64(u64)] a_k, u32 n_terms <- 24u) -> float64;
$fn:"aitken_delta2"(&$arr[float64] partial_sums) -> $arr[float64];
$fn:"wynn_epsilon"(&$arr[float64] partial_sums) -> WynnEpsilonTable;
$fn:"richardson_extrapolate"(&$arr[float64] seq, float64 p, float64 ratio <- 2.0) -> $arr[float64];

$struct: WynnEpsilonTable {
    $arr[$arr[float64]] columns;                        # columns[0] = eps_{-1} (zeros), columns[1] = S_n, ...
    $mtd:"best_estimate"() -> (float64 value, float64 error_estimate);   # last even-column entry vs previous even column
}
```

```vetra
# Sum 1/k^2 exactly to ~1e-11 with Euler-Maclaurin and verify against pi^2/6
$fn:"zeta2_demo"() -> Result[float64, SeriesApproxError] {
    $var: SolverReport[float64] r <- SequenceSumEngine::euler_maclaurin_sum(|float64 k| 1.0 / (k * k), 1u64, 3u8);
    $ret r.value;                                       # 1.6449340668808 (pi^2/6 = 1.6449340668482)
}
```

---

# 56. CHEBYSHEV SERIES, MINIMAX (REMEZ), PADÉ & AAA RATIONAL APPROXIMATION

## 56.1 Chebyshev series (`ChebyshevSeries`)

`BarycentricChebyshev` is the evaluation form; `ChebyshevSeries` is the coefficient form `f(x) ~ sum_{k=0}^{n} a_k T_k(t)`, `t = (2x - (a+b))/(b-a)`, with `a_k` computed from the `n+1` Chebyshev points of the second kind `t_j = cos(pi j / n)` by a type-I DCT in `O(n log n)`. Evaluation uses Clenshaw's recurrence `b_k = a_k + 2 t b_{k+1} - b_{k+2}`, `f = b_0 - t b_1` (backward stable, `O(n)`). `fit_adaptive` doubles `n` (16, 32, 64, ... up to `2^20`) until the trailing 15% of coefficients fall below `tol * max|a_k|` ("chop"), then truncates; it returns `ERR_SERIES_APPROX_NOT_CONVERGED` if the limit is reached (non-smooth `f`).

```vetra
$struct: ChebyshevSeries {
    float64 a;  float64 b;
    $arr[float64] coeff;                                # a_0..a_n
    $mtd:"fit"(Fn[float64(float64)] f, float64 a, float64 b, u32 n) -> ChebyshevSeries;
    $mtd:"fit_adaptive"(Fn[float64(float64)] f, float64 a, float64 b, float64 tol <- 1e-13) -> Result[ChebyshevSeries, SeriesApproxError];
    $mtd:"eval_clenshaw"(float64 x) -> float64;
    $mtd:"derivative"() -> ChebyshevSeries;     # b_{k-1} = b_{k+1} + 2 k a_k
    $mtd:"antiderivative"() -> ChebyshevSeries;
    $mtd:"integrate_domain"() -> float64;       # Clenshaw-Curtis: 2 a_{2j}/(1-4j^2) summed over j
    $mtd:"roots"() -> Result[$arr[float64], SeriesApproxError];   # colleague-matrix eigenvalues, O(n^3), see std-linalg-decompositions
    $mtd:"to_power_series"() -> PowerSeries;    # ill-conditioned beyond n ~ 30; diagnostic only
}
```

Fact table: Chebyshev truncation error `<= sum_{k>n} |a_k|`; for `f` analytic inside the Bernstein ellipse with parameter `rho > 1`, `|a_k| = O(rho^{-k})`; the Lebesgue constant of Chebyshev nodes is `Lambda_n ~ (2/pi) ln n + 0.9625` (`n = 32` gives `3.17`), whereas equispaced nodes give `Lambda_n ~ 2^{n+1} / (e n ln n)`, the origin of the Runge phenomenon on `1/(1+25x^2)`. Barycentric weights for second-kind Chebyshev points are `w_j = (-1)^j` with `w_0` and `w_n` halved; `p(x) = (sum_j w_j f_j / (x - x_j)) / (sum_j w_j / (x - x_j))`, evaluation `O(n)`, stable.

## 56.2 Minimax approximation (`minimax_remez`)

By the Chebyshev equioscillation theorem the best degree-`n` polynomial approximation to continuous `f` on `[a, b]` is the unique `p` whose error `e = f - p` attains `+-E` with alternating sign at `n + 2` points. The Remez exchange loop: (1) start from the Chebyshev extrema; (2) solve the linear system `f(x_i) - p(x_i) = (-1)^i E`, `i = 0..n+1`, for the coefficients and `E`; (3) locate the `n + 2` extrema of `e` (golden-section on each sign interval) and exchange; (4) stop when `(max|e| - |E|) / |E| < 1e-6` (de la Vallée Poussin: `|E| <= E_best <= max|e|`). Non-alternating extrema (flat `f`, degree too high for the working precision) give `ERR_SERIES_APPROX_REMEZ_NON_ALTERNATING_EXTREMA`. Rational minimax `[m/k]` uses the same exchange with the nonlinear system solved by a Newton step (`minimax_remez_rational`).

Closed-form reference: the best linear approximation of `e^x` on `[0, 1]` is `p(x) = (e - 1) x + c`, `c = (1 + (e-1)(1 - ln(e-1))) / 2 = 0.8940665837`, with `E = 0.1059334163` attained at `x = 0, ln(e-1), 1`. The `$test` of section 14 asserts these numbers.

## 56.3 Padé approximants

`pade_from_series(s, L, M)` returns `[L/M]` with `q_0 = 1`: the denominator solves the Toeplitz system `sum_{j=1}^{M} q_j c_{L+i-j} = -c_{L+i}`, `i = 1..M` (LU with partial pivoting; Levinson when the matrix is genuinely Toeplitz), then `p_i = sum_{j=0}^{min(i,M)} q_j c_{i-j}`. A singular system (defect) triggers the `[L-1/M-1]` reduction; if all reductions fail the call returns `ERR_SERIES_APPROX_SINGULAR_PADE`. Example: `[2/2]` of `e^x` is `(1 + x/2 + x^2/12) / (1 - x/2 + x^2/12)`, error `x^5/720` at leading order; `[2/1]` of `ln(1+x)` is `x (6 + x) / (6 + 4x)`. Padé poles may land inside the data interval ("Froissart doublets"); `PadeRational::spurious_poles(tol)` lists pole/zero pairs closer than `tol`.

## 56.4 AAA (adaptive Antoulas–Anderson) rational approximation

```vetra
$fn:"unit_circle_samples"(u64 n, float64 radius <- 1.0) -> $arr[cmplx-float64];   # radius * exp(2 pi i j / n), j = 0..n-1
```

AAA builds a barycentric rational `r(z) = (sum_j w_j f_j / (z - z_j)) / (sum_j w_j / (z - z_j))` by greedy selection: at each step the sample with the largest residual `|f(Z_i) - r(Z_i)|` becomes a support point, and `w` is the right singular vector of the Loewner matrix `A_{ij} = (F_i - f_j) / (Z_i - z_j)` for the smallest singular value (`$state_series_aaa_loewner_svd`). Stops at `max_j residual <= tol * max|F|` (default `1e-13`) or degree 100; `LoewnerMatrixSingular` is raised when all sample values are identical constants of zero variance. Poles/residues come from a generalised eigenproblem of size `m + 1`. A sample point coinciding with a pole of `f` gives `ERR_SERIES_APPROX_POLE_ON_INTERVAL`.

```vetra
# Remez minimax of exp on [0,1], then check the equioscillation level
$fn:"remez_demo"() -> Result[float64, SeriesApproxError] {
    $var: auto lam_1 <- $lambda(float64 x): exp(x);
    $var: auto r <- RationalApprox::minimax_remez(lam_1, 0.0, 1.0, 1u)?;
    # r.best_poly.coeffs = [0.8940665837, 1.7182818285], r.max_err_E = 0.1059334163
    $ret r.max_err_E;
}

# AAA on 400 samples of tan(z) on the circle |z| = 3 (encloses the poles +-pi/2): recovers them
$fn:"aaa_poles_demo"() -> Result[$arr[cmplx-float64], SeriesApproxError] {
    $var: $arr[cmplx-float64] z <- unit_circle_samples(400u, 3.0);
    $var: $arr[cmplx-float64] f <- z.map(|cmplx-float64 w| sin(w) / cos(w));
    $var: AaaRational r <- RationalApprox::aaa(&z, &f, 1e-13)?;
    $var: auto pr <- r.poles_and_residues();
    $ret pr.poles;
}
```

---

# 57. INTERPOLATION & SPLINES — FULL `scipy.interpolate` SURFACE

## 57.1 Mathematical definitions fixed by this library

| Method | Definition | Complexity | Boundary / parameters |
| :--- | :--- | :--- | :--- |
| Piecewise-linear | `s(x) = y_i + (x - x_i)(y_{i+1} - y_i)/(x_{i+1} - x_i)` | build `O(n)`, eval `O(log n)` | `x` strictly increasing (`ERR_SERIES_APPROX_KNOTS_NOT_INCREASING`) |
| Cubic spline | `C^2` piecewise cubic, tridiagonal system for the second derivatives | build `O(n)`, eval `O(log n)` | `NaturalZeroSecondDeriv` `s''(x_0) = s''(x_n) = 0`; `ClampedFirstDeriv` `s'` given; `NotAKnot` third derivative continuous at `x_1`, `x_{n-1}` (default; needs `n >= 4`); `Periodic` `y_0 == y_n` |
| PCHIP | `C^1`, shape preserving; Fritsch–Carlson / Fritsch–Butland harmonic-mean slopes `d_i = (w_1 + w_2) / (w_1/m_{i-1} + w_2/m_i)` | `O(n)` | zero slope at local extrema; monotone data stays monotone |
| Akima / makima | `C^1`, slopes from a weighted average `d_i = (|m_{i+1} - m_i| m_{i-1} + |m_{i-1} - m_{i-2}| m_i) / (...)`; makima adds `|m_{i-1}| + |m_i|` | `O(n)` | local (no ringing) |
| B-spline | `S(x) = sum c_i B_{i,k}(x)`, de Boor recurrence `B_{i,k} = (x - t_i)/(t_{i+k} - t_i) B_{i,k-1} + (t_{i+k+1} - x)/(t_{i+k+1} - t_{i+1}) B_{i+1,k-1}` | eval `O(k^2)` | knot vector non-decreasing; `len(t) = len(c) + k + 1` |
| Smoothing spline | minimise `sum w_i (y_i - s(x_i))^2 + lambda int s''(x)^2 dx` (Reinsch); default `lambda` by GCV | `O(n)` banded | `lam <- None` selects GCV |
| FITPACK `UnivariateSpline` | minimise knots subject to `sum (w (y - s))^2 <= s` | iterative | `s = 0` interpolates, default `s = len(w)` |
| RBF | `s(x) = sum lambda_i phi(|x - x_i|) + poly(x)`; `phi` in `ThinPlateSpline` `r^2 ln r`, `Gaussian` `exp(-(eps r)^2)`, `Multiquadric` `sqrt(1 + (eps r)^2)`, `PolyharmonicSpline3` `r^3` | fit `O(n^3)`, eval `O(n)` (neighbour mode `O(k)`) | `smooth` adds `smooth * I` to the system; kernel needs polynomial degree `>= 1` for conditionally positive definite kernels |
| Kriging / GP | posterior mean `k_*^T (K + sigma^2 I)^{-1} y`, variance `k_{**} - k_*^T (K + sigma^2 I)^{-1} k_*` | fit `O(n^3)` Cholesky | `noise_var >= 1e-12` else `ERR_SERIES_APPROX_INVALID_PARAMETER` |

Evaluation outside the knot range: `extrapolate <- true` continues the end polynomial piece (cubic splines) or the end Padé/B-spline basis; `false` returns `nan`; `bounds_error <- true` (`Interp1d` only) returns `ERR_SERIES_APPROX_DOMAIN`. Execution class: build and eval are COMPUTE; `RBFInterpolator::new`/`kriging_gp_fit` expose `*_async` forms (section 6).

## 57.2 `scipy.interpolate` public-API triage (module index of SciPy 1.14/1.15)

| SciPy symbol | Vetra item | Status |
| :--- | :--- | :--- |
| `interp1d` | `Interp1d` | legacy facade, kept for migration; new code uses `CubicSpline`/`make_interp_spline` |
| `interp2d` | none | removed in SciPy 1.14; N-A (replaced by `RectBivariateSpline`, `RegularGridInterpolator`) |
| `CubicSpline`, `CubicHermiteSpline`, `PchipInterpolator`, `Akima1DInterpolator`, `BarycentricInterpolator`, `KroghInterpolator`, `FloaterHormannInterpolator`, `AAA` | classes of sections 3.1/5.1/10.3, `AaaRational` | COVERED / ADDED |
| `pchip_interpolate`, `barycentric_interpolate`, `krogh_interpolate` | `$fn` wrappers (10.3) | ADDED |
| `PPoly`, `BPoly`, `NdPPoly`, `BSpline`, `NdBSpline` | classes; `PPoly::from_spline`, `BPoly::from_derivatives`, `BPoly::from_power_basis` | COVERED / ADDED |
| `make_interp_spline`, `make_lsq_spline`, `make_smoothing_spline`, `make_splrep`, `make_splprep` | `BSpline::` statics | COVERED / ADDED |
| `splrep`, `splprep`, `splev`, `splint`, `sproot`, `spalde`, `splder`, `splantider`, `insert` | `Fitpack` function family (10.3) | ADDED |
| `bisplrep`, `bisplev`, `dblint` | `Fitpack::bisplrep`, `bisplev`, `dblint` | ADDED |
| `UnivariateSpline`, `InterpolatedUnivariateSpline`, `LSQUnivariateSpline` | `UnivariateSpline`, `InterpolatedUnivariateSpline`, `LSQUnivariateSpline` | COVERED / ADDED |
| `BivariateSpline`, `SmoothBivariateSpline`, `LSQBivariateSpline`, `RectBivariateSpline`, `RectSphereBivariateSpline`, `LSQSphereBivariateSpline`, `SmoothSphereBivariateSpline` | same class names | COVERED (first five) / ADDED (sphere variants) |
| `RegularGridInterpolator`, `interpn`, `LinearNDInterpolator`, `NearestNDInterpolator`, `CloughTocher2DInterpolator`, `griddata`, `RBFInterpolator`, `Rbf`, `NdPPoly` | classes / `InterpolateOps` | COVERED; legacy `Rbf` N-A (superseded by `RBFInterpolator`) |
| `lagrange`, `approximate_taylor_polynomial`, `pade` | `InterpolateOps::lagrange`, `approximate_taylor_polynomial`, `pade` | COVERED / ADDED |
| `splmake`, `spleval`, `spline` | none | removed in SciPy 0.19+; N-A |

## 57.3 Added signatures

```vetra
$enum: InterpExtrapolation { Extrapolate, ReturnNaN, Periodic, Error }
$enum: PiecewisePolyBasis  { Power, Bernstein }

$struct: FitpackSpline {                                # (t, c, k) triple of splrep
    $arr[float64] t;  $arr[float64] c;  u32 k;
}

$cls: "Fitpack" {
    $static $method: "splrep"(&$arr[float64] x, &$arr[float64] y, Option[&$arr[float64]] w <- None, u32 k <- 3u, float64 s <- -1.0) -> Result[FitpackSpline, SeriesApproxError];
    $static $method: "splprep"(&$arr[$arr[float64]] u_coords, u32 k <- 3u, float64 s <- -1.0) -> Result[(FitpackSpline, $arr[float64] u), SeriesApproxError];   # parametric curve
    $static $method: "splev"(&$arr[float64] x, &FitpackSpline tck, u32 der <- 0u, Option[bool] ext <- None) -> $arr[float64];
    $static $method: "splint"(float64 a, float64 b, &FitpackSpline tck) -> float64;
    $static $method: "sproot"(&FitpackSpline tck) -> $arr[float64];
    $static $method: "spalde"(float64 x, &FitpackSpline tck) -> $arr[float64];     # all derivatives 0..k at x
    $static $method: "splder"(&FitpackSpline tck, u32 n <- 1u) -> FitpackSpline;
    $static $method: "splantider"(&FitpackSpline tck, u32 n <- 1u) -> FitpackSpline;
    $static $method: "insert"(float64 x, &FitpackSpline tck, u32 m <- 1u) -> FitpackSpline;   # Boehm knot insertion
    $static $method: "bisplrep"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] z, u32 kx <- 3u, u32 ky <- 3u, float64 s <- -1.0) -> Result[$arr[float64], SeriesApproxError];
    $static $method: "bisplev"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] tck) -> Mat[float64];
    $static $method: "dblint"(float64 xa, float64 xb, float64 ya, float64 yb, &$arr[float64] tck) -> float64;
}

$fn:"pchip_interpolate"(&$arr[float64] xi, &$arr[float64] yi, &$arr[float64] x, u32 der <- 0u) -> $arr[float64];
$fn:"barycentric_interpolate"(&$arr[float64] xi, &$arr[float64] yi, &$arr[float64] x) -> $arr[float64];
$fn:"krogh_interpolate"(&$arr[float64] xi, &$arr[float64] yi, &$arr[float64] x, u32 der <- 0u) -> $arr[float64];   # Hermite data: repeated xi
$fn:"approximate_taylor_polynomial"(Fn[float64(float64)] f, float64 x, u32 degree, float64 scale, Option[u32] order <- None) -> Polynomial[float64];
$fn:"make_splrep"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u, float64 s <- 0.0, Option[&$arr[float64]] t <- None) -> Result[BSpline, SeriesApproxError];
$fn:"make_splprep"(&$arr[$arr[float64]] x, u32 k <- 3u, float64 s <- 0.0) -> Result[(BSpline, $arr[float64] u), SeriesApproxError];

$cls: "PPolyOps" {
    $static $method: "from_spline"(&BSpline tck) -> PPoly;
    $static $method: "from_bernstein_basis"(&BPoly bp) -> PPoly;
    $static $method: "from_derivatives"(&$arr[float64] xi, &$arr[$arr[float64]] yi, Option[&$arr[i64]] orders <- None) -> BPoly;   # Hermite
    $static $method: "solve"(&PPoly pp, float64 y <- 0.0, bool discontinuity <- true, bool extrapolate <- true) -> $arr[float64];
    $static $method: "roots"(&PPoly pp, bool discontinuity <- true, bool extrapolate <- true) -> $arr[float64];
    $static $method: "extend"($mut PPoly pp, &Mat[float64] c, &$arr[float64] x) -> void;
}

$cls: "FloaterHormannInterpolator" {
    $static $method: "new"(&$arr[float64] points, &$arr[float64] values, u32 d <- 3u) -> Result[FloaterHormannInterpolator, SeriesApproxError];   # barycentric rational, no real poles
    $mtd: "eval"(&$arr[float64] x) -> $arr[float64];
}

$cls: "UnivariateSpline" {
    $static $method: "new"(&$arr[float64] x, &$arr[float64] y, Option[&$arr[float64]] w <- None, u32 k <- 3u, Option[float64] s <- None) -> Result[UnivariateSpline, SeriesApproxError];
    $mtd: "eval"(&$arr[float64] x, u32 nu <- 0u) -> $arr[float64];
    $mtd: "derivative"(u32 n <- 1u) -> UnivariateSpline;
    $mtd: "antiderivative"(u32 n <- 1u) -> UnivariateSpline;
    $mtd: "integral"(float64 a, float64 b) -> float64;
    $mtd: "roots"() -> $arr[float64];
    $mtd: "get_knots"() -> $arr[float64];
    $mtd: "get_residual"() -> float64;
    $mtd: "set_smoothing_factor"(float64 s) -> void;
}
$cls: "InterpolatedUnivariateSpline" { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u) -> Result[UnivariateSpline, SeriesApproxError]; }
$cls: "LSQUnivariateSpline"          { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] t, u32 k <- 3u) -> Result[UnivariateSpline, SeriesApproxError]; }
```

```vetra
# Smooth noisy samples, then integrate and locate zeros with one spline object.
$fn:"spline_workflow"(&$arr[float64] t, &$arr[float64] y) -> Result[(float64 area, $arr[float64] zeros), SeriesApproxError] {
    $var: UnivariateSpline s <- UnivariateSpline::new(t, y, None, 3u, Some(0.05 * t.len() as float64))?;
    $ret (s.integral(t[0], t[t.len() - 1u]), s.roots());
}
```

---

# 58. SPECIAL FUNCTIONS — ALGORITHMS, IDENTITIES, ACCURACY & FULL `scipy.special` TRIAGE

## 58.1 Algorithm per family

| Family | Algorithm used by `$std::advmath::special` | Domain notes | Design accuracy |
| :--- | :--- | :--- | :--- |
| `gamma`, `gammaln`, `loggamma`, `rgamma`, `gammasgn` | Lanczos (`g = 7`, `n = 9`) for `x in (0.5, 140)`, reflection `Gamma(x)Gamma(1-x) = pi / sin(pi x)` for `x < 0.5`, Stirling series `ln Gamma(x) ~ (x - 1/2) ln x - x + (1/2) ln(2 pi) + sum_k B_{2k} / (2k(2k-1) x^{2k-1})` for `x >= 15` | poles at `0, -1, -2, ...` return `+-inf` (`gamma`) / `+inf` (`gammaln`); `gamma(x)` overflows for `x > 171.62`; `loggamma` is the complex principal branch | `<= 2 ulp` |
| `digamma`/`psi`, `polygamma(n, x)` | recurrence `psi(x+1) = psi(x) + 1/x` up to `x >= 6`, then `psi(x) ~ ln x - 1/(2x) - sum B_{2k}/(2k x^{2k})`; reflection `psi(1-x) - psi(x) = pi cot(pi x)`; `polygamma` via Hurwitz zeta `psi^{(n)}(x) = (-1)^{n+1} n! zeta(n+1, x)` | `psi(1) = -gamma = -0.5772156649015329` | `<= 3 ulp` |
| `zeta`, `zetac`, Hurwitz `zeta(s, q)` | Euler–Maclaurin with `N = 12` direct terms and 8 Bernoulli corrections; functional equation for `Re s < 0`; `zetac(s) = zeta(s) - 1` accurate for large `s` | `zeta(2) = pi^2/6`, `zeta(-1) = -1/12`, pole at `s = 1` | `<= 2 ulp` |
| `beta`, `betaln`, `betainc`, `betaincinv`, `gammainc`, `gammaincc`, `gammaincinv`, `gammainccinv` | series for small `x`, Lentz continued fraction for large `x` (section 4.1), `ln B(a,b) = ln Gamma(a) + ln Gamma(b) - ln Gamma(a+b)`; inverses by Halley iteration from the Temme/Wilson-Hilferty start | `a, b > 0`, `x in [0, 1]` | `<= 1e-14` rel. |
| `erf`, `erfc`, `erfcx`, `erfi`, `erfinv`, `erfcinv`, `dawsn`, `wofz`, `voigt_profile` | W. J. Cody rational minimax for `erf`/`erfc` (three ranges), `erfcx(x) = exp(x^2) erfc(x)` continued fraction for `x > 26`, Humlíček/Weideman `w(z)`; `erfinv` initial guess (Giles) plus two Newton steps; `voigt_profile(x, sigma, gamma) = Re w((x + i gamma)/(sigma sqrt 2)) / (sigma sqrt(2 pi))` | `erf(1) = 0.8427007929497149`, `erfinv(0.5) = 0.4769362762044699`; `erfinv(+-1) = +-inf` | `<= 2 ulp` |
| `jv`, `yv`, `iv`, `kv` (`bessel_j/y/i/k`), `jve`, `yve`, `ive`, `kve`, `hankel1/2`, `spherical_jn/yn/in/kn` | power series `|x| < 2`, Miller backward recurrence for `J_nu` of integer order, Temme's method for `Y_nu`, `K_nu` near `x -> 0`, Hankel asymptotic expansion `J_nu(x) ~ sqrt(2/(pi x)) (P cos chi - Q sin chi)` for `x > max(25, nu^2/2)`, uniform (Debye) expansion for large order | `Y_nu(x)` and `K_nu(x)` require `x > 0` (else `nan` / `-inf` at `0`); `I_nu`, `K_nu` have scaled variants `e^{-|x|} I_nu`, `e^x K_nu` to avoid overflow | `<= 8 ulp`, `|x| <= 1000` |
| `ai_zeros`, `airy`, `airye`, `itairy` | Maclaurin series `|x| < 5`, Bessel-function relation `Ai(x) = (1/pi) sqrt(x/3) K_{1/3}(2 x^{3/2} / 3)` for `x > 0`, `J_{+-1/3}` form for `x < 0` | `Ai(0) = 0.3550280538878172`; `ai_zeros(n)` via Newton on asymptotic starts | `<= 4 ulp` |
| `ellipk`, `ellipkm1`, `ellipe`, `ellipkinc`, `ellipeinc`, `ellipj`, `elliprc/rd/rf/rg/rj` | arithmetic–geometric mean for complete integrals, Carlson symmetric duplication for `R_C, R_D, R_F, R_G, R_J` and incomplete forms, descending Landen transformation for `ellipj` | parameter `m = k^2 in (-inf, 1]` (scipy convention; `ellipk(0.5) = 1.8540746773013717`, `ellipe(0.5) = 1.3506438810476755`); `ellipk(1) = +inf` | `<= 4 ulp` |
| `lambertw` (`lambert_w`) | principal and `k = -1` branches by Halley iteration `w_{n+1} = w_n - (w e^w - z) / (e^w (w+1) - (w+2)(w e^w - z)/(2w+2))` from series/asymptotic starts; branch point `z = -1/e` | `W_0(1) = 0.5671432904097838` (Omega constant); real branch `-1` only for `z in [-1/e, 0)`; other `k` complex; invalid `k` returns `ERR_SERIES_APPROX_NO_BRANCH` | `<= 2 ulp` |
| `hyp2f1`, `hyp1f1`, `hyperu`, `hyp0f1`, `HypergeometricPfq` | power series `|z| < 0.9`, Pfaff/Euler transformations, `z -> 1/z`, `z -> 1 - z` connection formulas, Gauss summation at `z = 1`; `hyp1f1` Kummer transformation `1F1(a;b;z) = e^z 1F1(b-a;b;-z)` | integer `c <= 0` is a pole unless the series terminates | `<= 1e-12` rel. |
| `eval_legendre`, `eval_chebyt/u/c/s`, `eval_jacobi`, `eval_gegenbauer`, `eval_laguerre`, `eval_genlaguerre`, `eval_hermite`, `eval_hermitenorm`, `eval_sh_*` | three-term recurrences (forward, `O(n)`), Jacobi for non-integer degree through `hyp2f1` | degree `n >= 0` | `<= n ulp` |
| `roots_legendre`, `roots_chebyt`, `roots_laguerre`, `roots_hermite`, `roots_jacobi`, `roots_gegenbauer`, `roots_genlaguerre`, `roots_sh_*` | Golub–Welsch (eigenvalues of the symmetric Jacobi matrix, weights `w_i = mu_0 v_{i,0}^2`); Glaser–Liu–Rokhlin `O(n)` for Legendre `n >= 150` | nodes ascending; weights sum to `mu_0` | nodes `<= 4 ulp` |
| `ndtr`, `log_ndtr`, `ndtri`, `ndtri_exp`, `bdtr`, `bdtrc`, `bdtri`, `nbdtr`, `pdtr`, `pdtrc`, `stdtr`, `stdtrit`, `chdtr`, `chdtrc`, `chdtri`, `fdtr`, `fdtrc`, `gdtr`, `gdtrc`, `kolmogorov`, `kolmogi`, `smirnov`, `smirnovi`, `owens_t`, `tklmbda`, `chndtr`, `nctdtr`, `nbdtrc`, `btdtr` | expressed through `gammainc`/`betainc`/`erfc`; `ndtri` Wichura AS 241; `kolmogorov` Marsaglia–Tsang–Wang | see `std-math-library.md` §probability and `std-advanced-math-library.md` for the probability-object API | `<= 1e-13` rel. |
| `expit`, `logit`, `log_expit`, `softmax`, `log_softmax`, `logsumexp`, `entr`, `rel_entr`, `kl_div`, `huber`, `pseudo_huber`, `boxcox`, `boxcox1p`, `inv_boxcox`, `inv_boxcox1p`, `xlogy`, `xlog1py`, `exprel`, `cbrt`, `exp2`, `exp10`, `round`, `sindg`, `cosdg`, `tandg`, `cotdg`, `radian`, `cosm1`, `powm1` | direct formulas with the overflow-safe reformulations noted in 11.3 | see 11.3 | `<= 2 ulp` |
| `comb`, `perm`, `binom`, `factorial`, `factorial2`, `factorialk`, `stirling2`, `bernoulli`, `euler`, `poch`, `lmbda`, `jn_zeros`, `jnp_zeros`, `jnyn_zeros`, `jnjnp_zeros`, `y0_zeros`, `y1_zeros`, `fresnel_zeros`, `fresnelc_zeros`, `erf_zeros`, `ber/bei/ker/kei` + derivatives + zeros, `mathieu_*`, `pbdv/pbvv/pbwa`, `obl_*`, `pro_*`, `lpmv`, `lpn`, `lqn`, `lpmn`, `clpmn`, `sph_harm`/`sph_harm_y`, `struve`, `modstruve`, `itstruve0`, `it2struve0`, `itmodstruve0`, `wright_bessel`, `wrightomega`, `spence`, `fresnel`, `sici`, `shichi`, `exp1`, `expi`, `expn`, `dawsn` | per-function series/recurrences as in Zhang & Jin, *Computation of Special Functions*, and the Cephes library | `sph_harm_y(n, m, theta, phi)` takes `theta` = polar angle; the older `sph_harm(m, n, azimuth, polar)` swaps argument order and is not provided (N-A, argument-order trap) | `<= 1e-12` rel. |
| `seterr`, `geterr`, `errstate`, `SpecialFunctionWarning`, `SpecialFunctionError`, `get_include`, `loggamma` ufunc machinery | global errstate | N-A: no process-global floating-point mode (`$fenv` is scoped); errors are `Result` or NaN | n/a |

## 58.2 Identities enforced by the golden tests

| Identity | Tolerance |
| :--- | :--- |
| `Gamma(1/2)^2 = pi`, `Gamma(n+1) = n!` (`Gamma(5) = 24`), `Gamma(x+1) = x Gamma(x)` | `4 ulp` |
| `psi(1) = -gamma`, `psi(x+1) - psi(x) = 1/x` | `4 ulp` |
| `erf(x) + erfc(x) = 1`, `erf(-x) = -erf(x)`, `erfinv(erf(x)) = x` for `|x| < 5` | `4 ulp`, `1e-12` |
| `zeta(2) = pi^2/6`, `zeta(4) = pi^4/90`, `zeta(-1) = -1/12`, `zeta(0) = -1/2` | `4 ulp` |
| `W(x) e^{W(x)} = x`; `W_0(1) = 0.5671432904097838` | `4 ulp` |
| `J_0(0) = 1`, `J_0(1) = 0.7651976865579666`; Wronskian `J_nu Y_{nu+1} - J_{nu+1} Y_nu = -2/(pi x)` | `1e-13` |
| `E(m) K(1-m) + E(1-m) K(m) - K(m) K(1-m) = pi/2` (Legendre) | `1e-14` |
| `Ai(0) = 0.3550280538878172`, `Ai(x) Bi'(x) - Ai'(x) Bi(x) = 1/pi` | `1e-14` |
| `expit(logit(p)) = p` for `p in (1e-300, 1 - 1e-16)` | `4 ulp` |

## 58.3 Edge cases and overflow-safe forms

| Function | Edge | Behaviour |
| :--- | :--- | :--- |
| `logsumexp(a)` | empty input | `-inf`; all `-inf` gives `-inf`; any `+inf` gives `+inf`; `nan` propagates. Computed as `m + ln(sum exp(a_i - m))`, `m = max a_i` |
| `expit(x)` | `x -> -inf` | `expit(x) = exp(x) / (1 + exp(x))` for `x < 0`, `1 / (1 + exp(-x))` otherwise. No overflow anywhere. Values for `-745.13 < x < -708.4` are **subnormal** (`expit(-709) = 1.2e-308`), not zero; the result saturates to `0.0` only for `x <= -745.13` and to `1.0` for `x >= 36.74` (where `1 + e^{-x} == 1` in binary64) |
| `logit(p)` | `p = 0`, `p = 1`, outside `[0, 1]` | `-inf`, `+inf`, `nan` |
| `log_expit(x)` | large `|x|` | `-log1p(exp(-x))` for `x >= 0`, `x - log1p(exp(x))` for `x < 0`; never `ln(0)` |
| `entr(x)` / `rel_entr(x, y)` / `kl_div(x, y)` | `x = 0`, negative | `entr(0) = 0`, `entr(x < 0) = -inf`; `rel_entr(0, y >= 0) = 0`, `rel_entr(x > 0, 0) = +inf`; `kl_div(x, y) = x ln(x/y) - x + y` |
| `softmax(a)` | any | `exp(a - max a) / sum(...)`; sums to `1` within `2 ulp * n`; `nan` propagates |
| `gammaln(x)` | `x <= 0` integer | `+inf` |
| `gamma(x)` | `x > 171.62...` | `+inf` (overflow flag via `try_gamma` -> `ERR_SERIES_APPROX_DOMAIN`) |
| `comb(n, k)` | `k > n` or negative | `0`; exact mode returns `u128` with `ERR_SERIES_APPROX_OVERFLOW` above `2^128` |

## 58.4 Added special-function signatures

```vetra
$fn:"gamma"(float64 x) -> float64;                                 # poles -> +-inf, overflow -> +inf
$fn:"gammaln"(float64 x) -> float64;
$fn:"loggamma"(cmplx-float64 z) -> cmplx-float64;                  # principal branch, continuous on the cut plane
$fn:"rgamma"(float64 x) -> float64;                                # 1/Gamma(x), entire, zero at poles
$fn:"polygamma"(u32 n, float64 x) -> float64;
$fn:"beta"(float64 a, float64 b) -> float64;
$fn:"betaln"(float64 a, float64 b) -> float64;
$fn:"betaincinv"(float64 a, float64 b, float64 y) -> float64;
$fn:"gammaincinv"(float64 a, float64 y) -> float64;
$fn:"erfcx"(float64 x) -> float64;                                 # exp(x^2) erfc(x)
$fn:"erfi"(float64 x) -> float64;
$fn:"dawsn"(float64 x) -> float64;
$fn:"wofz"(cmplx-float64 z) -> cmplx-float64;
$fn:"exp1"(cmplx-float64 z) -> cmplx-float64;                      # E_1(z)
$fn:"expn"(u32 n, float64 x) -> float64;                           # E_n(x)
$fn:"sici"(float64 x) -> (float64 si, float64 ci);
$fn:"spence"(float64 z) -> float64;                                # dilogarithm Li_2(1 - z)
$fn:"lpmv"(float64 m, float64 v, float64 x) -> float64;
$fn:"sph_harm_y"(u32 n, i32 m, float64 theta_polar, float64 phi_azimuth) -> cmplx-float64;
$fn:"ellipkinc"(float64 phi, float64 m) -> float64;
$fn:"ellipeinc"(float64 phi, float64 m) -> float64;
$fn:"ellipj"(float64 u, float64 m) -> (float64 sn, float64 cn, float64 dn, float64 ph);
$fn:"elliprf"(float64 x, float64 y, float64 z) -> float64;         # Carlson R_F, args >= 0 with at most one zero
$fn:"owens_t"(float64 h, float64 a) -> float64;
$fn:"ndtri"(float64 p) -> float64;
$fn:"log_ndtr"(float64 x) -> float64;
$fn:"xlogy"(float64 x, float64 y) -> float64;                      # 0 when x == 0 (even for y == 0)
$fn:"xlog1py"(float64 x, float64 y) -> float64;
$fn:"exprel"(float64 x) -> float64;                                # (e^x - 1)/x, 1 at 0
$fn:"cosm1"(float64 x) -> float64;                                 # cos(x) - 1 without cancellation
$fn:"powm1"(float64 x, float64 y) -> float64;                      # x^y - 1
$fn:"comb_exact"(u64 n, u64 k) -> Result[u128, SeriesApproxError];
$fn:"roots_legendre"(u32 n) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"roots_hermite"(u32 n) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"roots_laguerre"(u32 n) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"roots_jacobi"(u32 n, float64 alpha, float64 beta) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"try_gammaln"(float64 x) -> Result[float64, SeriesApproxError];
$fn:"try_hyp2f1"(float64 a, float64 b, float64 c, float64 z) -> Result[float64, SeriesApproxError];
```

```vetra
# Gauss-Legendre quadrature of exp over [0, 1] with 8 nodes: error < 1e-15 (exact for degree <= 15)
$fn:"gauss_legendre_exp"() -> float64 {
    $var: auto q <- roots_legendre(8u);
    $var: float64 acc <- 0.0;
    for ($var: u64 i in 0..8) {
        acc <- acc + 0.5 * q.weights[i] * exp(0.5 * (q.nodes[i] + 1.0));
    }
    $ret acc;                                           # e - 1 = 1.718281828459045
}
```

---

# 59. ERROR MODEL (`SeriesApproxError`, band `E12200..E12219`)

The enum of section 4.1 is the single error type of this file. Codes `E12200`-`E12203` keep their original numbers (formerly the bare variants `OutsideRadiusOfConvergence`, `RemezNonAlternatingExtrema`, `LoewnerMatrixSingular`, `PoleOnApproximationInterval`); `E12204`-`E12214` are new; `E12215`-`E12219` stay free. No code is reused with a different meaning.

| Code | Variant | Raised by | Recovery |
| :--- | :--- | :--- | :--- |
| `E12200` | `ERR_SERIES_APPROX_OUTSIDE_RADIUS_OF_CONVERGENCE` | `PowerSeries::eval_horner` certified mode, jet propagation | use `taylor_to_pade` or re-expand at a nearer centre |
| `E12201` | `ERR_SERIES_APPROX_REMEZ_NON_ALTERNATING_EXTREMA` | `minimax_remez` | lower degree, or fit in `ChebyshevSeries` |
| `E12202` | `ERR_SERIES_APPROX_LOEWNER_MATRIX_SINGULAR` | `aaa`, `FloaterHormannInterpolator::new` | add distinct sample values |
| `E12203` | `ERR_SERIES_APPROX_POLE_ON_INTERVAL` | `TaylorJet::div`, `AaaRational::eval` at a support pole, Laurent contour | shift the interval or use `PadeRational::spurious_poles` |
| `E12204` | `ERR_SERIES_APPROX_KNOTS_NOT_INCREASING` | every spline constructor | sort and deduplicate `x` |
| `E12205` | `ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM` | `series_revert`, `PowerSeries::invert_revert` | handle the branch point manually (Puiseux) |
| `E12206` | `ERR_SERIES_APPROX_ORDER_TOO_LARGE` | `bernoulli_number` (`j > 60`), jets above `order 1024`, `sum_powers_faulhaber` | use asymptotic / float forms |
| `E12207` | `ERR_SERIES_APPROX_NOT_CONVERGED` | `fit_adaptive`, `approximate_infinite_series`, Lentz `max_depth` | raise `max_depth`, change accelerator |
| `E12208` | `ERR_SERIES_APPROX_DOMAIN` | `try_*` special functions, `Interp1d` with `bounds_error` | check domain |
| `E12209` | `ERR_SERIES_APPROX_OVERFLOW` | `*_exact` integer forms | use the `float64` form |
| `E12210` | `ERR_SERIES_APPROX_SINGULAR_PADE` | `pade_from_series` | reduce `[L/M]` |
| `E12211` | `ERR_SERIES_APPROX_LENGTH_MISMATCH` | `x`/`y`/`w` arrays of different length | fix input |
| `E12212` | `ERR_SERIES_APPROX_INVALID_PARAMETER` | `tol <= 0`, `k` out of range, `noise_var < 1e-12` | fix input |
| `E12213` | `ERR_SERIES_APPROX_DIVERGENT_SERIES` | `approximate_infinite_series` when `test_series_convergence` is `Divergent` and no resummation method is requested | use `BorelResum` |
| `E12214` | `ERR_SERIES_APPROX_NO_BRANCH` | `lambert_w` with an invalid branch for the argument | pick `k = 0` or `-1` |

---

# 60. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Equivalent | Vetra |
| :--- | :--- | :--- |
| C `tgamma`, `lgamma`, `erf`, `erfc` (`<math.h>`) | same | `gamma`, `gammaln`, `erf`, `erfc` (this file) and `std::numerics::cmath` |
| C++17 `std::riemann_zeta`, `std::cyl_bessel_j`, `std::comp_ellint_1` | `<cmath>` special functions | `zeta`, `bessel_j`, `ellipk` (this file; `m = k^2` convention differs from the C++ `k` modulus) |
| Boost.Math `tgamma_ratio`, `ibeta`, `ellint_rf`, `lambert_w0` | Boost.Math | `gamma`/`exp(gammaln(a) - gammaln(b))`, `betainc`, `elliprf`, `lambert_w(z, 0)` |
| Java `org.apache.commons.math3.special.Gamma`, `Erf`, `Beta` | Apache Commons Math | `gamma`, `gammaln`, `digamma`, `erf`, `beta` |
| Python `math.gamma`, `math.erf`, `math.comb` | stdlib | `gamma`, `erf`, `comb_exact` |
| `scipy.special.*` | SciPy | section 11 triage (every public name accounted) |
| `scipy.interpolate.*` | SciPy | section 10.2 triage |
| `scipy.misc.derivative`, `numpy.polynomial.chebyshev` | SciPy/NumPy | `TaylorJet`, `ChebyshevSeries` |
| `mpmath.nsum`, `mpmath.richardson`, `mpmath.shanks`, `mpmath.pade`, `mpmath.chebyfit`, `mpmath.taylor` | mpmath | `approximate_infinite_series`, `richardson_extrapolate`, `aitken_delta2`/`wynn_epsilon`, `pade_from_series`, `ChebyshevSeries::fit`, `taylor_series` |
| SymPy `series`, `limit`, `summation`, `Sum.euler_maclaurin` | SymPy | `ExpansionCatalog::taylor_series`, `std::advmath::calculus` limits, `sum_powers_faulhaber`, `euler_maclaurin_sum` |
| Chebfun `chebfun`, `remez`, `aaa` | MATLAB toolboxes | `ChebyshevSeries::fit_adaptive`, `minimax_remez`, `aaa` |
| Rust `statrs::function::gamma`, `special::Gamma`, `puruspe`, `spfunc`, `ndarray-interp`, `splines` | crates | `gamma`, `gammaln`, `CubicSpline`, `BSpline` |

---

# 61. GOLDEN TESTS & BENCHMARKS

```vetra
$test: "series_taylor_coefficients_and_remainders" {
    $var: PowerSeries t <- ExpansionCatalog::maclaurin_tan(10u);
    assert_true(abs(t.coeffs[1] - 1.0) < 1e-15);
    assert_true(abs(t.coeffs[3] - 1.0 / 3.0) < 1e-15);
    assert_true(abs(t.coeffs[5] - 2.0 / 15.0) < 1e-15);
    assert_true(abs(t.coeffs[7] - 17.0 / 315.0) < 1e-15);
    assert_true(abs(t.coeffs[9] - 62.0 / 2835.0) < 1e-15);
    # Lagrange bound for sin at x = 0.5, N = 7: |R| <= 0.5^9 / 9! = 5.4e-9
    $var: PowerSeries s <- ExpansionCatalog::maclaurin_sin(7u);
    assert_true(abs(s.eval_horner(0.5) - sin(0.5)) <= s.lagrange_error_bound(0.5, 1.0));
}

$test: "series_acceleration_reference_values" {
    # ln 2 from nine partial sums: raw error 5.2e-2, Wynn eps_8 error 1.5e-7, CVZ(n=8) error 1.8e-8
    $var: $arr[float64] ps <- [1.0, 0.5, 0.8333333333333333, 0.5833333333333333, 0.7833333333333332, 0.6166666666666666, 0.7595238095238095, 0.6345238095238095, 0.7456349206349207];
    $var: WynnEpsilonTable w <- wynn_epsilon(&ps);
    $var: auto be <- w.best_estimate();
    assert_true(abs(be.value - ln2_v) < 2e-7);
    assert_true(abs(cohen_villegas_zagier(|u64 k| 1.0 / (k as float64 + 1.0), 8u) - ln2_v) < 2e-8);
    assert_eq(sum_powers_faulhaber_exact(10u64, 4u).unwrap(), 25333u128);
    assert_eq(SequenceSumEngine::sum_cubes(10u), 3025u128);
}

$test: "series_remez_and_special_identities" {
    $var: auto lam_2 <- $lambda(float64 x): exp(x);
    $var: auto r <- RationalApprox::minimax_remez(lam_2, 0.0, 1.0, 1u).unwrap();
    assert_true(abs(r.max_err_E - 0.1059334163) < 1e-9);
    assert_true(abs(r.best_poly.coeffs[1] - (e_v - 1.0)) < 1e-12);
    assert_true(abs(erf(1.0) - 0.8427007929497149) < 1e-15);
    assert_true(abs(erfinv(0.5) - 0.4769362762044699) < 1e-14);
    assert_true(abs(SpecialFunctions::lambert_w(1.0 + 0.0j, 0).abs() - 0.5671432904097838) < 1e-15);
    assert_true(abs(gammaln(100.0) - 359.1342053695754) < 1e-12);
    assert_true(abs(digamma(1.0) + egamma_v) < 1e-15);
    assert_eq(logsumexp(&[]), -inf);
    assert_true(expit(-709.0) > 0.0);          # subnormal, not zero
    assert_eq(expit(-746.0), 0.0);
    assert_eq(expit(40.0), 1.0);
}

$bench: "special_gamma_bessel_throughput"(iterations: 200, warmup: 20) {
    $var: auto lam_3 <- $lambda(float64 x): gamma(x * 0.1) + bessel_j(2.5, x);
    $var: Vec[float64] xs <- Vec::linspace(0.1, 150.0, 1_000_000u64);
    black_box(xs.map(lam_3));
}

$bench: "chebyshev_fit_adaptive_runge"(iterations: 50, warmup: 5) {
    black_box(ChebyshevSeries::fit_adaptive(|float64 x| 1.0 / (1.0 + 25.0 * x * x), -1.0, 1.0, 1e-13));
}
```

---

# 62. CROSS-REFERENCES

- Package parent and sibling members: [`std-advanced-math-library.md`](std-advanced-math-library.md) (`SolverReport`, `SolverTolerance`, `ConvergenceStatus`), [`std-advanced-math-library.md`](std-advanced-math-library.md) (limits, Romberg/Richardson integration), [`std-advanced-math-library.md`](std-advanced-math-library.md) (root finding used by `roots`), [`std-advanced-math-library.md`](std-advanced-math-library.md) (distributions built on `gammainc`/`betainc`), [`std-advanced-math-library.md`](std-advanced-math-library.md) (Taylor-series ODE integrators reuse `TaylorJet`).
- Base math: [`std-math-library.md`](std-math-library.md) (`sin`, `exp`, `ln2_v`), [`std-numerics-library.md`](std-numerics-library.md) (C++17 special functions, `<numbers>` constants), [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) (`Polynomial[T]`, colleague matrices), [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) (SVD for AAA, Cholesky for RBF/GP), [`std-transforms-library.md`](std-transforms-library.md) (DCT for Chebyshev coefficients).
- Conventions: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8 (bands), [`state-machines.md`](../../conventions/state-machines.md) (`$stmac`), [`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md).

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `series_expand`, `series_sum`, `test_series_convergence` | expr/term | series/verdict | `Divergent` | Pade/acceleration | [series](../../adv-math-calc/math/series/series.md) |
| `sequence_closed_form`, `sequence_limit` | recurrence | form | `NoClosedForm` | numeric iterate | [sequences](../../adv-math-calc/math/sequences/sequences.md) |
| `approximate_function` (Pade, Chebyshev, minimax) | f, interval, degree | approximant + error bound | `NoConvergence` | AAA | [functional-approx](../../adv-math-calc/math/functional-approx/functional-approx.md) |
| `laurent_series` | f, point | series + residue | `NotMeromorphic` | numeric | [residues](../../adv-math-calc/calculus/residues/residues.md) |

# 63. ADV-MATH-CALC CATALOG COVERAGE INDEX (`docs/adv-math-calc` -> `docs/std/math`)

- **NOTE**: read-only catalog (`docs/adv-math-calc`, owner-locked); this map is add-only. Each continuous catalog = `<name>.md` (rule catalog) + `<name>-tree-container.md` (`$std::tree::<name>`, [`../graphs/std-trees-containers-library.md`](../graphs/std-trees-containers-library.md)) + `*-shadow-tree-engine.md` where present (AST-aligned rule matcher/technique ladder). Numeric leaves go to the host docs below. Tree errors: `E12600`..`E12979` (PENDING per-container slots). Discrete tree: `DISCRETE-INDEX.md`, 14 transform + 8 calculus + 14 math catalogs.
- Status: HOSTED = host doc has "Catalog methods" section; NEW = new doc created here; GAP = no numeric host beyond tree.

## 64. Continuous catalogs

| catalog (under `../../adv-math-calc/`) | topic | methods | host doc / section | status |
| :--- | :--- | :--- | :--- | :--- |
| `calculus/grad/derivatives.md` (+csv, regex, shadow engine) | derivatives/gradients | `derivative`, `gradient`, `jacobian`, `hessian`, regex rule match | [`std-advanced-math-library.md`](std-advanced-math-library.md) Catalog methods | HOSTED |
| `calculus/integral/integrals.md` (+shadow) | antiderivatives, definite, quadrature | `integrate`, `integrate_definite`, `integrate_numeric`, technique ladder | calculus-limits; numeric rows [`std-numerics-library.md`](std-numerics-library.md) | HOSTED |
| `calculus/limits/limits.md` (+shadow) | limits | `limit`, l'Hopital, Gruntz, squeeze | calculus-limits | HOSTED |
| `calculus/residues/residues.md` (+shadow) | residues, contour | `residue`, `contour_integral` | calculus-limits; `std-advmath-series-approx` (Laurent) | HOSTED |
| `calculus/differential-equations/ode/ode.md` | ODE classes+solutions | `ode_classify`, `ode_solve_symbolic`, fallback numeric | [`std-advanced-math-library.md`](std-advanced-math-library.md) | HOSTED |
| `calculus/differential-equations/pde/pde.md` | PDE | `pde_classify`, `pde_solve_separable` | diffeq | HOSTED |
| `calculus/vector-calc/curl`, `divergence` | curl/div identities | `curl`, `divergence` | [`std-advanced-math-library.md`](std-advanced-math-library.md) | HOSTED |
| `math/series/series.md` | series expansion/sums | `series_expand`, `series_sum`, convergence | [`std-advanced-math-library.md`](std-advanced-math-library.md) | HOSTED |
| `math/sequences/sequences.md` | sequences, recurrences | `sequence_closed_form`, `sequence_limit` | series-approx | HOSTED |
| `math/functional-approx/functional-approx.md` (+shadow) | Pade, Chebyshev, minimax | `approximate_function` | series-approx | HOSTED |
| `math/partial-fractions/*` | partial fractions | `apart`, `together` | [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) | HOSTED |
| `math/algebra/factor-expand`, `solve` | factor/expand, solve | `factor`, `expand`, `solve_equation` | [`std-advanced-math-library.md`](std-advanced-math-library.md), polynomials | HOSTED |
| `math/linear-algebra/eigen`, `matrix` | spectral theory, matrix identities | `eigen_catalog_lookup`, `matrix_identity` | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md), vectors-matrices | HOSTED |
| `transforms/fourier`, `inv-fourier` | CTFT pairs/properties | `fourier_rule`, `inv_fourier_rule` | [`std-transforms-library.md`](std-transforms-library.md) | HOSTED |
| `transforms/laplacian`, `inv-laplacian` | Laplace pairs | `laplace_rule`, `inv_laplace_rule` | transforms; LTI in [`std-control-library.md`](std-control-library.md) | HOSTED |
| `transforms/z-tranform`, `inv-z-transform` | Z pairs/ROC | `z_rule`, `inv_z_rule` | transforms; signals | HOSTED |
| `transforms/hankel-transform`, `mellin-transform` | Hankel, Mellin | `hankel_rule`, `mellin_rule` | transforms | HOSTED |

## 65. Discrete catalogs (`discrete/`, index `DISCRETE-INDEX.md`)

| catalog dir | topic | host doc / section | status |
| :--- | :--- | :--- | :--- |
| `transformations/dft`, `fft`, `fft2d-nd`, `dtft`, `real-trig`, `time-frequency` | DFT/FFT/DTFT/DCT/STFT | transforms Catalog methods; signals | HOSTED |
| `transformations/discrete-laplace`, `convolution` | lattice Laplace, convolution algos | [`std-advanced-math-library.md`](std-advanced-math-library.md) | NEW |
| `transformations/ntt`, `walsh-hadamard`, `dwt`, `graph-signal`, `hilbert-radon`, `hankel-mellin-kl` | NTT, WHT, wavelets, graph FT, Radon, KLT | discrete-transforms (+ transforms) | NEW |
| `calculus/*` (8 dirs) | finite diff, sums, difference eq, PDE lattice, DEC, q/time-scale, variational, asymptotics | [`std-advanced-math-library.md`](std-advanced-math-library.md) | NEW |
| `math/combinatorics`, `discrete-probability`, `recurrences-genfuncs` | counting, genfuncs | [`std-advanced-math-library.md`](std-advanced-math-library.md) | HOSTED |
| `math/graph-theory`, `discrete-optimization` | graphs, matroid/flow | [`../graphs/std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md) | HOSTED |
| `math/discrete-linear-algebra`, `algebraic-structures` | GF/lattice/Smith | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) | HOSTED |
| `math/discrete-geometry` | polytopes, matroids | [`std-advanced-math-library.md`](std-advanced-math-library.md) | HOSTED |
| `math/number-theory`, `boolean-algebra`, `logic-proofs`, `sets-relations-functions`, `automata-languages`, `coding-crypto`, `algorithm-complexity` | number theory, logic, automata, coding | [`std-advanced-math-library.md`](std-advanced-math-library.md) | NEW |

## 66. Gaps
- `$std::tree::<name>` for the 36 discrete containers not in bootstrap tables (PENDING rows).
- No numeric host for: Mellin/Hankel beyond FFTLog (transforms covers `fht`); `E12600..E12979` slots unassigned; ML integrals (P07.C19) route to `std-ml`/`std-dl-data-amp-distributions`.
