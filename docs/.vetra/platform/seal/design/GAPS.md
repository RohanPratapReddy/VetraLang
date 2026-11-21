# seal_design: gaps against docs/platform/seal/1 and 2

| Section | State |
| :--- | :--- |
| 1 overview, threat model | prose only; nothing to implement |
| 2.1 to 2.4 key material, 64 byte secret form, load-time check, public key validation | subset: key validation is `ed25519_pk_is_valid` plus `ed25519_is_small_order` in the verifier; the load-time self-check of a stored secret is blocked on the key stores (seal_hardening) |
| 3 signing, Ed25519 pure | done: sign in the builder, strict verify in V5 |
| 4 Ed25519 to X25519 | done through `std/crypto/primitives` (`ed25519_pk_to_x25519`, `ed25519_seed_to_x25519`); the worked example is reproduced |
| 5.1 content key | subset: supplied by the caller; `OsCsprng` wiring is open |
| 5.2, 5.3 AEAD, per section keys, segments | done (XChaCha20-Poly1305, nonce prefix plus counter, AAD with last flag and plain length) |
| 5.4 compression before encryption | not here by design: the VBF producer compresses; VLZ lives in std/core/compress and is used by platform/vbf |
| 6 key wrapping | done for suite 1 (X25519 HKDF XChaCha20-Poly1305); HPKE alternative (6.3) not built |
| 7 sign then encrypt, key commitment | done: commitment compared in constant time before any segment is decrypted |
| 8 domain separation, key ids, nonces | done; cache key tag (`vetra-seal/v1/cachekey`) and keycert, revoke, endorse tags are not used yet |
| 9 determinism | subset: the builder is a pure function of the spec (reproduced byte for byte); the deterministic derivation of `K` and the prefixes is open |
| 10 algorithm agility | suite 1 only; any other suite id is refused (`ERR_SEAL_UNSUPPORTED_SUITE`) |
| 11 std API mapping | done as above |

Rigorous tests still to write (final pass): known answers of every primitive through the seal wrappers, multi segment sections (several segment sizes, exact multiples, empty section), reorder and truncation of segments, wrap with a small order ephemeral key, all-zero shared secret.
