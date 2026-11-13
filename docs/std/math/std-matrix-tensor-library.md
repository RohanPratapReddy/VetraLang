# STANDARD MATRIX, LINEAR ALGEBRA, TENSOR & POLYNOMIAL PACKAGE ($std::linalg / $std::numpy / $std::torch / pkg: std-linalg)

- **NOTE**: This specification defines the **`std-linalg` (`$std::linalg`, aliased as `$std::numpy` for N-D arrays and `$std::torch` for matrix & tensor core/device/storage/autograd parity) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.linalg" get .`, and aliased automatically inside [`$std::advmath`](std-advanced-math-library.md) as `$std::advmath::linalg`, `$std::advmath::tensors`, and `$std::advmath::poly`).
- **NOTE**: **`std-linalg`** is structured as a modular **5-file Standard Library Package Collection** providing complete **Python NumPy & SciPy (`numpy`, `numpy.linalg`, `numpy.polynomial`, `numpy.random`, `numpy.ma`, `numpy.strings`, `scipy.linalg`, `scipy.linalg.interpolative`, `scipy.sparse`, `scipy.sparse.linalg`, `scipy.sparse.csgraph`, `scipy.ndimage`)** plus **PyTorch Matrix & Tensor (`torch.Tensor`, `Storage`/`UntypedStorage`, `device`/`layout`/`memory_format`, accelerator streams/events, mathematical tensor autograd/`Function`/`jacobian`/`hessian`/`vjp`/`jvp`/`vmap`, `torch.linalg`, `torch.sparse`, and specialized nested/masked/named/quantized tensor layouts — strictly scoped to matrix and tensor algebra without `nn.Module` or neural network layers)** parity alongside Vetra's hardware-native `$vmem`, `AVX-512`/`AMX`/`SVE2`, and GPU `WMMA` tensor cores. Companion SciPy modules (`scipy.spatial`, `scipy.cluster`, `scipy.interpolate`, `scipy.optimize`, `scipy.odr`, `scipy.integrate`, `scipy.differentiate`, `scipy.special`, `scipy.stats`, `scipy.fft`, `scipy.signal`, `scipy.constants`) live in the tightly coupled [`$std::advmath`](std-advanced-math-library.md), [`$std::transforms`](std-transforms-library.md), [`$std::signals`](std-signals-library.md), and [`$std::science`](../science/std-science-library.md) standard packages. For labeled tabular `DataFrame`/`Series` operations backed by `$std::linalg` matrices & tensors (`to_matrix`, `to_tensor`, `DataFrame.from_matrix`), see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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

## 1. Package File Collection Layout (`std-linalg`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) | Package Umbrella (`$std::linalg`) | `$pkg` manifest, `StorageLayout`, `SparseFormat`, `PivotStrategy`, `MatrixCondReport`, `$stmac: linalg_tensor_pipeline_fsm`, unified `$export`, 4 end-to-end worked examples |
| **2** | [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) | `vectors`, `matrices` | Vector norms, `dot_product`, `cross_product` (3D/7D/2D wedge), triple products, `inner_product_metric`, `outer_product`, Gram–Schmidt/Householder/Givens; Matrix creations (`toeplitz`, `vandermonde`, `hilbert`, `CSR`/`CSC`/`COO`), indexing/slicing/masks/`ViewMut`, `add`/`sub`/`mul`/`inv`/`div`/`pinv`, Kronecker/Khatri–Rao, `expm`/`logm`/`sqrtm`, Sylvester/Lyapunov |
| **3** | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) | `decompositions`, `systems` | Gaussian (`NoPivot`/`Partial`/`Complete`/`Rook`), **Gauss–Jordan `RREF`**, `REF`, Four Subspaces, `thomas_tdma`, sparse iterative (`CG`/`PCG`/`GMRES`/`BiCGSTAB`/`MINRES`/`LSQR`); `lu`, `cholesky`, `ldlt_bunch_kaufman`, `qr`/`lq`/`rq`, `hessenberg`, `schur`, `qz_generalized`, `eig`/`eigh`/`eigs`/`JCF`, `svd`/`rsvd`/`gsvd`, **Moore–Penrose `pinv`**, `jacobian_matrix`/`hessian_matrix`, Polar & $SO(3)/SE(3)$ transformations/compositions |
| **4** | [`std-linalg-tensors-library.md`](std-linalg-tensors-library.md) | `tensors` | Arbitrary-rank `Tensor[T, R]` & `DynTensor[T]` (Dense/Sparse `COO`/`CSF`), slicing/broadcasting/mode-$n$ unfolding, elementwise `add`/`sub`/`mul`/`div`/`pow`, `matmul`/`tensordot`/`einsum` optimal contraction path, outer/Kronecker/Khatri–Rao/Face-Splitting/`wedge_product`/Hodge $\star$, **`tensor_inv` / `tensor_solve` / `tensor_pinv` / Kilmer–Martin `t_product`**, metric index contractions, Cayley hyperdeterminant, **`cp_parafac`**, **`tucker_hosvd`**, **`tensor_train_svd`**, $Z$/$H$-eigenvalues |
| **5** | [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) | `poly` | Univariate `Poly[T]` & Multivariate `MultiPoly[T]` (Power, Chebyshev $T_n$, Legendre $P_n$, Hermite $H_n$, Laguerre $L_n$, Bernstein, Newton bases), `add`/`sub`/`mul` (Karatsuba/FFT/`NTT`)/`divmod`/`pow`/compose/`polyval_matrix`, `deriv`/`integ`, **`gcd`/`lcm`/`xgcd`**, Sylvester **`resultant`/`discriminant`**, Yun square-free, **`partial_fractions`**, `PolyRational`, `polyfit`, roots bridge, **`groebner_basis`**, **`characteristic_poly`/`minimal_poly`** |

## 2. Declarative `$pkg` Manifest & Prelude Registration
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
    LinalgHardwareBackend, MixedPrecisionGemmConfig, BatchedLinalgDispatcher, LinalgPackageError,
    $state_linalg_pkg_idle, $state_linalg_pkg_backend_probed, $state_linalg_pkg_workspace_pinned, $state_linalg_pkg_batched_executing,
    $state_linalg_pkg_iterative_refining, $state_linalg_pkg_verified_complete, $state_linalg_pkg_nan_or_oom_fault, LinalgPackageCoordinatorStateMachine,
    dispatch_mixed_precision_gemm
};
```

---

# 7. NUMPY CORE `NDArray`, DTYPES, `UFunc`, MASKED ARRAYS, `memmap`, VECTOR STRINGS & `random.Generator` (`$std::numpy` / `$std::linalg`)

## 1. Core `NDArray`, DType Introspection (`finfo`/`iinfo`) & IEEE-754 Error State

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

## 2. Universal Functions (`UFunc`), Scalar/Vector Math, Windows & Functional Helpers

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

## 3. Masked Arrays (`$std::linalg::ma`), Memory-Mapped Files (`MemMapArray`), Vector Strings & `random.Generator`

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

---

# 4. END-TO-END WORKED EXAMPLES

## 1. Example 1 — Vector Metric Inner/Cross/Outer, Matrix Slicing, Gauss–Jordan `RREF` & Moore–Penrose `pinv`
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

## 2. Example 2 — Generalized Eigenvalues, Jacobians & $SE(3)$ Rigid Transformation Composition
```vetra
at $env:$path::$default <- "std.linalg.decompositions" get .

$var: EigenResult modal <- eig_generalized(&stiffness_K, &mass_M);
$var: Mat[float64] J_kin <- jacobian_matrix(forward_kinematics_fn, &joint_angles_q);
$var: TransformSE3 T_ee <- compose_transforms([T_base_shoulder, T_shoulder_elbow, T_elbow_wrist]);
```

## 3. Example 3 — Rank-4 Tensor Operations (`add`/`mul`/`div`/`inv`/`einsum`, Wedge & `HOSVD` / `TT-SVD`)
```vetra
at $env:$path::$default <- "std.linalg.tensors" get .

$var: Tensor[float64, 4] T_sum <- (T_a + T_b) / (T_scale + 1e-8);
$var: Tensor[float64, 4] T_inv <- tensor_inv(&K_4th_order, contracted_ind <- 2u);
$var: Tensor[float64, 2] C_ein <- einsum("bij,bjk->bik", [&batched_A, &batched_B]);
$var: TuckerResult hosvd <- tucker_hosvd(&video_vol_4d, ranks <- [16u, 32u, 32u, 8u]);
$var: TensorTrainResult tt <- tensor_train_svd(&high_dim_T, rel_eps <- 1e-6);
```

## 4. Example 4 — Chebyshev Polynomial `mul`/`divmod`/`xgcd`, Sylvester `resultant` & Matrix Minimal Poly
```vetra
at $env:$path::$default <- "std.linalg.poly" get .

$var: Poly[float64] P <- Poly::from_coeffs([1.0, -3.0, 2.0, -5.0], PolyBasis::PowerMonomial);
$var: Poly[float64] Q <- Poly::from_coeffs([1.0, 0.0, -1.0], PolyBasis::PowerMonomial);
$var: (Poly[float64] quo, Poly[float64] rem) <-- P.divmod(&Q);
$var: (Poly[float64] g, Poly[float64] u, Poly[float64] v) <-- xgcd(&P, &Q);
$var: Poly[float64] char_p <- characteristic_poly(&A_4x4);
$var: Mat[float64] zero_verify <- char_p.polyval_matrix(&A_4x4); # Cayley-Hamilton: p(A) == 0!
```

---

# 5. HARDWARE ACCELERATION BACKENDS, MIXED-PRECISION ITERATIVE REFINEMENT & BATCHED DISPATCH (`$std::linalg::dispatch`)

## 1. Unified CPU SIMD (`AVX-512`/`AMX`/`SVE2`) & GPU Tensor Core (`WMMA`/`MMA`) Dispatch
- **Mixed-Precision Iterative Refinement (`MixedPrecisionGemmConfig`)**: Factorizes $PA = LU$ or $A = LL^T$ in ultra-fast `fp16` / `bf16` / `tf32` on Tensor Cores ($8\times$ throughput) and performs residual calculation $r = b - Ax$ (`fp64`) + defect correction $A d = r$ to recover full IEEE-754 `float64` ($10^{-16}$) accuracy!
- **Strided Batched Linear Algebra (`BatchedLinalgDispatcher`)**: Executes $10^4+$ independent small/medium `GEMM`, `LU`, `Cholesky`, `QR`, or `SVD` problems simultaneously in a single zero-launch-overhead GPU/SIME kernel (`gemm_strided_batched`, `solve_batched`, `svd_batched`).

```vetra
$enum: LinalgHardwareBackend { AutoDetectOptimal, CpuAvx512Fma, CpuAmxTile, ArmSve2sme, GpuTensorCoreWmma, DistributedScaLapack }
@error_band("E12360..E12379")
$enum: LinalgPackageError    { WorkspaceAllocationFailed, NaNOrInfDetectedInOperand, MixedPrecisionRefinementDiverged }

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

---

# 6. UNIFIED `std-linalg` COORDINATOR PIPELINE & FORMAL `$stmac` SPECIFICATION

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

$stmac: LinalgPackageCoordinatorStateMachine {
    $states: {
        $state_linalg_pkg_idle,
        $state_linalg_pkg_backend_probed,
        $state_linalg_pkg_workspace_pinned,
        $state_linalg_pkg_batched_executing,
        $state_linalg_pkg_iterative_refining,
        $state_linalg_pkg_verified_complete,
        $state_linalg_pkg_nan_or_oom_fault
    };
    $initial: $state_linalg_pkg_idle;
    $terminal: { $state_linalg_pkg_verified_complete, $state_linalg_pkg_nan_or_oom_fault };

    $trans: $state_linalg_pkg_idle -> $state_linalg_pkg_backend_probed : "probe_simd_amx_and_gpu_wmma";
    $trans: $state_linalg_pkg_backend_probed -> $state_linalg_pkg_nan_or_oom_fault : "operand_contains_nan_or_workspace_oom";
    $trans: $state_linalg_pkg_backend_probed -> $state_linalg_pkg_workspace_pinned : "pin_scratchpad_in_vmem_tier";
    $trans: $state_linalg_pkg_workspace_pinned -> $state_linalg_pkg_batched_executing : "launch_tiled_kernel_or_batched_solve";
    $trans: $state_linalg_pkg_batched_executing -> $state_linalg_pkg_iterative_refining : "compute_fp64_residual_defect";
    $trans: $state_linalg_pkg_iterative_refining -> $state_linalg_pkg_verified_complete : "backward_error_at_machine_epsilon";
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "dispatch_mixed_precision_gemm"(&Mat[float64] A, &Mat[float64] B) -> Result[Mat[float64], LinalgPackageError] {
    $ret Ok(A.matmul(B));
}
```

---

# 8. PYTORCH TENSOR CORE, STORAGE, DEVICES, STREAMS & MATH AUTOGRAD (`$std::linalg::torch` / `$std::torch`)

> **Domain Boundary**: Exhaustive PyTorch Matrix & Tensor runtime parity (`torch.Tensor`, `Storage`, `device`, `layout`, `memory_format`, accelerator streams/events, mathematical tensor `autograd` & `torch.func` Jacobians/Hessians/JVP/VJP/`vmap`) — strictly pure matrix/tensor mathematics with zero NN module/layer/parameter/optimizer constructs.

## 1. Devices, Memory Formats, Tensor DTypes & Storage (`UntypedStorage` / `TypedStorage`)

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

## 2. Core `TorchTensor[T]` (`torch.Tensor`), Creation (`TorchCreate`) & Streams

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

## 3. Mathematical Tensor Autograd & `torch.func` Transforms (`$std::linalg::torch_autograd`)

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

---

# 9. EDGE CASES, MEMORY OWNERSHIP, DETERMINISM & BENCHMARK GUIDANCE

## 1. Error Semantics & Edge Cases

| Condition / Operation | Behaviour / `LinalgPackageError` | Notes |
| :--- | :--- | :--- |
| `TorchTensor::view(shape)` on non-contiguous tensor | `Err(LinalgPackageError::WorkspaceAllocationFailed)` | Call `.contiguous()` or `.reshape(shape)` first |
| `TensorDevice::parse("cuda:99")` when unavailable | `Err(LinalgPackageError::WorkspaceAllocationFailed)` | Check device count before dispatch |
| `NDArray` / `TorchTensor` NaN/Inf operand in strict mode | `Err(LinalgPackageError::NaNOrInfDetectedInOperand)` | Audited by `AnomalyDetectionMode` during autograd |
| `solve_mixed_precision_refined` fails to converge | `Err(LinalgPackageError::MixedPrecisionRefinementDiverged)` | Occurs when `cond_2 > 1 / sqrt(eps_fp16)` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `LinalgPackageError` -> `@error_band("E12360..E12379")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 2. Memory Ownership, DLPack & Determinism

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

