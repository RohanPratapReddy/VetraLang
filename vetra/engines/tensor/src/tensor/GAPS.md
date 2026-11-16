# tensor engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/tensor/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 6.1 errors E9001..E9007, E9010..E9025 | done | constants plus local not-implemented 9059 |
| 2.2 shape algebra | subset | matmul, tensor product, dot, eigen squareness, diagconv, reduction, contiguity (dl_core broadcast and strides reused) |
| 4.1 einsum grammar | subset | parse, implicit output, label size rule, chain of three order choice; no scheduler over many operands, no lowering |
| 2.3 dtype promotion | subset | dl_core dtype ids; no f64, no fp8, no complex |
| 2.8 GEMM selection | subset | ten_gemm_algo, arithmetic intensity; kernels are the int64 reference loops only |
| 2.11 RNG | subset | Philox4x32-10 block (known answer checked), dropout compare; no normal or categorical (floats) |
| 2.4 layouts and strides beyond contiguity, 2.6 sparse, 2.9 conv, 2.10 attention, 5 graph capture, fusion, streams, memory scheduler, collectives, `$stmac` | blocked | stubs answer ERR_TENSOR_NOT_IMPLEMENTED (floats, GPU, async missing) |
