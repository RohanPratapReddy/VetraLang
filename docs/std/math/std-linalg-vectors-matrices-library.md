# LINALG PACKAGE MEMBER: VECTORS & MATRICES — CREATION, SLICING & ALGEBRA ($std::linalg::vectors, matrices)

- **NOTE**: Member #2 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::vectors`, `$std::linalg::matrices`, `$std::linalg::structured`, `$std::linalg::sparse` (full `scipy.sparse` 7-format parity), `$std::linalg::csgraph` (full `scipy.sparse.csgraph` parity), and low-level BLAS/LAPACK bridges. For high-level property graphs, DAG/flow/community/matching algorithms, specialized trees, and graph/tree store formats, see [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md) and [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (round 2)**: every error is the typed `$enum` [`LinalgMatrixError`](#10-error-model-linalgmatrixerror-band-e12340e12359) (`@error_band("E12340..E12359")`, variants `ERR_LINALG_MATRIX_*`); bare variant names and `$string` errors of the earlier draft are retired. Receivers keep the dominant `$self_ref` / `$mut self` form (owner has not chosen the final notation; gap `R2-D4-01`). Execution classes are stated in section 6.

## Table of contents

1. Vector spaces, products & orthonormalization
2. Matrix creation, indexing, slicing & arithmetic; sparse formats, `csgraph`, BLAS/LAPACK introspection, PyTorch matrix ops
3. Structured matrices & conditioning
4. Tiled BLAS-3 / AMX kernel pipeline & `$stmac`
5. Missing structs, edge cases & smoke test
6. Execution model, tier policy & numeric contracts
7. Algorithms, cost table, norms & matrix functions (special matrices, `MatExt`)
8. BLAS level 1/2/3 bridge
9. Sparse formats in depth & `csgraph` completion
10. Error model (`LinalgMatrixError`)
11. Migration table
12. Golden tests & benchmarks
13. Cross-references

---

# 1. VECTOR SPACES, PRODUCTS & ORTHONORMALIZATION (`$std::linalg::vectors`)

- Covers dense, strided, and sparse real/complex vectors (`Vec[T]`, `SparseVec[T]`), with full Euclidean, weighted metric ($G$-inner product), exterior wedge, 3D/7D cross, outer dyadic product, projection, and orthogonalization algorithms:

| Vector Operation | Mathematical Definition | Capabilities & Notes |
| :--- | :--- | :--- |
| **Dot Product (`dot_product`)** | $\mathbf{u}\cdot\mathbf{v} = \sum_i u_i v_i$ (or $\sum_i \overline{u_i} v_i$ conjugate `cdot`) | AVX-512 / SVE2 compensated FMA reduction |
| **Generic Inner Product (`inner_product_metric`)**| $\langle \mathbf{u}, \mathbf{v} \rangle_G = \mathbf{u}^H G \mathbf{v}$ | Supports Riemannian metric tensor $G \succ 0$, diagonal weights, or Sobolev $H^1$ inner products |
| **Cross Product (`cross_product`)** | 3D ($\mathbb{R}^3$), 7D octonionic ($\mathbb{R}^7$), & 2D scalar determinant ($u_x v_y - u_y v_x$) | Zero-branch SIMD 3-element shuffle + triple scalar/vector product |
| **Outer / Dyadic Product (`outer_product`)** | $(\mathbf{u}\otimes\mathbf{v})_{ij} = u_i v_j$ (conjugate Hermitian $u_i \overline{v_j}$) | Materializes rank-1 $m\times n$ matrix or lazy rank-1 operator |
| **Norms & Angles (`norm`, `angle_between`)** | $\|\mathbf{u}\|_1$, $\|\mathbf{u}\|_2$, $\|\mathbf{u}\|_\infty$, $\|\mathbf{u}\|_p$, $\|\mathbf{u}\|_G$ | Overflow-safe scaled hypot reduction |
| **Orthogonalization (`gram_schmidt`)** | Classical GS, **Modified GS (MGS)**, **MGS with Reorthogonalization**, **Householder QR** | Returns orthonormal basis $Q$ spanning $\text{span}\{\mathbf{v}_1,\dots,\mathbf{v}_k\}$ |

```vetra
$cls: "Vec[T]" {
    $mtd: "from"(&$arr[T] data) -> Vec[T];
    $mtd: "zeros"(u64 len) -> Vec[T];
    $mtd: "ones"(u64 len) -> Vec[T];
    $mtd: "linspace"(float64 start, float64 stop, u64 count) -> Vec[float64];
    $mtd: "basis_e"(u64 len, u64 unit_idx) -> Vec[T];
    $mtd: "norm"($self_ref, float64 p <- 2.0) -> float64;
    $mtd: "normalize"($self_ref) -> Vec[T];
    $mtd: "slice"($self_ref, $range[i64] r, i64 step <- 1) -> VecView[T];
}

$fn:"dot_product"[T](&Vec[T] u, &Vec[T] v) -> T;
$fn:"hermitian_dot"[T](&Vec[T] u, &Vec[T] v) -> T; # Conj(u)^T * v
$fn:"inner_product_metric"[T](&Vec[T] u, &Vec[T] v, &Mat[T] metric_G) -> T;
$fn:"cross_product"[T](&Vec[T] u, &Vec[T] v) -> Vec[T];
$fn:"scalar_triple_product"[T](&Vec[T] a, &Vec[T] b, &Vec[T] c) -> T;
$fn:"vector_triple_product"[T](&Vec[T] a, &Vec[T] b, &Vec[T] c) -> Vec[T];
$fn:"outer_product"[T](&Vec[T] u, &Vec[T] v) -> Mat[T];
$fn:"project_onto"[T](&Vec[T] v, &Vec[T] onto_u) -> Vec[T];
$fn:"modified_gram_schmidt"[T](&$arr[Vec[T]] cols, bool reorthogonalize <- true) -> Mat[T];
$fn:"householder_reflector"[T](&Vec[T] x) -> (Vec[T] v_house, T beta);
$fn:"givens_rotation"(float64 a, float64 b) -> (float64 cos_c, float64 sin_s, float64 r);
```

---

# 2. MATRIX CREATIONS, INDEXING, SLICING & FULL ARITHMETIC (`$std::linalg::matrices`)

## 2.1 Special Matrix Constructors & Sparse Formats
- **Structured Creations**: `zeros`, `ones`, `full`, `eye` / identity $I_n$, `diag` / `diag_offset(k)`, `tridiag`, `block_diag`, `from_rows`/`from_cols`, `vandermonde` ($V_{ij} = x_i^{N-1-j}$ or ascending), `toeplitz(col, row)`, `hankel(col, row)`, `circulant`, `hilbert` ($1/(i+j-1)$), `pascal`, `hadamard` (Sylvester $2^k$), `companion(poly_coeffs)`, `orthogonal_random` (Haar measure QR).
- **Zero-Copy Indexing & Slicing**: Row/col single index `A[i, j]`, negative wrap `A[-1, :]`, strided range slicing `A.slice(r0..r1:sr, c0..c1:sc)`, boolean mask filtering `A.mask_rows(&bool_vec)`, fancy index arrays, non-owning mutable submatrix views `MatViewMut[T]`, `transpose` ($A^T$), conjugate `adjoint` ($A^H$), `reshape`, `triu`/`tril`, `hstack`/`vstack`/`tile`.

## 2.2 Elementwise, Matrix & Exponential Matrix Operations
- **Elementwise Arithmetic**: `add` ($A+B$), `sub` ($A-B$), `hadamard_mul` ($A \odot B$), `elem_div` ($A \oslash B$, guarded `safe_div`), scalar broadcast (`+`, `-`, `*`, `/`), `elem_pow`.
- **Linear Matrix Operations**: **`matmul`** (`A @ B` BLAS GEMM), **`matpow(A, k)`** (binary exponentiation in $O(\log|k|)$, negative $k$ uses $A^{-1}$), **`inv(A)`** (exact $A^{-1}$ via LU/Cholesky), **`left_div(A, B)`** ($A \backslash B = A^{-1}B$ solved without explicitly inverting!), **`right_div(B, A)`** ($B / A = BA^{-1}$), `det`, `slogdet`, `trace`, `rank`, `nullity`, `cond_report`, **`kron` ($A \otimes B$ Kronecker Product)**, **`kronecker_sum` ($A \oplus B$)**, **`khatri_rao`** (column-wise Kronecker).
- **Matrix Functions**: **`expm`** ($e^A$ Padé `[13/13]` Scaling & Squaring), **`logm`** ($\log A$ inverse Scaling & Squaring / Schur-Parlett), **`sqrtm`** ($A^{1/2}$ Denman–Beavers / Schur), **`signm`** ($\text{sign}(A)$), and Continuous **Sylvester (`A X + X B = Q`)** & **Lyapunov** solvers.

```vetra
$cls: "Mat[T]" {
    # Creations
    $mtd: "zeros"(u64 r, u64 c) -> Mat[T];
    $mtd: "ones"(u64 r, u64 c) -> Mat[T];
    $mtd: "eye"(u64 n, u64 m <- 0u) -> Mat[T];
    $mtd: "full"(u64 r, u64 c, T val) -> Mat[T];
    $mtd: "diag"(&Vec[T] d, i64 k_offset <- 0) -> Mat[T];
    $mtd: "tridiag"(&Vec[T] sub, &Vec[T] main_d, &Vec[T] sup) -> Mat[T];
    $mtd: "block_diag"(&$arr[Mat[T]] blocks) -> Mat[T];
    $mtd: "vandermonde"(&Vec[T] x, u64 deg_N, bool increasing <- false) -> Mat[T];
    $mtd: "toeplitz"(&Vec[T] first_col, &Vec[T] first_row) -> Mat[T];
    $mtd: "hankel"(&Vec[T] first_col, &Vec[T] last_row) -> Mat[T];
    $mtd: "circulant"(&Vec[T] first_col) -> Mat[T];
    $mtd: "hilbert"(u64 n) -> Mat[float64];
    $mtd: "hadamard"(u64 n) -> Result[Mat[float64], LinalgMatrixError];     # n = 2^k else ERR_LINALG_MATRIX_INVALID_PARAMETER
    $mtd: "from_rows"(&$arr[$arr[T]] rows) -> Result[Mat[T], LinalgMatrixError];     # ragged rows: ERR_LINALG_MATRIX_DIMENSION_MISMATCH
    $mtd: "from_cols"(&$arr[$arr[T]] cols) -> Result[Mat[T], LinalgMatrixError];
    $mtd: "companion"(&$arr[T] monic_desc_coeffs) -> Mat[T];

    # Indexing, Slicing & Structural Views
    $fn:"at"($self_ref, i64 r, i64 c) -> T;
    $fn:"slice"($self_ref, $range[i64] rows, $range[i64] cols, i64 row_step <- 1, i64 col_step <- 1) -> MatView[T];
    $fn:"slice_mut"($mut self, $range[i64] rows, $range[i64] cols) -> MatViewMut[T];
    $fn:"mask_rows"($self_ref, &$arr[bool] mask) -> Mat[T];
    $fn:"transpose"($self_ref) -> Mat[T];
    $fn:"adjoint_hermitian"($self_ref) -> Mat[T];
    $fn:"triu"($self_ref, i64 k <- 0) -> Mat[T];
    $fn:"tril"($self_ref, i64 k <- 0) -> Mat[T];

    # Core Matrix Arithmetic & Properties
    $fn:"add"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"sub"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"hadamard_mul"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"elem_div"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"matmul"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"matpow"($self_ref, i64 power_k) -> Mat[T];
    $fn:"inv"($self_ref) -> Result[Mat[T], LinalgMatrixError];
    $fn:"left_div"($self_ref, &Mat[T] rhs_b) -> Mat[T];   # Solves self * X = rhs_b
    $fn:"right_div"($self_ref, &Mat[T] denom_A) -> Mat[T];# Solves X * denom_A = self
    $fn:"det"($self_ref) -> T;
    $fn:"trace"($self_ref) -> T;
    $fn:"rank"($self_ref, float64 tol <- -1.0) -> u64;     # tol < 0: sigma_max * max(m, n) * eps
    $fn:"cond_report"($self_ref) -> MatrixCondReport;
}

$cls: "MatrixSpecialOps" {
    $mtd: "kron"[T](&Mat[T] A, &Mat[T] B) -> Mat[T];
    $mtd: "kronecker_sum"[T](&Mat[T] A, &Mat[T] B) -> Mat[T];
    $mtd: "khatri_rao"[T](&Mat[T] A, &Mat[T] B) -> Mat[T];
    $mtd: "multi_dot"(&$arr[Mat[float64]] arrays) -> Mat[float64];
    $mtd: "vector_norm"(&Vec[float64] x, float64 ord <- 2.0) -> float64;
    $mtd: "matrix_norm"(&Mat[float64] A, str ord <- "fro") -> float64; # "fro", "nuc", "1", "-1", "2", "-2", "inf", "-inf"
    $mtd: "slogdet"(&Mat[float64] A) -> (float64 sign, float64 logabsdet);
    # Complete SciPy Matrix Functions (Padé / Schur-Parlett / Denman-Beavers)
    $mtd: "expm"(&Mat[float64] A) -> Mat[float64];
    $mtd: "logm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "sqrtm"(&Mat[float64] A, u32 blocksize <- 0u) -> Mat[cmplx-float64];     # blocksize 0 = automatic
    $mtd: "cosm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "sinm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "tanm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "coshm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "sinhm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "tanhm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "signm"(&Mat[float64] A) -> Mat[float64];
    $mtd: "funm"(&Mat[float64] A, Fn[cmplx-float64(cmplx-float64)] scalar_fn) -> (Mat[cmplx-float64] res, float64 errest);
    $mtd: "fractional_matrix_power"(&Mat[float64] A, float64 t) -> Mat[cmplx-float64];
    $mtd: "expm_frechet"(&Mat[float64] A, &Mat[float64] E, str method <- "SPS") -> (Mat[float64] expm_A, Mat[float64] frechet_E);
    $mtd: "expm_cond"(&Mat[float64] A) -> float64;
    $mtd: "solve_sylvester"(&Mat[float64] A, &Mat[float64] B, &Mat[float64] Q) -> Mat[float64]; # AX + XB = Q
    # Full SciPy Special Matrix Builders
    $mtd: "convolution_matrix"(&Vec[float64] a, u64 n, str mode <- "full") -> Mat[float64];
    $mtd: "dft"(u64 n, Option[str] scale <- None) -> Mat[cmplx-float64];
    $mtd: "fiedler"(&Vec[float64] a) -> Mat[float64];
    $mtd: "fiedler_companion"(&Vec[float64] a) -> Mat[float64];
    $mtd: "helmert"(u64 n, bool full <- false) -> Mat[float64];
    $mtd: "invhilbert"(u64 n, bool exact <- false) -> Mat[float64];
    $mtd: "leslie"(&Vec[float64] f, &Vec[float64] s) -> Mat[float64];
    $mtd: "pascal"(u64 n, str kind <- "symmetric", bool exact <- true) -> Mat[float64];
    $mtd: "invpascal"(u64 n, str kind <- "symmetric", bool exact <- true) -> Mat[float64];
    $mtd: "orthogonal_random"(u64 dim) -> Mat[float64];
}

# Complete scipy.sparse ($std::linalg::sparse) — All 7 Formats & Graph Algorithms ($std::linalg::csgraph)
@error_band("E13690..E13709", discr: "external")
$enum: SparseWarning { SparseEfficiencyWarning, NegativeCycleError }

# Canonical 7 Sparse Formats (both modern `*_array` and matrix `*_matrix` views):
# BsrArray / BsrMatrix (Block Sparse Row), CooArray / CooMatrix (Coordinate),
# CscArray / CscMatrix (Compressed Sparse Column), CsrArray / CsrMatrix (Compressed Sparse Row),
# DiaArray / DiaMatrix (Diagonal), DokArray / DokMatrix (Dictionary Of Keys), LilArray / LilMatrix (List of Lists)
$cls: "SparseMat[T]" {
    $field: SparseFormat fmt;
    $field: u64 rows; $field: u64 cols;
    $mtd: "from_coo"(u64 rows, u64 cols, &$arr[u64] r_idx, &$arr[u64] c_idx, &$arr[T] vals, SparseFormat target <- SparseFormat::CSR) -> SparseMat[T];
    $mtd: "tocsr"($self_ref) -> SparseMat[T];    $mtd: "tocsc"($self_ref) -> SparseMat[T];
    $mtd: "tocoo"($self_ref) -> SparseMat[T];    $mtd: "tobsr"($self_ref, Option[(u64, u64)] blocksize) -> SparseMat[T];
    $mtd: "todia"($self_ref) -> SparseMat[T];    $mtd: "todok"($self_ref) -> SparseMat[T];
    $mtd: "tolil"($self_ref) -> SparseMat[T];
    $mtd: "toarray"($self_ref) -> Mat[T];        $mtd: "todense"($self_ref) -> Mat[T];
    $mtd: "diagonal"($self_ref, i64 k <- 0) -> Vec[T];
    $mtd: "setdiag"($mut self, &Vec[T] values, i64 k <- 0) -> void;
    $mtd: "sum_duplicates"($mut self) -> void;    $mtd: "eliminate_zeros"($mut self) -> void;
    $mtd: "sort_indices"($mut self) -> void;      $mtd: "prune"($mut self) -> void;
    $mtd: "multiply"($self_ref, &SparseMat[T] other) -> SparseMat[T];
    $mtd: "power"($self_ref, u64 n) -> SparseMat[T];
    $mtd: "spmv"($self_ref, &Vec[T] x) -> Vec[T];
    $mtd: "spmm"($self_ref, &Mat[T] B) -> Mat[T];
    $mtd: "to_dense"($self_ref) -> Mat[T];
}

$cls: "SparseBuilders" {
    $mtd: "eye_array"(u64 m, Option[u64] n, i64 k <- 0, SparseFormat fmt <- SparseFormat::CSR) -> SparseMat[float64];
    $mtd: "identity"(u64 n, SparseFormat fmt <- SparseFormat::CSR) -> SparseMat[float64];
    $mtd: "diags_array"(&$arr[Vec[float64]] diagonals, &$arr[i64] offsets <- [0], Option[(u64, u64)] shape <- None) -> SparseMat[float64];
    $mtd: "spdiags"(&Mat[float64] data, &$arr[i64] diags, u64 m, u64 n) -> SparseMat[float64];
    $mtd: "kron"(&SparseMat[float64] A, &SparseMat[float64] B, Option[SparseFormat] fmt <- None) -> SparseMat[float64];
    $mtd: "kronsum"(&SparseMat[float64] A, &SparseMat[float64] B) -> SparseMat[float64];
    $mtd: "block_array"(&$arr[$arr[Option[SparseMat[float64]]]] blocks) -> SparseMat[float64];
    $mtd: "block_diag"(&$arr[SparseMat[float64]] mats) -> SparseMat[float64];
    $mtd: "bmat"(&$arr[$arr[Option[SparseMat[float64]]]] blocks) -> SparseMat[float64];
    $mtd: "hstack"(&$arr[SparseMat[float64]] blocks) -> SparseMat[float64];
    $mtd: "vstack"(&$arr[SparseMat[float64]] blocks) -> SparseMat[float64];
    $mtd: "random_array"((u64, u64) shape, float64 density <- 0.01, Option[u64] rng <- None) -> SparseMat[float64];
    $mtd: "tril"(&SparseMat[float64] A, i64 k <- 0) -> SparseMat[float64];
    $mtd: "triu"(&SparseMat[float64] A, i64 k <- 0) -> SparseMat[float64];
    $mtd: "find"(&SparseMat[float64] A) -> ($arr[u64] row, $arr[u64] col, $arr[float64] val);
    $mtd: "save_npz"(str file, &SparseMat[float64] matrix, bool compressed <- true) -> Result[void, LinalgMatrixError];
    $mtd: "load_npz"(str file) -> Result[SparseMat[float64], LinalgMatrixError];
    $mtd: "issparse"(const &Any obj) -> bool;
}

# $std::linalg::csgraph — Complete scipy.sparse.csgraph Parity
$cls: "SparseCSGraph" {
    $mtd: "connected_components"(&SparseMat[float64] csgraph, bool directed <- true, str connection <- "weak", bool return_labels <- true) -> (u64 n_components, $arr[i32] labels);
    $mtd: "laplacian"(&SparseMat[float64] csgraph, bool normed <- false, bool return_diag <- false) -> (SparseMat[float64] L, Option[Vec[float64]] diag);
    $mtd: "shortest_path"(&SparseMat[float64] csgraph, str method <- "auto", bool directed <- true, bool return_predecessors <- false, Option[&$arr[u64]] indices <- None) -> (Mat[float64] dist_matrix, Option[Mat[i32]] predecessors);
    $mtd: "dijkstra"(&SparseMat[float64] csgraph, bool directed <- true, Option[&$arr[u64]] indices <- None, bool return_predecessors <- false) -> (Mat[float64] dist, Option[Mat[i32]] pred);
    $mtd: "floyd_warshall"(&SparseMat[float64] csgraph, bool directed <- true, bool return_predecessors <- false) -> Result[(Mat[float64] dist, Option[Mat[i32]] pred), SparseWarning];
    $mtd: "bellman_ford"(&SparseMat[float64] csgraph, bool directed <- true, Option[&$arr[u64]] indices <- None) -> Result[Mat[float64], SparseWarning];
    $mtd: "johnson"(&SparseMat[float64] csgraph, bool directed <- true, Option[&$arr[u64]] indices <- None) -> Result[Mat[float64], SparseWarning];
    $mtd: "breadth_first_order"(&SparseMat[float64] csgraph, u64 i_start, bool directed <- true) -> ($arr[u64] order, $arr[i32] predecessors);
    $mtd: "depth_first_order"(&SparseMat[float64] csgraph, u64 i_start, bool directed <- true) -> ($arr[u64] order, $arr[i32] predecessors);
    $mtd: "breadth_first_tree"(&SparseMat[float64] csgraph, u64 i_start, bool directed <- true) -> SparseMat[float64];
    $mtd: "depth_first_tree"(&SparseMat[float64] csgraph, u64 i_start, bool directed <- true) -> SparseMat[float64];
    $mtd: "minimum_spanning_tree"(&SparseMat[float64] csgraph, bool overwrite <- false) -> SparseMat[float64];
    $mtd: "reverse_cuthill_mckee"(&SparseMat[float64] graph, bool symmetric_mode <- false) -> $arr[u64];
    $mtd: "structural_rank"(&SparseMat[float64] graph) -> u64;
    $mtd: "maximum_flow"(&SparseMat[i64] graph, u64 source, u64 sink) -> (i64 flow_value, SparseMat[i64] flow_mat);
    $mtd: "maximum_bipartite_matching"(&SparseMat[float64] graph, str perm_type <- "column") -> $arr[i64];
    $mtd: "min_weight_full_bipartite_matching"(&SparseMat[float64] biadjacency, bool maximize <- false) -> ($arr[u64] row_ind, $arr[u64] col_ind);
}

# Low-Level BLAS & LAPACK Introspection ($std::linalg::blas / lapack)
$fn:"get_blas_funcs"(const &$arr[str] names, const &$arr[Any] arrays <- [], Option[NdDType] dtype <- None) -> $arr[FnPtr];
$fn:"get_lapack_funcs"(const &$arr[str] names, const &$arr[Any] arrays <- [], Option[NdDType] dtype <- None) -> $arr[FnPtr];

# PyTorch Batched Matrix Products, Distance Matrices & Sparse Tensors ($std::linalg::matrices & sparse)
$cls: "TorchMatrixOps" {
    $mtd: "mm"[T](&TorchTensor[T] mat1, &TorchTensor[T] mat2) -> TorchTensor[T];
    $mtd: "bmm"[T](&TorchTensor[T] batch1, &TorchTensor[T] batch2) -> TorchTensor[T];              # (B, n, m) @ (B, m, p)
    $mtd: "mv"[T](&TorchTensor[T] mat, &TorchTensor[T] vec) -> TorchTensor[T];
    $mtd: "dot"[T](&TorchTensor[T] input, &TorchTensor[T] other) -> TorchTensor[T];
    $mtd: "vdot"[T](&TorchTensor[T] input, &TorchTensor[T] other) -> TorchTensor[T];
    $mtd: "vecdot"[T](&TorchTensor[T] x, &TorchTensor[T] y, i32 dim <- -1) -> TorchTensor[T];
    $mtd: "outer"[T](&TorchTensor[T] input, &TorchTensor[T] vec2) -> TorchTensor[T];
    $mtd: "ger"[T](&TorchTensor[T] input, &TorchTensor[T] vec2) -> TorchTensor[T];
    $mtd: "addr"[T](&TorchTensor[T] input, &TorchTensor[T] vec1, &TorchTensor[T] vec2, T beta, T alpha) -> TorchTensor[T];
    $mtd: "addmm"[T](&TorchTensor[T] input, &TorchTensor[T] mat1, &TorchTensor[T] mat2, T beta, T alpha) -> TorchTensor[T];
    $mtd: "addmv"[T](&TorchTensor[T] input, &TorchTensor[T] mat, &TorchTensor[T] vec, T beta, T alpha) -> TorchTensor[T];
    $mtd: "baddbmm"[T](&TorchTensor[T] input, &TorchTensor[T] batch1, &TorchTensor[T] batch2, T beta, T alpha) -> TorchTensor[T];
    $mtd: "addbmm"[T](&TorchTensor[T] input, &TorchTensor[T] batch1, &TorchTensor[T] batch2, T beta, T alpha) -> TorchTensor[T];
    $mtd: "tensordot"[T](&TorchTensor[T] a, &TorchTensor[T] b, $arr[(i64, i64)] dims) -> TorchTensor[T];
    $mtd: "einsum"[T](str equation, &$arr[TorchTensor[T]] operands) -> TorchTensor[T];
    $mtd: "bilinear_form"[T](&TorchTensor[T] x1, &TorchTensor[T] A, &TorchTensor[T] x2) -> TorchTensor[T]; # pure matrix/tensor contraction x1^T A x2
    $mtd: "chain_matmul"(&$arr[TorchTensor[float64]] matrices) -> TorchTensor[float64];
    $mtd: "cdist"(&TorchTensor[float64] x1, &TorchTensor[float64] x2, float64 p <- 2.0) -> TorchTensor[float64];
    $mtd: "pdist"(&TorchTensor[float64] input, float64 p <- 2.0) -> TorchTensor[float64];
    $mtd: "diag_embed"[T](&TorchTensor[T] input, i64 offset <- 0, i32 dim1 <- -2, i32 dim2 <- -1) -> TorchTensor[T];
    $mtd: "diagflat"[T](&TorchTensor[T] input, i64 offset <- 0) -> TorchTensor[T];
    $mtd: "diagonal_copy"[T](&TorchTensor[T] input, i64 offset <- 0, i32 dim1 <- 0, i32 dim2 <- 1) -> TorchTensor[T];
    $mtd: "diagonal_scatter"[T](&TorchTensor[T] input, &TorchTensor[T] src, i64 offset <- 0, i32 dim1 <- 0, i32 dim2 <- 1) -> TorchTensor[T];
    $mtd: "tril_indices"(usize row, usize col, i64 offset <- 0) -> TorchTensor[i64];
    $mtd: "triu_indices"(usize row, usize col, i64 offset <- 0) -> TorchTensor[i64];
    $mtd: "block_diag"[T](&$arr[TorchTensor[T]] tensors) -> TorchTensor[T];
    $mtd: "vander"[T](&TorchTensor[T] x, Option[usize] N <- None, bool increasing <- false) -> TorchTensor[T];
    $mtd: "renorm"(&TorchTensor[float64] input, float64 p, i32 dim, float64 maxnorm) -> TorchTensor[float64];
    $mtd: "cross"[T](&TorchTensor[T] input, &TorchTensor[T] other, Option[i32] dim <- None) -> TorchTensor[T];
    $mtd: "kron"[T](&TorchTensor[T] input, &TorchTensor[T] other) -> TorchTensor[T];
}

$cls: "TorchSparseTensorOps" {                   # PyTorch torch.sparse COO/CSR/CSC/BSR/BSC Tensor parity
    $mtd: "sparse_coo_tensor"[T](&TorchTensor[i64] indices, &TorchTensor[T] values, &$arr[usize] size, bool is_coalesced <- false) -> TorchTensor[T];
    $mtd: "sparse_csr_tensor"[T](&TorchTensor[i64] crow_indices, &TorchTensor[i64] col_indices, &TorchTensor[T] values, &$arr[usize] size) -> TorchTensor[T];
    $mtd: "sparse_csc_tensor"[T](&TorchTensor[i64] ccol_indices, &TorchTensor[i64] row_indices, &TorchTensor[T] values, &$arr[usize] size) -> TorchTensor[T];
    $mtd: "sparse_bsr_tensor"[T](&TorchTensor[i64] crow_indices, &TorchTensor[i64] col_indices, &TorchTensor[T] values, &$arr[usize] size) -> TorchTensor[T];
    $mtd: "sparse_bsc_tensor"[T](&TorchTensor[i64] ccol_indices, &TorchTensor[i64] row_indices, &TorchTensor[T] values, &$arr[usize] size) -> TorchTensor[T];
    $mtd: "to_sparse"[T](&TorchTensor[T] dense, Option[usize] sparse_dim <- None, TensorLayout layout <- TensorLayout::SparseCoo) -> TorchTensor[T];
    $mtd: "to_sparse_csr"[T](&TorchTensor[T] t) -> TorchTensor[T];
    $mtd: "to_sparse_csc"[T](&TorchTensor[T] t) -> TorchTensor[T];
    $mtd: "to_sparse_bsr"[T](&TorchTensor[T] t, (usize, usize) blocksize) -> TorchTensor[T];
    $mtd: "to_sparse_bsc"[T](&TorchTensor[T] t, (usize, usize) blocksize) -> TorchTensor[T];
    $mtd: "to_dense"[T](&TorchTensor[T] sparse_t) -> TorchTensor[T];
    $mtd: "coalesce"[T](&TorchTensor[T] coo_t) -> TorchTensor[T];
    $mtd: "sparse_mm"[T](&TorchTensor[T] mat1, &TorchTensor[T] mat2) -> TorchTensor[T];
    $mtd: "sparse_addmm"[T](&TorchTensor[T] mat, &TorchTensor[T] mat1, &TorchTensor[T] mat2, T beta, T alpha) -> TorchTensor[T];
    $mtd: "sparse_sampled_addmm"[T](&TorchTensor[T] input, &TorchTensor[T] mat1, &TorchTensor[T] mat2, T beta, T alpha) -> TorchTensor[T];
    $mtd: "sparse_sum"[T](&TorchTensor[T] input, Option[&$arr[i32]] dim <- None) -> TorchTensor[T];
    $mtd: "sparse_spsolve"(&TorchTensor[float64] A_csr, &TorchTensor[float64] B) -> TorchTensor[float64];
}

$export: {
    Vec, dot_product, hermitian_dot, inner_product_metric,
    cross_product, scalar_triple_product, vector_triple_product, outer_product,
    project_onto, modified_gram_schmidt, householder_reflector, givens_rotation,
    Mat, MatrixSpecialOps, SparseMat, SparseBuilders, SparseCSGraph, SparseWarning,
    TorchMatrixOps, TorchSparseTensorOps, get_blas_funcs, get_lapack_funcs, BlockMatrix2x2,
    BandMatrix, ToeplitzCirculantMat, MatrixPencil, MatrixConditionReport,
    LinalgMatrixError, $state_mat_alloc_uninitialized, $state_mat_layout_tiled, $state_mat_blas3_gemm_panel,
    $state_mat_strassen_recursive, $state_mat_sparse_spmm_accum, $state_mat_operation_complete, $state_mat_singular_or_dim_fault,
    MatrixKernelStateMachine, execute_tiled_gemm_pipeline,
    MatExt, Blas, Transpose, UpLo, Side, DiagKind, Layout, SparseCSGraphExt, SparseFormat
};
```

---

# 3. STRUCTURED MATRICES (TOEPLITZ, CIRCULANT, HANKEL, VANDERMONDE, BANDED) & MATRIX CONDITIONING (`$std::linalg::structured`)

## 3.1 Special Structured Matrices & $O(N \log N)$ Fast Multiplication
- **Toeplitz, Circulant, Hankel, Vandermonde, Hilbert & Cauchy Matrices**: Specialized $O(N)$ storage representations (`ToeplitzCirculantMat`, `BandMatrix`) with **$O(N \log N)$ FFT circulant embedding matrix-vector multiplication** and **$O(N^2)$ Levinson–Durbin / Trench Toeplitz linear solvers**!
- **Matrix Conditioning, Numerical Rank & Subspace Angles**: 1-norm Hager–Higham condition estimator (`cond_1_est` without full $O(n^3)$ inversion), exact Skeel condition number, principal angles between subspaces $\theta_k(\mathcal{U}, \mathcal{V}) = \arccos(\sigma_k(Q_U^T Q_V))$, and Gershgorin circle eigenvalue bounds.

```vetra
@error_band("E12340..E12359")
$enum: LinalgMatrixError : uint16 {
    ERR_LINALG_MATRIX_DIMENSION_MISMATCH = 12340,
    ERR_LINALG_MATRIX_SINGULAR = 12341,
    ERR_LINALG_MATRIX_NOT_POSITIVE_DEFINITE = 12342,
    ERR_LINALG_MATRIX_ILL_CONDITIONED = 12343,
    ERR_LINALG_MATRIX_INVALID_PARAMETER = 12344,
    ERR_LINALG_MATRIX_NO_PRINCIPAL_ROOT = 12345,
    ERR_LINALG_MATRIX_NOT_SQUARE = 12346,
    ERR_LINALG_MATRIX_INDEX_OUT_OF_BOUNDS = 12347,
    ERR_LINALG_MATRIX_SPARSE_FORMAT = 12348,
    ERR_LINALG_MATRIX_NOT_CONVERGED = 12349,
    ERR_LINALG_MATRIX_EMPTY = 12350,
    ERR_LINALG_MATRIX_IO = 12351
}

$struct: BandMatrix[T <- float64] {
    u64 n_dim;
    u32 lower_bandwidth_kl;
    u32 upper_bandwidth_ku;
    Mat[T] compact_bands;                   # (kl + ku + 1) x n LAPACK-compatible band storage
}

$struct: ToeplitzCirculantMat[T <- float64] {
    $arr[T] first_col;
    $arr[T] first_row;
    bool is_circulant <- false;

    $mtd: "matvec_fft"($self_ref, &Vec[T] x) -> Vec[T];
    $mtd: "solve_levinson_durbin"($self_ref, &Vec[T] rhs) -> Result[Vec[T], LinalgMatrixError];
}

$struct: MatrixConditionReport {
    float64 norm_1;
    float64 norm_inf;
    float64 norm_frobenius;
    float64 norm_spectral_2;
    float64 cond_2;
    float64 rcond_reciprocal;
    bool is_diagonally_dominant;
    bool is_symmetric_positive_definite;
}

$cls: "StructuredMatrixEngine" {
    $mtd: "vandermonde"(&Vec[float64] nodes_x, u64 degree_cols) -> Mat[float64];
    $mtd: "hilbert_matrix"(u64 n) -> Mat[float64];
    $mtd: "companion_matrix"(&$arr[float64] monic_poly_coeffs) -> Mat[float64];
    $mtd: "gershgorin_disks"(&Mat[float64] A) -> $arr[(cmplx-float64 center, float64 radius)];
    $mtd: "subspace_principal_angles"(&Mat[float64] U_basis, &Mat[float64] V_basis) -> Vec[float64];
    $mtd: "analyze_conditioning"(&Mat[float64] A) -> MatrixConditionReport;
}
```

---

# 4. TILED BLAS-3 / AMX MATRIX KERNEL PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_mat_alloc_uninitialized {
    u64 op_id;
}

$struct: $state_mat_layout_tiled {
    u64 rows_m;
    u64 cols_n;
    u64 inner_k;
    u32 tile_mc;
    u32 tile_nc;
    u32 tile_kc;
}

$struct: $state_mat_blas3_gemm_panel {
    u64 panel_idx;
    float64 achieved_gflops;
}

$struct: $state_mat_strassen_recursive {
    u32 recursion_depth;
    u64 subproblem_dim;
}

$struct: $state_mat_sparse_spmm_accum {
    u64 processed_nnz;
    SparseFormat format;
}

$struct: $state_mat_operation_complete {
    u64 rows_m;
    u64 cols_n;
    float64 frobenius_norm_out;
}

$struct: $state_mat_singular_or_dim_fault {
    LinalgMatrixError error_code;
    u64 lhs_cols;
    u64 rhs_rows;
}

$stmac: ($name <- "MatrixKernelStateMachine"; $model <- finite-state-machines) {
    $states: [$struct:$state_mat_alloc_uninitialized, $struct:$state_mat_layout_tiled, $struct:$state_mat_blas3_gemm_panel, $struct:$state_mat_strassen_recursive, $struct:$state_mat_sparse_spmm_accum, $struct:$state_mat_operation_complete, $struct:$state_mat_singular_or_dim_fault];
    $init: $struct:$state_mat_alloc_uninitialized;
    # terminal states (no outgoing transition): $state_mat_operation_complete, $state_mat_singular_or_dim_fault

    $transition: (from: $state_mat_alloc_uninitialized, to: $state_mat_singular_or_dim_fault, on: trigger);   # "inner_dimensions_incompatible"
    $transition: (from: $state_mat_alloc_uninitialized, to: $state_mat_layout_tiled, on: trigger);   # "pack_morton_z_cache_panels"
    $transition: (from: $state_mat_layout_tiled, to: $state_mat_blas3_gemm_panel, on: trigger);   # "dispatch_avx512_amx_microkernel"
    $transition: (from: $state_mat_layout_tiled, to: $state_mat_strassen_recursive, on: trigger);   # "dispatch_strassen_winograd_7mul"
    $transition: (from: $state_mat_layout_tiled, to: $state_mat_sparse_spmm_accum, on: trigger);   # "dispatch_csr_gustavson_row_accum"
    $transition: (from: $state_mat_blas3_gemm_panel, to: $state_mat_operation_complete, on: trigger);   # "unpack_c_tile_and_finalize"
    $transition: (from: $state_mat_strassen_recursive, to: $state_mat_operation_complete, on: trigger);   # "recombine_quadrant_blocks"
    $transition: (from: $state_mat_sparse_spmm_accum, to: $state_mat_operation_complete, on: trigger);   # "compress_output_csr"
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_tiled_gemm_pipeline"(&Mat[float64] A, &Mat[float64] B) -> Result[Mat[float64], LinalgMatrixError] {
    $if (A.cols != B.rows) {
        $ret Err(LinalgMatrixError::ERR_LINALG_MATRIX_DIMENSION_MISMATCH);
    }
    $pl: (serial, SIME) {
        $stage: "pack_a_b_micro_panels" {
            # Pack MCxKC panel of A into L2 and KCxNC panel of B into L3
        }
        $stage: "fma_register_tile_6x16" {
            # Outer-product AVX-512 / AMX register accumulation
        }
    }
    $ret Ok(A.matmul(B));
}
```

---

# 5. MISSING STRUCTS, EDGE CASES & SMOKE TEST

## 5.1 Missing Structs & Enums (`SparseFormat`, `BlockMatrix2x2`, `MatrixPencil`, `MatrixCondReport`)

```vetra
$enum: SparseFormat { CSR, CSC, COO, BSR, DIA, DOK, LIL }

$type: MatrixCondReport <- MatrixConditionReport;

$struct: BlockMatrix2x2[T <- float64] {
    Mat[T] A11; Mat[T] A12;
    Mat[T] A21; Mat[T] A22;
    $mtd: "schur_complement_11"($self_ref) -> Result[Mat[T], LinalgMatrixError]; # A22 - A21 * A11^-1 * A12
    $mtd: "to_dense"($self_ref) -> Mat[T];
}

$struct: MatrixPencil[T <- float64] {
    Mat[T] A;
    Mat[T] B;                      # Generalized pencil A - lambda * B
    $mtd: "eval_at"($self_ref, T lambda) -> Mat[T];
}
```

## 5.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `A.matmul(B)` with `A.cols != B.rows` | `LinalgMatrixError::ERR_LINALG_MATRIX_DIMENSION_MISMATCH` (E12340) | Audited before packing BLAS-3 panels |
| `A.inv()` on singular matrix | `Err(ERR_LINALG_MATRIX_SINGULAR)` (E12341) on an exact zero pivot; numerically singular (`rcond < n * eps`) results are returned with the condition in `MatrixConditionReport` (`inv_checked`) | the `*_strict` solvers raise `ERR_LINALG_MATRIX_ILL_CONDITIONED` |
| `cross_product(u, v)` with `len != 3 && len != 7` | `ERR_LINALG_MATRIX_DIMENSION_MISMATCH` | the 2-D scalar determinant `u[0]*v[1] - u[1]*v[0]` is `MatExt::cross_2d` |
| `bellman_ford` / `johnson` with negative cycle | `Err(SparseWarning::NegativeCycleError)` (registered provisional enum, section 2) | `dijkstra` requires non-negative edge weights |
| `Mat::slice` / `Vec::slice` | `O(1)` zero-copy view (`MatView[T]`) | Lifetime tied to parent `Mat[T]` by `$borrow_checker` |
| `Mat::matmul` (`GEMM`) | `O(M * N * K)` with BLIS `MC x KC x NC` blocking | L1/L2/L3 resident micro-kernels (`6x16` AVX-512 / AMX tiles) |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `LinalgMatrixError` -> `@error_band("E12340..E12359")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Vec[T]`, `Mat[T]`, and `SparseMat[T]` own their `$vmem` buffers; `MatView[T]`/`VecView[T]` are non-owning immutable borrows (`$sync`-safe). Multi-threaded BLAS-3 (`gemm`) parallelizes outer `NC`/`MC` loops across `$worker_pool`.

```vetra
$test: "linalg_vectors_matrices_and_sparse_smoke" {
    $var: Vec[float64] u <- Vec::from([1.0, 0.0, 0.0]);
    $var: Vec[float64] v <- Vec::from([0.0, 1.0, 0.0]);
    $var: Vec[float64] w <- cross_product(&u, &v);
    assert_true(abs(w.norm() - 1.0) < 1e-12);

    $var: Mat[float64] I <- Mat::eye(3u);
    assert_true(abs(I.det() - 1.0) < 1e-12);
    assert_true(abs(I.trace() - 3.0) < 1e-12);

    $var: SparseMat[float64] sp <- SparseBuilders::identity(4u, SparseFormat::CSR);
    assert_eq(sp.spmv(&Vec::from([1.0, 2.0, 3.0, 4.0])).norm(), sqrt(30.0));
}
```

---

# 6. EXECUTION MODEL, TIER POLICY & NUMERIC CONTRACTS

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| Vector and small-matrix kernels (`dot_product`, `norm`, `cross_product`, `Mat::at`, views, `transpose`, `trace`, fixed `n <= 64` products) | COMPUTE | Runs on the calling `$routine`; never parks, never locks. |
| `matmul`/GEMM, `inv`, `det`, `left_div`, `expm`/`logm`/`sqrtm`, sparse `spmm`, `csgraph` algorithms | COMPUTE up to `2^26` multiply-adds, cooperative `$yield` every macro-panel; `*_async` forms above that | The `_async` form returns `$handle[Result[T, LinalgMatrixError]]`; completion arrives through `$intr_cycle`; cancellation is honoured at panel boundaries and leaves the output untouched (outputs are written only at `unpack_c_tile_and_finalize`). |
| Device matrices (`$tier1_vram`) | ASYNC always | Launch returns a `$handle`; the device completion `$intr` is the only synchronisation. |
| SYNC-GATE | none | This library owns no top-half ISR, page-table commit, capability trap or durability fence; allocator commits are the allocator's gate. `save_npz`/`load_npz` are ASYNC (`$handle`); the strict durability fence of a file write belongs to the file library. |

**Tiers.** Packed GEMM panels live in `$tier0_cache` (`A` micro-panel `MC x KC` in L2 range, `B` micro-panel `KC x NC` in L3 range); matrices in `$tier2_dram`; GPU-resident matrices in `$tier1_vram`. Sparse index arrays use the narrowest of `u32`/`u64` that holds `max(rows, cols, nnz)`. `$tier3_cxl`..`$tier5_storage` are never chosen implicitly (`save_npz` streams through the file library).

**Determinism.** Multi-threaded GEMM splits only the `MC`/`NC` loops, never the `KC` (reduction) loop, so every output element is accumulated in the same order for every thread count and the result is bit-identical on x86-64 and ARM64 for a fixed compiler version and `$fenv: ($round <- FE_TONEAREST)`; a split-`K` kernel is available only through `matmul_ex(..., deterministic <- false)`. Reductions (`norm`, `trace`, `dot_product`) use a fixed pairwise/compensated tree whose shape depends only on `n`. `float16`/`bfloat16`/`float8-*` inputs accumulate in `float32`.

---

# 7. ALGORITHMS, COST TABLE, NORMS & MATRIX FUNCTIONS

## 7.1 Cost table (flops, leading term; real `float64`, square `n x n`)

| Operation | Algorithm | Flops | Stability / note |
| :--- | :--- | :--- | :--- |
| `matmul` `m x k` by `k x n` | BLIS blocked GEMM | `2 m n k` | `|fl(AB) - AB| <= k eps |A||B|` (componentwise) |
| `matmul`, `n >= 1024`, `strassen <- true` | Strassen–Winograd (7 multiplications, 15 additions) | `~ 4.7 n^{2.807}` | normwise stable only; disabled by default for `float16`/`bfloat16` and whenever `deterministic` error bounds are requested |
| `matpow(A, k)` | binary exponentiation | `<= 2 floor(log2 |k|)` products | negative `k`: one `inv` then the same chain |
| LU (`det`, `inv`, `left_div`) | partial pivoting | `(2/3) n^3` | growth factor `rho <= 2^{n-1}` worst case, `O(n^{2/3})` typical |
| `inv` | LU then solve `n` right-hand sides | `2 n^3` | prefer `left_div` |
| Cholesky | `A = L L^T` | `(1/3) n^3` | backward stable; fails with `ERR_LINALG_MATRIX_NOT_POSITIVE_DEFINITE` |
| Householder QR | blocked | `(4/3) n^3` | orthogonality `||Q^T Q - I|| = O(eps)` |
| `expm` | scaling and squaring, degree-13 Padé (Higham 2005 / Al-Mohy–Higham 2009): 6 products + 1 solve, `theta_13 = 5.371920351148152`, then `s` squarings with `s = max(0, ceil(log2(||A||_1 / theta_13)))` | `~ (8 + s) * 2 n^3` | `expm_cond` gives the Frechet-derivative condition number |
| `logm` | inverse scaling and squaring + Schur–Parlett for the triangular factor | `O(n^3)` (Schur `25 n^3`) | principal logarithm; complex result when `A` has negative real eigenvalues |
| `sqrtm` | Björck–Hammarling Schur recurrence | `~ 28 n^3` | principal square root; non-existent for singular `A` with Jordan blocks of size `> 1` at 0 (`ERR_LINALG_MATRIX_NO_PRINCIPAL_ROOT`) |
| `signm` | Newton `X_{k+1} = (X_k + X_k^{-1}) / 2`, scaled by `|det|^{-1/n}` | `2 n^3` per step, quadratic | undefined for an eigenvalue on the imaginary axis |
| `funm` | Schur–Parlett (Davies–Higham) | `O(n^3)` | `errest` returned; cost grows with eigenvalue clustering |
| `cosm`, `sinm`, `coshm`, `sinhm`, `tanm`, `tanhm` | `cos A = Re(e^{iA})` for real `A`, `cosh A = (e^A + e^{-A})/2`, `tanh = sinh * cosh^{-1}` | `O(expm)` | |
| `fractional_matrix_power(A, t)` | Schur–Padé, Higham–Lin | `O(n^3)` | `A^t = exp(t log A)` for `t` non-integer |

## 7.2 Norms and condition numbers

| Quantity | Definition | Inequalities and cost |
| :--- | :--- | :--- |
| `||A||_1` | max absolute column sum | `O(mn)` |
| `||A||_inf` | max absolute row sum | `O(mn)` |
| `||A||_F` | `sqrt(sum |a_ij|^2)`, computed with scaled accumulation (no overflow when `|a_ij| ~ 1e200`) | `||A||_2 <= ||A||_F <= sqrt(rank A) ||A||_2` |
| `||A||_2` | `sigma_max(A)` | `||A||_2 <= sqrt(||A||_1 ||A||_inf)`; computed by SVD or Lanczos |
| `||A||_nuc` | `sum sigma_i` | |
| `kappa_p(A)` | `||A||_p ||A^{-1}||_p` | `kappa_2 = sigma_max / sigma_min`; `kappa_1` estimated by Hager–Higham in `O(n^2)` given the LU factors (`cond_1_est`) |
| `rcond` | `1 / kappa_1` (estimate) | `inv`/`left_div` report `rcond`; `rcond < n * eps` marks the result as numerically singular in `MatrixConditionReport` |
| Hilbert `H_n` | `kappa_2(H_n) ~ (1 + sqrt 2)^{4n} / sqrt(n)`; `H_10` has `kappa_2 ~ 1.6e13` | forbids naive solves beyond `n ~ 12` in `float64` |
| `slogdet` | sign and `ln|det|` from the LU diagonal | no overflow where `det` would |

`rank(tol <- -1.0)` uses the default `tol = sigma_max * max(m, n) * eps` when `tol < 0`.

## 7.3 Special matrices (definitions and properties enforced by the tests)

| Constructor | Definition | Property used in tests |
| :--- | :--- | :--- |
| `hilbert(n)` | `H_ij = 1 / (i + j - 1)`, `i, j = 1..n` | `det(H_3) = 1/2160`; SPD |
| `invhilbert(n, exact)` | exact integer inverse of `H_n` | `invhilbert(3) = [[9, -36, 30], [-36, 192, -180], [30, -180, 180]]` |
| `pascal(n, "symmetric")` | `P_ij = C(i + j, i)`, `i, j = 0..n-1` | `det = 1`; `pascal(4)` last row `[1, 4, 10, 20]`; `kind` in `symmetric`, `lower`, `upper` |
| `hadamard(n)` | Sylvester, `n = 2^k` (other `n` return `ERR_LINALG_MATRIX_INVALID_PARAMETER`) | `H H^T = n I`, `|det H| = n^{n/2}` |
| `vandermonde(x, N, increasing)` | `V_ij = x_i^{N-1-j}` (descending default) or `x_i^j` | `det = prod_{i<j}(x_j - x_i)` (increasing) |
| `circulant(c)` | `C_ij = c_{(i - j) mod n}` | eigenvalues `= fft(c)` (so `matvec_fft` is `O(n log n)`) |
| `toeplitz(c, r)`, `hankel(c, r)` | constant diagonals / anti-diagonals; `c_0 == r_0` required for `toeplitz` (else `c_0` wins and `WARN` is not raised) | Levinson solve `O(n^2)` |
| `companion(p)` | first row `-p_1..-p_n` (monic descending) | eigenvalues = roots of `p` |
| `dft(n, scale)` | `F_jk = exp(-2 pi i j k / n)`; `scale` `None` / `"sqrtn"` (unitary) / `"n"` | unitary scale: `F^H F = I` |
| `helmert(n, full)` | orthogonal rows: first `1/sqrt(n)`, then `(1, .., 1, -k)/sqrt(k(k+1))` | `full <- true` is orthogonal; `false` drops the first row |
| `fiedler(a)` | `F_ij = |a_i - a_j|` | symmetric, one positive eigenvalue |
| `leslie(f, s)` | first row fecundities, sub-diagonal survival rates | non-negative; Perron root = growth rate |
| `orthogonal_random(n)` | QR of a Gaussian matrix with the sign of `diag(R)` fixed (Haar measure) | `Q^T Q = I` |

## 7.4 `Mat[T]` / `Vec[T]` additions

```vetra
$cls: "MatExt" {
    $static $method: "matmul_ex"[T](&Mat[T] A, &Mat[T] B, bool transpose_a <- false, bool transpose_b <- false, T alpha <- 1, T beta <- 0, Option[&Mat[T]] c_accumulate <- None, bool strassen <- false, bool deterministic <- true) -> Result[Mat[T], LinalgMatrixError];
    $static $method: "matmul_async"[T](&Mat[T] A, &Mat[T] B) -> $handle[Result[Mat[T], LinalgMatrixError]];
    $static $method: "inv_checked"[T](&Mat[T] A) -> Result[(Mat[T] inverse, float64 rcond), LinalgMatrixError];      # E12341 on exact zero pivot
    $static $method: "cond_1_est"(&Mat[float64] A) -> Result[float64, LinalgMatrixError];
    $static $method: "pinv_small"(&Mat[float64] A, float64 rcond <- -1.0) -> Mat[float64];                           # SVD-based, see decompositions
    $static $method: "cross_2d"[T](&Vec[T] u, &Vec[T] v) -> Result[T, LinalgMatrixError];                            # u0*v1 - u1*v0
    $static $method: "angle_between"(&Vec[float64] u, &Vec[float64] v) -> Result[float64, LinalgMatrixError];         # atan2(|u x v|, u.v), stable for tiny angles
    $static $method: "diag_extract"[T](&Mat[T] A, i64 k <- 0) -> Vec[T];
    $static $method: "block"[T](&$arr[$arr[Mat[T]]] nested) -> Result[Mat[T], LinalgMatrixError];
    $static $method: "allclose"(&Mat[float64] A, &Mat[float64] B, float64 rtol <- 1e-5, float64 atol <- 1e-8) -> bool;
    $static $method: "is_symmetric_hermitian_pd"(&Mat[float64] A, float64 tol <- 1e-12) -> (bool symmetric, bool positive_definite);
    $static $method: "frobenius_norm"[T](&Mat[T] A) -> float64;
}
```

`angle_between` computes `atan2(||u x v||, u . v)` (3-D) or `atan2(|cross_2d|, u . v)` (2-D) instead of `acos(u . v / (|u||v|))`, which loses all digits for angles below `1e-8`.

---

# 8. BLAS LEVEL 1/2/3 BRIDGE (`$std::linalg::blas`)

`get_blas_funcs` returns raw routine pointers; the typed bridge below is the preferred surface. All routines take the matrices by view (`MatView`/`MatViewMut`), column- or row-major (`Layout`), and are exact analogues of the reference BLAS (every routine exists in `s`/`d`/`c`/`z` precision through the element type `T`).

```vetra
$enum: Transpose { NoTrans, Trans, ConjTrans }
$enum: UpLo      { Upper, Lower }
$enum: Side      { Left, Right }
$enum: DiagKind  { NonUnit, Unit }
$enum: Layout    { RowMajor, ColMajor }

$cls: "Blas" {
    # Level 1: O(n)
    $static $method: "axpy"[T](T alpha, &VecView[T] x, $mut VecViewMut[T] y) -> void;                     # y += alpha x
    $static $method: "scal"[T](T alpha, $mut VecViewMut[T] x) -> void;
    $static $method: "copy_swap"[T](&VecView[T] x, $mut VecViewMut[T] y, bool swap <- false) -> void;
    $static $method: "dot_dotc"[T](&VecView[T] x, &VecView[T] y, bool conjugate <- false) -> T;
    $static $method: "nrm2"[T](&VecView[T] x) -> float64;                                                  # scaled, never overflows
    $static $method: "asum"[T](&VecView[T] x) -> float64;
    $static $method: "iamax"[T](&VecView[T] x) -> Option[u64];                                             # first max |x_i|; None for empty
    $static $method: "rotg"(float64 a, float64 b) -> (float64 c, float64 s, float64 r, float64 z);       # Givens, overwrites like reference BLAS
    $static $method: "rot"[T]($mut VecViewMut[T] x, $mut VecViewMut[T] y, float64 c, float64 s) -> void;
    # Level 2: O(n^2)
    $static $method: "gemv"[T](Transpose t, T alpha, &MatView[T] A, &VecView[T] x, T beta, $mut VecViewMut[T] y) -> Result[void, LinalgMatrixError];
    $static $method: "symv_hemv"[T](UpLo uplo, T alpha, &MatView[T] A, &VecView[T] x, T beta, $mut VecViewMut[T] y) -> Result[void, LinalgMatrixError];
    $static $method: "trmv_trsv"[T](UpLo uplo, Transpose t, DiagKind diag, &MatView[T] A, $mut VecViewMut[T] x, bool solve <- false) -> Result[void, LinalgMatrixError];
    $static $method: "ger_geru_gerc"[T](T alpha, &VecView[T] x, &VecView[T] y, $mut MatViewMut[T] A, bool conjugate <- false) -> Result[void, LinalgMatrixError];
    $static $method: "syr_syr2_her_her2"[T](UpLo uplo, T alpha, &VecView[T] x, Option[&VecView[T]] y, $mut MatViewMut[T] A) -> Result[void, LinalgMatrixError];
    $static $method: "gbmv"[T](Transpose t, u64 kl, u64 ku, T alpha, &MatView[T] band, &VecView[T] x, T beta, $mut VecViewMut[T] y) -> Result[void, LinalgMatrixError];
    # Level 3: O(n^3)
    $static $method: "gemm"[T](Transpose ta, Transpose tb, T alpha, &MatView[T] A, &MatView[T] B, T beta, $mut MatViewMut[T] C) -> Result[void, LinalgMatrixError];
    $static $method: "symm_hemm"[T](Side side, UpLo uplo, T alpha, &MatView[T] A, &MatView[T] B, T beta, $mut MatViewMut[T] C) -> Result[void, LinalgMatrixError];
    $static $method: "syrk_herk"[T](UpLo uplo, Transpose t, T alpha, &MatView[T] A, T beta, $mut MatViewMut[T] C) -> Result[void, LinalgMatrixError];
    $static $method: "syr2k_her2k"[T](UpLo uplo, Transpose t, T alpha, &MatView[T] A, &MatView[T] B, T beta, $mut MatViewMut[T] C) -> Result[void, LinalgMatrixError];
    $static $method: "trmm_trsm"[T](Side side, UpLo uplo, Transpose t, DiagKind diag, T alpha, &MatView[T] A, $mut MatViewMut[T] B, bool solve <- false) -> Result[void, LinalgMatrixError];
    $static $method: "gemm_batched"[T](Transpose ta, Transpose tb, T alpha, &$arr[MatView[T]] A, &$arr[MatView[T]] B, T beta, $mut $arr[MatViewMut[T]] C) -> $handle[Result[void, LinalgMatrixError]];   # ASYNC
}
```

Shape errors (`A.cols != B.rows` after applying `Transpose`, `C` of the wrong shape, non-square `A` for `symm`/`trsm`) return `ERR_LINALG_MATRIX_DIMENSION_MISMATCH`; aliasing of `C` with `A` or `B` in `gemm` is rejected by the `$borrow_checker` at compile time (an exclusive `$mut` view cannot coexist with a shared one). `trsm` with a zero diagonal and `DiagKind::NonUnit` returns `ERR_LINALG_MATRIX_SINGULAR`.

---

# 9. SPARSE FORMATS IN DEPTH & `csgraph` COMPLETION

## 9.1 Format properties

| Format | Storage | Fast operations | Slow operations | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `CSR` | `indptr[rows+1]`, `indices[nnz]`, `data[nnz]` | row slicing, SpMV, SpGEMM (Gustavson), arithmetic | column slicing, structure changes | canonical = sorted indices, no duplicates; the default |
| `CSC` | column analogue | column slicing, `spsolve` (LU), transposed SpMV | row slicing | |
| `COO` | `row[nnz]`, `col[nnz]`, `data[nnz]` | construction, conversion | arithmetic, slicing | duplicates **sum** on conversion to `CSR`/`CSC` |
| `BSR` | CSR of dense `r x c` blocks | block SpMV (SIMD-friendly), FEM | element updates | `blocksize` must divide the shape |
| `DIA` | `data[ndiag, cols]`, `offsets[ndiag]` | banded SpMV | general structure | `O(ndiag * cols)` storage |
| `DOK` | `$dict[(row, col), value]` | incremental construction, `O(1)` element access | arithmetic | |
| `LIL` | per-row sorted lists | incremental row assignment, row slicing | arithmetic, column ops | |

Costs: SpMV `2 nnz` flops, `O(nnz + rows)` memory traffic (memory-bound: effective throughput equals bandwidth / `12 B` per nonzero in `float64` + `u32` index); SpGEMM (Gustavson) `O(sum_i sum_{k in row i of A} nnz(row k of B))` with a dense accumulator per row; format conversion `COO -> CSR` is `O(nnz + rows)` (counting sort); `CSR -> CSC` is `O(nnz + cols)`. Arithmetic between formats converts to the format of the left operand; mixing a sparse and a dense operand returns dense (`ERR_LINALG_MATRIX_INVALID_PARAMETER` for sparse `+ scalar`, which would densify).

## 9.2 Added `csgraph` entries

```vetra
$cls: "SparseCSGraphExt" {
    $static $method: "csgraph_from_dense"(&Mat[float64] dense, float64 null_value <- 0.0, bool nan_null <- true, bool infinity_null <- true) -> SparseMat[float64];
    $static $method: "csgraph_to_dense"(&SparseMat[float64] csgraph, float64 null_value <- 0.0) -> Mat[float64];
    $static $method: "csgraph_masked_from_dense"(&Mat[float64] dense, Option[&Mat[bool]] null_mask <- None, float64 null_value <- 0.0) -> SparseMat[float64];
    $static $method: "reconstruct_path"(&SparseMat[float64] csgraph, &$arr[i32] predecessors, bool directed <- true) -> SparseMat[float64];
    $static $method: "construct_dist_matrix"(&SparseMat[float64] graph, &Mat[i32] predecessors, bool directed <- true, Option[float64] null_value <- None) -> Mat[float64];
    $static $method: "yen"(&SparseMat[float64] csgraph, u64 source, u64 sink, u32 K, bool directed <- true, bool return_predecessors <- false) -> Result[(Mat[float64] dist, Option[Mat[i32]] pred), SparseWarning];
    $static $method: "validate_graph"(&SparseMat[float64] csgraph, bool directed, bool dense_output <- true) -> Result[SparseMat[float64], LinalgMatrixError];
}
```

Semantics: in `shortest_path`, a graph given densely treats `0`/`inf`/`nan` as "no edge" unless `csgraph_from_dense` is called with other markers; explicit zeros in a *sparse* graph are real zero-weight edges. `dijkstra` requires non-negative weights (`ERR_LINALG_MATRIX_INVALID_PARAMETER` on a negative edge); `bellman_ford`/`johnson` detect negative cycles reachable from the source(s) and return `SparseWarning::NegativeCycleError` (the registered provisional enum declared in section 2; the call is an error even though the enum is named `Warning`); `floyd_warshall` is `O(V^3)`; `dijkstra` is `O((V + E) log V)` with a Fibonacci-free 4-ary heap; `connected_components(connection="strong")` is Tarjan/Pearce `O(V + E)`; `minimum_spanning_tree` is Kruskal `O(E log E)` and returns a forest for disconnected graphs; `maximum_flow` is Dinic by default (`method <- "dinic"`) or Edmonds–Karp, requires integer capacities (`SparseMat[i64]`). Property-graph algorithms are in [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md).

---

# 10. ERROR MODEL (`LinalgMatrixError`, band `E12340..E12359`)

Codes `E12340`-`E12343` keep their original numbers (formerly `DimensionMismatchFault`, `SingularMatrixFault`, `NonPositiveDefiniteFault`, `IllConditionedWarning`). `E12344`-`E12351` are new; `E12352`-`E12359` stay free. `Mat::inv`, which returned a `$string` error in the earlier draft, now returns `LinalgMatrixError`.

| Code | Variant | Raised by |
| :--- | :--- | :--- |
| `E12340` | `ERR_LINALG_MATRIX_DIMENSION_MISMATCH` | shape conflicts in every binary op, `from_rows` with ragged rows, BLAS shape checks, `cross_product` on length not 3 or 7 |
| `E12341` | `ERR_LINALG_MATRIX_SINGULAR` | exact zero pivot in `inv`, `left_div`, `trsm`, Levinson breakdown |
| `E12342` | `ERR_LINALG_MATRIX_NOT_POSITIVE_DEFINITE` | Cholesky, `solve_levinson_durbin` on a non-SPD Toeplitz |
| `E12343` | `ERR_LINALG_MATRIX_ILL_CONDITIONED` | `*_strict` solvers when `rcond < n * eps` (non-strict forms report it in `MatrixConditionReport`) |
| `E12344` | `ERR_LINALG_MATRIX_INVALID_PARAMETER` | `hadamard` with `n` not a power of two, `blocksize` not dividing the shape, negative Dijkstra weight, bad `ord` string |
| `E12345` | `ERR_LINALG_MATRIX_NO_PRINCIPAL_ROOT` | `sqrtm`/`logm`/`fractional_matrix_power` of a matrix with no principal branch |
| `E12346` | `ERR_LINALG_MATRIX_NOT_SQUARE` | `det`, `inv`, `trace`, `expm`, `matpow` on a non-square matrix |
| `E12347` | `ERR_LINALG_MATRIX_INDEX_OUT_OF_BOUNDS` | `at`, `set`, slicing with a literal out-of-range index |
| `E12348` | `ERR_LINALG_MATRIX_SPARSE_FORMAT` | operation unsupported for a format (`DIA` row slice), unsorted/duplicate index in a canonical-only call |
| `E12349` | `ERR_LINALG_MATRIX_NOT_CONVERGED` | `sqrtm`/`signm` Newton iteration, `funm` Schur–Parlett |
| `E12350` | `ERR_LINALG_MATRIX_EMPTY` | norm/rank of a `0 x n` operand where undefined |
| `E12351` | `ERR_LINALG_MATRIX_IO` | `save_npz`/`load_npz` failures (wraps the file error) |

---

# 11. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Vetra |
| :--- | :--- |
| BLAS/CBLAS `cblas_dgemm`, `dgemv`, `daxpy`, `ddot`, `dnrm2`, `dtrsm`, `dsyrk` | `Blas::gemm`, `gemv`, `axpy`, `dot_dotc`, `nrm2`, `trmm_trsm`, `syrk_herk` |
| Eigen `MatrixXd`, `.transpose()`, `.inverse()`, `.determinant()`, `A.lu().solve(b)`, `.cwiseProduct()`, `.asDiagonal()`, `kroneckerProduct`, `SparseMatrix` | `Mat`, `transpose`, `inv`, `det`, `left_div`, `hadamard_mul`, `Mat::diag`, `kron`, `SparseMat` |
| Armadillo / Blaze / xtensor-blas | `Mat`, `Vec`, `Blas` |
| Java EJML `SimpleMatrix.mult/invert/solve`, Apache Commons Math `RealMatrix.multiply/getDeterminant`, `MatrixUtils.createRealIdentityMatrix` | `matmul`, `inv`, `left_div`, `det`, `Mat::eye` |
| NumPy `@`, `np.linalg.inv/det/matrix_power/norm/cond/slogdet/matrix_rank/multi_dot/cross/outer/kron/trace/diag/tril/triu/vander` | `matmul`, `inv`, `det`, `matpow`, `matrix_norm`/`vector_norm`, `analyze_conditioning`, `slogdet`, `rank`, `multi_dot`, `cross_product`, `outer_product`, `kron`, `trace`, `Mat::diag`, `tril`, `triu`, `vandermonde` |
| `scipy.linalg.expm/logm/sqrtm/funm/signm/fractional_matrix_power/expm_frechet/expm_cond/cosm/sinm/tanm/...` | `MatrixSpecialOps` (section 2.2 and 7.1) |
| `scipy.linalg.toeplitz/hankel/circulant/hilbert/invhilbert/pascal/invpascal/hadamard/dft/helmert/fiedler/leslie/companion/block_diag/convolution_matrix` | `Mat::*`, `MatrixSpecialOps::*` (section 7.3) |
| `scipy.sparse.*` (`csr_array`, `coo_array`, `diags_array`, `eye_array`, `kron`, `bmat`, `hstack`, `vstack`, `random_array`, `find`, `tril`, `triu`, `save_npz`, `load_npz`) | `SparseMat`, `SparseBuilders` |
| `scipy.sparse.csgraph.*` | `SparseCSGraph`, `SparseCSGraphExt` |
| `scipy.sparse.linalg.*` (`spsolve`, `cg`, `gmres`, `eigsh`, `LinearOperator`) | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) `$std::linalg::sparse_linalg` |
| `torch.mm/bmm/mv/addmm/baddbmm/einsum/cdist`, `torch.sparse_*` | `TorchMatrixOps`, `TorchSparseTensorOps` |
| Rust `nalgebra::{DMatrix, Vector3, Matrix4}`, `ndarray::Array2` `.dot()`, `faer`, `sprs` | `Mat`, fixed-size via `Mat` with const shape, `matmul`, `SparseMat` |
| MATLAB `A\b`, `b/A`, `expm`, `kron`, `trace` | `left_div`, `right_div`, `expm`, `kron`, `trace` |

---

# 12. GOLDEN TESTS & BENCHMARKS

```vetra
$test: "linalg_matrix_special_matrices_and_functions" {
    $var: Mat[float64] H3 <- Mat::hilbert(3u);
    assert_true(abs(H3.det() - 1.0 / 2160.0) < 1e-15);
    $var: Mat[float64] Hi <- MatrixSpecialOps::invhilbert(3u, true);
    assert_true(abs(Hi.at(1, 1) - 192.0) < 1e-12);
    assert_true(abs(Hi.at(2, 2) - 180.0) < 1e-12);
    assert_true(abs(Hi.at(0, 1) + 36.0) < 1e-12);
    $var: Mat[float64] P4 <- MatrixSpecialOps::pascal(4u, "symmetric", true);
    assert_true(abs(P4.det() - 1.0) < 1e-12);
    assert_true(abs(P4.at(3, 3) - 20.0) < 1e-12);

    # exp of a rotation generator is the rotation matrix; det(exp(A)) = exp(trace(A))
    $var: Mat[float64] J <- Mat::from_rows(&[[0.0, 1.0], [-1.0, 0.0]]).unwrap();
    $var: Mat[float64] R <- MatrixSpecialOps::expm(&J);
    assert_true(abs(R.at(0, 0) - cos(1.0)) < 1e-14);
    assert_true(abs(R.at(0, 1) - sin(1.0)) < 1e-14);
    assert_true(abs(R.at(1, 0) + sin(1.0)) < 1e-14);
    assert_true(abs(R.det() - 1.0) < 1e-14);

    $var: Mat[float64] D <- Mat::diag(&Vec::from([4.0, 9.0]), 0);
    $var: Mat[cmplx-float64] S <- MatrixSpecialOps::sqrtm(&D, 0u);
    assert_true(abs(S.at(0, 0).abs() - 2.0) < 1e-14);
    assert_true(abs(S.at(1, 1).abs() - 3.0) < 1e-14);
}

$test: "linalg_matrix_shapes_blas_and_errors" {
    $var: Mat[float64] A <- Mat::ones(2u, 3u);
    $var: Mat[float64] B <- Mat::ones(2u, 3u);
    assert_eq(MatExt::matmul_ex(&A, &B, false, false, 1.0, 0.0, None, false, true).is_err(), true);      # E12340
    $var: Mat[float64] C <- MatExt::matmul_ex(&A, &B, false, true, 1.0, 0.0, None, false, true).unwrap();   # A * B^T = 2x2 of 3s
    assert_true(abs(C.at(1, 1) - 3.0) < 1e-15);
    assert_eq(Mat::zeros(3u, 3u).inv().is_err(), true);                                                  # E12341
    assert_true(abs(Vec::from([3.0, 4.0]).norm(2.0) - 5.0) < 1e-15);
    assert_true(abs(MatExt::angle_between(&Vec::from([1.0, 0.0, 0.0]), &Vec::from([1.0, 1e-12, 0.0])).unwrap() - 1e-12) < 1e-24);
    assert_eq(hadamard_check(), true);
}

$fn:"hadamard_check"() -> bool {
    $var: Mat[float64] H <- Mat::hadamard(8u).unwrap();
    $var: Mat[float64] G <- H.matmul(&H.transpose());
    $ret abs(G.at(3, 3) - 8.0) < 1e-12 && abs(G.at(3, 4)) < 1e-12 && Mat::hadamard(6u).is_err();
}

$bench: "gemm_2048_f64_blocked_vs_strassen"(iterations: 5, warmup: 1) {
    $var: Mat[float64] a <- Mat::ones(2048u, 2048u);
    $var: Mat[float64] b <- Mat::ones(2048u, 2048u);
    black_box(MatExt::matmul_ex(&a, &b, false, false, 1.0, 0.0, None, false, true));
    black_box(MatExt::matmul_ex(&a, &b, false, false, 1.0, 0.0, None, true, true));
}

$bench: "spmv_csr_1m_rows_10_nnz_per_row"(iterations: 50, warmup: 5) {
    $var: SparseMat[float64] s <- SparseBuilders::random_array((1_000_000u64, 1_000_000u64), 1e-5, Some(7u64));
    $var: Vec[float64] x <- Vec::ones(1_000_000u64);
    black_box(s.spmv(&x));
}
```

---

# 13. CROSS-REFERENCES

- Package parent and siblings: [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) (LU/QR/SVD/eigen drivers, Krylov, `sparse_linalg`), [`std-linalg-tensors-library.md`](std-linalg-tensors-library.md), [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) (`companion`, `vandermonde` usage), [`std-transforms-library.md`](std-transforms-library.md) (FFT for circulant/Toeplitz products), [`std-numerics-library.md`](std-numerics-library.md).
- Conventions: [`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md) (`$vec`, `$mat` container-level errors `E9101`..`E9199`), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8, [`state-machines.md`](../../conventions/state-machines.md).
- Graphs: [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md).
