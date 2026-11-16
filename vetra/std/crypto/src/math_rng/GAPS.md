# math_rng: status of every section of std-crypto-math-rng-library.md

Status words as in `std/core/src/hash/GAPS.md`: `done`, `subset`, `blocked-by-rung`, `blocked-by-gate`, `blocked-by-oracle`, `not built`, `informative`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-math-rng-library#1.1 | `CtBigUint[LIMBS]` | subset | limb slice functions: construction, conversion, add, subtract, compare, select, swap, 64 by 64 schoolbook product, reduction, modular add/sub/neg/mul/pow/inverse for primes, variable time divide, bit length, compare; cross-checked with bc. Not built: `widen/narrow` (generics), `square_wide` speed variant, `shl_ct`/`shr_ct`, Karatsuba, `inv_mod_divstep` (Bernstein-Yang for composite odd moduli), `gcd_vartime`, `random_below` is `rng_random_below` |
| std-crypto-math-rng-library#1.2 | Montgomery and Barrett contexts | not built | `ModCtx` and `BarrettCtx` (Montgomery CIOS, precomputed R^2 and n0): the reduction here is shift and subtract (fixed iterations, correct and constant time, slower: about 20k word operations per 256 bit product). The named field `Fp25519` has the fast fold |
| std-crypto-math-rng-library#1.3 | inversion and exponentiation | subset | fixed exponent Fermat inversion (`fe25519_inv`, `bn_mod_inv_prime`), full-bit exponent ladder style `bn_mod_pow` (every bit squares, multiplies and selects). `pow_window`, divstep, CRT exponent not built |
| std-crypto-math-rng-library#1.4 | text helpers | not built | hex and decimal text conversion of big integers (the ct hex codec of crypto_core covers bytes) |
| std-crypto-math-rng-library#1.5 | RSA style example | blocked-by-rung | needs 2048 bit widths above `BN_MAX_LIMBS` (16 limbs = 1024 bits) and Montgomery |
| std-crypto-math-rng-library#2.1 | `PrimeField` | not built | trait |
| std-crypto-math-rng-library#2.2 | named fields | subset | `Fp25519` (`fe25519_*`, fast fold) done; the moduli of `Fq25519`, secp256k1 (p and n), P-256 (p and n) are limb constants verified from their definitions (`constants_check.sh`), generic modular arithmetic over them is `bn_mod_*`. P-384, P-521, Fp448, BLS12-381, BN254, Kyber, Dilithium, Goldilocks, BabyBear, Mersenne31 not built (no consumer yet; each needs its own oracle values) |
| std-crypto-math-rng-library#2.3 to 2.6 | extension towers, binary fields, batch inversion, NTT | not built | pairing and lattice consumers are not built |
| std-crypto-math-rng-library#2.7 | primality | not built | Miller-Rabin and Baillie-PSW need widths above 16 limbs for RSA sizes; the primitives exist for smaller widths |
| std-crypto-math-rng-library#3 | `secrets` parity | subset | `secrets.token_bytes` is `crypto_random_fill` on `rng_source_os`; `randbelow` is `rng_uniform_u64`/`rng_random_below`; `token_hex`, `token_urlsafe`, `choice`, `sample` compose these with the crypto_core codecs (not wrapped) |
| std-crypto-math-rng-library#4.1 | traits | subset | `RandomSource` record of crypto_core (interface only; `SeedableRng` is `rng_chacha_seed`) |
| std-crypto-math-rng-library#4.2 | `OsCsprng` | subset | `rng_os_fill` calls getrandom(2) with `$sys_call` (flags 0: blocks until the pool is seeded; EINTR is repeated; a short read continues; any other failure wipes the buffer and returns `MR_E_ENTROPY_UNAVAILABLE`). `RDSEED`/`RNDR` mixing, `_async` forms: blocked-by-gate (raw system call form, `cpuid`/instruction intrinsics; request rows in `tests/tools/compiler_requests.table`). `fill_nonzero` is `crypto_random_nonzero`, `uniform_range_u64` is `rng_uniform_u64`, `shuffle` needs generics |
| std-crypto-math-rng-library#4.3 | SP 800-90A DRBGs | blocked-by-oracle | CTR_DRBG, HMAC_DRBG and Hash_DRBG are writable (hash_kdf has HMAC) but the host has no CAVP vector source or tool; not shipped untested. `rfc6979_nonce` likewise (needs the RFC 6979 appendix vectors typed in) |
| std-crypto-math-rng-library#4.4 | `ChaCha20Rng`, `ReseedingCsprng` | subset | `ChaChaRng` with 20, 12 and 8 rounds (20 rounds cross-checked against openssl chacha20 through a shell model of the key erasing generator; the 8 and 12 round blocks against the reference all zero vectors), seed and stream selection, wipe. `set_word_pos`/`get_word_pos` (u128), `ReseedingCsprng`, fork and snapshot detection: not built |
| std-crypto-math-rng-library#4.5 | entropy sources, conditioning, SP 800-90B tests | not built | jitter and hardware sources need timing and instruction intrinsics; the health tests are writable but have no host oracle |
| std-crypto-math-rng-library#4.6 | SP 800-90C | not built | |
| std-crypto-math-rng-library#4.7 | distribution helpers | subset | `uniform_below` (`rng_random_below`) done; Gaussian and CBD samplers belong to the lattice consumers |
| std-crypto-math-rng-library#4.8, 4.9 | DRBG lifecycle, pipeline example | blocked-by-rung | `$stmac`, async pipelines |
| std-crypto-math-rng-library#5 | `$export` manifest | blocked-by-rung | export lists are rung 4a |
| std-crypto-math-rng-library#6 | `MathRngError` | done | all 20 band members as `MR_E_*` constants (those no function returns yet are listed in INTERFACES.md only by band) |
| std-crypto-math-rng-library#7 | ownership, edge cases, platform notes | subset | `bound` zero and divide by zero tested; `fork` and `fips` rows need the platform gate |
| std-crypto-math-rng-library#8, 9 | cross language map, KAT guidance | subset | known answers: RFC 8439 2.3.2 and the zero blocks, the moduli; property and cross-check tables in `tests/stdlib/math_rng` |

## Constant-time review notes and the limits of the language

* `bn_*` and `fe25519_*` loops run over public widths; carries are computed with `ct_lt_u64`; selections use masks (`ct_select_limbs_u64`); the 64 by 64 product is `hash_mul128` (four 32 bit multiplies, no branch). `bn_reduce_ct` branches on nothing: each of the `64 * wide.len` iterations shifts, subtracts and selects. `bn_mod_pow` processes every exponent bit with the same operations and a select, so the exponent may be secret; its cost is the reduction cost times 2 per bit.
* `fe25519_inv` and `bn_mod_inv_prime` branch or select on bits of the public exponent `p - 2`, never on the operand.
* `rng_uniform_u64` divides a public bound (`%` by the bound, rejection threshold): the dividend is the random draw, which is secret only until it is returned, and the threshold depends on the public bound only.
* `ChaChaRng`: the chain of keys is the only secret state; each refill overwrites the key before the output is released and consumed bytes are zeroed, so a later state disclosure does not reveal earlier output.
* The language offers no volatile access: wipes are plain stores (kept by the bootstrap compiler, which has no dead store elimination).
