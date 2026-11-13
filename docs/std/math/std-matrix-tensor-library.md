# STANDARD MATRIX, LINEAR ALGEBRA, TENSOR & POLYNOMIAL PACKAGE ($std::linalg / $std::numpy / $std::torch / pkg: std-linalg)

- **NOTE**: This specification defines the **`std-linalg` (`$std::linalg`, aliased as `$std::numpy` for N-D arrays and `$std::torch` for matrix & tensor core/device/storage/autograd parity) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.linalg" get .`, and aliased automatically inside [`$std::advmath`](std-advanced-math-library.md) as `$std::advmath::linalg`, `$std::advmath::tensors`, and `$std::advmath::poly`).
- **NOTE**: **`std-linalg`** is structured as a modular **5-file Standard Library Package Collection** providing complete **Python NumPy & SciPy (`numpy`, `numpy.linalg`, `numpy.polynomial`, `numpy.random`, `numpy.ma`, `numpy.strings`, `scipy.linalg`, `scipy.linalg.interpolative`, `scipy.sparse`, `scipy.sparse.linalg`, `scipy.sparse.csgraph`, `scipy.ndimage`)** plus **PyTorch Matrix & Tensor (`torch.Tensor`, `Storage`/`UntypedStorage`, `device`/`layout`/`memory_format`, accelerator streams/events, mathematical tensor autograd/`Function`/`jacobian`/`hessian`/`vjp`/`jvp`/`vmap`, `torch.linalg`, `torch.sparse`, and specialized nested/masked/named/quantized tensor layouts — strictly scoped to matrix and tensor algebra without `nn.Module` or neural network layers)** parity alongside Vetra's hardware-native `$vmem`, `AVX-512`/`AMX`/`SVE2`, and GPU `WMMA` tensor cores. Companion SciPy modules (`scipy.spatial`, `scipy.cluster`, `scipy.interpolate`, `scipy.optimize`, `scipy.odr`, `scipy.integrate`, `scipy.differentiate`, `scipy.special`, `scipy.stats`, `scipy.fft`, `scipy.signal`, `scipy.constants`) live in the tightly coupled [`$std::advmath`](std-advanced-math-library.md), [`$std::transforms`](std-transforms-library.md), [`$std::signals`](std-signals-library.md), and [`$std::science`](../science/std-science-library.md) standard packages. For labeled tabular `DataFrame`/`Series` operations backed by `$std::linalg` matrices & tensors (`to_matrix`, `to_tensor`, `DataFrame.from_matrix`), see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: host-side matrix/tensor arithmetic is pure computation (**COMPUTE**, no `$handle`). Everything that touches a device queue, a file or a pinned/shared mapping is **ASYNC**: it returns a `$handle[...]` that completes through `$intr`/`$intr_cycle`; the plain-named methods that appear to block (`cpu`, `cuda`, `to`, `item`, `to_numpy` of a device tensor, `synchronize`, `tofile`, `from_file`) are the `$await` of their `*_async` twin on the calling `$routine` (the routine suspends, the worker thread never blocks). Nothing in this package is a SYNC-GATE. The full table is 9.3.

## Table of Contents

1. Package Manifest (`$pkg`), Member Collection & `$default` Registration (1.1 layout, 1.2 manifest)
2. Shared Storage Layouts, Pivoting & Condition Diagnostics
3. Package Solver State Machine (`$stmac`) & Unified `$export`
4. NumPy Core `NDArray`, DTypes, `UFunc`, Masked Arrays, `memmap`, `random.Generator` (4.1 NDArray, 4.2 UFunc, 4.3 masked/memmap/random, 4.4 dtype promotion & casting, 4.5 broadcasting, strides & views, 4.6 `ErrState` defaults)
5. End-to-End Worked Examples (5.1-5.4, 5.5 mixed-precision refinement)
6. Hardware Acceleration Backends, Mixed-Precision Iterative Refinement & Batched Dispatch (6.1, 6.2 refinement algorithm)
7. Unified `std-linalg` Coordinator Pipeline (`$stmac`)
8. PyTorch Tensor Core, Storage, Devices, Streams & Math Autograd (8.1 devices/dtypes, 8.2 tensor/create/streams, 8.3 autograd, 8.4 torch type promotion, 8.5 VJP rules)
9. Errors, Edge Cases, Ownership, Execution Classes, Determinism, Tests & Migration (9.1 errors, 9.2 ownership, 9.3 execution classes, 9.4 tests/benches, 9.5 migration table, 9.6 not provided)

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-linalg Package ($default Scope -> AVX-512/SVE2, AMX/SME Matrix Units, cuBLAS/rocBLAS, $vmem, $pl)   |
|                                                                                                          |
|  [std-matrix-tensor-library.md]               Umbrella $pkg: "std-linalg", $stmac FSM, $export, Examples |
|   ├── std-linalg-vectors-matrices-library.md        ::vectors, ::matrices (Slice/Index/Arith/Kron/Expm)  |
|   ├── std-linalg-decompositions-solvers-library.md  ::decompositions, ::systems (Gauss-Jordan/SVD/Eig)   |
|   ├── std-linalg-tensors-library.md                 ::tensors (Rank-N Arith/Inv/Einsum/t-Prod/CP/HOSVD)  |
|   └── std-linalg-polynomials-library.md             ::poly (Ortho Bases/FFT Mul/Divmod/XGCD/Groebner)    |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-linalg`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) | Package Umbrella (`$std::linalg`) | `$pkg` manifest, `StorageLayout`, `SparseFormat`, `PivotStrategy`, `MatrixCondReport`, `$stmac: linalg_tensor_pipeline_fsm`, unified `$export`, 4 end-to-end worked examples |
| **2** | [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) | `vectors`, `matrices` | Vector norms, `dot_product`, `cross_product` (3D/7D/2D wedge), triple products, `inner_product_metric`, `outer_product`, Gram–Schmidt/Householder/Givens; Matrix creations (`toeplitz`, `vandermonde`, `hilbert`, `CSR`/`CSC`/`COO`), indexing/slicing/masks/`ViewMut`, `add`/`sub`/`mul`/`inv`/`div`/`pinv`, Kronecker/Khatri–Rao, `expm`/`logm`/`sqrtm`, Sylvester/Lyapunov |
| **3** | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) | `decompositions`, `systems` | Gaussian (`NoPivot`/`Partial`/`Complete`/`Rook`), **Gauss–Jordan `RREF`**, `REF`, Four Subspaces, `thomas_tdma`, sparse iterative (`CG`/`PCG`/`GMRES`/`BiCGSTAB`/`MINRES`/`LSQR`); `lu`, `cholesky`, `ldlt_bunch_kaufman`, `qr`/`lq`/`rq`, `hessenberg`, `schur`, `qz_generalized`, `eig`/`eigh`/`eigs`/`JCF`, `svd`/`rsvd`/`gsvd`, **Moore–Penrose `pinv`**, `jacobian_matrix`/`hessian_matrix`, Polar & $SO(3)/SE(3)$ transformations/compositions |
| **4** | [`std-linalg-tensors-library.md`](std-linalg-tensors-library.md) | `tensors` | Arbitrary-rank `Tensor[T, R]` & `DynTensor[T]` (Dense/Sparse `COO`/`CSF`), slicing/broadcasting/mode-$n$ unfolding, elementwise `add`/`sub`/`mul`/`div`/`pow`, `matmul`/`tensordot`/`einsum` optimal contraction path, outer/Kronecker/Khatri–Rao/Face-Splitting/`wedge_product`/Hodge $\star$, **`tensor_inv` / `tensor_solve` / `tensor_pinv` / Kilmer–Martin `t_product`**, metric index contractions, Cayley hyperdeterminant, **`cp_parafac`**, **`tucker_hosvd`**, **`tensor_train_svd`**, $Z$/$H$-eigenvalues |
| **5** | [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) | `poly` | Univariate `Poly[T]` & Multivariate `MultiPoly[T]` (Power, Chebyshev $T_n$, Legendre $P_n$, Hermite $H_n$, Laguerre $L_n$, Bernstein, Newton bases), `add`/`sub`/`mul` (Karatsuba/FFT/`NTT`)/`divmod`/`pow`/compose/`polyval_matrix`, `deriv`/`integ`, **`gcd`/`lcm`/`xgcd`**, Sylvester **`resultant`/`discriminant`**, Yun square-free, **`partial_fractions`**, `PolyRational`, `polyfit`, roots bridge, **`groebner_basis`**, **`characteristic_poly`/`minimal_poly`** |

## 1.2 Declarative `$pkg` Manifest & Prelude Registration
```vetra
$pkg: {
    $name: "std-linalg",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language & Scientific Computing Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-linalg-vectors-matrices-library.md",
            "std-linalg-decompositions-solvers-library.md",
            "std-linalg-tensors-library.md",
            "std-linalg-polynomials-library.md"
        ]
    },

    $dependencies: {
        "std-math":       "$default",
        "std-numerics":   "$default",
        "std-simd":       "$default",
        "std-transforms": "$default",
        "std-advmath":    "$default",
        "std-science":    "$default"
    },

    $features: {
        "default":   ["vectors", "matrices", "decompositions", "systems", "tensors", "poly"],
        "gpu_accel": ["$tier1_vram", "tensor_cores_amx_wmma", "sparse_cusparse_hipsparse"]
    }
}

# Importing whole package or any member sub-library:
at $env:$path::$default <- "std.linalg" get .
at $env:$path::$default <- "std.linalg.vectors" get { "Vec", "dot_product", "cross_product", "inner_product_metric", "outer_product" }
at $env:$path::$default <- "std.linalg.matrices" get { "Mat", "MatViewMut", "toeplitz", "vandermonde", "expm" }
at $env:$path::$default <- "std.linalg.decompositions" get { "SvdResult", "EigenResult", "gauss_jordan_rref", "svd", "pinv_moore_penrose" }
at $env:$path::$default <- "std.linalg.tensors" get { "Tensor", "einsum", "tensordot", "tensor_inv", "tucker_hosvd" }
at $env:$path::$default <- "std.linalg.poly" get { "Poly", "MultiPoly", "PolyBasis", "xgcd", "groebner_basis" }
```

---

# 2. SHARED STORAGE LAYOUTS, PIVOTING & CONDITION DIAGNOSTICS

```vetra
$enum: StorageLayout { RowMajorC, ColMajorFortran, StridedArbitrary }
$enum: SparseFormat  { Dense, CSR, CSC, COO, BSRBlock, DiagonalBand, SymmetricPacked }
$enum: PivotStrategy { NoPivot, PartialRowPivot, CompleteFullPivot, RookPivot }
$enum: NormKind      { L1MaxColSum, L2Spectral, InfMaxRowSum, Frobenius, NuclearTraceNorm }

$struct: MatrixCondReport {
    u64 rows;
    u64 cols;
    u64 rank;
    u64 nullity;
    float64 determinant;
    float64 trace_val;
    float64 condition_number_2;
    bool is_symmetric_or_hermitian;
    bool is_positive_definite;
    bool is_singular;
}
```

---

# 3. PACKAGE SOLVER STATE MACHINE (`$stmac`) & UNIFIED `$export`

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_la_alloc_view      { u64 rows_or_rank; u64 total_elems; StorageLayout layout; SparseFormat fmt; }
$struct: $state_la_elim_factor     { PivotStrategy pivot; u64 pivot_count; float64 growth_factor; bool singular; }
$struct: $state_la_svd_eigen       { u32 krylov_or_sweep; float64 offdiag_norm; float64 sigma_min; float64 sigma_max; }
$struct: $state_la_tensor_contract { u32 contracted_axes; u64 optimal_flops; bool using_vram_wmma; }
$struct: $state_la_poly_algebra    { u32 deg_p; u32 deg_q; bool using_fft_ntt_mul; }
$struct: $state_la_iter_refine     { u32 refine_steps; float64 backward_err; float64 residual_norm; }
$struct: $state_la_ready_output    { float64 cond_est; bool precision_certified; }
$struct: $state_la_singular_fault  { u32 err_code; bool switched_to_pinv; $string diag; }

$stmac: ($name <- "linalg_tensor_pipeline_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_la_alloc_view, $struct:$state_la_elim_factor,
        $struct:$state_la_svd_eigen, $struct:$state_la_tensor_contract,
        $struct:$state_la_poly_algebra, $struct:$state_la_iter_refine,
        $struct:$state_la_ready_output, $struct:$state_la_singular_fault
    ];
    $init: $struct:$state_la_alloc_view;
    $transition: (from: $state_la_alloc_view,      to: $state_la_elim_factor,     on: clock,   if: $state_la_alloc_view.total_elems > 0u);
    $transition: (from: $state_la_alloc_view,      to: $state_la_tensor_contract, on: trigger);
    $transition: (from: $state_la_alloc_view,      to: $state_la_poly_algebra,    on: trigger);
    $transition: (from: $state_la_elim_factor,     to: $state_la_svd_eigen,       on: clock,   if: $state_la_elim_factor.singular === true);
    $transition: (from: $state_la_elim_factor,     to: $state_la_iter_refine,     on: clock,   if: $state_la_elim_factor.singular === false);
    $transition: (from: $state_la_svd_eigen,       to: $state_la_ready_output,    on: clock,   if: $state_la_svd_eigen.offdiag_norm <= 1e-12);
    $transition: (from: $state_la_tensor_contract, to: $state_la_ready_output,    on: clock);
    $transition: (from: $state_la_poly_algebra,    to: $state_la_ready_output,    on: clock);
    $transition: (from: $state_la_iter_refine,     to: $state_la_ready_output,    on: clock,   if: $state_la_iter_refine.residual_norm <= 1e-12);
    $transition: (from: *,                         to: $state_la_singular_fault,  on: fault);
    $transition: (from: $state_la_singular_fault,  to: $state_la_svd_eigen,       on: reset);
}

$export: {
    StorageLayout, SparseFormat, PivotStrategy, NormKind,
    NdDType, NdArrayFlags, FlatIter, FloatInfo, IntInfo, ErrMode, ErrState,
    NDArray, UFunc, MaskedArray, MemMapArray, SeedSequence, BitGenerator, RandomGenerator,
    DeviceType, TensorDevice, TensorLayout, MemoryFormat, TensorDType, TensorSize, MatmulPrecision,
    UntypedStorage, TypedStorage, TorchTensor, TorchCreate, DLPackCapsule,
    AcceleratorStream, AcceleratorEvent, AcceleratorMemPool,
    AutogradContext, TensorFunction, NoGradGuard, EnableGradGuard, InferenceModeGuard, AnomalyDetectionMode, TensorAutograd,
    MatrixCondReport, linalg_tensor_pipeline_fsm, $std::linalg::vectors, $std::linalg::matrices,
    $std::linalg::sparse, $std::linalg::csgraph, $std::linalg::decompositions, $std::linalg::systems,
    $std::linalg::interpolative, $std::linalg::sparse_linalg, $std::linalg::torch_linalg,
    $std::linalg::tensors, $std::linalg::torch_tensor_ops, $std::linalg::ndimage, $std::linalg::poly,
    $std::linalg::torch, $std::linalg::torch_autograd, $std::linalg::ma, $std::linalg::random, $std::linalg::strings, $std::linalg::io,
    LinalgHardwareBackend, MixedPrecisionGemmConfig, BatchedLinalgDispatcher, LinalgPackageError, IterativeRefinementReport,
    ErrStateGuard, torch_promote_types, broadcast_shape, seterr_scoped,
    $state_linalg_pkg_idle, $state_linalg_pkg_backend_probed, $state_linalg_pkg_workspace_pinned, $state_linalg_pkg_batched_executing,
    $state_linalg_pkg_iterative_refining, $state_linalg_pkg_verified_complete, $state_linalg_pkg_nan_or_oom_fault, LinalgPackageCoordinatorStateMachine,
    dispatch_mixed_precision_gemm
};
```

---

# 4. NUMPY CORE `NDArray`, DTYPES, `UFunc`, MASKED ARRAYS, `memmap`, VECTOR STRINGS & `random.Generator` (`$std::numpy` / `$std::linalg`)

## 4.1 Core `NDArray`, DType Introspection (`finfo`/`iinfo`) & IEEE-754 Error State

```vetra
$enum: NdDType : uint8 {
    Bool = 0, Int8 = 1, Int16 = 2, Int32 = 3, Int64 = 4,
    UInt8 = 5, UInt16 = 6, UInt32 = 7, UInt64 = 8,
    Float16 = 9, BFloat16 = 10, Float32 = 11, Float64 = 12, Float128 = 13,
    Complex64 = 14, Complex128 = 15, Complex256 = 16,
    Bytes = 17, StrUtf8 = 18, StringDType = 19, DateTime64WallClock = 20, TimeDelta64 = 21,
    StructuredVoid = 22, ObjectRef = 23
}

@error_band("E13710..E13729", discr: "external")
$enum: ErrMode : uint8 { Ignore = 0, Warn = 1, Raise = 2, Call = 3, Print = 4, Log = 5 }

$struct: FloatInfo {
    uint16 bits; float64 eps; float64 epsneg; float64 max; float64 min;
    float64 tiny; float64 smallest_subnormal; int32 minexp; int32 maxexp; int32 negep; int32 nmant;
    $fn:"for_dtype"(NdDType dt) -> Result[FloatInfo, LinalgPackageError];
}

$struct: IntInfo {
    uint16 bits; int128 min; int128 max; NdDType dtype;
    $fn:"for_dtype"(NdDType dt) -> Result[IntInfo, LinalgPackageError];
}

$struct: ErrState {
    ErrMode divide; ErrMode over; ErrMode under; ErrMode invalid;
    $fn:"seterr"(Option[ErrMode] all, Option[ErrMode] divide, Option[ErrMode] over, Option[ErrMode] under, Option[ErrMode] invalid) -> ErrState;
    $fn:"geterr"() -> ErrState;
}

$struct: NdArrayFlags {
    bool c_contiguous; bool f_contiguous; bool owndata; bool writeable; bool aligned; bool writebackifcopy;
}

$cls: ($name <- "FlatIter[T]") {
    $attr: base: &NDArray[T]; $attr: coords: $arr[usize]; $attr: index: usize;
    $mtd: "copy"($self_ref) -> NDArray[T];
}

$cls: ($name <- "NDArray[T]") { # Exact NumPy ndarray protocol alias over Tensor / $vmem strided view
    $attr: dtype: NdDType; $attr: shape: $arr[usize]; $attr: strides: $arr[i64];
    $attr: ndim: usize; $attr: size: usize; $attr: itemsize: usize; $attr: nbytes: usize;
    $attr: data: $ptr[u8]; $attr: flags: NdArrayFlags; $attr: flat: FlatIter[T];
    $attr: T: NDArray[T]; $attr: mT: NDArray[T]; # transpose & batched last-2-axes matrix transpose
    $attr: real: NDArray[float64]; $attr: imag: NDArray[float64];

    $mtd: "item"($self_ref, &$arr[i64] args) -> T;
    $mtd: "itemset"($mut self, &$arr[i64] args, T val) -> void;
    $mtd: "tolist"($self_ref) -> DynamicList;
    $mtd: "tobytes"($self_ref, str order <- "C") -> $arr[u8];
    $mtd: "tofile"($self_ref, str path, str sep <- "", str format <- "%s") -> Result[void, LinalgPackageError];
    $mtd: "dump"($self_ref, str path) -> Result[void, LinalgPackageError];
    $mtd: "astype"($self_ref, NdDType new_dtype, str casting <- "unsafe", bool copy <- true) -> NDArray[Any];
    $mtd: "byteswap"($self_ref, bool inplace <- false) -> NDArray[T];
    $mtd: "copy"($self_ref, str order <- "K") -> NDArray[T];
    $mtd: "view"($self_ref, Option[NdDType] dtype <- None) -> NDArray[Any];
    $mtd: "getfield"($self_ref, NdDType dtype, usize offset <- 0u) -> NDArray[Any];
    $mtd: "setflags"($mut self, Option[bool] write, Option[bool] align) -> void;
    $mtd: "fill"($mut self, T value) -> void;
    $mtd: "reshape"($self_ref, &$arr[i64] shape, str order <- "C") -> NDArray[T];
    $mtd: "resize"($mut self, &$arr[usize] new_shape, bool refcheck <- true) -> void;
    $mtd: "transpose"($self_ref, Option[const &$arr[usize]] axes) -> NDArray[T];
    $mtd: "swapaxes"($self_ref, i32 axis1, i32 axis2) -> NDArray[T];
    $mtd: "flatten"($self_ref, str order <- "C") -> NDArray[T];
    $mtd: "ravel"($self_ref, str order <- "C") -> NDArray[T];
    $mtd: "squeeze"($self_ref, Option[const &$arr[i32]] axis) -> NDArray[T];
    $mtd: "take"($self_ref, const &NDArray[i64] indices, Option[i32] axis, str mode <- "raise") -> NDArray[T];
    $mtd: "put"($mut self, const &NDArray[i64] ind, const &NDArray[T] v, str mode <- "raise") -> void;
    $mtd: "repeat"($self_ref, const &$arr[usize] repeats, Option[i32] axis) -> NDArray[T];
    $mtd: "choose"($self_ref, const &$arr[NDArray[T]] choices, str mode <- "raise") -> NDArray[T];
    $mtd: "sort"($mut self, i32 axis <- -1, str kind <- "quicksort") -> void;
    $mtd: "argsort"($self_ref, i32 axis <- -1, str kind <- "quicksort") -> NDArray[i64];
    $mtd: "partition"($mut self, usize kth, i32 axis <- -1, str kind <- "introselect") -> void;
    $mtd: "argpartition"($self_ref, usize kth, i32 axis <- -1) -> NDArray[i64];
    $mtd: "searchsorted"($self_ref, const &NDArray[T] v, str side <- "left") -> NDArray[i64];
    $mtd: "nonzero"($self_ref) -> $arr[NDArray[i64]];
    $mtd: "compress"($self_ref, const &NDArray[bool] condition, Option[i32] axis) -> NDArray[T];
    $mtd: "diagonal"($self_ref, i64 offset <- 0, i32 axis1 <- 0, i32 axis2 <- 1) -> NDArray[T];
    $mtd: "max"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[T];
    $mtd: "argmax"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[i64];
    $mtd: "min"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[T];
    $mtd: "argmin"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[i64];
    $mtd: "ptp"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[T];
    $mtd: "clip"($self_ref, Option[T] a_min, Option[T] a_max) -> NDArray[T];
    $mtd: "conj"($self_ref) -> NDArray[T];
    $mtd: "round"($self_ref, i32 decimals <- 0) -> NDArray[T];
    $mtd: "trace"($self_ref, i64 offset <- 0, i32 axis1 <- 0, i32 axis2 <- 1) -> NDArray[T];
    $mtd: "sum"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[T];
    $mtd: "cumsum"($self_ref, Option[i32] axis) -> NDArray[T];
    $mtd: "mean"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[float64];
    $mtd: "var"($self_ref, Option[i32] axis, usize ddof <- 0u, bool keepdims <- false) -> NDArray[float64];
    $mtd: "std"($self_ref, Option[i32] axis, usize ddof <- 0u, bool keepdims <- false) -> NDArray[float64];
    $mtd: "prod"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[T];
    $mtd: "cumprod"($self_ref, Option[i32] axis) -> NDArray[T];
    $mtd: "all"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[bool];
    $mtd: "any"($self_ref, Option[i32] axis, bool keepdims <- false) -> NDArray[bool];
    $mtd: "dot"($self_ref, const &NDArray[T] b) -> NDArray[T];
}

# NumPy Type Promotion & Casting Functions
$fn:"can_cast"(NdDType from_dt, NdDType to_dt, str casting <- "safe") -> bool;
$fn:"promote_types"(NdDType type1, NdDType type2) -> NdDType;
$fn:"result_type"(const &$arr[NdDType] dtypes) -> NdDType;
$fn:"common_type"(const &$arr[NDArray[Any]] arrays) -> NdDType;
$fn:"min_scalar_type"(ScalarValue val) -> NdDType;
$fn:"issubdtype"(NdDType arg1, NdDType arg2) -> bool;
```

## 4.2 Universal Functions (`UFunc`), Scalar/Vector Math, Windows & Functional Helpers

```vetra
$trait: UFunc {
    $fn:"nin"(&self) -> uint8;     $fn:"nout"(&self) -> uint8;
    $fn:"nargs"(&self) -> uint8;   $fn:"ntypes"(&self) -> usize;
    $fn:"identity"(&self) -> Option[ScalarValue];
    $fn:"signature"(&self) -> Option[str];
    $fn:"call"(&self, const &$arr[NDArray[Any]] inputs, Option[&mut NDArray[Any]] out, Option[&NDArray[bool]] where) -> NDArray[Any];
    $fn:"reduce"(&self, const &NDArray[Any] a, Option[i32] axis, Option[NdDType] dtype, bool keepdims, Option[ScalarValue] initial) -> NDArray[Any];
    $fn:"accumulate"(&self, const &NDArray[Any] a, i32 axis, Option[NdDType] dtype) -> NDArray[Any];
    $fn:"reduceat"(&self, const &NDArray[Any] a, const &$arr[i64] indices, i32 axis) -> NDArray[Any];
    $fn:"outer"(&self, const &NDArray[Any] A, const &NDArray[Any] B) -> NDArray[Any];
    $fn:"at"(&self, &mut NDArray[Any] a, const &NDArray[i64] indices, Option[&NDArray[Any]] b) -> void;
}

# Vectorizers & Axis Mappers
$fn:"vectorize"(Fn[Any(Any)] pyfunc, Option[str] otypes, Option[str] signature, const &$arr[usize] excluded) -> UFunc;
$fn:"frompyfunc"(Fn[Any(Any)] func, uint8 nin, uint8 nout, Option[ScalarValue] identity) -> UFunc;
$fn:"apply_along_axis"(Fn[NDArray[Any](&NDArray[Any])] func1d, i32 axis, const &NDArray[Any] arr) -> NDArray[Any];
$fn:"apply_over_axes"(Fn[NDArray[Any](&NDArray[Any], i32)] func, const &NDArray[Any] a, const &$arr[i32] axes) -> NDArray[Any];
$fn:"piecewise"(const &NDArray[Any] x, const &$arr[NDArray[bool]] condlist, const &$arr[Any] funclist) -> NDArray[Any];

# Complete Elementwise UFunc & Vector Math Suite (AVX-512 / SVE2 / GPU)
# Arithmetic & Transcendental: add, subtract, multiply, divide, true_divide, floor_divide,
#   power, float_power, remainder, mod, fmod, divmod, negative, positive, absolute, fabs, rint,
#   sign, heaviside, conj, exp, exp2, expm1, log, log2, log10, log1p, logaddexp, logaddexp2,
#   sqrt, square, cbrt, reciprocal, gcd, lcm
# Trig & Hyperbolic: sin, cos, tan, arcsin, arccos, arctan, arctan2, hypot, degrees, radians,
#   deg2rad, rad2deg, unwrap, sinh, cosh, tanh, arcsinh, arccosh, arctanh
# Rounding, Clamping, Calculus & Windows: around, round, fix, floor, ceil, trunc,
#   clip, nan_to_num, real_if_close, interp, sinc, i0, angle, real, imag,
#   diff, ediff1d, gradient, trapezoid, convolve, correlate,
#   bartlett, blackman, hamming, hanning, kaiser
# Bitwise & Logic: bitwise_and, bitwise_or, bitwise_xor, bitwise_not, invert,
#   left_shift, right_shift, packbits, unpackbits, bitwise_count,
#   logical_and, logical_or, logical_xor, logical_not, all, any,
#   isnan, isinf, isfinite, isnat, isneginf, isposinf, iscomplex, iscomplexobj, isreal, isrealobj, isscalar,
#   isclose, allclose, array_equal, array_equiv,
#   greater, greater_equal, less, less_equal, equal, not_equal, maximum, fmax, minimum, fmin, amax, amin, nanmax, nanmin
$fn:"isclose"(const &NDArray[float64] a, const &NDArray[float64] b, float64 rtol <- 1e-5, float64 atol <- 1e-8, bool equal_nan <- false) -> NDArray[bool];
$fn:"allclose"(const &NDArray[float64] a, const &NDArray[float64] b, float64 rtol <- 1e-5, float64 atol <- 1e-8, bool equal_nan <- false) -> bool;
$fn:"interp"(const &NDArray[float64] x, const &NDArray[float64] xp, const &NDArray[float64] fp, Option[float64] left, Option[float64] right, Option[float64] period) -> NDArray[float64];
$fn:"gradient"(const &NDArray[float64] f, const &$arr[float64] varargs, i32 edge_order <- 1, Option[const &$arr[i32]] axis) -> $arr[NDArray[float64]];
$fn:"trapezoid"(const &NDArray[float64] y, Option[&NDArray[float64]] x, float64 dx <- 1.0, i32 axis <- -1) -> NDArray[float64];
$fn:"unwrap"(const &NDArray[float64] p, float64 discont <- 3.141592653589793, i32 axis <- -1, float64 period <- 6.283185307179586) -> NDArray[float64];
```

## 4.3 Masked Arrays (`$std::linalg::ma`), Memory-Mapped Files (`MemMapArray`), Vector Strings & `random.Generator`

```vetra
# MaskedArray (numpy.ma)
$const: bool nomask = false;
$cls: ($name <- "MaskedArray[T]") {
    $attr: data: NDArray[T]; $attr: mask: NDArray[bool]; $attr: fill_value: T; $attr: hardmask: bool;
    $static $method: "masked_array"(NDArray[T] data, Option[NDArray[bool]] mask, Option[T] fill_value, bool hard_mask <- false) -> MaskedArray[T];
    $static $method: "masked_where"(const &NDArray[bool] condition, const &NDArray[T] a) -> MaskedArray[T];
    $static $method: "masked_equal"(const &NDArray[T] a, T value) -> MaskedArray[T];
    $static $method: "masked_invalid"(const &NDArray[float64] a) -> MaskedArray[float64];
    $mtd: "compressed"($self_ref) -> NDArray[T];
    $mtd: "filled"($self_ref, Option[T] fill_value) -> NDArray[T];
    $mtd: "harden_mask"($mut self) -> &mut MaskedArray[T];
    $mtd: "soften_mask"($mut self) -> &mut MaskedArray[T];
    $mtd: "count"($self_ref, Option[i32] axis) -> NDArray[usize];
}

# MemMapArray ($vmem.$tier5_storage zero-copy numpy.memmap) & Structured RecArray
$cls: ($name <- "MemMapArray[T]"; $extends <- "NDArray[T]") {
    $attr: filename: str; $attr: mode: str; $attr: offset: usize;
    $static $method: "open"(str filename, NdDType dtype, str mode <- "r+", usize offset <- 0u, &$arr[usize] shape <- [], str order <- "C") -> Result[MemMapArray[T], LinalgPackageError];
    $mtd: "flush"($mut self) -> Result[void, LinalgPackageError];
}

# Vectorized String Operations ($std::linalg::strings -> numpy.strings / numpy.char)
# Complete SIMD UTF-8 array methods: add, multiply, mod, capitalize, casefold, center, count,
# encode, decode, endswith, startswith, expandtabs, find, rfind, index, rindex, isalnum, isalpha,
# isdecimal, isdigit, islower, isnumeric, isspace, istitle, isupper, join, ljust, rjust, lower,
# upper, lstrip, rstrip, strip, partition, rpartition, replace, split, rsplit, splitlines,
# swapcase, title, translate, zfill, str_len, equal, not_equal, greater, less

# NumPy Random Architecture ($std::linalg::random -> PCG64, PCG64DXSM, MT19937, Philox, SFC64)
$cls: ($name <- "SeedSequence") {
    $attr: entropy: $arr[u32]; $attr: pool: $arr[u32];
    $static $method: "new"(Option[&$arr[u32]] entropy) -> SeedSequence;
    $mtd: "spawn"($mut self, usize n_children) -> $arr[SeedSequence];
    $mtd: "generate_state"($self_ref, usize n_words, NdDType dtype <- NdDType::UInt32) -> NDArray[u64];
}

$trait: BitGenerator {
    $fn:"next_u64"(&mut self) -> u64;
    $fn:"next_raw"(&mut self) -> u64;
    $fn:"jumped"(&self, usize jumps <- 1u) -> Self;
    $fn:"advance"(&mut self, uint128 delta) -> void;
}
# Concrete BitGenerators: PCG64, PCG64DXSM, MT19937, Philox, SFC64

$cls: ($name <- "RandomGenerator") {
    $attr: bit_generator: &dyn BitGenerator;
    $static $method: "default_rng"(Option[u64] seed <- None) -> RandomGenerator;
    $mtd: "spawn"($mut self, usize n_children) -> $arr[RandomGenerator];
    $mtd: "integers"($mut self, int64 low, Option[int64] high, Option[&$arr[usize]] size, NdDType dtype <- NdDType::Int64, bool endpoint <- false) -> NDArray[int64];
    $mtd: "random"($mut self, Option[&$arr[usize]] size, NdDType dtype <- NdDType::Float64) -> NDArray[float64];
    $mtd: "bytes"($mut self, usize length) -> $arr[u8];
    $mtd: "choice"($mut self, const &NDArray[Any] a, Option[&$arr[usize]] size, bool replace <- true, Option[&NDArray[float64]] p) -> NDArray[Any];
    $mtd: "shuffle"($mut self, &mut NDArray[Any] x, i32 axis <- 0) -> void;
    $mtd: "permutation"($mut self, const &NDArray[Any] x, i32 axis <- 0) -> NDArray[Any];
    $mtd: "permuted"($mut self, const &NDArray[Any] x, Option[i32] axis) -> NDArray[Any];
    # All 36 NumPy Distributions: beta, binomial, chisquare, dirichlet, exponential, f, gamma,
    # geometric, gumbel, hypergeometric, laplace, logistic, lognormal, logseries, multinomial,
    # multivariate_hypergeometric, multivariate_normal, negative_binomial, noncentral_chisquare,
    # noncentral_f, normal, pareto, poisson, power, rayleigh, standard_cauchy, standard_exponential,
    # standard_gamma, standard_normal, standard_t, triangular, uniform, vonmises, wald, weibull, zipf
    $mtd: "normal"($mut self, float64 loc <- 0.0, float64 scale <- 1.0, Option[&$arr[usize]] size <- None) -> NDArray[float64];
    $mtd: "uniform"($mut self, float64 low <- 0.0, float64 high <- 1.0, Option[&$arr[usize]] size <- None) -> NDArray[float64];
    $mtd: "multivariate_normal"($mut self, const &NDArray[float64] mean, const &NDArray[float64] cov, Option[&$arr[usize]] size <- None, str method <- "svd") -> NDArray[float64];
}
# FFT Bridge -> $std::transforms::dft_fft (fft, ifft, fft2, ifft2, fftn, rfft, irfft, hfft, ihfft, fftfreq, rfftfreq, fftshift, ifftshift, dct, dst, fht)
# I/O Bridge ($std::linalg::io -> $std::$file:*) -> npy/npz (load, save, savez, savez_compressed), savetxt/loadtxt/genfromtxt, MatrixMarket (mmread, mmwrite, mminfo), Harwell-Boeing (hb_read, hb_write), MATLAB (loadmat, savemat, whosmat), FortranFile
```

## 4.4 DType introspection values, promotion and casting

`FloatInfo::for_dtype` returns these exact values (IEEE-754 binary formats; `eps = 2^-nmant` is the spacing at 1.0, `epsneg = eps/2` the spacing just below 1.0, `tiny` the smallest *normal*, `smallest_subnormal = 2^(minexp - nmant)`):

| dtype | bits | nmant | minexp | maxexp | `eps` | `max` | `tiny` | `smallest_subnormal` |
| :--- | :-: | :-: | :-: | :-: | :--- | :--- | :--- | :--- |
| `Float16` | 16 | 10 | -14 | 16 | `9.765625e-4` | `65504` | `6.103515625e-5` | `5.960464477539063e-8` |
| `BFloat16` | 16 | 7 | -126 | 128 | `7.8125e-3` | `3.3895313892515355e38` | `1.1754943508222875e-38` | `9.183549615799121e-41` |
| `Float32` | 32 | 23 | -126 | 128 | `1.1920928955078125e-7` | `3.4028234663852886e38` | `1.1754943508222875e-38` | `1.401298464324817e-45` |
| `Float64` | 64 | 52 | -1022 | 1024 | `2.220446049250313e-16` | `1.7976931348623157e308` | `2.2250738585072014e-308` | `5e-324` (`4.94e-324`) |
| `Float128` (IEEE binary128, **not** x87 80-bit `longdouble`) | 128 | 112 | -16382 | 16384 | `1.926e-34` | `1.19e4932` | `3.36e-4932` | `6.48e-4966` |

`IntInfo::for_dtype`: `Int8 [-128, 127]`, `UInt8 [0, 255]`, `Int16 [-32768, 32767]`, `UInt16 [0, 65535]`, `Int32 [-2^31, 2^31-1]`, `UInt32 [0, 2^32-1]`, `Int64 [-2^63, 2^63-1]`, `UInt64 [0, 2^64-1]`. Complex dtypes are named by component type as in the conventions: `Complex64` is two `Float32` (`cmplx-float32`, 8 B), `Complex128` two `Float64` (`cmplx-float64`, 16 B), `Complex256` two `Float128` (32 B). The 8-bit micro-floats of `TensorDType` are `Float8E4M3FN` (bias 7, no infinities, one NaN pattern, max `448`) and `Float8E5M2` (bias 15, IEEE-like, max `57344`).

**`NdDType` promotion (`promote_types`, `result_type`) follows NumPy's value-lattice with NEP 50 weak Python scalars.** The result is the smallest dtype that can represent both operand dtypes without loss in the lattice; when none exists in the integer family the result is `Float64`. Verified entries:

| `a` | `b` | `promote_types(a, b)` | Reason |
| :--- | :--- | :--- | :--- |
| `Bool` | `Int8` | `Int8` | bool embeds in any integer |
| `Int8` | `UInt8` | `Int16` | smallest signed type holding `[-128, 255]` |
| `Int32` | `UInt32` | `Int64` | |
| `Int64` | `UInt64` | `Float64` | no 128-bit integer in the NumPy lattice; precision loss accepted |
| `Int8` | `Float16` | `Float16` | `Int8` embeds exactly in `Float16` (11-bit significand) |
| `Int16` | `Float16` | `Float32` | `Int16` needs 16 bits, `Float16` has 11 |
| `Int32` | `Float16` | `Float64` | |
| `Int64` | `Float16` | `Float64` | |
| `Int32` | `Float32` | `Float64` | 24-bit significand cannot hold `Int32` |
| `UInt8` | `Float16` | `Float16` | |
| `Float16` | `Float32` | `Float32` | |
| `Float32` | `Complex64` | `Complex64` | |
| `Float64` | `Complex64` | `Complex128` | component widths widen together |
| `Float16` | `BFloat16` | `Float32` | neither contains the other |
| any numeric | `StrUtf8` | rejected (`ERR_LINALG_PACKAGE_DTYPE_MISMATCH`) | NumPy 2 refuses implicit string promotion |

NEP 50 rule: a bare literal (`3`, `2.5`) never widens an array dtype; it is converted to the array dtype and an out-of-range literal is an error, so `uint8_array + 300` returns `Err(ERR_LINALG_PACKAGE_CASTING_VIOLATION)` while `uint8_array + 3` stays `UInt8` (wrap-around on overflow is then a normal modular `UInt8` result). `can_cast(from, to, casting)` kinds: `"no"` (identical), `"equiv"` (byte-order change), `"safe"` (lossless, e.g. `Int16 -> Float32`), `"same_kind"` (safe or within the kind, e.g. `Float64 -> Float32`), `"unsafe"` (anything). `astype` defaults to `"unsafe"` like NumPy; operators and `out=` assignment use `"same_kind"`. Float to integer casting truncates toward zero; out-of-range / NaN conversions are *unspecified in value* in NumPy but **defined** here: NaN -> `0`, `+-Inf` and overflow saturate to the integer limits.

## 4.5 Shapes, strides, broadcasting and views

- **Strides** are in bytes. A C-contiguous array of shape `(d0, ..., dn-1)` has `stride_i = itemsize * prod_{j>i} d_j`, e.g. shape `(2, 3, 4)`, `Float64`: `(96, 32, 8)`; Fortran order gives `(8, 16, 48)`. `flags.c_contiguous`/`f_contiguous` are derived from these (a dimension of size 1 never breaks contiguity).
- **Broadcasting** aligns shapes at the trailing end; two dimensions are compatible when equal or one of them is `1`; the result takes the larger. `(8, 1, 6, 1) + (7, 1, 5) -> (8, 7, 6, 5)`; `(3,) + (4,)` is `Err(ERR_LINALG_PACKAGE_BROADCAST_INCOMPATIBLE)`. Broadcast operands are read with stride `0` along the stretched axes (no copy).
- **Views vs copies**: basic slicing, `transpose`, `T`, `mT`, `swapaxes`, `squeeze`, `reshape` on a compatible layout, `diagonal`, `real`/`imag` of a complex array, and `view(dtype)` return views sharing storage (`owndata == false`, writes are visible in the base). Advanced (integer-array or boolean-mask) indexing, `take`, `compress`, `repeat`, `flatten`, `astype`, `copy` and arithmetic always allocate. `reshape` is a view iff the new shape can be expressed by merging/splitting axes that are contiguous in the old strides (a transposed 2-D array can be reshaped to `(n*m,)` only by copying); `NDArray::view(shape)` on the torch side demands this and otherwise returns `ERR_LINALG_PACKAGE_VIEW_INCOMPATIBLE_STRIDES`.
- **`matmul` / `dot` semantics**: `1-D @ 1-D` is the inner product (scalar); `2-D @ 2-D` is matrix product; a 1-D operand is promoted by prepending (left) or appending (right) a unit axis which is removed afterwards; `N-D` (`N > 2`) is a stack of matrices over the leading, broadcast dimensions: shapes `(b, m, k) @ (k, n) -> (b, m, n)`. Inner dimension mismatch is `ERR_LINALG_PACKAGE_SHAPE_MISMATCH`.

## 4.6 `ErrState` defaults and floating-point error handling

`ErrState` is per-routine (inherited by spawned routines, restored by `ErrStateGuard`), never process-global. Defaults mirror NumPy: `divide = Warn`, `over = Warn`, `invalid = Warn`, `under = Ignore`. `Warn` records one diagnostic per call site per routine; `Raise` makes the producing operation return `Err(ERR_LINALG_PACKAGE_NAN_OR_INF_DETECTED_IN_OPERAND)`; `Call` invokes a user callback; `Print`/`Log` write through `$std::log`. IEEE exception flags are read once per ufunc call (after the vector loop), so cost is `O(1)` per call, not per element. The `$test` profile sets `divide = over = invalid = Raise`.

```vetra
$fn:"seterr_scoped"(ErrState state) -> ErrStateGuard;          # RAII: restores the previous ErrState on drop
$struct: ErrStateGuard { ErrState previous; $fn:"$exit"(mut &self) -> void; }
```

---

# 5. END-TO-END WORKED EXAMPLES

## 5.1 Example 1 — Vector Metric Inner/Cross/Outer, Matrix Slicing, Gauss–Jordan `RREF` & Moore–Penrose `pinv`
```vetra
at $env:$path::$default <- "std.linalg" get .

# 1. Generic metric inner product <u, v>_G = u^T G v, 3D cross, and outer product u (x) v
$var: Vec[float64] u <- Vec::from([1.0, 2.0, -1.0]);
$var: Vec[float64] v <- Vec::from([0.5, -1.0, 3.0]);
$var: float64 g_ip <- vectors.inner_product_metric(&u, &v, &metric_G_3x3);
$var: Vec[float64] w_cross <- vectors.cross_product(&u, &v);
$var: Mat[float64] uv_outer <- vectors.outer_product(&u, &v);

# 2. Matrix slicing, elementwise/matmul ops, Gauss-Jordan RREF null-space & Moore-Penrose pseudoinverse
$var: Mat[float64] sub <- A.slice(0..2, 1..4);
$var: RrefResult rref <- decompositions.gauss_jordan_rref(&A);
$var: Mat[float64] A_plus <- decompositions.pinv_moore_penrose(&A, rcond <- 1e-12);
$var: SvdResult svd_A <- decompositions.svd(&A, full_matrices <- false);
```

## 5.2 Example 2 — Generalized Eigenvalues, Jacobians & $SE(3)$ Rigid Transformation Composition
```vetra
at $env:$path::$default <- "std.linalg.decompositions" get .

$var: EigenResult modal <- eig_generalized(&stiffness_K, &mass_M);
$var: Mat[float64] J_kin <- jacobian_matrix(forward_kinematics_fn, &joint_angles_q);
$var: TransformSE3 T_ee <- compose_transforms([T_base_shoulder, T_shoulder_elbow, T_elbow_wrist]);
```

## 5.3 Example 3 — Rank-4 Tensor Operations (`add`/`mul`/`div`/`inv`/`einsum`, Wedge & `HOSVD` / `TT-SVD`)
```vetra
at $env:$path::$default <- "std.linalg.tensors" get .

$var: Tensor[float64, 4] T_sum <- (T_a + T_b) / (T_scale + 1e-8);
$var: Tensor[float64, 4] T_inv <- tensor_inv(&K_4th_order, contracted_ind <- 2u);
$var: Tensor[float64, 2] C_ein <- einsum("bij,bjk->bik", [&batched_A, &batched_B]);
$var: TuckerResult hosvd <- tucker_hosvd(&video_vol_4d, ranks <- [16u, 32u, 32u, 8u]);
$var: TensorTrainResult tt <- tensor_train_svd(&high_dim_T, rel_eps <- 1e-6);
```

## 5.4 Example 4 — Chebyshev Polynomial `mul`/`divmod`/`xgcd`, Sylvester `resultant` & Matrix Minimal Poly
```vetra
at $env:$path::$default <- "std.linalg.poly" get .

$var: Poly[float64] P <- Poly::from_coeffs([1.0, -3.0, 2.0, -5.0], PolyBasis::PowerMonomial);
$var: Poly[float64] Q <- Poly::from_coeffs([1.0, 0.0, -1.0], PolyBasis::PowerMonomial);
$var: (Poly[float64] quo, Poly[float64] rem) <-- P.divmod(&Q);
$var: (Poly[float64] g, Poly[float64] u, Poly[float64] v) <-- xgcd(&P, &Q);
$var: Poly[float64] char_p <- characteristic_poly(&A_4x4);
$var: Mat[float64] zero_verify <- char_p.polyval_matrix(&A_4x4); # Cayley-Hamilton: p(A) == 0!
```

## 5.5 Example 5 — Mixed-precision solve with iterative refinement and a diagnostic report

```vetra
at $env:$path::$default <- "std.linalg" get { "Mat", "Vec", "BatchedLinalgDispatcher", "MixedPrecisionGemmConfig", "LinalgPackageError", "IterativeRefinementReport" }

# Solve A x = b to float64 backward error with a bf16/fp16 factorisation.
$fn:"solve_refined"(&Mat[float64] A, &Vec[float64] b) -> Result[Vec[float64], LinalgPackageError] {
    $if (A.rows() != A.cols()) { $ret Err(LinalgPackageError::ERR_LINALG_PACKAGE_NOT_SQUARE); }
    $if (A.rows() != b.len())  { $ret Err(LinalgPackageError::ERR_LINALG_PACKAGE_SHAPE_MISMATCH); }
    $var: (Vec[float64], IterativeRefinementReport) sol <- BatchedLinalgDispatcher::solve_mixed_precision_refined_report(A, b, 6u)?;
    $ret Ok(sol.0);          # sol.1.steps, sol.1.final_backward_error, sol.1.low_precision (Float16|BFloat16|Float32), sol.1.switched_to_gmres
}

# Batched small solves on one device launch: 10_000 independent 16x16 systems.
$fn:"batched_solves"(&Tensor[float64, 3u] As, &Tensor[float64, 3u] Bs) -> Result[Tensor[float64, 3u], LinalgPackageError] {
    $ret BatchedLinalgDispatcher::lu_solve_batched(As, Bs);      # pivoted LU per matrix, one kernel, ASYNC when the data is on a device
}
```

---

# 6. HARDWARE ACCELERATION BACKENDS, MIXED-PRECISION ITERATIVE REFINEMENT & BATCHED DISPATCH (`$std::linalg::dispatch`)

## 6.1 Unified CPU SIMD (`AVX-512`/`AMX`/`SVE2`) & GPU Tensor Core (`WMMA`/`MMA`) Dispatch
- **Mixed-Precision Iterative Refinement (`MixedPrecisionGemmConfig`)**: Factorizes $PA = LU$ or $A = LL^T$ in ultra-fast `fp16` / `bf16` / `tf32` on Tensor Cores ($8\times$ throughput) and performs residual calculation $r = b - Ax$ (`fp64`) + defect correction $A d = r$ to recover full IEEE-754 `float64` ($10^{-16}$) accuracy!
- **Strided Batched Linear Algebra (`BatchedLinalgDispatcher`)**: Executes $10^4+$ independent small/medium `GEMM`, `LU`, `Cholesky`, `QR`, or `SVD` problems simultaneously in a single zero-launch-overhead GPU/SIME kernel (`gemm_strided_batched`, `solve_batched`, `svd_batched`).

```vetra
$enum: LinalgHardwareBackend { AutoDetectOptimal, CpuAvx512Fma, CpuAmxTile, ArmSve2sme, GpuTensorCoreWmma, DistributedScaLapack }   # ARM: SVE2 vectors and SME tile (ZA) units; x86: AVX-512 FMA and AMX-BF16/INT8 tiles; GPU: WMMA/MMA (tensor cores) on tier1
@error_band("E12360..E12379")
$enum: LinalgPackageError : uint16 {
    ERR_LINALG_PACKAGE_WORKSPACE_ALLOCATION_FAILED          = 12360,   # scratch / storage allocation failed in its tier (legacy WorkspaceAllocationFailed)
    ERR_LINALG_PACKAGE_NAN_OR_INF_DETECTED_IN_OPERAND       = 12361,   # NaN/Inf operand in strict mode / AnomalyDetectionMode (legacy NaNOrInfDetectedInOperand)
    ERR_LINALG_PACKAGE_MIXED_PRECISION_REFINEMENT_DIVERGED  = 12362,   # iterative refinement did not reach the target backward error (legacy MixedPrecisionRefinementDiverged)
    ERR_LINALG_PACKAGE_VIEW_INCOMPATIBLE_STRIDES            = 12363,   # view()/view_as() on a layout whose strides cannot express the new shape without a copy
    ERR_LINALG_PACKAGE_DEVICE_UNAVAILABLE                   = 12364,   # device index/kind not present on this host (cuda:99 on a 4-GPU node)
    ERR_LINALG_PACKAGE_DEVICE_SPEC_INVALID                  = 12365,   # TensorDevice::parse of a malformed string ("cuda:", "gpu0")
    ERR_LINALG_PACKAGE_DTYPE_MISMATCH                       = 12366,   # operands of an op that forbids implicit promotion or a Fn returning the wrong dtype
    ERR_LINALG_PACKAGE_SHAPE_MISMATCH                       = 12367,   # incompatible shapes for matmul/reshape/assignment
    ERR_LINALG_PACKAGE_BROADCAST_INCOMPATIBLE               = 12368,   # trailing dimensions neither equal nor 1
    ERR_LINALG_PACKAGE_INDEX_OUT_OF_BOUNDS                  = 12369,   # take/put/scatter/index_* index outside the axis (mode "raise")
    ERR_LINALG_PACKAGE_CASTING_VIOLATION                    = 12370,   # astype/can_cast rule rejects the requested casting kind
    ERR_LINALG_PACKAGE_IO_FAILURE                           = 12371,   # tofile/dump/memmap/from_file failed at the OS or tier5 layer
    ERR_LINALG_PACKAGE_STORAGE_NOT_RESIZABLE                = 12372,   # resize on a shared/mapped/borrowed storage or NDArray with refcheck failing
    ERR_LINALG_PACKAGE_NOT_SQUARE                           = 12373,   # trace-like / solve / inverse op on a non-square operand
    ERR_LINALG_PACKAGE_GRAD_NOT_ENABLED                     = 12374,   # backward()/grad() on a tensor with requires_grad == false or under NoGradGuard
    ERR_LINALG_PACKAGE_GRAPH_FREED                          = 12375,   # second backward() through a graph freed without retain_graph
    ERR_LINALG_PACKAGE_DLPACK_INVALID                       = 12376,   # DLPackCapsule already consumed, wrong device/dtype/alignment
    ERR_LINALG_PACKAGE_IN_PLACE_ON_LEAF                     = 12377,   # in-place op on a leaf tensor that requires grad (autograd would lose the leaf)
    ERR_LINALG_PACKAGE_CANCELLED                            = 12378,   # CancelToken fired on an *_async operation
    ERR_LINALG_PACKAGE_INVALID_ARGUMENT                     = 12379    # axis out of range, negative size, step == 0, empty required argument
}

$struct: MixedPrecisionGemmConfig {
    LinalgHardwareBackend backend <- LinalgHardwareBackend::AutoDetectOptimal;
    bool use_fp16_tensor_core_accum_fp32 <- false;
    bool enable_fp64_iterative_refinement <- true;
    u32 max_refinement_steps <- 3u;
}

$cls: "BatchedLinalgDispatcher" {
    $mtd: "gemm_strided_batched"(&Tensor[float64, 3u] A_batch, &Tensor[float64, 3u] B_batch, &MixedPrecisionGemmConfig cfg <- default) -> Result[Tensor[float64, 3u], LinalgPackageError];
    $mtd: "lu_solve_batched"(&Tensor[float64, 3u] A_batch, &Tensor[float64, 3u] B_rhs_batch) -> Result[Tensor[float64, 3u], LinalgPackageError];
    $mtd: "solve_mixed_precision_refined"(&Mat[float64] A, &Vec[float64] b, u32 max_refine_iters <- 4u) -> Result[Vec[float64], LinalgPackageError];
}
```

## 6.2 Mixed-precision iterative refinement — algorithm and guarantees

```vetra
$struct: IterativeRefinementReport {
    u32 steps; float64 final_backward_error; float64 initial_residual_norm; float64 final_residual_norm;
    TensorDType low_precision; bool switched_to_gmres; float64 condition_estimate_inf;
}
$fn:"solve_mixed_precision_refined_report"(&Mat[float64] A, &Vec[float64] b, u32 max_refine_iters) -> Result[(Vec[float64], IterativeRefinementReport), LinalgPackageError];
```

1. **Scale** `A` into the low-precision range: `mu = theta * x_max / max_ij abs(a_ij)` with `x_max` the largest finite value of the low format (`65504` for `fp16`) and `theta = 0.1`, so the factorisation cannot overflow; `bf16`/`tf32`/`fp32` have the `fp32` exponent range and are scaled only when `max abs(a_ij)` leaves `[2^-100, 2^100]`.
2. **Factor** `P (mu A) = L U` in the low format with `fp32` accumulation (`use_fp16_tensor_core_accum_fp32`), `2n^3/3` low-precision flops. A zero or non-finite pivot -> `ERR_LINALG_PACKAGE_NAN_OR_INF_DETECTED_IN_OPERAND` (or switch pivot strategy to `CompleteFullPivot` once).
3. **Initial solve** `x_0 = solve_lo(L, U, P, mu b)`.
4. **Refine** for `i = 0..max_refine_iters`: `r_i = b - A x_i` computed in `float64` with compensated products (`TwoProduct` through `fma`), scale `r_i / norm_inf(r_i)`, `d_i = solve_lo(L, U, P, scaled r_i) * norm_inf(r_i)`, `x_{i+1} = x_i + d_i` in `float64`. Stop when `norm_inf(r_i) <= n * u * (norm_inf(A) * norm_inf(x_i) + norm_inf(b))` with `u = 2^-53` (normwise backward error at working precision).
5. **Rate**: each step multiplies the error by about `kappa_inf(A) * u_lo`; convergence therefore needs `kappa_inf(A) * u_lo < 1` (limits in 9.1). If two successive residuals fail to shrink by at least a factor `2`, the engine switches to **GMRES-IR** (GMRES preconditioned with the low-precision LU, working in `float64`), which converges for larger `kappa`; if that also stalls after `max_refine_iters`, `ERR_LINALG_PACKAGE_MIXED_PRECISION_REFINEMENT_DIVERGED` is returned and the caller should fall back to a full-`float64` `lu`.
6. **Cost**: `(2/3) n^3` low-precision flops (tensor cores ~`8x` the fp64 rate, 9.1 of this document's hardware notes) plus `O(n^2)` per refinement step and one `float64` GEMV; for `kappa < 1e3` typically `2..3` steps reach `1e-16`.

---

# 7. UNIFIED `std-linalg` COORDINATOR PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_linalg_pkg_idle {
    u64 session_id;
}

$struct: $state_linalg_pkg_backend_probed {
    LinalgHardwareBackend active_backend;
    u64 l3_cache_bytes;
}

$struct: $state_linalg_pkg_workspace_pinned {
    u64 scratchpad_bytes;
    bool vram_resident;
}

$struct: $state_linalg_pkg_batched_executing {
    u32 batch_count;
    u64 total_flops;
}

$struct: $state_linalg_pkg_iterative_refining {
    u32 refinement_step;
    float64 backward_residual_norm;
}

$struct: $state_linalg_pkg_verified_complete {
    float64 final_residual_norm;
    float64 execution_time_ms;
}

$struct: $state_linalg_pkg_nan_or_oom_fault {
    LinalgPackageError error_code;
}

$stmac: ($name <- "LinalgPackageCoordinatorStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_linalg_pkg_idle,
        $struct:$state_linalg_pkg_backend_probed,
        $struct:$state_linalg_pkg_workspace_pinned,
        $struct:$state_linalg_pkg_batched_executing,
        $struct:$state_linalg_pkg_iterative_refining,
        $struct:$state_linalg_pkg_verified_complete,
        $struct:$state_linalg_pkg_nan_or_oom_fault
    ];
    $init: $struct:$state_linalg_pkg_idle;
    $terminal: [ $struct:$state_linalg_pkg_verified_complete, $struct:$state_linalg_pkg_nan_or_oom_fault ];

    $transition: (from: $state_linalg_pkg_idle,                to: $state_linalg_pkg_backend_probed,      on: probe_simd_amx_and_gpu_wmma);
    $transition: (from: $state_linalg_pkg_backend_probed,      to: $state_linalg_pkg_nan_or_oom_fault,    on: operand_contains_nan_or_workspace_oom);
    $transition: (from: $state_linalg_pkg_backend_probed,      to: $state_linalg_pkg_workspace_pinned,    on: pin_scratchpad_in_vmem_tier);
    $transition: (from: $state_linalg_pkg_workspace_pinned,    to: $state_linalg_pkg_batched_executing,   on: launch_tiled_kernel_or_batched_solve);
    $transition: (from: $state_linalg_pkg_batched_executing,   to: $state_linalg_pkg_iterative_refining,  on: compute_fp64_residual_defect);
    $transition: (from: $state_linalg_pkg_batched_executing,   to: $state_linalg_pkg_verified_complete,   on: direct_solve_residual_certified);
    $transition: (from: $state_linalg_pkg_iterative_refining,  to: $state_linalg_pkg_verified_complete,   on: backward_error_at_machine_epsilon);
    $transition: (from: $state_linalg_pkg_iterative_refining,  to: $state_linalg_pkg_nan_or_oom_fault,    on: refinement_diverged);
}

@tier_hint(vram)
$fn: "dispatch_mixed_precision_gemm"(&Mat[float64] A, &Mat[float64] B) -> Result[Mat[float64], LinalgPackageError] {
    # shape check first: inner dimensions must agree (A is m x k, B is k x n)
    $if (A.cols() != B.rows()) { $ret Err(LinalgPackageError::ERR_LINALG_PACKAGE_SHAPE_MISMATCH); }
    $ret Ok(A.matmul(B));       # backend selected by MixedPrecisionGemmConfig::default(); fp64 accumulate unless use_fp16_tensor_core_accum_fp32
}
```

> **PENDING CONVENTION (R2-D3-02)**: `@tier_hint(vram)` -- `directives-and-build-profiles.md` does not enumerate the accepted hint spellings; `containers-and-constants.md` shows only `sram` and `dram`. Proposed: the hint set `sram | vram | dram | cxl | zram | storage` mapping to the six canonical tiers `$tier0_cache`..`$tier5_storage` (alias table in `containers-and-constants.md`).

---

# 8. PYTORCH TENSOR CORE, STORAGE, DEVICES, STREAMS & MATH AUTOGRAD (`$std::linalg::torch` / `$std::torch`)

> **Domain Boundary**: Exhaustive PyTorch Matrix & Tensor runtime parity (`torch.Tensor`, `Storage`, `device`, `layout`, `memory_format`, accelerator streams/events, mathematical tensor `autograd` & `torch.func` Jacobians/Hessians/JVP/VJP/`vmap`) — strictly pure matrix/tensor mathematics with zero NN module/layer/parameter/optimizer constructs.

## 8.1 Devices, Memory Formats, Tensor DTypes & Storage (`UntypedStorage` / `TypedStorage`)

```vetra
$enum: DeviceType   : uint8 { CPU = 0, CUDA = 1, HIP = 2, XPU = 3, MPS = 4, Vulkan = 5, Meta = 6 }
$enum: TensorLayout : uint8 { Strided = 0, SparseCoo = 1, SparseCsr = 2, SparseCsc = 3, SparseBsr = 4, SparseBsc = 5, Jagged = 6 }
$enum: MemoryFormat : uint8 { ContiguousFormat = 0, ChannelsLast = 1, ChannelsLast3d = 2, PreserveFormat = 3 }
$enum: MatmulPrecision : uint8 { Highest = 0, High = 1, Medium = 2 } # float32_matmul_precision: Highest(fp32), High(tf32/bf16x3), Medium(bf16)

$enum: TensorDType : uint8 {
    Bool = 0, UInt8 = 1, UInt16 = 2, UInt32 = 3, UInt64 = 4,
    Int8 = 5, Int16 = 6, Int32 = 7, Int64 = 8,
    Float8E4M3FN = 9, Float8E5M2 = 10, Float16 = 11, BFloat16 = 12, Float32 = 13, Float64 = 14,
    Complex32 = 15, Complex64 = 16, Complex128 = 17,
    QInt8 = 18, QUInt8 = 19, QInt32 = 20
}

$struct: TensorDevice {
    $field: DeviceType kind;
    $field: Option[uint32] index;
    $fn:"parse"(str spec) -> Result[TensorDevice, LinalgPackageError];   # e.g. "cuda:0", "cpu", "meta"
}

$struct: TensorSize {
    $field: $arr[usize] dims;
    $fn:"numel"(&self) -> usize;
}

$struct: DLPackCapsule { $field: $ptr[void] dl_managed_tensor_ptr; }

$cls: ($name <- "UntypedStorage") {              # torch.UntypedStorage parity
    $attr: device: TensorDevice;
    $attr: data_ptr_addr: uint64;

    $static $method: "new"(usize nbytes, Option[TensorDevice] device <- None) -> UntypedStorage;
    $static $method: "from_file"(str filename, bool shared <- false, usize nbytes <- 0u) -> Result[UntypedStorage, LinalgPackageError];
    $method: "nbytes"() -> usize;
    $method: "data_ptr"() -> uint64;
    $method: "copy_"(mut &self, const &UntypedStorage src, bool non_blocking <- false) -> mut &UntypedStorage;
    $method: "resize_"(mut &self, usize new_bytes) -> mut &UntypedStorage;
    $method: "clone"() -> UntypedStorage;
    $method: "pin_memory"() -> UntypedStorage;
    $method: "share_memory_"(mut &self) -> mut &UntypedStorage;
    $method: "is_pinned"() -> bool;
    $method: "is_shared"() -> bool;
}

$cls: ($name <- "TypedStorage[T]") {              # torch.TypedStorage parity
    $attr: dtype: TensorDType;
    $attr: untyped: UntypedStorage;
    $method: "size"() -> usize;
    $method: "element_size"() -> usize;
    $method: "untyped_storage"() -> &UntypedStorage;
    $method: "resize_"(mut &self, usize size) -> mut &TypedStorage[T];
}
```

## 8.2 Core `TorchTensor[T]` (`torch.Tensor`), Creation (`TorchCreate`) & Streams

```vetra
$cls: ($name <- "TorchTensor[T]") {               # Complete PyTorch torch.Tensor matrix & tensor class
    $attr: dtype: TensorDType;
    $attr: device: TensorDevice;
    $attr: layout: TensorLayout;
    $attr: shape: TensorSize;
    $attr: ndim: usize;
    $attr: is_cuda: bool;
    $attr: is_sparse: bool;
    $attr: is_sparse_csr: bool;
    $attr: is_nested: bool;
    $attr: is_quantized: bool;
    $attr: requires_grad: bool;
    $attr: retains_grad: bool;
    $attr: is_leaf: bool;
    $attr: grad: Option[Box[TorchTensor[T]]];

    # Metadata, Contiguity, Storage, Transfers & DLPack
    $method: "dim"() -> usize;
    $method: "numel"() -> usize;
    $method: "element_size"() -> usize;
    $method: "stride"(Option[i32] dim <- None) -> $arr[i64];
    $method: "storage_offset"() -> usize;
    $method: "data_ptr"() -> uint64;
    $method: "untyped_storage"() -> &UntypedStorage;
    $method: "get_device"() -> i32;
    $method: "is_contiguous"(MemoryFormat memory_format <- MemoryFormat::ContiguousFormat) -> bool;
    $method: "contiguous"(MemoryFormat memory_format <- MemoryFormat::ContiguousFormat) -> TorchTensor[T];
    $method: "is_pinned"() -> bool;
    $method: "pin_memory"() -> TorchTensor[T];
    $method: "is_conj"() -> bool;
    $method: "resolve_conj"() -> TorchTensor[T];
    $method: "is_neg"() -> bool;
    $method: "resolve_neg"() -> TorchTensor[T];
    $method: "to"(Option[TensorDevice] device, Option[TensorDType] dtype, bool non_blocking <- false, bool copy <- false, MemoryFormat memory_format <- MemoryFormat::PreserveFormat) -> TorchTensor[Any];
    $method: "cpu"() -> TorchTensor[T];
    $method: "cuda"(Option[uint32] device_idx <- None, bool non_blocking <- false) -> TorchTensor[T];
    $method: "clone"() -> TorchTensor[T];
    $method: "detach"() -> TorchTensor[T];
    $method: "detach_"(mut &self) -> mut &TorchTensor[T];
    $method: "requires_grad_"(mut &self, bool mode <- true) -> mut &TorchTensor[T];
    $method: "retain_grad"(mut &self) -> void;
    $method: "record_stream"(const &AcceleratorStream stream) -> void;
    $method: "to_numpy"() -> NDArray[T];
    $method: "to_dlpack"() -> DLPackCapsule;

    # Views, Shape & Stride Manipulation
    $method: "view"(const &$arr[i64] shape) -> Result[TorchTensor[T], LinalgPackageError];
    $method: "view_as"(const &TorchTensor[Any] other) -> Result[TorchTensor[T], LinalgPackageError];
    $method: "reshape"(const &$arr[i64] shape) -> TorchTensor[T];
    $method: "as_strided"(const &$arr[usize] size, const &$arr[i64] stride, Option[usize] storage_offset <- None) -> TorchTensor[T];
    $method: "expand"(const &$arr[i64] sizes) -> TorchTensor[T];
    $method: "permute"(const &$arr[i32] dims) -> TorchTensor[T];
    $method: "transpose"(i32 dim0, i32 dim1) -> TorchTensor[T];
    $method: "t"() -> TorchTensor[T];
    $method: "mT"() -> TorchTensor[T];
    $method: "mH"() -> TorchTensor[T];
    $method: "movedim"(const &$arr[i32] source, const &$arr[i32] destination) -> TorchTensor[T];
    $method: "swapaxes"(i32 axis0, i32 axis1) -> TorchTensor[T];
    $method: "squeeze"(Option[i32] dim <- None) -> TorchTensor[T];
    $method: "unsqueeze"(i32 dim) -> TorchTensor[T];
    $method: "flatten"(i32 start_dim <- 0, i32 end_dim <- -1) -> TorchTensor[T];
    $method: "unflatten"(i32 dim, const &$arr[usize] sizes) -> TorchTensor[T];
    $method: "unfold"(i32 dimension, usize size, usize step) -> TorchTensor[T];
    $method: "narrow"(i32 dim, i64 start, usize length) -> TorchTensor[T];
    $method: "select"(i32 dim, i64 index) -> TorchTensor[T];

    # In-Place Mutating Ops (*_ PyTorch convention)
    $method: "add_"(mut &self, const &TorchTensor[T] other, float64 alpha <- 1.0) -> mut &TorchTensor[T];
    $method: "sub_"(mut &self, const &TorchTensor[T] other, float64 alpha <- 1.0) -> mut &TorchTensor[T];
    $method: "mul_"(mut &self, const &TorchTensor[T] other) -> mut &TorchTensor[T];
    $method: "div_"(mut &self, const &TorchTensor[T] other) -> mut &TorchTensor[T];
    $method: "zero_"(mut &self) -> mut &TorchTensor[T];
    $method: "fill_"(mut &self, T value) -> mut &TorchTensor[T];
    $method: "copy_"(mut &self, const &TorchTensor[T] src, bool non_blocking <- false) -> mut &TorchTensor[T];
    $method: "clamp_"(mut &self, Option[T] min_val, Option[T] max_val) -> mut &TorchTensor[T];
    $method: "uniform_"(mut &self, float64 from_v <- 0.0, float64 to_v <- 1.0) -> mut &TorchTensor[T];
    $method: "normal_"(mut &self, float64 mean <- 0.0, float64 std <- 1.0) -> mut &TorchTensor[T];
    $method: "bernoulli_"(mut &self, float64 p <- 0.5) -> mut &TorchTensor[T];
    $method: "scatter_"(mut &self, i32 dim, const &TorchTensor[i64] index, const &TorchTensor[T] src) -> mut &TorchTensor[T];
    $method: "scatter_add_"(mut &self, i32 dim, const &TorchTensor[i64] index, const &TorchTensor[T] src) -> mut &TorchTensor[T];
    $method: "index_copy_"(mut &self, i32 dim, const &TorchTensor[i64] index, const &TorchTensor[T] tensor) -> mut &TorchTensor[T];
    $method: "index_add_"(mut &self, i32 dim, const &TorchTensor[i64] index, const &TorchTensor[T] tensor, float64 alpha <- 1.0) -> mut &TorchTensor[T];
    $method: "index_fill_"(mut &self, i32 dim, const &TorchTensor[i64] index, T value) -> mut &TorchTensor[T];
    $method: "masked_fill_"(mut &self, const &TorchTensor[bool] mask, T value) -> mut &TorchTensor[T];
    $method: "backward"(mut &self, Option[&TorchTensor[T]] gradient <- None, bool retain_graph <- false, bool create_graph <- false) -> void;
}

$cls: ($name <- "TorchCreate") {                 # torch.* tensor constructors
    $static $method: "tensor"[T](const &Any data, Option[TensorDType] dtype <- None, Option[TensorDevice] device <- None, bool requires_grad <- false) -> TorchTensor[T];
    $static $method: "as_tensor"[T](const &Any data, Option[TensorDType] dtype <- None, Option[TensorDevice] device <- None) -> TorchTensor[T];
    $static $method: "from_numpy"[T](const &NDArray[T] ndarray) -> TorchTensor[T];
    $static $method: "from_dlpack"(DLPackCapsule ext_tensor) -> TorchTensor[Any];
    $static $method: "frombuffer"(const &$buf[u8] buffer, TensorDType dtype, int64 count <- -1, usize offset <- 0u) -> TorchTensor[Any];
    $static $method: "zeros"(const &$arr[usize] size, TensorDType dtype <- TensorDType::Float32, Option[TensorDevice] device <- None, bool requires_grad <- false) -> TorchTensor[Any];
    $static $method: "zeros_like"[T](const &TorchTensor[T] input) -> TorchTensor[T];
    $static $method: "ones"(const &$arr[usize] size, TensorDType dtype <- TensorDType::Float32, Option[TensorDevice] device <- None, bool requires_grad <- false) -> TorchTensor[Any];
    $static $method: "ones_like"[T](const &TorchTensor[T] input) -> TorchTensor[T];
    $static $method: "empty"(const &$arr[usize] size, TensorDType dtype <- TensorDType::Float32, MemoryFormat memory_format <- MemoryFormat::ContiguousFormat) -> TorchTensor[Any];
    $static $method: "empty_strided"(const &$arr[usize] size, const &$arr[i64] stride, TensorDType dtype <- TensorDType::Float32) -> TorchTensor[Any];
    $static $method: "full"[T](const &$arr[usize] size, T fill_value, TensorDType dtype <- TensorDType::Float32) -> TorchTensor[T];
    $static $method: "arange"(float64 start, float64 end, float64 step <- 1.0, TensorDType dtype <- TensorDType::Float32) -> TorchTensor[Any];
    $static $method: "linspace"(float64 start, float64 end, usize steps, TensorDType dtype <- TensorDType::Float32) -> TorchTensor[Any];
    $static $method: "logspace"(float64 start, float64 end, usize steps, float64 base <- 10.0) -> TorchTensor[float32];
    $static $method: "eye"(usize n, Option[usize] m <- None, TensorDType dtype <- TensorDType::Float32) -> TorchTensor[Any];
    $static $method: "rand"(const &$arr[usize] size, Option[TensorDevice] device <- None, bool requires_grad <- false) -> TorchTensor[float32];
    $static $method: "randn"(const &$arr[usize] size, Option[TensorDevice] device <- None, bool requires_grad <- false) -> TorchTensor[float32];
    $static $method: "randint"(int64 low, int64 high, const &$arr[usize] size) -> TorchTensor[int64];
    $static $method: "randperm"(usize n, TensorDType dtype <- TensorDType::Int64) -> TorchTensor[int64];
    $static $method: "meshgrid"(const &$arr[TorchTensor[Any]] tensors, str indexing <- "ij") -> $arr[TorchTensor[Any]];
    $static $method: "cartesian_prod"(const &$arr[TorchTensor[Any]] tensors) -> TorchTensor[Any];
    $static $method: "combinations"(const &TorchTensor[Any] input, usize r <- 2u, bool with_replacement <- false) -> TorchTensor[Any];
    $static $method: "complex"(const &TorchTensor[float32] real, const &TorchTensor[float32] imag) -> TorchTensor[cmplx-float32];
    $static $method: "polar"(const &TorchTensor[float32] abs_r, const &TorchTensor[float32] angle_theta) -> TorchTensor[cmplx-float32];
}

$cls: ($name <- "AcceleratorStream") {            # torch.cuda.Stream / torch.Stream parity
    $attr: device: TensorDevice; $attr: stream_id: uint64;
    $static $method: "create"(Option[TensorDevice] device <- None, i32 priority <- 0) -> AcceleratorStream;
    $method: "synchronize"() -> void;
    $method: "wait_event"(const &AcceleratorEvent ev) -> void;
    $method: "wait_stream"(const &AcceleratorStream other) -> void;
    $method: "record_event"(Option[&mut AcceleratorEvent] ev <- None) -> AcceleratorEvent;
}

$cls: ($name <- "AcceleratorEvent") {             # torch.cuda.Event parity
    $static $method: "create"(bool enable_timing <- false, bool blocking <- false) -> AcceleratorEvent;
    $method: "record"(Option[&AcceleratorStream] stream <- None) -> void;
    $method: "synchronize"() -> void;
    $method: "elapsed_time"(const &AcceleratorEvent end_event) -> float32;
}

$cls: ($name <- "AcceleratorMemPool") {
    $static $method: "memory_allocated"(Option[TensorDevice] device <- None) -> uint64;
    $static $method: "max_memory_allocated"(Option[TensorDevice] device <- None) -> uint64;
    $static $method: "empty_cache"() -> void;
    $static $method: "set_float32_matmul_precision"(MatmulPrecision precision) -> void;
    $static $method: "use_deterministic_algorithms"(bool mode, bool warn_only <- false) -> void;
}
```

## 8.3 Mathematical Tensor Autograd & `torch.func` Transforms (`$std::linalg::torch_autograd`)

```vetra
$cls: ($name <- "AutogradContext") {              # torch.autograd.function.FunctionCtx
    $method: "save_for_backward"(mut &self, const &$arr[TorchTensor[Any]] tensors) -> void;
    $method: "saved_tensors"() -> $arr[TorchTensor[Any]];
    $method: "mark_dirty"(mut &self, const &$arr[TorchTensor[Any]] tensors) -> void;
    $method: "mark_non_differentiable"(mut &self, const &$arr[TorchTensor[Any]] tensors) -> void;
    $method: "set_materialize_grads"(mut &self, bool value) -> void;
}

$trait: TensorFunction {                          # Custom differentiable matrix/tensor primitive (torch.autograd.Function)
    $fn:"forward"(mut &AutogradContext ctx, const &$arr[TorchTensor[Any]] inputs) -> $arr[TorchTensor[Any]];
    $fn:"backward"(const &AutogradContext ctx, const &$arr[TorchTensor[Any]] grad_outputs) -> $arr[Option[TorchTensor[Any]]];
}

$struct: NoGradGuard         { $field: bool prev_state; $fn:"enter"() -> NoGradGuard; $fn:"$exit"(mut &self) -> void; }
$struct: EnableGradGuard     { $field: bool prev_state; $fn:"enter"() -> EnableGradGuard; $fn:"$exit"(mut &self) -> void; }
$struct: InferenceModeGuard  { $field: bool mode; $fn:"enter"(bool mode <- true) -> InferenceModeGuard; $fn:"$exit"(mut &self) -> void; }
$struct: AnomalyDetectionMode{ $field: bool check_nan; $fn:"enter"(bool check_nan <- true) -> AnomalyDetectionMode; $fn:"$exit"(mut &self) -> void; }

$cls: ($name <- "TensorAutograd") {               # Pure mathematical differentiation & tensor transforms
    $static $method: "backward"(const &$arr[TorchTensor[Any]] tensors, Option[&$arr[TorchTensor[Any]]] grad_tensors <- None, bool retain_graph <- false, bool create_graph <- false) -> void;
    $static $method: "grad"(const &$arr[TorchTensor[Any]] outputs, const &$arr[TorchTensor[Any]] inputs, Option[&$arr[TorchTensor[Any]]] grad_outputs <- None, bool retain_graph <- false, bool create_graph <- false, bool allow_unused <- false) -> $arr[Option[TorchTensor[Any]]];
    $static $method: "gradcheck"(Fn[$arr[TorchTensor[float64]](&$arr[TorchTensor[float64]])] func, const &$arr[TorchTensor[float64]] inputs, float64 eps <- 1e-6, float64 atol <- 1e-5, float64 rtol <- 1e-3) -> bool;
    $static $method: "gradgradcheck"(Fn[$arr[TorchTensor[float64]](&$arr[TorchTensor[float64]])] func, const &$arr[TorchTensor[float64]] inputs, float64 eps <- 1e-6) -> bool;
    $static $method: "jacobian"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, bool create_graph <- false, bool vectorize <- true) -> TorchTensor[float64];
    $static $method: "jacrev"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, i32 argnums <- 0) -> TorchTensor[float64];
    $static $method: "jacfwd"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, i32 argnums <- 0) -> TorchTensor[float64];
    $static $method: "hessian"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, bool create_graph <- false, bool vectorize <- true) -> TorchTensor[float64];
    $static $method: "jvp"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, const &TorchTensor[float64] v) -> (TorchTensor[float64] out, TorchTensor[float64] jvp_val);
    $static $method: "vjp"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, const &TorchTensor[float64] v) -> (TorchTensor[float64] out, TorchTensor[float64] vjp_val);
    $static $method: "hvp"(Fn[TorchTensor[float64](&TorchTensor[float64])] func, const &TorchTensor[float64] inputs, const &TorchTensor[float64] v) -> (TorchTensor[float64] out, TorchTensor[float64] hvp_val);
    $static $method: "vmap"(Fn[TorchTensor[Any](&$arr[TorchTensor[Any]])] func, const &$arr[Option[i32]] in_dims <- [], i32 out_dim <- 0) -> Fn[TorchTensor[Any](&$arr[TorchTensor[Any]])];
}
```

## 8.4 `TensorDType` promotion (PyTorch category lattice)

Unlike `NdDType`, `TensorDType` promotion follows PyTorch's **category** rule: categories are ordered `Bool < Integer < Float < Complex`; within the winning category the widest operand wins; a dimensioned tensor beats a zero-dim tensor, which beats a Python scalar, *within the same category only*. Default dtypes: float literals -> `Float32`, integer literals -> `Int64`, complex -> `Complex64` (override with `set_default_dtype`). Verified entries (these differ from the NumPy lattice of 4.4):

| `a` | `b` | `torch_promote_types(a, b)` | NumPy `promote_types` for contrast |
| :--- | :--- | :--- | :--- |
| `Int64` | `Float32` | `Float32` | `Float64` |
| `Int32` | `Float16` | `Float16` | `Float64` |
| `Int8` | `UInt8` | `Int16` | `Int16` |
| `Float16` | `BFloat16` | `Float32` | `Float32` (NumPy has no bfloat16; `ml_dtypes` agrees) |
| `Float32` | `Complex32` | `Complex64` | n/a |
| `Float64` | `Complex64` | `Complex128` | `Complex128` |
| `Bool` | `Int64` | `Int64` | `Int64` |
| tensor `Float32` (dim > 0) | scalar tensor `Float64` (dim 0) | `Float32` | `Float64` |
| tensor `Int32` | Python float `2.5` | `Float32` (default float dtype) | `Float64` |

`Complex32` is a complex of two `Float16` (32 bits total, the conventions' `cmplx-float16`); `Complex64` = `cmplx-float32`; `Complex128` = `cmplx-float64` (naming issue R2-A6-08 of the conventions). `QInt8`/`QUInt8`/`QInt32` do not promote with other dtypes (they require explicit `dequantize`). Integer division `/` of integer tensors yields `Float32` ("true division"), `//` is floor division, `%` takes the sign of the divisor.

## 8.5 Vector-Jacobian rules for the differentiable linear-algebra primitives

For an output `C = f(A, ...)` with incoming cotangent `G = dL/dC` (real case; conjugate-transpose `H` replaces `T` for complex tensors), the engine applies these exact reverse-mode rules (so `TensorAutograd::grad` through `lu`, `inv`, `det`, `solve`, `svd` etc. needs no unrolling of the algorithm):

| Primitive | Reverse rule |
| :--- | :--- |
| `C = A B` | `dA = G B^T`, `dB = A^T G` |
| `C = A^T` | `dA = G^T` |
| `C = trace(A)` | `dA = G * I` |
| `C = inv(A)` | `dA = -A^-T G A^-T` |
| `c = det(A)` | `dA = G * c * A^-T` (for singular `A`, via the adjugate: `G * adj(A)^T`) |
| `c = logabsdet(A)` | `dA = G * A^-T` |
| `X = solve(A, B)` | `dB = A^-T G`, `dA = -dB X^T` |
| `lambda = eigvalsh(A)` (symmetric) | `dA = V diag(G) V^T` |
| `sigma = svdvals(A)` | `dA = U diag(G) V^T` |
| `c = norm_fro(A)` | `dA = G * A / c` (`A != 0`; subgradient `0` at `A = 0`) |
| `c = nuclear_norm(A)` | `dA = G * U V^T` |
| `C = cholesky(A)` | `dA = Phi(C^-T (C^T G_tril) C^-1)` symmetrised, `Phi` halves the diagonal (Murray 2016) |

Forward-mode (`jvp`) is the transposed rule; `jacfwd` costs `n_in` forward passes, `jacrev` costs `n_out` reverse passes (the engine of `jacobian(..., vectorize <- true)` picks `min(n_in, n_out)`); `hvp(f, x, v) = d/d epsilon grad f(x + epsilon v)` is forward-over-reverse and costs about `2..3` gradient evaluations without forming the `n x n` Hessian. `gradcheck` compares the analytic Jacobian to central differences `(f(x + eps e_j) - f(x - eps e_j)) / (2 eps)` with `eps = 1e-6` in `Float64`; it requires `Float64` inputs and rejects lower precision with `ERR_LINALG_PACKAGE_DTYPE_MISMATCH`.

---

# 9. EDGE CASES, MEMORY OWNERSHIP, DETERMINISM & BENCHMARK GUIDANCE

## 9.1 Error Semantics & Edge Cases

| Condition / Operation | Behaviour / `LinalgPackageError` | Notes |
| :--- | :--- | :--- |
| `TorchTensor::view(shape)` on non-contiguous tensor | `Err(LinalgPackageError::ERR_LINALG_PACKAGE_VIEW_INCOMPATIBLE_STRIDES)` | Call `.contiguous()` or `.reshape(shape)` first |
| `TensorDevice::parse("cuda:99")` when unavailable | `Err(LinalgPackageError::ERR_LINALG_PACKAGE_DEVICE_UNAVAILABLE)`; malformed spec -> `ERR_LINALG_PACKAGE_DEVICE_SPEC_INVALID` | Check device count before dispatch |
| `NDArray` / `TorchTensor` NaN/Inf operand in strict mode | `Err(LinalgPackageError::ERR_LINALG_PACKAGE_NAN_OR_INF_DETECTED_IN_OPERAND)` | Audited by `AnomalyDetectionMode` during autograd |
| `solve_mixed_precision_refined` fails to converge | `Err(LinalgPackageError::ERR_LINALG_PACKAGE_MIXED_PRECISION_REFINEMENT_DIVERGED)` | Classical refinement needs `kappa_inf(A) * u_lo < 1` with `u_lo` the unit roundoff of the factorisation precision: `2^-11 = 4.9e-4` for `fp16`/`tf32` (so `kappa < ~2e3`), `2^-8 = 3.9e-3` for `bf16` (`kappa < ~2.6e2`), `2^-24 = 6e-8` for `fp32` (`kappa < ~1.7e7`); beyond that the engine switches to GMRES-IR, and reports this error only if that also stalls (see 6.2) |
| `backward()` on a non-scalar output without `gradient` | `Err(ERR_LINALG_PACKAGE_INVALID_ARGUMENT)` | PyTorch `RuntimeError: grad can be implicitly created only for scalar outputs` |
| second `backward()` without `retain_graph` | `Err(ERR_LINALG_PACKAGE_GRAPH_FREED)` | saved tensors are released after the first pass |
| `x.add_(y)` on a leaf with `requires_grad` | `Err(ERR_LINALG_PACKAGE_IN_PLACE_ON_LEAF)` | wrap in `NoGradGuard` for parameter updates |
| `reshape`/`matmul`/`assign` with incompatible shapes | `Err(ERR_LINALG_PACKAGE_SHAPE_MISMATCH)` (`BROADCAST_INCOMPATIBLE` for elementwise ops) | the message carries both shapes |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `LinalgPackageError` -> `@error_band("E12360..E12379")` (20 of 20 codes used). Variants are `ERR_LINALG_PACKAGE_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 9.2 Memory Ownership, DLPack & Determinism

- **Storage & `$vmem` Ownership**: `UntypedStorage` and `TypedStorage[T]` reference-count their `$vmem` backing (`$tier2_dram` for CPU, `$tier1_vram` for GPU). Views (`view`, `slice`, `transpose`, `to_numpy`, `to_dlpack`) share the underlying storage with zero copy; `DLPackCapsule` transfers ownership safely across Python/C++ FFI boundaries.
- **Thread-Safety & Streams**: `AcceleratorStream` operations are asynchronous on the device queue and must be synchronized (`stream.synchronize()` or `wait_event`) before host readback. `NoGradGuard` / `InferenceModeGuard` are thread-local RAII guards.
- **Determinism**: `AcceleratorMemPool::use_deterministic_algorithms(true)` disables non-deterministic atomic-add scatter/reductions and selects bit-reproducible GEMM tile schedules.

```vetra
$test: "linalg_torch_tensor_and_autograd_smoke" {
    $var: TorchTensor[float64] x <- TorchCreate::tensor([[1.0, 2.0], [3.0, 4.0]], Some(TensorDType::Float64), None, true);
    $var: TorchTensor[float64] y <- x.matmul(&x.t());
    assert_eq(y.shape.dims, [2u, 2u]);
    $var: bool ok <- TensorAutograd::gradcheck(
        fn(&$arr[TorchTensor[float64]] ins) -> $arr[TorchTensor[float64]] { $ret [ins[0].matmul(&ins[0].t())]; },
        &[x]
    );
    assert_true(ok);
}
```

## 9.3 Execution classes (every blocking-looking API)

| API | Class | Notes |
| :--- | :--- | :--- |
| host `NDArray`/`TorchTensor` arithmetic, `matmul`, `einsum`, decompositions | COMPUTE (compute-bound; ASYNC `*_async` twin offloads to `$worker_pool` above `2^22` flops) | never blocks a thread on I/O |
| device-resident tensor ops | ASYNC: enqueue on the current `AcceleratorStream`, return immediately | ordering inside one stream is FIFO |
| `cpu`, `cuda`, `to`, `item`, `tolist`, `to_numpy` (device source) | ASYNC (`*_async` -> `$handle[Result[T, LinalgPackageError]]`); plain name = `$await` | the routine suspends, the worker is free |
| `AcceleratorStream::synchronize`, `AcceleratorEvent::synchronize`, `wait_event`, `wait_stream` | ASYNC (`$handle[()]`); `wait_*` are device-side dependencies, no host wait | |
| `AcceleratorEvent::elapsed_time` | COMPUTE after both events completed; before that `Err(ERR_LINALG_PACKAGE_INVALID_ARGUMENT)` | |
| `UntypedStorage::from_file`, `NDArray::tofile/dump`, `MemMapArray::open/flush` | ASYNC (`$tier5_storage` I/O through `io_uring`/IOCP) | `flush` is the strict durability fence = SYNC-GATE only inside the storage layer; callers see `$handle` |
| `pin_memory`, `share_memory_` | ASYNC (page pinning / shm mapping) | |
| `NoGradGuard`/`EnableGradGuard`/`InferenceModeGuard`/`AnomalyDetectionMode` enter/exit | COMPUTE (thread-local flag flip) | per `$routine`, inherited by spawned routines |
| `backward`, `TensorAutograd::grad/jacobian/hessian/jvp/vjp/hvp/vmap` | COMPUTE on host tensors; ASYNC when any participant is on a device | the graph is freed after the first backward unless `retain_graph` |
| `solve_mixed_precision_refined`, `lu_solve_batched`, `gemm_strided_batched` | ASYNC when operands are device-resident, else COMPUTE | cancellable through `CancelToken` -> `ERR_LINALG_PACKAGE_CANCELLED` |

## 9.4 Additional tests and benchmarks

```vetra
$test: "linalg_dtype_promotion_and_broadcast" {
    assert_eq(promote_types(NdDType::Int8, NdDType::UInt8), NdDType::Int16);
    assert_eq(promote_types(NdDType::Int64, NdDType::UInt64), NdDType::Float64);
    assert_eq(promote_types(NdDType::Int16, NdDType::Float16), NdDType::Float32);
    assert_eq(promote_types(NdDType::Float64, NdDType::Complex64), NdDType::Complex128);
    assert_eq(torch_promote_types(TensorDType::Int64, TensorDType::Float32), TensorDType::Float32);
    assert_eq(broadcast_shape(&[8u, 1u, 6u, 1u], &[7u, 1u, 5u]).unwrap(), [8u, 7u, 6u, 5u]);
    assert_eq(broadcast_shape(&[3u], &[4u]).err().unwrap(), LinalgPackageError::ERR_LINALG_PACKAGE_BROADCAST_INCOMPATIBLE);
    assert_eq(FloatInfo::for_dtype(NdDType::Float32).unwrap().eps, 1.1920928955078125e-7);
    assert_eq(IntInfo::for_dtype(NdDType::Int8).unwrap().min, -128);
}

$test: "linalg_autograd_vjp_rules" {
    # d/dA trace(A B) = B^T, d/dA logabsdet(A) = A^-T
    $var: TorchTensor[float64] A <- TorchCreate::tensor([[2.0, 1.0], [1.0, 3.0]], Some(TensorDType::Float64), None, true);
    $var: TorchTensor[float64] ld <- A.logabsdet();
    ld.backward(None, false, false).unwrap();
    # A^-T = (1/5) [[3, -1], [-1, 2]]
    assert_close(A.grad.unwrap().item(&[0, 0]), 0.6, 1e-12, 1e-15);
    assert_close(A.grad.unwrap().item(&[0, 1]), -0.2, 1e-12, 1e-15);
    assert_eq(ld.backward(None, false, false).err().unwrap(), LinalgPackageError::ERR_LINALG_PACKAGE_GRAPH_FREED);
}

$test: "linalg_mixed_precision_refinement" {
    # Hilbert-like but well-conditioned: kappa ~ 1e2, bf16 factorisation must refine to fp64 accuracy in <= 6 steps
    $var: Mat[float64] A <- Mat::diag_dominant(64u, 99u);
    $var: Vec[float64] b <- Vec::ones(64u);
    $var: (Vec[float64], IterativeRefinementReport) r <- BatchedLinalgDispatcher::solve_mixed_precision_refined_report(&A, &b, 6u).unwrap();
    assert_true(r.1.final_backward_error < 1e-15);
    assert_true(r.1.steps <= 6u);
}

$bench: "linalg_gemm_f64_1024"(iterations: 50, warmup: 5) { }                 # >= 80 % of vendor BLAS on the same core; bit-identical across thread counts
$bench: "linalg_lu_refined_bf16_4096"(iterations: 5, warmup: 1) { }          # reports flops split low/high precision and steps to 1e-16
$bench: "linalg_einsum_bij_bjk_bik"(iterations: 1000, warmup: 50) { }       # contraction-path planning time vs execution time
```

## 9.5 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Notes |
| :--- | :--- | :--- |
| NumPy `ndarray`, `numpy.linalg`, `numpy.ma`, `numpy.memmap`, `numpy.random.Generator` | `NDArray[T]`, `$std::linalg::*`, `MaskedArray[T]`, `MemMapArray[T]`, `RandomGenerator` | NEP 50 weak scalars; value-lattice promotion (4.4) |
| NumPy `seterr`/`errstate`/`finfo`/`iinfo` | `ErrState::seterr`, `seterr_scoped`, `FloatInfo`, `IntInfo` | per-routine, not process-global |
| PyTorch `torch.Tensor`, `torch.empty/zeros/arange/linspace`, `.to(device)`, `.view/.reshape/.contiguous` | `TorchTensor[T]`, `TorchCreate`, `to`, `view`, `reshape`, `contiguous` | device transfers are ASYNC (9.3) |
| `torch.autograd.grad/backward`, `torch.func.jacrev/jacfwd/hessian/vmap/jvp/vjp`, `torch.autograd.gradcheck` | `TensorAutograd` (8.3, 8.5) | pure tensor math; no `nn.Module` |
| `torch.cuda.Stream/Event`, `torch.set_float32_matmul_precision`, `torch.use_deterministic_algorithms` | `AcceleratorStream/Event`, `AcceleratorMemPool::*` | |
| Eigen `Matrix`, `Map`, `Array`; Armadillo; Blaze | `Mat[T]`, views, `NDArray` | column vs row major is explicit in `StorageLayout` |
| LAPACK/BLAS (`dgesv`, `dgemm`, `dgetrf`), MKL, OpenBLAS, cuBLAS/cuSOLVER (`cublasGemmStridedBatchedEx`), MAGMA mixed-precision (`dsgesv`) | `lu_solve_batched`, `gemm_strided_batched`, `solve_mixed_precision_refined` | `dsgesv` = fp32 LU + fp64 refinement; generalised to fp16/bf16 |
| Java EJML/ND4J/Commons Math `RealMatrix`, Rust `nalgebra`/`ndarray`/`faer` | `Mat[T]`, `NDArray[T]` | |
| JAX `jax.numpy`, `jax.vmap/grad/jacfwd` | `NDArray`, `TensorAutograd` | |

## 9.6 Not provided (conscious omissions)

| Upstream feature | Reason |
| :--- | :--- |
| NumPy object arrays executing arbitrary Python callables per element | `ObjectRef` dtype stores opaque handles only; no embedded interpreter, no GIL |
| `numpy.matrix` (deprecated 2-D subclass) | superseded by `NDArray` + `matmul`; `*` is always elementwise |
| `torch.nn`, `torch.optim`, `torch.utils.data` | live in `$std::ml` / `$std::dl`; this package is pure matrix/tensor math |
| `torch.jit`/`torch.compile` tracing | compilation is the Vetra compiler's `$pl`/WUBE job, not a tensor-library API |
| Pickle-based `ndarray.dump` with arbitrary code execution | `dump` writes the safe `.npy` container only (no code objects) |
