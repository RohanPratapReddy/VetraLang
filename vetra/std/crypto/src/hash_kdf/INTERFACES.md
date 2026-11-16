# hash_kdf: interfaces and conventions

Facade `../hash_kdf.vtra`, parts in this folder. Import `$import: $cr::hash_kdf;` (compile with `--root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); every part also imports alone (`$import: $cr::hash_kdf::kdf;`). Level `$lang: 1;` (concrete subset). Built on `std/core/src/hash` (SHA-256, SHA-384, SHA-512 records, byte loads and rotations are used unchanged) and `crypto_core` (status codes, `secure_zero_*`, `constant_time_compare`, `ct_eq_u64`).

## Conventions of the concrete subset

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

## Names of the exported functions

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

## Rules the consumers rely on

* `hash_ctx_final(&HashCtx, out)` writes exactly `hash_alg_digest_len(alg)` bytes to the front of `out` (which may be longer) and wipes the context. Using a context after `final` without `init` is undefined.
* `hmac` accepts any key length; keys longer than the block are hashed first. The block of SHA-3 is its rate (144, 136, 104, 72).
* `hkdf_extract` with an empty salt uses `digest_len` zero bytes; `hkdf_expand` with `okm_out.len = 0` succeeds, above `255 * digest_len` returns `HK_E_OUTPUT_TOO_LONG` (7450).
* `hkdf_expand_label` builds the TLS 1.3 `HkdfLabel` with the `"tls13 "` prefix; `hkdf_derive_secret` requires `out.len = digest_len`.
* `pbkdf2`, `argon2_derive`, `scrypt_derive` run the algorithm exactly as given; the OWASP floors of the document are explicit checks (`pbkdf2_policy_check`, `argon2_policy_check`) so known answer vectors with small parameters stay computable.
* Seal of the platform (docs/platform/seal) uses `hash_sha256_*`/`hash_sha512_*` (core) or `hash_oneshot(HashAlg::Sha256, ...)`, `hkdf_derive(HashAlg::Sha256, ...)`, `hmac`, and SHA-512 for Ed25519.
* `crypto_core`'s `HashSuite` can be filled with a one-line wrapper around `hash_oneshot` by the module that needs the interface.

Nothing allocates and nothing calls the operating system.
