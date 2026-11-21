# primitives: gaps

## hashing and key derivation (parts `hash_alg`, `hash_argon_kdf`, `hash_blake2`, `hash_errors`, `hash_hmac`, `hash_kdf`, `hash_keccak`, `hash_otp`, `hash_scrypt`, `hash_sha1`, `hash_sha_ext`)

Status words as in `std/core/hash/GAPS.md`: `done`, `subset`, `blocked-by-rung`, `blocked-by-oracle` (writable but no independent oracle exists on the host, so it is not shipped untested), `not built`, `informative`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-primitives-library#1.0 | core classes | subset | `HashAlg`, streaming `HashCtx`, one shot, `Blake3Hasher` (blocked-by-oracle: no BLAKE3 tool or vector file on the host; `HashAlg::Blake3_256` returns `CRYPTO_REASON_UNSUPPORTED_HASH`), `Shake256Xof` (as `shake_init`/`keccak_absorb`/`keccak_squeeze`), `Poseidon2Hash` (needs the field arithmetic of dh_ecc/zk), `MerkleTree` (not built, see 1.6) |
| std-crypto-primitives-library#1.1 | execution classes | informative | all calls are COMPUTE; `_async` forms need the async gate; the state wipe is an ordinary store loop (see crypto_core GAPS.md) |
| std-crypto-primitives-library#1.2 | algorithm parameter table | subset | SHA-1 (legacy), SHA-224, SHA-256, SHA-384, SHA-512, SHA-512/256, SHA-512/224, SHA3-224/256/384/512, Keccak-256, BLAKE2s-256, BLAKE2b-512: known answer and cross-checked against openssl and b2sum for lengths 0..300 and the block boundaries, and the million `a` messages. `Blake3_256` blocked-by-oracle. `SM3`, `Ripemd160`, `MD5` not built (`$cap_crypto_legacy` gates have no capability system yet). `StreamingHashExt` clone is a struct copy (`c2 <- c1`), reset is `hash_ctx_init` |
| std-crypto-primitives-library#1.3 | SHA-3 family, cSHAKE, KMAC, TupleHash, ParallelHash, KangarooTwelve | subset | SHAKE128/256 (incremental squeeze), cSHAKE128/256, KMAC128/256 including XOF mode, verified with openssl KMAC. `TupleHash`, `ParallelHash`, `KangarooTwelve`, `TurboShake` are blocked-by-oracle (no host implementation, sample files not available) and use the same sponge; add them with the NIST sample files |
| std-crypto-primitives-library#1.4 | BLAKE2 and BLAKE3 | subset | BLAKE2b (1..64 byte digests) and BLAKE2s (1..32), keyed. Not built: salt, personalisation, tree parameters (`Blake2Params`), BLAKE3, Bao |
| std-crypto-primitives-library#1.5 | ZK friendly hashes | blocked-by-rung | Poseidon2, MiMC, Rescue-Prime need field arithmetic over BN254 and BLS12-381 (dh_ecc, zk_mpc_fhe) |
| std-crypto-primitives-library#1.6 | Merkle trees | not built | integer only (SHA-256 over RFC 6962 prefixes), no host oracle for RFC 6962 trees; the hash primitive it needs is present |
| std-crypto-primitives-library#1.7 | worked example | blocked-by-rung | classes, lists, `$test` forms |
| std-crypto-primitives-library#2.0 | MAC core classes | subset | `Hmac` and `verify_ct` done (SHA-1, SHA-2, SHA-3, BLAKE2 digests), `Kmac256` done (`kmac`). `Poly1305` and `AesCmac` belong to `symmetric`; `SipHash24` is `hash_siphash24` in `std/core/hash` |
| std-crypto-primitives-library#2.1 | MAC parameter table | subset | HMAC tag truncation rule (tag at least max(8, digest/2)) in `hmac_verify_ct`; BLAKE2 keyed mode done; `hmac_verify_multi`, `gmac`, `truncate_tag` not built |
| std-crypto-primitives-library#2.2 | rotating key cookie example | blocked-by-rung | |
| std-crypto-primitives-library#3.0 | KDF core classes | subset | `Hkdf`, `Pbkdf2`, `Scrypt`, `Argon2` (Argon2d, Argon2i, Argon2id with secret and associated data) done and cross-checked; PHC string forms (`hash_encoded`, `verify_encoded`) not built (string formatting); Shamir sharing not built |
| std-crypto-primitives-library#3.1 | KDF execution classes | informative | cooperative `$yield` checkpoints and `_async` forms need the async gate |
| std-crypto-primitives-library#3.2 | HKDF, TLS 1.3 helpers, SP 800-108 | subset | `expand_label`, `derive_secret` done (cross-checked with openssl TLS13-KDF); `extract_then_expand_async`, `Kbkdf` not built |
| std-crypto-primitives-library#3.3 | password hashing | subset | PBKDF2 with OWASP floor check, scrypt, Argon2 done; bcrypt, Balloon not built (bcrypt: no host oracle besides openssl passwd -bcrypt absent; BcryptKdf needs it) |
| std-crypto-primitives-library#3.4 | Shamir secret sharing | not built | needs the random source and GF(256) tables; no host oracle |
| std-crypto-primitives-library#3.5 | login example | blocked-by-rung | PHC strings, classes |
| std-crypto-primitives-library#4 | `$stmac` state machine | blocked-by-rung | rung 7 |
| std-crypto-primitives-library#5 | PyCA, hashlib parity, MAC, KDF, two factor | subset | the algorithms of A to D are the ones above under the names of this module; `Hashlib::new("name")` string dispatch is not provided (typed `HashAlg`); `ConcatKDF`, `X963KDF`, `KBKDF`, CMAC, KMAC128 class form not built; section E: HOTP and TOTP generate and verify done (RFC 4226 appendix D, RFC 6238 appendix B values), provisioning URIs not built |
| std-crypto-primitives-library#6.1 | `HashKdfError` | done | all 20 band members as `HK_E_*` constants, `hk_error_name`; `WeakAlgorithmDisabled` and `DomainTagInvalid` are defined but no function returns them yet (policy gates and TurboShake are not built) |
| std-crypto-primitives-library#6.2 | ownership and thread safety | informative | |
| std-crypto-primitives-library#6.3 | parameter policy and edge cases | subset | empty input, `hkdf` zero length, empty salt, PBKDF2 and Argon2 floors as explicit checks |
| std-crypto-primitives-library#6.4 | additional APIs | not built | see the rows above |
| std-crypto-primitives-library#6.5 | cross language mapping | informative | |
| std-crypto-primitives-library#6.6 | KAT, property and benchmark guidance | subset | RFC 5869 A.1 and A.3, RFC 6070, RFC 7914 (the first three), RFC 9106 (all three variants), FIPS 180-4 and FIPS 202 samples, NIST SP 800-185 cSHAKE and KMAC samples, RFC 4231 and 2202 cases 1 and 2 in `vectors`; the long tables are cross-checks with openssl; CAVP files and Wycheproof are not on the host |
| std-crypto-primitives-library#6.7 | migration table | informative | |
| std-crypto-primitives-library#6.8 | not provided | informative | |

Names of the document's `$export` list that this module does not define and why: HashAlg done; StreamingHash (as `HashCtx`), Blake3Hasher (blocked-by-oracle), Shake256Xof, Poseidon2Hash (blocked-by-rung), MerkleProof, MerkleTree (not built), Hmac, Kmac256, Poly1305 and AesCmac (symmetric), SipHash24 (std/core hash), Hkdf, Argon2Variant, Argon2, Pbkdf2, Scrypt, SecretShare, ShamirSecretShare (not built), HashAlgorithm, ExtendableOutputFunction, HashContext, Hash, XOFHash (traits, rung 3a), SHA1 to SHAKE256 and BLAKE2b, BLAKE2s (functions of the same names in lower case), SM3, MD5 (not built), Hashlib (string dispatch not provided), HMAC, CMAC, Kmac128, KeyDerivationFunction, PBKDF2HMAC, Argon2id, HKDF, HKDFExpand, ConcatKDFHash, ConcatKDFHMAC, Mode, CounterLocation, KBKDFHMAC, KBKDFCMAC, X963KDF, BcryptKdf, BalloonHash, HOTP, TOTP, StreamingHashExt, Ripemd160, Shake128Xof, TupleHash, ParallelHash, KangarooTwelve, TurboShake, Blake2Params, Blake2bParam, Blake3Ext, Blake3Reader, Bao, ZkField, ZkHash, ConsistencyProof, MerkleTreeExt, MacExt, HkdfExt, KbkdfMode, Kbkdf, Argon2Policy, Argon2Ext, ScryptExt, Bcrypt, Pbkdf2Ext, ShamirExt, the `$state_hash_*` structs and CryptoHashKdfStateMachine (state machines, rung 7).

### Constant-time review notes and the limits of the language

* SHA-1, SHA-2 (core), SHA-3, BLAKE2 and HMAC have data independent control flow and memory access: message and key bytes only enter arithmetic, rotations and XORs. The one table lookup indexed by data is the BLAKE2 sigma schedule, indexed by the round and position only (public). `hmac_verify_ct` compares with `constant_time_compare`.
* Argon2d, the data dependent slices of Argon2id and scrypt's ROMix index memory with secret derived values by design of the algorithms (the document marks them COMPUTE, not constant time); Argon2i and the first half of the first pass of Argon2id are data independent.
* Division and modulo: `%` appears only on public values (counts, lengths, `lanes`) except `hotp_generate`, where `bin % 10^digits` divides a secret derived 31 bit value by a public constant (the OTP is revealed to the verifier anyway). `hotp_verify` compares candidates with `ct_eq_u64`.
* No volatile accesses: the wipes (`secure_zero_*`, `keccak_wipe`, the contexts after `final`) are plain stores; the bootstrap compiler keeps them (no dead store elimination); an optimising backend needs the `$secure_zero` form (compiler request).
* Stack copies of keyed contexts (`h <- base` in HKDF, PBKDF2) are wiped only through the final of each copy; the `base` context keeps the keyed pads until the function returns and is not zeroed field by field (limit: no destructor form). The PBKDF2 and HKDF `acc`, `t` arrays are wiped.

## big numbers, fields, random generators (parts `number_bignum`, `number_chacha_rng`, `number_errors`, `number_field`)

Status words as in `std/core/hash/GAPS.md`: `done`, `subset`, `blocked-by-rung`, `blocked-by-gate`, `blocked-by-oracle`, `not built`, `informative`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-primitives-library#8.1 | `CtBigUint[LIMBS]` | subset | limb slice functions: construction, conversion, add, subtract, compare, select, swap, 64 by 64 schoolbook product, reduction, modular add/sub/neg/mul/pow/inverse for primes, variable time divide, bit length, compare; cross-checked with bc. Not built: `widen/narrow` (generics), `square_wide` speed variant, `shl_ct`/`shr_ct`, Karatsuba, `inv_mod_divstep` (Bernstein-Yang for composite odd moduli), `gcd_vartime`, `random_below` is `rng_random_below` |
| std-crypto-primitives-library#8.2 | Montgomery and Barrett contexts | not built | `ModCtx` and `BarrettCtx` (Montgomery CIOS, precomputed R^2 and n0): the reduction here is shift and subtract (fixed iterations, correct and constant time, slower: about 20k word operations per 256 bit product). The named field `Fp25519` has the fast fold |
| std-crypto-primitives-library#8.3 | inversion and exponentiation | subset | fixed exponent Fermat inversion (`fe25519_inv`, `bn_mod_inv_prime`), full-bit exponent ladder style `bn_mod_pow` (every bit squares, multiplies and selects). `pow_window`, divstep, CRT exponent not built |
| std-crypto-primitives-library#8.4 | text helpers | not built | hex and decimal text conversion of big integers (the ct hex codec of crypto_core covers bytes) |
| std-crypto-primitives-library#8.5 | RSA style example | blocked-by-rung | needs 2048 bit widths above `BN_MAX_LIMBS` (16 limbs = 1024 bits) and Montgomery |
| std-crypto-primitives-library#9.1 | `PrimeField` | not built | trait |
| std-crypto-primitives-library#9.2 | named fields | subset | `Fp25519` (`fe25519_*`, fast fold) done; the moduli of `Fq25519`, secp256k1 (p and n), P-256 (p and n) are limb constants verified from their definitions (`constants_check.sh`), generic modular arithmetic over them is `bn_mod_*`. P-384, P-521, Fp448, BLS12-381, BN254, Kyber, Dilithium, Goldilocks, BabyBear, Mersenne31 not built (no consumer yet; each needs its own oracle values) |
| std-crypto-primitives-library#9.3 to 2.6 | extension towers, binary fields, batch inversion, NTT | not built | pairing and lattice consumers are not built |
| std-crypto-primitives-library#9.7 | primality | not built | Miller-Rabin and Baillie-PSW need widths above 16 limbs for RSA sizes; the primitives exist for smaller widths |
| std-crypto-primitives-library#10 | `secrets` parity | subset | `secrets.token_bytes` is `crypto_random_fill` on `rng_source_os`; `randbelow` is `rng_uniform_u64`/`rng_random_below`; `token_hex`, `token_urlsafe`, `choice`, `sample` compose these with the crypto_core codecs (not wrapped) |
| std-crypto-primitives-library#11.1 | traits | subset | `RandomSource` record of crypto_core (interface only; `SeedableRng` is `rng_chacha_seed`) |
| std-crypto-primitives-library#11.2 | `OsCsprng` | subset | `rng_os_fill` calls getrandom(2) with `$sys_call` (flags 0: blocks until the pool is seeded; EINTR is repeated; a short read continues; any other failure wipes the buffer and returns `MR_E_ENTROPY_UNAVAILABLE`). `RDSEED`/`RNDR` mixing, `_async` forms: blocked-by-gate (raw system call form, `cpuid`/instruction intrinsics; request rows in `tests/tools/compiler_requests.table`). `fill_nonzero` is `crypto_random_nonzero`, `uniform_range_u64` is `rng_uniform_u64`, `shuffle` needs generics |
| std-crypto-primitives-library#11.3 | SP 800-90A DRBGs | blocked-by-oracle | CTR_DRBG, HMAC_DRBG and Hash_DRBG are writable (hash_kdf has HMAC) but the host has no CAVP vector source or tool; not shipped untested. `rfc6979_nonce` likewise (needs the RFC 6979 appendix vectors typed in) |
| std-crypto-primitives-library#11.4 | `ChaCha20Rng`, `ReseedingCsprng` | subset | `ChaChaRng` with 20, 12 and 8 rounds (20 rounds cross-checked against openssl chacha20 through a shell model of the key erasing generator; the 8 and 12 round blocks against the reference all zero vectors), seed and stream selection, wipe. `set_word_pos`/`get_word_pos` (u128), `ReseedingCsprng`, fork and snapshot detection: not built |
| std-crypto-primitives-library#11.5 | entropy sources, conditioning, SP 800-90B tests | not built | jitter and hardware sources need timing and instruction intrinsics; the health tests are writable but have no host oracle |
| std-crypto-primitives-library#11.6 | SP 800-90C | not built | |
| std-crypto-primitives-library#11.7 | distribution helpers | subset | `uniform_below` (`rng_random_below`) done; Gaussian and CBD samplers belong to the lattice consumers |
| std-crypto-primitives-library#11.8, 4.9 | DRBG lifecycle, pipeline example | blocked-by-rung | `$stmac`, async pipelines |
| std-crypto-primitives-library#12 | `$export` manifest | blocked-by-rung | export lists are rung 4a |
| std-crypto-primitives-library#13 | `MathRngError` | done | all 20 band members as `MR_E_*` constants (those no function returns yet are listed in INTERFACES.md only by band) |
| std-crypto-primitives-library#14 | ownership, edge cases, platform notes | subset | `bound` zero and divide by zero tested; `fork` and `fips` rows need the platform gate |
| std-crypto-primitives-library#15, 9 | cross language map, KAT guidance | subset | known answers: RFC 8439 2.3.2 and the zero blocks, the moduli; property and cross-check tables in `tests/stdlib/crypto/rng` |

### Constant-time review notes and the limits of the language

* `bn_*` and `fe25519_*` loops run over public widths; carries are computed with `ct_lt_u64`; selections use masks (`ct_select_limbs_u64`); the 64 by 64 product is `hash_mul128` (four 32 bit multiplies, no branch). `bn_reduce_ct` branches on nothing: each of the `64 * wide.len` iterations shifts, subtracts and selects. `bn_mod_pow` processes every exponent bit with the same operations and a select, so the exponent may be secret; its cost is the reduction cost times 2 per bit.
* `fe25519_inv` and `bn_mod_inv_prime` branch or select on bits of the public exponent `p - 2`, never on the operand.
* `rng_uniform_u64` divides a public bound (`%` by the bound, rejection threshold): the dividend is the random draw, which is secret only until it is returned, and the threshold depends on the public bound only.
* `ChaChaRng`: the chain of keys is the only secret state; each refill overwrites the key before the output is released and consumed bytes are zeroed, so a later state disclosure does not reveal earlier output.
* The language offers no volatile access: wipes are plain stores (kept by the bootstrap compiler, which has no dead store elimination).

## symmetric ciphers and authenticated encryption (parts `cipher_aes`, `cipher_aes_aead`, `cipher_aes_modes`, `cipher_chacha`, `cipher_chacha_aead`, `cipher_poly_mac`)

Status words as in `std/core/hash/GAPS.md`: `done`, `subset`, `blocked-by-rung` (language feature missing), `blocked-by-gate` (compiler gate or system call form missing), `blocked-by-oracle`, `not built`, `informative`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-primitives-library#18 | parameter and limit table | subset | ChaCha20-Poly1305, XChaCha20-Poly1305, AES-GCM (nonces of any length), AES-CCM, AES-SIV (CMAC-SIV), AES-CTR, CBC, XTS, KW, KWP, XSalsa20 secretbox built. Not built: AES-GCM-SIV (RFC 8452), OCB3, AEGIS, Ascon, FF1 (each needs its own independent vectors; no host oracle) |
| std-crypto-primitives-library#19 | traits and contexts | subset | `AeadSuite` interface of crypto_core; key objects, `CipherContext`, streaming contexts, `AeadAlg` enum not built (classes, traits, generics) |
| std-crypto-primitives-library#20 | AEAD | subset | detached one shot forms, see the table above; `*_async` twins blocked-by-gate; segmented `StreamSealer`/`StreamOpener` is the seal library's segment AAD plus `xchacha_poly_*` (reproduced in `tests/stdlib/crypto/dh_ecc/seal_vectors`) |
| std-crypto-primitives-library#21 | block algorithms, legacy ciphers | subset | AES-128/192/256 done; Camellia, ARIA, SM4, 3DES, Blowfish not built (no host oracle for Camellia/ARIA/SM4 in `openssl enc` of this host was exercised; deliberately left out rather than shipped untested). CFB, OFB: not built |
| std-crypto-primitives-library#22 | XTS, key wrap, FPE, padding | subset | XTS (ciphertext stealing, K1 != K2 check), KW, KWP, PKCS7 done; FF1 not built |
| std-crypto-primitives-library#23 | stream ciphers, SecretBox, segmented streams | subset | ChaCha20, XChaCha20, HChaCha20, Salsa20, XSalsa20, HSalsa20, `xsalsa_secretbox_*` (messages up to 2016 bytes: the message is staged in a fixed 2 KiB buffer); `SecretStream` not built |
| std-crypto-primitives-library#24 | Fernet | not built | needs a base64url codec with padding rules and a clock |
| std-crypto-primitives-library#25 | nonce policy, `NonceGuard`, key commitment | not built | classes and state machines; the caller owns nonce uniqueness |
| std-crypto-primitives-library#26 | VAES/PCLMUL pipeline | blocked-by-gate | needs instruction intrinsics and `cpuid` |
| std-crypto-primitives-library#27 | errors | subset | the crypto_core codes are used (`CipherError` band not duplicated) |
| std-crypto-primitives-library#28 | safety rules | subset | verify before decrypt for every AEAD except CCM; wipes on failure; length checks first |
| std-crypto-primitives-library#29 to 15 | examples, cross language map, tests, export manifest | informative / blocked-by-rung | export lists are rung 4a |

### Constant-time review notes and the limits of the language (side channels, stated plainly)

* AES has no lookup table: the S-box is the arithmetic inverse in GF(2^8) followed by the affine map, computed with masks and fixed loops (`aes_gmul`, `aes_inv_gf`). No memory address and no branch depends on key, plaintext or state. It is slow (roughly two hundred word operations per S-box byte) and is NOT bitsliced; it does not claim resistance to power, electromagnetic or fault attacks, and the compiler is trusted to emit the expressions as written (no secret dependent jump is generated by the bootstrap compiler, review level guarantee only, as in `core/GAPS.md`).
* GHASH multiplies by shifting and masked xor over all 128 bits, no table. CMAC, CCM and SIV use the same block function. PKCS7 unpadding examines the last 16 bytes with masks and reports a single error.
* ChaCha and Poly1305 are additions, rotations, xors and 26 bit limb products: no branch or address depends on a secret. Poly1305 final reduction uses a mask select.
* Tag comparisons use `constant_time_compare`; lengths are public.
* Wipes are plain stores (the bootstrap compiler does no dead store elimination); stack temporaries are wiped by the function that created them.
* CCM open is two pass by construction (the MAC covers the plaintext): the plaintext is written to the caller's buffer first and wiped on failure. Callers that must never hold unauthenticated plaintext in a long lived buffer pass a scratch buffer.
* Counter and nonce policy is not enforced: `chacha20_xor` reports `CRYPTO_E_NONCE_EXHAUSTED` for the 32 bit counter, nothing else.

### Rigorous tests still to write (separate pass)

Fuzz and long-message differential runs of every mode against openssl (lengths 0 to 5000, counters near wrap), Wycheproof-style AEAD tamper tables (every tag and ciphertext byte), GCM/CCM edge parameters (nonce 1 byte, aad above 65280), SIV with two components and multi-block messages, timing-independence review checks, mutation table growth.

## key agreement and elliptic curves (parts `curve_edwards`, `curve_montgomery`)

Status words as in `std/core/hash/GAPS.md`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-primitives-library#34.1, 1.2 | DH classes, execution classes | subset | `DhSuite` filler `x25519_dh_suite`; classes and async blocked-by-rung / blocked-by-gate |
| std-crypto-primitives-library#34.3 | FFDHE groups (RFC 7919) | not built | needs 2048 bit and larger moduli: `bn_*` is limited to 16 limbs (1024 bits) and has no Montgomery context |
| std-crypto-primitives-library#34.4 | X25519 / X448 | subset | X25519 done (RFC 7748 5.2 and 6.1 vectors, 1000 iteration vector, openssl cross-check, low order refusal). X448 not built: needs Fp448 (`math_rng` has no 448 bit field) |
| std-crypto-primitives-library#34.5 to 1.7 | HPKE, KDF after ECDH, ECIES | not built | HPKE needs DHKEM over P-256 or X25519 plus labeled HKDF; the primitives exist (`x25519_agree`, `hkdf_*`, AEAD suites) but the suite plumbing and the RFC 9180 vectors were not typed |
| std-crypto-primitives-library#35.1 to 2.4 | Weierstrass curves, Ristretto255, pairings, named curve table | not built | P-256, P-384, secp256k1: moduli exist in `math_rng` (`MR_P256`, `MR_N256`, `MR_P256K1`, `MR_N256K1`); the point arithmetic and ECDSA with RFC 6979 are not built (no time left in this wave; the slow `bn_reduce_ct` multiplier makes them correct but slow). P-384 needs its own field. Pairings: not built |
| std-crypto-primitives-library#35.5 | Ed25519 point decompression, birational map | done | `ed_pt_decode` (RFC 8032 5.1.3), `ed25519_pk_to_x25519`, `x25519_to_ed25519_pk`, seal vectors. Elligator 2: not built |
| std-crypto-primitives-library#36.1 | ECDSA (RFC 6979) | not built | see 2.1 |
| std-crypto-primitives-library#36.2 | EdDSA | subset | Ed25519, Ed25519ctx, Ed25519ph done (RFC 8032 7.1 vectors, openssl cross-check of keys, signatures, ph and ctx with contexts up to 255 bytes, flipped signature and message). Ed448 not built (Fp448) |
| std-crypto-primitives-library#36.3 to 3.5 | Schnorr, MuSig2, FROST, ECVRF | not built | |
| std-crypto-primitives-library#37 | constant-time ECC `$stmac` | blocked-by-rung | |
| std-crypto-primitives-library#38, 6 | PyCA surface, errors, edge cases | subset | statuses of crypto_core; serialization formats (PKCS8, SPKI) are in `x509_pki` |

### Constant-time review notes and the limits of the language

* The X25519 ladder runs all 255 iterations with `fe25519_cswap` (masks); the field is `fe25519_*` of math_rng (fixed loops over limbs, carries through `ct_lt_u64`). Inversion and the square root exponent are public constants.
* Ed25519 signing: the base point multiplication is a fixed 256 step double-and-add with the complete unified addition law and a masked select (`ct_select_limbs_u64`); the nonce `r`, the scalar `a` and `k * a` never select a branch or an address. Reduction uses `bn_reduce_ct` (shift and subtract, fixed iterations).
* Verification, decompression and the small order test handle public data and branch freely.
* The language has no volatile access or taint checker: constant time is by construction and review only (see `core/GAPS.md`); wipes are plain stores.

### Rigorous tests still to write (separate pass)

Wycheproof-style X25519 and Ed25519 tables (all small-order points, non-canonical encodings, S >= L variants, malleability), fuzzed signatures, many-seed openssl cross-checks beyond the current 24, RFC 8032 1024-byte vector, conversion checks on random points, mutation table growth.
