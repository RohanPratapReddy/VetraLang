# LINALG PACKAGE MEMBER: VECTORS & MATRICES — CREATION, SLICING & ALGEBRA ($std::linalg::vectors, matrices)

- **NOTE**: Member #2 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::vectors`, `$std::linalg::matrices`, `$std::linalg::structured`, `$std::linalg::sparse` (full `scipy.sparse` 7-format parity), `$std::linalg::csgraph` (full `scipy.sparse.csgraph` parity), and low-level BLAS/LAPACK bridges. For high-level property graphs, DAG/flow/community/matching algorithms, specialized trees, and graph/tree store formats, see [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md) and [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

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

## 1. Special Matrix Constructors & Sparse Formats
- **Structured Creations**: `zeros`, `ones`, `full`, `eye` / identity $I_n$, `diag` / `diag_offset(k)`, `tridiag`, `block_diag`, `from_rows`/`from_cols`, `vandermonde` ($V_{ij} = x_i^{N-1-j}$ or ascending), `toeplitz(col, row)`, `hankel(col, row)`, `circulant`, `hilbert` ($1/(i+j-1)$), `pascal`, `hadamard` (Sylvester $2^k$), `companion(poly_coeffs)`, `orthogonal_random` (Haar measure QR).
- **Zero-Copy Indexing & Slicing**: Row/col single index `A[i, j]`, negative wrap `A[-1, :]`, strided range slicing `A.slice(r0..r1:sr, c0..c1:sc)`, boolean mask filtering `A.mask_rows(&bool_vec)`, fancy index arrays, non-owning mutable submatrix views `MatViewMut[T]`, `transpose` ($A^T$), conjugate `adjoint` ($A^H$), `reshape`, `triu`/`tril`, `hstack`/`vstack`/`tile`.

## 2. Elementwise, Matrix & Exponential Matrix Operations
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
    $mtd: "hadamard"(u64 order_pow2) -> Mat[float64];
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
    $fn:"inv"($self_ref) -> Result[Mat[T], $string];
    $fn:"left_div"($self_ref, &Mat[T] rhs_b) -> Mat[T];   # Solves self * X = rhs_b
    $fn:"right_div"($self_ref, &Mat[T] denom_A) -> Mat[T];# Solves X * denom_A = self
    $fn:"det"($self_ref) -> T;
    $fn:"trace"($self_ref) -> T;
    $fn:"rank"($self_ref, float64 tol <- -1.0) -> u64;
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
    $mtd: "sqrtm"(&Mat[float64] A, bool blocksize <- false) -> Mat[cmplx-float64];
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
    MatrixKernelStateMachine, execute_tiled_gemm_pipeline
};
```

---

# 5. STRUCTURED MATRICES (TOEPLITZ, CIRCULANT, HANKEL, VANDERMONDE, BANDED) & MATRIX CONDITIONING (`$std::linalg::structured`)

## 1. Special Structured Matrices & $O(N \log N)$ Fast Multiplication
- **Toeplitz, Circulant, Hankel, Vandermonde, Hilbert & Cauchy Matrices**: Specialized $O(N)$ storage representations (`ToeplitzCirculantMat`, `BandMatrix`) with **$O(N \log N)$ FFT circulant embedding matrix-vector multiplication** and **$O(N^2)$ Levinson–Durbin / Trench Toeplitz linear solvers**!
- **Matrix Conditioning, Numerical Rank & Subspace Angles**: 1-norm Hager–Higham condition estimator (`cond_1_est` without full $O(n^3)$ inversion), exact Skeel condition number, principal angles between subspaces $\theta_k(\mathcal{U}, \mathcal{V}) = \arccos(\sigma_k(Q_U^T Q_V))$, and Gershgorin circle eigenvalue bounds.

```vetra
@error_band("E12340..E12359")
$enum: LinalgMatrixError { DimensionMismatchFault, SingularMatrixFault, NonPositiveDefiniteFault, IllConditionedWarning }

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

# 6. TILED BLAS-3 / AMX MATRIX KERNEL PIPELINE & FORMAL `$stmac` SPECIFICATION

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

$stmac: MatrixKernelStateMachine {
    $states: {
        $state_mat_alloc_uninitialized,
        $state_mat_layout_tiled,
        $state_mat_blas3_gemm_panel,
        $state_mat_strassen_recursive,
        $state_mat_sparse_spmm_accum,
        $state_mat_operation_complete,
        $state_mat_singular_or_dim_fault
    };
    $initial: $state_mat_alloc_uninitialized;
    $terminal: { $state_mat_operation_complete, $state_mat_singular_or_dim_fault };

    $trans: $state_mat_alloc_uninitialized -> $state_mat_singular_or_dim_fault : "inner_dimensions_incompatible";
    $trans: $state_mat_alloc_uninitialized -> $state_mat_layout_tiled : "pack_morton_z_cache_panels";
    $trans: $state_mat_layout_tiled -> $state_mat_blas3_gemm_panel : "dispatch_avx512_amx_microkernel";
    $trans: $state_mat_layout_tiled -> $state_mat_strassen_recursive : "dispatch_strassen_winograd_7mul";
    $trans: $state_mat_layout_tiled -> $state_mat_sparse_spmm_accum : "dispatch_csr_gustavson_row_accum";
    $trans: $state_mat_blas3_gemm_panel -> $state_mat_operation_complete : "unpack_c_tile_and_finalize";
    $trans: $state_mat_strassen_recursive -> $state_mat_operation_complete : "recombine_quadrant_blocks";
    $trans: $state_mat_sparse_spmm_accum -> $state_mat_operation_complete : "compress_output_csr";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_tiled_gemm_pipeline"(&Mat[float64] A, &Mat[float64] B) -> Result[Mat[float64], LinalgMatrixError] {
    $if (A.cols != B.rows) {
        $ret Err(LinalgMatrixError::DimensionMismatchFault);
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

# 7. COMPLETE API REFERENCE ADDENDUM — SPARSE FORMATS, BLOCK MATRICES, EDGE CASES & BENCHMARKS

## 1. Missing Structs & Enums (`SparseFormat`, `BlockMatrix2x2`, `MatrixPencil`, `MatrixCondReport`)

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

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `A.matmul(B)` with `A.cols != B.rows` | `LinalgMatrixError::DimensionMismatchFault` | Audited before packing BLAS-3 panels |
| `A.inv()` on singular / rank-deficient matrix | `Err("SingularMatrixFault")` | `rcond < eps * max(m, n)` |
| `cross_product(u, v)` with `len != 3 && len != 7` | `DimensionMismatchFault` | 2D returns scalar determinant `u[0]*v[1] - u[1]*v[0]` via `cross_2d` |
| `bellman_ford` / `johnson` with negative cycle | `Err(SparseWarning::NegativeCycleError)` | `dijkstra` requires non-negative edge weights |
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

