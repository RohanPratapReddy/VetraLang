# primitives: interfaces

## hashing and key derivation (parts `hash_alg`, `hash_argon_kdf`, `hash_blake2`, `hash_errors`, `hash_hmac`, `hash_kdf`, `hash_keccak`, `hash_otp`, `hash_scrypt`, `hash_sha1`, `hash_sha_ext`)

Import `$import: $cr::primitives;` (compile with `--root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`); every part also imports alone (`$import: $cr::primitives::hash::kdf;`). Level `$lang: 1;` (concrete subset). Built on `std/core/hash` (SHA-256, SHA-384, SHA-512 records, byte loads and rotations are used unchanged) and `crypto_core` (status codes, `secure_zero_*`, `constant_time_compare`, `ct_eq_u64`).

### Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, HashKdfError]` | `int64` status, 0 success, else the band number E7450 .. E7469 (`HK_E_*`); results in caller slices or `&uint64` out parameters | payload enums and generics |
| `$buf[u8]` returned by `finalize`, `derive` | caller supplied output slice; its length is the requested length | none |
| `Zeroizing[$buf[u8]]` results | plain caller slices; intermediate secrets (PRK, T blocks, accumulators, ipad/opad, sponge and compression state, Argon2 and scrypt working memory) are wiped before return | destructor form |
| `$class StreamingHash` | `HashCtx` plus `hash_ctx_init/update/final`, `hash_oneshot` | classes |
| `HashAlg` | `$enum:HashAlg` (the document's variants plus `Sha512_224`, added because the parameter table lists SHA-512/224) | none |
| `Hmac::compute(alg, key, msg)` | `hmac(alg, key, msg, tag_out)`; streaming `hmac_init/update/final` | classes |
| `Hkdf::extract/expand/derive` | `hkdf_extract(alg, salt, ikm, prk_out)`, `hkdf_expand(alg, prk, info, okm_out)`, `hkdf_derive(...)` | classes |
| `Pbkdf2`, `Scrypt`, `Argon2` `derive` that allocate | caller supplied working memory: `scrypt_work_words(log_n, r, p)` uint32 words, `argon2_work_words(mem_kib, lanes)` uint64 words | allocator at this rung |
| `Result[bool, ..]` verifications | `bool` for `hmac_verify_ct`; status for `hotp_verify`/`totp_verify` | payload enums |

### Names of the exported functions

`errors`: `HK_OK`, `HK_E_*` (the 20 band members), `hk_error_name`.
`sha1`: `Sha1Ctx sha1_init sha1_update sha1_finish sha1_digest`.
`sha_ext`: `sha224_init sha224_finish sha224_digest sha512t_init sha512t_finish sha512_256_digest sha512_224_digest` (update is `hash_sha256_update` / `hash_sha512_update`).
`keccak`: `Keccak keccak_f keccak_init keccak_absorb keccak_squeeze keccak_wipe sha3_init sha3_finish sha3_224_digest sha3_256_digest sha3_384_digest sha3_512_digest keccak256_digest shake_init shake128_digest shake256_digest cshake_init kmac keccak_left_encode keccak_right_encode`.
`blake2`: `Blake2b Blake2s blake2b_init/update/final/digest blake2s_init/update/final/digest`.
`alg`: `HashAlg HashCtx hash_alg_digest_len hash_alg_block_len hash_alg_is_legacy hash_alg_supported hash_ctx_init hash_ctx_update hash_ctx_final hash_ctx_digest_len hash_oneshot`.
`hmac`: `Hmac hmac_init hmac_update hmac_final hmac hmac_verify_ct`.
`kdf`: `hkdf_extract hkdf_expand hkdf_derive hkdf_expand_label hkdf_derive_secret pbkdf2 pbkdf2_policy_check`.
`scrypt`: `scrypt_work_words scrypt_memory_required scrypt_derive`.
`argon2`: `Argon2Variant argon2_work_words argon2_derive argon2_policy_check argon2_blake2b_long`.
`otp`: `hotp_generate totp_generate hotp_verify totp_verify`.

### Rules the consumers rely on

* `hash_ctx_final(&HashCtx, out)` writes exactly `hash_alg_digest_len(alg)` bytes to the front of `out` (which may be longer) and wipes the context. Using a context after `final` without `init` is undefined.
* `hmac` accepts any key length; keys longer than the block are hashed first. The block of SHA-3 is its rate (144, 136, 104, 72).
* `hkdf_extract` with an empty salt uses `digest_len` zero bytes; `hkdf_expand` with `okm_out.len = 0` succeeds, above `255 * digest_len` returns `HK_E_OUTPUT_TOO_LONG` (7450).
* `hkdf_expand_label` builds the TLS 1.3 `HkdfLabel` with the `"tls13 "` prefix; `hkdf_derive_secret` requires `out.len = digest_len`.
* `pbkdf2`, `argon2_derive`, `scrypt_derive` run the algorithm exactly as given; the OWASP floors of the document are explicit checks (`pbkdf2_policy_check`, `argon2_policy_check`) so known answer vectors with small parameters stay computable.
* Seal of the platform (docs/platform/seal) uses `hash_sha256_*`/`hash_sha512_*` (core) or `hash_oneshot(HashAlg::Sha256, ...)`, `hkdf_derive(HashAlg::Sha256, ...)`, `hmac`, and SHA-512 for Ed25519.
* `crypto_core`'s `HashSuite` can be filled with a one-line wrapper around `hash_oneshot` by the module that needs the interface.

Nothing allocates and nothing calls the operating system.

## big numbers, fields, random generators (parts `number_bignum`, `number_chacha_rng`, `number_errors`, `number_field`)

Import `$import: $cr::primitives;` (compile with `--root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`). Level `$lang: 1;`. Built on `crypto_core` (`ct_*` selects and comparisons, `secure_zero_*`, `RandomSource`) and `std/core/hash/bytes` (`hash_mul128`, rotations, loads). Consumers: `dh_ecc` (X25519, Ed25519: `fe25519_*`, `bn_*`, orders), `symmetric` (nonce generation through `RandomSource`), seal key generation.

### Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `CtBigUint[LIMBS]` | `&[uint64]` little endian limb slice; the slice length is `LIMBS` | generics |
| `Result[T, MathRngError]` | `int64` status (`MR_E_*`, 0 success) plus out parameters | payload enums, generics |
| `(Self, u64)` carry results | `bn_adc` / `bn_sbb` return the carry or borrow as a choice (0 or 1) and write the sum or difference into `out` | tuples |
| `bool` predicates | choices (`uint64`, exactly 0 or 1) | see crypto_core |
| `ModCtx[LIMBS]` Montgomery context | not built; modular arithmetic reduces with `bn_reduce_ct` (shift and subtract, fixed iteration count) | see GAPS.md |
| `$trait CryptoRngCore`, `OsCsprng`, `ChaCha20Rng` | `RandomSource` (crypto_core) filled by `rng_source_chacha(&ChaChaRng, &RandomSource)` and `rng_source_os(&RandomSource)` | traits |
| `u128` counters | 64 bit `refills` counter; the stream is a 64 bit selector | wide integers |

### Names

`errors`: `MR_OK`, `MR_E_*` (the 20 members of the band E7530 .. E7549).
`bignum`: `BN_MAX_LIMBS` (16) `bn_zero bn_copy bn_set_u64 bn_from_be bn_from_le bn_to_be bn_to_le bn_adc bn_sbb bn_ct_lt bn_ct_eq bn_ct_is_zero bn_ct_select bn_cswap bn_mul_wide bn_reduce_ct bn_mod_add bn_mod_sub bn_mod_neg bn_mod_mul bn_mod_pow bn_mod_inv_prime bn_bits_vartime bn_cmp_vartime bn_div_rem_vartime`.
`field`: `MR_P25519 MR_L25519 MR_P256K1 MR_N256K1 MR_P256 MR_N256` (limb vectors) and `fe25519_add fe25519_sub fe25519_neg fe25519_mul fe25519_sqr fe25519_inv fe25519_from_le fe25519_to_le fe25519_cswap fe25519_select fe25519_is_zero fe25519_eq fe25519_is_odd fe25519_fold`.
`chacha_rng`: `ChaChaRng chacha_block chacha_core chacha_setup chacha20_keystream rng_chacha_seed rng_chacha_fill rng_chacha_wipe rng_os_fill rng_source_chacha rng_source_os rng_uniform_u64 rng_random_below`.

### Rules for consumers

* `bn_*` functions take operands of equal width; the width is the slice length and public. Modular functions need reduced operands and a modulus of at most 16 limbs. Writing `out` over an input is allowed for `bn_adc`, `bn_sbb`, `bn_mod_*` and `fe25519_*` (results are computed in temporaries first), not for `bn_mul_wide`.
* Constant time: `bn_adc`, `bn_sbb`, `bn_ct_*`, `bn_mul_wide`, `bn_reduce_ct`, `bn_mod_*`, `bn_mod_pow` (all exponent bits processed with selects) and `fe25519_*` have data independent control flow and addresses. `bn_div_rem_vartime`, `bn_bits_vartime`, `bn_cmp_vartime` are for public inputs only. `fe25519_inv` and `bn_mod_inv_prime` use fixed public exponents (`p - 2`).
* `fe25519_from_le` clears bit 255 (RFC 7748 `decodeUCoordinate`) and reduces below p; `fe25519_to_le` writes the canonical 32 byte little endian form. Inputs of `fe25519_*` below p are the contract; the fold also accepts any 256 bit input of `fe25519_mul`.
* Generators: `rng_chacha_seed(&g, seed32, stream, rounds)` (20 rounds for secrets; 8 and 12 for simulation, never for keys) is deterministic; each refill replaces the key with the first 32 keystream bytes (fast key erasure) and hands out the next 32; consumed output bytes are erased. `rng_os_fill` reads `/dev/urandom` (statuses `MR_E_ENTROPY_UNAVAILABLE`; the buffer is zeroed on failure). A `RandomSource` built from either returns `CRYPTO_E_ENTROPY_FAILURE` on failure.
* `rng_uniform_u64(&src, bound, &out)` and `rng_random_below(&src, bound_limbs, out_limbs)` are unbiased (rejection sampling); bound 0 is `MR_E_BOUND_ZERO` (7539).

## symmetric ciphers and authenticated encryption (parts `cipher_aes`, `cipher_aes_aead`, `cipher_aes_modes`, `cipher_chacha`, `cipher_chacha_aead`, `cipher_poly_mac`)

Import `$import: $cr::primitives;` (compile with `--root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`); every part also imports alone (`$import: $cr::primitives::cipher::chacha::aead;`). Level `$lang: 1;` (concrete subset). Built on `crypto_core` (status codes, `ct_*`, `secure_zero_*`, `constant_time_compare`, `AeadSuite`, `MacSuite`) and `math_rng::chacha_rng` (the ChaCha round function and block core are used unchanged), `std/core/hash/bytes` (loads, stores, rotations).

### Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, CipherError]` | `int64` status: 0, `CRYPTO_E_INVALID_LENGTH` 7022, `CRYPTO_E_VERIFICATION_FAILED` 7021, `CRYPTO_E_INVALID_PADDING` 7028, `CRYPTO_E_NONCE_EXHAUSTED` 7032, `CRYPTO_LEGACY_INVALID_KEY` 7005; results in caller slices | payload enums, generics |
| `trait Aead` | `AeadSuite` record of `crypto_core`, filled by `chacha_poly_aead_suite`, `xchacha_poly_aead_suite`, `aes_gcm_aead_suite(&s, key_len)`, `aes_ccm_aead_suite(&s, key_len)` | traits |
| `seal` returning `ciphertext || tag` | detached form: `seal(key, nonce, aad, pt, ct_out, tag_out)`; `ct_out.len = pt.len` | allocator at this rung |
| `open` returning `Zeroizing` plaintext | `open(key, nonce, aad, ct, tag, pt_out)`; `pt_out` is wiped on every failure | destructor form |
| `AeadKey`, contexts, `NonceGuard`, `$stmac` key rotation | none: keys are caller slices, nonce policy is the caller's | classes, state machines |
| `zeroize_now` / drop of `AesKey` | explicit `aes_key_wipe`, called by every mode before it returns; ChaCha and Poly1305 state wiped inside each function | destructor form |

### Names

`chacha`: `chacha20_xor(key32, counter, nonce12, src, out)` (32 bit block counter; `CRYPTO_E_NONCE_EXHAUSTED` when counter plus blocks passes 2^32; `out` may be `src`), `hchacha20(key32, nonce16, out32)`, `xchacha20_xor(key32, counter, nonce24, src, out)`, `salsa20_xor(key32, nonce8, counter, src, out)`, `hsalsa20`, `xsalsa20_xor(key32, nonce24, counter, src, out)`.
`poly_mac`: `Poly1305 poly1305_init poly1305_update poly1305_final poly1305_mac poly1305_verify poly1305_mac_suite`.
`chacha_aead`: `chacha_poly_seal/open` (RFC 8439), `xchacha_poly_seal/open` (draft-irtf-cfrg-xchacha), `chacha_poly_aead_suite`, `xchacha_poly_aead_suite`, `xsalsa_secretbox_seal/open` (NaCl `crypto_secretbox`, tag detached, message up to 2016 bytes).
`aes`: `AesKey aes_key_init aes_key_wipe aes_encrypt_block aes_decrypt_block aes_sbox aes_inv_sbox aes_gmul`.
`aes_modes`: `aes_ecb_encrypt/decrypt aes_cbc_encrypt/decrypt aes_cbc_encrypt_pkcs7 aes_cbc_decrypt_pkcs7 aes_ctr_xor aes_xts_encrypt/decrypt aes_kw_wrap/unwrap aes_kwp_wrap/unwrap`.
`aes_aead`: `aes_gcm_seal/open aes_gcm_aead_suite aes_ccm_seal/open aes_ccm_aead_suite aes_cmac aes_cmac_verify aes_siv_seal/open`.

### Rules for consumers

* Seal of the platform uses `xchacha_poly_seal/open` (24 byte nonce = 16 byte prefix + segment counter, tag 16) or `aead_seal(&suite, ...)` with `xchacha_poly_aead_suite`; vectors in `tests/stdlib/crypto/dh_ecc/seal_vectors`.
* Every AEAD `open` verifies the tag in constant time before writing any plaintext, except CCM (two pass: the candidate plaintext is written and wiped on failure; see GAPS.md).
* Lengths are checked before computation. Tag lengths: Poly1305 AEADs 16; GCM 12 to 16; CCM 4 to 16 even; SIV 16 (synthetic IV in front of the ciphertext).
* AES CBC without padding and ECB are provided for known answers and protocol layers that add their own integrity; CBC with padding checks PKCS7 without a secret dependent branch and reports one error for every malformed padding.
* XTS refuses equal key halves (`CRYPTO_LEGACY_INVALID_KEY`) and data below 16 bytes.
* Nothing allocates and nothing calls the operating system.

## key agreement and elliptic curves (parts `curve_edwards`, `curve_montgomery`)

Import `$import: $cr::primitives;` (compile with `--root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`); parts import alone. Level `$lang: 1;`. Built on `crypto_core` (`DhSuite`, `SignatureSuite`, `ct_*`, `secure_zero_*`), `math_rng` (`fe25519_*`, `bn_*`, `MR_L25519`) and the SHA-512 of `std/core/hash`.

### Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, DhEccError]` | `int64` status: 0, `CRYPTO_E_INVALID_LENGTH` 7022, `CRYPTO_LEGACY_INVALID_KEY` 7005, `CRYPTO_LEGACY_INVALID_SIGNATURE` 7003 | payload enums, generics |
| `X25519PrivateKey`, `Ed25519PrivateKey` classes | caller byte slices; Ed25519 secret key = `seed32 || public32` (64 bytes) | classes |
| `Zeroizing` results | caller slices; temporaries wiped | destructor form |
| key agreement and signature traits | `DhSuite` (`x25519_dh_suite`), `SignatureSuite` (`ed25519_signature_suite`) of `crypto_core` | traits |

### Names

`montgomery`: `x25519 x25519_base x25519_agree x25519_keypair x25519_dh_suite x25519_clamp fe_pow_p58 fe_encoding_is_canonical ed_y_on_curve ed25519_pk_to_x25519 ed25519_seed_to_x25519 x25519_to_ed25519_pk`.
`edwards`: `ed25519_keypair ed25519_public_key ed25519_sign ed25519_verify ed25519ctx_sign/verify ed25519ph_sign/verify ed25519_signature_suite ed25519_pk_is_valid ed25519_is_small_order` and the point layer `ed_pt_identity ed_pt_add ed_pt_dbl ed_pt_mul ed_pt_encode ed_pt_decode ed_base`.

### Rules for consumers

* `x25519(out, scalar, u)` is the raw RFC 7748 function (no low order refusal); `x25519_agree` and `DhSuite.agree` return `CRYPTO_LEGACY_INVALID_KEY` and wipe the output when the shared secret is all zero (low order peer point).
* `ed25519_verify` is strict: `S >= L`, non canonical or undecodable `A`, and non canonical `R` are refused; small order `A` is accepted as in RFC 8032 (use `ed25519_is_small_order` to refuse it).
* `ed25519_sign` recomputes the public key from the seed and returns `CRYPTO_LEGACY_INVALID_KEY` when it differs from the second half of `sk`.
* Conversion for sealing: `ed25519_pk_to_x25519` (`u = (1 + y) / (1 - y)`; refuses `y >= p`, `y = 1`, `y = -1` and points off the curve), `ed25519_seed_to_x25519` (`clamp(SHA-512(seed)[0..32])`). The platform seal vectors (docs/platform/seal/9) are reproduced by `tests/stdlib/crypto/dh_ecc/seal_vectors`.
* Nothing allocates and nothing calls the operating system.
