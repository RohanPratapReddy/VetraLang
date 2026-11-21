# simd_math module: interfaces and conventions

Facade `vpi.vtra`; reference parts `vector matrix tensor modular poly field numtheory decimal fraction`, simd parts `<part>_simd`. Import `$import: $sm::simd_math;` (root `sm` the std folder). Spec: `docs/platform/vdk/18-simd-surface-and-math-kernel-vectorization.md`; tests: `tests/stdlib/simd_math`.

| Rule | Detail |
| :--- | :--- |
| names | prefix `smv_` `smm_` `smt_` `smo_` `smp_` `smf_` `smn_` `smd_` `smq_` per part; `_ref` scalar reference, `_simd` vector form, same arguments and results |
| data | caller owned slices, row major, explicit dimensions; `int64` (vector, matrix, tensor, poly, numtheory, decimal, fraction) and `uint64` (modular, field); no status codes (callers pass valid sizes; moduli below 2^31 for the plain forms, below 2^32 for modular and GF(2^n), nonzero denominators) |
| lanes | four lanes (`int64x4`, `uint64x4`); the tail of `n mod 4` runs the scalar form |
| exactness | results equal the reference bit for bit; arithmetic wraps (`mul.wrap`) as the scalar `*` of the reference does on in-range inputs |
| compile | reference parts compile natively; the simd parts build through `platform/vdk/pipeline/vdk_pipeline_build.sh` (front end, verifier, lowering, x86_64); a native compile of the facade fails on `simd_*` names |

Parts and entries:

- vector: `smv_dot` `smv_axpy` `smv_sum` `smv_max`
- matrix: `smm_mul` (n x k by k x m), `smm_transpose` (4x4 shuffle blocks)
- tensor: `smt_contract` (order three over the last axis), `smt_hadamard`
- modular: `smo_add` `smo_sub` `smo_mul` (`smo_mul_barrett_simd`, `smo_mul_mont_simd`), constants `smo_barrett_const` `smo_mont_inv` `smo_mont_r2`
- poly: `smp_eval_many` (Horner), `smp_mul`, `smp_butterfly`
- field: `smf_gf2n_mul` (n 1 to 32), `smf_clmul_batch`; GF(p) is the modular part
- numtheory: `smn_gcd` `smn_inv` `smn_powmod` (`smn_gcd_lanes` is the four lane gcd)
- decimal: `smd_add` `smd_mul` `smd_rescale` (half away from zero)
- fraction: `smq_normalize` `smq_add` `smq_mul`
