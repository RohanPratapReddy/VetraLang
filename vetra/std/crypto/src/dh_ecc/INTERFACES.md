# dh_ecc: interfaces and conventions

Facade `../dh_ecc.vtra`, parts in this folder. Import `$import: $cr::dh_ecc;` (compile with `--root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); parts import alone. Level `$lang: 1;`. Built on `crypto_core` (`DhSuite`, `SignatureSuite`, `ct_*`, `secure_zero_*`), `math_rng` (`fe25519_*`, `bn_*`, `MR_L25519`) and the SHA-512 of `std/core/src/hash`.

## Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, DhEccError]` | `int64` status: 0, `CRYPTO_E_INVALID_LENGTH` 7022, `CRYPTO_LEGACY_INVALID_KEY` 7005, `CRYPTO_LEGACY_INVALID_SIGNATURE` 7003 | payload enums, generics |
| `X25519PrivateKey`, `Ed25519PrivateKey` classes | caller byte slices; Ed25519 secret key = `seed32 || public32` (64 bytes) | classes |
| `Zeroizing` results | caller slices; temporaries wiped | destructor form |
| key agreement and signature traits | `DhSuite` (`x25519_dh_suite`), `SignatureSuite` (`ed25519_signature_suite`) of `crypto_core` | traits |

## Names

`montgomery`: `x25519 x25519_base x25519_agree x25519_keypair x25519_dh_suite x25519_clamp fe_pow_p58 fe_encoding_is_canonical ed_y_on_curve ed25519_pk_to_x25519 ed25519_seed_to_x25519 x25519_to_ed25519_pk`.
`edwards`: `ed25519_keypair ed25519_public_key ed25519_sign ed25519_verify ed25519ctx_sign/verify ed25519ph_sign/verify ed25519_signature_suite ed25519_pk_is_valid ed25519_is_small_order` and the point layer `ed_pt_identity ed_pt_add ed_pt_dbl ed_pt_mul ed_pt_encode ed_pt_decode ed_base`.

## Rules for consumers

* `x25519(out, scalar, u)` is the raw RFC 7748 function (no low order refusal); `x25519_agree` and `DhSuite.agree` return `CRYPTO_LEGACY_INVALID_KEY` and wipe the output when the shared secret is all zero (low order peer point).
* `ed25519_verify` is strict: `S >= L`, non canonical or undecodable `A`, and non canonical `R` are refused; small order `A` is accepted as in RFC 8032 (use `ed25519_is_small_order` to refuse it).
* `ed25519_sign` recomputes the public key from the seed and returns `CRYPTO_LEGACY_INVALID_KEY` when it differs from the second half of `sk`.
* Conversion for sealing: `ed25519_pk_to_x25519` (`u = (1 + y) / (1 - y)`; refuses `y >= p`, `y = 1`, `y = -1` and points off the curve), `ed25519_seed_to_x25519` (`clamp(SHA-512(seed)[0..32])`). The platform seal vectors (docs/platform/seal/9) are reproduced by `tests/stdlib/dh_ecc/seal_vectors`.
* Nothing allocates and nothing calls the operating system.
