# crypto_core: interfaces and conventions

Facade `../crypto_core.vtra`, parts in this folder. Import `$import: $cr::crypto_core;` (compile with `--root cr=<vetra>/std/crypto/src`). Every part also imports on its own (`$import: $cr::crypto_core::ct;`). Language level of the parts: `$lang: 1;` except `ct`, `secret` (and `math_rng` `bignum`, `field`, `chacha_rng`) at `$lang: 4;` (constant time, secrets, `$sys_call`), so every root that imports them is level 4; the concrete subset (no generics, no traits, no payload enums used), like `std/core/src/hash`. Siblings built on this module: `hash_kdf`, `math_rng` (this wave), `symmetric` and `dh_ecc` (next wave).

## Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[$void, CryptoError]` | `int64` status, 0 success, otherwise the band number (E7021 is 7021) | payload enums and generics |
| `bool` results of `ct_*` predicates | a **choice**: `uint64` that is exactly 0 or 1 (`Choice` of the document) | a `Choice` struct once method syntax on scalars is cheap |
| `u8` mask argument of `ct_select_*` | a **mask**: `uint64` that is exactly 0 or `0xFFFFFFFFFFFFFFFF`; make it with `ct_mask(choice)` | none |
| `&$buf[u8]` | `&[uint8]` (a string literal converts to it) | none, same type |
| `Zeroizing[T]`, `SecretKey[N]`, `SecretBox[T]` | the record `Secret` (at most 128 bytes) plus `secure_zero_*`; no drop hook, the owner wipes on every exit path | destructor form (compiler request) |
| `CryptoRngCore` trait | the record `RandomSource { fill, state }`, `fill` is a function value `$fn(&uint64, &[uint8]) -> int64` | traits |
| AEAD, KDF, MAC, hash, signature, key agreement traits | records of function values `AeadSuite`, `KdfSuite`, `MacSuite`, `HashSuite`, `SignatureSuite`, `DhSuite` | traits |
| `$cls ConstantTime::bytes_eq` | `bytes_eq` | classes |
| `Result[usize, E]` | status return plus `&uint64` out parameter | payload enums and generics |
| `declassify[T]` | `ct_declassify(uint64) -> uint64` | generics |

## Status codes (`errors`)

`CRYPTO_OK` = 0. `CRYPTO_E_*` are the `CryptoError` band (E7020 .. E7035: `UNDERLYING`, `VERIFICATION_FAILED` 7021, `INVALID_LENGTH` 7022, `MLOCK_FAILED`, `TIER_FORBIDDEN`, `ENTROPY_FAILURE` 7025, `BACKEND_UNAVAILABLE`, `BAD_STATE`, `INVALID_PADDING` 7028, `INVALID_ENCODING` 7029, `FIPS_KAT_FAILED`, `FIPS_NOT_APPROVED`, `NONCE_EXHAUSTED` 7032, `PROVIDER_NOT_FOUND`, `CAPABILITY_DENIED`, `CANARY_CORRUPTED`). `CRYPTO_LEGACY_*` are the eleven PyCA exception codes E7001 .. E7011 (`INVALID_TAG` 7002, `INVALID_SIGNATURE` 7003, `INVALID_KEY` 7005, ...). `CRYPTO_REASON_*` are `_Reasons` E7040 .. E7054. `crypto_error_name(status)` gives the doc name. Sibling bands: `HashKdfError` E7450 .. E7469 in `hash_kdf`, `MathRngError` in `math_rng`.

## What the sibling modules must follow

1. **Verification failure**: an AEAD `open`, MAC `verify`, or signature `verify` returns `CRYPTO_E_VERIFICATION_FAILED` (AEAD, MAC) or `CRYPTO_LEGACY_INVALID_SIGNATURE` (signature), never a partial plaintext; the plaintext output is wiped (`aead_open` wipes as defence in depth; implementations verify the tag before writing any plaintext).
2. **Length errors**: `CRYPTO_E_INVALID_LENGTH` before any computation; lengths of slices are public.
3. **Secrets**: keys live in caller storage; temporaries holding secret material are wiped with `secure_zero_u8/u32/u64` on every return path. No `==`/`!=` on secret bytes: `constant_time_compare` / `bytes_eq`. Secret-dependent selection: `ct_select_*`, `ct_cswap_u64`, `ct_table_select_u64` (no secret index into memory).
4. **Randomness**: functions needing random bytes (nonce generation, key generation, signing with hedged nonces) take a `&RandomSource`. `crypto_random_fill` zeroes the buffer when the source fails. `math_rng` publishes `rng_source_chacha` and `rng_source_os`.
5. **Suites**: a cipher/KDF/signature module exports its `*Suite` record filler, for example `chacha_xchacha_aead_suite(&AeadSuite)`, so `aead_seal(&suite, key, nonce, aad, pt, ct_out, tag_out)` and `aead_open(&suite, key, nonce, aad, ct, tag, pt_out)` work for any cipher. Seal and open function value signatures are exactly the six slice arguments of `AeadSuite`. `DhSuite.keypair(seed, sk_out, pk_out)` and `agree(sk, peer_pk, shared_out)` (X25519 conventions: the shared secret is wiped when `agree` fails, for example for a low order point, which returns `CRYPTO_E_INVALID_LENGTH`-independent `CRYPTO_LEGACY_INVALID_KEY`). `SignatureSuite.verify` returns 0 or `CRYPTO_LEGACY_INVALID_SIGNATURE`.
6. **Counters and nonces**: `ct_increment_le(&[uint8])` wraps; the caller reports `CRYPTO_E_NONCE_EXHAUSTED` itself.
7. **Limb vectors** (`&[uint64]`, little endian limbs) are the carrier of `math_rng` and `dh_ecc`; the helpers `ct_cswap_u64`, `ct_cmove_u64`, `ct_select_limbs_u64` take choice flags and public lengths.

## Names of the exported functions

`errors`: constants above, `crypto_error_name`, `crypto_error_in_band`.
`ct`: `ct_mask ct_choice_from_u8 ct_choice_not ct_choice_and ct_choice_or ct_choice_xor ct_declassify ct_select_u64 ct_select_u8 ct_select_i64 ct_is_zero_u64 ct_eq_u64 ct_ne_u64 ct_lt_u64 ct_gt_u64 ct_le_u64 ct_ge_u64 ct_eq_u8 ct_eq_i32 ct_less_or_eq_i32 constant_time_compare bytes_eq ct_is_zero ct_compare ct_conditional_copy ct_conditional_swap ct_xor_bytes ct_increment_le ct_add_le ct_sub_le ct_cswap_u64 ct_cmove_u64 ct_select_limbs_u64 ct_table_select_u64`.
`secret`: `Secret SECRET_CAPACITY secure_zero_u8 secure_zero_u32 secure_zero_u64 secret_new secret_set secret_view secret_zeroize secret_is_live secret_eq secret_clone crypto_fail_open`.
`random`: `RandomSource crypto_random_fill crypto_random_u64 crypto_random_u32_uniform crypto_random_nonzero`.
`suites`: `HashSuite MacSuite KdfSuite AeadSuite SignatureSuite DhSuite hash_suite_digest aead_seal aead_open signature_keypair_checked signature_verify_checked dh_agree_checked`.
`codec`: `ct_hex_encode ct_hex_decode ct_base64_encode ct_base64_decode BASE64_* pad_iso7816 unpad_iso7816 ct_in_range ct_b64_char ct_b64_value`.

No function allocates or calls the operating system.
