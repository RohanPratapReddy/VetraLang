# HIGH-PERFORMANCE COMPILATION-FUSED ZERO-OVERHEAD TENSOR ENGINE SPECIFICATION (tensor-engine.md)

- **NOTE**: This specification defines the complete end-to-end architecture of the **Vetra Tensor Engine** (`tensor-engine.md`), powering all multidimensional array, matrix, tensor algebra, autograd tape, and hardware-accelerated linear algebra operations across Vetra (`$std::linalg`, `$std::tensor`, `$std::dl`, and `$ppl`).
- **NOTE**: The Vetra Tensor Engine is deliberately engineered from first principles to **overcome and eliminate the four foundational computational, memory, and synchronization bottlenecks of legacy tensor frameworks (such as PyTorch)**:
  1. **Python Interpretation & Eager Dispatch Overhead**: Eliminated via native compiled VIR SSA graph capture, AOT/JIT fusion of elementwise and contraction kernels, and zero-Python lock-free micro-kernel queues (`< 1 ns` dispatch).
  2. **CPU-GPU Synchronization & PCIe Bandwidth Starvation**: Eliminated via unified six-tier `$vmem` address space (`$tier0_cache`..`$tier5_storage`), non-blocking asynchronous DMA streams by default, zero-copy device-native allocation, speculative `$tc` time-coordinates, and lock-free async scalar reduction registers (`AsyncScalarFuture`).
  3. **VRAM Exhaustion & Memory Fragmentation**: Eliminated via `$vmem` slab memory allocators, automatic mixed precision (`$autocast` FP16/BF16/FP8/NVFP4), selective activation checkpointing (`SelectiveCheckpointPlan`), `PagedAdamW8bit` `$tier1_vram <-> $tier2_dram` paging, FSDP `$pshard` tensor distribution, sub-byte bit packing (`NF4`, `INT4`), and **`$diagconv`** zero-allocation virtual diagonal tensors.
  4. **Data Loading & I/O Starvation**: Eliminated via multi-worker asynchronous prefetch pipelines (`$dataloader`), zero-copy Pinned/HugePages memory, GPU/MPU-resident decoders and augmentations, and memory-mapped streaming from `.vtd` / `.vts` / SafeTensors / Parquet files.
- **NOTE**: Native language tensor operators and keywords include:
  - `[@ or $matmul]`: Matrix multiplication on 2D matrices and batched trailing 2 dimensions of $N$-D tensors.
  - `[@* or * or $elemul]`: Elementwise matrix/tensor multiplication with multi-dimensional broadcasting.
  - `[@@ or $tprod or $tensorproduct]`: Tensor / Kronecker / outer product expanding tensor rank.
  - `[*@ or $dotprod or $dotproduct]`: Vector dot product, Frobenius inner product, and tensor contraction.
  - `$eigval` & `$eigvec`: Intrinsic eigenvalue and eigenvector solvers (Hermitian, symmetric, general).
  - `$diagconv`: Zero-memory virtual diagonal tensor conversion (backend strided view mapping with zero memory footprint growth).
  - `$einsum`: Einstein summation convention operator taking an equation string (parsed via [`regex-parser-engine.md`](regex-parser-engine.md), `$std::regex`), synthesized into an optimal contraction plan, and executed via fused hardware micro-kernels.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is strictly forbidden inside `$fn`, `$cls`, `$struct`, `$stmac`, `$dec`, and `$export` blocks per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model)**: Hyper-Async with minimal internal/backend synchronous gates. Every tensor operation in this document is classified `COMPUTE` (host-side metadata: views, shape inference, descriptor construction), `ASYNC` (kernel launch / DMA completing through `$intr_cycle` on a stream event; the call returns immediately), or `SYNC-GATE` (shape/capability validation, operand `PinGuard` and atomic `__pipeline__` slot commit, GPU-TDR trap). No operation blocks an OS thread on an accelerator; device scalars are read through `AsyncScalarFuture`.
- **NOTE (errors)**: tensor-engine errors live in the registry band `E9000`-`E9199`: legacy `E9001`-`E9007` (struct-style) and the engine slot `E9010..E9059` (`TensorEngineError`); fallible operations return `Result[T, TensorFailure]` (Section 6.1).
- **NOTE (scope)**: container semantics (`$vec`/`$mat`/`$tensor` declarations, views, dtype lattice) are in [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md); named library APIs are in `$std::linalg` / `$std::tensor` / `$std::dl`; this document is the *engine* (capture, fusion, planning, kernels, streams, numerics, autograd interface).

## Table of Contents

| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Architectural comparison: overcoming PyTorch tensor engine bottlenecks | 5 | Complete solutions to the 4 bottlenecks; graph capture, futures, streams, memory planner, distributed, autograd interface |
| 2 | Tensor operator family, shape/dtype algebra, operator registry, numerics | 6 | Engine lifecycle state machine, error codes & `$export` |
| 3 | Zero-memory virtual diagonal conversion (`$diagconv`) | 7 | Hyper-async tensor core: waitlist, lookahead, rate limiter, fallback, sync gates |
| 4 | Einstein summation (`$einsum`) via the regex parser engine | 8 | Reference supplement: contracts, edge cases, parity, tests, migration |
| 9 | Kernel design rules for Vetra's own kernels: CPU blocking/threading, GPU tiling, streams and allocator, kernel registry, collectives, FSDP/MoE pipelines, quantized weights, attention scheduling | | |


---

# 1. ARCHITECTURAL COMPARISON: OVERCOMING PYTORCH TENSOR ENGINE BOTTLENECKS

```text
+-------------------------------------------------------------------------------------------------------------+
|                           VETRA TENSOR ENGINE: ARCHITECTURAL REVOLUTION OVER PYTORCH                        |
+-------------------------------------------------------------------------------------------------------------+
|                                                                                                             |
|  1. DISPATCH OVERHEAD     PyTorch (Eager C10/Python): 2-10 µs per op ──> GPU Idle Under Small Tensors       |
|                           Vetra (Native VIR Graph Fusion):  < 1 ns   ──> Fused Multi-Op Micro-Kernels       |
|                                                                                                             |
|  2. CPU-GPU SYNC          PyTorch: .item() / .cpu() halts pipeline   ──> Severe PCIe Stalls & Pipeline Bubbles|
|                           Vetra (Unified $vmem + $tc + Futures):     ──> Non-Blocking Async Device Streams  |
|                                                                                                             |
|  3. VRAM ALLOCATION       PyTorch: Caching Allocator Fragmentation   ──> OOMs & Massive Activation Buffers   |
|                           Vetra ($vmem Slabs + $diagconv + Paging):   ──> Zero-Alloc Diagonals & 4x-8x Savings|
|                                                                                                             |
|  4. DATA INGESTION        PyTorch: CPU-bound Python transforms       ──> 0% GPU Utilization Starvation       |
|                           Vetra (Async Pre-Sharded $dataloader):     ──> 100% Saturation via Pinned HugePages|
+-------------------------------------------------------------------------------------------------------------+
```

| Dimension | Legacy PyTorch Tensor Engine Bottleneck | Vetra Tensor Engine Breakthrough |
| :--- | :--- | :--- |
| **Execution Paradigm** | Python-interpreted eager "define-by-run"; every op trips Python C-extension overhead (`c10::Dispatcher`). | **Native Compiled VIR Graph & AOT/JIT Fusion**: Zero Python overhead. Tensor expressions lower directly into SSA VIR graphs, fusing elementwise (`@*`), reduction (`*@`), and GEMM (`@`) into single SIME / TensorCore / AMX micro-kernels. |
| **Kernel Replay** | Manual `torch.cuda.make_graphed_callables` with rigid static-shape limitations. | **Intrinsic Graph Capture (`CUDAGraphRecorder`)**: Automatic loop-level stream capture with shape-variant guard paths, eliminating host CPU dispatch overhead entirely. |
| **Host-Device Synchronization** | Implicit synchronizations (`.item()`, `.cpu()`, `print()`, or tensor-dependent `if` conditions) halt GPU hardware execution. | **Unified `$vmem` & `AsyncScalarFuture`**: Tensors exist in a unified 5-tier address space. Scalar reads return lock-free futures or run speculative `$tc` branches without halting the accelerator pipeline. |
| **Device Transfers** | Synchronous CPU-to-GPU copies choke PCIe bandwidth; separate host RAM and device VRAM spaces. | **Barrier-Free Asynchronous DMA Streams**: Transfers stream concurrently in background queues (`async_dma_stream`) overlapped behind compute; zero-copy device-native allocation (`Tensor::zeros_on(device)`). |
| **Memory Fragmentation & OOM** | CUDA caching allocator fragments under dynamic shapes, causing false OOMs despite available total memory. | **`$vmem` Slab Allocators & `$dfrag`**: Coalesced 256-bit aligned slabs in `$tier1_vram` with periodic lock-free defragmentation (`$dfrag`), `PagedAdamW8bit` DRAM offloading, and FSDP `$pshard` distribution. |
| **Diagonal Expansions** | `torch.diag` or `torch.diag_embed` allocates $O(N^2)$ physical memory, duplicating zeros across VRAM. | **Zero-Memory Virtual Diagonal Tensors (`$diagconv`)**: Evaluates diagonal indexing on-the-fly via virtual strided view math with zero physical memory inflation ($\Delta \text{Bytes} = 0$). |
| **Einstein Contractions** | `torch.einsum` runs dynamic Python string parsing and un-fused intermediate GEMMs on every invocation. | **Regex-Engine-Parsed `$einsum`**: String equations parse through the native SIMD Regex Engine ([`regex-parser-engine.md`](regex-parser-engine.md)), generating an optimal contraction path executed via fused TensorCore micro-kernels. |
| **Data Ingestion** | CPU-bound `torchvision` image decoders and augmentations starve fast GPUs (GPU sits idle at 0%). | **GPU/MPU-Resident Data Pipelines**: `$dataloader` prefetches pre-sharded `.vtd` / `.vts` data into Pinned HugePages, streaming decoding and transforms directly on GPU TensorCores. |

---

# 2. COMPLETE TENSOR OPERATOR FAMILY & MATHEMATICAL SPECIFICATIONS

The Vetra Tensor Engine exposes dedicated high-performance operators and keywords natively recognized by the compiler and prelude (`$default`):

```vetra
# 1. Matrix Multiplication ([@ or $matmul])
$var: Mat[float32] C <- A @ B;
$var: Tensor[float32:3] Y <- $matmul(X, W); # Evaluates on trailing 2 dimensions: (B, M, K) @ (B, K, N) -> (B, M, N)

# 2. Elementwise Multiplication ([@* or * or $elemul])
$var: Tensor[float32:2] H <- A @* B;       # Explicit elementwise Hadamard product
$var: Tensor[float32:2] H2 <- A * B;        # Symmetric elementwise multiplication
$var: Tensor[float32:3] H3 <- $elemul(T1, T2); # Supports multi-dimensional broadcasting

# 3. Tensor Product ([@@ or $tprod or $tensorproduct])
$var: Tensor[float32:4] K <- A @@ B;       # Kronecker / outer tensor product: (M, N) @@ (P, Q) -> (M*P, N*Q)
$var: Tensor[float32:4] K2 <- $tprod(A, B);
$var: Tensor[float32:4] K3 <- $tensorproduct(A, B);

# 4. Dot Product & Inner Product ([*@ or $dotprod or $dotproduct])
$var: float32 dot <- u *@ v;               # Vector dot product: sum_i (u_i * v_i)
$var: float32 frob <- A *@ B;              # Frobenius matrix inner product: Tr(A^T * B)
$var: Tensor[float32:1] c <- $dotprod(X, Y);
$var: Tensor[float32:1] c2 <- $dotproduct(X, Y);

# 5. Eigensolvers ($eigval & $eigvec)
$var: Vec[float32] vals <- $eigval(A);     # Eigenvalues of square matrix A
$var: Mat[float32] vecs <- $eigvec(A);     # Eigenvectors satisfying A * v_i = lambda_i * v_i

# 6. Virtual Zero-Memory Diagonal Conversion ($diagconv)
$var: Tensor[float32:2] diag_mat <- $diagconv(vec_1d);    # (N) -> (N, N) diagonal matrix with ZERO extra memory!
$var: Tensor[float32:4] diag_4d  <- $diagconv(mat_2d, 2); # Converts 2D matrix to 4D diagonal tensor with zero-copy view!

# 7. Einstein Summation ($einsum via Regex Parser Engine)
$var: Tensor[float32:3] out <- $einsum("bij,bjk->bik", A, B); # Batched matrix multiplication
$var: Tensor[float32:2] outer <- $einsum("i,j->ij", u, v);     # Outer vector product
$var: float32 trace <- $einsum("ii->", A);                    # Matrix trace
```

## 2.1 Engine Contract: What This Document Specifies vs. the Container and Library Documents

| Layer | Document | Owns |
| :--- | :--- | :--- |
| Language containers | [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) | `$vec`/`$mat`/`$tensor` declaration, literals, views, dtype lattice, operator semantics at the language level, `E9101`-`E9121` |
| **Tensor engine (this document)** | `tensor-engine.md` | graph capture, fusion, layout assignment, memory planning on `$vmem`, kernel selection, streams/events and async scalar futures, numerics/determinism policy, autograd-engine interface, fallback, `E9001`-`E9007` and the engine slot `E9010..E9059` |
| Std libraries | [`std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md), [`std-dl-library.md`](../std/ml-dl/std-dl-library.md), [`std-dl-layers-functional-library.md`](../std/ml-dl/std-dl-layers-functional-library.md), [`std-dataloader-and-tensordata-library.md`](../std/ml-dl/std-dataloader-and-tensordata-library.md) | named APIs (`$std::linalg`, `$std::tensor`, `$std::dl`), layers, optimizers, data pipelines |
| Training engine | [`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md) | WUBE autograd tape, weight-update schedules, optimizer state tiers |
| Memory | [`memory-safety.md`](memory-safety.md) | `$vmem` tiers, borrow rules, pinning, migration, checkpoint |

Every tensor operation is classified `COMPUTE` (host-side metadata only: views, shape inference, descriptor construction), `ASYNC` (kernel launch / DMA, completes through `$intr_cycle` on a stream event; the call returns a tensor *handle* immediately), or `SYNC-GATE` (shape/capability validation and operand `PinGuard`/`__pipeline__` slot commit, Section 7.8). There is no operation that blocks an OS thread on the accelerator: reading a device scalar yields an `AsyncScalarFuture` (Section 5.6).

## 2.2 Shape Algebra: Broadcasting, Matmul, Reduction & Contraction Rules

| Operation | Shape rule (`...` = leading batch dims) | Static check | Error |
| :--- | :--- | :--- | :--- |
| `A @* B`, `A * B`, unary/binary pointwise | right-aligned; dims match iff equal or one is `1`; result dim = max | compile time when both shapes are static | `E9002` `ERR_TENSOR_BROADCAST_FAILED` |
| `A @ B` (`$matmul`) | `(..., M, K) @ (..., K, N) -> (..., M, N)`; batch dims broadcast; rank-1 operands are promoted (`(K) @ (K, N) -> (N)`, `(M, K) @ (K) -> (M)`, `(K) @ (K) -> ()`) | compile time (static) | `E9001` `ERR_TENSOR_DIM_MISMATCH` (inner dims differ) |
| `A @@ B` (`$tprod`) | rank-2 Kronecker `(M, N) @@ (P, Q) -> (M*P, N*Q)`; rank-1 outer `(M) @@ (N) -> (M, N)`; general `r_A + r_B` rank outer for `$tensorproduct` | compile time | `E9001` when ranks are not both 1 or both 2 for `@@` |
| `A *@ B` (`$dotprod`) | equal shapes -> scalar `sum(A*B)`; for rank-1 `u *@ v = sum_i u_i v_i`; Frobenius for rank-2 `Tr(A^T B)` | compile time | `E9001` on unequal shapes |
| `$eigval(A)`, `$eigvec(A)` | `(..., N, N) -> (..., N)` / `(..., N, N)`; complex result for general real matrices with complex spectrum | compile time (squareness) | `E9003` `ERR_TENSOR_NON_SQUARE_EIGEN` |
| `$diagconv(x, axis)` | rank `r` -> rank `r + 1` (axis duplicated) | compile time | `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID` |
| `$einsum(eq, ...)` | by the equation (Section 4) | compile time when `eq` is `$const` | `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` |
| reduction `sum/mean/max/min/prod/argmax(axis, keepdims)` | removes (or keeps as `1`) the listed axes; empty axis list = all | compile time | `E9115` axis out of range (container band) |

Broadcasting never materialises the expanded operand (stride-0 views, Section 2.4); the *result* is materialised unless it is consumed by a fused kernel.

## 2.3 Dtype Policy: Promotion, Accumulation & Mixed Precision

| Concern | Rule |
| :--- | :--- |
| Promotion lattice | as in the container document: `bool < int4 < int8 < ... < int128 < float16 ~ bfloat16 < float32 < float64 < float128`; integer with float promotes to that float; real with complex promotes to the complex of the wider real type |
| Micro-floats | `float4-2e1m`, `float8-4e3m` (OCP E4M3), `float8-3e4m` are *storage/compute-input* types: arithmetic on them is defined as *convert to `float16`/`bfloat16`/`float32`, operate, convert back with saturating round-to-nearest-even*; block-scaled (MX-style, group `32`) and per-tensor-scaled (`amax` history) forms are carried by the quantization library |
| Accumulator types (`TensorAccumMode`) | `float16`/`bfloat16`/`float8` GEMM -> `F32` accumulators by default (`F16` only when explicitly requested); `int8`/`int4` -> `int32`; `float32` -> `float32` (optionally `TF32` inputs, Section 2.3.1); `float64` -> `float64` |
| Reduction accumulators | sum/mean/var of `float16`/`bfloat16` accumulate in `float32`; softmax/layernorm statistics in `float32`; `argmax` is exact |
| Autocast (`$autocast`) | per-op allow-lists: *low-precision* (matmul, conv, linear, attention, bmm, einsum with matrix-unit lowering), *fp32-forced* (softmax, log_softmax, layer/batch norm statistics, losses, `exp/log/pow` of large range, cumsum/cumprod, reductions with large fan-in), *promote-to-widest* (concat/stack/cat, `where`, binary ops); the lists are data in the engine op registry (Section 2.5) |
| Loss scaling | dynamic `GradScaler` in `$std::dl` (this engine exposes the inf/nan-check fused into the unscale kernel) |
| NaN/Inf | propagate per IEEE-754 on `float16` and wider; FP8-E4M3 has no `Inf` (one NaN pattern) and saturates in quantization kernels; CPU fallback and GPU kernels agree bit-for-bit on NaN *presence* (payloads are canonicalised) |
| Denormals | preserved by default; `$fenv: ($ftz: true)` enables flush-to-zero/denormals-are-zero for throughput (x86 `MXCSR.FTZ/DAZ`, ARM `FPCR.FZ`, CUDA `.ftz`) |
| Rounding | round-to-nearest-even for every conversion/accumulation unless `$fenv: ($round <- ...)` says otherwise |

### 2.3.1 TF32 and reduced-precision policy

`float32` matmul/conv may use `TF32` inputs (10-bit mantissa, 8-bit exponent) on Tensor Cores when `$matmul_precision` is `high` (the default is `highest` = full FP32 CUDA-core/FMA path, never silently degraded). Policy values: `highest` (FP32), `high` (TF32 or 3xBF16 split-emulation keeping `~FP32` accuracy), `medium` (BF16 inputs). The policy is a build/profile setting plus a scoped override (`$fenv`-style block); it is part of the autotune cache key.

## 2.4 Layouts, Strides, Contiguity & Alignment (engine view)

- Storage is one `$vmem` slab (`$tier1_vram` default for device tensors, `$tier2_dram` for host tensors); a tensor value is the descriptor `{ data (logical $vmem address), rank, shape, strides (signed, elements), offset, dtype, tier, flags }` of the container document. The engine adds three engine-private attributes: **layout tag**, **alignment class**, **stream ownership**.
- **Layout tags** (assigned by the layout pass, invisible to user code unless requested): `Strided` (arbitrary strides), `RowMajor`, `ColMajor`, `ChannelsLast` (NHWC for 4-D conv inputs), `Blocked(c)` (NCHW`c` with `c = 8/16/32/64`, oneDNN/cuDNN-style), `Swizzled(tile)` (shared-memory-bank-conflict-free tile order for Tensor Core operands), `Packed(bits)` (sub-byte `int4`/`float4` packing, two or more elements per byte, low nibble first), `Sparse(kind)` (Section 2.6). Conversion between tags is a *relayout kernel* inserted by the compiler and fused into neighbours when possible; user-visible `.contiguous()` returns `RowMajor`.
- **Alignment classes**: slabs are `256-bit` (32 B) aligned minimum; Tensor Core/AMX operands require `16 B` (cp.async) to `128 B` (TMA) alignment per row/tile and a leading dimension multiple of `8` (FP16) / `16` (FP8/INT8); the engine pads *physical* leading dimensions (never the logical shape) and masks the padding.
- **Stream ownership**: a device tensor belongs to the stream that produced it; use on another stream inserts an event wait (Section 5.7); freed memory is returned to its allocator only after the last stream use completes (stream-ordered allocation, `cudaMallocAsync`-class).

## 2.5 Engine Operator Registry (Upstream Triage Table)

Each registry entry carries: *lowering class* (how it executes), *fusion class* (`P` pointwise, `R` reduction, `M` matrix/contraction, `L` layout/data-movement, `C` collective, `X` opaque), *autograd* (`VJP` registered / `JVP` also / `NONE`), *determinism* (`D` bitwise-reproducible, `N` non-deterministic unless `$deterministic` picks an alternative algorithm), *exec class*. Upstream references: `torch.*`/`torch.nn.functional`/`torch.linalg`/`torch.fft`, NumPy ufuncs/`numpy.linalg`, XLA HLO opcodes, ONNX operators, cuBLAS/cuDNN/cuSOLVER/cuFFT/cuSPARSE/cuTENSOR, oneDNN, rocBLAS/MIOpen.

| Family | Engine ops (upstream equivalents) | Lowering | Fusion | Autograd | Det. | Notes |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| Creation | `zeros/ones/full/empty/arange/linspace/eye/rand/randn` (`torch.zeros`, `np.empty`) | metadata + fill kernel (or none for `empty`) | `L` | none | D (RNG: counter-based) | `empty` returns uninitialised slab; `$msan` flags reads |
| Pointwise unary | `neg abs sign sqrt rsqrt exp exp2 expm1 log log2 log1p sin cos tan tanh sigmoid erf erfinv gelu silu relu softplus floor ceil round trunc isnan isinf` | fused elementwise kernel (SIME), vectorised `vsqrtps`/libm-class device functions | `P` | VJP/JVP | D | transcendental accuracy `<= 1 ulp` (f32 `exp/log`), `<= 2 ulp` fast-math profile |
| Pointwise binary | `add sub mul div pow fmod remainder atan2 hypot maximum minimum where clamp lerp bitwise_* shifts comparisons` | fused elementwise with broadcast | `P` | VJP | D | integer `div`/`remainder` follow `//` (floor) and `%` rules of the operations document |
| Reduction | `sum mean var std prod max min argmax argmin amax logsumexp norm all any count_nonzero median mode` | tree reduction (warp shuffle -> block -> grid), vectorised multi-accumulator on CPU | `R` | VJP | D with fixed-shape pairwise tree, N for atomics fallback | Section 2.7 |
| Scan | `cumsum cumprod cummax cumlogsumexp` (`np.cumsum`, `torch.cumsum`) | decoupled look-back single-pass scan | `R` | VJP | D (fixed block order) | |
| Matrix / contraction | `matmul (@) bmm addmm baddbmm mv dot outer kron tensordot einsum` | GEMM/batched GEMM/GEMV (cuBLAS-class, CUTLASS-class, AMX/NEON/SME micro-kernels), epilogue fusion | `M` | VJP | D (split-K off) / N (split-K atomics) | Section 2.8 |
| Convolution | `conv1d/2d/3d conv_transpose depthwise grouped dilated` (`torch.nn.functional.conv*`, XLA `conv_general_dilated`) | implicit GEMM, Winograd F(2,3)/F(4,3), FFT conv, direct | `M` | VJP | D/N by algorithm | Section 2.9 |
| Pooling / resize | `max_pool avg_pool adaptive_* interpolate(nearest, bilinear, bicubic) grid_sample` | stencil kernels | `L`/`R` | VJP | N for `max_pool` backward scatter unless deterministic algo | |
| Normalisation | `layer_norm rms_norm batch_norm group_norm instance_norm local_response_norm` | fused two-pass/Welford kernels | `R` | VJP | D | statistics in `float32` |
| Attention | `scaled_dot_product_attention` (flash, GQA/MQA, causal/sliding-window/ALiBi/RoPE masks, paged-KV) | fused FlashAttention-class kernel, online softmax, tiles in `$tier0_cache` | `M` | VJP (recompute) | D (fixed tile order) | Section 2.10 |
| Activations / losses | `softmax log_softmax cross_entropy nll_loss mse huber kl_div ctc` | fused softmax (online), loss kernels | `R` | VJP | D | `float32` accumulation |
| Indexing / data movement | `index_select gather scatter scatter_add index_put take masked_select masked_fill where nonzero unique sort topk argsort searchsorted bucketize` | gather/scatter kernels, radix/bitonic/merge sort | `L`/`X` | VJP (not for `sort` ties) | gather D; `scatter_add` N (atomics) -> D via sort-based | `nonzero`/`unique`/`masked_select` have data-dependent output size -> **async size future** (Section 5.6) |
| Shape / view | `reshape view permute transpose squeeze unsqueeze expand flatten unflatten movedim narrow select split chunk unbind flip roll rot90 diagonal tril triu` | descriptor-only (no kernel) except `roll`/copy | `L` | VJP | D | |
| Join | `cat stack hstack vstack pad repeat tile` | copy kernels or *virtual concat* when consumer is fused | `L` | VJP | D | |
| Linear algebra | `solve inv det slogdet cholesky lu qr svd eigh eig lstsq pinv matrix_exp matrix_power triangular_solve` (`torch.linalg`, LAPACK/cuSOLVER) | blocked LAPACK-class kernels; batched small-matrix kernels (`N <= 32` one-warp) | `X` | VJP (implicit) | D/N by algorithm | `E9101`-`E9109` families; eigen: `E9003` |
| Spectral | `fft ifft rfft irfft fft2 fftn stft istft` (`torch.fft`, FFTW/cuFFT) | Stockham radix-2/4/8 + Bluestein for non-smooth sizes | `X` | VJP | D | `N` complex pairs `float32` interleaved |
| Sparse | `spmm sddmm spmv coo/csr/csc/bsr conversions` (`torch.sparse`, cuSPARSE) | segmented-reduce / row-split kernels; **2:4 structured sparsity** via sparse Tensor Cores | `X` | VJP (values only) | N for COO coalesce | Section 2.6 |
| Random | `rand randn randint bernoulli multinomial dropout randperm normal_` | counter-based Philox4x32-10 (`curand`-class), per-stream offset | `P` | none (reparam VJP) | D given `(seed, offset)` | Section 2.11 |
| Quantisation | `quantize dequantize fake_quant int8_gemm fp8_gemm nf4_dequant_matmul` | scale/zero-point epilogues, packed-weight GEMM | `M`/`P` | STE VJP | D | quant library owns recipes |
| Collectives | `all_reduce reduce_scatter all_gather broadcast all_to_all send recv barrier` (NCCL/RCCL/MPI) | ring/tree/double-binary-tree over `$tc` routes | `C` | VJP (dual collective) | D with fixed tree | Section 5.9 |
| Control | `where`-select, `cond`, `while_loop`, `scan` (XLA `While`, JAX `lax.scan`) | graph control-flow nodes (data-dependent on-device via predicate buffers) | `X` | VJP (unrolled/recomputed) | D | Section 5.5 |
| Custom | user `$kernel`/`@custom_op` with declared `vjp` | opaque node with declared effects | `X` | declared | declared | engine cannot fuse through it |

## 2.6 Sparse, Structured & Ragged Layouts

- **Formats**: `COO` (coalesced/uncoalesced), `CSR`, `CSC`, `BSR` (block `b x b`), `ELL`, and **2:4 structured sparsity** (two non-zeros in every group of four along the reduction axis, stored as `values[M, K/2] + 2-bit metadata[M, K/4]`; supported by sparse Tensor Cores on Ampere+ and by `smmla`-class sparse emulation elsewhere).
- Sparse tensors are first-class `Tensor` values with layout tag `Sparse(kind)`; operations without a sparse kernel densify *explicitly through an inserted `to_dense` node and a diagnostic* (never silently `O(N^2)`): `ERR_TENSOR_KERNEL_UNAVAILABLE` when `$strict_sparse` is set.
- Ragged/jagged batches use a `(values, offsets)` pair (`NestedTensor` class); kernels receive the offsets array and iterate the true lengths (no padding FLOPs); pad-to-dense is a layout node.

## 2.7 Reduction Determinism & Numerics

1. **Fixed-shape pairwise tree**: the default reduction order is a tree whose *shape depends only on the extent* (`N`) and the block size, not on the number of workers/SMs; the same inputs give the same bits on any device of the same dtype and on the CPU fallback (CPU uses the same block size and tree).
2. **Atomic fallback**: `scatter_add`, `index_put(accumulate)`, `max_pool` backward, `embedding_bag` backward use atomics by default (non-deterministic in float add order); under `$deterministic` they switch to sort-by-index + segmented reduction (`O(n log n)` extra, `~2-5x` slower) or raise `ERR_TENSOR_NONDETERMINISTIC_OP` when no deterministic algorithm exists.
3. **Compensated sums**: `sum` of `float32` over `N > 2^24` elements uses Kahan/pairwise per block (error `O(eps log N)` instead of `O(eps N)`); `$fenv: ($strict_fp: true)` disables fast-math reassociation in fused kernels.
4. **Mean/var**: Welford/Chan parallel merge in `float32` (single pass), exact for constant inputs; `std` uses the unbiased estimator iff `unbiased: true` (`N-1` denominator; `N <= 1` yields `NaN`, not an error).
5. **Softmax/logsumexp**: online max-subtraction (never overflows for finite inputs; `-inf` rows yield `NaN`-free zeros when `$mask_fill` is used).

## 2.8 GEMM Engine: Algorithm Selection, Epilogue Fusion & Split-K

| Choice | Policy |
| :--- | :--- |
| Kernel | `(dtype pair, shape class, layout, target)` -> {cuBLAS-class vendor library, CUTLASS-class tile template, AMX/NEON/SME micro-kernel, Vetra-generated kernel}; vendor kernels are linked only through the target backends listed in [`targets.md`](../vetra/targets.md) (the engine never hard-codes a vendor library) |
| Tile shape | search space `{64,128,256} x {64,128,256} x {16,32,64}` with `2-4` pipeline stages (`cp.async`/TMA double buffering), warp-specialised producer/consumer on Hopper+; autotuned once per `(shape bucket, dtype, device)` and cached in the persistent autotune cache keyed by the device UUID and engine version |
| Small `M` (decode, `M <= 16`) | GEMV-style / stream-K kernels; weight-only-quantized (`int4`/`fp8`) dequant-in-register |
| Split-K | enabled when `K >> M*N` and occupancy `< 50 %`; reduces partials with a fixed-order second pass (deterministic) or atomics (when `$deterministic: false`) |
| Epilogue fusion | bias add, activation (`relu/gelu/silu`), residual add, scale, dtype cast/quantize, row-wise softmax stat collection, dropout mask are fused into the GEMM epilogue (registers -> global once) |
| Batched / grouped | strided-batched and *grouped GEMM* (different shapes per group, MoE experts) in one launch; pointer-array form for ragged batches |
| FLOP/byte model | `AI = 2MNK / (bytes_A + bytes_B + bytes_C)`; below the roofline ridge (`~100-300 FLOP/B` on HBM3 GPUs) the kernel is memory-bound and the planner prefers fusion over tuning |

## 2.9 Convolution Engine

| Algorithm | When selected | Workspace | Notes |
| :--- | :--- | :---: | :--- |
| Implicit GEMM (im2col fused) | default for `1x1`, strided, dilated, grouped | none/small | Tensor Core mapped (NHWC `ChannelsLast` preferred) |
| Winograd `F(2x2,3x3)` / `F(4x4,3x3)` | `3x3`, stride 1, `C,K >= 32` | `~2-4x` input | numerically looser (`F(4,3)` only for `float16` with error check) |
| FFT convolution | large kernels (`>= 7x7`) | `O(N log N)` | `float32`; complex Hadamard product fused |
| Direct / depthwise | depthwise, tiny `C` | none | memory-bound; fused with the following pointwise ops |
| Transposed / dgrad / wgrad | autograd backward | as forward | same algorithm family; deterministic wgrad uses fixed-order reduction |

## 2.10 Attention Engine (Flash-Class Fused Kernel)

- One fused kernel computes `softmax(Q K^T * scale + mask) V` without materialising the `S x S` score matrix: query tile in registers, key/value tiles streamed through `$tier0_cache` (shared memory), online-softmax statistics `(m, l)` in `float32`, output accumulated in `float32`.
- Variants: causal, sliding window, block-sparse, ALiBi/relative bias, RoPE applied in-kernel, grouped-query (`H_kv < H_q`) and multi-query, paged KV cache (page table indirection, pages in `$tier1_vram` with cold pages demoted by `$tc`), split-KV decode (flash-decoding), cross-attention with ragged lengths.
- Backward recomputes scores tile-by-tile from the saved log-sum-exp (`O(S)` extra memory instead of `O(S^2)`); deterministic backward uses a fixed tile order for the `dQ` accumulation.
- Memory model: `peak = O(B H S D)` activations instead of `O(B H S^2)`; for `[B,H,S,D] = [8,12,4096,64]` in `bfloat16` the materialised score matrix would be `8*12*4096*4096*2 B = 3.0 GB`, the fused kernel needs none.

## 2.11 Random Number Generation (Counter-Based, Reproducible)

- Generator: **Philox4x32-10** counter-based PRNG; the stream for a tensor op is addressed by `(seed, subsequence = op id, offset = element index block)`, so any element can be generated independently (no sequential state), identical on CPU and GPU, and independent of launch geometry.
- Seeds: global `manual_seed(u64)`, per-stream generator objects (`Generator`), `fork(n)` for data-parallel replicas (distinct subsequences). Offsets advance deterministically per op by `ceil(numel / 4)` rounds, recorded in the graph so replay (`CUDAGraphRecorder`) re-seeds correctly (offset bump passed as a device scalar).
- Distributions: uniform (24/53-bit mantissa fill), normal (Box-Muller on Philox pairs, the same algorithm on CPU and GPU so results are bit-identical), Bernoulli/dropout (compare against threshold `p * 2^32`), categorical (alias method or Gumbel-top-k), `randperm` (Philox-keyed sort).
- Cryptographic randomness is *not* provided here: tensor RNG is statistical only; use the `$std::crypto` CSPRNG for keys, nonces and tokens.

---

# 3. ZERO-MEMORY VIRTUAL DIAGONAL CONVERSION (`$diagconv`)

Converting an $n$-dimensional tensor to a higher-dimensional diagonal tensor (such as turning a batch of vectors into diagonal matrices) conventionally requires allocating $O(N^2)$ physical memory filled almost entirely with redundant zeros.

The Vetra Tensor Engine implements **`$diagconv`** via **Virtual Strided Views**:
- Given an input tensor $X$ with shape $(D_0, D_1, \dots, D_{n-1})$ and strides $(S_0, S_1, \dots, S_{n-1})$, `$diagconv(X)` produces a virtual higher-rank tensor without allocating any additional backing storage in `$vmem`.
- The strides for paired diagonal axes are mapped such that:
  $$\text{VirtualIndex}(i_0, \dots, i_k, j_k) = \begin{cases} i_k \cdot S_k & \text{if } i_k = j_k \\ \text{VirtualZeroSlot} & \text{if } i_k \neq j_k \end{cases}$$
- During SIME/TensorCore execution, off-diagonal elements evaluate through branch-free ALU zero-masking or sparse matrix tensor cores, resulting in:
  $$\Delta \text{PhysicalMemory} = 0 \text{ bytes}$$
  $$\text{Memory Bandwidth Savings} = \frac{N^2 - N}{N^2} \to 100\% \text{ as } N \to \infty$$

```vetra
$struct: VirtualDiagTensorView[T] {
    u64 storage_handle;      # Pointer to underlying 1D/2D storage slab
    $arr[usize] orig_shape;  # Original tensor dimensions
    $arr[usize] diag_shape;  # Higher-dimensional diagonal shape
    $arr[usize] orig_strides;
    $arr[usize] diag_strides;
    bool is_virtual_zero_mapped;
}

$cls: "DiagConvController" {
    $mtd: "convert_to_virtual_diag"(&Tensor[Any] src, usize added_rank) -> VirtualDiagTensorView[Any];
    $mtd: "materialize_if_mutated"(&mut VirtualDiagTensorView[Any]) -> void;
}
```


## 3.1 `$diagconv` Semantics, Axes, Mutation & Gradients

| Aspect | Rule |
| :--- | :--- |
| Signature | `$diagconv(x)` = `$diagconv(x, axis: -1)`: duplicates `axis` of `x` (rank `r` -> `r + 1`); `$diagconv(x, k)` with an integer `k` (as in the `mat_2d, 2` example above) duplicates the last `k` axes pairwise (rank `r` -> `r + k`) |
| Shape | `(..., n, ...) -> (..., n, n, ...)` for a single axis; the new axis is inserted *immediately after* the duplicated one |
| Storage | the original slab only; `diag_strides[axis] = diag_strides[axis+1] = orig_strides[axis]`; off-diagonal reads resolve through a *virtual zero slot* (a single read-only 1-element tensor in `$tier0_cache` per dtype, never written) |
| Reads | `COMPUTE`; pointwise kernels mask `i != j` branch-free (`select(i == j, x[i], 0)`); matrix units consume diagonal views through the structured-diagonal kernel (`D @ B = x[:, None] * B`, `O(N M)` instead of `O(N^2 M)`) |
| Writes | writing through a `$diagconv` view is **rejected** for off-diagonal positions (`E9004` when statically visible, else `ERR_TENSOR_INPLACE_ALIAS`); diagonal writes alias the base (aliasing XOR mutability applies) |
| Materialisation | `materialize_if_mutated` (or `.contiguous()`) allocates the dense `O(N^2)` tensor in the base's tier on demand; an explicit `$materialize: false` annotation turns an accidental materialisation into a compile-time error |
| Batched | `$diagconv` over a `(B, N)` tensor yields `(B, N, N)` with batch stride preserved (zero extra bytes) |
| Autograd | VJP of `$diagconv` is `diagonal(grad)` (a view as well); VJP of `diagonal` is `$diagconv(grad)`; neither allocates |
| Dtype / complex | any dtype; for complex tensors the virtual zero is `0 + 0i` |
| Errors | invalid/duplicate axis -> `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID`; non-numeric dtype with no zero element (`str`) -> `E9004` |

```vetra
# Diagonal scaling without ever allocating the N x N matrix:  Y = diag(s) @ X
$fn:"scale_rows"(&Tensor[float32:1] s, &Tensor[float32:2] x) -> Result[Tensor[float32:2], TensorFailure] {
    $var: Tensor[float32:2] d <- $diagconv(s);        # (N) -> (N, N) virtual view, 0 bytes
    $ret Ok(d @ x);                                    # lowered to row scaling, O(N*M) FLOPs, no GEMM
}

$test: "diagconv_is_zero_memory_and_scales_rows" {
    $var: Tensor[float32:1] s <- Tensor[float32:1]::from([2.0, 3.0]);
    $var: Tensor[float32:2] x <- Tensor[float32:2]::from([[1.0, 1.0], [1.0, 1.0]]);
    $var: u64 before <- vmem_stats($tier2_dram).used;
    $var: Tensor[float32:2] d <- $diagconv(s);
    assert_eq(vmem_stats($tier2_dram).used, before);          # delta bytes == 0
    assert_eq((d @ x).to_vec(), [2.0, 2.0, 3.0, 3.0]);
}
```

# 4. EINSTEIN SUMMATION (`$einsum`) VIA REGEX PARSER ENGINE INTEGRATION

The Vetra Tensor Engine connects directly to [`regex-parser-engine.md`](regex-parser-engine.md) (`$std::regex`) to parse, validate, and optimize Einstein summation expressions at compile time or during first-call JIT tracing:

```text
  [Input Equation String: "bij,bjk->bik"]
                    │
                    ▼
  [Regex Parser Engine: Tokenize ([a-zA-Z]+|\.\.\.), Check Commas, Match Arrow '->']
                    │
                    ▼
  [Contraction Path Optimizer: Classify Batch, Contracted, and Free Output Indices]
                    │
                    ▼
  [Fused Kernel Lowering: Map to @ (GEMM), *@ (Dot), @* (Elemul), or $diagconv]
                    │
                    ▼
  [Direct TensorCore / AMX Execution with Zero Temporary Intermediate Allocations]
```

```vetra
$cls: "EinsumContractionPlan" {
    $field: str equation;
    $field: $arr[str] input_subscripts;
    $field: str output_subscript;
    $field: $arr[usize] contracted_axes;
    $field: $arr[usize] batch_axes;
    $field: bool can_lower_to_gemm;

    $mtd: "compile_plan"(str eq, &$arr[usize] input_ranks) -> Result[EinsumContractionPlan, TensorFailure];
    $mtd: "execute"(&$arr[&Tensor[Any]] operands) -> Tensor[Any];   # ASYNC launch; the returned tensor is a handle-backed value
}

$fn:"einsum"(str equation, &$arr[&Tensor[Any]] operands) -> Result[Tensor[Any], TensorFailure] {
    # 1. Parse equation syntax via SIMD Regex Engine
    $var: EinsumContractionPlan plan <- EinsumContractionPlan::compile_plan(equation, operands.ranks())?;
    # 2. Execute fused contraction path directly on accelerator stream
    $ret Ok(plan.execute(operands));
}
```

## 4.1 `$einsum` Grammar, Semantics, Planning & Lowering (Engine Side)

The container document ([`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) Section 4.3) defines the user-level equation language; this section specifies how the *engine* plans and lowers it.

```text
equation  := term ("," term)* ["->" term]
term      := (label | "...")*          # at most one "..." per term
label     := [a-zA-Z]                  # 52 distinct axis labels
```

| Rule | Behaviour |
| :--- | :--- |
| Repeated label in one operand | diagonal (`"ii->i"`); implemented as a stride-sum view, no copy |
| Label in inputs, absent from output | summed (contracted) |
| Label in several operands and in output | batch (element-aligned) |
| Implicit output (no `->`) | labels occurring exactly once, in alphabetical order (NumPy rule) |
| Ellipsis | expands to the broadcast batch dims; all `...` in one equation must broadcast together |
| Size-1 / broadcast dims | label dims must be equal or `1` (broadcast); a contracted label of size `1` against `n` is `E9001` (no implicit expand of contracted axes) |

**Parsing** goes through the SIMD regex engine ([`regex-parser-engine.md`](regex-parser-engine.md)) only for *runtime* strings; `$const` equations are parsed by the compiler front end at compile time and stored as a pre-validated `EinsumContractionPlan` constant. Invalid grammar -> `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` (position and expected token in the diagnostic); operand-count mismatch or rank mismatch -> `E9001`.

**Planning**:

| Operands `k` | Strategy | Complexity | Notes |
| :---: | :--- | :--- | :--- |
| 1 | single-operand transform (permute/diagonal/reduce) | `O(rank)` plan | view when possible |
| 2 | direct classification (batch/contracted/free labels) -> GEMM / batched GEMM / dot / outer / pointwise | `O(rank)` | permutes/reshapes fused into the GEMM operand loaders (TMA/strided loads) |
| `3 <= k <= 8` | optimal dynamic programming over subsets | `O(3^k)` | minimises FLOPs, ties broken by intermediate size |
| `9 <= k <= 64` | greedy by smallest intermediate (with look-ahead 1) | `O(k^3)` | |
| `k > 64` | random-greedy sampling + best-of-`n` | bounded by `$plan_budget_ms` | |

The cost model is `cost = alpha * FLOPs + beta * bytes_moved + gamma * launches` with per-target coefficients; a memory cap (`$plan_max_intermediate_bytes`, default `50 %` of free `$tier1_vram`) rejects paths whose intermediates do not fit (falling back to a lower-memory path or to slicing). Plans for `$const` equations with static shapes are cached in the binary; dynamic-shape plans are cached per *shape bucket* (powers of two) in an LRU (`$einsum_cache_entries`, default `4096`).

**Lowering classes**:

| Pattern | Lowered to | Zero-temporary? |
| :--- | :--- | :---: |
| `ij,jk->ik`, `bij,bjk->bik`, `bhqd,bhkd->bhqk` | (batched) GEMM, operand permutes folded into loaders | yes |
| `i,i->`, `ij,ij->` | dot / Frobenius reduction (fused multiply-reduce) | yes |
| `i,j->ij`, `bi,bj->bij` | outer-product kernel / rank-1 update | yes |
| `ii->`, `ii->i`, `bii->bi` | strided reduce / diagonal view | yes |
| `ij->ji`, `ijk->kji` | transpose view or relayout kernel (fused into consumer) | yes (view) |
| `ijk,jl->ilk` | GEMM after folding `(i,k)` into one free axis (permute+reshape view) | yes |
| diagonal-structured operand | `$diagconv`-aware kernel (Section 3.1) | yes |
| attention pattern `bhqd,bhkd->bhqk` followed by softmax and `bhqk,bhkd->bhqd` | recognised and replaced by the fused attention kernel (Section 2.10) | yes |
| anything else | pairwise contraction tree with intermediates in `$tier1_vram` slabs freed in the same stream | intermediates only |

```vetra
# Contraction path sensitivity: planner picks (B @ C) first, a 100x FLOP saving over left-to-right.
$fn:"chain3"(&Tensor[float32:2] a, &Tensor[float32:2] b, &Tensor[float32:2] c) -> Result[Tensor[float32:2], TensorFailure] {
    # a: [1000, 10]  b: [10, 1000]  c: [1000, 10]
    $ret Ok($einsum("ij,jk,kl->il", a, b, c));         # path (b,c) then a: 4.0e5 FLOPs vs 4.0e7
}

$test: "einsum_parse_error_reports_E9005" {
    $var: Result[Tensor[float32:2], TensorFailure] r <- try_einsum("ij,jk->ik->", dummy_2x2(), dummy_2x2());
    assert_eq(r.unwrap_err().code_id(), "E9005");
}
```

---

# 5. OVERCOMING PYTORCH'S 4 BOTTLENECKS: COMPLETE VETRA SOLUTIONS

## 5.1 Eliminating Python Overhead via Compiled Graph Execution
- Unlike PyTorch eager execution where every tensor op invokes Python C-API wrappers, Vetra compiles tensor code into **VIR SSA graphs**.
- Elementwise chains ($X \cdot W + B \to \text{ReLU}$) are fused into a single kernel pass (TorchInductor-grade fusion) with zero host dispatch bubbles.
- `CUDAGraphRecorder` captures static loops automatically into hardware execution streams, enabling zero-CPU kernel replay.

## 5.2 Eliminating CPU-GPU Synchronization Latencies
- PyTorch operations like `.item()` or `if tensor_val > 0:` force the GPU to drain its queue and block until the host receives the scalar over PCIe.
- The Vetra Tensor Engine provides **`AsyncScalarFuture`**:
  - Scalar reductions write directly to a pinned `$tier0_cache` / `$tier1_vram` mailbox.
  - Dependent logic branches speculatively using `$tc` (Time-Coordinate) fast-forwarding without stalling the GPU pipeline.
- Device transfers default to non-blocking DMA streams (`async_dma_stream`) tied to monotonic `$tc` epochs.

## 5.3 Eliminating VRAM Exhaustion & Fragmentation
- **`$vmem` Slab Allocators**: Memory is managed in 256-bit aligned power-of-two slabs. Periodic background defragmentation (`$dfrag`) eliminates memory holes.
- **Selective Checkpointing**: Boundary activations are saved while elementwise activations are recomputed on-the-fly (`MUST_RECOMPUTE` policy).
- **`PagedAdamW8bit` & `$diagconv`**: 8-bit optimizer moments page asynchronously between VRAM and DRAM HugePages, while `$diagconv` prevents multi-gigabyte zero-padding allocations for diagonal operations.

## 5.4 Eliminating Data Loading & I/O Starvation
- PyTorch CPU data loaders bottleneck on Python GIL and OpenCV/PIL image decoders.
- Vetra's **`$dataloader`**:
  - Multi-threaded worker routines prefetch memory-mapped `.vtd` / `.vts` / SafeTensors chunks directly into Pinned HugePages.
  - Decoders, normalization, and data augmentations run directly on GPU TensorCores / MPU systolic arrays, keeping accelerator utilization at 100%.


## 5.5 Graph Capture, VIR Lowering, Fusion & Control Flow

**Pipeline** (every tensor expression and `$ppl` pipeline goes through the same stages; stages 1-6 run at compile time for static shapes and at first-call JIT for dynamic shapes):

| # | Stage | Input -> output | Notes |
| :-: | :--- | :--- | :--- |
| 1 | Capture | source tensor expressions -> VIR SSA graph (nodes = ops of the registry, edges = tensors with shape/dtype/layout/tier) | eager-looking code is *traced*; data-dependent Python-style control flow does not exist (Vetra control flow is part of the graph) |
| 2 | Shape & dtype inference | symbolic shapes (`B`, `S` free dims), broadcast resolution | rank must be static; dims may be symbolic; failures `E9001`/`E9002` at compile time |
| 3 | Canonicalisation | CSE, constant folding, algebraic simplification (`x*1`, `transpose(transpose(x))`, `diag` fusion), dead-node elimination | exact for integers, `fast-math` profile gates float reassociation |
| 4 | Fusion | merge nodes into kernels by legality rules below | greedy vertical + horizontal fusion with a cost model |
| 5 | Layout assignment | choose layout tags per edge (Section 2.4), insert relayout nodes | minimises relayout bytes on the critical path |
| 6 | Memory planning | liveness analysis, slab assignment, in-place reuse (Section 5.8) | decides tiers and recompute/page decisions |
| 7 | Kernel selection / autotune | pick implementations (Section 2.8), cache by `(bucket, dtype, device)` | persistent autotune cache; misses tune in the background while a default kernel runs |
| 8 | Code generation | VIR -> PTX / AMDGCN / SPIR-V / x86-64 AVX-512+AMX / AArch64 NEON-SVE2-SME / TPU HLO | per [`compilation-engine.md`](compilation-engine.md) and the arch bootstrap docs |
| 9 | Launch | stream submission, event dependencies, graph replay | `ASYNC` |

**Fusion legality** (a set of nodes becomes one kernel iff all hold): (a) producer/consumer pairs are `P`->`P`, `P`->`R`, `P`->`M` (prologue), `M`->`P` (epilogue), `R`->`P` (e.g. softmax normalisation) or `L`->anything (virtual layout); (b) no intermediate with another consumer outside the group exceeds its recompute cost (otherwise it is materialised once); (c) the fused register/shared-memory footprint fits the target (`<= 255 registers/thread`, `<= 100 KB` shared on Ampere/Hopper, `<= 64 KB` LDS on CDNA); (d) all members share the same stream and dtype policy; (e) no opaque (`X`) node inside; (f) numerics: reassociation only under `fast-math`. `@fuse(never)` / `@fuse(group = "name")` on a statement overrides the heuristic; an explicit group that violates (a)-(f) is `ERR_TENSOR_FUSION_ILLEGAL`.

**Graph replay (`CUDAGraphRecorder`)**: a loop body whose launch sequence is shape-static is captured once into a hardware graph (CUDA Graph / HIP Graph / SYCL graph / TPU program) and replayed with one launch. *Guards*: input shapes/dtypes/strides-class, device UUID, `$matmul_precision`, RNG offset scalar (updated by a device-side increment node), and the identities of captured `$vmem` slabs (a slab relocation bumps `epoch_gen` and invalidates the recording, [`memory-safety.md`](memory-safety.md) Section 8.4). A failed guard falls back to the eager-launch path for that iteration and re-records in the background after `$recapture_after` (default `3`) consecutive misses with the same signature. During capture a non-capturable operation (host-visible sync, allocation outside the capture pool, `nonzero` with unbounded output) is `ERR_TENSOR_GRAPH_CAPTURE_INVALID`.

**Control flow in graphs**: `cond(pred, f, g)`, `while_loop(pred, body, state)`, `scan(f, init, xs)` are graph nodes. With a device-resident predicate the branch is taken *on the device* (predicated launch / device-side graph launch); with a host-known predicate the unused branch is not compiled in. `scan`/`while_loop` carry only the loop state; autograd stores per-iteration residuals according to the checkpoint plan (Section 5.8).

## 5.6 `AsyncScalarFuture`: Reading Device Scalars Without Synchronizing

```vetra
$struct: AsyncScalarFuture[T] {
    u64 mailbox_slot;          # slot in a pinned $tier0_cache/$tier2_dram mailbox ring (host-visible, device-written)
    u64 stream_id;             # stream whose event signals the write
    u64 tc_epoch;              # $tc time-coordinate at which the value becomes valid
    T   speculative;           # optional speculative value (default-constructed unless a predictor is attached)
}

$impl: AsyncScalarFuture[T] {
    $fn:"is_ready"() -> bool;                                           # COMPUTE: reads the mailbox sequence word (acquire)
    $fn:"try_get"() -> Result[T, TensorFailure];                        # COMPUTE: Err(ERR_TENSOR_FUTURE_NOT_READY) if pending
    $fn:"get"() -> $handle[Result[T, TensorFailure]];                   # ASYNC: parks only the calling routine until the stream event
    $fn:"then"[U]($fn(T) -> U f) -> AsyncScalarFuture[U];             # chains a host callback or a device-side epilogue
    $fn:"cancel"() -> void;                                             # drops interest; the write still happens (mailbox slot is recycled after the event)
}
```

- **Production**: a scalar reduction (`sum`, `max`, `norm`, `item()`, loss value, `isfinite` flag) writes its result into a mailbox slot and records a stream event; the host thread is never blocked. `Tensor.item()` returns `AsyncScalarFuture[T]` (there is no blocking `.item()`).
- **Data-dependent control**: `$if (loss_future > 0.0) { ... }` is allowed: the comparison is lifted into the graph as a *device predicate*, the branch executes speculatively under the `$tc` time-coordinate model, and mis-speculation rolls back the speculative stream segment (no host stall). When the predicate must be observed on the host (e.g. printing), the routine awaits the future: `($await loss_future.get())?`.
- **Backpressure**: the mailbox ring has `$mailbox_slots` (default `4096`) entries; exhausting it makes the *producer* park (never the consumer), reported as a `$tc` `$p1` stall.
- **Ordering**: futures from one stream complete in issue order; across streams only by event dependencies.
- **Error**: `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION` (`E9006`) is raised at compile time if code requests a *blocking* host read of a device value inside a region marked `@no_sync` (e.g. a captured graph body or a `$p0` lane); the diagnostic points at the offending call and suggests `get()`.

## 5.7 Streams, Events & Overlap

| Concept | Spec |
| :--- | :--- |
| Stream | in-order queue of kernels/DMAs on one device; `Stream::new(priority)` (`high` for latency-critical decode, `low` for background prefetch); default streams per routine lane (`$p0`/`$p1`/`$p2` map to high/normal/low priority streams) |
| Event | `Event::record(stream)` / `stream.wait(event)`; cross-device events use the `$tc` route; events are `Send + Sync`, one-shot per record |
| Overlap | compute stream, H2D/D2H copy streams (`async_dma_stream`), and NVMe/GDS streams run concurrently; the planner inserts event edges only where data dependencies require them |
| Memory safety | a tensor live on stream A may not be freed/reused on stream B until A's last use event completed: stream-ordered allocator (`ArenaAllocator` per stream with cross-stream release lists) |
| Deadlock freedom | the event graph is acyclic by construction (events point backwards in program order); a cycle can only arise from user-built `Event` objects and is rejected by the debug engine's graph validator (`ERR_TENSOR_STREAM_INVALID`) |
| Priority giveaway | the display/compositor giveaway of Section 7.5 lowers the priority of the lowest stream class first |

## 5.8 Memory Planner on `$vmem`: Liveness, Reuse, Recompute & Paging

1. **Liveness**: each tensor has `[def, last_use]` in the scheduled graph; the planner assigns slab offsets with a best-fit interval-graph colouring (offline for static graphs, online size-class free lists for dynamic shapes). The peak of the *plan* is known before execution and compared with the tier budget.
2. **In-place reuse**: an op may write over an input iff (a) the input has no other live consumer, (b) the op is element-aligned (`P` class, GEMM epilogue with identical shape), (c) no view of the input is live, (d) the input is not saved for backward. A violation requested explicitly (`x.add_(y)` on a saved tensor) is `ERR_TENSOR_INPLACE_ALIAS` (checked statically through the borrow checker, at runtime through the version counter of `Shared` tensors).
3. **Recompute vs save** (`SelectiveCheckpointPlan`, [`std-dl-data-amp-distributions-library.md`](../std/ml-dl/std-dl-data-amp-distributions-library.md)): cheap pointwise activations are `MUST_RECOMPUTE`, matmul/attention outputs `MUST_SAVE`; `binomial_sqrt_schedule` gives `O(sqrt(L))` residual memory for `L` layers at `~1/3` extra forward FLOPs.
4. **Paging**: when the plan's peak exceeds `$max_vram_fraction` of `$tier1_vram`, the planner schedules *offload edges*: tensor -> `$tier2_dram` (pinned, async DMA on the copy stream) after its last forward use and prefetch back `K` ops before its backward use (`K` from `$spec_predict` and measured copy time); optimizer moments page with `PagedAdamW8bit`. Offload/prefetch are `ASYNC` and never on the critical path unless bandwidth-bound.
5. **Fragmentation**: slabs are power-of-two `256-bit`-aligned size classes plus exact-fit arenas for the planned graph; `$dfrag` runs between steps (ASYNC), relocating through the translation table (tensors are never visibly moved); a request that cannot be satisfied after paging and defrag is `E9007` `ERR_TENSOR_OOM_FRAGMENTATION` (payload: requested bytes, free bytes, largest free run) - *after* the CPU/tier fallback of Section 7.6 was attempted.
6. **Workspace**: algorithm workspaces (conv, GEMM split-K, FFT) come from a per-stream workspace arena sized by the planner (`max` over the kernel schedule), not allocated per call.
7. **Plan failure**: `ERR_TENSOR_ALLOC_PLAN_FAILED` when even the fully-paged/recomputed plan exceeds capacity; the diagnostic prints the top-5 live tensors at the peak.

## 5.9 Distributed Tensors & Collectives (`$pshard`)

| Parallelism | Engine support | Collectives | Overlap |
| :--- | :--- | :--- | :--- |
| Data parallel | replicated params, gradient `all_reduce` bucketed (`25 MB` default) | ring / double-binary-tree | backward-compute overlap per bucket |
| FSDP / ZeRO-3 | `$pshard` shards params/grads/optimizer state | `all_gather` before use, `reduce_scatter` after | prefetch next layer's gather |
| Tensor parallel | row/column-parallel linear, vocab-parallel embedding | `all_reduce` / `all_gather` of activations | fused into GEMM epilogue where possible (collective-GEMM) |
| Pipeline parallel | stage-partitioned graph, micro-batches | point-to-point `send/recv` | 1F1B / interleaved schedules |
| Expert parallel (MoE) | grouped GEMM per expert | `all_to_all` dispatch/combine | overlap with shared-expert compute |
| Context/sequence parallel | ring attention / Ulysses | `send/recv` ring / `all_to_all` | KV block rotation overlapped with attention tiles |

Collectives are `C`-class graph nodes executed as `ASYNC` over `$tc` routes (NVLink/IB/RoCE/PCIe-P2P/CXL); a rank-shape/dtype mismatch is `ERR_TENSOR_COLLECTIVE_MISMATCH` raised at the *first* mismatching rank with a coordinator-gathered report; deterministic mode fixes the reduction tree. Distributed training orchestration is in [`std-dl-distributed-compiler-deploy-library.md`](../std/ml-dl/std-dl-distributed-compiler-deploy-library.md).

## 5.10 Autograd Engine Interface (WUBE Hook Points)

- Each op registry entry with `VJP` provides a backward builder `vjp(op, inputs, outputs, grad_outputs) -> grad_inputs` expressed in registry ops (so backward graphs fuse like forward graphs). `JVP` entries enable forward-mode and `hessian-vector` products.
- Tape node: `{ op_id, input_ids, saved_ids (tensors or recompute thunks), shapes, stream, version_counters }`; the tape is an arena in `$vmem` freed per step by `ArenaAllocator.reset()` after the backward completes (compacted by `$dfrag`).
- `backward()` on a non-scalar output without a seed is `ERR_TENSOR_GRAD_NOT_SCALAR`; an op that lacks a VJP encountered under `requires_grad` is `ERR_TENSOR_AUTOGRAD_NO_VJP` (compile-time when the graph is static).
- Custom autograd: `@custom_op(vjp = ...)` registers an opaque `X` node with a user VJP.
- Gradient accumulation across micro-batches uses in-place `+=` on `.grad` slabs (`MUST_SAVE` policy) with `float32` accumulators even for `bfloat16` params. Weight-update scheduling (forward/backward/update decoupling, optimizer state tiers) belongs to [`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md).

> **PENDING CONVENTION (R2-B1-11)**: the engine-level attributes and settings `@fuse(never | group = "...")`, `@no_sync`, `@custom_op(vjp = ...)`, and the build/profile keys `$matmul_precision` (`highest | high | medium`), `$strict_sparse`, `$plan_budget_ms`, `$plan_max_intermediate_bytes`, `$einsum_cache_entries`, `$mailbox_slots`, `$recapture_after` (used in Sections 2.3.1, 3.1, 4.1, 5.5-5.6) are proposed by this document; they are not defined in `docs/conventions/` (which defines `$deterministic`, `$fenv`, `@target_tile`, `$autocast`, `$ppl`). Their registration belongs in [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md); logged in `gaps/B1.md`.

---

# 6. ENGINE LIFECYCLE STATE MACHINE (`$stmac`), ERROR CODES & `$export`

## 6.1 Error Model: Registry Codes `E9001`-`E9007` and the Engine Slot `E9010..E9059`

All tensor-engine errors live in the `TENSOR` band `E9000`-`E9199` ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 8.12). The historical set `E9001`-`E9007` is a reserved legacy set (struct-style, codes kept verbatim; the former `ERR_TENSOR_EINSUM_PARSE_FAILED` spelling is retired in favour of the registry name `ERR_TENSOR_EINSUM_PARSE_ERROR`); `E9101`-`E9121` belong to the container document; the engine owns the new symbolic slot `E9010..E9059`.

```vetra
# Reserved legacy set E9001..E9007: struct-style, codes kept verbatim (registry sec. 3.2).
$struct: TensorCoreCode {
    u32 code;
    str error_id;                       # always "E" + code
    str symbol;
}
$const: TensorCoreCode ERR_TENSOR_DIM_MISMATCH            <- TensorCoreCode { code <- 9001u, error_id <- "E9001", symbol <- "ERR_TENSOR_DIM_MISMATCH" };
$const: TensorCoreCode ERR_TENSOR_BROADCAST_FAILED        <- TensorCoreCode { code <- 9002u, error_id <- "E9002", symbol <- "ERR_TENSOR_BROADCAST_FAILED" };
$const: TensorCoreCode ERR_TENSOR_NON_SQUARE_EIGEN        <- TensorCoreCode { code <- 9003u, error_id <- "E9003", symbol <- "ERR_TENSOR_NON_SQUARE_EIGEN" };
$const: TensorCoreCode ERR_TENSOR_DIAGCONV_AXIS_INVALID   <- TensorCoreCode { code <- 9004u, error_id <- "E9004", symbol <- "ERR_TENSOR_DIAGCONV_AXIS_INVALID" };
$const: TensorCoreCode ERR_TENSOR_EINSUM_PARSE_ERROR      <- TensorCoreCode { code <- 9005u, error_id <- "E9005", symbol <- "ERR_TENSOR_EINSUM_PARSE_ERROR" };
$const: TensorCoreCode ERR_TENSOR_IMPLICIT_SYNC_VIOLATION <- TensorCoreCode { code <- 9006u, error_id <- "E9006", symbol <- "ERR_TENSOR_IMPLICIT_SYNC_VIOLATION" };
$const: TensorCoreCode ERR_TENSOR_OOM_FRAGMENTATION       <- TensorCoreCode { code <- 9007u, error_id <- "E9007", symbol <- "ERR_TENSOR_OOM_FRAGMENTATION" };

# New symbolic members of this document: enum slot E9010..E9059, absolute discriminants.
@error_band("E9010..E9059")
$enum: TensorEngineError : uint16 {
    ERR_TENSOR_GRAPH_CAPTURE_INVALID = 9010,   # non-capturable op (host sync, foreign allocation, unbounded output) during graph capture
    ERR_TENSOR_FUSION_ILLEGAL,                 # 9011  explicit @fuse group violates the legality rules (Section 5.5)
    ERR_TENSOR_KERNEL_UNAVAILABLE,             # 9012  no kernel for (op, dtype, shape, layout, target); also $strict_sparse densify
    ERR_TENSOR_STREAM_INVALID,                 # 9013  stream/event misuse (cycle, use after destroy, wrong device)
    ERR_TENSOR_FUTURE_NOT_READY,               # 9014  try_get on a pending AsyncScalarFuture
    ERR_TENSOR_FUTURE_CANCELLED,               # 9015  get on a cancelled/abandoned future
    ERR_TENSOR_ALLOC_PLAN_FAILED,              # 9016  planned peak exceeds capacity even with paging and recompute
    ERR_TENSOR_INPLACE_ALIAS,                  # 9017  in-place write on a tensor with live views / saved for backward / virtual diagonal off-diagonal
    ERR_TENSOR_NONDETERMINISTIC_OP,            # 9018  $deterministic requested but the op has no deterministic algorithm
    ERR_TENSOR_AUTOGRAD_NO_VJP,                # 9019  op without a VJP under requires_grad
    ERR_TENSOR_GRAD_NOT_SCALAR,                # 9020  backward() on a non-scalar without a seed gradient
    ERR_TENSOR_COLLECTIVE_MISMATCH,            # 9021  collective shape/dtype/rank-set mismatch across ranks
    ERR_TENSOR_DEVICE_MISMATCH,                # 9022  operands on tiers/devices that cannot reach each other
    ERR_TENSOR_PRECISION_POLICY,               # 9023  autocast / matmul-precision policy conflict
    ERR_TENSOR_AUTOTUNE_FAILED,                # 9024  no candidate kernel passed validation during autotune
    ERR_TENSOR_FALLBACK_FAILED                 # 9025  CPU synchronous fallback could not complete the op either
}

# Diagnostic payload carried with every failure (the former per-error struct payloads).
$struct: TensorDiag {
    str          op;                     # registry op name ("matmul", "einsum", ...)
    $arr[usize]  lhs_shape;
    $arr[usize]  rhs_shape;
    u64          stream_id;
    u64          requested_bytes;        # OOM / plan failures
    u64          free_bytes;
    u64          largest_free_run;
    str          detail;                 # equation + position, offending call, ...
}

# Umbrella error of every fallible tensor-engine operation (cf. AlgebraFailure in the container document).
$enum: TensorFailure {
    Core(TensorCoreCode, TensorDiag),       # E9001..E9007
    Engine(TensorEngineError, TensorDiag)   # E9010..E9025
}
```

| Code | Identifier | Stage | Trigger | Required behaviour |
| :--- | :--- | :---: | :--- | :--- |
| `E9001` | `ERR_TENSOR_DIM_MISMATCH` | compile (static) / run | incompatible inner dimensions for `@`/`$matmul`/`*@`/`$dotprod`; einsum rank/operand mismatch | reject before any launch; payload carries both shapes |
| `E9002` | `ERR_TENSOR_BROADCAST_FAILED` | compile / run | non-broadcastable shapes for `@*`/`$elemul` and pointwise ops | reject |
| `E9003` | `ERR_TENSOR_NON_SQUARE_EIGEN` | compile / run | non-square operand of `$eigval`/`$eigvec` | reject |
| `E9004` | `ERR_TENSOR_DIAGCONV_AXIS_INVALID` | compile / run | invalid/duplicated axis in `$diagconv`; off-diagonal write | reject |
| `E9005` | `ERR_TENSOR_EINSUM_PARSE_ERROR` | compile (`$const`) / first-call | equation violates the grammar of Section 4.1 | reject with position |
| `E9006` | `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION` | compile | blocking host read of a device value in a `@no_sync` region | reject, suggest `AsyncScalarFuture.get()` |
| `E9007` | `ERR_TENSOR_OOM_FRAGMENTATION` | run | allocation fails after paging, defrag and CPU/tier fallback | deterministic fallback (Section 7.6) first; `Err` only if that fails too |
| `E9010`-`E9025` | `TensorEngineError` | compile / run | see enum | handle completes with `Err`; the engine state machine stays consistent (Section 6.2) |

## 6.2 Engine Lifecycle State Machine

Every state in `TensorEngineStateMachine` is strictly modeled as an individual `$struct: $state_tensor_*` (`E4001`). The machine describes the lifetime of one *submitted tensor program* (a captured graph or eager op sequence) on one stream; many machines run concurrently (one per stream), each owned by that stream's routine.

```vetra
$struct: $state_tensor_graph_captured         { u64 graph_id; u32 node_count; }
$struct: $state_tensor_fused_lowering          { u32 fused_kernels_count; bool has_diagconv; }
$struct: $state_tensor_stream_executing        { u64 stream_id; u64 tc_coord; }
$struct: $state_tensor_dma_async_migrating     { u64 bytes_in_flight; str target_tier; }
$struct: $state_tensor_diag_virtual_mapped     { u64 tensor_id; usize added_rank; }
$struct: $state_tensor_einsum_contracted       { str equation; u64 flop_count; }
$struct: $state_tensor_reclaimed               { u64 freed_bytes; u64 got_epoch; }

$stmac: ($name <- "TensorEngineStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_tensor_graph_captured;

    $transition: ($from <- &$state_tensor_graph_captured, $to <- &$state_tensor_fused_lowering, $guard <- (ast_parsed == true)) {
        $current_state <- &$state_tensor_fused_lowering;
    }
    $transition: ($from <- &$state_tensor_fused_lowering, $to <- &$state_tensor_diag_virtual_mapped, $guard <- (has_diagconv_op == true)) {
        $current_state <- &$state_tensor_diag_virtual_mapped;
    }
    $transition: ($from <- &$state_tensor_fused_lowering, $to <- &$state_tensor_einsum_contracted, $guard <- (is_einsum_op == true)) {
        $current_state <- &$state_tensor_einsum_contracted;
    }
    $transition: ($from <- &$state_tensor_fused_lowering, $to <- &$state_tensor_stream_executing, $guard <- (kernels_compiled == true)) {
        $current_state <- &$state_tensor_stream_executing;
    }
    $transition: ($from <- &$state_tensor_diag_virtual_mapped, $to <- &$state_tensor_stream_executing, $guard <- (virtual_strides_bound == true)) {
        $current_state <- &$state_tensor_stream_executing;
    }
    $transition: ($from <- &$state_tensor_einsum_contracted, $to <- &$state_tensor_stream_executing, $guard <- (contraction_plan_ready == true)) {
        $current_state <- &$state_tensor_stream_executing;
    }
    $transition: ($from <- &$state_tensor_stream_executing, $to <- &$state_tensor_dma_async_migrating, $guard <- (needs_tier_paging == true)) {
        $current_state <- &$state_tensor_dma_async_migrating;
    }
    $transition: ($from <- &$state_tensor_dma_async_migrating, $to <- &$state_tensor_stream_executing, $guard <- (dma_completed == true)) {
        $current_state <- &$state_tensor_stream_executing;
    }
    $transition: ($from <- &$state_tensor_stream_executing, $to <- &$state_tensor_reclaimed, $guard <- (step_completed == true)) {
        $current_state <- &$state_tensor_reclaimed;
    }
}
```

| State | Entry condition | Exec class of the work done in the state | Exit |
| :--- | :--- | :---: | :--- |
| `graph_captured` | VIR graph built (Section 5.5 stage 1-3) | `COMPUTE` | `ast_parsed` |
| `fused_lowering` | fusion/layout/planning/kernel selection (stages 4-7) | `COMPUTE` (autotune runs `ASYNC` in the background) | `kernels_compiled` |
| `diag_virtual_mapped` | graph contains `$diagconv` | `COMPUTE` (descriptor construction) | `virtual_strides_bound` |
| `einsum_contracted` | graph contains `$einsum` | `COMPUTE` (plan) | `contraction_plan_ready` |
| `stream_executing` | kernels submitted | `ASYNC` (+ the descriptor/pin `SYNC-GATE` of Section 7.8 at submission) | `step_completed` or `needs_tier_paging` |
| `dma_async_migrating` | planner scheduled an offload/prefetch edge | `ASYNC` | `dma_completed` |
| `reclaimed` | step done; transient slabs freed, tape arena reset, `got_epoch` recorded | `COMPUTE` | terminal for this program |

Failures do not add FSM states: an `Err` completes the program's handle, the machine transitions to `reclaimed` (partial results discarded, slabs freed), and the failure is reported through `TensorFailure`. The hardware-fault path (GPU TDR, CPU fallback) is the separate `AsyncTensorCoreLifecycleFSM` of Section 7.7.

## 6.3 `$export`

One authoritative `$export` block (additive blocks per the modules document are permitted; no duplicate symbols):

```vetra
$export: {
    VirtualDiagTensorView, DiagConvController, EinsumContractionPlan,
    AsyncScalarFuture, einsum,
    TensorCoreCode, TensorEngineError, TensorFailure, TensorDiag,
    ERR_TENSOR_DIM_MISMATCH, ERR_TENSOR_BROADCAST_FAILED, ERR_TENSOR_NON_SQUARE_EIGEN,
    ERR_TENSOR_DIAGCONV_AXIS_INVALID, ERR_TENSOR_EINSUM_PARSE_ERROR,
    ERR_TENSOR_IMPLICIT_SYNC_VIOLATION, ERR_TENSOR_OOM_FRAGMENTATION,
    $state_tensor_graph_captured, $state_tensor_fused_lowering,
    $state_tensor_stream_executing, $state_tensor_dma_async_migrating,
    $state_tensor_diag_virtual_mapped, $state_tensor_einsum_contracted,
    $state_tensor_reclaimed,
    TensorEngineStateMachine
};
```

---

# 7. HYPER-ASYNC TENSOR CORE WITH MINIMAL SYNC GATES, RING-0 `__pipeline__`, MULTI-STEP LOOKAHEAD, KERNEL RATE LIMITING & GPU CATASTROPHIC FALLBACK

The Vetra Unified Tensor Engine ([`tensor-engine.md`](tensor-engine.md)) operates as a **Hyper-Async mathematical acceleration fabric with Minimal Internal/Backend Synchronous Gates** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary gates—shape/broadcasting/capability validation, kernel launch descriptor verification, and operand `PinGuard` acquisition—execute synchronously so hardware queues never fault on malformed descriptors or relocated slabs. **Everything else**—TensorCore/AMX/systolic execution, DirectStorage/GDS pre-staging, `$einsum` contractions, and completion wakeups—executes **asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls**.

## 7.1 Zero-Wait Asynchronous Tensor Kernel Dispatch
- **Non-Blocking Invocations**: All tensor operations—including matrix multiplication (`@`), Hadamard products (`@*`), Kronecker expansions (`@@`), Frobenius contractions (`*@`), zero-memory diagonal conversions (`$diagconv`), and Einstein summations (`$einsum`)—dispatch asynchronously into non-blocking hardware streams.
- **Immediate Return of Tensor Handles**: The calling fiber receives an async tensor handle immediately, while computation proceeds across GPU Tensor Cores, Intel AMX tiles, or CPU AVX-512 engines.

## 7.2 Ring-0 `__pipeline__` Tensor Waitlist Coordination
- During massive batch surges or multi-agent LLM inference spikes, pending tensor kernels that exceed hardware concurrency limits are queued inside the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Invariant**: `__pipeline__` sits strictly in the Ring-0 supervisory layer—completely distinct from silicon GPU warp schedulers, and distinct from user-level `$pl` and `$ppl`.
- **Scheduling Policy**: Dispatched strictly on a **Priority-Based First-Come-First-Executed (PB-FCFE)** order once prerequisite operand tensors are produced.

## 7.3 Asynchronous Multi-Step Lookahead Predictive Staging (`$spec_predict`)
- Coordinated through `$spec_predict`, the Tensor Engine anticipates the next $K$ contraction stages:
  - **MPU/GPU Pipeline Pre-Arming**: Systolic array dimensions, WMMA warp configurations, and memory tiles are initialized before the instruction dispatch boundary.
  - **Hierarchical Memory Pre-Staging**: Operand weights and activation blocks are asynchronously streamed from NVMe via DirectStorage/GDS directly into free VRAM/SRAM.
  - **Zero-Loss Near-Miss Locality Retention Invariant**: If an adaptive model dynamically skips or switches branches (e.g. MoE routing), the pre-staged tensor blocks and pre-configured matrix tiles are repurposed for adjacent expert slots due to block tensor locality—ensuring speculative pre-staging is **never a net loss**.

## 7.4 Self-Sustaining Asynchronous Kernel Rate Limiter (`$rate_limiter`)
- An autonomous hardware-aware rate limiter monitors GPU warp occupancies, thermal throttling sensors, and memory bus contention.
- It dynamically admits or delays tensor kernel dispatches using a non-blocking token bucket algorithm without halting CPU or host execution fibers.

## 7.5 GPU Priority Giveaway Invariant
- The Tensor Engine strictly avoids starving host operating system GUI compositors or display drivers:
- When OS display or background compositing tasks demand GPU compute, Vetra's Traffic Controller cooperatively throttles tensor batch sizes and yields compute slices until display refresh cycles conclude.

## 7.6 Catastrophic GPU Failure & Deterministic CPU Synchronous Fallback
- If a GPU encounters an unrecoverable kernel panic, hardware TDR (Timeout Detection and Recovery) reset, or MMU bus fault:
  1. The Tensor Engine intercepts the fault and halts asynchronous queue submission without crashing the application.
  2. Initiates **Deterministic CPU Synchronous Fallback**: seamlessly switches active tensor execution to high-accuracy, single-threaded or multi-threaded CPU fallback kernels (AVX-512/AMX).
  3. Re-routes data through free CPU memory arenas, drains pending operations in lock-step, and safely logs diagnostic telemetry.

## 7.7 Formal Asynchronous Tensor State Machine (`$stmac`)

```vetra
# Explicit structs for each tensor state-machine phase (E4001 compliance)
$struct: $state_atensor_idle {
    u64 timestamp;
}

$struct: $state_atensor_waitlisted {
    u64 kernel_id;
    u8  priority_tier;
    u32 waitlist_depth;
}

$struct: $state_atensor_lookahead_prearmed {
    u64 kernel_id;
    u32 systolic_tile_id;
    u64 prestaged_bytes;
}

$struct: $state_atensor_rate_throttled {
    f32 gpu_bus_utilization;
    u32 tokens_remaining;
}

$struct: $state_atensor_dispatched {
    u64 kernel_id;
    u32 stream_id;
}

$struct: $state_atensor_near_miss_reused {
    u64 kernel_id;
    u64 reused_tensor_slab_id;
}

$struct: $state_atensor_catastrophic_gpu_trap {
    u32 error_code;
    u32 hardware_tdr_code;
}

$struct: $state_atensor_cpu_sync_fallback {
    u64 fallback_kernel_id;
    bool lock_step_active;
}

# Edge-list (Form E) syntax; events are named signals raised by $intr top halves or the $tc rate limiter.
$stmac: ($name <- "AsyncTensorCoreLifecycleFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_atensor_idle, $struct:$state_atensor_waitlisted,
              $struct:$state_atensor_lookahead_prearmed, $struct:$state_atensor_rate_throttled,
              $struct:$state_atensor_dispatched, $struct:$state_atensor_near_miss_reused,
              $struct:$state_atensor_catastrophic_gpu_trap, $struct:$state_atensor_cpu_sync_fallback];
    $init: $struct:$state_atensor_idle;

    $transition: (from: $state_atensor_idle,                  to: $state_atensor_waitlisted,           on: tensor_op_surge);
    $transition: (from: $state_atensor_waitlisted,            to: $state_atensor_lookahead_prearmed,   on: lookahead_prearm);
    $transition: (from: $state_atensor_lookahead_prearmed,    to: $state_atensor_rate_throttled,       on: bus_congestion_detected);
    $transition: (from: $state_atensor_lookahead_prearmed,    to: $state_atensor_dispatched,           on: tokens_available);
    $transition: (from: $state_atensor_rate_throttled,        to: $state_atensor_dispatched,           on: backpressure_cleared);
    $transition: (from: $state_atensor_dispatched,            to: $state_atensor_near_miss_reused,     on: moe_branch_diverged);
    $transition: (from: $state_atensor_near_miss_reused,      to: $state_atensor_dispatched,           on: adjacent_tile_reused);
    $transition: (from: $state_atensor_dispatched,            to: $state_atensor_catastrophic_gpu_trap, on: gpu_tdr_trip);
    $transition: (from: $state_atensor_catastrophic_gpu_trap, to: $state_atensor_cpu_sync_fallback,    on: engage_cpu_synchronous_fallback);
    $transition: (from: $state_atensor_cpu_sync_fallback,     to: $state_atensor_idle,                 on: cpu_fallback_complete);
}

# Additive export block (permitted by the modules document; no symbol appears in the Section 6.3 block).
$export: {
    $state_atensor_idle, $state_atensor_waitlisted, $state_atensor_lookahead_prearmed,
    $state_atensor_rate_throttled, $state_atensor_dispatched, $state_atensor_near_miss_reused,
    $state_atensor_catastrophic_gpu_trap, $state_atensor_cpu_sync_fallback,
    AsyncTensorCoreLifecycleFSM
};
```

The FSM tracks one *kernel* from queueing to completion. `gpu_tdr_trip` is raised by the top-half ISR (`SYNC-GATE` acknowledge only); all other events come from the `$tc` lanes. `engage_cpu_synchronous_fallback` selects the CPU kernel with the *same dtype policy and reduction tree* as the GPU kernel (Section 2.7), so results stay within the parity tolerance of Section 8.5 and, for deterministic ops, bit-identical.

## 7.8 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Tensor Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Kernel launch descriptor & shape/capability validation | **Sync Gate (Vetra-Internal)** | Compile/dispatch shape guard | Rejects mismatched ranks, invalid strides, or bad `$vmem` capabilities before hardware submit |
| Operand tensor `PinGuard[T]` & `__pipeline__` slot commit | **Sync Gate (Backend-Necessary)** | Atomic pin + slot CAS | Fixes physical PFNs and reserves dependency slot so GPU/MPU DMA never faults |
| GPU TDR / MMU bus fault trap & CPU fallback switch | **Sync Gate (Backend-Necessary)** | Top-half `$intr` + fallback switch | Halts async GPU stream immediately and routes in-flight work to CPU AVX-512/AMX |
| TensorCore / systolic array / AVX-512 kernel execution | **Async Call & Interrupt** | `$async` + `$intr_cycle` GPU IRQ | Launches kernels non-blockingly and wakes dependent fibers on completion interrupt |
| `$spec_predict` DirectStorage/GDS operand pre-staging | **Async Background** | `$intr_cycle` + async DMA | Streams upcoming weights/activations into `$tier1_vram` ahead of kernel dispatch |
| `$rate_limiter` token-bucket metering & OS GPU giveaway | **Async Background** | `$tc` periodic tick | Prevents VRAM/bus saturation and GUI starvation without blocking host threads |

### Pure-Vetra Sync-Gate + Async-Tensor Kernel Example

```vetra
# SYNC-GATE: shape/capability validation + operand pin. Everything after it is ASYNC with $intr_cycle completion.
# `submit_gemm_async` and `await_stream_event` are backend submission primitives of $std::runtime::tensor (not engine dunders).
$async $fn:"matmul_hyper_async"($ref Tensor[float32] a, $ref Tensor[float32] b, $mut_ref Tensor[float32] out) -> Result[void, TensorFailure] {
    # 1. Minimal internal sync gate: validate shapes/strides/capabilities, then pin the output slab
    validate_matmul_shapes(&a, &b, &out)?;                          # E9001/E9002/ERR_TENSOR_DEVICE_MISMATCH before any hardware submit
    $var: PinGuard[float32] pin_out <- vmem_pin[float32](out.buffer_mut())?;

    # 2. Everything else runs asynchronously: submit, then park only this routine until the stream event interrupt
    $var: u64 stream_slot <- submit_gemm_async(&a, &b, &pin_out);   # the atomic Ring-0 waitlist slot commit is the second (backend) gate
    ($await await_stream_event(stream_slot))?;                      # completes through $intr_cycle
    $ret Ok(());                                                    # PinGuard drops here
}
```

### Failure & Stability Invariants
- **Zero Invalid Hardware Submissions**: No tensor kernel reaches a GPU/MPU ring without passing the synchronous descriptor & shape gate.
- **Deterministic TDR Survival**: On GPU reset (`gpu_tdr_trip`), `AsyncTensorCoreLifecycleFSM` transitions synchronously to `$state_atensor_cpu_sync_fallback` so active models complete without crashing.

---

# 8. REFERENCE SUPPLEMENT: TENSOR ENGINE API CONTRACTS, BROADCASTING & SHAPE RULES, EDGE CASES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); tensor-engine symbols live in `$std::runtime::tensor` and are re-exported by `$std::tensor`, `$std::linalg` and `$std::dl`.

## 8.1 Cross-Language Tensor Engine Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`TensorEngine`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| N-D tensor container | BLAS/cuBLAS raw ptrs | Eigen / xtensor / libtorch | NumPy / PyTorch | `ndarray` / `candle` / `burn` | ND4J / DJL | native `$tensor` / `$mat` / `$vec` in `$vmem` |
| Matrix multiply | `cblas_sgemm` / `cublasGemmEx` | `torch::matmul` | `@` (`__matmul__`) | `.dot()` / `matmul` | `INDArray.mmul` | `@` / `$matmul` (compiled systolic/TensorCore fusion) |
| Einstein summation | `cutensor` | `torch::einsum` | `np.einsum` / `torch.einsum` | `einsum` crates | manual | `$einsum` compiled via `regex-parser-engine.md`, optimal-path planner |
| Zero-memory diagonal | strided BLAS | `Eigen::DiagonalWrapper` | `np.diag` (copy or view) | `ArrayBase::diag` | `Nd4j.diag` | `$diagconv` (0-byte virtual strided view) |
| Mixed-precision / FP8 | `cublasLt` | `at::autocast` | `torch.amp.autocast` | `half::f16` / `bf16` | manual | `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `bfloat16`, `$autocast` |
| Kernel fusion | manual CUDA | `torch.compile` (Inductor) | `torch.compile` | `burn-fusion` | ONNX Runtime | Compile-time SSA IR + `$ppl` operator fusion (zero Python overhead) |
| Graph capture / replay | CUDA Graphs API | same | `torch.cuda.CUDAGraph`, `jax.jit` | `cudarc` graphs | none | `CUDAGraphRecorder` with guards (Section 5.5) |
| Async scalar read | `cudaMemcpyAsync` + event | same | `.item()` (blocks) | `tch` `.double_value()` (blocks) | blocking | `AsyncScalarFuture` (Section 5.6), no blocking `item()` |
| Autograd | none | libtorch autograd | `torch.autograd`, `jax.grad` | `burn-autodiff`, `candle` | DL4J SameDiff | WUBE tape + VJP registry (Section 5.10) |
| Memory planning | manual | caching allocator | caching allocator | `candle` arena | GC | liveness plan + `$vmem` slabs + paging (Section 5.8) |
| Distributed collectives | NCCL / MPI | same | `torch.distributed` | `nccl-rs` | n/a | `$pshard` + `C`-class collectives over `$tc` (Section 5.9) |
| Deterministic mode | `CUBLAS_WORKSPACE_CONFIG` | `at::globalContext().setDeterministicAlgorithms` | `torch.use_deterministic_algorithms` | n/a | n/a | `$deterministic` with `ERR_TENSOR_NONDETERMINISTIC_OP` |
| Sparse | cuSPARSE | Eigen Sparse | `scipy.sparse`, `torch.sparse` | `sprs` | n/a | `Sparse(kind)` layouts incl. 2:4 (Section 2.6) |
| Not provided in Vetra | `cudaMemcpy` host-blocking copies in library code | implicit device sync in destructors | GIL-bound dispatch, eager per-op Python overhead | `unsafe` raw device pointers | JNI tensor marshalling | blocking `.item()`/`.cpu()`, implicit sync on print, per-op interpretation |

## 8.2 Tensor Engine API Reference & Contracts

| Symbol | Signature (Proposed) | Complexity | Thread-Safety | Memory Ownership | Exec |
| :--- | :--- | :---: | :--- | :--- | :---: |
| `tensor_matmul` | `$fn:"tensor_matmul"[T]($ref Tensor[T] a, $ref Tensor[T] b) -> Result[$own Tensor[T], TensorFailure]` | `O(M*N*K)` | Immutable `$ref` borrows; async GPU stream | Allocates output in `$tier1_vram` (or `$tier2_dram` fallback) | `ASYNC` + validation `SYNC-GATE` |
| `tensor_einsum` | `$fn:"tensor_einsum"[T](str spec, $ref Slice[$ref Tensor[T]] ops) -> Result[$own Tensor[T], TensorFailure]` | Contraction-tree opt. | Immutable borrows; compile-time parsed when `$const` | Returns owned result `$tensor` | `ASYNC` (plan `COMPUTE`) |
| `tensor_diagconv` | `$fn:"tensor_diagconv"[T]($ref Tensor[T] v, int32 offset) -> Result[DiagView[T], TensorFailure]` | `O(1)` metadata | Zero-allocation view | Borrows `v` lifetime; 0 bytes copied | `COMPUTE` |
| `tensor_eig` | `$fn:"tensor_eig"[T]($ref Mat[T] a) -> Result[Tuple[$own Vec[T], $own Mat[T]], TensorFailure]` | `O(N^3)` | Stateless workspace in `$vmem` | Returns owned eigenvalues + eigenvectors | `ASYNC` |
| `tensor_to_tier` | `$async $fn:"tensor_to_tier"[T]($mut_ref Tensor[T] t, VmemTier tier) -> Result[void, TensorFailure]` | `O(bytes)` async DMA | Exclusive `$mut_ref` | In-place logical `$vmem` address preserved | `ASYNC` + commit gate |
| `tensor_item` | `$fn:"tensor_item"[T]($ref Tensor[T] t) -> AsyncScalarFuture[T]` | `O(1)` enqueue | any stream-consistent thread | mailbox slot (pinned) | `ASYNC` |
| `graph_capture` | `$fn:"graph_capture"($fn() -> void body) -> Result[$own CapturedGraph, TensorFailure]` | `O(nodes)` | exclusive stream | graph arena in `$vmem` | `COMPUTE` + one-time `ASYNC` autotune |
| `graph_replay` | `$fn:"graph_replay"($ref CapturedGraph g, $ref Inputs in) -> $handle[Result[void, TensorFailure]]` | `O(1)` launch | any routine (graph is immutable) | outputs in the graph's pre-planned slabs | `ASYNC` |
| `stream_new` / `event_record` / `stream_wait` | `$fn:"stream_new"(StreamPriority p) -> Result[$own Stream, TensorFailure]` etc. | `O(1)` | `Stream` is `Send`, events `Send + Sync` | stream owns its workspace arena | `COMPUTE` / `ASYNC` |
| `plan_checkpoints` | `$fn:"plan_checkpoints"($ref CapturedGraph g, float64 vram_fraction) -> Result[SelectiveCheckpointPlan, TensorFailure]` | `O(nodes log nodes)` | pure | plan value | `COMPUTE` |
| `all_reduce` | `$async $fn:"all_reduce"[T]($mut_ref Tensor[T] t, ReduceOp op, $ref ProcessGroup g) -> Result[void, TensorFailure]` | `O(bytes)` ring/tree | one in-flight per group+stream | in place | `ASYNC` |
| `set_matmul_precision` | `$fn:"set_matmul_precision"(MatmulPrecision p) -> void` | `O(1)` | scoped to routine lane | none | `COMPUTE` |

## 8.3 Broadcasting, Shape Invariants & Edge Cases

1. **Shape mismatch (`E9001`/`E9002`)**: Non-broadcastable dimensions in `@*` or incompatible inner dimensions `(M, K) @ (K2, N)` where `K != K2` fail at compile time when shapes are static, or return `Err(TensorFailure::Core(ERR_TENSOR_DIM_MISMATCH | ERR_TENSOR_BROADCAST_FAILED, diag))` at runtime.
2. **Zero-element / empty tensor**: Operations on a `[0, N]` tensor produce a valid `[0, ...]` output without launching GPU kernels or dividing by zero; reductions over an empty axis return the identity (`sum = 0`, `prod = 1`, `max`/`min`/`argmax` of an empty axis is `ERR_ARG_OUT_OF_DOMAIN` (`E9120`), `mean` is `NaN`).
3. **Non-contiguous / transposed views**: `$diagconv` and transposed `$mat` views preserve stride metadata; kernels either fuse strides directly or materialize once into `$tier0_cache` (shared memory).
4. **NaN / Inf propagation & IEEE-754 parity**: FP16/BF16/FP8 TensorCore accumulations use FP32 accumulators by default (`TensorAccumMode::F32`); `NaN` propagates deterministically across CPU fallback and GPU kernels.
5. **GPU TDR / VRAM exhaustion**: On `gpu_tdr_trip` or OOM, `AsyncTensorCoreLifecycleFSM` transitions to `$state_atensor_cpu_sync_fallback` and completes the op on AVX-512/AMX without crashing.
6. **Integer overflow in index math**: shapes whose element count exceeds `2^63 - 1` or whose byte size overflows `usize` are rejected at construction (`ERR_VMEM_SIZE_OVERFLOW`); kernels use 64-bit indices (32-bit index specialisation only when the extent is proven `< 2^31`).
7. **Aliasing**: an op whose output aliases an input (not element-aligned) is rejected (`ERR_TENSOR_INPLACE_ALIAS`); broadcast outputs are never in-place targets.
8. **Dtype mismatch across devices**: a CPU fallback must reproduce the GPU dtype policy exactly (accumulator widths, TF32 off), otherwise results are not comparable; the fallback honours `$matmul_precision`.
9. **Data-dependent shapes** (`nonzero`, `unique`, `masked_select`, `topk` with dynamic `k`): output extent is delivered as an `AsyncScalarFuture[usize]`; the output tensor is allocated at the upper bound and *logically truncated* on completion (no host sync to learn the size).
10. **Re-entrancy**: engine entry points are safe from `$routine`, `$micro_routine` and `$nano_routine` contexts; from a top-half ISR only `COMPUTE` operations (descriptor builds) are legal.
11. **Cancellation**: dropping a `$handle` of a launched op does not cancel the kernel (hardware cannot); it releases the host's interest, and the outputs are freed when the stream reaches the completion event.
12. **Very large tensors** (`> 2^31` elements): 64-bit indexing; GEMM splits `K`/`M` into panels (`<= 2^31` per panel) transparently.

## 8.4 Pure-Vetra Worked Examples

### 8.4.1 Fused scaled attention scores with a `$diagconv` mask

```vetra
$struct: $state_attn_ready {
    uint32 batch_size;
    uint32 seq_len;
}

$struct: $state_attn_scored {
    uint32 batch_size;
    float32 max_logit;
}

$stmac: ($name <- "tensor_attn_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_attn_ready;
    $transition: ($from <- &$state_attn_ready, $to <- &$state_attn_scored, $guard <- (gemm_done == true)) {
        $current_state <- &$state_attn_scored;
    }
}

$fn:"compute_scaled_scores"($ref Tensor[float16] q, $ref Tensor[float16] k_t, float32 inv_sqrt_d) -> Result[$own Tensor[float16], TensorFailure] {
    # (q @ k_t) accumulates in float32 inside the matrix unit; the scale and the cast to float16 are fused into the epilogue.
    $own Tensor[float16] logits <- (q @ k_t) @* (inv_sqrt_d as float16);
    $ret Ok($move(logits));
}
```

### 8.4.2 Training step with futures, checkpoint plan and graph replay

```vetra
$async $fn:"train_step"($mut_ref Model model, $ref Tensor[int32:2] tokens, $ref Tensor[int32:2] targets, $mut_ref OptState opt)
        -> Result[AsyncScalarFuture[float32], TensorFailure] {
    # Forward + backward are ASYNC launches on the compute stream; nothing below blocks an OS thread.
    $var: Tensor[float32:0] loss <- model.forward_loss(tokens, targets)?;        # fused cross-entropy, float32 statistics
    loss.backward()?;                                                            # scalar seed (ERR_TENSOR_GRAD_NOT_SCALAR otherwise)
    opt.step(model.params())?;                                                   # PagedAdamW8bit moments paged on the copy stream
    $ret Ok(tensor_item(&loss));                                                 # device scalar -> future, no .item() stall
}

$async $fn:"train_loop"($mut_ref Model model, $mut_ref OptState opt, $ref Loader data, usize steps) -> Result[void, TensorFailure] {
    $var: AsyncScalarFuture[float32] last_loss <- AsyncScalarFuture[float32]::completed(0.0);
    $for (step in 0..steps) {
        $var: Batch b <- ($await data.next())?;                                  # prefetch pipeline keeps the GPU saturated
        last_loss <- ($await train_step(model, &b.tokens, &b.targets, opt))?;
        $if (step % 100 == 0) {
            log("step {} loss {}", step, ($await last_loss.get())?);             # parks this routine only; other streams keep running
        }
    }
    $ret Ok(());
}
```

### 8.4.3 `$einsum` multi-head attention (planner-visible)

```vetra
$fn:"mha"($ref Tensor[float16:4] q, $ref Tensor[float16:4] k, $ref Tensor[float16:4] v) -> Result[Tensor[float16:4], TensorFailure] {
    # Recognised by the fusion pass and replaced by the fused attention kernel (Section 2.10): no [B,H,S,S] tensor exists.
    $var: Tensor[float16:4] scores <- $einsum("bhqd,bhkd->bhqk", q, k) @* (0.125 as float16);
    $var: Tensor[float16:4] probs  <- softmax(scores, axis: 3);
    $ret Ok($einsum("bhqk,bhkd->bhqd", probs, v));
}
```

### 8.4.4 `$test` and `$bench`

```vetra
$test: "matmul_dim_mismatch_is_E9001" {
    $var: Tensor[float32:2] a <- Tensor[float32:2]::zeros([3, 4]);
    $var: Tensor[float32:2] b <- Tensor[float32:2]::zeros([5, 6]);
    $var: Result[Tensor[float32:2], TensorFailure] r <- tensor_try_matmul(&a, &b);
    assert_eq(r.unwrap_err().code_id(), "E9001");
}

$test: "gpu_and_cpu_fallback_agree_f32" {
    $var: Tensor[float32:2] a <- Tensor[float32:2]::randn([256, 256]);
    $var: Tensor[float32:2] b <- Tensor[float32:2]::randn([256, 256]);
    $var: Tensor[float32:2] g <- ($await (a.clone().to_device() @ b.clone().to_device()).to_host()).unwrap();
    $var: Tensor[float32:2] c <- ($await force_cpu_fallback($lambda: a @ b)).unwrap();
    assert(max_abs_diff(&g, &c) < 1e-5);
}

$bench: "gemm_bf16_4096"(iterations: 50, warmup: 5) {
    $own Tensor[bfloat16:2] x <- Tensor[bfloat16:2]::zeros([4096, 4096]);
    $own Tensor[bfloat16:2] w <- Tensor[bfloat16:2]::zeros([4096, 4096]);
    black_box($await (x @ w));
}
```

## 8.5 Performance, Platform & Test Guidance

- **Performance notes**: Prefer `$ppl` + `@` / `$einsum` over element-by-element loops so the compiler fuses epilogues into registers/shared memory; keep `K` and `N` multiples of 16 (FP16) or 32 (FP8) for TensorCore/AMX alignment; prefer `ChannelsLast` for convolutions on Tensor Cores; avoid data-dependent shapes in hot loops (they force an async size future and a bounded over-allocation); batch small ops into one graph so launch overhead (`~3-5 us` per eager launch on CUDA) amortises (graph replay `~0.5-1 us` per launch group).
- **Platform notes**: NVIDIA uses PTX `mma.sync` / `wgmma`; AMD CDNA uses `v_mfma`; x86-64 CPU fallback uses AMX (`TDPBF16PS`) or AVX-512; ARM64 uses SME/NEON `FMMLA`. The full lowering table (instruction shapes and dtype pairs per target) is in [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) Section 4.3; target availability is governed by [`targets.md`](../vetra/targets.md).
- **Test & benchmark guidance**: Verify numerical parity (`max_abs_diff < 1e-3` for FP16, `< 1e-6` for FP32) between GPU and CPU fallback paths; benchmark TFLOP/s and HBM3 bandwidth with `$bench` (`$measure: ["tflops", "hbm_bw_gbps", "occupancy"]`).

| Area | Test | Pass condition |
| :--- | :--- | :--- |
| Shape errors | one compile-time and one runtime case per `E9001`-`E9007` | exact registry id, payload shapes present |
| Gradient check | central finite differences (`eps = 1e-3` for `float64`) vs VJP for every registry op with `VJP` | relative error `< 1e-4` (`float64`), `< 5e-2` (`float32` with fp32 reference) |
| Determinism | run each `D` op twice and across `{1, N}` SMs and the CPU fallback | bit-identical outputs |
| Non-determinism guard | `$deterministic` + `scatter_add` | switches to the sort-based algorithm or `ERR_TENSOR_NONDETERMINISTIC_OP` |
| Fusion legality | construct each illegal group of Section 5.5 | `ERR_TENSOR_FUSION_ILLEGAL` |
| Graph replay | change shape/dtype/device between replays | guard miss -> eager fallback, re-record after `$recapture_after` |
| Futures | read a scalar inside a `@no_sync` region | `E9006` at compile time; `get()` variant compiles and never blocks a thread |
| Memory plan | model whose peak exceeds VRAM | plan uses paging/recompute; peak in `vmem_stats` matches the plan within 5 % |
| Fallback | inject GPU TDR mid-step | step completes on CPU, outputs within parity tolerance, FSM trace correct |
| RNG | same `(seed, offset)` on CPU and GPU | identical streams; replay re-seeds correctly |
| Collectives | mismatched shapes on one rank | `ERR_TENSOR_COLLECTIVE_MISMATCH` reported once with rank id |
| Bench | GEMM, attention, conv, softmax, layernorm, scan, scatter | within `70-90 %` of the device roofline (vendor-library baseline) at large shapes |

## 8.6 Migration Table: PyTorch / NumPy / JAX Idioms -> Vetra

| Idiom | PyTorch / NumPy / JAX | Vetra |
| :--- | :--- | :--- |
| matmul | `a @ b`, `torch.matmul`, `jnp.dot` | `a @ b`, `$matmul(a, b)` |
| elementwise | `a * b` | `a * b` / `a @* b` / `$elemul(a, b)` |
| Kronecker/outer | `torch.kron`, `np.outer` | `a @@ b` / `$tprod` |
| dot / Frobenius | `torch.dot`, `(a * b).sum()` | `a *@ b` / `$dotprod` |
| einsum | `torch.einsum("ij,jk->ik", a, b)` | `$einsum("ij,jk->ik", a, b)` |
| diag matrix | `torch.diag`, `torch.diag_embed` | `$diagconv(v)` (zero-memory view) |
| eig | `torch.linalg.eigh/eig` | `$eigval(A)`, `$eigvec(A)` |
| `.item()` | blocks until the GPU finishes | `tensor_item(&t)` -> `AsyncScalarFuture`; `($await f.get())?` |
| `torch.compile` / `jax.jit` | decorator, recompiles on shape change | compiled graph + guards; `@target_tile`, `CUDAGraphRecorder` |
| `torch.cuda.amp.autocast` | context manager | `$autocast` block |
| `torch.utils.checkpoint` | wrapper function | `SelectiveCheckpointPlan` / `plan_checkpoints` |
| `torch.no_grad()` | context manager | `NoGradGuard` RAII guard (WUBE engine) or the `no_grad` decorator of `$std::decorators`; the graph builds no tape |
| `.to("cuda")`, `.pin_memory()` | explicit copies | none needed (unified `$vmem`); `tensor_to_tier` for placement; `vmem_pin` for DMA |
| `torch.distributed` | process groups | `$pshard`, `ProcessGroup`, `all_reduce` |
| `torch.manual_seed` | global RNG | `manual_seed(u64)` + per-stream `Generator` (Philox) |
| `torch.use_deterministic_algorithms(True)` | global flag | `$deterministic` |

## 8.7 Upstream Surfaces Triaged for this Document

| Upstream | Surface | Disposition |
| :--- | :--- | :--- |
| PyTorch | `torch.*` tensor ops, `torch.nn.functional`, `torch.linalg`, `torch.fft`, `torch.sparse`, `torch.autograd`, `torch.compile`/Inductor, `torch.cuda` (streams, events, graphs, caching allocator), `torch.amp`, `torch.distributed` | Sections 2.5-2.11, 5.5-5.10, 8.6; Python dispatch/`__torch_function__`/dynamic eager hooks **not provided** (compiled) |
| NumPy / SciPy | ufuncs, `np.einsum`, `np.linalg`, `np.fft`, `scipy.sparse`, `scipy.linalg` | Sections 2.5, 4.1, 2.6; masked arrays and object dtype **not provided** |
| JAX / XLA | HLO opcodes (`dot_general`, `conv_general_dilated`, `reduce`, `while`, `scan`, `all-reduce`), `jit`, `grad`, `vmap`, `pmap`/`pjit` | registry (Section 2.5), control flow (Section 5.5), collectives (Section 5.9); `vmap` is batching of the graph (leading batch dim) |
| TensorFlow / Keras / ONNX | op sets, graph mode, SavedModel/ONNX import | op names map 1:1 to the registry; model-format import/export is the std model-format library |
| NVIDIA stack | cuBLAS/cuBLASLt, CUTLASS, cuDNN, cuTENSOR, cuFFT, cuSPARSE, cuSOLVER, NCCL, CUDA Graphs, TMA, `wgmma`, Tensor Cores (FP8/FP4) | Sections 2.8-2.10, 5.5, 5.9 (as target back-ends, never hard-wired) |
| AMD / Intel / others | rocBLAS, MIOpen, RCCL, MFMA; oneDNN, oneMKL, XMX/DPAS, AMX; Apple MPS/ANE; TPU/XLA; Qualcomm Hexagon | Section 2.8 + [`targets.md`](../vetra/targets.md) |
| C++ / Rust / Java libs | Eigen, xtensor, libtorch, `ndarray`, `candle`, `burn`, `nalgebra`, ND4J/DJL, Tribuo | Section 8.1 parity matrix |
| Auto-tuning / scheduling | TVM/Ansor, Triton, XLA autotuner, Halide schedules | Section 2.8 autotune cache and Section 5.5 fusion; user-written schedules **not provided** (cost-model driven, `@target_tile` hint only) |
| Allocators | PyTorch caching allocator, `cudaMallocAsync`, RMM, `jemalloc` | replaced by `$vmem` slabs + stream-ordered arena (Sections 2.4, 5.8) |

## 8.8 Cross-Links
[`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md) · [`regex-parser-engine.md`](regex-parser-engine.md) · [`memory-safety.md`](memory-safety.md) · [`compilation-engine.md`](compilation-engine.md) · [`execution-engine.md`](execution-engine.md) · [`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) · [`../std/math/std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md) · [`../std/ml-dl/std-dl-library.md`](../std/ml-dl/std-dl-library.md) · [`../vetra/targets.md`](../vetra/targets.md)

---

# 9. KERNEL DESIGN RULES FOR VETRA'S OWN KERNELS (CPU, GPU, STREAMS, REGISTRY, COLLECTIVES, FSDP/MoE, QUANTIZED WEIGHTS, ATTENTION)

- **NOTE (provenance and verification)**: this chapter distils the design knowledge of a saved informal conversation about how PyTorch and TensorFlow execute (Python orchestration over C++/CUDA kernels), re-derived and corrected for Vetra. It specifies **rules for kernels the Vetra engines generate or link**; it does not describe, copy or bind the legacy frameworks' C++/CUDA/Python APIs (Vetra replaces their binding layers with the operator registry of Section 2.5, Section 9.5). What was **executed**: the x86-64 kernels of [`../vetra/x86_64/5-std-math-mldl-advmath.md`](../vetra/x86_64/5-std-math-mldl-advmath.md) Sections 5.12 and 5.13 (AVX-512 and AVX2 blocked GEMM micro-kernels, INT8 VNNI dot with dequantization, INT4 unpack and magic-number dequantization) against scalar references on an AVX-512 + VNNI host; a Python model of the ring all-reduce (step and byte counts) and of binary16 arithmetic. **Not run on the host** (no GPU, no AMD/ARM/AMX device, no cluster): everything about PTX/GCN, NCCL/RCCL, IBGDA, Hopper/Blackwell, AMX/NEON/SVE; those statements are checked against the PTX ISA, CDNA3 ISA, NCCL documentation and Arm/Intel manuals from memory of the published facts and are labelled; PTX validity is **unchecked** (no `ptxas`). Instruction-level material lives in [`../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) Sections 1.8-1.13.
- **NOTE (errors)**: this chapter defines **no new error codes**. Failures reuse `TensorEngineError` (`E9010..E9025`, Section 6.1: `ERR_TENSOR_KERNEL_UNAVAILABLE`, `ERR_TENSOR_STREAM_INVALID`, `ERR_TENSOR_GRAPH_CAPTURE_INVALID`, `ERR_TENSOR_COLLECTIVE_MISMATCH`, `ERR_TENSOR_PRECISION_POLICY`, `ERR_TENSOR_FALLBACK_FAILED`, `E9007`) and `DlDistError` (`E6200..E6225`, [`std-dl-distributed-compiler-deploy-library.md`](../std/ml-dl/std-dl-distributed-compiler-deploy-library.md) Section 0.3).

## 9.1 Execution-Taxonomy Correction (`SISE` / `SIME` / `MISE` / `MIME` versus Flynn and SIMT)

The informal source equated the four Vetra models with Flynn's SISD/SIMD/MISD/MIMD and put **systolic arrays and Tensor Cores under `MISE`**. That is wrong for Vetra and for hardware:

| Hardware mechanism | Vetra model | Why |
| :--- | :--- | :--- |
| scalar core, interpreter dispatch, shape checks | `SISE` ([`execution-engine.md`](execution-engine.md) Section 3.1) | one instruction stream, one datum |
| AVX2/AVX-512/NEON/SVE lanes; GPU warp (32) / wavefront (64) with execution masks; SIMT divergence = predication | `SIME` (Section 3.2; divergence rule `W_SIME_DIVERGENT`) | one instruction, many data lanes |
| matrix units: AMX tiles, `mma.sync`, `wgmma`/`tcgen05`, MFMA, XMX `dpas`, TPU MXU, SME `za` tiles | **`SIME`-class tile operations** (a tile instruction is a wider data-parallel operation); the *planner* sees them as `M`-class kernels (Section 2.5) | a systolic array applies the *same* operation to many data; it is not multiple different instruction streams on one datum |
| redundant lockstep streams with a voter (`DMR`/`TMR`) | `MISE` (Section 3.3, `intr(0xFA)`) | multiple instruction streams on a single critical datum; true MISD exists only as fault-tolerant redundancy |
| thread pools, SM/CU partitions, DataLoader workers, multi-GPU ranks | `MIME` (Section 3.4) | independent streams on separate data partitions |

Rule: a kernel is classified by the **innermost** construct that varies the instruction (`SIME` for a vectorised or tiled loop body) and by the **outermost** one that varies the partition (`MIME` for the thread/SM/rank grid). A kernel never changes class because a matrix unit is used.

## 9.2 CPU Kernel Design: Three Tiers, Blocking, Grain Size and False Sharing

Tier structure of every Vetra CPU kernel: **`MIME` partition** (whole tiles per worker) -> **`SIME` vector body** (ISA-width lanes, masked tail) -> no scalar tail loop (the tail uses the same vector instruction with a mask or an overlapped final vector, so the tail is bit-identical to the body).

| Rule | Specification | Evidence |
| :--- | :--- | :--- |
| Grain size | a parallel region is entered only when `N >= 2 * min_chunk_elems`; `workers = min(ceil(N / min_chunk_elems), pool)`; `min_chunk_elems` defaults to `16384` (`ParOptions`, [`std-simd-library.md`](../std/systems/std-simd-library.md) Section 11.3). ATen's `GRAIN_SIZE = 32768` counts **iterations/elements, not bytes** (the informal source said "bytes/elements") | thread start and barrier cost exceeds the arithmetic below a few tens of thousands of float operations |
| False sharing | per-worker output ranges start and end on 64-byte lines **and** the output base is 64-byte aligned (rounding `chunk` to 16 floats is insufficient with an unaligned base; the source's kernel allocated 64-byte aligned buffers but never stated the base requirement); per-worker scalars (partial sums, counters) live in separate 64-byte (128 on Apple/POWER) slots | adjacent-line writes by two cores serialise through the coherence protocol |
| Determinism | each output element (or `C` tile) has exactly one owner; the reduction order inside the owner is fixed (`K` ascending, `KC` panels ascending); the worker count never enters the summation order | measured: 1 thread and 6 threads give **bit-identical** `C` (executed kernels, x86-64 table Section 5.12) |
| NaN / signed zero | the vector body and the tail must give identical bits. Measured on this host: scalar `val > 0 ? val : 0` maps `NaN -> 0` and `-0 -> +0`, while `_mm256_max_ps(0, v)` (`vmaxps`) returns the **second** operand when either input is `NaN` (`NaN -> NaN`) and `max(0, -0) = -0`: the informal kernel's SIMD body and scalar tail disagree on both. Vetra fixes the contract once for `relu` (see PENDING R5-KERN-02) and generates body and tail from the same instruction sequence | executed check, Section 5.12 of the x86-64 table |
| Blocking (GEMM) | five-loop structure: `N` in `NC`, `K` in `KC` (panel of `B` packed into `$tier0_cache`-resident `KC x NC`), `M` in `MC` (panel of `A` packed), then the **micro-kernel** `MR x NR` held entirely in vector registers: AVX-512 `8 x 32` (16 accumulator zmm + 2 `B` + 2 broadcast), AVX2+FMA `6 x 16` (12 accumulators + 2 `B` + 2 broadcast of 16 ymm). Packed `A` is `[k][MR]`, packed `B` is `[k][NR]` so the micro-kernel streams both with unit stride; partial tiles run through a zero-padded scratch tile. Default `KC = 256` | `8x32` micro-kernel measured at `110` GFLOP/s on one core of the (shared, VPS) host with panels resident in cache (informational) |
| Accumulation contract | per element: `acc = fma(a_k, b_k, acc)` in ascending `k` from `+0.0`, then **one** add into `C`; `KC` panels add into `C` in order. The reference `fmaf` loop with the same order is bit-exact for both ISAs and for any thread count; against a binary64 reference the error is bounded by `(K + 2) * eps_f32 * sum(|a_k b_k|)` (measured worst ratio `0.18`, bound `1`) | executed, Section 5.12 |
| Alignment and tails | loads use unaligned forms (`vmovups`); alignment is a performance property, never a correctness one; masked tails (`k` mask registers on AVX-512, `vmaskmov`/overlapped final vector on AVX2, predicate `whilelt` on SVE) never read past the buffer | Section 5.13 uses `{k1}{z}` masked loads (fault suppression) |
| NUMA / affinity | workers are bound per `MIME` handle ([`execution-engine.md`](execution-engine.md) Section 3.4); first-touch of output tiles by the owner | |
| Inter-op vs intra-op | one pool per class: intra-op chunks of one kernel, inter-op independent graph branches (Section 5.5); the two pools never nest (no oversubscription: a chunk may not launch another parallel region, it runs serially) | |
| Matrix units | AMX/SME/Apple AMX micro-kernels replace the vector micro-kernel; the surrounding blocking is unchanged; tile instructions need OS permission first (Linux `arch_prctl(ARCH_REQ_XCOMP_PERM)`, snippet 10 of the x86-64 table). One `tdpbf16ps` on `16x32` BF16 operands is `16*16*32 = 8192` MACs = **16384 FLOPs** (the source called 8192 "FLOPs") | arithmetic re-derived |

## 9.3 GPU Tiled Kernel Structure

| Concept | Rule |
| :--- | :--- |
| Hierarchy | thread -> `SIME` lane; warp (32) / wavefront (64) = one `SIME` unit with execution masks; CTA/workgroup = the `$tier0_cache` sharing scope (shared memory / LDS) and the barrier scope; grid = the `MIME` partition. A cluster (Hopper+) adds distributed shared memory between CTAs |
| Coalescing | a warp request is served as 32-byte **sectors**: 32 lanes reading 32 consecutive 4-byte words touch four sectors (one 128-byte line); the informal source's "one 128-byte DRAM transaction" is the line view, not the DRAM burst |
| Arithmetic intensity | naive FP32 `C = A B`: `2` FLOPs per `8` bytes of operand loads = `0.25` FLOP/B (matches the source). `T x T` shared-memory tiling loads `2T^2` words per `2T^3` FLOPs: `AI = T/4` FLOP/B (`T = 16` gives `4`, `T = 128` gives `32`); register blocking multiplies it again, which is why production tiles are `128 x 128 x 32`-class with `2-4` stages (Section 2.8) |
| Tile loop | load tile (coalesced, bounds-guarded or zero-filled), barrier, compute from shared memory/registers, barrier before the next overwrite; with async copy (`cp.async`/TMA) the barrier is replaced by stage-ring `mbarrier`s so load of tile `k+S-1` overlaps compute of tile `k` |
| Bank conflicts | pad or swizzle ([GPU architecture](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) Section 1.7) |
| Warp specialization (Hopper+) | one producer warpgroup issues bulk-tensor copies into a stage ring, consumer warpgroups issue `wgmma`; registers are rebalanced with `setmaxnreg` (values are multiples of 8 in `24..256`, and the per-CTA sum must fit the 64 Ki-register file) |
| Epilogue | bias/activation/residual/cast fused before the single global store (Section 2.8) |
| Validity | kernel text is generated by `compiler/backends/gpu_ptx_spirv` and the GCN emitter, never typed; the informal PTX for the tiled kernel used undefined registers (`%rd_global_A`) and is not valid PTX |

## 9.4 Asynchronous Stream/Graph Execution, Caching Allocator and Launch Path

| Legacy concept | Vetra mapping | Rule |
| :--- | :--- | :--- |
| Non-blocking enqueue on a stream | `ASYNC` launch returning `$handle[T]` (Section 7.1); `$p0/$p1/$p2` -> high/normal/low priority streams (Section 5.7) | the caller never waits; a host read of a device value is `AsyncScalarFuture` (Section 5.6) |
| Multi-stream H2D / compute / collective overlap | copy stream, compute stream, collective stream per device, joined by events only where data dependencies exist | the overlap contract is the event graph (Section 5.7), acyclic by construction |
| Caching allocator | `$vmem` slab + per-stream stream-ordered arena (Section 5.8) | a pointer freed on stream A may be reused **on A at once** (ordered after the last use) but on stream B only after A's last-use event completed; the legacy `record_stream` hazard (using a tensor on a side stream without telling the allocator) is excluded by construction, a violation is `ERR_TENSOR_STREAM_INVALID`. `cudaMalloc` is not "synchronise the whole GPU" in every driver, but it may serialise against in-flight work and is never on the hot path |
| CUDA Graph / graph replay | graph capture and replay (Section 5.5): fixed addresses (pool-allocated), no host sync, no unbounded outputs | violation: `ERR_TENSOR_GRAPH_CAPTURE_INVALID`; replay removes per-launch host cost |
| Cross-stream dependency counters | **timeline semantics: the counter value waited on is monotonically increasing** (`wait until counter >= n`), `n` = submission index of the producer, never a layer index. The informal FSDP backward code released `layer_idx` while backward visits layers in *decreasing* order, so `>=` waits could never fire again | state-machine rule used in Section 9.7; counter type is PENDING R5-KERN-03 |
| Launch path | documented driver APIs only (`cuLaunchKernel`, `cuStreamWaitEvent`, `hipLaunchKernel`, AQL packet + doorbell, Level Zero command list) through `$extern`; the byte layout of NVIDIA push buffers, "launch method packets" and `NV_FIFO_*` constants given in the source are undocumented and **not specified** | [GPU architecture](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) Section 6.8 |

## 9.5 Custom-Operator Registration and Binding Model (Replacing `TORCH_LIBRARY` and `REGISTER_KERNEL_BUILDER`)

The legacy frameworks need a binding layer because Python and the C++ runtime are separate worlds: PyTorch registers a *schema* once (`TORCH_LIBRARY`) and one implementation per dispatch key (`TORCH_LIBRARY_IMPL`: CPU, CUDA, Autograd, ...); TensorFlow registers an op definition plus one `OpKernel` per device and dtype (`REGISTER_KERNEL_BUILDER`) with `Functor<Device, T>` specialisations. Vetra has one language and one registry, so the binding is a registry row, not glue code:

| Legacy element | Vetra element |
| :--- | :--- |
| schema string `custom_gemm(Tensor A, Tensor B) -> Tensor` | the registry entry's typed signature (shape/dtype rule, fusion class, autograd, determinism, exec class: Section 2.5) |
| per-device kernel (`CPU`, `CUDA`) | one **kernel variant** per `(dtype pair, layout, target feature gate)`: `x86-64-v3` (AVX2+FMA), `x86-64-v4` (AVX-512), `aarch64-sve`, `sm_80`, `sm_90a`, `gfx942`, ...; selected by the feature gate of the active target ([`targets.md`](../vetra/targets.md)) and the autotune cache (Section 2.8) |
| fetch current stream / eigen device from the context | the launch descriptor carries the stream/worker-pool of the `$pl` stage that runs the node; a kernel body never fetches ambient state |
| `TORCH_CHECK` / `OP_REQUIRES_OK` | `Result[T, TensorFailure]` with `E9001`/`E9002`/`E9012` |
| autograd registration | declared `vjp` (Section 5.10); a variant without a VJP under `requires_grad` is `ERR_TENSOR_AUTOGRAD_NO_VJP` |
| dispatcher fallthrough | ordered fallback chain `vendor-library variant -> generated variant -> portable CPU variant`; exhausting it is `ERR_TENSOR_KERNEL_UNAVAILABLE`; a device failure at run time falls back per Section 7.6 |

```vetra
# Registering one operator with two kernel variants. `custom_op`'s attribute arguments are PENDING CONVENTION R5-KERN-01.
@custom_op(name = "custom_gemm", fusion = "M", vjp = custom_gemm_vjp)
$fn:"custom_gemm"(Tensor[float32] a, Tensor[float32] b) -> Result[Tensor[float32], TensorFailure] {
    validate_matmul_shapes(&a, &b)?;
    $ret dispatch_kernel("custom_gemm", &a, &b);
}
```

> **PENDING CONVENTION (R5-KERN-01)**: the attribute arguments of `@custom_op` (`name`, `fusion`, `vjp`) and a variant-selection attribute for kernel bodies (`@kernel_variant(target = "x86-64-v4")`, `@grain(...)`) are proposed here (extending R2-B1-11); `dispatch_kernel` is a registry primitive of `$std::runtime::tensor`, like `submit_gemm_async` in Section 7.8. Neither is defined in `docs/conventions/`.

## 9.6 Collectives Design: Correct Cost Formulas

Notation: `N` ranks, `S` bytes per rank (all-reduce) or the full gathered size (all-gather/reduce-scatter), `alpha` per-step latency, `1/beta` per-link bandwidth per direction. All formulas below were checked (the ring by a step-by-step simulation for `N = 2, 3, 4, 8` with integer payloads: result equals the elementwise sum on every rank; steps `2, 4, 6, 14`; bytes sent per rank `2(N-1)/N * S` exactly).

| Collective / algorithm | Steps | Bytes per rank on the wire | Time `T` |
| :--- | :---: | :--- | :--- |
| Ring reduce-scatter | `N-1` | `(N-1)/N * S` | `(N-1) alpha + (N-1)/N * S beta` |
| Ring all-gather | `N-1` | `(N-1)/N * S` | same |
| Ring all-reduce (= reduce-scatter + all-gather) | `2(N-1)` | `2(N-1)/N * S` (`< 2S`, independent of `N` as `N` grows) | `2(N-1) alpha + 2(N-1)/N * S beta` |
| Double binary tree all-reduce (each tree carries half of `S`; a node is interior in one tree and a leaf in the other) | `~2 ceil(log2 N)` hops pipelined | per node `~2S` summed over both trees, bandwidth term comparable to the ring | `~2 ceil(log2 N) alpha + 2 S beta` (pipeline fill neglected); wins when `N alpha` dominates |
| Recursive halving + doubling (power of two) | `2 log2 N` | `2(N-1)/N * S` | `2 log2 N alpha + 2(N-1)/N * S beta` |
| All-to-all (pairwise exchange) | `N-1` | `(N-1)/N * S` each way | `(N-1) alpha + (N-1)/N * S beta`; with a hierarchical (intra-node then rail-aligned inter-node) schedule the inter-node message count drops from `N-1` to `nodes-1` |
| Broadcast / reduce (pipelined chain or tree) | chain `N-1+chunks`, tree `log2 N + chunks` | `S` | `~ (log2 N) alpha + S beta` (large `S`) |

Corrections to the informal source: (1) a ring all-reduce has `2(N-1)` steps of `S/N` bytes each, not `N` steps; (2) "GPU 0 becomes an `O(N)` bottleneck" is true of gather-to-root (`(N-1) S` through one link), not of the tree; (3) NCCL's *actual* algorithm/protocol choice comes from its own latency/bandwidth tables measured per topology, so closed formulas are planning aids, not predictions; (4) the double-tree claim "even chunks/odd chunks" is a simplification: each tree handles half of the data and the two trees are built so that interior nodes of one are leaves of the other (the construction of Sanders et al.).

| Wire protocol (NCCL) | Mechanism | Overhead | Use |
| :--- | :--- | :--- | :--- |
| Simple | bulk chunk copy (default slice `512 KiB` of a `4 MiB` ring buffer split into 8 steps), then a fence and a tail/head counter update | fence cost per step; full link bandwidth | large messages |
| LL (low latency) | every 8-byte word = 4 data bytes + 4-byte flag; receiver polls flags, no fence | 50 % of bandwidth is flags | small messages, any transport |
| LL128 | per 128-byte line `120` data bytes + one `8`-byte flag (93.75 %); relies on the fabric delivering a 128-byte store atomically in order (NVLink; **not** PCIe or network) | 6.25 % | medium messages over NVLink |

The per-lane flag layout and the latencies (`~1.2`, `~1.5`, `~6 us`) stated in the source are not documented by NCCL; real LL128 assigns 16-byte pieces to 8 lanes per line with the flag in the last 8 bytes of the line. Specify only the byte accounting above.

**Intra-node CPU shared-memory ring (design rule, corrected)**: each directed neighbour link has a data mailbox plus **two separate 64-byte-aligned counters in different cache lines**: `seq` (written only by the producer after the data, with release semantics) and `ack` (written only by the consumer after reading the data). The producer may overwrite the mailbox only when `ack >= its previous seq`. The informal assembly reused the single incoming flag as the acknowledgement (`lock add [flag], 1` equals the next expected sequence number, so a stale acknowledgement is indistinguishable from the next message) and had no producer back-pressure. Also: Gloo has **no** shared-memory transport (it has `tcp`, `uv`, `ibverbs`); intra-node shared-memory rings are an MPI/oneCCL technique. Waiting uses `pause` (x86) / `sevl; wfe; ldaxr` (AArch64) in a bounded spin, then parking on a futex-class primitive ([`std-sync-library.md`](../std/core/std-sync-library.md)).

## 9.7 FSDP / ZeRO-3 as a Stream-Overlapped Pipeline (Design and State Machine)

Per-rank memory: `(P_bytes + G_bytes + O_bytes)/N + max over units (unsharded parameters + activations)`; for Adam with BF16 parameters and gradients and FP32 master weights and moments the persistent state is `16` bytes per parameter (`2 + 2 + 4 + 4 + 4`), so a 70 B-parameter model needs `1.12 TB` unsharded and `1.12 TB / N` sharded. Communication volume: DDP all-reduce moves `2(N-1)/N * 2P` bytes (BF16 gradients), FSDP moves all-gather (forward) + all-gather (backward) + reduce-scatter = `3(N-1)/N * 2P`, i.e. `1.5x` DDP, in exchange for `N`-fold state memory.

| Stream | Work | Waits for (timeline counters) |
| :--- | :--- | :--- |
| compute | forward/backward GEMMs of unit `u` | `ag_done >= seq(u)` (parameters of `u` gathered) |
| all-gather | gather of unit `u+1` (forward) or `u-1` (backward) into a *free* unsharded buffer | `buf_free >= seq` (the unit that used that buffer finished compute) |
| reduce-scatter | gradient shards of unit `u` | `grad_ready >= seq(u)` |

State machine of one wrapped unit (names are the states; each transition is raised by an event or a counter wait, never by a host `synchronize`): `Sharded -> Gathering (all-gather issued) -> Gathered (ag_done) -> Computing -> Resharded (buffer released, buf_free advanced)`; backward adds `Computing -> GradReady -> ReduceScattering -> Sharded`. Rules: (1) counters are monotonic submission indices (Section 9.4), (2) at most `limit_all_gathers = 2` unsharded buffers are live (double buffering; `BACKWARD_PRE` prefetches before the current unit's gradient GEMM and raises the peak), (3) the unsharded buffer returns to the `$vmem` stream-ordered arena by event, with no `free`/`malloc` per layer, (4) if SM-side collectives and GEMM contend, communication kernels are limited to a small SM set (`TORCH_NCCL_HIGH_PRIORITY`-class stream priority; partitioned SM contexts are a vendor feature whose partition sizes are device-specific: the source's `124 + 8` split is not guaranteed valid), (5) `.cs`/evict-first cache hints on the gather path are a tuning hint, not a correctness rule. Existing definitions: `FullyShardedDataParallel`, `Fsdp2Options`, lifecycle and prefetch in [`std-dl-distributed-compiler-deploy-library.md`](../std/ml-dl/std-dl-distributed-compiler-deploy-library.md) Section 1.4; mismatched issue order is `ERR_DLDIST_COLLECTIVE_MISMATCH`; peer loss `ERR_DLDIST_RANK_FAILURE`; allocator exhaustion `E9007`.

```vetra
# FSDP unit pipeline as a $pl: three stages joined by latches, each stage on its own stream lane.
$pl: ($name <- "fsdp_unit_pipeline"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 3) {
    $stage: "GATHER"  <- $routine:"all_gather_next_unit"()     |> $latch[GATHER_COMPUTE];
    $stage: "COMPUTE" <- $routine:"unit_forward_backward"()    |> $latch[COMPUTE_SCATTER];
    $stage: "SCATTER" <- $routine:"reduce_scatter_unit_grads"() |> $latch[SCATTER_DONE];
}
```

## 9.8 Mixture-of-Experts Dispatch and Combine as a Pipeline

| Phase | Work | Design rules |
| :--- | :--- | :--- |
| Route | top-`k` expert ids and weights per token (DeepSeek-V3-class: `256` routed experts, `k = 8`, hidden `7168`) | routing weights in `float32`; ties broken by lowest expert id (deterministic) |
| Count exchange | `all_to_all` of per-destination token counts so receivers can size buffers | the only shape-dependent step; a size mismatch is `ERR_DLDIST_COLLECTIVE_MISMATCH` |
| Dispatch | pack tokens per destination (FP8 `E4M3` payload `7168` bytes + `56` `float32` scales for `128`-element blocks, plus index and weight metadata), hierarchical forwarding: inter-node hop on the same rail index, then intra-node fan-out over the fast fabric | one inter-node message set per node pair instead of per rank pair (see all-to-all row, Section 9.6) |
| Expert compute | grouped GEMM (Section 2.8) over the received, expert-sorted tokens | ragged batches via pointer arrays |
| Combine | reverse path; the weighted top-`k` sum is **accumulated in `float32`** and rounded once to the output dtype | the informal PTX used `fma.rn.bf16x2` accumulation (BF16 accumulators lose precision) while its comment claimed FP32 unpacking: Vetra mandates FP32 accumulation |
| Overlap | dispatch/combine on the collective stream overlapping shared-expert and attention compute; micro-batch double buffering | limited SM count for network-forwarding warps (an implementation choice of the DeepEP library, e.g. `~24` SMs in throughput mode) |

GPU-initiated RDMA (IBGDA: GPU threads build NIC work requests and ring the doorbell) is a transport option behind the collective stream; details, the corrected WQE layout and the ordering rule are in [GPU architecture](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) Section 1.10. Overflow policy (capacity factor, drop versus reroute) is PENDING R5-KERN-04.

## 9.9 Quantized Weights: Formats and In-Register Dequantization Rules

Format facts (bits per weight, block geometry) are in [`std-quantization-compression-library.md`](../std/ml-dl/std-quantization-compression-library.md) Section 1.2; this section fixes how kernels consume them.

| Rule | Specification |
| :--- | :--- |
| Memory-bound decode | at `M <= 16` the GEMM is weight-bandwidth bound; 4-bit weights cut traffic 4x versus FP16, so dequantization must cost less than the bytes it saves: convert **in registers** between the load and the MMA/FMA, never through global memory |
| Layout vs. kernel | the packing order (which nibble holds which weight) is part of the format: GGUF `Q4_0` puts weights `0..15` in low nibbles and `16..31` in high nibbles of 16 bytes; GPTQ/AWQ pack 8 weights per `int32`; Marlin-class kernels *permute offline* so a bitwise unpack yields tensor-core fragment order. A kernel declares the layout it expects; a mismatch is a load-time `ERR_TENSOR_KERNEL_UNAVAILABLE` (tag names PENDING R5-KERN-05) |
| Magic-number unpack (valid for 4-bit values) | in IEEE binary16 `0x6400` is `1024`, and the 10-bit mantissa's last place is `1`, so `0x6400 | q` is exactly `1024 + q` for `0 <= q < 1024`; subtracting `1032` (`0xE408` as a half) gives `q - 8` exactly. The operation is a 3-input bitwise `(x & 0x000F000F) | 0x64006400` (PTX `lop3` LUT `0xEA`; x86 `vpternlogd` imm `0xEA`; both executed or derived), then one `sub.f16x2`/`vsubps` and one scale multiply: two nibbles per 32-bit lane per bitwise operation (**the source said "3 instructions" in total and "2 clock cycles"; the count per output pair is one shift (except the first pair), one `lop3`, one subtract, one multiply**). Shifting pairs `0/4/8/12` yields lane pairs `(w0, w4)`, `(w1, w5)`, `(w2, w6)`, `(w3, w7)`: verified exhaustively for all nibble values at all positions and 2 M random words (x86 executed) |
| Shift-free high nibble (Marlin technique) | `(x & 0x00F000F0) | 0x64006400` equals `1024 + 16 q`, exact in binary16 (spacing `1` in `[1024, 2048)`); then `fma(x, 1/16, -72)` (half constants `0x2C00`, `0xD480`) gives `q - 8` exactly (verified in a binary16 model for all 16 values) |
| Scale and zero point | `w = (q - z) * s`: for symmetric 4-bit `z = 8`; the product `(q - z) * s` in binary16 rounds once (error `<= 0.5 ulp_f16`), so accumulate the MMA in `float32` and keep per-group scales in `float16`/`bfloat16`; asymmetric: apply `z` before the scale as above |
| INT8 activations x INT8 weights | exact integer accumulation: `u8 x s8` with `VPDPBUSD` (AVX512_VNNI), `s8 x s8` with `VPDPBSSD` (AVX-VNNI-INT8, not assumed), AMX `TDPBSSD`. Zero-point correction: `sum(a w) = sum((a_u8 - z) w) + z sum(w)`, i.e. `dot - z * wsum`, `wsum` accumulated with the same instruction against a vector of ones (executed, bit-exact) |
| AVX2 fallback hazard | `vpmaddubsw` (u8 x s8 pairs summed into **saturating** int16) saturates: `255*127 + 255*127 = 64770` becomes `32767` (measured). An AVX2 INT8 path is bit-exact only if activations are restricted to 7 bits or the pair sum is proven `< 32768`; otherwise widen with `vpmovzxbw`/`vpmaddwd` or select the VNNI path |
| FP4 / NF4 / FP8 | table lookup (`vpshufb`/`tbl`/`prmt`) for 16-entry code books; FP8 and `E2M1` with block scales (Section 2.4 of the quantization library); no x86-64 hardware FP8/FP4 is assumed |
| Offline cost | permutation and group-scale packing happen once at model load (`QuantLifecycleFSM`); runtime kernels never reshuffle |

## 9.10 Attention Kernel Scheduling Notes (Hopper-Class)

| Topic | Rule / corrected fact |
| :--- | :--- |
| Why overlap | tensor-core throughput on H100 SXM is `989` TFLOPS (dense FP16/BF16) while special-function (`ex2`) throughput is only about `3.9` TFLOPS: roughly **250x** lower (the source said 64x). A softmax over the score tile therefore leaves the tensor cores idle unless it is overlapped |
| Two overlap mechanisms | (1) *ping-pong*: two consumer warpgroups alternate roles with named barriers so one runs the `wgmma` for its tile while the other runs softmax; (2) *intra-warpgroup pipelining*: issue the asynchronous `S = Q K^T` for tile `j+1` before the softmax of tile `j`. `wgmma.wait_group 0` immediately after issue (as in the informal code) forfeits both: the wait depth must be `>= 1` while softmax runs |
| Online softmax | maintain per-row `m` (running max) and `l` (running sum); `alpha = 2^((m_old - m_new) * c)`, `O *= alpha`, `l = l * alpha + sum(p)`, `p = 2^((s - m_new) * c)` with `c = scale * log2(e)` **folded once** so each element costs one FMA plus one `ex2.approx` (the informal code declared `log2e` but never multiplied by `1/sqrt(d)`). Initialise `m = -inf`; a fully masked row yields `l = 0` and must produce `0`, not `NaN` (Section 2.7) |
| Layout | `P` can feed the second `wgmma` as the register `A` operand (accumulator fragments convert to the `A` fragment layout) while `V` stays in shared memory; accumulator registers for a `64 x N` `f32` tile: `N/2` per thread (`64 x 64`: 32, not 16 as in the informal code, which also listed the same registers twice in one operand list) |
| Register budget | `setmaxnreg` values are multiples of 8 in `24..256`; with a producer warpgroup and two consumers the usual pairs satisfy `128*p + 256*c <= 65536` (e.g. `24`/`240`: `64512`); the source's `40`/`232` also fits (`64512`) but is not canonical |
| Efficiency | FlashAttention-2 reaches about 35 % of H100 peak and FlashAttention-3 about 75 % (published); treat as reference points, not guarantees |
| Row reductions | the four threads that hold one row of the `wgmma` accumulator layout reduce with two `shfl.sync.bfly` steps (xor 2, xor 1) |

## 9.11 Ledger of Source Defects Corrected in This Chapter

| Defect in the informal source | Correction |
| :--- | :--- |
| `MISE` = systolic arrays / Tensor Cores | `MISE` is redundant lockstep voting; matrix units are `SIME`-class tiles (Section 9.1) |
| `CUtensorMap` called 64 bytes | 128 bytes, 64-byte aligned |
| `wgmma` scale-d written as the literal `1`/`0` | scale-d is a **predicate** operand; the five trailing operands are `scale-d, imm-scale-a, imm-scale-b, imm-trans-a, imm-trans-b` |
| `wgmma` accumulator lists of 16 registers for `m64n64`, duplicated registers | `N/2` = 32 distinct registers |
| `fence.proxy.async` after the TMA wait | required when *generic-proxy* writes are read by the async proxy (`wgmma`/TMA), not for TMA-written data observed through the `mbarrier` |
| Ring all-reduce cost / steps garbled | `2(N-1)` steps, `2(N-1)/N * S` bytes per rank (Section 9.6) |
| Gloo "shm transport" and single-flag acknowledgement | Gloo has none; ack needs its own counter (Section 9.6) |
| DDP reducer "whoever hits zero launches" | buckets are launched in a fixed index order on every rank (the collective sequencer detects divergence: `ERR_DLDIST_COLLECTIVE_MISMATCH`) |
| `ld.global.nc` on data the same kernel writes | `.nc` requires read-only data for the kernel's lifetime; use a normal or `ld.relaxed` load |
| `vote.sync` with a partial mask executed by all lanes | all lanes named in `membermask` must execute it; flag-lane voting needs a mask matching the executing lanes |
| register+register PTX addressing `[%rd + %rd]` | PTX addresses are `[reg]`, `[reg+imm]`, `[var+imm]` only |
| AMD `glc slc` bits on `gfx942`, 64-bit literal in `s_and_b64` | `sc0 sc1 nt`; no 64-bit literals in SALU operands (materialise in an SGPR pair) |
| 32-byte mlx5 WQE | RDMA write WQE = control `16` + remote-address `16` + data segment `16` = `48` bytes in a 64-byte block (GPU architecture Section 1.10) |
| FSDP semaphores release the layer index in decreasing order | monotonic submission counters (Section 9.4) |
| combine accumulates in BF16 | FP32 accumulation (Section 9.8) |
| special-function throughput "64x" lower | about `250x` (Section 9.10) |
| AMX "8192 FLOPs" | 8192 MACs = 16384 FLOPs |
| Marlin "3 instructions" | see Section 9.9 |
| NCCL IBGDA "since 2.21", Green-Context `124 + 8` SM split, push-buffer constants | not established; not specified |

## 9.12 Pending Conventions of This Chapter

| Id | What is undefined | Proposed |
| :--- | :--- | :--- |
| `R5-KERN-01` | attribute arguments of `@custom_op`, `@kernel_variant`, `@grain` | Section 9.5 |
| `R5-KERN-02` | `relu` semantics for `NaN` and `-0` across vector body and tail | `relu(NaN) = NaN` (propagate) and `relu(-0) = +0`, body and tail generated from the same sequence. On x86 `vmaxps` returns its *second* operand for `NaN` and for a zero pair, so `vmaxps(zero, x)` propagates `NaN` but keeps `-0`, and `vmaxps(x, zero)` gives the scalar loop's `NaN -> 0`; the proposed sequence is `vmaxps(zero, x)` followed by `x + (+0.0)`, which maps `-0 -> +0` and leaves `NaN` and positives unchanged |
| `R5-KERN-03` | the type of a cross-stream monotonic counter (timeline semaphore) | `$event_counter` with `signal(n)` / `wait_ge(n)` |
| `R5-KERN-04` | MoE capacity factor and overflow (drop / reroute) policy and its error | reuse `ERR_DLDIST_COLLECTIVE_MISMATCH` only for shape divergence; overflow policy needs its own enum entry (not allocated here) |
| `R5-KERN-05` | `QuantDType` layout tags for offline-permuted (Marlin-class) packed weights | extend `QuantDType` labels (Section 1.1 of the quantization library) |
| `R5-KERN-06` | per-target exposure of collective wire protocol selection (`Simple`/`LL`/`LL128`) | planner-chosen, override only through `VETRA_COLL_ALGO`-class settings |


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Tensor ops are scheduler work-item kinds: each op carries a class tag and a shape hint; large matmul/attention/convolution are placed on accelerator tensor paths (tile shapes in doc 30 Section 6), small ops fuse onto CPU SIMD, AMX or SME. Tensors are `$vmem` extents plus strided view records (reshape is copy free). Placement, residency and fusion rules: doc 32 Sections 2, 4, 7; memory states and zero-copy views: doc 31 Sections 2 and 6.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
