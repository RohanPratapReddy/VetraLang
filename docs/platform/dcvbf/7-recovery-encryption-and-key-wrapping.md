# DCVBF: RECOVERY ENCRYPTION, TIERS AND KEY WRAPPING

- **NOTE**: The recovery sections are encrypted so that **a party without a private key whose public half was wrapped cannot back-convert even with the complete file**. The constructions are those of the seal set ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Sections 2 to 8: Ed25519 to X25519 map, HKDF-SHA256, XChaCha20-Poly1305, segments, key commitment, wrap); this file reuses them with DCVBF domain tags (`vetra-dcvbf/v1/`) and states only the differences. The cryptographic construction is **unchanged in DCVBF 2.0**: the `v1` in the tags names the construction, not the format version, and a tag never changes once released; what changes is the content that is encrypted (two more sections, kinds 58 and 59, and VLZ inner compression, Section 6). Names of primitives and classes are those of the std crypto documents ([`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md)).
- **NOTE (what the cryptography does and does not do)**: it enforces **possession of a private key**. It does not enforce VC validity, expiry, revocation or scope after the wrap exists ([`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md), [`14-threat-model-and-limits.md`](14-threat-model-and-limits.md)).
- **NOTE (verification)**: the worked example in [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) covers the recovery plaintext layer of the real 156-byte module; **no byte vector of the encryption layer of this file exists yet** (the prototype does not build it, and the vectors of the first draft were withdrawn with the old core). The constructions are those of the seal set, whose vectors are verified ([`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md)).

## Table of Contents

1. [Key Hierarchy](#1-key-hierarchy)
2. [Domain Separation Tags](#2-domain-separation-tags)
3. [Section Encryption](#3-section-encryption)
4. [Wrapping to a Recipient](#4-wrapping-to-a-recipient)
5. [Key Commitment](#5-key-commitment)
6. [Inner Compression](#6-inner-compression)
7. [Share Wraps and Service Wraps](#7-share-wraps-and-service-wraps)
8. [Nonce Rules](#8-nonce-rules)
9. [Dual Use of the Identity Key](#9-dual-use-of-the-identity-key)
10. [Std API Mapping](#10-std-api-mapping)
11. [Cross-Links](#11-cross-links)

---

# 1. Key Hierarchy

| Key | Size | Derivation | Opens |
| :--- | :-: | :--- | :--- |
| master recovery key `K` | 32 B | `OsCsprng`, fresh per emission, never stored in clear | tier 2 sections and, by derivation, tier 1 |
| tier 1 key `K1` | 32 B | `HKDF-SHA256(salt = rec_id, ikm = K, info = "vetra-dcvbf/v1/tier\0" \|\| 0x01, L = 32)` | tier 1 sections (`RSRC`, `RMAP`, `RNAM`, `RTX1`) only |
| section key | 32 B | `HKDF-SHA256(salt = rec_id, ikm = Kt, info = "vetra-dcvbf/v1/section\0" \|\| u16le(kind), L = 32)` with `Kt = K1` for tier 1 kinds and `Kt = K` for tier 2 kinds | one section |

| Property | Statement |
| :--- | :--- |
| tiers | a wrap of `K1` gives the name table with its names (`RNAM` plus `RTX1`), the source map and the file table (enough for a debugger to show source names and positions, not the code structure, comments, literal spellings or layout bytes); a wrap of `K` gives everything, including `RTX2` |
| one-way | `K1` is derived from `K`; `K` cannot be derived from `K1` |
| independence from the seal | `K` is unrelated to the seal content key; sealing the module does not reveal `K` |
| scope constraint | the VC constraint `recovery_max_tier` ([`../seal/13-vc-scopes-constraints-and-extensions.md`](../seal/13-vc-scopes-constraints-and-extensions.md)) says which tier a holder may be wrapped for; the emission tool refuses a wrap beyond it |

# 2. Domain Separation Tags

All end with NUL where they prefix a message; none is shared with the seal tags.

| Use | Tag |
| :--- | :--- |
| HKDF `info`: tier key | `vetra-dcvbf/v1/tier\0` followed by `u8` tier |
| HKDF `info`: section key | `vetra-dcvbf/v1/section\0` followed by `u16le` kind |
| HKDF `info`: key commitment | `vetra-dcvbf/v1/commit\0` followed by `u8` tier |
| HKDF `info`: wrap | `vetra-dcvbf/v1/wrap\0` followed by `u16le` suite, `rec_id`, `SHA-256(DCVM payload)`, `u8` tier |
| AEAD AAD: segment | `vetra-dcvbf/v1/seg\0` |
| AEAD AAD: wrap | `vetra-dcvbf/v1/wrapaad\0` |
| audit record hash | `vetra-dcvbf/v1/audit\0` ([`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md)) |

The signature tags used with the VC (`vetra-seal/v1/keycert\0`, `vetra-seal/v1/revoke\0`, key ids with `vetra-seal/v1/keyid\0`) are the seal tags, unchanged ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 8.1).

# 3. Section Encryption

Per section of kind `k` with plaintext `P` (after inner compression, length `enc_len`):

```text
segment size S = 2^seg_size_log2
segments       = max(1, ceil(enc_len / S))
nonce(i)       = nonce_prefix(16, from DCVM) || u64le(i)                         (24 bytes)
aad(i)         = "vetra-dcvbf/v1/seg\0" || rec_id(16) || core_hash(32) || u16le(k)
                 || u64le(i) || u8(is_last) || u64le(enc_len)
sealed_seg(i)  = XChaCha20-Poly1305-Seal(section_key, nonce(i), aad(i), segment(i))
stored payload = sealed_seg(0) || sealed_seg(1) || ...                          (enc_len + 16 * segments bytes)
```

`core_hash` in the AAD is the **header `core_hash` of the DCVBF module** (bit 12 included, v2 formula with the import closure). The plaintext `P` of the text streams is a VLZ stream (Section 6). Effects:

| Property | How |
| :--- | :--- |
| a recovery section cannot be moved to another module | `rec_id` and `core_hash` in the AAD |
| a section cannot be moved to another kind slot | `kind` in the AAD and in the key derivation |
| reordering, truncation, extension | counter, `is_last`, `enc_len` |
| a section cannot be decrypted under a stripped module's hash | the plain projection has a different `core_hash` (Section 3 of [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) |

This is the construction of [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 5.3 with the container id replaced by `rec_id` and the module `core_hash` added; `XChaCha20Poly1305` is called once per segment; the std `StreamSealer` is not used.

# 4. Wrapping to a Recipient

For a recipient public key `P` (Ed25519, from a VC `subject_key`) with `R = u(P)` by the birational map, or the X25519 `enc_key` of the VC when present:

```text
e        = random 32 bytes (OsCsprng)                     (ephemeral secret, zeroized)
E        = X25519(e, 9)
shared   = X25519(e, R); reject all-zero
okm      = HKDF-SHA256(salt = E || R, ikm = shared,
                       info = "vetra-dcvbf/v1/wrap\0" || u16le(suite_id) || rec_id
                              || SHA-256(DCVM payload) || u8(tier), L = 56)
wrap_key = okm[0..32];  wrap_nonce = okm[32..56]
wrapped  = XChaCha20-Poly1305-Seal(wrap_key, wrap_nonce,
                                   aad = "vetra-dcvbf/v1/wrapaad\0" || key_id(P) || u8(tier), keymat)
```

`keymat` is `K1` for tier 1 and `K` for tier 2 (direct wraps). This is [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 6.1 with the manifest hash replaced by the hash of `DCVM` and the tier added. The recipient recomputes `shared = X25519(sk, E)` with `sk = clamp(SHA-512(seed)[0..32])`, derives the same `okm`, opens `wrapped`, and **checks the key commitment** (Section 5) before any section is decrypted.

| Property | Statement |
| :--- | :--- |
| binding | the wrap opens only for this `DCVM` (hence this `rec_id`, these commitments, these sections' plaintext hashes) |
| forward secrecy against the emitter | `e` is erased |
| no forward secrecy for the recipient | the long-term key opens every wrap ever made to it |
| authenticity of recovered content | not from the wrap: anyone knowing `P` can create a wrap of a key they hold; authenticity comes from the signed `dcvbf_extra_hash` (commitment, plaintext hashes) and from the recompilation check |
| uniform failure | a wrong key, a damaged wrap and a failed AEAD all report `ERR_DCV_DECRYPT_FAILED` without distinguishing, and never return partial plaintext |

# 5. Key Commitment

XChaCha20-Poly1305 is not key-committing ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 7.3). `DCVM` therefore stores, per tier present:

```text
commit_tier = HKDF-SHA256(salt = rec_id, ikm = Kt, info = "vetra-dcvbf/v1/commit\0" || u8(tier), L = 32)
```

with `Kt = K1` for tier 1 and `K` for tier 2. After unwrapping, the recipient recomputes the commitment and compares in constant time; mismatch is `ERR_DCV_KEY_COMMIT_FAILED` and nothing is decrypted. Because `DCVM` is inside `dcvbf_extra_hash`, which the seal signs, a re-wrapper cannot substitute a different key: it would have to produce ciphertext that opens under the committed key.

# 6. Inner Compression

Order is unchanged: canonical bytes, then compress, then encrypt; identity hashes (`pt_sha256`) stay over the **raw** (uncompressed) plaintext. Outer VBF compression is always 0 for kinds 50 to 63 because ciphertext is incompressible; the compression described here is the **inner** one, declared per entry in `DCVM` by `inner_comp`.

| `inner_comp` | Method | Use |
| :-: | :--- | :--- |
| 0 | none | structure sections that do not shrink |
| 1 | zstd frame (no dictionary, content size present, checksum off); needs `recovery_features` bit 0 | optional, any kind except 58 and 59 |
| **2** | **VLZ** stream ([`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md)): `props`, `dict_id`, `raw_len`, range coder bytes; needs bit 3 `INNER_VLZ` | **required** for `RTX1` and `RTX2`; optional for the structure sections |

Rules for the text streams: `RTX1` is encoded with `dict_id 1` (the frozen public-names dictionary, 8780 bytes, 1020 entries, SHA-256 `86fd2e4dd26ef3594722322aa7974fae0e948e66ed0b87e49feccc6711951ab0`, MEASURED on the std snapshot of 2026-11-15; freezing the snapshot is R14-DCV2-02, part of the format version and holding only public text); `RTX2` with `dict_id 2` (dictionary 1 followed by the plaintext of `RTX1`), legal only in `RTX2` and only when `RTX1` is in the same module. **Decode order**: authenticate and decrypt `RTX1`, decompress it with dictionary 1, then decrypt `RTX2` and decompress it primed with the `RTX1` plaintext; a holder of tier 2 always holds the tier 1 key, so this order is always possible. A producer may always use `dict_id 0`; an unknown `dict_id` is refused for decoding as `ERR_DCV_UNSUPPORTED_FEATURE`. The decoder limits of VLZ apply: `raw_len` equals the `raw_len` of the `DCVM` entry and is at most `2^31 - 1`, the ratio `raw_len / enc_len` is at most 1024 (`ERR_DCV_RESOURCE_LIMIT`), at most 5 virtual bytes past the end, a distance beyond the history or a match beyond `raw_len` is malformed text (`ERR_DCV_SOURCE_INVALID`, after successful decryption); all decode errors reuse the registry entry `ERR_INTERP_BYTECODE_VERIFY` (`E9467`, rule `V1.13`) as the cause, and no new error code exists.

**UVCF Bulk Framing & 64-Bit Classifiers.** Large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`) use UVCF ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 | Value:32]` + `K*N` payload, `Domain 26` subtype `3`, `N=64`): `compressed=1` wraps `[codec:16][raw_length:64][frame]` (VLZ `dict_id=1/2`), `encrypted=1` wraps Tier 1/2 segment AEAD, and `sealed=1` binds VSEAL manifest tag `0017`. In the unified 64-bit word framing (`[CLS:8 | Header:24 | Payload/IDs:32]`), `0x81` words (`RTRV`/`RLIT`/`RSRC`/`RTX2`) are O(1) strippable without altering `core_hash`, while `0x82`–`0x84` and `adv-math-calc` sections `RLNK(64)`, `RALT(65)`, `RDER(66)` follow Tier 1/2 AEAD binding.

**Reproducibility.** The VLZ reference encoder is normative (greedy parse, fixed tie rules), so the **plaintext VLZ stream** for a given text, parameters (`lc 3, lp 0, pb 0` for text) and dictionary is byte-reproducible; this removes the pinned-library dependency of the seal set for the plaintext frames. The encrypted bytes are in any case not reproducible (random key, random nonce prefixes). Compression before encryption leaks the compressed length class through the section size, which `DCVM` states in clear anyway ([`14-threat-model-and-limits.md`](14-threat-model-and-limits.md) Section 4); the content of dictionary 1 is public, so the dictionary adds no secret.

# 7. Share Wraps and Service Wraps

| Kind | Construction | Property |
| :--- | :--- | :--- |
| direct (0) | Section 4 | one recipient can open |
| share (1) | the tier key (32 bytes) is split with `ShamirSecretShare::split(key, threshold_k, total_n)` (std hash/KDF file, [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md)); each share is wrapped to one approver as in Section 4 with `keymat` = the share and `share_index`, `threshold` in the record | `threshold` distinct approver private keys are needed to reconstruct; fewer learn nothing about the key; the reconstructed key is verified by the commitment; **dual control by cryptography** |
| service (2) | wrapped to the key of a release service | the service unwraps and hands the key to the requester only after its own checks (VC validity at the time of use, revocation, approvals); the only mode in which **time-of-use** enforcement exists |

The precise share encoding (field, polynomial, index range) is whatever the std `ShamirSecretShare` defines; test vectors for share wraps and the service protocol are **PENDING CONVENTION (R10-DCV-04, R10-DCV-05)** and are not claimed here. Features `SHARE_WRAP` and `SERVICE_WRAP` mark modules that use them.

# 8. Nonce Rules

| Nonce | Rule |
| :--- | :--- |
| segment nonce | 16-byte random prefix per section (in `DCVM`, pairwise different) plus `u64le` counter; unique per `(section_key, segment)` because section keys are unique per module |
| wrap nonce | derived by HKDF from a fresh ephemeral; unique with the key |
| entropy failure | `ERR_CRYPTO_ENTROPY_FAILURE` (`E7025`): the emission fails; there is no fallback to a weaker source |
| deterministic mode | none in this version; two emissions of the same source differ in `K`, `rec_id`, prefixes and ciphertext, but not in `core_hash` or the plaintext hashes |

# 9. Dual Use of the Identity Key

The VC `subject_key` is an Ed25519 key that signs (seal records, VC chains) and, through the birational map, receives wraps. The conditions of [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 4.4 apply unchanged (domain separation, ephemeral sender, KDF bound to both public values and the manifest, uniform failure). The separate-key profile (R7-SEAL-11) is the VC constraint `enc_key`: when present the wrap uses it and `key_id` is computed over the X25519 value ([`../seal/13-vc-scopes-constraints-and-extensions.md`](../seal/13-vc-scopes-constraints-and-extensions.md)).

# 10. Std API Mapping

The wrap of the recovery key expressed with std names, parallel to the seal sample ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 11). The module name `$std::crypto::seal` is the seal set's proposal; the calls are existing std calls.

```vetra
at $env:$path::$default <- "std.crypto" get .

$fn: "dcv_wrap_recovery_key"(&$buf[u8, 32] recipient_pub, &$buf[u8, 32] key_material, &$buf[u8, 16] rec_id, &$buf[u8, 32] dcvm_sha256, u8 tier, &mut OsCsprng rng) -> Result[$buf[u8], DhEccError] {
    $var: $buf[u8, 32] r_u <- Ed25519KeyExt::to_x25519_public(recipient_pub)?;
    $var: (Zeroizing[$buf[u8, 32]] e_sk, $buf[u8, 32] e_pub) <- X25519::keygen(&mut rng);
    $var: Zeroizing[$buf[u8, 32]] shared <- X25519::diffie_hellman(e_sk.borrow(), &r_u)?;
    $var: $buf[u8] salt <- e_pub.concat(&r_u);
    $var: $buf[u8] info <- b"vetra-dcvbf/v1/wrap\0".concat(&1u16.to_le_bytes()).concat(&rec_id).concat(&dcvm_sha256).concat(&tier.to_le_bytes());
    $var: Zeroizing[$buf[u8]] okm <- Hkdf::derive(HashAlg::Sha256, &salt, shared.borrow(), &info, 56u);
    $var: XChaCha20Poly1305 aead <- XChaCha20Poly1305::new(okm.slice(0, 32));
    $var: $buf[u8] ct <- aead.seal(okm.slice(32, 56), &dcv_wrap_aad(recipient_pub, tier), key_material)?;
    $ret Ok(e_pub.concat(&ct));
}
```

Errors reused: `DhEccError` (`E7470..E7489`), `CipherError` (`E7420..E7449`), `HashKdfError` (`E7450..E7469`), `CryptoError` (`E7020..E7035`); the outward error of a DCVBF failure is one `DcvbfError` with the std error as cause ([`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md)).

# 11. Cross-Links

[`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md)
