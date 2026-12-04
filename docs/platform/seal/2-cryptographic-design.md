# VETRA CODE SEALING: CRYPTOGRAPHIC DESIGN

- **NOTE**: This file fixes the cryptography of suite 1 (`VS1`): which primitive does what, why sign-then-encrypt was not chosen, the exact derivations, nonce and domain-separation rules, versioning and algorithm agility. Names of primitives, classes and error enums are **those of the std crypto documents** ([`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md), [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md), [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md), [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md)); nothing here invents a primitive.
- **NOTE (status)**: DESIGN. The test vectors of [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md) were computed with independent implementations; none of the Vetra code exists.
- **NOTE (honesty)**: the design uses one Ed25519 identity for both signing and (through a birational map) key agreement, as the owner requires. This is allowed and analyzed in the literature when domain separation is applied, but it is **dual use of a key**; Section 4.4 states the conditions and the optional separate-key profile (**R7-SEAL-11**).

## Table of Contents

1. [Suite 1 at a Glance](#1-suite-1-at-a-glance)
2. [Key Material and the 64-Byte Secret Form](#2-key-material-and-the-64-byte-secret-form)
3. [Signing: Ed25519 Pure](#3-signing-ed25519-pure)
4. [Ed25519 to X25519: the Birational Map and Clamping](#4-ed25519-to-x25519-the-birational-map-and-clamping)
5. [The Content Key and the AEAD](#5-the-content-key-and-the-aead)
6. [Key Wrapping to Recipients](#6-key-wrapping-to-recipients)
7. [Sign-Then-Encrypt Versus Encrypt-Then-Sign: the Decision](#7-sign-then-encrypt-versus-encrypt-then-sign-the-decision)
8. [Domain Separation, Key Ids, Nonces](#8-domain-separation-key-ids-nonces)
9. [Determinism and Reproducible Builds](#9-determinism-and-reproducible-builds)
10. [Versioning and Algorithm Agility](#10-versioning-and-algorithm-agility)
11. [Std API Mapping](#11-std-api-mapping)
12. [Cross-Links](#12-cross-links)

---

# 1. Suite 1 at a Glance

| Function | Primitive | Std name | Notes |
| :--- | :--- | :--- | :--- |
| signature | Ed25519 pure (RFC 8032), strict verification | `Eddsa` with `EddsaVariant::Ed25519Pure`, `Eddsa::verify_strict`, `Ed25519Signer`, `Ed25519PrivateKey`, `Ed25519PublicKey` | verification policy is `EddsaPolicy::Strict`, pinned |
| hash | SHA-256 | `HashAlg::Sha256`, `StreamingHash` | digests of manifest, sections, ciphertext; Ed25519 uses SHA-512 internally |
| KDF | HKDF-SHA256 (RFC 5869) | `Hkdf::extract`, `Hkdf::expand`, `Hkdf::derive` | all subkeys, wrap keys, commitments |
| key agreement | X25519 (RFC 7748) | `X25519::keygen`, `X25519::diffie_hellman` | recipient key derived from the Ed25519 key |
| key conversion | birational map and SHA-512 clamping | `Ed25519KeyExt::to_x25519_public`, `Ed25519KeyExt::to_x25519_private` | Section 4 |
| content AEAD | XChaCha20-Poly1305 | `XChaCha20Poly1305` (key 32, nonce 24, tag 16) | chosen over AES-256-GCM, Section 5.2 |
| randomness | OS CSPRNG | `OsCsprng` | content key, ephemeral keys, nonce prefixes |

Suite id `1` names exactly this set. The AEAD id `2` in the manifest equals `aead_alg: 2 = XChaCha20-Poly1305` of the checkpoint header ([`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) Section 5.2), so one AEAD numbering serves both.

---

# 2. Key Material and the 64-Byte Secret Form

## 2.1 What is stored

| Item | Size | Definition |
| :--- | :-: | :--- |
| seed | 32 B | uniformly random, from `OsCsprng`; the RFC 8032 "private key" |
| public key `A` | 32 B | `A = [a]B` compressed (little-endian `y`, bit 255 = sign of `x`) |
| secret-key form | 64 B | `seed || A` (the NaCl and libsodium layout) |
| `h` | 64 B | `SHA-512(seed)`; `a` is the clamped lower half, the upper half is the nonce prefix |

## 2.2 The "512-bit key" statement

The 64-byte secret form is 512 bits long. Ed25519 itself is a 256-bit scheme with about 128-bit security; the extra 32 bytes are the public key, not extra entropy. Documentation and tools must not describe it as 512-bit security. The owner's wording "512-bit private key" is satisfied by the storage form only.

## 2.3 Load-time check (mandatory)

On every load of a 64-byte form: derive `A'` from the first 32 bytes; compare with the last 32 bytes in constant time (`ConstantTime::bytes_eq`); on mismatch refuse the key and report `ERR_SEAL_KEYSTORE_UNAVAILABLE` with cause `ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE`. Signing code that trusts a caller-supplied public half can be driven to leak the seed; this check removes the opportunity.

## 2.4 Public key validation

A public key from outside (container, trust store, key bundle) is accepted only if it is a canonical point encoding (`y < 2^255 - 19`), decodes to a point on the curve, is not of small order (the eight torsion points), and `x = 0` does not carry the sign bit. Violations are `InvalidKey` (`E7005`) in the cause chain and `ERR_SEAL_CONTAINER_INVALID` outwardly when found in a container.

---

# 3. Signing: Ed25519 Pure

| Rule | Statement |
| :--- | :--- |
| variant | `Ed25519Pure` only; `Ed25519ph` and `Ed25519ctx` are not used (domain separation is done in the signed message, Section 8) |
| verification | `verify_strict`: canonical `S < l`, no small-order `A` or `R`, cofactored and cofactorless equations agreeing; verification libraries and Vetra must agree bit for bit, so the policy is pinned to `EddsaPolicy::Strict` and never `Zip215` |
| message | `M = DST || signed_bytes`, where `signed_bytes` is the manifest exactly as stored ([`3-container-format.md`](3-container-format.md) Section 4); the whole manifest is hashed by Ed25519 internally, so no pre-hash is needed (manifests are kilobytes) |
| determinism | Ed25519 signatures are deterministic; signing the same manifest twice gives the same bytes |
| multiple signatures | a container may carry several signature records (publisher, notary, organization, local endorsement); each is verified independently; policy decides how many and which roles are required |
| batch verification | allowed for performance (`Eddsa::verify_batch_async`) **only** as an accelerator whose negative result falls back to per-item strict verification; a positive batch result never replaces strict policy for a single container |

Countersignature (roles other than publisher) signs `DST_COSIG || role || signed_bytes || publisher_signature` so a countersignature cannot be detached and reattached to another publisher signature.

## 3.1 Hybrid signatures: suite 2

Suite `2` is suite 1 with one difference: signature id `2`, **Ed25519 and ML-DSA-87 together**. The manifest carries `suite = 2` and `algs = 01 01 02 02 01`; every other primitive and derivation is that of suite 1. It resolves the signature half of R7-SEAL-09; the wrap half stays reserved.

| Rule | Statement |
| :--- | :--- |
| signer | one installation seed `s` of 32 bytes ([`../../audit/installation-key.md`](../../audit/installation-key.md)). ML-DSA-87 key: `KeyGen(s)` (FIPS 204). Ed25519 seed: the first 32 bytes of `SHA-512("vetra-seal/v2/ed25519-from-installation\0" \|\| s)` |
| signer id | the first 32 bytes of `SHA-512("vetra-seal/v2/keyid\0" \|\| ed_public \|\| pq_public)`. Trust pins this id: both keys, never one |
| publisher message | `M = "vetra-seal/v2/manifest\0" \|\| ed_public \|\| pq_public \|\| manifest` |
| countersignature message | `M = "vetra-seal/v2/cosig\0" \|\| role \|\| ed_public \|\| pq_public \|\| manifest \|\| publisher_ed_signature \|\| publisher_pq_signature` (the keys of the countersigner) |
| Ed25519 | pure, over `M`; strict: canonical `S`, no small order `A` or `R` |
| ML-DSA | pure ML-DSA-87 over `M` with context `vetra-seal/v2/hybrid`, hedged |
| acceptance | **both** signatures verify; there is no mode that accepts one of them. A countersignature is accepted only when the publisher record it names also verifies over the same manifest; the verifier checks this itself |
| release | a signer releases a record only after it verifies |

**Suite 1 is not weakened.** A suite 1 container is verified exactly as before. A suite 2 signature cannot be moved into a suite 1 container: the Ed25519 message has another tag and covers a manifest that names suite 2. A verifier that does not implement suite 2 rejects it and never falls back to the Ed25519 half. The Ed25519 key of an installation seed is never published or trusted as a suite 1 key.

---

# 4. Ed25519 to X25519: the Birational Map and Clamping

## 4.1 Public key

Let `p = 2^255 - 19`. The Ed25519 public key encodes the Edwards `y` coordinate (little-endian, bit 255 is the sign of `x`). The corresponding Montgomery `u` coordinate on Curve25519 is

```text
u = (1 + y) / (1 - y)  mod p
```

computed with a field inversion (constant time for secret-derived inputs; public here). Steps:

1. Mask bit 255; read `y` as a 255-bit little-endian integer.
2. Reject `y >= p` (non-canonical).
3. Reject `y = 1` (the identity, denominator zero) and `y = -1` (order-2 point, `u = 0`); also reject every small-order point (Section 2.4).
4. Output `u` as 32 bytes little-endian; bit 255 is zero because `p < 2^255`.

The sign of `x` is discarded: `u(A) = u(-A)`, which is irrelevant for Diffie-Hellman. This is `Ed25519KeyExt::to_x25519_public` of the std DH/ECC document ("birational map `u = (1+y)/(1-y)`; rejects `y == 1`"); this set additionally requires the rejections of steps 2 and 3 through public key validation.

## 4.2 Private key

```text
h   = SHA-512(seed)                 (64 bytes)
sk  = h[0..32]                      (32 bytes)
sk[0]  &= 248                       (clear bits 0, 1, 2)
sk[31] &= 127                       (clear bit 255)
sk[31] |= 64                        (set bit 254)
```

`sk` is the X25519 secret scalar. It is **the same integer `a`** the Ed25519 signer uses (RFC 8032 Section 5.1.5), which is why `X25519(sk, 9)` equals `u(A)`. X25519 implementations clamp again internally; clamping is idempotent, so a stored scalar may be raw or clamped. This is `Ed25519KeyExt::to_x25519_private` ("`clamp(SHA-512(seed)[0..32])`"). The nonce-prefix half `h[32..64]` is never used for key agreement.

Consistency (checked in [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md) Section 3): for two RFC 8032 seeds, the X25519 public key computed from `sk` equals `u(A)` computed by the map.

## 4.3 Small-subgroup and zero-output checks

The ephemeral public key `E` received by a recipient must be rejected if `X25519(sk, E)` is all zero (`DhEccError::SmallSubgroup`, `E7472`), which covers all small-order inputs; the check is a constant-time OR fold over the 32 output bytes ([`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md) Section 1.4).

## 4.4 Dual-use conditions

Using one key for Ed25519 signing and for X25519 key agreement is permitted by the std API (the `dual_use` note of the DH/ECC document). The design relies on these conditions, all enforced:

| Condition | Enforcement |
| :--- | :--- |
| the two uses are domain separated | signing message prefix `vetra-seal/v1/...` and HKDF `info` prefix `vetra-seal/v1/wrap`; the same key is never used in another protocol |
| the sender side of key agreement is ephemeral | each wrap uses a fresh `e`; the long-term key is only the recipient's static share |
| the KDF binds both public values and the container | `salt = E || R`, `info` contains the manifest hash |
| no decryption oracle | an AEAD failure at the recipient is reported uniformly and never returns partial plaintext (`CipherError::TagMismatch`, `E7422`) |

An alternative profile with a **separate** X25519 encryption key pair published in the key bundle next to the Ed25519 key is **PENDING CONVENTION (R7-SEAL-11)**. Where policy requires "no dual use" (some compliance regimes), that profile is the one to select; the container format already allows it because the recipient key id is a hash of whatever public value the wrap used (Section 8.2).

---

# 5. The Content Key and the AEAD

## 5.1 The content key

A fresh random 256-bit **content key `K`** is generated per container (per seal operation) from `OsCsprng`. `K` is never reused across containers, never derived from the plaintext (except in deterministic mode, Section 9), and exists in clear only in the protected memory of the producer and of the seal agent. It is zeroized on drop (`Zeroizing`).

## 5.2 Choice of the AEAD

| Criterion | XChaCha20-Poly1305 | AES-256-GCM |
| :--- | :--- | :--- |
| nonce size | 192 bits | 96 bits |
| random nonces | safe indefinitely | safe only below about `2^32` messages per key |
| constant time without hardware | yes (ARX) | needs AES-NI or bitsliced code |
| misuse impact | nonce reuse is catastrophic but unlikely with 192-bit nonces | nonce reuse is catastrophic |
| std support | `XChaCha20Poly1305` (`seal_random_nonce`, `open_prefixed_nonce`) | `Aes256Gcm` |
| platform spread (targets without AES instructions) | good | poor on small cores |

**Decision**: XChaCha20-Poly1305 is the default and the only suite-1 AEAD. `Aes256Gcm` (AEAD id `1`) is reserved as an alternative for FIPS-only deployments (`ERR_REASONS_FIPS_REJECTED` situations); selecting it is a different suite (Section 10). Neither is key-committing; Section 7.3 adds an explicit key commitment.

## 5.3 Per-section keys and segments

```text
section_key   = HKDF-SHA256(salt = container_id, ikm = K,
                            info = "vetra-seal/v1/section" || u16le(section_id) || u16le(kind), L = 32)
segment size  = S = 2^seg_size_log2 bytes of plaintext (default 2^16 = 65536)
segments      = max(1, ceil(plain_len / S)); each is sealed separately
nonce(i)      = nonce_prefix(16 bytes, random per section) || u64le(i)        (24 bytes)
aad(i)        = "vetra-seal/v1/seg\0" || container_id(16) || u16le(section_id)
                || u64le(i) || u8(is_last) || u64le(plain_len)
sealed_seg(i) = XChaCha20-Poly1305-Seal(section_key, nonce(i), aad(i), plaintext_segment(i))
                (ciphertext of the same length followed by the 16-byte tag)
```

| Property | How it is obtained |
| :--- | :--- |
| distinct key per section | HKDF with `section_id` and `kind` in `info` |
| no nonce reuse | per-section random 128-bit prefix plus a strictly increasing 64-bit counter; keys are unique per container |
| reordering of segments | counter in the nonce and in the AAD |
| truncation or extension | `is_last` and `plain_len` in the AAD |
| cross-container splicing | `container_id` in the AAD, distinct keys |
| random access | segments are independent, so a section can be decrypted lazily and in parallel |

Cleartext sections (host stub, interface) are not encrypted; their `ct_sha256` equals `pt_sha256`, and they are covered by the manifest signature.

The std `StreamSealer` and `StreamOpener` (`StreamAlg::XChaCha20Poly1305Stream`) are a different internal framing and are **not** used; an implementation calls `XChaCha20Poly1305` once per segment. (`CipherError::CounterExhausted`, `E7424`, is unreachable: at most `2^64` segments per section.)

## 5.4 Compression Before Encryption

Ciphertext is incompressible, so any compression happens **before** encryption, never after. The order for a VBF payload is

```text
canonical VBF module  ->  per-section compression (VLZ with the reference encoder, as the VBF section flags define)  ->  stored module file
                      ->  segmenting  ->  AEAD (this section)  ->  ciphertext in the container
```

| Rule | Statement |
| :--- | :--- |
| who compresses | the VBF producer, inside the module: each VBF section may carry `comp = 2` (VLZ, required feature bit `VLZ`) or the older `comp = 1` (zstd, feature bit `ZSTD`) ([`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 7; the codec is [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) Section 9); the seal layer does not recompress the module |
| what the seal hashes | `pt_sha256` and `vbf_raw_size` cover the **stored** module bytes (as sealed); `vbf_core_hash` and `vbf_full_hash` are computed over the **raw** decompressed payloads by the VBF rules, so identity does not depend on whether sections are compressed |
| other sections | machine slices, source bundles and resources may be compressed by their producer with a pinned encoder before sealing; the container records no compression state for them (the format of the plaintext is the producer's), so a consumer decompresses after decryption and after the hash checks |
| determinism | the VLZ **reference encoder** is normative and fixes the stored bytes of a section byte for byte (greedy parse, canonical range-coder finish, [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) Section 9.7), so the plaintext frame bytes are reproducible and **no pinned third-party encoder library is needed**; a producer that uses another encoder (or the older zstd method, which still needs a pinned frame: no dictionary, content size present, checksum off, fixed level and encoder version) gives up byte reproducibility of the stored form and records the encoder in `toolchain_id` or `build_flags_sha256`; module **identity** stays reproducible regardless; sealed output is reproducible only with `--seal-deterministic` and the reference encoder (or a pinned encoder) |
| decompression bombs | the decompression ratio cap of VBF (1024) and the size limit `vbf_raw_size` are enforced **after** decryption and before allocation of the raw size; an authenticated container can still carry a hostile module, so the cap is mandatory |
| length leakage | ciphertext length reveals the compressed size of each section; this is accepted (no attacker-controlled plaintext is mixed with secrets, so compression-oracle attacks do not apply) |
| padding | none; segment sizes are public |

---

# 6. Key Wrapping to Recipients

## 6.1 Construction (explicit, ECIES-like)

For recipient Ed25519 public key `P` with converted X25519 public value `R = u(P)` (Section 4.1):

```text
e        = random 32 bytes (OsCsprng)                     (ephemeral secret, zeroized)
E        = X25519(e, 9)                                    (ephemeral public)
shared   = X25519(e, R); reject all-zero
prk      = HKDF-Extract(salt = E || R, ikm = shared)
okm      = HKDF-Expand(prk, info = "vetra-seal/v1/wrap\0" || u16le(suite_id)
                              || container_id || SHA-256(manifest_bytes), L = 56)
wrap_key = okm[0..32]
wrap_nonce = okm[32..56]                                   (24 bytes, deterministic is safe: the key is unique per e)
wrapped  = XChaCha20-Poly1305-Seal(wrap_key, wrap_nonce,
                                   aad = "vetra-seal/v1/wrapaad\0" || key_id(P), K)
           (32-byte ciphertext || 16-byte tag = 48 bytes)
```

The wrap record stores `key_id(P)`, `E` and `wrapped` ([`3-container-format.md`](3-container-format.md) Section 6). The recipient recomputes `shared = X25519(sk, E)` with its converted private scalar, derives the same `okm` and opens `wrapped`.

## 6.2 Properties

| Property | Statement |
| :--- | :--- |
| forward secrecy against the sender | the sender erases `e`; the sender cannot decrypt the wrap later |
| no forward secrecy against the recipient | by nature: the recipient's long-term key opens every wrap ever made to it (store-and-forward model) |
| binding to the container | `container_id` and the manifest hash are in `info`; a wrap cannot be moved to another container |
| authenticity of the wrap | none by itself: anyone who knows `P` can create a wrap; authenticity of **content** comes from the manifest signature and the key commitment |
| recipient privacy | `key_id` is a hint in clear; a container does not hide which keys can open it (a "hidden recipient" variant is out of scope) |
| rewrapping | a holder of `K` can add wraps without the publisher key, because wraps are outside the signed bytes; this is how re-sharing works ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 7) |

## 6.3 HPKE alternative

RFC 9180 HPKE Base mode with `DHKEM(X25519, HKDF-SHA256)`, `HKDF-SHA256` and `ChaCha20Poly1305` (the std `HpkeContext::default_suite`) is a standard construction of the same shape. Suite 1 uses the explicit construction above because every step is reproducible with common primitives for the test vectors. A wrap algorithm id `2` for HPKE Base and a hybrid post-quantum wrap with `X25519MlKem768` (`MlKem`) are reserved: **PENDING CONVENTION (R7-SEAL-09)**.

---

# 7. Sign-Then-Encrypt Versus Encrypt-Then-Sign: the Decision

## 7.1 The two orders

| Order | Meaning | Known weakness |
| :--- | :--- | :--- |
| sign-then-encrypt | signature over plaintext, then encrypt both | the signature is hidden, so intermediaries cannot verify before decrypting; a recipient can re-encrypt the signed plaintext for a third party (surreptitious forwarding) |
| encrypt-then-sign | encrypt, then sign the ciphertext | the signature does not mention the plaintext, so an attacker can strip it and re-sign the same ciphertext as their own |

## 7.2 Decision

**Encrypt, then sign a manifest that commits to both.** The signed bytes are the canonical manifest, which contains

1. the SHA-256 of every **ciphertext** section (`ct_sha256`) and every **plaintext** section (`pt_sha256`),
2. the lengths of both,
3. the **key commitment** `key_commit`,
4. identity (container id, product id, version, release counter), target list, algorithms, and VBF facts.

| Requirement | How the choice meets it |
| :--- | :--- |
| verify before decrypting (the owner: check the signature "and only then" run) | the signature is over cleartext data; any tool, mirror or registry verifies without a key |
| intermediaries can verify without being recipients | same reason |
| stripping and re-signing is detected | the attacker cannot produce a manifest naming a different `pt_sha256` set that also matches the ciphertext without `K`, and a recipient checks `pt_sha256` after decryption |
| surreptitious forwarding | the signer's key is bound to the plaintext hashes and to `container_id`; a recipient who re-encrypts the same plaintext for a third party produces a container whose signature does not verify |
| substitution of ciphertext | `ct_sha256` in the signed manifest |
| wrap tampering | a wrap that does not open the signed ciphertext fails AEAD and fails the key commitment |

## 7.3 Key commitment

XChaCha20-Poly1305 is not key-committing: a ciphertext can be crafted that decrypts under two keys. A recipient checks

```text
key_commit = HKDF-SHA256(salt = container_id, ikm = K, info = "vetra-seal/v1/commit", L = 32)
```

against the signed value **before** decrypting any section. A wrap carrying a different key is rejected with `ERR_SEAL_DECRYPT_FAILED` (cause `ERR_CRYPTO_VERIFICATION_FAILED`).

## 7.4 Order of checks

The verification order is fixed: structure, signature, trust, policy, **then** wrap opening, key commitment, ciphertext hashes, AEAD, plaintext hashes ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 3). Decryption never starts on a container whose signature has not been verified under a trusted key.

---

# 8. Domain Separation, Key Ids, Nonces

## 8.1 Domain separation tags

All tags are ASCII, end with a NUL byte (`\0`) where they prefix a message, and begin with `vetra-seal/v1/`.

| Use | Tag (bytes before the data) |
| :--- | :--- |
| manifest signature message | `vetra-seal/v1/manifest\0` |
| countersignature message | `vetra-seal/v1/cosig\0` |
| key certificate signature | `vetra-seal/v1/keycert\0` |
| revocation list signature | `vetra-seal/v1/revoke\0` |
| local endorsement of a committed artifact | `vetra-seal/v1/endorse\0` |
| key id derivation | `vetra-seal/v1/keyid\0` |
| HKDF `info`: section key | `vetra-seal/v1/section` (followed by two `u16le`) |
| HKDF `info`: key commitment | `vetra-seal/v1/commit` |
| HKDF `info`: wrap | `vetra-seal/v1/wrap\0` |
| AEAD AAD: segment | `vetra-seal/v1/seg\0` |
| AEAD AAD: wrap | `vetra-seal/v1/wrapaad\0` |
| cache key | `vetra-seal/v1/cachekey\0` |

A new protocol version uses `vetra-seal/v2/` and never reuses a tag with different meaning.

## 8.2 Key ids

```text
key_id(P) = SHA-256("vetra-seal/v1/keyid\0" || P)[0..16]      (16 bytes; P = 32-byte Ed25519 public key)
fingerprint(P) = SHA-256("vetra-seal/v1/keyid\0" || P)         (32 bytes, shown to humans as hex groups)
```

The 16-byte `key_id` is only a **lookup hint** (wrap records, trust store index). A trust decision always compares the full 32-byte public key. Collisions of `key_id` therefore cannot create trust, at worst a failed AEAD open.

## 8.3 Nonce rules (summary)

| Nonce | Rule |
| :--- | :--- |
| segment nonce | 16-byte random per-section prefix plus `u64le` counter; unique per `(section_key, segment)` |
| wrap nonce | derived by HKDF from a fresh ephemeral; unique with the key |
| `NonceGuard` | not needed: no key is used with a random 96-bit nonce; the std `NonceGuard` may still be wired as a defense in depth |
| prefix generation | `OsCsprng`; on `ERR_CRYPTO_ENTROPY_FAILURE` (`E7025`) the seal operation fails, it never falls back to a weaker source |

---

# 9. Determinism and Reproducible Builds

Random content keys make ciphertext differ between two seals of identical plaintext; the **plaintext hashes** in the manifest are identical when the build is deterministic ([`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) Section 2.10, `--deterministic`, `SOURCE_DATE_EPOCH`). The reproducibility contract is therefore on plaintext, verified by `vetra seal verify --plaintext-hashes` for a holder of a key.

Optional **deterministic sealing** (`--seal-deterministic`, flag bit `DETERMINISTIC`) derives, instead of drawing randomness:

```text
K            = HKDF-SHA256(salt = publisher_seed_derived_secret, ikm = manifest_without_ct_fields, info = "vetra-seal/v1/detkey", L = 32)
nonce_prefix = HKDF-Expand(..., info = "vetra-seal/v1/detnonce" || section_id, L = 16)
```

where the publisher secret is `HKDF(h[32..64] of the seed hash, "vetra-seal/v1/detroot")` (never the signing scalar). Equal inputs give byte-identical sealed output; the cost is that equality of plaintext across containers is observable. It is off by default and recorded in the flags (**R7-SEAL-18**).

---

# 10. Versioning and Algorithm Agility

| Mechanism | Rule |
| :--- | :--- |
| `suite_id` (u16) | names a complete algorithm set; suite 1 = Ed25519 / SHA-256 / HKDF-SHA256 / X25519 / XChaCha20-Poly1305; unknown suite is rejected (fail closed) with `ERR_SEAL_UNSUPPORTED_SUITE`; a verifier never "tries the next suite" |
| per-algorithm ids in the manifest | hash, kdf, aead, signature, wrap ids are signed; their values must equal the suite's definition; this keeps the table extensible (for example a suite that pairs Ed25519 with ML-DSA hybrid signatures) |
| `format_major.minor` | major changes break parsing; minor adds only ignorable manifest tags (`>= 0x8000`) and sections with the `ignorable` flag |
| downgrade resistance | the suite and all algorithm ids are inside the signed bytes; policy `seal.min_suite` sets a floor; accepting an older suite requires an explicit policy entry; a container cannot lower its own requirements |
| multiple signatures | a suite transition may carry two signature records (old and new algorithm); a verifier in strict mode requires the signature of its minimum suite |
| unknown critical tag | manifest tags below `0x8000` that a parser does not know make the container invalid (`ERR_SEAL_CONTAINER_INVALID`); tags from `0x8000` are ignorable but still signed |
| post-quantum | hybrid signatures and wraps are reserved (**R7-SEAL-09**); `MlDsa` and `MlKem` exist in `$std::crypto::pq` |

---

# 11. Std API Mapping

The signing, wrapping and AEAD operations of suite 1 expressed with std names. (The module name `$std::crypto::seal` is a proposal, **R7-SEAL-13**; every call inside it is an existing std call.)

```vetra
at $env:$path::$default <- "std.crypto" get .

$fn: "seal_wrap_content_key"(&$buf[u8, 32] recipient_ed_pub, &$buf[u8, 32] content_key, &$buf[u8, 16] container_id, &$buf[u8, 32] manifest_sha256, &mut OsCsprng rng) -> Result[$buf[u8], DhEccError] {
    $var: $buf[u8, 32] r_u <- Ed25519KeyExt::to_x25519_public(recipient_ed_pub)?;
    $var: (Zeroizing[$buf[u8, 32]] e_sk, $buf[u8, 32] e_pub) <- X25519::keygen(&mut rng);
    $var: Zeroizing[$buf[u8, 32]] shared <- X25519::diffie_hellman(e_sk.borrow(), &r_u)?;
    $var: $buf[u8] salt <- e_pub.concat(&r_u);
    $var: $buf[u8] info <- b"vetra-seal/v1/wrap\0".concat(&container_id).concat(&manifest_sha256);
    $var: Zeroizing[$buf[u8]] okm <- Hkdf::derive(HashAlg::Sha256, &salt, shared.borrow(), &info, 56u);
    $var: XChaCha20Poly1305 aead <- XChaCha20Poly1305::new(okm.slice(0, 32));
    $var: $buf[u8] ct <- aead.seal(okm.slice(32, 56), &wrap_aad(recipient_ed_pub), content_key)?;
    $ret Ok(e_pub.concat(&ct));
}
```

Error reuse: `DhEccError` (`E7470..E7489`: `InvalidKey`, `SmallSubgroup`, `LowOrderPoint`), `CipherError` (`E7420..E7449`: `TagMismatch`, `BadNonceLength`, `BadKeyLength`), `HashKdfError` (`E7450..E7469`: `OutputTooLong`), `CryptoError` (`E7020..E7035`), and the PyCA structs (`InvalidSignature` `E7003`, `InvalidTag` `E7002`, `InvalidKey` `E7005`). The outward error of a seal failure is always one `SealError` ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 9) with the std error as its cause.

---

# 12. Cross-Links

[`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`3-container-format.md`](3-container-format.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md) · [`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md)
