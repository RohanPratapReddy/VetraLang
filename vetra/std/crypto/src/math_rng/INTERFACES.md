# math_rng: interfaces and conventions

Facade `../math_rng.vtra`, parts in this folder. Import `$import: $cr::math_rng;` (compile with `--root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`). Level `$lang: 1;`. Built on `crypto_core` (`ct_*` selects and comparisons, `secure_zero_*`, `RandomSource`) and `std/core/src/hash/bytes` (`hash_mul128`, rotations, loads). Consumers: `dh_ecc` (X25519, Ed25519: `fe25519_*`, `bn_*`, orders), `symmetric` (nonce generation through `RandomSource`), seal key generation.

## Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `CtBigUint[LIMBS]` | `&[uint64]` little endian limb slice; the slice length is `LIMBS` | generics |
| `Result[T, MathRngError]` | `int64` status (`MR_E_*`, 0 success) plus out parameters | payload enums, generics |
| `(Self, u64)` carry results | `bn_adc` / `bn_sbb` return the carry or borrow as a choice (0 or 1) and write the sum or difference into `out` | tuples |
| `bool` predicates | choices (`uint64`, exactly 0 or 1) | see crypto_core |
| `ModCtx[LIMBS]` Montgomery context | not built; modular arithmetic reduces with `bn_reduce_ct` (shift and subtract, fixed iteration count) | see GAPS.md |
| `$trait CryptoRngCore`, `OsCsprng`, `ChaCha20Rng` | `RandomSource` (crypto_core) filled by `rng_source_chacha(&ChaChaRng, &RandomSource)` and `rng_source_os(&RandomSource)` | traits |
| `u128` counters | 64 bit `refills` counter; the stream is a 64 bit selector | wide integers |

## Names

`errors`: `MR_OK`, `MR_E_*` (the 20 members of the band E7530 .. E7549).
`bignum`: `BN_MAX_LIMBS` (16) `bn_zero bn_copy bn_set_u64 bn_from_be bn_from_le bn_to_be bn_to_le bn_adc bn_sbb bn_ct_lt bn_ct_eq bn_ct_is_zero bn_ct_select bn_cswap bn_mul_wide bn_reduce_ct bn_mod_add bn_mod_sub bn_mod_neg bn_mod_mul bn_mod_pow bn_mod_inv_prime bn_bits_vartime bn_cmp_vartime bn_div_rem_vartime`.
`field`: `MR_P25519 MR_L25519 MR_P256K1 MR_N256K1 MR_P256 MR_N256` (limb vectors) and `fe25519_add fe25519_sub fe25519_neg fe25519_mul fe25519_sqr fe25519_inv fe25519_from_le fe25519_to_le fe25519_cswap fe25519_select fe25519_is_zero fe25519_eq fe25519_is_odd fe25519_fold`.
`chacha_rng`: `ChaChaRng chacha_block chacha_core chacha_setup chacha20_keystream rng_chacha_seed rng_chacha_fill rng_chacha_wipe rng_os_fill rng_source_chacha rng_source_os rng_uniform_u64 rng_random_below`.

## Rules for consumers

* `bn_*` functions take operands of equal width; the width is the slice length and public. Modular functions need reduced operands and a modulus of at most 16 limbs. Writing `out` over an input is allowed for `bn_adc`, `bn_sbb`, `bn_mod_*` and `fe25519_*` (results are computed in temporaries first), not for `bn_mul_wide`.
* Constant time: `bn_adc`, `bn_sbb`, `bn_ct_*`, `bn_mul_wide`, `bn_reduce_ct`, `bn_mod_*`, `bn_mod_pow` (all exponent bits processed with selects) and `fe25519_*` have data independent control flow and addresses. `bn_div_rem_vartime`, `bn_bits_vartime`, `bn_cmp_vartime` are for public inputs only. `fe25519_inv` and `bn_mod_inv_prime` use fixed public exponents (`p - 2`).
* `fe25519_from_le` clears bit 255 (RFC 7748 `decodeUCoordinate`) and reduces below p; `fe25519_to_le` writes the canonical 32 byte little endian form. Inputs of `fe25519_*` below p are the contract; the fold also accepts any 256 bit input of `fe25519_mul`.
* Generators: `rng_chacha_seed(&g, seed32, stream, rounds)` (20 rounds for secrets; 8 and 12 for simulation, never for keys) is deterministic; each refill replaces the key with the first 32 keystream bytes (fast key erasure) and hands out the next 32; consumed output bytes are erased. `rng_os_fill` reads `/dev/urandom` (statuses `MR_E_ENTROPY_UNAVAILABLE`; the buffer is zeroed on failure). A `RandomSource` built from either returns `CRYPTO_E_ENTROPY_FAILURE` on failure.
* `rng_uniform_u64(&src, bound, &out)` and `rng_random_below(&src, bound_limbs, out_limbs)` are unbiased (rejection sampling); bound 0 is `MR_E_BOUND_ZERO` (7539).
