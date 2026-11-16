# symmetric: interfaces and conventions

Facade `../symmetric.vtra`, parts in this folder. Import `$import: $cr::symmetric;` (compile with `--root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); every part also imports alone (`$import: $cr::symmetric::chacha_aead;`). Level `$lang: 1;` (concrete subset). Built on `crypto_core` (status codes, `ct_*`, `secure_zero_*`, `constant_time_compare`, `AeadSuite`, `MacSuite`) and `math_rng::chacha_rng` (the ChaCha round function and block core are used unchanged), `std/core/src/hash/bytes` (loads, stores, rotations).

## Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, CipherError]` | `int64` status: 0, `CRYPTO_E_INVALID_LENGTH` 7022, `CRYPTO_E_VERIFICATION_FAILED` 7021, `CRYPTO_E_INVALID_PADDING` 7028, `CRYPTO_E_NONCE_EXHAUSTED` 7032, `CRYPTO_LEGACY_INVALID_KEY` 7005; results in caller slices | payload enums, generics |
| `trait Aead` | `AeadSuite` record of `crypto_core`, filled by `chacha_poly_aead_suite`, `xchacha_poly_aead_suite`, `aes_gcm_aead_suite(&s, key_len)`, `aes_ccm_aead_suite(&s, key_len)` | traits |
| `seal` returning `ciphertext || tag` | detached form: `seal(key, nonce, aad, pt, ct_out, tag_out)`; `ct_out.len = pt.len` | allocator at this rung |
| `open` returning `Zeroizing` plaintext | `open(key, nonce, aad, ct, tag, pt_out)`; `pt_out` is wiped on every failure | destructor form |
| `AeadKey`, contexts, `NonceGuard`, `$stmac` key rotation | none: keys are caller slices, nonce policy is the caller's | classes, state machines |
| `zeroize_now` / drop of `AesKey` | explicit `aes_key_wipe`, called by every mode before it returns; ChaCha and Poly1305 state wiped inside each function | destructor form |

## Names

`chacha`: `chacha20_xor(key32, counter, nonce12, src, out)` (32 bit block counter; `CRYPTO_E_NONCE_EXHAUSTED` when counter plus blocks passes 2^32; `out` may be `src`), `hchacha20(key32, nonce16, out32)`, `xchacha20_xor(key32, counter, nonce24, src, out)`, `salsa20_xor(key32, nonce8, counter, src, out)`, `hsalsa20`, `xsalsa20_xor(key32, nonce24, counter, src, out)`.
`poly_mac`: `Poly1305 poly1305_init poly1305_update poly1305_final poly1305_mac poly1305_verify poly1305_mac_suite`.
`chacha_aead`: `chacha_poly_seal/open` (RFC 8439), `xchacha_poly_seal/open` (draft-irtf-cfrg-xchacha), `chacha_poly_aead_suite`, `xchacha_poly_aead_suite`, `xsalsa_secretbox_seal/open` (NaCl `crypto_secretbox`, tag detached, message up to 2016 bytes).
`aes`: `AesKey aes_key_init aes_key_wipe aes_encrypt_block aes_decrypt_block aes_sbox aes_inv_sbox aes_gmul`.
`aes_modes`: `aes_ecb_encrypt/decrypt aes_cbc_encrypt/decrypt aes_cbc_encrypt_pkcs7 aes_cbc_decrypt_pkcs7 aes_ctr_xor aes_xts_encrypt/decrypt aes_kw_wrap/unwrap aes_kwp_wrap/unwrap`.
`aes_aead`: `aes_gcm_seal/open aes_gcm_aead_suite aes_ccm_seal/open aes_ccm_aead_suite aes_cmac aes_cmac_verify aes_siv_seal/open`.

## Rules for consumers

* Seal of the platform uses `xchacha_poly_seal/open` (24 byte nonce = 16 byte prefix + segment counter, tag 16) or `aead_seal(&suite, ...)` with `xchacha_poly_aead_suite`; vectors in `tests/stdlib/dh_ecc/seal_vectors`.
* Every AEAD `open` verifies the tag in constant time before writing any plaintext, except CCM (two pass: the candidate plaintext is written and wiped on failure; see GAPS.md).
* Lengths are checked before computation. Tag lengths: Poly1305 AEADs 16; GCM 12 to 16; CCM 4 to 16 even; SIV 16 (synthetic IV in front of the ciphertext).
* AES CBC without padding and ECB are provided for known answers and protocol layers that add their own integrity; CBC with padding checks PKCS7 without a secret dependent branch and reports one error for every malformed padding.
* XTS refuses equal key halves (`CRYPTO_LEGACY_INVALID_KEY`) and data below 16 bytes.
* Nothing allocates and nothing calls the operating system.
