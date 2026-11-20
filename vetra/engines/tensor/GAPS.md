# tensor engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/tensor/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 6.1 errors E9001..E9007, E9010..E9025 | done | constants plus local not-implemented 9059 |
| 2.2 shape algebra | subset | matmul, tensor product, dot, eigen squareness, diagconv, reduction, contiguity (deep_learning broadcast and strides reused) |
| 4.1 einsum grammar | subset | parse, implicit output, label size rule, chain of three order choice; no scheduler over many operands, no lowering |
| 2.3 dtype promotion and casts | subset | deep_learning dtype ids; f16 bf16 fp8 casts and float64 kernels exist in deep_learning; no complex |
| 2.8 GEMM selection and kernels | subset | ten_gemm_algo, arithmetic intensity; int64, float32, float64 and bf16 reference loops (no tiling, no GPU) |
| 2.11 RNG | subset | Philox4x32-10 block (known answer checked), dropout compare, Box-Muller normal pair (floats.vtra) |
| 2.4 layouts and strides beyond contiguity, 2.6 sparse, 2.9 conv, 2.10 attention, 5 graph capture, fusion, streams, memory scheduler, collectives, `$stmac` | blocked | stubs answer ERR_TENSOR_NOT_IMPLEMENTED (floats, GPU, async missing) |

Float kernels built (floats.vtra, language level six): matmul f32 f64 bf16, elementwise, reductions, softmax, direct convolution, single head attention, Jacobi eigen (symmetric, n up to 16 values in place), CSR times vector, normal pair. Remaining stubs: `ten_einsum_order`, `ten_einsum_run` (no multi operand scheduler or lowering), graph capture, fusion, streams, events, memory scheduler, defrag, allreduce, autotune, backward hook. Rigorous tests to add: comparison with a reference BLAS for random shapes, non symmetric eigen, conv with channels and groups, attention masks other than causal.
