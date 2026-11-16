# dh_ecc: status of every section of std-crypto-dh-ecc-library.md

Status words as in `std/core/src/hash/GAPS.md`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-dh-ecc-library#1.1, 1.2 | DH classes, execution classes | subset | `DhSuite` filler `x25519_dh_suite`; classes and async blocked-by-rung / blocked-by-gate |
| std-crypto-dh-ecc-library#1.3 | FFDHE groups (RFC 7919) | not built | needs 2048 bit and larger moduli: `bn_*` is limited to 16 limbs (1024 bits) and has no Montgomery context |
| std-crypto-dh-ecc-library#1.4 | X25519 / X448 | subset | X25519 done (RFC 7748 5.2 and 6.1 vectors, 1000 iteration vector, openssl cross-check, low order refusal). X448 not built: needs Fp448 (`math_rng` has no 448 bit field) |
| std-crypto-dh-ecc-library#1.5 to 1.7 | HPKE, KDF after ECDH, ECIES | not built | HPKE needs DHKEM over P-256 or X25519 plus labeled HKDF; the primitives exist (`x25519_agree`, `hkdf_*`, AEAD suites) but the suite plumbing and the RFC 9180 vectors were not typed |
| std-crypto-dh-ecc-library#2.1 to 2.4 | Weierstrass curves, Ristretto255, pairings, named curve table | not built | P-256, P-384, secp256k1: moduli exist in `math_rng` (`MR_P256`, `MR_N256`, `MR_P256K1`, `MR_N256K1`); the point arithmetic and ECDSA with RFC 6979 are not built (no time left in this wave; the slow `bn_reduce_ct` multiplier makes them correct but slow). P-384 needs its own field. Pairings: not built |
| std-crypto-dh-ecc-library#2.5 | Ed25519 point decompression, birational map | done | `ed_pt_decode` (RFC 8032 5.1.3), `ed25519_pk_to_x25519`, `x25519_to_ed25519_pk`, seal vectors. Elligator 2: not built |
| std-crypto-dh-ecc-library#3.1 | ECDSA (RFC 6979) | not built | see 2.1 |
| std-crypto-dh-ecc-library#3.2 | EdDSA | subset | Ed25519, Ed25519ctx, Ed25519ph done (RFC 8032 7.1 vectors, openssl cross-check of keys, signatures, ph and ctx with contexts up to 255 bytes, flipped signature and message). Ed448 not built (Fp448) |
| std-crypto-dh-ecc-library#3.3 to 3.5 | Schnorr, MuSig2, FROST, ECVRF | not built | |
| std-crypto-dh-ecc-library#4 | constant-time ECC `$stmac` | blocked-by-rung | |
| std-crypto-dh-ecc-library#5, 6 | PyCA surface, errors, edge cases | subset | statuses of crypto_core; serialization formats (PKCS8, SPKI) are in `x509_pki` |

## Constant-time review notes and the limits of the language

* The X25519 ladder runs all 255 iterations with `fe25519_cswap` (masks); the field is `fe25519_*` of math_rng (fixed loops over limbs, carries through `ct_lt_u64`). Inversion and the square root exponent are public constants.
* Ed25519 signing: the base point multiplication is a fixed 256 step double-and-add with the complete unified addition law and a masked select (`ct_select_limbs_u64`); the nonce `r`, the scalar `a` and `k * a` never select a branch or an address. Reduction uses `bn_reduce_ct` (shift and subtract, fixed iterations).
* Verification, decompression and the small order test handle public data and branch freely.
* The language has no volatile access or taint checker: constant time is by construction and review only (see `crypto_core/GAPS.md`); wipes are plain stores.

## Rigorous tests still to write (separate pass)

Wycheproof-style X25519 and Ed25519 tables (all small-order points, non-canonical encodings, S >= L variants, malleability), fuzzed signatures, many-seed openssl cross-checks beyond the current 24, RFC 8032 1024-byte vector, conversion checks on random points, mutation table growth.
