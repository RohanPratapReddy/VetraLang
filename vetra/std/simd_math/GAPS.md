# simd_math: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| reference kernels, all nine parts | done | equal the independent model (tests/stdlib/simd_math/oracle.expect) |
| simd kernels, all nine parts | done | convert, verify, lower and run on x86_64 through the compiler chain; the run equals the oracle (run.sh) |
| native compile of the simd parts | blocked | the bootstrap compiler does not know the simd surface; the chain (vdk_pipeline_build.sh) is the build path |
| float kernels (`float32x4`, `float64x2`: fma chains, float matmul tiles, complex matrices) | open | the surface and the lowering run float lanes (tests/stdlib/simd_math/float_main.vtra); no kernels written yet |
| widening and carry kernels (64 bit modular multiply with `simd_mul_wide_*`, multiword add with `simd_addc_*`) | open | intrinsics exist and run (ops_main.vtra); no kernels written yet |
| gather and scatter kernels (sparse matrices, table lookups, permutations) | open | `simd_gather`, `simd_scatter` exist and run |
| other lane counts and element widths (int32x8, uint8x16 for GF(2^8) tables) | open | the front end accepts them; kernels are four lane int64 and uint64 only |
| scalar `rotl` and `clz` in the VBF table | blocked | `simd_rotl` and `simd_clz` expand per lane over them |
