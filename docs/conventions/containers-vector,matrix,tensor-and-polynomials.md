# CONTAINERS SPECIFICATION: VECTORS (`$vec`), MATRICES (`$mat`), TENSORS (`$tensor`) & POLYNOMIAL CONVENTIONS

- **NOTE**: This specification defines the canonical, end-to-end language conventions and operational semantics for the first-class mathematical containers **`$vec`**, **`$mat`**, and **`$tensor`**, as well as the polynomial algebraic conventions (**`$poly`**) in the Vetra language.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)). Traditional dunder syntax (`__init__`, `__matmul__`, `__mul__`, `__call__`, etc.) is strictly forbidden (`E0801`–`E0810`, `ERR_MOD_501`). All state machines strictly declare one explicit struct per state (`$struct: $state_*`, `E4001`).
- **NOTE**: Companion specifications include the Vetra Unified Tensor Engine ([`../engines/tensor-engine.md`](../engines/tensor-engine.md)), General Operations ([`operations.md`](operations.md)), Language Keywords & State Machines ([`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)), and Standard Linear Algebra Packages ([`../std/math/std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md), [`../std/math/std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md), [`../std/math/std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md)).

---

# 1. CORE ARCHITECTURAL OVERVIEW & CONTAINER TAXONOMY

In Vetra, vectors, matrices, tensors, and polynomials are not external third-party constructs or unoptimized wrapper objects. They are **first-class native containers** integrated directly into the compiler AST, semantic analyzer, and intermediate representation (VIR). They map directly to physical hardware storage units (SIMD registers, unified virtual memory `$vmem`, accelerator tensor tiles, and DMA streams).

```mermaid
flowchart TD
    subgraph LanguageContainers["Vetra Native Mathematical Containers"]
        VEC["$vec<T, N>\nRank-1 Algebraic Vector\nContiguous SIMD-Aligned"]
        MAT["$mat<T, R, C>\nRank-2 Algebraic Matrix\nStrided Row/Col-Major"]
        TENSOR["$tensor<T, [Dims...]>\nRank-N Multidimensional Tensor\nStrided View / Zero-Copy"]
        POLY["$poly<T, Deg>\nPolynomial Container\nCoefficient Vector & Dual Basis"]
    end

    subgraph MemoryBacking["Hardware & Memory Subsystem Mapping"]
        REG["SIMD / Vector Registers\n(AVX-512, NEON, SVE2, AMX)"]
        VMEM["Unified Virtual Memory ($vmem)\nTier-1 Host RAM / Tier-2 VRAM"]
        TILE["Hardware Tensor Accelerators\n(Tensor Cores, Matrix Units)"]
    end

    VEC --> REG
    VEC --> VMEM
    MAT --> VMEM
    MAT --> TILE
    TENSOR --> VMEM
    TENSOR --> TILE
    POLY --> VEC
```

### The Four Mathematical Containers at a Glance

| Container Token | Mathematical Rank | Default Memory Layout | Static Sizing Syntax | Dynamic Sizing Syntax | Primary Operators & Keywords |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`$vec`** | 1 (1D) | Contiguous 1D buffer, 64-byte cache/SIMD aligned | `$vec<T, N>` | `$vec<T>` | `*@` (dot), `@*` (Hadamard), `@@` (dyadic), `%*` (cross), `+++` (prefix sum), `<<&s` (shift), `<<&r` (roll) |
| **`$mat`** | 2 (2D) | 2D strided buffer (Row-Major standard, Col-Major BLAS view) | `$mat<T, R, C>` | `$mat<T>` | `@` (matmul), `@*` (Hadamard), `*@` (Frobenius inner), `@@` (Kronecker), `$eigval`, `$eigvec`, `**` (power), `$inv`, `$det`, `$trace` |
| **`$tensor`** | $N$ ($N \ge 0$) | Arbitrary strided layout ($\mathbf{s} \in \mathbb{N}^N$, $\mathbf{w} \in \mathbb{Z}^N$) | `$tensor<T, [D0, D1, ...]>` | `$tensor<T, Rank>` | `@` (batch matmul), `@*` (broadcast), `@@` (tensor product), `*@` (contraction), `$diagconv` (zero-memory diagonal), `$einsum` |
| **`$poly`** | 1 (Algebraic) | Coefficient vector `$vec<T, Deg+1>` over specified basis | `$poly<T, Deg>` | `$poly<T>` | `+`, `-`, `*` (Cauchy/FFT convolution), `/` & `%` (Euclidean `divmod`), `/*` (GCD), `*/` (LCM), `$deriv`, `$integ`, `$roots` |

---

# 2. THE VECTOR CONTAINER: `$vec`

The `$vec` container represents a 1-dimensional mathematical vector over a scalar field `T` (e.g., `f32`, `f64`, `bf16`, `cmplx-f64`, `i64`). It is distinguished from a raw general array (`$arr` or `Arr[T:N]`) by its algebraic operator semantics, geometric transformations, and automatic hardware vector register alignment.

## 2.1 Declaration, Construction & Literal Syntax

```vetra
// Compile-time fixed-size 3D and 4D vectors
$var: v3 <- $vec<f64, 3>[1.0, 2.0, 3.0]
$var: v4 <- $vec<f32, 4>[0.0, 1.0, 0.0, 1.0]

// Dynamic heap/vmem allocated vector
$var: v_dyn <- $vec<f32>::with_capacity(1024)

// Factory constructors
$var: v_zeros <- $vec<f64, 5>::zeros()
$var: v_ones  <- $vec<f64, 5>::ones()
$var: v_unit  <- $vec<f64, 4>::unit_basis(2)           // [0.0, 0.0, 1.0, 0.0]
$var: v_line  <- $vec<f32>::linspace(0.0, 10.0, 50)   // 50 uniformly spaced points
$var: v_range <- $vec<i32>::range(0, 100, 2)           // [0, 2, 4, ..., 98]
```

## 2.2 Vector Algebraic Operations

### 1. Vector Addition, Subtraction & Scalar Scaling
Standard arithmetic operators `+` and `-` operate elementwise with SIMD vectorization. Scalar multiplication and division use `*` and `/`:

```vetra
$var: a <- $vec<f64, 3>[1.0, 2.0, 3.0]
$var: b <- $vec<f64, 3>[4.0, 5.0, 6.0]

$var: c_add <- a + b       // [5.0, 7.0, 9.0]
$var: c_sub <- b - a       // [3.0, 3.0, 3.0]
$var: c_scal <- a * 2.5    // [2.5, 5.0, 7.5]
$var: c_div  <- b / 2.0    // [2.0, 2.5, 3.0]
```

### 2. Inner Product / Dot Product (`*@` or `$dotprod`)
The dot product computes the algebraic scalar product:
$$\mathbf{u} \cdot \mathbf{v} = \sum_{i=1}^N u_i v_i \quad \text{or} \quad \sum_{i=1}^N \overline{u_i} v_i \text{ (complex conjugate)}$$

```vetra
$var: u <- $vec<f64, 3>[1.0, 3.0, -5.0]
$var: v <- $vec<f64, 3>[4.0, -2.0, -1.0]

// Operator syntax
$var: dot_res <- u *@ v    // 1*4 + 3*(-2) + (-5)*(-1) = 4 - 6 + 5 = 3.0

// Keyword equivalence
$var: dot_kw  <- $dotprod(u, v)
```

### 3. Elementwise / Hadamard Multiplication (`@*` or `$elemul`)
Multiplies two vectors element-by-element without contraction:

```vetra
$var: hadamard <- u @* v   // [4.0, -6.0, 5.0]
```

### 4. Outer / Dyadic Product (`@@` or `$tprod`)
Computes the tensor product of two rank-1 vectors, yielding a rank-2 matrix $M_{ij} = u_i v_j \in \$mat<T, N, M>$:

```vetra
$var: outer_mat <- u @@ v  // Result is $mat<f64, 3, 3>
```

### 5. Vector Cross Product (`%*` or `$cross`)
Supported for 3-dimensional vectors in $\mathbb{R}^3$ (and 7-dimensional octonionic vectors in $\mathbb{R}^7$):
$$\mathbf{u} \times \mathbf{v} = (u_2 v_3 - u_3 v_2)\mathbf{i} + (u_3 v_1 - u_1 v_3)\mathbf{j} + (u_1 v_2 - u_2 v_1)\mathbf{k}$$

```vetra
$var: i_hat <- $vec<f64, 3>[1.0, 0.0, 0.0]
$var: j_hat <- $vec<f64, 3>[0.0, 1.0, 0.0]
$var: k_hat <- i_hat %* j_hat  // [0.0, 0.0, 1.0]
```

### 6. Vector Norms, Normalization & Geometric Projections

```vetra
$var: v <- $vec<f64, 3>[3.0, -4.0, 0.0]

$var: l1_norm   <- v.norm_l1()      // |3| + |-4| + |0| = 7.0
$var: l2_norm   <- v.norm()         // sqrt(3^2 + (-4)^2 + 0^2) = 5.0 (Euclidean)
$var: linf_norm <- v.norm_inf()     // max(|3|, |-4|, |0|) = 4.0

// Unit normalization: v / ||v||
$var: v_unit <- v.normalized()      // [0.6, -0.8, 0.0]

// Orthogonal projection of u onto v: (u *@ v / v *@ v) * v
$var: proj_u_on_v <- u.project_onto(v)
// Orthogonal rejection (perpendicular component): u - proj_u_on_v
$var: rej_u_on_v  <- u.reject_from(v)
```

### 7. Extrapolating Cumulative Streams & Buffer Shifts to Vectors
Vetra's basic stream operators (`++`, `+++`, `--`, `---`) and shift/rotate operators (`<<&s`, `>>&s`, `<<&r`, `>>&r`) extrapolate directly to vectors:

```vetra
$var: v_raw <- $vec<i32, 5>[1, 2, 3, 4, 5]

// Cumulative prefix sum (+++) and prefix difference (---)
$var: v_cumsum <- +++v_raw          // [1, 3, 6, 10, 15]
$var: v_cumdiff <- ---v_raw         // [1, -1, -4, -8, -13]

// Zero-padding vector shift: elements shift left, right padded with 0
$var: v_shift_left <- v_raw <<&s 1  // [2, 3, 4, 5, 0]

// Circular vector roll/rotate: elements rotate circularly
$var: v_roll_right <- v_raw >>&r 1  // [5, 1, 2, 3, 4]
```

---

# 3. THE MATRIX CONTAINER: `$mat`

The `$mat` container represents a 2-dimensional mathematical matrix over scalar field `T`. It carries explicit row and column dimensions, supports multiple memory representations (Row-Major standard, Column-Major for hardware BLAS, Banded, and Sparse), and powers linear transformations, spectral decomposition, and system solving.

## 3.1 Declaration, Construction & Memory Topology

```vetra
// 3x3 Matrix compile-time static definition
$var: A <- $mat<f64, 3, 3>[
    [1.0, 2.0, 3.0],
    [0.0, 1.0, 4.0],
    [5.0, 6.0, 0.0]
]

// Dynamic rectangular matrix
$var: M_dyn <- $mat<f32>::with_shape(128, 256)

// Factory constructors
$var: I3     <- $mat<f64, 3, 3>::eye()                   // Identity matrix
$var: Z_mat  <- $mat<f64, 4, 4>::zeros()                 // Zero matrix
$var: D_mat  <- $mat<f64, 3, 3>::diag($vec[2.0, 5.0, 9.0]) // Diagonal matrix
```

## 3.2 Matrix Multiplication, Vectors & Contractions

### 1. Matrix Multiplication (`@` or `$matmul`)
Evaluates $C = A B$ where $A \in \mathbb{R}^{M \times K}$ and $B \in \mathbb{R}^{K \times N}$ yielding $C \in \mathbb{R}^{M \times N}$:

```vetra
$var: B <- $mat<f64, 3, 2>[
    [1.0, 2.0],
    [3.0, 4.0],
    [5.0, 6.0]
]

// Matrix @ Matrix multiplication
$var: C <- A @ B                           // Result is $mat<f64, 3, 2>
$var: C_kw <- $matmul(A, B)

// Matrix @ Vector linear map (yielding a $vec)
$var: x <- $vec<f64, 3>[1.0, 0.5, -2.0]
$var: y <- A @ x                           // Result is $vec<f64, 3>
```

### 2. Elementwise Hadamard Multiplication (`@*` or `$elemul`)
Performs entry-by-entry multiplication: $C_{ij} = A_{ij} B_{ij}$. Requires matching matrix dimensions:

```vetra
$var: A1 <- $mat<f64, 2, 2>[[1.0, 2.0], [3.0, 4.0]]
$var: A2 <- $mat<f64, 2, 2>[[5.0, 6.0], [7.0, 8.0]]
$var: H  <- A1 @* A2                       // [[5.0, 12.0], [21.0, 32.0]]
```

### 3. Frobenius Inner Product (`*@` or `$dotprod`)
Computes the Frobenius matrix inner product:
$$\langle A, B \rangle_F = A *@ B = \sum_{i=1}^M \sum_{j=1}^N A_{ij} B_{ij} = \text{Tr}(A^T B)$$

```vetra
$var: frob_scalar <- A1 *@ A2              // 5 + 12 + 21 + 32 = 70.0
```

### 4. Kronecker Product (`@@` or `$tprod`)
Computes the block matrix Kronecker product $A \otimes B \in \$mat<T, R_A R_B, C_A C_B>$:

```vetra
$var: K <- A1 @@ A2                        // Result is $mat<f64, 4, 4>
```

## 3.3 Linear Solvers, Inverses, Decompositions & Eigensystems

```vetra
$var: S <- $mat<f64, 3, 3>[
    [4.0, 1.0, 2.0],
    [1.0, 5.0, 3.0],
    [2.0, 3.0, 6.0]
]

// Transpose (A^T) and Conjugate Transpose (A^H)
$var: S_T <- S.transpose()                 // or S.T
$var: S_H <- S.adjoint()                   // or S.H

// Determinant, Trace, and Matrix Inverses
$var: det_S  <- $det(S)                    // Matrix determinant
$var: tr_S   <- $trace(S)                  // Trace: sum of diagonal entries
$var: inv_S  <- $inv(S)                    // Exact inverse S^(-1) (O(N^3) LU)
$var: pinv_S <- $pinv(S)                   // Moore-Penrose pseudo-inverse (SVD)

// Solving Linear System S * x = b directly without explicit inversion
$var: b <- $vec<f64, 3>[7.0, 8.0, 9.0]
$var: x_sol <- $solve(S, b)                // Solves via Cholesky/LU forward-back substitution

// Matrix powers and matrix exponential
$var: S_sq  <- S ** 2                      // S @ S
$var: exp_S <- $expm(S)                    // Matrix exponential e^S via Padé approximation

// Eigensolvers
$var: lambda_vals <- $eigval(S)            // Returns $vec<f64, 3> of eigenvalues
$var: (vals, vecs) <- $eigvec(S)           // Returns (eigenvalues: $vec, eigenvectors: $mat)

// Matrix Decompositions
$var: (L, U, P)   <- S.decomp_lu()         // LU decomposition with partial pivoting
$var: (Q, R)      <- S.decomp_qr()         // QR decomposition via Householder reflectors
$var: L_chol      <- S.decomp_cholesky()   // Cholesky decomposition S = L * L^T (S > 0)
$var: (U, Sigma, V_T) <- S.decomp_svd()    // Singular Value Decomposition S = U * Sigma * V^T
```

---

# 4. THE TENSOR CONTAINER: `$tensor`

The `$tensor` container generalizes vectors (rank 1) and matrices (rank 2) to **arbitrary $N$-dimensional hyper-volumes** ($N \ge 0$). It supports zero-copy strided views, dynamic memory tiering ([`tensor-engine.md`](../engines/tensor-engine.md)), multi-head attention projections, and Einstein summation contractions.

## 4.1 Declaration, Shapes & Strides

```vetra
// 4D Batched Image Tensor: [Batch, Channels, Height, Width]
$var: img_batch <- $tensor<f32, [32, 3, 224, 224]>::zeros()

// Rank-3 Dynamic Tensor
$var: T_dyn <- $tensor<f32, 3>::with_shape([16, 64, 128])

// Strided View & Slicing (Zero-Copy)
// Takes batch index 0, all channels, spatial crop [32..160, 32..160]
$var: crop_view <- img_batch[0, .., 32..160, 32..160]
```

## 4.2 Tensor Contractions, Broadcasting & Zero-Memory Diagonals

### 1. Batched Matrix Multiplication (`@` or `$matmul`)
When applied to rank $N \ge 3$ tensors, `@` automatically performs batched matrix multiplication across the trailing 2 dimensions while broadcasting the leading batch dimensions:

```vetra
$var: Q <- $tensor<f32, [8, 12, 128, 64]>::randn()  // [Batch, Heads, Seq_Q, Dim]
$var: K <- $tensor<f32, [8, 12, 64, 128]>::randn()  // [Batch, Heads, Dim, Seq_K]

$var: Attn_Scores <- Q @ K                          // Yields [8, 12, 128, 128]
```

### 2. Multi-Dimensional Broadcasting (`@*` or `$elemul`)
Broadcasting follows the standard right-aligned dimension alignment law:
$$\text{Dimensions match if } D_A = D_B \text{ or } D_A = 1 \text{ or } D_B = 1$$

```vetra
$var: A_feat <- $tensor<f32, [32, 64, 1, 1]>::randn()
$var: B_bias <- $tensor<f32, [1,  64, 28, 28]>::randn()

$var: Fused <- A_feat @* B_bias                     // Broadcasts to [32, 64, 28, 28]
```

### 3. Zero-Memory Virtual Diagonal Conversion (`$diagconv`)
Converts an $N$-D tensor into an $(N+1)$-D or $(N+M)$-D virtual diagonal tensor without allocating memory. The underlying storage stride is set to zero for non-diagonal axes, evaluating off-diagonal indices to `0.0` inside registers:

```vetra
$var: diag_vec <- $vec<f32, 4>[2.0, 4.0, 6.0, 8.0]

// Virtual diagonal matrix: 4x4 matrix using only 4 elements of memory!
$var: D_virt <- $diagconv(diag_vec, axis: 0)        // Rank-2 view, Delta_Bytes = 0
```

### 4. Einstein Summation (`$einsum`)
Parsed via the native Regex Parser Engine ([`../engines/regex-parser-engine.md`](../engines/regex-parser-engine.md)), `$einsum` allows defining arbitrary multi-tensor contractions in declarative subscript notation:

```vetra
// 1. Trace of a matrix: A_ii -> scalar
$var: trace_val <- $einsum("ii->", A)

// 2. Transpose: A_ij -> A_ji
$var: A_trans  <- $einsum("ij->ji", A)

// 3. Multi-Head Attention Q-K contraction:
$var: Attn <- $einsum("bhqd,bhkd->bhqk", Q, K)

// 4. Mode-2 Tensor-Matrix Product:
$var: Mode2_Prod <- $einsum("ijk,jl->ilk", Tensor_3D, Matrix_M)
```

---

# 5. POLYNOMIAL CONVENTIONS: `$poly`

In Vetra, polynomial algebra is tightly integrated with vector and matrix containers. A polynomial $P(x) = \sum_{k=0}^n c_k x^k$ can be manipulated either through its underlying coefficient vector `$vec<T, N>` or through the specialized algebraic container `$poly<T>`:

```vetra
// P(x) = 2 + 3x - 5x^2 + x^3
$var: p1 <- $poly<f64>[2.0, 3.0, -5.0, 1.0]

// Constructing from roots: (x - 1)(x - 2)(x - 3) = -6 + 11x - 6x^2 + x^3
$var: p2 <- $poly<f64>::from_roots([1.0, 2.0, 3.0])
```

## 5.1 Polynomial Arithmetic, Convolutions & Division

### 1. Addition & Subtraction (`+`, `-`)
Vectors of differing degrees are automatically aligned and zero-padded:

```vetra
$var: p_sum <- p1 + p2
$var: p_diff <- p1 - p2
```

### 2. Polynomial Multiplication (`*` or `@*` — Cauchy Convolution)
Multiplying two polynomials multiplies their generating functions, which corresponds to the discrete linear convolution of their coefficient vectors:
$$c_k = \sum_{j=0}^k a_j b_{k-j}$$
The compiler automatically selects the optimal algorithmic path based on degree $N$:
- $N < 32$: Direct $O(N^2)$ unrolled SIMD loop.
- $32 \le N < 256$: Karatsuba divide-and-conquer algorithm ($O(N^{1.585})$).
- $N \ge 256$: FFT / Number Theoretic Transform (NTT) convolution ($O(N \log N)$) via [`$std::transforms`](../std/math/std-transforms-library.md).

```vetra
$var: p_prod <- p1 * p2            // Degree: deg(p1) + deg(p2)
```

### 3. Euclidean Division & Remainder (`/`, `%`, `divmod`)
Computes quotient $Q(x)$ and remainder $R(x)$ such that $P(x) = Q(x) D(x) + R(x)$ with $\deg(R) < \deg(D)$:

```vetra
$var: num <- $poly<f64>[-4.0, 0.0, 1.0]    // x^2 - 4
$var: den <- $poly<f64>[-2.0, 1.0]         // x - 2

$var: q <- num / den                       // Quotient: x + 2
$var: r <- num % den                       // Remainder: 0

$var: (quot, rem) <- $poly::divmod(num, den)
```

### 4. Polynomial Number Theory: GCD (`/*`) & LCM (`*/`)
Vetra's basic number-theoretic operators extrapolate directly to polynomial rings $K[x]$ via the Euclidean algorithm:

```vetra
// Polynomial Greatest Common Divisor (GCD)
$var: gcd_poly <- num /* den               // Result: x - 2

// Polynomial Least Common Multiple (LCM)
$var: lcm_poly <- num */ den               // Result: x^2 - 4
```

## 5.2 Polynomial Calculus & Root Finding

### 1. Formal Differentiation & Integration
Evaluated purely in coefficient space without numerical approximation errors:
$$P'(x) = \sum_{k=1}^n k c_k x^{k-1}, \quad \int P(x) dx = C + \sum_{k=0}^n \frac{c_k}{k+1} x^{k+1}$$

```vetra
$var: p_deriv <- $deriv(p1)                // 3 - 10x + 3x^2
$var: p_integ <- $integ(p1, const: 0.0)    // 2x + 1.5x^2 - 1.6667x^3 + 0.25x^4
```

### 2. Root Solving via Companion Matrix Eigensolvers
The roots of a monic polynomial $P(x) = c_0 + c_1 x + \dots + c_{n-1} x^{n-1} + x^n$ are the exact eigenvalues of its **Frobenius Companion Matrix**:
$$C(P) = \begin{bmatrix} 0 & 0 & \dots & 0 & -c_0 \\ 1 & 0 & \dots & 0 & -c_1 \\ 0 & 1 & \dots & 0 & -c_2 \\ \vdots & \vdots & \ddots & \vdots & \vdots \\ 0 & 0 & \dots & 1 & -c_{n-1} \end{bmatrix}$$

```vetra
// Computes companion matrix
$var: comp_mat <- $companion(p1)           // Returns $mat<f64, 3, 3>

// Solves roots via eigenvalue solver
$var: roots <- $eigval(comp_mat)           // Returns $vec<cmplx-f64, 3>

// Direct keyword call
$var: direct_roots <- $roots(p1)
```

## 5.3 Matrix Functional Calculus & Cayley–Hamilton Theorem
A polynomial can be evaluated directly on a square matrix $A \in \$mat<T, N, N>$:
$$P(A) = c_0 I_N + c_1 A + c_2 A^2 + \dots + c_n A^n$$
Evaluated efficiently via Horner's matrix rule or Paterson–Stockmeyer algorithm:

```vetra
$var: A_sq <- $mat<f64, 2, 2>[[1.0, 2.0], [3.0, 4.0]]
$var: poly_eval <- p1(A_sq)                // Evaluates P(A) -> $mat<f64, 2, 2>

// Characteristic Polynomial: p_A(lambda) = det(lambda * I - A)
$var: char_poly <- $charpoly(A_sq)         // Returns $poly<f64, 2>

// Cayley-Hamilton Theorem: A matrix satisfies its own characteristic polynomial: char_poly(A) == 0
$var: cayley_hamilton_zero <- char_poly(A_sq) // Yields $mat::zeros(2, 2)
```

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

To strictly fulfill language invariant `E4001`, all states in linear algebra and polynomial compute pipelines must be declared as individual `$struct: $state_*` structures:

```vetra
// Explicit Structs for Each Individual FSM State (E4001 compliance)
$struct: $state_linalg_uninitialized {
    $field: init_timestamp: u64
}

$struct: $state_linalg_allocating {
    $field: target_rank: u32,
    $field: element_count: u64,
    $field: memory_tier: u8
}

$struct: $state_linalg_computing {
    $field: active_kernel_id: u32,
    $field: flops_executed: u64,
    $field: is_fused: bool
}

$struct: $state_linalg_decomposing {
    $field: decomposition_type: str, // "SVD", "QR", "LU", "Cholesky"
    $field: iterations_done: u32
}

$struct: $state_linalg_spectral_solved {
    $field: condition_number: f64,
    $field: eigenvalues_count: u32
}

$struct: $state_linalg_reclaimed {
    $field: bytes_freed: u64
}

// Formal State Machine Orchestrating the Linear Algebra Lifecycle
$stmac: LinearAlgebraPipelineStateMachine {
    $states: [
        $state_linalg_uninitialized,
        $state_linalg_allocating,
        $state_linalg_computing,
        $state_linalg_decomposing,
        $state_linalg_spectral_solved,
        $state_linalg_reclaimed
    ]

    $transition: ($state_linalg_uninitialized -> $state_linalg_allocating) on "allocate_buffers"
    $transition: ($state_linalg_allocating -> $state_linalg_computing) on "dispatch_kernel"
    $transition: ($state_linalg_computing -> $state_linalg_decomposing) on "begin_decomposition"
    $transition: ($state_linalg_decomposing -> $state_linalg_spectral_solved) on "converge_eigenvalues"
    $transition: ($state_linalg_spectral_solved -> $state_linalg_reclaimed) on "free_memory"
}
```

---

# 8. DIAGNOSTICS & ERROR HANDLING (`E9100`–`E9199`)

The compiler sema and runtime diagnostics engine enforces strict safety bounds on `$vec`, `$mat`, `$tensor`, and `$poly`:

| Error Code | Identifier | Description & Trigger Condition |
| :--- | :--- | :--- |
| `E9101` | `ERR_VEC_DIM_MISMATCH` | Triggered when binary vector operations (`+`, `-`, `@*`, `*@`, `%*`) are invoked on vectors with unequal dimension lengths. |
| `E9102` | `ERR_MAT_NON_CONFORMABLE` | Triggered on matrix multiplication `A @ B` when inner dimensions $C_A \ne R_B$. |
| `E9103` | `ERR_MAT_NON_SQUARE` | Triggered when invoking operations requiring square matrices (`$det`, `$inv`, `$trace`, `$eigval`, `$expm`) on non-square matrices. |
| `E9104` | `ERR_MAT_SINGULAR` | Triggered when attempting exact matrix inversion (`$inv(A)`) or linear solving on a matrix with $\det(A) = 0$. |
| `E9105` | `ERR_MAT_NON_POSITIVE_DEFINITE`| Triggered on Cholesky decomposition (`decomp_cholesky()`) when the input matrix is not symmetric positive-definite ($A \not\succ 0$). |
| `E9106` | `ERR_TENSOR_RANK_MISMATCH` | Triggered when tensor operations expect a specific rank (e.g., batched `@` expecting rank $\ge 2$). |
| `E9107` | `ERR_TENSOR_BROADCAST_INCOMPATIBLE`| Triggered when tensor shapes cannot be right-aligned and broadcasted during `@*`. |
| `E9108` | `ERR_POLY_ZERO_DIVISOR` | Triggered during Euclidean polynomial division (`/`, `%`, `divmod`, `/*`, `*/`) when the divisor polynomial is the zero polynomial $0$. |
| `E9109` | `ERR_CROSS_PROD_INVALID_DIM` | Triggered when vector cross product (`%*` or `$cross`) is called on vectors whose dimension is neither 3 nor 7. |

---

# 9. COMPLETE END-TO-END CONCRETE PROGRAM

The following self-contained pure-Vetra program demonstrates the end-to-end synergy of `$vec`, `$mat`, `$tensor`, `$poly`, eigensolvers, and matrix functional calculus:

```vetra
$module: linalg_polynomial_demo

$import: $std::io
$import: $std::tensor
$import: $std::linalg

$fn: "main"() -> i32 {
    $io::println("=== Vetra Vector, Matrix, Tensor & Polynomial Integration ===")

    // 1. Vector Operations
    $var: u <- $vec<f64, 3>[1.0, 2.0, 3.0]
    $var: v <- $vec<f64, 3>[4.0, 5.0, 6.0]
    $var: dot_prod <- u *@ v
    $var: cross_prod <- u %* v
    $var: outer_prod <- u @@ v   // Yields $mat<f64, 3, 3>

    $io::println("Dot Product (u *@ v): {}", dot_prod)

    // 2. Matrix Operations & Spectral Resolution
    $var: A <- $mat<f64, 3, 3>[
        [2.0, -1.0, 0.0],
        [-1.0, 2.0, -1.0],
        [0.0, -1.0, 2.0]
    ]

    $var: eigenvals <- $eigval(A)
    $var: tr_A <- $trace(A)
    $var: det_A <- $det(A)

    $io::println("Matrix Trace: {}, Determinant: {}", tr_A, det_A)

    // 3. Polynomial Evaluation & Cayley-Hamilton Verification
    // Construct characteristic polynomial of A: p(lambda) = det(lambda * I - A)
    $var: p_char <- $charpoly(A)

    // Evaluate polynomial on matrix: p(A) should be zero matrix
    $var: zero_check <- p_char(A)

    // 4. Tensor Operations & Einstein Summation
    $var: T1 <- $tensor<f32, [2, 3, 4]>::ones()
    $var: T2 <- $tensor<f32, [2, 4, 5]>::ones()
    $var: T_batched <- T1 @ T2   // Yields [2, 3, 5]

    // Einstein Contraction: Contraction over trailing axes
    $var: Contracted <- $einsum("bij,bjk->bik", T1, T2)

    $io::println("Computation successfully concluded with zero errors.")
    $return: 0
}

$export: [
    $vec,
    $mat,
    $tensor,
    $poly,
    LinearAlgebraPipelineStateMachine
]
```


---

# 10. SUPPLEMENTAL REFERENCE: COMPLEXITY, OWNERSHIP, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. Cross-Language Algebraic Container Comparison

| Concept | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1D vector | `$vec<T, N>` / `$vec<T>` | `T[N]` / `T*` | `std::valarray` / `Eigen::Vector` | `numpy.ndarray` (1D) | `nalgebra::SVector` | `double[]` / EJML |
| 2D matrix | `$mat<T, R, C>` / `$mat<T>` | `T[R][C]` | `Eigen::Matrix` / `std::mdspan` | `numpy.ndarray` (2D) | `nalgebra::Matrix` / `ndarray` | EJML `SimpleMatrix` |
| $N$-D tensor | `$tensor<T, [Dims...]>` | manual strided | `xtensor` / `Eigen::Tensor` | `torch.Tensor` / `numpy` | `ndarray::ArrayD` / `burn` | ND4J / DJL |
| Polynomial | `$poly<T, Deg>` / `$poly<T>` | manual array | `boost::math::polynomial` | `numpy.polynomial` | third-party crates | Apache Commons Math |
| Matrix multiply | `@` / `$matmul` | BLAS `cblas_sgemm` | `A * B` (Eigen) | `@` | `.dot()` | `.mult()` |
| Einstein sum | `$einsum("...", ...)` | manual loops | `Eigen::einsum` | `np.einsum` / `torch.einsum` | `einsum` crates | manual |

## 2. Operation Complexity, Ownership & Thread-Safety

| Operation | Time Complexity | Space / Allocation | Ownership & Thread-Safety |
| :--- | :--- | :--- | :--- |
| `$vec` `+`, `-`, `@*`, `*@`, `+++` | $O(N)$ SIMD | New `$vec` or scalar (`*@` = $O(1)$ extra) | Immutable `&` inputs; `Send`+`Sync` for read views |
| `$mat` `A @ B` ($M\times K @ K\times N$) | $O(M K N)$ tiled | New `$mat<T, M, N>` in `$vmem` | Read-only borrows of `A`, `B`; accelerator stream-safe |
| `decomp_lu` / `qr` / `svd` / `$inv` / `$eigval` | $O(N^3)$ | Output factor matrices / vectors | Allocates factor buffers; pure functional |
| `$diagconv(v)` | $O(1)$ | **$0$ bytes** (virtual strided view) | Borrows `v`; lifetime tied to `v` |
| `$tensor` slicing `T[...]` | $O(\text{rank})$ | **$0$ bytes** (zero-copy view) | Borrow-checked against mutation of `T` |
| `$poly` `*` (degree $N$) | $O(N^2)$ / $O(N^{1.585})$ / $O(N \log N)$ | $O(N)$ coefficients | Value/owned; FFT scratchpad in `$tier0_cache` |

## 3. Edge Cases & Diagnostic Guarantees
1. **0-D Scalar Tensor**: `$tensor<T, []>` has rank 0 and 1 element; broadcasting aligns trailing dimensions with `1`.
2. **Singular & Near-Singular Matrices**: `$inv(A)` raises `E9104` (`ERR_MAT_SINGULAR`) when $\det(A) = 0$; use `$pinv(A)` for rank-deficient least-squares solutions.
3. **Cross Product Dimension**: `%*` / `$cross` is defined strictly for $\mathbb{R}^3$ and $\mathbb{R}^7$ (`E9109` otherwise).
4. **Complex Inner Product**: For `cmplx-*` vectors, `u *@ v` conjugates the first operand ($\sum \overline{u_i} v_i$) to preserve positive-definiteness of $\|u\|_2^2 = u *@ u$.
5. **Leading Zero Coefficients in `$poly`**: Trailing high-degree zeros are trimmed during degree normalization (`deg(0)` treated as $-\infty$ / sentinel `0` with `E9108` on division).

## 4. Platform, Performance & Testing Guidance
- **Hardware Dispatch**: `$mat` and `$tensor` contractions lower to NVIDIA TensorCore / AMD MFMA / Intel AMX when `@target_tile("tensorcore")` is active, and to AVX-512 / SVE2 / NEON on CPU.
- **Testing & Benchmarking**: Verify algebraic identities ($A @ A^{-1} \approx I$, Cayley–Hamilton $p_A(A) \approx 0$, `(p / q) * q + (p % q) == p`), `$diagconv` $\Delta\text{Bytes} = 0$, and `E9101`–`E9109` error paths via `vetra test` and `vetra bench --big-o`.

## 5. Cross-Links
- Tensor Engine lowering: [`tensor-engine.md`](../engines/tensor-engine.md)
- Linear algebra stdlib: [`std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md)
- Diagnostic catalog: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
