# CONTAINERS SPECIFICATION: VECTORS (`$vec`), MATRICES (`$mat`), TENSORS (`$tensor`) & POLYNOMIAL CONVENTIONS

- **NOTE**: This specification defines the canonical, end-to-end language conventions and operational semantics for the first-class mathematical containers **`$vec`**, **`$mat`**, and **`$tensor`**, as well as the polynomial algebraic conventions (**`$poly`**) in the Vetra language.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)). Traditional dunder syntax (`__init__`, `__matmul__`, `__mul__`, `__call__`, etc.) is strictly forbidden (`E0801`–`E0810`, `ERR_MOD_501`). All state machines strictly declare one explicit struct per state (`$struct: $state_*`, `E4001`).
- **NOTE**: Companion specifications include the Vetra Unified Tensor Engine ([`../engines/tensor-engine.md`](../engines/tensor-engine.md)), General Operations ([`operations.md`](operations.md)), Language Keywords & State Machines ([`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)), and Standard Linear Algebra Packages ([`../std/math/std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md), [`../std/math/std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md), [`../std/math/std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md)).
- **NOTE (round 2)**: every operation here is ASYNC-or-inline (never a SYNC-GATE), is documented with complexity/ownership/error behaviour, and reports failure through `Result[T, AlgebraFailure]`; `E9101`-`E9109` are the reserved legacy set (struct-style) and `E9110`-`E9121` are the members of `ContainerAlgebraError` (Section 8). Statically sized examples elide `?`/`.unwrap()` for brevity.

## Table of Contents

- [1. CORE ARCHITECTURAL OVERVIEW & CONTAINER TAXONOMY](#1-core-architectural-overview--container-taxonomy)
- [2. THE VECTOR CONTAINER: `$vec`](#2-the-vector-container-vec)
  - [2.1 Declaration, Construction & Literal Syntax](#21-declaration-construction--literal-syntax)
  - [2.2 Vector Algebraic Operations](#22-vector-algebraic-operations)
  - [2.3 `$vec` API Reference, Numerics & Execution Classes](#23-vec-api-reference-numerics--execution-classes)
- [3. THE MATRIX CONTAINER: `$mat`](#3-the-matrix-container-mat)
  - [3.1 Declaration, Construction & Memory Topology](#31-declaration-construction--memory-topology)
  - [3.2 Matrix Multiplication, Vectors & Contractions](#32-matrix-multiplication-vectors--contractions)
  - [3.3 Linear Solvers, Inverses, Decompositions & Eigensystems](#33-linear-solvers-inverses-decompositions--eigensystems)
  - [3.4 `$mat` API Reference, Layouts, Flop Counts, Conditioning & LAPACK/BLAS Mapping](#34-mat-api-reference-layouts-flop-counts-conditioning--lapackblas-mapping)
- [4. THE TENSOR CONTAINER: `$tensor`](#4-the-tensor-container-tensor)
  - [4.1 Declaration, Shapes & Strides](#41-declaration-shapes--strides)
  - [4.2 Tensor Contractions, Broadcasting & Zero-Memory Diagonals](#42-tensor-contractions-broadcasting--zero-memory-diagonals)
  - [4.3 `$tensor` Layout, Views, Dtypes, Contraction Planning & Hardware Lowering](#43-tensor-layout-views-dtypes-contraction-planning--hardware-lowering)
- [5. POLYNOMIAL CONVENTIONS: `$poly`](#5-polynomial-conventions-poly)
  - [5.1 Polynomial Arithmetic, Convolutions & Division](#51-polynomial-arithmetic-convolutions--division)
  - [5.2 Polynomial Calculus & Root Finding](#52-polynomial-calculus--root-finding)
  - [5.3 Matrix Functional Calculus & Cayley–Hamilton Theorem](#53-matrix-functional-calculus--cayleyhamilton-theorem)
  - [5.4 `$poly` Numerics: Bases, Evaluation, Exactness, Interpolation, Roots & Bounds](#54-poly-numerics-bases-evaluation-exactness-interpolation-roots--bounds)
- [6. UNIFIED EXTRAPOLATION MATRIX: BASIC CONVENTIONS TO HIGHER-ORDER ALGEBRA](#6-unified-extrapolation-matrix-basic-conventions-to-higher-order-algebra)
- [7. FORMAL LIFECYCLE STATE MACHINE (`$stmac`)](#7-formal-lifecycle-state-machine-stmac)
- [8. DIAGNOSTICS & ERROR HANDLING (`E9100`-`E9199`)](#8-diagnostics--error-handling-e9100-e9199)
- [9. COMPLETE END-TO-END CONCRETE PROGRAM](#9-complete-end-to-end-concrete-program)
- [10. CROSS-LANGUAGE COMPARISON, COMPLEXITY, OWNERSHIP, EDGE CASES & TESTING](#10-cross-language-comparison-complexity-ownership-edge-cases--testing)
  - [10.1 Cross-Language Algebraic Container Comparison](#101-cross-language-algebraic-container-comparison)
  - [10.2 Operation Complexity, Ownership, Thread-Safety & Execution Class](#102-operation-complexity-ownership-thread-safety--execution-class)
  - [10.3 Edge Cases & Diagnostic Guarantees](#103-edge-cases--diagnostic-guarantees)
  - [10.4 Platform, Performance & Testing Guidance](#104-platform-performance--testing-guidance)
  - [10.5 Cross-Links](#105-cross-links)

---

# 1. CORE ARCHITECTURAL OVERVIEW & CONTAINER TAXONOMY

In Vetra, vectors, matrices, tensors, and polynomials are not external third-party constructs or unoptimized wrapper objects. They are **first-class native containers** integrated directly into the compiler AST, semantic analyzer, and intermediate representation (VIR). They map directly to physical hardware storage units (SIMD registers, unified virtual memory `$vmem`, accelerator tensor tiles, and DMA streams).

```mermaid
flowchart TD;
    subgraph LanguageContainers["Vetra Native Mathematical Containers"];
        VEC["$vec[T, N]\nRank-1 Algebraic Vector\nContiguous SIMD-Aligned"];
        MAT["$mat[T, R, C]\nRank-2 Algebraic Matrix\nStrided Row/Col-Major"];
        TENSOR["$tensor[T, [Dims...]]\nRank-N Multidimensional Tensor\nStrided View / Zero-Copy"];
        POLY["$poly[T, Deg]\nPolynomial Container\nCoefficient Vector & Dual Basis"];
    end;

    subgraph MemoryBacking["Hardware & Memory Subsystem Mapping"];
        REG["SIMD / Vector Registers\n(AVX-512, NEON, SVE2, AMX)"];
        VMEM["Unified Virtual Memory ($vmem)\n$tier2_dram host RAM / $tier1_vram GPU memory"];
        TILE["Hardware Tensor Accelerators\n(Tensor Cores, Matrix Units)"];
    end;

    VEC --> REG;
    VEC --> VMEM;
    MAT --> VMEM;
    MAT --> TILE;
    TENSOR --> VMEM;
    TENSOR --> TILE;
    POLY --> VEC;
```

### The Four Mathematical Containers at a Glance

| Container Token | Mathematical Rank | Default Memory Layout | Static Sizing Syntax | Dynamic Sizing Syntax | Primary Operators & Keywords |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`$vec`** | 1 (1D) | Contiguous 1D buffer, 64-byte cache/SIMD aligned | `$vec[T, N]` | `$vec[T]` | `*@` (dot), `@*` (Hadamard), `@@` (dyadic), `%*` (cross), `+++` (prefix sum), `<<&s` (shift), `<<&r` (roll) |
| **`$mat`** | 2 (2D) | 2D strided buffer (Row-Major standard, Col-Major BLAS view) | `$mat[T, R, C]` | `$mat[T]` | `@` (matmul), `@*` (Hadamard), `*@` (Frobenius inner), `@@` (Kronecker), `$eigval`, `$eigvec`, `**` (power), `$inv`, `$det`, `$trace` |
| **`$tensor`** | $N$ ($N \ge 0$) | Arbitrary strided layout ($\mathbf{s} \in \mathbb{N}^N$, $\mathbf{w} \in \mathbb{Z}^N$) | `$tensor[T, [D0, D1, ...]]` | `$tensor[T, Rank]` | `@` (batch matmul), `@*` (broadcast), `@@` (tensor product), `*@` (contraction), `$diagconv` (zero-memory diagonal), `$einsum` |
| **`$poly`** | 1 (Algebraic) | Coefficient vector `$vec[T, Deg+1]` over specified basis | `$poly[T, Deg]` | `$poly[T]` | `+`, `-`, `*` (Cauchy/FFT convolution), `/` & `%` (Euclidean `divmod`), `/*` (GCD), `*/` (LCM), `$deriv`, `$integ`, `$roots` |


---

# 2. THE VECTOR CONTAINER: `$vec`

The `$vec` container represents a 1-dimensional mathematical vector over a scalar field `T` (e.g., `f32`, `f64`, `bf16`, `cmplx-f64`, `i64`). It is distinguished from a raw general array (`$arr` or `Arr[T:N]`) by its algebraic operator semantics, geometric transformations, and automatic hardware vector register alignment.

## 2.1 Declaration, Construction & Literal Syntax

```vetra
# Compile-time fixed-size 3D and 4D vectors
$var: v3 <- $vec[f64, 3][1.0, 2.0, 3.0];
$var: v4 <- $vec[f32, 4][0.0, 1.0, 0.0, 1.0];

# Dynamic heap/vmem allocated vector
$var: v_dyn <- $vec[f32]::with_capacity(1024);

# Factory constructors
$var: v_zeros <- $vec[f64, 5]::zeros();
$var: v_ones  <- $vec[f64, 5]::ones();
$var: v_unit  <- $vec[f64, 4]::unit_basis(2);           # [0.0, 0.0, 1.0, 0.0]
$var: v_line  <- $vec[f32]::linspace(0.0, 10.0, 50);   # 50 uniformly spaced points
$var: v_range <- $vec[i32]::range(0, 100, 2);           # [0, 2, 4, ..., 98]
```

## 2.2 Vector Algebraic Operations

### 2.2.1 Vector Addition, Subtraction & Scalar Scaling
Standard arithmetic operators `+` and `-` operate elementwise with SIMD vectorization. Scalar multiplication and division use `*` and `/`:

```vetra
$var: a <- $vec[f64, 3][1.0, 2.0, 3.0];
$var: b <- $vec[f64, 3][4.0, 5.0, 6.0];

$var: c_add <- a + b;       # [5.0, 7.0, 9.0]
$var: c_sub <- b - a;       # [3.0, 3.0, 3.0]
$var: c_scal <- a * 2.5;    # [2.5, 5.0, 7.5]
$var: c_div  <- b / 2.0;    # [2.0, 2.5, 3.0]
```

### 2.2.2 Inner Product / Dot Product (`*@` or `$dotprod`)
The dot product computes the algebraic scalar product:
$$\mathbf{u} \cdot \mathbf{v} = \sum_{i=1}^N u_i v_i \quad \text{or} \quad \sum_{i=1}^N \overline{u_i} v_i \text{ (complex conjugate)}$$

```vetra
$var: u <- $vec[f64, 3][1.0, 3.0, -5.0];
$var: v <- $vec[f64, 3][4.0, -2.0, -1.0];

# Operator syntax
$var: dot_res <- u *@ v;    # 1*4 + 3*(-2) + (-5)*(-1) = 4 - 6 + 5 = 3.0

# Keyword equivalence
$var: dot_kw  <- $dotprod(u, v);
```

### 2.2.3 Elementwise / Hadamard Multiplication (`@*` or `$elemul`)
Multiplies two vectors element-by-element without contraction:

```vetra
$var: hadamard <- u @* v;   # [4.0, -6.0, 5.0]
```

### 2.2.4 Outer / Dyadic Product (`@@` or `$tprod`)
Computes the tensor product of two rank-1 vectors, yielding a rank-2 matrix $M_{ij} = u_i v_j \in \$mat[T, N, M]$:

```vetra
$var: outer_mat <- u @@ v;  # Result is $mat[f64, 3, 3]
```

### 2.2.5 Vector Cross Product (`%*` or `$cross`)
Supported for 3-dimensional vectors in $\mathbb{R}^3$ (and 7-dimensional octonionic vectors in $\mathbb{R}^7$):
$$\mathbf{u} \times \mathbf{v} = (u_2 v_3 - u_3 v_2)\mathbf{i} + (u_3 v_1 - u_1 v_3)\mathbf{j} + (u_1 v_2 - u_2 v_1)\mathbf{k}$$

```vetra
$var: i_hat <- $vec[f64, 3][1.0, 0.0, 0.0];
$var: j_hat <- $vec[f64, 3][0.0, 1.0, 0.0];
$var: k_hat <- i_hat %* j_hat;  # [0.0, 0.0, 1.0]
```

### 2.2.6 Vector Norms, Normalization & Geometric Projections

```vetra
$var: v <- $vec[f64, 3][3.0, -4.0, 0.0];

$var: l1_norm   <- v.norm_l1();      # |3| + |-4| + |0| = 7.0
$var: l2_norm   <- v.norm();         # sqrt(3^2 + (-4)^2 + 0^2) = 5.0 (Euclidean)
$var: linf_norm <- v.norm_inf();     # max(|3|, |-4|, |0|) = 4.0

# Unit normalization: v / ||v||
$var: v_unit <- v.normalized();      # [0.6, -0.8, 0.0]

# Orthogonal projection of u onto v: (u *@ v / v *@ v) * v
$var: proj_u_on_v <- u.project_onto(v);
# Orthogonal rejection (perpendicular component): u - proj_u_on_v
$var: rej_u_on_v  <- u.reject_from(v);
```

### 2.2.7 Extrapolating Cumulative Streams & Buffer Shifts to Vectors
Vetra's basic stream operators (`++`, `+++`, `--`, `---`) and shift/rotate operators (`<<&s`, `>>&s`, `<<&r`, `>>&r`) extrapolate directly to vectors:

```vetra
$var: v_raw <- $vec[i32, 5][1, 2, 3, 4, 5];

# Cumulative prefix sum (+++) and prefix difference (---)
$var: v_cumsum <- +++v_raw;          # [1, 3, 6, 10, 15]
$var: v_cumdiff <- ---v_raw;         # [1, -1, -4, -8, -13]

# Zero-padding vector shift: elements shift left, right padded with 0
$var: v_shift_left <- v_raw <<&s 1;  # [2, 3, 4, 5, 0]

# Circular vector roll/rotate: elements rotate circularly
$var: v_roll_right <- v_raw >>&r 1;  # [5, 1, 2, 3, 4]
```

## 2.3 `$vec` API Reference, Numerics & Execution Classes

**Execution class (applies to every `$vec`, `$mat`, `$tensor`, `$poly` operation in this document).** None of these operations is a SYNC-GATE: they are pure value computations. A fixed-size operation on register-resident data (`$vec[T, N]` with `N * sizeof(T) <= 64`) is an inline SIMD sequence that never yields. An operation on dynamic data above the dispatch threshold (default `4096` elements for `$vec`, `64 x 64` for `$mat`) or on data in `$tier1_vram`/`$tier3_cxl`/`$tier5_storage` is **ASYNC**: it returns `$handle[$vec[T, N]]` (or the matching result type) and completes through `$intr_cycle`; `await` obtains the value without blocking an OS thread. Host-visible reads of accelerator results never use blocking synchronisation (`E9006`, `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION`).

**Memory and tiers.** `$vec[T, N]` with static `N` is a value type (stack or register). `$vec[T]` allocates in `$vmem.$tier2_dram` by default, 64-byte aligned, capacity rounded up to a multiple of the SIMD width (so loops need no scalar tail on AVX-512/SVE2); `with_capacity(n)` reserves without initialising. GPU-resident vectors use `$tier1_vram`; vectors pinned for DMA use `PageLockedBuffer` ([`containers-and-constants.md`](containers-and-constants.md) Section 6.3). Binary operations allocate a new result unless the left operand is a unique `$own` temporary (in which case the buffer is reused); `.add_assign` forms (`v += w`) never allocate.

| API (method / operator) | Signature | Result | Time | Notes / errors |
| :--- | :--- | :--- | :---: | :--- |
| `$vec[T,N][a, b, ...]` | literal | `$vec[T,N]` | `O(N)` | element count != `N` is a compile error |
| `::zeros()`, `::ones()`, `::full(x)` | `() -> $vec` | `$vec` | `O(N)` | |
| `::unit_basis(k)` | `(usize) -> $vec` | `e_k` | `O(N)` | `k >= N` -> `E9115` (`ERR_TENSOR_AXIS_OUT_OF_RANGE`) |
| `::linspace(a, b, n)` | `(T, T, usize) -> $vec` | `n` points, both ends included | `O(n)` | `n = 1` yields `[a]`; step `(b-a)/(n-1)` computed once, element `i` = `a + i*step` (last element forced to `b`) |
| `::range(a, b, step)` | `(T, T, T) -> Result[$vec, AlgebraFailure]` | half-open `[a, b)` | `O(n)` | `step = 0` -> `E9120`; float ranges: count `ceil((b-a)/step)` |
| `::from_fn(n, f)` | `(usize, Fn[T(usize)]) -> $vec` | | `O(n)` | |
| `v[i]`, `v[a..b]`, `v[a..b:s]` | index / slice / strided slice | `T` / view | `O(1)` | out of range -> bounds trap (`E0401`) |
| `+`, `-`, unary `-` | `($vec, $vec) -> $vec` | | `O(N)` | length mismatch -> `E9101` |
| `*`, `/` by scalar | `($vec, T) -> $vec` | | `O(N)` | division by `0.0` follows IEEE (`inf`/`nan`), integer division by 0 traps |
| `*@` / `$dotprod` | `($vec, $vec) -> T` | `sum conj(u_i) v_i` | `O(N)` | `E9101`; fixed-tree reduction (below) |
| `@*` / `$elemul` | `($vec, $vec) -> $vec` | Hadamard | `O(N)` | `E9101` |
| `@@` / `$tprod` | `($vec[T,N], $vec[T,M]) -> $mat[T,N,M]` | outer product | `O(NM)` | |
| `%*` / `$cross` | `($vec[T,3], $vec[T,3]) -> $vec[T,3]` | | `O(1)` | dimension not 3 or 7 -> `E9109` |
| `.norm()` / `.norm_l1()` / `.norm_inf()` | `() -> T_real` | `l2`, `l1`, `linf` | `O(N)` | overflow-safe scaled accumulation |
| `.norm_p(p)` | `(f64) -> T_real` | `(sum |v_i|^p)^(1/p)` | `O(N)` | `p < 1` is a quasi-norm; `p = 0` -> `E9120` |
| `.normalized()` | `() -> $vec` | `v / ||v||` | `O(N)` | zero vector -> `E9110` (`ERR_VEC_ZERO_NORM`) |
| `.project_onto(w)` / `.reject_from(w)` | `($vec) -> $vec` | | `O(N)` | `w` zero -> `E9110` |
| `.angle(w)` | `($vec) -> T_real` | `atan2(||u x v||, u.v)` (3-D) / `acos(clamp(u.v/(|u||v|), -1, 1))` | `O(N)` | zero operand -> `E9110` |
| `.sum()`, `.prod()`, `.mean()`, `.var(ddof)` | reductions | `T` | `O(N)` | fixed-tree pairwise summation |
| `.min()`, `.max()`, `.argmin()`, `.argmax()` | reductions | `T` / `usize` | `O(N)` | NaN propagates (`min`/`max`), first index on ties |
| `.sort()`, `.argsort()` | | sorted copy / index `$vec[usize]` | `O(N log N)` | stable (merge) by default; NaN sorts last |
| `.lerp(w, t)` | `($vec, T) -> $vec` | `(1-t) v + t w` | `O(N)` | |
| `.clamp(lo, hi)` | | elementwise | `O(N)` | `lo > hi` -> `E9120` |
| `+++v`, `---v` | prefix sum / difference | `$vec` | `O(N)` (SIMD prefix scan, `log2(lanes)` shuffles per block) | |
| `v <<&s k`, `v >>&s k`, `v <<&r k`, `v >>&r k` | shift / roll | `$vec` | `O(N)` | |
| `.axpy(a, x)` | `v += a * x` | in place | `O(N)` | BLAS `axpy`; FMA |
| `.dist(w)` | `($vec) -> T_real` | `||v - w||_2` | `O(N)` | |
| `.to_tier(t)` | `($tier) -> $handle[$vec]` | | `O(N)` DMA | ASYNC; keeps source alive until completion |

**Reduction determinism.** `+`/`*@`/`.sum()` reduce with a **fixed pairwise tree** whose shape depends only on `N` (blocks of 64 lanes are summed with SIMD tree reduction, partial sums combined in index order), never on the ISA width or thread count. Results are therefore bit-identical across AVX2, AVX-512, NEON, SVE2 (when `$fenv` rounding is the same and FMA contraction is allowed uniformly) and across serial and `$par_for` execution. Pairwise summation has error `O(eps log N)` versus `O(eps N)` for naive left-to-right; for ill-conditioned sums use `.sum_kahan()` / Neumaier compensation (`O(eps)` plus `O(N eps^2)`).

**Overflow-safe norm.** `.norm()` scales by `max|v_i|` (or uses a three-accumulator `small/medium/big` scheme as LAPACK `dnrm2`) so that `v = [1e200, 1e200]` yields `1.414e200` not `inf`, and `[1e-200, 1e-200]` yields `1.414e-200` not `0`.

**Complex vectors.** For `$vec[cmplx-T, N]`: `u *@ v = sum conj(u_i) v_i` (conjugate-first, as `numpy.vdot`, BLAS `zdotc`); the unconjugated bilinear product is `.dotu(v)` (BLAS `zdotu`; `numpy.dot`). `.norm()` is `sqrt(u *@ u)` and is real and non-negative.

> **PENDING CONVENTION (R2-A2-09)**: the method names in the table above beyond those already used in this document (`norm_p`, `angle`, `dist`, `axpy`, `dotu`, `sum_kahan`, `to_tier`, `from_fn`, `full`, `argsort`, `lerp`, `clamp`) are the proposed `$vec` library surface; their keyword-style `$name(...)` aliases follow the same rule as `$dotprod`/`$elemul`.

**Worked example: stable orthonormalisation (modified Gram-Schmidt) and angle.**

```vetra
$fn:"mgs_orthonormalize"(&$list[$vec[f64, 4]] basis) -> Result[$list[$vec[f64, 4]], AlgebraFailure] {
    $var: $list[$vec[f64, 4]] q <- [];
    for (b in basis) {
        $var: $vec[f64, 4] w <- b;
        for (qk in q) {
            w <- w - (qk *@ w) * qk;                 # subtract component along each earlier q_k immediately (modified GS)
        }
        $var: f64 n <- w.norm();
        if (n < 1e-12 * b.norm()) { $ret Err(AlgebraFailure::Ext(ContainerAlgebraError::ERR_MAT_RANK_DEFICIENT)); }
        q.push(w / n);
    }
    $ret Ok(q);
}

$test: "mgs_produces_orthonormal_basis" {
    $var: $list[$vec[f64, 4]] input <- [
        $vec[f64, 4][1.0, 1.0, 0.0, 0.0],
        $vec[f64, 4][1.0, 0.0, 1.0, 0.0],
        $vec[f64, 4][0.0, 1.0, 1.0, 1.0]
    ];
    $var: $list[$vec[f64, 4]] q <- mgs_orthonormalize(input).unwrap();
    for (i in 0..3) {
        assert_true(abs(q[i].norm() - 1.0) < 1e-14);
        for (j in 0..i) { assert_true(abs(q[i] *@ q[j]) < 1e-14); }
    }
    $var: $vec[f64, 3] a <- $vec[f64, 3][1.0, 0.0, 0.0];
    $var: $vec[f64, 3] b <- $vec[f64, 3][1.0, 1.0, 0.0];
    assert_true(abs(a.angle(b) - 0.7853981633974483) < 1e-15);   # 45 degrees = pi/4
}
```

Classical Gram-Schmidt loses orthogonality like `O(eps * kappa^2)`; modified GS (above) like `O(eps * kappa)`; Householder QR (`decomp_qr`) like `O(eps)` independent of conditioning -- use `decomp_qr` when the input may be nearly dependent.

**BLAS level-1 mapping.**

| BLAS | NumPy | Eigen | Vetra |
| :--- | :--- | :--- | :--- |
| `?axpy` | `y += a*x` | `y += a*x` | `y.axpy(a, x)` / `y += a * x` |
| `?scal` | `x *= a` | `x *= a` | `x *= a` |
| `?dot` / `?dotc` / `?dotu` | `np.dot`, `np.vdot` | `x.dot(y)` / `x.adjoint()*y` | `x *@ y` / `.dotu` |
| `?nrm2`, `?asum`, `i?amax` | `np.linalg.norm`, `np.abs(x).sum()`, `np.abs(x).argmax()` | `norm()`, `lpNorm<1>()`, `maxCoeff` | `.norm()`, `.norm_l1()`, `.abs().argmax()` |
| `?copy`, `?swap` | `y[:] = x`, tuple swap | `y = x`, `x.swap(y)` | `y <- x.clone()`, `$swap(x, y)` |
| `?rot`, `?rotg` | `scipy.linalg.blas.drot` | `JacobiRotation` | `$std::linalg::blas` ([`std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md)) |

---

# 3. THE MATRIX CONTAINER: `$mat`

The `$mat` container represents a 2-dimensional mathematical matrix over scalar field `T`. It carries explicit row and column dimensions, supports multiple memory representations (Row-Major standard, Column-Major for hardware BLAS, Banded, and Sparse), and powers linear transformations, spectral decomposition, and system solving.

## 3.1 Declaration, Construction & Memory Topology

```vetra
# 3x3 Matrix compile-time static definition
$var: A <- $mat[f64, 3, 3][
    [1.0, 2.0, 3.0],
    [0.0, 1.0, 4.0],
    [5.0, 6.0, 0.0]
];

# Dynamic rectangular matrix
$var: M_dyn <- $mat[f32]::with_shape(128, 256);

# Factory constructors
$var: I3     <- $mat[f64, 3, 3]::eye();                   # Identity matrix
$var: Z_mat  <- $mat[f64, 4, 4]::zeros();                 # Zero matrix
$var: D_mat  <- $mat[f64, 3, 3]::diag($vec[2.0, 5.0, 9.0]); # Diagonal matrix
```

## 3.2 Matrix Multiplication, Vectors & Contractions

### 3.2.1 Matrix Multiplication (`@` or `$matmul`)
Evaluates $C = A B$ where $A \in \mathbb{R}^{M \times K}$ and $B \in \mathbb{R}^{K \times N}$ yielding $C \in \mathbb{R}^{M \times N}$:

```vetra
$var: B <- $mat[f64, 3, 2][
    [1.0, 2.0],
    [3.0, 4.0],
    [5.0, 6.0]
];

# Matrix @ Matrix multiplication
$var: C <- A @ B;                           # Result is $mat[f64, 3, 2]
$var: C_kw <- $matmul(A, B);

# Matrix @ Vector linear map (yielding a $vec)
$var: x <- $vec[f64, 3][1.0, 0.5, -2.0];
$var: y <- A @ x;                           # Result is $vec[f64, 3]
```

### 3.2.2 Elementwise Hadamard Multiplication (`@*` or `$elemul`)
Performs entry-by-entry multiplication: $C_{ij} = A_{ij} B_{ij}$. Requires matching matrix dimensions:

```vetra
$var: A1 <- $mat[f64, 2, 2][[1.0, 2.0], [3.0, 4.0]];
$var: A2 <- $mat[f64, 2, 2][[5.0, 6.0], [7.0, 8.0]];
$var: H  <- A1 @* A2;                       # [[5.0, 12.0], [21.0, 32.0]]
```

### 3.2.3 Frobenius Inner Product (`*@` or `$dotprod`)
Computes the Frobenius matrix inner product:
$$\langle A, B \rangle_F = A *@ B = \sum_{i=1}^M \sum_{j=1}^N A_{ij} B_{ij} = \text{Tr}(A^T B)$$

```vetra
$var: frob_scalar <- A1 *@ A2;              # 5 + 12 + 21 + 32 = 70.0
```

### 3.2.4 Kronecker Product (`@@` or `$tprod`)
Computes the block matrix Kronecker product $A \otimes B \in \$mat[T, R_A R_B, C_A C_B]$:

```vetra
$var: K <- A1 @@ A2;                        # Result is $mat[f64, 4, 4]
```

## 3.3 Linear Solvers, Inverses, Decompositions & Eigensystems

```vetra
$var: S <- $mat[f64, 3, 3][
    [4.0, 1.0, 2.0],
    [1.0, 5.0, 3.0],
    [2.0, 3.0, 6.0]
];

# Transpose (A^T) and Conjugate Transpose (A^H)
$var: S_T <- S.transpose();                 # or S.T
$var: S_H <- S.adjoint();                   # or S.H

# Determinant, Trace, and Matrix Inverses
$var: det_S  <- $det(S);                    # Matrix determinant
$var: tr_S   <- $trace(S);                  # Trace: sum of diagonal entries
$var: inv_S  <- $inv(S);                    # Exact inverse S^(-1) (O(N^3) LU)
$var: pinv_S <- $pinv(S);                   # Moore-Penrose pseudo-inverse (SVD)

# Solving Linear System S * x = b directly without explicit inversion
$var: b <- $vec[f64, 3][7.0, 8.0, 9.0];
$var: x_sol <- $solve(S, b);                # Solves via Cholesky/LU forward-back substitution

# Matrix powers and matrix exponential
$var: S_sq  <- S ** 2;                      # S @ S
$var: exp_S <- $expm(S);                    # Matrix exponential e^S via Padé approximation

# Eigensolvers
$var: lambda_vals <- $eigval(S);            # Returns $vec[f64, 3] of eigenvalues
$var: (vals, vecs) <- $eigvec(S);           # Returns (eigenvalues: $vec, eigenvectors: $mat)

# Matrix Decompositions
$var: (L, U, P)   <- S.decomp_lu();         # LU decomposition with partial pivoting
$var: (Q, R)      <- S.decomp_qr();         # QR decomposition via Householder reflectors
$var: L_chol      <- S.decomp_cholesky();   # Cholesky decomposition S = L * L^T (S > 0)
$var: (U, Sigma, V_T) <- S.decomp_svd();    # Singular Value Decomposition S = U * Sigma * V^T
```

## 3.4 `$mat` API Reference, Layouts, Flop Counts, Conditioning & LAPACK/BLAS Mapping

**Layouts (`$layout` of a `$mat`).** Row-major is the Vetra default and the layout of literals. The layout is part of the type for static matrices (`$mat[f64, 3, 3]` is row-major) and a runtime field for dynamic ones; operations choose the best kernel for the pair of layouts and never silently transpose-copy more than one operand.

| Layout | Storage | Index `(i, j)` offset | Use |
| :--- | :--- | :--- | :--- |
| Row-major (default) | `R*C` contiguous, leading dimension `ld >= C` | `i*ld + j` | general, C/NumPy/Rust `ndarray` interop |
| Column-major | `R*C`, `ld >= R` | `i + j*ld` | BLAS/LAPACK/Fortran/Eigen default, `cuBLAS` |
| Banded (`kl`, `ku`) | `(kl + ku + 1) x C` | `(ku + i - j, j)` | banded solvers, `gbsv` |
| Triangular / Symmetric / Hermitian view | packed `n(n+1)/2` or full with `uplo` | view, zero-copy | `trsm`, `symm`, Cholesky |
| Sparse (CSR/CSC/COO/BSR/DIA/DOK/LIL) | see sparse formats | | [`std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md) |

A *view* (`A[r0..r1, c0..c1]`, `.row(i)`, `.col(j)`, `.diag()`, `.T`) borrows the base and is `O(1)`; mutation of the base while a view lives is rejected by the borrow checker. `.T` of a row-major matrix is a column-major view with the same storage (no copy).

| API | Signature | Result | Flops / time | Notes / errors |
| :--- | :--- | :--- | :---: | :--- |
| `::eye()`, `::zeros()`, `::ones()`, `::diag(v)` | factories | `$mat` | `O(RC)` | |
| `::with_shape(r, c)` | dynamic allocate, uninitialised | `$mat[T]` | `O(1)` | read before write is a compile-time lint |
| `A @ B` / `$matmul` | `($mat[M,K], $mat[K,N]) -> $mat[M,N]` | | `2MKN` | inner mismatch -> `E9102` |
| `A @ x` | `($mat[M,N], $vec[N]) -> $vec[M]` | | `2MN` | `E9102` |
| `x @ A` | `($vec[M], $mat[M,N]) -> $vec[N]` | row-vector times matrix | `2MN` | used for Markov chains (state-machines.md 3.3) |
| `A @* B`, `A + B`, `A - B`, `alpha * A` | elementwise | | `RC` | shape mismatch -> `E9101`-class (`ERR_VEC_DIM_MISMATCH` used for equal-shape checks) |
| `A ** k` | `($mat[N,N], i64) -> $mat[N,N]` | integer power by binary exponentiation | `2N^3 * floor(log2 k)` | `k < 0` needs `$inv`; non-square -> `E9103` |
| `.transpose()`/`.T`, `.adjoint()`/`.H` | | view | `O(1)` | |
| `$det(A)` | `($mat[N,N]) -> T` | via LU | `2N^3/3` | non-square `E9103`; for `N <= 3` closed form |
| `$trace(A)` | | sum of diagonal | `N` | `E9103` |
| `$inv(A)` | | `A^-1` via LU | `2N^3` | `E9104` (zero pivot) / `E9111` (`rcond < eps`) |
| `$pinv(A)` | | Moore-Penrose via SVD | `~ 4MN^2 + 8N^3` | rank cutoff `max(M,N) * sigma_max * eps` |
| `$solve(A, b)` | `($mat[N,N], $vec[N] \| $mat[N,K]) -> same` | solves `A x = b` | `2N^3/3 + 2N^2` (LU) / `N^3/3` (Cholesky if SPD detected) | `E9104`/`E9111`; no explicit inverse formed |
| `$expm(A)` | | matrix exponential, Pade(13) + scaling & squaring | `~ (6 + log2 ||A||) * 2N^3` | |
| `$eigval(A)`, `$eigvec(A)` | | eigenvalues / `(vals, vecs)` | `~ 10N^3` (general, QR) / `4N^3/3 + O(N^2)` (symmetric tridiagonal) | non-square `E9103`; iteration limit `E9112` |
| `.decomp_lu()` | `() -> ($mat, $mat, $mat)` | `P A = L U`, partial pivoting | `2N^3/3` | |
| `.decomp_qr()` | `() -> ($mat, $mat)` | Householder `A = Q R` | `2MN^2 - 2N^3/3` (`M >= N`) | |
| `.decomp_cholesky()` | | `A = L L^T` | `N^3/3` | not SPD -> `E9105` |
| `.decomp_svd()` | | `A = U S V^T` | `4MN^2 + 8N^3` (values), `~ 22N^3` with vectors | `E9112` if QR iteration limit hit |
| `.rank(tol)` | `(T_real) -> usize` | numerical rank via SVD | SVD cost | default `tol = max(M,N) * sigma_1 * eps` |
| `.cond(p)` | `(norm) -> T_real` | `kappa_p(A)`; `p = 2` is `sigma_max/sigma_min` | SVD cost (`p = 2`), `O(N^3)` estimator otherwise | `inf` for singular |
| `.norm(kind)` | `1`, `inf`, `fro`, `2`, `max` | | `RC` (1/inf/fro/max), SVD (2) | |
| `.is_symmetric(tol)`, `.is_spd()` | predicates | `bool` | `O(N^2)` / Cholesky attempt | |
| `.triu(k)`, `.tril(k)` | | copy of triangle | `RC` | |
| `.reshape(r, c)` | | view (contiguous) or copy | `O(1)` / `O(RC)` | element count mismatch `E9114` |

**Conditioning rule of thumb.** Solving `A x = b` in floating point with backward-stable LU loses about `log10(kappa(A))` decimal digits: with `f64` (`eps = 2.22e-16`, ~16 digits) a matrix with `kappa = 1e10` gives ~6 correct digits; with `kappa >= 1/eps = 4.5e15` the matrix is numerically singular. `$solve` estimates the reciprocal condition number `rcond` (LAPACK `gecon` style, `O(N^2)` after the factorisation); `rcond < eps` yields `E9111` (`ERR_MAT_ILL_CONDITIONED`) and the diagnostic reports `rcond`. Hilbert matrices illustrate: `kappa_2(H_8) ~ 1.5e10`, `kappa_2(H_12) ~ 1.7e16` (singular in `f64`).

**Decomposition selection.**

| Problem | Use | Why |
| :--- | :--- | :--- |
| `A x = b`, general square | LU with partial pivoting (`$solve`) | `2N^3/3`, stable in practice (growth factor `<= 2^(N-1)`, typically `O(N^(2/3))`) |
| `A x = b`, symmetric positive definite | Cholesky | half the flops, no pivoting, doubles as SPD test |
| Least squares `min ||A x - b||`, full rank | Householder QR | normal equations square the condition number (`kappa(A^T A) = kappa(A)^2`) |
| Least squares, rank-deficient or minimum-norm | SVD / `$pinv` | exact rank decisions |
| All eigenvalues, symmetric | tridiagonalise + implicit QL / divide-and-conquer | real, orthogonal eigenvectors |
| All eigenvalues, general | Hessenberg + shifted QR (Francis double shift) | complex pairs for real `A` |
| Few extreme eigenvalues of a large sparse matrix | Lanczos / Arnoldi (`$std::linalg`) | `O(nnz)` per iteration |
| Repeated solves with the same `A` | factor once (`decomp_lu`), back-substitute `2N^2` per right-hand side | |

**Eigenvalue result type.** For a real `$mat[T, N, N]` `$eigval` returns `$vec[cmplx-T, N]` (conjugate pairs adjacent, ordered by descending modulus); when the matrix is known to be symmetric/Hermitian the eigenvalues are real and returned as `$vec[T, N]` in ascending order with orthonormal eigenvectors. The examples in Section 3.3 (`S` symmetric) use the real form; the companion-matrix example in Section 5.2 uses the complex form.

> **PENDING CONVENTION (R2-A2-10)**: how a matrix is *statically* marked symmetric/Hermitian (a `.sym()` view type? a `$mat[T,N,N,sym]` parameter?) is not defined; both forms above are proposed. Until chosen, `$eigval(S)` on an unmarked matrix returns the complex form and `S.sym().eigval()` / the std `eigh` returns the real form.

**Worked example: polynomial least squares through QR versus the normal equations.**

```vetra
$fn:"vandermonde"(&$vec[f64] x, usize degree) -> $mat[f64] {
    $var: $mat[f64] V <- $mat[f64]::with_shape(x.len(), degree + 1);
    for (i in 0..x.len()) {
        $var: f64 acc <- 1.0;
        for (j in 0..=degree) { V[i, j] <- acc; acc <- acc * x[i]; }
    }
    $ret V;
}

$fn:"polyfit_qr"(&$vec[f64] x, &$vec[f64] y, usize degree) -> Result[$poly[f64], AlgebraFailure] {
    $var: $mat[f64] V <- vandermonde(x, degree);
    $var: ($mat[f64], $mat[f64]) qr <- V.decomp_qr();                  # V = Q R
    $var: $vec[f64] qty <- qr.0.T @ y;                                  # Q^T y
    $var: $vec[f64] coeffs <- $solve(qr.1[0..=degree, 0..=degree], qty[0..=degree])?;   # back-substitution, R c = Q^T y
    $ret Ok($poly[f64]::from_coeffs(coeffs));
}

$test: "polyfit_recovers_exact_cubic" {
    $var: $vec[f64] xs <- $vec[f64]::linspace(-1.0, 1.0, 21);
    $var: $vec[f64] ys <- $vec[f64]::from_fn(21, $lambda(usize i): 2.0 + 3.0 * xs[i] - 5.0 * xs[i] * xs[i] + xs[i] * xs[i] * xs[i]);
    $var: $poly[f64] p <- polyfit_qr(xs, ys, 3).unwrap();
    assert_true(abs(p.coeff[0] - 2.0) < 1e-12 && abs(p.coeff[1] - 3.0) < 1e-12);
    assert_true(abs(p.coeff[2] + 5.0) < 1e-12 && abs(p.coeff[3] - 1.0) < 1e-12);
}
```

Vandermonde conditioning grows exponentially with the degree: for the square interpolation matrix on equispaced nodes `kappa_inf` is `1.9e2` (degree 5), `6.4e4` (degree 10), `5.4e9` (degree 20) on `[-1, 1]`, but `1.3e4`, `4.0e8`, `4.1e17` on `[0, 1]` (numerically singular in `f64` beyond degree ~18). The normal equations square these numbers and fail (`kappa^2 > 1/eps = 4.5e15`, i.e. `kappa > 6.7e7`) already near degree 16 on `[-1, 1]` and degree 10 on `[0, 1]`, while Householder QR still works to about `kappa ~ 1e15`. Fitting beyond degree ~15 therefore requires Chebyshev nodes or an orthogonal basis (Section 5.4).

**Interop and migration.**

| LAPACK / BLAS | NumPy / SciPy | Eigen | nalgebra (Rust) | EJML / Commons Math | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `?gemm` | `A @ B` | `A * B` | `a * b` | `A.mult(B)` / `multiply` | `A @ B` |
| `?gemv` | `A @ x` | `A * x` | `a * x` | `operate` | `A @ x` |
| `?ger` | `np.outer` | `x * y.transpose()` | `x * y.transpose()` | `outerProduct` | `x @@ y` |
| `?getrf` + `?getrs` / `?gesv` | `scipy.linalg.lu_factor`, `np.linalg.solve` | `PartialPivLU` / `FullPivLU` | `lu()` | `LUDecomposition` | `.decomp_lu()`, `$solve` |
| `?potrf` / `?posv` | `scipy.linalg.cholesky` | `LLT` / `LDLT` | `cholesky()` | `CholeskyDecomposition` | `.decomp_cholesky()` |
| `?geqrf` + `?orgqr` | `np.linalg.qr` | `HouseholderQR`, `ColPivHouseholderQR` | `qr()` | `QRDecomposition` | `.decomp_qr()` |
| `?gesdd` / `?gesvd` | `np.linalg.svd` | `BDCSVD` / `JacobiSVD` | `svd()` | `SingularValueDecomposition` | `.decomp_svd()` |
| `?syev` / `?geev` | `np.linalg.eigh` / `eig` | `SelfAdjointEigenSolver` / `EigenSolver` | `symmetric_eigen()` / `complex_eigenvalues()` | `EigenDecomposition` | `$eigval` / `$eigvec` |
| `?gels` | `np.linalg.lstsq` | `solve` of `ColPivHouseholderQR` | `qr().solve()` | `solve` | QR path above / `$pinv` |
| `?trsm`, `?trsv` | `scipy.linalg.solve_triangular` | `triangularView().solve` | `solve_lower_triangular` | `solveLower` | `$solve` on a triangular view |
| `?gecon` | `np.linalg.cond` (via SVD) | `1/rcond` | `norm` ratio | `cond` | `.cond(p)` |
| `expm` (Higham) | `scipy.linalg.expm` | `MatrixFunctions` `exp()` | `exp()` (feature) | n/a | `$expm` |
| `np.kron` | `np.kron` | `kroneckerProduct` | `kronecker` | `CommonOps.kron` | `A @@ B` |

---

# 4. THE TENSOR CONTAINER: `$tensor`

The `$tensor` container generalizes vectors (rank 1) and matrices (rank 2) to **arbitrary $N$-dimensional hyper-volumes** ($N \ge 0$). It supports zero-copy strided views, dynamic memory tiering ([`tensor-engine.md`](../engines/tensor-engine.md)), multi-head attention projections, and Einstein summation contractions.

## 4.1 Declaration, Shapes & Strides

```vetra
# 4D Batched Image Tensor: [Batch, Channels, Height, Width]
$var: img_batch <- $tensor[f32, [32, 3, 224, 224]]::zeros();

# Rank-3 Dynamic Tensor
$var: T_dyn <- $tensor[f32, 3]::with_shape([16, 64, 128]);

# Strided View & Slicing (Zero-Copy)
# Takes batch index 0, all channels, spatial crop [32..160, 32..160]
$var: crop_view <- img_batch[0, .., 32..160, 32..160];
```

## 4.2 Tensor Contractions, Broadcasting & Zero-Memory Diagonals

### 4.2.1 Batched Matrix Multiplication (`@` or `$matmul`)
When applied to rank $N \ge 3$ tensors, `@` automatically performs batched matrix multiplication across the trailing 2 dimensions while broadcasting the leading batch dimensions:

```vetra
$var: Q <- $tensor[f32, [8, 12, 128, 64]]::randn();  # [Batch, Heads, Seq_Q, Dim]
$var: K <- $tensor[f32, [8, 12, 64, 128]]::randn();  # [Batch, Heads, Dim, Seq_K]

$var: Attn_Scores <- Q @ K;                          # Yields [8, 12, 128, 128]
```

### 4.2.2 Multi-Dimensional Broadcasting (`@*` or `$elemul`)
Broadcasting follows the standard right-aligned dimension alignment law:
$$\text{Dimensions match if } D_A = D_B \text{ or } D_A = 1 \text{ or } D_B = 1$$

```vetra
$var: A_feat <- $tensor[f32, [32, 64, 1, 1]]::randn();
$var: B_bias <- $tensor[f32, [1,  64, 28, 28]]::randn();

$var: Fused <- A_feat @* B_bias;                     # Broadcasts to [32, 64, 28, 28]
```

### 4.2.3 Zero-Memory Virtual Diagonal Conversion (`$diagconv`)
Converts an $N$-D tensor into an $(N+1)$-D or $(N+M)$-D virtual diagonal tensor without allocating memory. The underlying storage stride is set to zero for non-diagonal axes, evaluating off-diagonal indices to `0.0` inside registers:

```vetra
$var: diag_vec <- $vec[f32, 4][2.0, 4.0, 6.0, 8.0];

# Virtual diagonal matrix: 4x4 matrix using only 4 elements of memory!
$var: D_virt <- $diagconv(diag_vec, axis: 0);        # Rank-2 view, Delta_Bytes = 0
```

### 4.2.4 Einstein Summation (`$einsum`)
Parsed via the native Regex Parser Engine ([`../engines/regex-parser-engine.md`](../engines/regex-parser-engine.md)), `$einsum` allows defining arbitrary multi-tensor contractions in declarative subscript notation:

```vetra
# 1. Trace of a matrix: A_ii -> scalar
$var: trace_val <- $einsum("ii->", A);

# 2. Transpose: A_ij -> A_ji
$var: A_trans  <- $einsum("ij->ji", A);

# 3. Multi-Head Attention Q-K contraction:
$var: Attn <- $einsum("bhqd,bhkd->bhqk", Q, K);

# 4. Mode-2 Tensor-Matrix Product:
$var: Mode2_Prod <- $einsum("ijk,jl->ilk", Tensor_3D, Matrix_M);
```

## 4.3 `$tensor` Layout, Views, Dtypes, Contraction Planning & Hardware Lowering

**Descriptor.** A `$tensor[T, [D0, ..., D(N-1)]]` is the pair *(storage, view descriptor)*. The view descriptor is `{ data_ptr, rank N, shape d[N], strides s[N] (signed, in elements), offset, dtype, tier, flags }`; element `(i_0, ..., i_(N-1))` lives at `offset + sum_k i_k * s_k`. A contiguous row-major tensor has `s_k = prod_(j>k) d_j` (for `[32, 3, 224, 224]`: strides `[150528, 50176, 224, 1]`). Strides may be **zero** (broadcast / `$diagconv` axes) or **negative** (flip), which is why a tensor view is not always contiguous; `.is_contiguous()` is the `O(rank)` check that kernels use to select the fast path.

| View operation | Result | Copies? | Cost | Condition / error |
| :--- | :--- | :---: | :---: | :--- |
| `t[0, .., 32..160, 32..160]` (integer/range/ellipsis index) | view of rank `N - #integers` | no | `O(rank)` | out-of-range -> `E9113` (`ERR_TENSOR_VIEW_OUT_OF_BOUNDS`) |
| `.permute(axes)` / `.transpose(a, b)` | strides permuted | no | `O(rank)` | `axes` not a permutation -> `E9115` |
| `.reshape(shape)` | view when the strides are compatible, otherwise a copy | conditional | `O(1)` / `O(numel)` | element-count mismatch -> `E9114` (`ERR_TENSOR_RESHAPE_SIZE_MISMATCH`) |
| `.view(shape)` | view only | no | `O(1)` | non-compatible strides -> `E9114` |
| `.expand(shape)` / implicit broadcast | stride-0 axes | no | `O(rank)` | non-broadcastable -> `E9107` |
| `.squeeze(axis)`, `.unsqueeze(axis)` | size-1 axis removed / inserted | no | `O(rank)` | axis size != 1 / axis out of range -> `E9115` |
| `.flip(axis)` | stride `-s`, offset moved to last element | no | `O(rank)` | |
| `.unfold(axis, size, step)` | sliding windows (rank +1) | no | `O(rank)` | window larger than axis -> `E9113` |
| `.contiguous()` | row-major copy if needed | conditional | `O(numel)` | allocates in the tensor's tier |
| boolean-mask / integer-array index | gathered copy | yes | `O(selected)` | mask shape mismatch -> `E9106` |
| `$diagconv(v, axis)` | virtual diagonal, stride-0 duplicated axis | no | `O(1)` | `E9004` (`ERR_TENSOR_DIAGCONV_AXIS_INVALID`) |

A view **borrows** its base: while any view is live the base cannot be mutated through another path (aliasing XOR mutability); two disjoint mutable views of one tensor are allowed only through `.split_at(axis, k)`, which proves disjointness. Views never extend the base's lifetime beyond the borrow (`'a`).

**Dtype rules.** Elementwise binary operations promote to the wider of the two types in the lattice `bool < int4 < int8 < ... < int128 < float16 ~ bfloat16 < float32 < float64 < float128`, with integer-with-float promoting to that float, and real-with-complex promoting to the complex of the wider real type. `float16`/`bfloat16` are *not* ordered against each other: mixing them promotes to `float32`. Reductions and contractions on low-precision inputs **accumulate in a wider type**: `float16`/`bfloat16`/`float8-*` accumulate in `float32`; `int8`/`uint8` in `int32`; `float32` stays `float32` unless `$accum: f64` is requested; the result is rounded back to the output dtype once. Unsupported dtype/operation pairs (e.g. `$eigval` on `int32`, `float4-2e1m` matmul on a CPU without conversion) are `E9116` (`ERR_TENSOR_DTYPE_UNSUPPORTED`) at compile time when static, at dispatch otherwise.

**Memory placement and execution class.** Default placement is `$vmem.$tier2_dram` (host); `.to_tier($tier1_vram)` moves to the GPU asynchronously and returns a `$handle`. Allocation is from the tensor engine's arena (`ArenaAllocator` per stream, see [`tensor-engine.md`](../engines/tensor-engine.md)); a view allocates nothing. Every tensor kernel launch is ASYNC (`$handle`, `$intr_cycle` completion); the only gates are the Ring-0 `__pipeline__` slot commit and, on failure, the catastrophic-fallback path described in the engine document. Interop is zero-copy through `$dlpack_ptr` / `$to_dlpack` (PyTorch, JAX, CuPy, NumPy `__dlpack__`).

**Einstein summation (`$einsum`) in detail.**

Grammar: `equation := term ("," term)* ["->" term]`, `term := (letter | "...")*`, letters are `a-zA-Z` (52 distinct axis labels). Rules: a label repeated in one operand takes the **diagonal** (`"ii->i"`); a label present in inputs but absent from the output is **summed**; with no `->` the output is the labels that occur exactly once, in alphabetical order (implicit mode, NumPy convention); `...` stands for any broadcast leading axes and must be consistent across operands. Axis sizes for one label must be equal or `1` (broadcast). Violations -> `E9005` (`ERR_TENSOR_EINSUM_PARSE_ERROR`, from the Regex Parser Engine) or `E9107`.

Contraction **path planning** (as `opt_einsum`): for `k >= 3` operands the order of pairwise contractions changes cost by orders of magnitude. Strategies: exhaustive/optimal DP (`k <= 8`, `O(3^k)`), greedy by smallest intermediate (`k <= 64`, `O(k^3)`), random-greedy sampling; the planner minimises estimated FLOPs subject to an intermediate-size cap and is run at compile time when all shapes are static (`$comptime`), at first call otherwise (plan cached by shape signature). A pairwise contraction lowers to a batched GEMM after axis permutation (TTGT: transpose-transpose-GEMM-transpose; or direct GETT tiled kernels that avoid the transposes).

| Equation | Meaning | FLOPs (naive) | Lowering |
| :--- | :--- | :---: | :--- |
| `"ij,jk->ik"` | matmul | `2 I J K` | GEMM |
| `"bij,bjk->bik"` | batched matmul | `2 B I J K` | batched GEMM |
| `"ii->"` / `"ii->i"` | trace / diagonal | `I` | strided reduce / view |
| `"i,i->"` | dot | `2 I` | dot |
| `"i,j->ij"` | outer | `I J` | rank-1 update |
| `"bhqd,bhkd->bhqk"` | attention scores | `2 B H Q K D` | batched GEMM |
| `"ijk,jl->ilk"` | mode-2 product | `2 I J K L` | GEMM after permute |
| `"...ij,...jk->...ik"` | broadcast batched matmul | per batch | batched GEMM |

Example of path sensitivity: `A[1000x10] @ B[10x1000] @ C[1000x10]`: left-to-right costs `2*1000*10*1000 + 2*1000*1000*10 = 4.0e7` FLOPs with a `1000 x 1000` intermediate; right-to-left (`B @ C` first) costs `2*10*1000*10 + 2*1000*10*10 = 4.0e5` FLOPs with a `10 x 10` intermediate -- a 100x saving the planner finds automatically.

**Hardware lowering of `@` / `$einsum` (platform notes).**

| Target | Matrix unit | Tile / instruction shape | Accumulate | Vetra dtype combos |
| :--- | :--- | :--- | :--- | :--- |
| x86-64 AVX2/AVX-512 | FMA vectors | `vfmadd231ps` (16 `f32` lanes on zmm) | `f32` | `f32`, `f64`, `int32` VNNI `vpdpbusd` for `int8` |
| x86-64 AMX (Sapphire Rapids+) | 8 tile registers `TMM0-7`, each `16 rows x 64 bytes` | `TDPBF16PS` (`bf16` -> `f32`), `TDPBSSD` (`int8` -> `int32`) | `f32` / `int32` | `bfloat16`, `int8` |
| ARM64 NEON / SVE2 | `fmla`, `bfmmla`, `smmla` | 128-bit / scalable | `f32` / `int32` | `f32`, `bf16`, `int8` |
| ARM64 SME | `ZA` matrix array, outer-product accumulate `fmopa` | `SVL x SVL` tile | `f32` | `f16`, `bf16`, `f32` |
| NVIDIA Tensor Cores | `mma.sync` (Ampere) `m16n8k16` for `f16`/`bf16`, `m16n8k8` for `tf32`, `m8n8k4` for `f64`; `wgmma` (Hopper) `m64nNk16` | warp-level fragments | `f32` | `float16`, `bfloat16`, `tf32`, `float8-4e3m` (E4M3, Hopper+), `int8` |
| AMD CDNA | MFMA `v_mfma_f32_32x32x8f16`, `v_mfma_f32_16x16x16f16` | wavefront-level | `f32` | `float16`, `bfloat16`, `int8`, `f64` (CDNA2+) |
| Intel Xe | XMX / DPAS systolic | `8 x 16` depth-8/16 | `f32` / `int32` | `bfloat16`, `float16`, `int8` |
| Google TPU (XLA HLO `dot_general`) | MXU `128 x 128` (v2-v5) systolic | 128x128 tiles | `f32` | `bfloat16`, `int8` |

Kernel selection is by (dtype, shape, contiguity, tier); tiles are padded to hardware multiples with the padding region masked, never exposed as elements. `@target_tile("tensorcore")` forces matrix-unit lowering, absent it the cost model decides (matrix unit is chosen when `M*N*K >= 4096` and the dtype has a matrix-unit mapping).

**Worked example: multi-head self-attention with `$tensor`.** Shapes `[B, H, S, D] = [8, 12, 128, 64]`; the two batched matmuls cost `2*B*H*S*S*D = 2*8*12*128*128*64 = 201,326,592` FLOPs each (0.40 GFLOP total, `B*H*S*S = 1,572,864` score elements = 6 MiB in `f32`).

```vetra
$fn:"mha_scores_softmax_context"(&$tensor[f32, [8, 12, 128, 64]] q,
                                  &$tensor[f32, [8, 12, 128, 64]] k,
                                  &$tensor[f32, [8, 12, 128, 64]] v) -> $handle[$tensor[f32, [8, 12, 128, 64]]] {
    $const: f32 SCALE <- 0.125;                                  # 1 / sqrt(64)
    $var: $tensor[f32, [8, 12, 128, 128]] scores <- $einsum("bhqd,bhkd->bhqk", q, k) * SCALE;
    # numerically stable softmax over the last axis: subtract the row max
    $var: $tensor[f32, [8, 12, 128, 1]] row_max <- scores.max(axis: 3, keepdims: true);
    $var: $tensor[f32, [8, 12, 128, 128]] e <- (scores - row_max).exp();
    $var: $tensor[f32, [8, 12, 128, 128]] probs <- e / e.sum(axis: 3, keepdims: true);
    $ret $einsum("bhqk,bhkd->bhqd", probs, v);                  # ASYNC: handle completes on $intr_cycle
}

$test: "softmax_rows_sum_to_one" {
    $var: $tensor[f32, [2, 3, 4, 5]] x <- $tensor[f32, [2, 3, 4, 5]]::randn();
    $var: $tensor[f32, [2, 3, 4, 5]] p <- (x - x.max(axis: 3, keepdims: true)).exp();
    p <- p / p.sum(axis: 3, keepdims: true);
    assert_true(abs(p.sum(axis: 3).max() - 1.0) < 1e-5 && abs(p.sum(axis: 3).min() - 1.0) < 1e-5);
}
```

> **PENDING CONVENTION (R2-A2-11)**: tensor reduction methods with named axis arguments (`.max(axis: a, keepdims: b)`, `.sum(axis: a)`, `.exp()`), `.permute`, `.reshape`, `.expand`, `.unfold`, `.flip`, `.split_at`, `.contiguous`, `.to_tier` and the `$accum:` accumulator override are the proposed `$tensor` library surface (the conventions define the operators `@`, `@*`, `@@`, `*@`, `$diagconv`, `$einsum` and slicing only).

**Tensor migration table.**

| Concept | NumPy | PyTorch | JAX / XLA | Eigen::Tensor / xtensor | Rust `ndarray` | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| strided view | `a[...]`, `as_strided` | `a[...]`, `as_strided` | slicing (copy-on-write) | `slice`, `chip` | `slice(s![..])` | `t[...]` view |
| transpose / permute | `.transpose(axes)` | `.permute(axes)` | `jnp.transpose` | `shuffle` | `.permuted_axes` | `.permute(axes)` |
| reshape | `.reshape` | `.reshape` / `.view` | `jnp.reshape` | `reshape` | `.into_shape` | `.reshape` / `.view` |
| broadcast | implicit | implicit / `.expand` | implicit / `broadcast_in_dim` | `broadcast` | `.broadcast` | implicit / `.expand` |
| batched matmul | `np.matmul`, `@` | `torch.bmm`, `@` | `jnp.matmul` | `contract` | `ndarray-linalg` | `@` |
| einsum | `np.einsum` (+ `optimize=`) | `torch.einsum` | `jnp.einsum` | `Eigen::Tensor::contract` | `einsum` crates | `$einsum` (planned) |
| tensordot | `np.tensordot` | `torch.tensordot` | `jnp.tensordot` | `contract` | n/a | `*@` / `$einsum` |
| DLPack | `np.from_dlpack` | `torch.from_dlpack` | `jax.dlpack` | n/a | n/a | `$dlpack_ptr` |
| autograd | n/a | `requires_grad` | `jax.grad` | n/a | `burn` | parametric containers (autograd engine), [`containers-and-constants.md`](containers-and-constants.md) Section 6A |

---

# 5. POLYNOMIAL CONVENTIONS: `$poly`

In Vetra, polynomial algebra is tightly integrated with vector and matrix containers. A polynomial $P(x) = \sum_{k=0}^n c_k x^k$ can be manipulated either through its underlying coefficient vector `$vec[T, N]` or through the specialized algebraic container `$poly[T]`:

```vetra
# P(x) = 2 + 3x - 5x^2 + x^3
$var: p1 <- $poly[f64][2.0, 3.0, -5.0, 1.0];

# Constructing from roots: (x - 1)(x - 2)(x - 3) = -6 + 11x - 6x^2 + x^3
$var: p2 <- $poly[f64]::from_roots([1.0, 2.0, 3.0]);
```

## 5.1 Polynomial Arithmetic, Convolutions & Division

### 5.1.1 Addition & Subtraction (`+`, `-`)
Vectors of differing degrees are automatically aligned and zero-padded:

```vetra
$var: p_sum <- p1 + p2;
$var: p_diff <- p1 - p2;
```

### 5.1.2 Polynomial Multiplication (`*` or `@*` — Cauchy Convolution)
Multiplying two polynomials multiplies their generating functions, which corresponds to the discrete linear convolution of their coefficient vectors:
$$c_k = \sum_{j=0}^k a_j b_{k-j}$$
The compiler automatically selects the optimal algorithmic path based on degree $N$:
- $N < 32$: Direct $O(N^2)$ unrolled SIMD loop.
- $32 \le N < 256$: Karatsuba divide-and-conquer algorithm ($O(N^{1.585})$).
- $N \ge 256$: FFT / Number Theoretic Transform (NTT) convolution ($O(N \log N)$) via [`$std::transforms`](../std/math/std-transforms-library.md).

```vetra
$var: p_prod <- p1 * p2;            # Degree: deg(p1) + deg(p2)
```

### 5.1.3 Euclidean Division & Remainder (`/`, `%`, `divmod`)
Computes quotient $Q(x)$ and remainder $R(x)$ such that $P(x) = Q(x) D(x) + R(x)$ with $\deg(R) < \deg(D)$:

```vetra
$var: num <- $poly[f64][-4.0, 0.0, 1.0];    # x^2 - 4
$var: den <- $poly[f64][-2.0, 1.0];         # x - 2

$var: q <- num / den;                       # Quotient: x + 2
$var: r <- num % den;                       # Remainder: 0

$var: (quot, rem) <- $poly::divmod(num, den);
```

### 5.1.4 Polynomial Number Theory: GCD (`/*`) & LCM (`*/`)
Vetra's basic number-theoretic operators extrapolate directly to polynomial rings $K[x]$ via the Euclidean algorithm:

```vetra
# Polynomial Greatest Common Divisor (GCD)
$var: gcd_poly <- num /* den;               # Result: x - 2

# Polynomial Least Common Multiple (LCM)
$var: lcm_poly <- num */ den;               # Result: x^2 - 4
```

## 5.2 Polynomial Calculus & Root Finding

### 5.2.1 Formal Differentiation & Integration
Evaluated purely in coefficient space without numerical approximation errors:
$$P'(x) = \sum_{k=1}^n k c_k x^{k-1}, \quad \int P(x) dx = C + \sum_{k=0}^n \frac{c_k}{k+1} x^{k+1}$$

```vetra
$var: p_deriv <- $deriv(p1);                # 3 - 10x + 3x^2
$var: p_integ <- $integ(p1, const: 0.0);    # 2x + 1.5x^2 - 1.6667x^3 + 0.25x^4
```

### 5.2.2 Root Solving via Companion Matrix Eigensolvers
The roots of a monic polynomial $P(x) = c_0 + c_1 x + \dots + c_{n-1} x^{n-1} + x^n$ are the exact eigenvalues of its **Frobenius Companion Matrix**:
$$C(P) = \begin{bmatrix} 0 & 0 & \dots & 0 & -c_0 \\ 1 & 0 & \dots & 0 & -c_1 \\ 0 & 1 & \dots & 0 & -c_2 \\ \vdots & \vdots & \ddots & \vdots & \vdots \\ 0 & 0 & \dots & 1 & -c_{n-1} \end{bmatrix}$$

```vetra
# Computes companion matrix
$var: comp_mat <- $companion(p1);           # Returns $mat[f64, 3, 3]

# Solves roots via eigenvalue solver
$var: roots <- $eigval(comp_mat);           # Returns $vec[cmplx-f64, 3]

# Direct keyword call
$var: direct_roots <- $roots(p1);
```

## 5.3 Matrix Functional Calculus & Cayley–Hamilton Theorem
A polynomial can be evaluated directly on a square matrix $A \in \$mat[T, N, N]$:
$$P(A) = c_0 I_N + c_1 A + c_2 A^2 + \dots + c_n A^n$$
Evaluated efficiently via Horner's matrix rule or Paterson–Stockmeyer algorithm:

```vetra
$var: A_sq <- $mat[f64, 2, 2][[1.0, 2.0], [3.0, 4.0]];
$var: poly_eval <- p1(A_sq);                # Evaluates P(A) -> $mat[f64, 2, 2]

# Characteristic Polynomial: p_A(lambda) = det(lambda * I - A)
$var: char_poly <- $charpoly(A_sq);         # Returns $poly[f64, 2]

# Cayley-Hamilton Theorem: A matrix satisfies its own characteristic polynomial: char_poly(A) == 0
$var: cayley_hamilton_zero <- char_poly(A_sq); # Yields $mat::zeros(2, 2)
```

## 5.4 `$poly` Numerics: Bases, Evaluation, Exactness, Interpolation, Roots & Bounds

**Coefficient domains.** `$poly[T]` is defined over a commutative ring/field `T`: floating point (`f32`/`f64`/`f128`, `cmplx-*`), exact integers (`i64`/`i128`/`int*` -- coefficients overflow like the scalar type, checked in `$debug`, wrapping in `$release` unless the checked variant is used), exact rationals (`$ratio[i128]`, [`std-numerics-library.md`](../std/math/std-numerics-library.md)), and finite fields `Z/pZ` (`$modint[p]`, used by NTT multiplication and for exact GCD/factorisation). Division `/`, `%`, `/*`, `*/` require a *field* (or a monic divisor over a ring); over `i64` a non-monic divisor yields `E9108`-class domain failure only for the zero divisor, and pseudo-division (`prem`) is provided for ring coefficients.

**Normal form.** A polynomial is stored with its leading coefficient non-zero; operations trim trailing zero coefficients (`deg(0) = -inf`, represented as the empty coefficient vector, `.degree()` returns `Option[usize]`). Static-degree `$poly[T, Deg]` operations that would exceed `Deg` (e.g. `*` of two degree-`Deg` polynomials) are rejected at compile time or return `E9117` (`ERR_POLY_DEGREE_OVERFLOW`) when the degree is dynamic.

**Bases.** The default basis is the monomial basis `{1, x, x^2, ...}`. Orthogonal bases are selected by a basis parameter in the std library (`$std::linalg::polynomials`, [`std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md)): Chebyshev `T_n`, `U_n`; Legendre `P_n`; Laguerre `L_n`; Hermite `H_n` (physicists'/probabilists'). Conversions between bases are `O(n^2)` (or `O(n log n)` for Chebyshev <-> monomial through FFT) and **numerically ill-conditioned** for large `n`; keep a fit in the basis it was computed in.

**Evaluation algorithms.**

| Algorithm | Cost for degree `n` | Stability | Used when |
| :--- | :---: | :--- | :--- |
| Horner | `n` mul + `n` add (FMA: `n` fused) | backward stable, error bound `~ 2n eps sum|c_k||x|^k` | default scalar evaluation |
| Estrin | `~n` mul, depth `log2 n` | similar | SIMD / latency-bound (breaks the Horner dependency chain; 2-4x faster on wide cores) |
| Clenshaw | `O(n)` | stable for orthogonal bases | Chebyshev/Legendre series |
| Compensated Horner (`EFT`) | `~ 11n` flops | error as if evaluated in twice the precision | near multiple roots |
| Matrix `P(A)` Paterson-Stockmeyer | `~ 2 sqrt(n)` matrix multiplies | like Horner | `p1(A)` (Section 5.3), `$expm` Pade numerators |
| Batched `P(x_i)` | `O(n * m)` | | `$vec` of points evaluated in SIMD lanes (one Horner chain per lane) |

**Multiplication thresholds (Section 5.1)** are cost-model defaults, tunable per target: schoolbook below 32 coefficients, Karatsuba for 32-255, FFT/NTT from 256. Floating-point FFT multiplication has relative error `O(eps log n)` *per coefficient scale*: coefficients far below the largest one lose digits (error is about `eps * ||a|| ||b||`, not `eps * |c_k|`), so for polynomials with a wide coefficient range use exact NTT over `Z/pZ` with CRT or Karatsuba. Integer polynomials multiplied through NTT use three primes (e.g. `998244353`, `167772161`, `469762049`) when coefficients exceed `2^30`.

**Division and GCD.** Euclidean division is `O((n - m + 1) m)` for degrees `n >= m`; GCD by Euclid is `O(n^2)` field operations but suffers **coefficient growth** over `Q`; use the subresultant PRS or modular GCD (`O(n^2)` word operations with CRT) for integer/rational polynomials. Over `f64`, `/*` returns an *approximate* GCD: the result is the largest divisor within a relative tolerance `tau` (default `sqrt(eps)`), because exact cancellation is not reproducible in floating point.

**Resultant, discriminant, squarefree part:** `$resultant(p, q)` (Sylvester determinant, `O(nm)` via subresultants), `$discriminant(p) = (-1)^(n(n-1)/2) / c_n * Res(p, p')`, `p / (p /* p')` squarefree part. A zero discriminant means a repeated root (and an ill-conditioned root problem).

**Interpolation and fitting.**

| Method | Input | Cost | Conditioning |
| :--- | :--- | :---: | :--- |
| Lagrange (barycentric 2nd form) | `n+1` points | `O(n^2)` setup, `O(n)` per evaluation | stable on Chebyshev nodes |
| Newton divided differences | `n+1` points | `O(n^2)`, adding a point is `O(n)` | stable with Leja ordering |
| Vandermonde solve | `n+1` points | `O(n^3)` (LU) or `O(n^2)` (Bjorck-Pereyra) | `kappa` explodes for equispaced nodes (see Section 3.4) |
| Chebyshev nodes `x_k = cos((2k+1) pi / (2n+2))` | | | Lebesgue constant `~ (2/pi) ln n`, avoids the Runge phenomenon |
| Least squares degree `d` | `m >= d+1` points | QR `2 m d^2` | use QR, not normal equations |

Interpolating `1/(1 + 25 x^2)` on 21 equispaced points of `[-1, 1]` oscillates wildly near the ends (Runge: max error grows with `n`); the same degree on Chebyshev nodes converges geometrically.

**Roots and bounds.** Closed forms exist only up to degree 4 (Abel-Ruffini): degree 5 and above are solved numerically. Methods: companion-matrix eigenvalues (`$roots`, `O(n^3)`, `n <= ~50` robustly), Jenkins-Traub (`O(n^2)`, the standard for dense low degree), Aberth-Ehrlich simultaneous iteration (`O(n^2)` per sweep, cubic convergence), Laguerre, Durand-Kerner. Root *conditioning* is poor for clustered/multiple roots: Wilkinson's polynomial `prod_(k=1..20) (x - k)` has roots that move by `O(1)` (some become complex) under an absolute perturbation of `2^-23` (relative `5.7e-10`) of the single coefficient `-210` of `x^19`. Bounds that help bracketing: Cauchy `|z| <= 1 + max_k |c_k / c_n|`; Fujiwara `|z| <= 2 max_k |c_(n-k) / c_n|^(1/k)`; Descartes' rule (positive real roots <= sign changes of the coefficient sequence); Sturm sequences count real roots in `(a, b]` exactly (`$sturm_count`). Newton polishing (`z <- z - p(z)/p'(z)`, 1-2 steps against the original polynomial) restores accuracy lost by the companion-matrix route.

```vetra
# Two statements would need braces in a lambda: per the best practice (R3-4) the body is a named $fn and the lambda only calls it
$fn:"chebyshev_node"(usize k, usize n, f64 a, f64 b) -> f64 {
    $var: f64 t <- cos((2.0 * (k as f64) + 1.0) * pi / (2.0 * (n as f64) + 2.0));
    $ret 0.5 * (a + b) + 0.5 * (b - a) * t;
}

$fn:"chebyshev_nodes"(usize n, f64 a, f64 b) -> $vec[f64] {
    $ret $vec[f64]::from_fn(n + 1, $lambda(usize k): chebyshev_node(k, n, a, b));
}

$fn:"newton_interpolate"(&$vec[f64] xs, &$vec[f64] ys) -> $poly[f64] {
    # divided-difference table, in place; coefficients of the Newton form
    $var: $vec[f64] c <- ys.clone();
    $var: usize n <- xs.len();
    for (j in 1..n) {
        for (i in (j..n).rev()) { c[i] <- (c[i] - c[i - 1]) / (xs[i] - xs[i - j]); }
    }
    # expand Newton form to the monomial basis by Horner from the highest term
    $var: $poly[f64] p <- $poly[f64][c[n - 1]];
    for (k in (0..(n - 1)).rev()) {
        p <- p * $poly[f64][-xs[k], 1.0] + $poly[f64][c[k]];
    }
    $ret p;
}

$fn:"runge"(f64 x) -> f64 { $ret 1.0 / (1.0 + 25.0 * x * x); }

$fn:"max_interp_err"(&$vec[f64] xs) -> f64 {
    $var: $vec[f64] ys <- $vec[f64]::from_fn(xs.len(), $lambda(usize i): runge(xs[i]));
    $var: $poly[f64] p <- newton_interpolate(xs, ys);
    $var: f64 worst <- 0.0;
    for (i in 0..=400) {
        $var: f64 x <- -1.0 + 2.0 * (i as f64) / 400.0;
        worst <- max(worst, abs(p(x) - runge(x)));
    }
    $ret worst;
}

$test: "chebyshev_interpolation_beats_equispaced_for_runge_function" {
    $var: f64 e_equi <- max_interp_err($vec[f64]::linspace(-1.0, 1.0, 21));
    $var: f64 e_cheb <- max_interp_err(chebyshev_nodes(20, -1.0, 1.0));
    assert_true(e_cheb < 0.1 * e_equi);             # equispaced degree 20 max error is about 59.8; Chebyshev about 0.015
}

$test: "wilkinson_root_sensitivity" {
    $var: $poly[f64] w <- $poly[f64]::from_roots($vec[f64]::range(1.0, 21.0, 1.0));
    $var: $poly[f64] w_pert <- w;
    w_pert.coeff[19] <- w_pert.coeff[19] - 1.1920928955078125e-7;   # -210 - 2^-23 (Wilkinson's perturbation)
    $var: $vec[cmplx-f64] r <- $roots(w_pert);
    $var: bool any_complex <- false;
    for (z in r) { if (abs(z.im) > 0.1) { any_complex <- true; } }
    assert_true(any_complex);
}
```

**Polynomial migration table.**

| Concept | NumPy | SymPy | Boost.Math / C++ | Rust | Java (Commons Math) | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| build from coefficients | `np.polynomial.Polynomial([2,3,-5,1])` | `Poly(x**3-5*x**2+3*x+2)` | `polynomial<double>{...}` | `Polynomial::new` (crates) | `PolynomialFunction` | `$poly[f64][2.0, 3.0, -5.0, 1.0]` (low degree first) |
| from roots | `P.fromroots` | `Poly.from_list` of factors | manual | `from_roots` | manual | `$poly[f64]::from_roots([...])` |
| evaluate | `p(x)` / `polyval` | `p.eval(x)` | `p(x)` | `.eval` | `.value` | `p(x)` |
| `+ - *` | operators | operators | operators | operators | `add/subtract/multiply` | `+ - *` |
| divmod | `P.__divmod__` / `polydiv` | `div(p, q)` | `quotient_remainder` | crates | n/a | `/`, `%`, `$poly::divmod` |
| GCD / LCM | n/a (`numpy` lacks) | `gcd`, `lcm` | `gcd` (Euclid, `boost::math::tools`) | n/a | n/a | `/*`, `*/` |
| derivative / integral | `.deriv()` / `.integ()` | `.diff` / `.integrate` | `.prime()` / `.integrate()` | crates | `.polynomialDerivative()` | `$deriv`, `$integ` |
| roots | `.roots()` (companion) | `nroots`, `real_roots` | `roots` (crates) | `roots` crates | `LaguerreSolver` | `$roots` |
| fit | `Polynomial.fit` (QR, domain scaling) | `interpolate` | `polynomial` + `Eigen` | `polyfit` crates | `PolynomialCurveFitter` | QR path of Section 3.4 |
| companion / charpoly | `np.polynomial.polynomial.polycompanion` / `np.poly(A)` | `A.charpoly()` | n/a | n/a | n/a | `$companion`, `$charpoly` |
| Chebyshev etc. | `np.polynomial.chebyshev` | `chebyshevt` | `boost::math::chebyshev_t` | crates | `PolynomialsUtils.createChebyshevPolynomial` | `$std::linalg::polynomials` bases |

> **PENDING CONVENTION (R2-A2-12)**: `$poly` methods used above and not defined in the conventions -- `from_coeffs`, `.coeff` slice access beyond `P.coeff[k]`, `.degree()`, `$resultant`, `$discriminant`, `$sturm_count`, `prem`, `$modint[p]` coefficient ring -- are the proposed library surface.

---

# 6. UNIFIED EXTRAPOLATION MATRIX: BASIC CONVENTIONS TO HIGHER-ORDER ALGEBRA

The following master table defines how Vetra's basic language conventions extrapolate systematically to vectors, matrices, tensors, and polynomials:

| Basic Convention Token | Basic Primitive Meaning | Extrapolation to `$vec` | Extrapolation to `$mat` | Extrapolation to `$tensor` | Extrapolation to `$poly` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`<-` / `->`** | Single value assignment | Vector coordinate assignment: `v[i] <- val` | Matrix element assignment: `M[i, j] <- val` | Tensor hyper-slice assignment: `T[b, c, .., ..] <- slice` | Coefficient assignment: `P.coeff[k] <- c_k` |
| **`<--` / `-->`** | Group unpacking | Vector destructuring: `(x, y, z) <-- v` | Row/Col unpacking: `(row0, row1) <-- M` | Axis split unpacking: `(head0, head1) <-- T` | Degree split unpacking: `(low_deg, high_deg) <-- P` |
| **`<---` / `--->`** | Collection of groups unpacking | Block coordinate tiling | Submatrix block decomposition ($2\times 2$ block form) | Hyper-tensor block decomposition | Polynomial basis transformation unpacking |
| **`+` / `-`** | Scalar arithmetic | Elementwise addition / subtraction ($\mathbf{u} \pm \mathbf{v}$) | Elementwise matrix addition / subtraction ($A \pm B$) | Multidimensional broadcasted addition / subtraction | Degree-aligned polynomial sum / difference |
| **`*`** | Scalar multiplication | Scalar scaling ($\alpha \mathbf{v}$) | Scalar scaling ($\alpha A$) | Scalar scaling ($\alpha T$) | Cauchy polynomial product (FFT / Karatsuba convolution) |
| **`/` / `//`** | Division / Floor division | Scalar division ($\mathbf{v} / \alpha$) | Scalar division ($A / \alpha$) | Scalar division ($T / \alpha$) | Euclidean polynomial division: Quotient $Q(x)$ |
| **`%`** | Modulo remainder | Elementwise modulo | Elementwise modulo | Elementwise modulo | Euclidean polynomial division: Remainder $R(x)$ |
| **`**`** | Exponentiation / Power | Elementwise power (`v ** 2`) | Matrix power ($A^k = A @ A @ \dots @ A$) | Elementwise power (`T ** 2`) | Polynomial power ($P(x)^k$ via binary exponentiation) |
| **`++` / `+++`** | Accumulator / Cumsum | Prefix sum vector ($+++v$) | Row/column cumulative sum matrix | Multi-axis cumulative tensor scan | Cumulative coefficient expansion |
| **`--` / `---`** | Decrement / Cumdiff | Prefix difference vector ($---v$) | Row/column cumulative difference matrix | Multi-axis cumulative tensor difference | Backward finite difference of coefficients |
| **`/*`** | Greatest Common Factor (GCF/GCD) | Vector element GCD | Matrix integer GCD | Tensor integer reduction GCD | Polynomial GCD ($P /* Q$) via Euclidean algorithm |
| **`*/`** | Least Common Multiple (LCM) | Vector element LCM | Matrix integer LCM | Tensor integer reduction LCM | Polynomial LCM ($P */ Q$) |
| **`<&s` / `>&s`** | Bitwise / Value shift | Zero-padded vector shift (`v <<&s 1`) | Row/column zero-shift | Tensor spatial zero-shift (padding) | Polynomial shift: Multiplication by $x^k$ |
| **`<&r` / `>&r`** | Bitwise / Value rotate | Circular vector roll (`v <<&r 1`) | Matrix cyclic row/col roll | Tensor cyclic spatial roll | Cyclic polynomial ring reduction ($x^n - 1$) |
| **`==` / `===`** | Similarity vs. Exact Identity | Numerical tolerance vector comparison | Matrix equivalence within $\epsilon$ | Elementwise tensor boolean mask | Polynomial coefficient equivalence |
| **`>` / `<`** | Scaled inequalities | Elementwise inequality predicate mask | Positive definiteness: $A > 0$ ($A \succ 0$) | Elementwise inequality predicate mask | Asymptotic growth rate comparison ($P > Q$) |
| **`@`** | Matrix multiplication | Matrix-vector product ($A @ v \to \$vec$) | Matrix-matrix product ($A @ B \to \$mat$) | Batched trailing 2D matrix multiply | Matrix polynomial evaluation ($P(A)$) |
| **`@*`** | Elementwise multiplication | Hadamard product ($\mathbf{u} \odot \mathbf{v}$) | Hadamard product ($A \odot B$) | Broadcasted Hadamard product ($T_1 \odot T_2$) | Coefficient-wise product |
| **`*@`** | Inner / Dot product | Vector dot product ($\mathbf{u} \cdot \mathbf{v}$) | Frobenius inner product ($\text{Tr}(A^T B)$) | General tensor contraction | Polynomial inner product $\int_a^b P(x) Q(x) w(x) dx$ |
| **`@@`** | Tensor / Outer product | Dyadic outer product ($\mathbf{u} \otimes \mathbf{v}$) | Kronecker product ($A \otimes B$) | Tensor outer product ($\mathcal{A} \otimes \mathcal{B}$) | Bivariate polynomial product $P(x) Q(y)$ |

---

# 7. FORMAL LIFECYCLE STATE MACHINE (`$stmac`)

To strictly fulfill language invariant `E4001` ([`state-machines.md`](state-machines.md) Section 14), all states in linear algebra and polynomial compute pipelines are declared as individual `$struct: $state_*` structures, and the machine uses the guarded-block transition form (Form G of `state-machines.md` Section 1.6.1). The machine is an ASYNC actor: `clock`/`trigger` return a `$handle`; the active-state commit is the single SYNC-GATE CAS.

```vetra
# Explicit structs for each individual FSM state (E4001 compliance)
$struct: $state_linalg_uninitialized {
    $id: 0; $name: "UNINITIALIZED";
    u64 init_timestamp;
}

$struct: $state_linalg_allocating {
    $id: 1; $name: "ALLOCATING";
    u32 target_rank;
    u64 element_count;
    u8  memory_tier;                    # 0..5, canonical $vmem tier index
}

$struct: $state_linalg_computing {
    $id: 2; $name: "COMPUTING";
    u32  active_kernel_id;
    u64  flops_executed;
    bool is_fused;
}

$struct: $state_linalg_decomposing {
    $id: 3; $name: "DECOMPOSING";
    str decomposition_type;             # "SVD", "QR", "LU", "Cholesky"
    u32 iterations_done;
}

$struct: $state_linalg_spectral_solved {
    $id: 4; $name: "SPECTRAL_SOLVED";
    f64 condition_number;
    u32 eigenvalues_count;
}

$struct: $state_linalg_faulted {
    $id: 5; $name: "FAULTED";
    u32 error_code;                     # E9101..E9121 (AlgebraFailure)
    str failure_reason;
}

$struct: $state_linalg_reclaimed {
    $id: 6; $name: "RECLAIMED";
    u64 bytes_freed;
}

# Formal state machine orchestrating the linear-algebra lifecycle
$stmac: ($name <- "LinearAlgebraPipelineStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_linalg_uninitialized;

    $transition: ($from <- &$state_linalg_uninitialized, $to <- &$state_linalg_allocating, $guard <- (allocate_buffers == true)) {
        $current_state <- &$state_linalg_allocating;
    }
    $transition: ($from <- &$state_linalg_allocating, $to <- &$state_linalg_computing, $guard <- (dispatch_kernel == true)) {
        $current_state <- &$state_linalg_computing;
    }
    $transition: ($from <- &$state_linalg_computing, $to <- &$state_linalg_decomposing, $guard <- (begin_decomposition == true)) {
        $current_state <- &$state_linalg_decomposing;
    }
    $transition: ($from <- &$state_linalg_decomposing, $to <- &$state_linalg_spectral_solved, $guard <- (converge_eigenvalues == true)) {
        $current_state <- &$state_linalg_spectral_solved;
    }
    # failure edges: any compute-phase state can fault; the fault carries the registry code
    $transition: ($from <- &$state_linalg_computing, $to <- &$state_linalg_faulted, $guard <- (kernel_error != 0)) {
        $state_linalg_faulted.error_code <- kernel_error;
        $current_state <- &$state_linalg_faulted;
    }
    $transition: ($from <- &$state_linalg_decomposing, $to <- &$state_linalg_faulted, $guard <- (kernel_error != 0)) {
        $state_linalg_faulted.error_code <- kernel_error;
        $current_state <- &$state_linalg_faulted;
    }
    $transition: ($from <- &$state_linalg_spectral_solved, $to <- &$state_linalg_reclaimed, $guard <- (free_memory == true)) {
        $current_state <- &$state_linalg_reclaimed;
    }
    $transition: ($from <- &$state_linalg_faulted, $to <- &$state_linalg_reclaimed, $guard <- (free_memory == true)) {
        $current_state <- &$state_linalg_reclaimed;
    }
}
```

Invariants: `RECLAIMED` is terminal and frees every `$tensor`/`$mat` buffer owned by the pipeline (`bytes_freed` is the sum of their capacities); a pipeline never leaves `FAULTED` except to `RECLAIMED` (partial results are discarded, not re-used); `memory_tier` takes only the six canonical `$vmem` tier indices.

---

# 8. DIAGNOSTICS & ERROR HANDLING (`E9100`-`E9199`)

The compiler sema and runtime diagnostics engine enforces strict safety bounds on `$vec`, `$mat`, `$tensor`, and `$poly`. All codes live in the `TENSOR` band `E9000`-`E9199` of the registry ([`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 8); this document owns the slot `E9100`..`E9199`. `E9101`-`E9109` are the **reserved legacy set**: they keep their original numbers and meanings and are declared struct-style (registry rule: struct-style error types need no `@error_band` but their `code` must lie in the reserved legacy set). `E9110`..`E9199` is the enum slot: new members are symbolic `ERR_*` variants of one error enum, numbered sequentially. The umbrella type returned by fallible operations is `AlgebraFailure`, which carries either kind.

```vetra
# Reserved legacy set E9101..E9109 (struct-style, codes kept verbatim)
$struct: LinAlgCoreCode {
    u32 code;
    str error_id;                       # always "E" + code
    str symbol;
}
$const: LinAlgCoreCode ERR_VEC_DIM_MISMATCH              <- LinAlgCoreCode { code <- 9101u, error_id <- "E9101", symbol <- "ERR_VEC_DIM_MISMATCH" };
$const: LinAlgCoreCode ERR_MAT_NON_CONFORMABLE           <- LinAlgCoreCode { code <- 9102u, error_id <- "E9102", symbol <- "ERR_MAT_NON_CONFORMABLE" };
$const: LinAlgCoreCode ERR_MAT_NON_SQUARE                <- LinAlgCoreCode { code <- 9103u, error_id <- "E9103", symbol <- "ERR_MAT_NON_SQUARE" };
$const: LinAlgCoreCode ERR_MAT_SINGULAR                  <- LinAlgCoreCode { code <- 9104u, error_id <- "E9104", symbol <- "ERR_MAT_SINGULAR" };
$const: LinAlgCoreCode ERR_MAT_NON_POSITIVE_DEFINITE     <- LinAlgCoreCode { code <- 9105u, error_id <- "E9105", symbol <- "ERR_MAT_NON_POSITIVE_DEFINITE" };
$const: LinAlgCoreCode ERR_TENSOR_RANK_MISMATCH          <- LinAlgCoreCode { code <- 9106u, error_id <- "E9106", symbol <- "ERR_TENSOR_RANK_MISMATCH" };
$const: LinAlgCoreCode ERR_TENSOR_BROADCAST_INCOMPATIBLE <- LinAlgCoreCode { code <- 9107u, error_id <- "E9107", symbol <- "ERR_TENSOR_BROADCAST_INCOMPATIBLE" };
$const: LinAlgCoreCode ERR_POLY_ZERO_DIVISOR             <- LinAlgCoreCode { code <- 9108u, error_id <- "E9108", symbol <- "ERR_POLY_ZERO_DIVISOR" };
$const: LinAlgCoreCode ERR_CROSS_PROD_INVALID_DIM        <- LinAlgCoreCode { code <- 9109u, error_id <- "E9109", symbol <- "ERR_CROSS_PROD_INVALID_DIM" };

# New symbolic members: enum slot E9110..E9199, absolute discriminants
@error_band("E9110..E9199")
$enum: ContainerAlgebraError : uint16 {
    ERR_VEC_ZERO_NORM = 9110,                   # normalize/project/angle on a zero vector
    ERR_MAT_ILL_CONDITIONED,                    # 9111  rcond < eps in $solve/$inv
    ERR_MAT_NOT_CONVERGED,                      # 9112  eigen/SVD iteration limit reached
    ERR_TENSOR_VIEW_OUT_OF_BOUNDS,              # 9113  slice/unfold outside the base extent
    ERR_TENSOR_RESHAPE_SIZE_MISMATCH,           # 9114  reshape/view element-count mismatch
    ERR_TENSOR_AXIS_OUT_OF_RANGE,               # 9115  axis index / permutation invalid
    ERR_TENSOR_DTYPE_UNSUPPORTED,               # 9116  dtype not supported by the operation/target
    ERR_POLY_DEGREE_OVERFLOW,                   # 9117  result degree exceeds static Deg
    ERR_POLY_ROOTS_NOT_CONVERGED,               # 9118  root iteration did not converge
    ERR_MAT_NOT_SYMMETRIC,                      # 9119  symmetric/Hermitian-only operation on an asymmetric matrix
    ERR_ARG_OUT_OF_DOMAIN,                      # 9120  invalid scalar argument (step 0, p 0, lo > hi)
    ERR_MAT_RANK_DEFICIENT                      # 9121  numerical rank below the required rank
}

# Umbrella error of every fallible operation in this document
$enum: AlgebraFailure {
    Core(LinAlgCoreCode),                       # E9101..E9109
    Ext(ContainerAlgebraError)                  # E9110..E9121
}
```

Fallible operations return `Result[T, AlgebraFailure]` (ASYNC ones return `$handle[Result[T, AlgebraFailure]]`); the compact examples in Sections 2-5 elide the `?` / `.unwrap()` for brevity, and statically-detectable violations (literal shapes) are reported at compile time instead of at run time.

| Error Code | Identifier | Stage | Description & Trigger Condition |
| :--- | :--- | :---: | :--- |
| `E9101` | `ERR_VEC_DIM_MISMATCH` | compile (static `N`) / run | Binary vector operations (`+`, `-`, `@*`, `*@`, `%*`) on vectors with unequal dimension lengths. |
| `E9102` | `ERR_MAT_NON_CONFORMABLE` | compile / run | Matrix multiplication `A @ B` when inner dimensions `C_A != R_B`. |
| `E9103` | `ERR_MAT_NON_SQUARE` | compile / run | Operations requiring square matrices (`$det`, `$inv`, `$trace`, `$eigval`, `$expm`, `**`) on non-square matrices. |
| `E9104` | `ERR_MAT_SINGULAR` | run | Exact inversion (`$inv(A)`) or linear solve on a matrix with a zero pivot (`det(A) = 0`). |
| `E9105` | `ERR_MAT_NON_POSITIVE_DEFINITE` | run | Cholesky decomposition (`decomp_cholesky()`) when the input is not symmetric positive-definite. |
| `E9106` | `ERR_TENSOR_RANK_MISMATCH` | compile / run | Tensor operations expecting a specific rank (e.g. batched `@` expecting rank >= 2), or a boolean mask whose shape does not match. |
| `E9107` | `ERR_TENSOR_BROADCAST_INCOMPATIBLE` | compile / run | Tensor shapes cannot be right-aligned and broadcast during `@*` or an `expand`. |
| `E9108` | `ERR_POLY_ZERO_DIVISOR` | run | Euclidean polynomial division (`/`, `%`, `divmod`, `/*`, `*/`) when the divisor is the zero polynomial. |
| `E9109` | `ERR_CROSS_PROD_INVALID_DIM` | compile / run | Vector cross product (`%*` or `$cross`) on vectors whose dimension is neither 3 nor 7. |
| `E9110` | `ERR_VEC_ZERO_NORM` | run | `.normalized()`, `.project_onto`, `.reject_from`, `.angle` with a zero-norm operand (norm below the smallest normal number). |
| `E9111` | `ERR_MAT_ILL_CONDITIONED` | run | `$solve`/`$inv` where the estimated reciprocal condition number `rcond < eps` (the diagnostic carries `rcond`). |
| `E9112` | `ERR_MAT_NOT_CONVERGED` | run | `$eigval`/`$eigvec`/`decomp_svd` exceeded the QR/Jacobi sweep limit (`30 * N` iterations by default). |
| `E9113` | `ERR_TENSOR_VIEW_OUT_OF_BOUNDS` | compile / run | Slice, `unfold` or view descriptor reaching outside the base storage. |
| `E9114` | `ERR_TENSOR_RESHAPE_SIZE_MISMATCH` | compile / run | `reshape`/`view` where the product of the new shape differs from `numel`, or a `view` of incompatible strides. |
| `E9115` | `ERR_TENSOR_AXIS_OUT_OF_RANGE` | compile / run | Axis index >= rank, repeated axis, or a non-permutation passed to `permute`; `unit_basis(k)` with `k >= N`. |
| `E9116` | `ERR_TENSOR_DTYPE_UNSUPPORTED` | compile / dispatch | Operation/dtype/target combination without a kernel (e.g. `$eigval` on integers). |
| `E9117` | `ERR_POLY_DEGREE_OVERFLOW` | compile / run | Result degree exceeds the static `Deg` of `$poly[T, Deg]`. |
| `E9118` | `ERR_POLY_ROOTS_NOT_CONVERGED` | run | `$roots` iteration limit reached without meeting the residual tolerance. |
| `E9119` | `ERR_MAT_NOT_SYMMETRIC` | run | Symmetric/Hermitian-only routine on a matrix with `||A - A^H||_F > tol * ||A||_F`. |
| `E9120` | `ERR_ARG_OUT_OF_DOMAIN` | compile / run | Scalar argument out of domain: `range` step 0, `norm_p` with `p = 0`, `clamp` with `lo > hi`. |
| `E9121` | `ERR_MAT_RANK_DEFICIENT` | run | A routine that requires full rank (orthonormalisation, triangular solve) meets numerical rank below the requirement. |

Related engine codes used here: `E9004` (`$diagconv` axis), `E9005` (`$einsum` parse), `E9006` (implicit host sync in accelerator streams), `E9007` (VRAM exhaustion). Bounds-check traps on element access use the memory-safety band (`E0401`).

---

# 9. COMPLETE END-TO-END CONCRETE PROGRAM

The following self-contained pure-Vetra program demonstrates the synergy of `$vec`, `$mat`, `$tensor`, `$poly`, eigensolvers, factorisations, and matrix functional calculus, with explicit error propagation:

```vetra
at $env:$path::$default <- "std.io.console"  get { "println" }

$fn:"verify_cayley_hamilton"(&$mat[f64, 3, 3] A) -> Result[bool, AlgebraFailure] {
    $var: $poly[f64] p_char <- $charpoly(A);                   # det(lambda I - A) = l^3 - 6 l^2 + 10 l - 4 for the matrix below
    $var: $mat[f64, 3, 3] z <- p_char(A);                       # Paterson-Stockmeyer, P(A)
    $var: f64 resid <- z.norm(fro) / A.norm(fro);
    $ret Ok(resid < 1e-12);
}

$fn:"main"() -> i32 {
    println("=== Vetra Vector, Matrix, Tensor & Polynomial Integration ===");

    # 1. Vector operations
    $var: $vec[f64, 3] u <- $vec[f64, 3][1.0, 2.0, 3.0];
    $var: $vec[f64, 3] v <- $vec[f64, 3][4.0, 5.0, 6.0];
    $var: f64 dot_prod <- u *@ v;                               # 32.0
    $var: $vec[f64, 3] cross_prod <- u %* v;                    # [-3.0, 6.0, -3.0]
    $var: $mat[f64, 3, 3] outer_prod <- u @@ v;
    println("u.v = {}, u x v = {}", dot_prod, cross_prod);

    # 2. Matrix operations & spectral resolution (tridiagonal 1-D Laplacian)
    $var: $mat[f64, 3, 3] A <- $mat[f64, 3, 3][
        [2.0, -1.0, 0.0],
        [-1.0, 2.0, -1.0],
        [0.0, -1.0, 2.0]
    ];
    $var: $vec[cmplx-f64, 3] eigenvals <- $eigval(A);           # 2 - sqrt(2), 2, 2 + sqrt(2)
    $var: f64 tr_A <- $trace(A);                                # 6.0
    $var: f64 det_A <- $det(A);                                 # 4.0
    println("trace = {}, det = {}", tr_A, det_A);

    # 3. Cayley-Hamilton verification: p(A) must be the zero matrix
    $var: bool ch_ok <- verify_cayley_hamilton(A).unwrap_or(false);
    println("Cayley-Hamilton holds: {}", ch_ok);

    # 4. Tensor operations & Einstein summation
    $var: $tensor[f32, [2, 3, 4]] T1 <- $tensor[f32, [2, 3, 4]]::ones();
    $var: $tensor[f32, [2, 4, 5]] T2 <- $tensor[f32, [2, 4, 5]]::ones();
    $var: $tensor[f32, [2, 3, 5]] T_batched <- T1 @ T2;         # every entry is 4.0
    $var: $tensor[f32, [2, 3, 5]] contracted <- $einsum("bij,bjk->bik", T1, T2);

    println("Computation successfully concluded with zero errors.");
    $ret 0;
}

$export: {
    $struct: { $state_linalg_uninitialized, $state_linalg_allocating, $state_linalg_computing, $state_linalg_decomposing, $state_linalg_spectral_solved, $state_linalg_faulted, $state_linalg_reclaimed },
    $enum:   { ContainerAlgebraError },
    $fn:     { verify_cayley_hamilton, main },
    $stmac:  { LinearAlgebraPipelineStateMachine }
}
```

Hand-checked values: for `A` above the characteristic polynomial is `lambda^3 - 6 lambda^2 + 10 lambda - 4` (trace 6, sum of principal 2x2 minors `3 + 4 + 3 = 10`, determinant 4), so `p(A) = A^3 - 6 A^2 + 10 A - 4 I = 0`; the eigenvalues are `2 - sqrt(2) = 0.5858`, `2`, `2 + sqrt(2) = 3.4142`; `u x v = (2*6 - 3*5, 3*4 - 1*6, 1*5 - 2*4) = (-3, 6, -3)`. `T1 @ T2` with all-ones inputs gives `4.0` in every output element (the contraction length is `4`).

---

# 10. CROSS-LANGUAGE COMPARISON, COMPLEXITY, OWNERSHIP, EDGE CASES & TESTING

## 10.1 Cross-Language Algebraic Container Comparison

| Concept | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1D vector | `$vec[T, N]` / `$vec[T]` | `T[N]` / `T*`, BLAS vectors | `std::valarray`, `Eigen::Vector`, `std::span` | `numpy.ndarray` (1D) | `nalgebra::SVector`/`DVector`, `ndarray::Array1` | `double[]`, EJML `DMatrixRMaj` (column), Commons Math `ArrayRealVector` |
| 2D matrix | `$mat[T, R, C]` / `$mat[T]` | `T[R][C]`, CBLAS / LAPACKE | `Eigen::Matrix`, `std::mdspan`, Armadillo | `numpy.ndarray` (2D), `scipy.sparse` | `nalgebra::Matrix`, `ndarray::Array2` | EJML `SimpleMatrix`, Commons Math `RealMatrix` |
| N-D tensor | `$tensor[T, [Dims...]]` | manual strides | `xtensor`, `Eigen::Tensor`, `std::mdspan` | `torch.Tensor`, `numpy`, `jax.Array` | `ndarray::ArrayD`, `burn`, `candle` | ND4J, DJL `NDArray` |
| Polynomial | `$poly[T, Deg]` / `$poly[T]` | manual array | `boost::math::tools::polynomial` | `numpy.polynomial`, `sympy.Poly` | `polynomial` / `poly` crates | Apache Commons Math `PolynomialFunction` |
| Matrix multiply | `@` / `$matmul` | `cblas_?gemm` | `A * B` (Eigen), `std::linalg::matrix_product` (C++26) | `@`, `np.matmul` | `.dot()`, `a * b` (nalgebra) | `.mult()`, `multiply` |
| Elementwise product | `@*` / `$elemul` | loop | `.cwiseProduct`, `array * array` | `*` | `component_mul`, `*` (ndarray) | `elementMult` |
| Dot / inner product | `*@` / `$dotprod` | `cblas_?dot` | `.dot()` | `np.dot`, `np.vdot` | `.dot()` | `dotProduct` |
| Kronecker / outer | `@@` / `$tprod` | manual | `kroneckerProduct` (Eigen unsupported) | `np.kron`, `np.outer` | `kronecker` | `kron` (EJML) |
| Einstein sum | `$einsum("...", ...)` | manual loops | `Eigen::Tensor::contract`, `xt::einsum` | `np.einsum` / `torch.einsum` | `einsum` crates | manual |
| Cumulative scan | `+++`, `---` | loop | `std::inclusive_scan`, `partial_sum` | `np.cumsum`, `np.diff` | `scan` iterator | `Arrays.parallelPrefix` |
| Strided view | `t[...]`, `.permute` | pointer arithmetic | `Eigen::Map<Stride>`, `mdspan` | `as_strided`, slicing | `ArrayView` | none (copy) |
| Memory tiers / devices | `$vmem` six tiers, `.to_tier` | manual | CUDA/HIP manual, SYCL | `tensor.to(device)` | `burn` backends | none |
| Error model | `Result[T, AlgebraFailure]` | `info` return code | exceptions / assertions | `LinAlgError`, `ValueError` | `Option`/`Result`, panics | `SingularMatrixException`, `IllegalArgumentException` |

## 10.2 Operation Complexity, Ownership, Thread-Safety & Execution Class

| Operation | Time complexity | Space / Allocation | Ownership & Thread-Safety | Execution class |
| :--- | :--- | :--- | :--- | :--- |
| `$vec` `+`, `-`, `@*`, `*@`, `+++` | `O(N)` SIMD | New `$vec` or scalar (`*@` = `O(1)` extra) | Immutable `&` inputs; `Send`+`Sync` for read views | inline (small) / ASYNC (large, device) |
| `$mat` `A @ B` (`M x K @ K x N`) | `O(MKN)` tiled, `2MKN` flops | New `$mat[T, M, N]` in `$vmem` | Read-only borrows of `A`, `B`; accelerator stream-safe | ASYNC |
| `decomp_lu` / `qr` / `svd` / `$inv` / `$eigval` | `O(N^3)` | Output factor matrices / vectors | Allocates factor buffers; pure functional | ASYNC |
| `$solve` (after factorisation) | `O(N^2)` per right-hand side | solution only | pure | inline / ASYNC |
| `$diagconv(v)` | `O(1)` | **0 bytes** (virtual strided view) | Borrows `v`; lifetime tied to `v` | inline |
| `$tensor` slicing / permute / expand | `O(rank)` | **0 bytes** (zero-copy view) | Borrow-checked against mutation of `T` | inline |
| `$tensor` `reshape` (non-contiguous) | `O(numel)` | one copy | new owner | ASYNC |
| `$einsum` (planned) | planner `O(3^k)`/`O(k^3)` + contraction FLOPs | intermediates bounded by plan cap | pure; plan cached per shape | ASYNC |
| `$poly` `*` (degree `N`) | `O(N^2)` / `O(N^1.585)` / `O(N log N)` | `O(N)` coefficients | Value/owned; FFT scratchpad in `$tier0_cache` | inline / ASYNC (large) |
| `$poly` `/`, `%` (`n`, `m`) | `O((n-m+1) m)` | `O(n)` | value | inline |
| `$roots` | `O(n^3)` (companion QR) | `O(n^2)` | pure | ASYNC |
| `to_tier` | `O(bytes)` DMA | destination buffer | source pinned until the `$handle` completes | ASYNC |

No operation in this document is a SYNC-GATE; the only gates on this path belong to the engine (Ring-0 `__pipeline__` slot commit, capability/ECC traps).

## 10.3 Edge Cases & Diagnostic Guarantees

1. **0-D Scalar Tensor**: `$tensor[T, []]` has rank 0 and 1 element; broadcasting aligns trailing dimensions with `1`; a rank-0 operand broadcasts against every shape.
2. **Empty containers**: `$vec[T]` of length 0 is valid (`.sum()` = 0, `.prod()` = 1, `.min()`/`.max()`/`.argmax()` -> `ERR_ARG_OUT_OF_DOMAIN`, `.norm()` = 0, `.normalized()` -> `E9110`); `$mat[T]` with a zero extent is valid and `A @ B` with `K = 0` yields the `M x N` zero matrix; `$tensor` with any zero extent has `numel = 0` and never touches storage.
3. **Singular & near-singular matrices**: `$inv(A)` raises `E9104` on an exact zero pivot and `E9111` when `rcond < eps`; use `$pinv(A)` for rank-deficient least-squares solutions (it never fails on rank).
4. **Cross product dimension**: `%*` / `$cross` is defined strictly for R^3 and R^7 (`E9109` otherwise).
5. **Complex inner product**: for `cmplx-*` vectors `u *@ v` conjugates the first operand (`sum conj(u_i) v_i`) to preserve positive-definiteness of `||u||_2^2 = u *@ u`.
6. **NaN / Inf**: elementwise operations follow IEEE-754 and propagate `nan`/`inf`; factorisations check for non-finite input first and fail with `E9112`-class `ERR_MAT_NOT_CONVERGED` rather than looping; `.argmax()` treats `nan` as the maximum (first index).
7. **Leading zero coefficients in `$poly`**: trailing high-degree zeros are trimmed during degree normalisation (`deg(0)` = `-inf`, empty coefficient vector); division by it is `E9108`.
8. **Aliasing**: `A <- A @ B` is legal (the engine writes into a temporary and swaps); BLAS-style in-place `C += A @ B` is `C.gemm_acc(A, B)`; a view overlapping the destination of a write is a borrow error, not undefined behaviour.
9. **Integer containers**: `$vec[i32]`/`$mat[i64]` arithmetic wraps per the scalar rule in `$release` and traps in `$debug`; `$inv`/`$eigval` on integer matrices are `E9116` (convert with `.cast[f64]()` first); `$det` over integers is exact via the Bareiss fraction-free algorithm.
10. **Determinism**: reductions use a fixed pairwise tree (Section 2.3); `$einsum` plans are deterministic given shapes; accelerator kernels that are not bit-reproducible (atomics-based reductions) are excluded under the `realtime` build profile (deterministic execution).

## 10.4 Platform, Performance & Testing Guidance

- **Hardware dispatch**: `$mat` and `$tensor` contractions lower to NVIDIA Tensor Cores / AMD MFMA / Intel AMX / ARM SME when `@target_tile("tensorcore")` is active or the cost model prefers it (Section 4.3 table), and to AVX-512 / SVE2 / NEON FMA on CPU.
- **Peak-relative targets** (single x86-64 AVX-512 core at 2.5 GHz with two FMA ports: `2 * 2 * 16 * 2.5e9 = 160 GFLOP/s` `f32`): `A @ B` for `N >= 512` should reach >= 85% of peak; `$vec` `*@` is memory-bound (`2 FLOP / 8 B` for `f32` -> bandwidth-limited at ~`25 GFLOP/s` on 100 GB/s DRAM).
- **Testing**: verify algebraic identities (`A @ A^-1 ~ I` to `kappa * eps`, Cayley-Hamilton `p_A(A) ~ 0`, `(p / q) * q + (p % q) == p`, `(A @ B)^T == B^T @ A^T`, `u *@ (v %* w) == w *@ (u %* v)`), view invariants (`permute` twice with inverse = identity, `reshape` round trip), `$diagconv` `Delta bytes = 0`, and every `E9101`-`E9121` error path.

```vetra
$test: "algebraic_identities_property_check" {
    for (trial in 0..200) {
        $var: $mat[f64, 4, 4] A <- $mat[f64, 4, 4]::randn(seed: trial);
        $var: $mat[f64, 4, 4] B <- $mat[f64, 4, 4]::randn(seed: trial + 1000);
        $var: $mat[f64, 4, 4] lhs <- (A @ B).T;
        $var: $mat[f64, 4, 4] rhs <- B.T @ A.T;
        assert_true((lhs - rhs).norm(fro) < 1e-12 * (1.0 + lhs.norm(fro)));
        $var: Result[$mat[f64, 4, 4], AlgebraFailure] inv <- $inv(A);
        if (inv.is_ok()) {
            $var: f64 resid <- (A @ inv.unwrap() - $mat[f64, 4, 4]::eye()).norm(fro);
            assert_true(resid < 1e-9 * A.cond(2));            # error bound kappa * eps
        }
    }
}

$test: "error_paths" {
    $var: $mat[f64] M <- $mat[f64]::zeros_shape(3, 4);
    assert_eq($det(M).unwrap_err(), AlgebraFailure::Core(ERR_MAT_NON_SQUARE));
    assert_eq($inv($mat[f64, 2, 2]::zeros()).unwrap_err(), AlgebraFailure::Core(ERR_MAT_SINGULAR));
    assert_eq($vec[f64]::range(0.0, 1.0, 0.0).unwrap_err(), AlgebraFailure::Ext(ContainerAlgebraError::ERR_ARG_OUT_OF_DOMAIN));
}

$bench: "gemm_f32_1024"(iterations: 20, warmup: 3) {
    $var: $mat[f32] A <- $mat[f32]::randn_shape(1024, 1024, seed: 1);
    $var: $mat[f32] B <- $mat[f32]::randn_shape(1024, 1024, seed: 2);
    for (i in 0..iterations) { $var: $mat[f32] C <- A @ B; }
    # report 2 * 1024^3 = 2.147e9 FLOP per iteration; compare against the machine peak above
}
```

> **PENDING CONVENTION (R2-A2-21)**: the test helpers `randn(seed: n)`, `randn_shape`, `zeros_shape`, `gemm_acc`, `.cast[f64]()`, `.is_ok()`/`.unwrap_err()` on `Result` are proposed library/profile surface, not conventions.

## 10.5 Cross-Links
- Tensor Engine lowering: [`tensor-engine.md`](../engines/tensor-engine.md)
- Linear algebra stdlib: [`std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md), [`std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md), [`std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md), [`std-linalg-decompositions-solvers-library.md`](../std/math/std-linalg-decompositions-solvers-library.md)
- Matrix/tensor package (sparse, GPU): [`std-matrix-tensor-library.md`](../std/math/std-matrix-tensor-library.md)
- FFT / NTT used by polynomial multiplication: [`std-transforms-library.md`](../std/math/std-transforms-library.md)
- Differential-equation and state-space consumers: [`state-machines.md`](state-machines.md)
- Diagnostic catalog and `@error_band`: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype layout.** `$cmplx`, `$byte`, `$frac`, `$decimal`, `$str` and `$stack` are specified by [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md) and [`stack-container-and-operations.md`](stack-container-and-operations.md); summary of layout and dynamic allocation rules (empty never allocates, geometric growth, owned vs borrowed, `$vmem` elastic and SoA storage) in `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9. Where this file omits or differs, those files win until the owner decides.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
