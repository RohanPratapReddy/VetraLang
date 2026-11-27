# DCVBF: THE RECOVERY MANIFEST (`DCVM`), THE WRAPS (`DCVW`) AND THE EXTRA HASH

- **NOTE**: This file defines the two cleartext recovery sections and the hash that the seal signs, for DCVBF **2.0**. All integers follow VBF v2: fixed fields little-endian, counts and lengths canonical `ULEB` ([`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 4). Sections are kinds 48 and 49 ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) Section 3). The cryptographic meaning of the fields is in [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md).
- **NOTE (status)**: DESIGN. The example in [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) shows the recovery sections of a real module in the clear; no byte vector of `DCVM` or `DCVW` exists yet (the prototype does not build the encryption layer).

## Table of Contents

1. [Roles](#1-roles)
2. [`DCVM` Layout (Kind 48)](#2-dcvm-layout-kind-48)
3. [Field Rules](#3-field-rules)
4. [`DCVW` Layout (Kind 49)](#4-dcvw-layout-kind-49)
5. [Wrap Record Rules](#5-wrap-record-rules)
6. [The Extra Hash](#6-the-extra-hash)
7. [Parsing Limits](#7-parsing-limits)
8. [Cross-Links](#8-cross-links)

---

# 1. Roles

| Section | Content | Cleartext | In `dcvbf_extra_hash` |
| :--- | :--- | :-: | :-: |
| `DCVM` (48) | version (`dcv_major 2`), policy, fidelity, identities, key commitments, the list of encrypted sections (kinds 50 to 59 in 2.0) with inner compression method, nonce prefixes and plaintext hashes | yes | yes |
| `DCVW` (49) | wrap records (recipients of the recovery key) | yes | **no** (re-wrappable) |

`DCVM` is cleartext on purpose: tools list what a module offers, check the structure and bind the seal without any key. It reveals the **number**, **kinds** and **sizes** of the recovery sections and the plaintext hashes of their contents (see the leak analysis in [`14-threat-model-and-limits.md`](14-threat-model-and-limits.md) Section 4).

# 2. `DCVM` Layout (Kind 48)

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 2 | `dcv_major` | `2`; a reader refuses a higher major, and refuses `1` (no v1 module exists; DCVBF v2 requires VBF v2) |
| 2 | 2 | `dcv_minor` | `0`; a reader accepts any minor of its major |
| 4 | 2 | `suite_id` | `1` = suite 1 of [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 1 (Ed25519, SHA-256, HKDF-SHA256, X25519, XChaCha20-Poly1305); unknown suite is refused for back-conversion |
| 6 | 1 | `recovery_policy` | `0` not recoverable (sections shipped, never released), `1` recoverable only with a VC authorizing `source-recovery`; equals the seal manifest tag `0017` field when sealed |
| 7 | 1 | `fidelity` | `0` semantic, `1` canonical, `2` byte_identical ([`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md)) |
| 8 | 4 | `recovery_features` | bit set; Section 3 |
| 12 | 2 | `flags` | zero in version 2.0 |
| 14 | 1 | `seg_size_log2` | `12` to `24`, default `16`: AEAD segment size `2^seg_size_log2` |
| 15 | 1 | `tiers_present` | bit 0 tier 1 sections exist, bit 1 tier 2 sections exist; other bits zero |
| 16 | 16 | `rec_id` | random per emission; names this recovery set |
| 32 | 32 | `plain_core_hash` | `core_hash` of the plain projection |
| 64 | 32 | `recovery_authority` | Ed25519 public key of the organization whose VC chain must authorize recovery; 32 zero bytes means any organization trusted for `source-recovery`; equals the seal tag `0017` field when sealed |
| 96 | 32 | `commit_t1` | key commitment of tier 1 (zero when tier 1 absent) |
| 128 | 32 | `commit_t2` | key commitment of tier 2 (zero when tier 2 absent) |
| 160 | var | `section_count` | `ULEB`, 0 to 13 |
| next | var | entries | `section_count` entries, ascending by `kind` (below) |

Entry:

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 2 | `kind` | 50 to 63; must exist in the section table with that kind |
| 2 | 1 | `tier` | `1` or `2`; fixed per kind (Section 3) |
| 3 | 1 | `inner_comp` | `0` none, `1` zstd (the plaintext that is encrypted is a zstd frame; needs `recovery_features` bit 0 `INNER_ZSTD`), **`2` VLZ** (the plaintext that is encrypted is a VLZ stream of the codec of [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md); needs bit 3 `INNER_VLZ`); kinds 58 and 59 must use `inner_comp 2` |
| 4 | var | `enc_len` | `ULEB`: number of plaintext bytes that are encrypted (after inner compression) |
| next | var | `raw_len` | `ULEB`: bytes after inner decompression; equals `enc_len` when `inner_comp` is 0; for `inner_comp 2` equals the `raw_len` field of the VLZ stream header |
| next | 16 | `nonce_prefix` | random per section; distinct for every section of the module |
| next | 32 | `pt_sha256` | SHA-256 of the **raw** (decompressed) plaintext |

# 3. Field Rules

| Rule | Statement |
| :--- | :--- |
| tier of a kind | 50, 51, 52 and 58 are tier 1; 53, 54, 55, 56, 57 and 59 are tier 2 |
| stored size | the section's stored size equals `enc_len + 16 * segments`, `segments = max(1, ceil(enc_len / 2^seg_size_log2))`; the VBF table `stored_size` and `raw_size` are equal (outer compression 0) |
| `recovery_features` bits | bit 0 `INNER_ZSTD` (some entry uses `inner_comp` 1), bit 1 `SHARE_WRAP` (a wrap record has kind 1), bit 2 `SERVICE_WRAP` (kind 2), **bit 3 `INNER_VLZ`** (some entry uses `inner_comp 2`; a writer sets it for every module with kinds 58 or 59), bits 4 to 31 reserved zero; **these bits never prevent lowering**, only back-conversion ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) Section 5); a writer sets a bit for every capability used |
| text streams | `RTX1` (58) and `RTX2` (59) are entries like any other with `inner_comp 2`; `RTX2` requires `RTX1` in the same module (its VLZ `dict_id 2` primes the decoder with dictionary 1 followed by the `RTX1` plaintext); the `pt_sha256` of each is over the raw text (the decompressed bytes) |
| `recovery_policy` 0 | `DCVW` may be empty and a conforming agent never releases the sections; the module is still a valid DCVBF module (an explicit "never recoverable by anyone" archive) |
| `plain_core_hash` | verifier check 18 recomputes it from the core ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) Section 6); it is the v2 core hash and therefore includes the import closure |
| `section_count` | at most 13, a limit kept from version 1; version 2.0 defines ten encrypted kinds (50 to 59), so an entry list is at most 10 long in practice (kinds 60 to 63 are reserved in 2.0; revisions 2.1–2.5 assign `60..71` including `RLNK(64)`, `RALT(65)`, `RDER(66)` for `adv-math-calc` DAGs) |
| `tiers_present` | agrees with the entries; a tier 2 holder holds the master key and can derive tier 1 |
| UVCF bulk wrapping | large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`) may be framed as UVCF (`../../conventions/unified-value-container-format.md`) `Domain 26` subtype `3` (`N=64`) with 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload), `compressed=1` (`[codec:16][raw_length:64][frame]`, VLZ `dict_id=1/2`), `encrypted=1` (Tier 1/2 segment AEAD), and `sealed=1` (VSEAL manifest tag `0017`) |
| 64-bit `0x81` invariance | `0x81` DCVBF trivia/recovery words (`RTRV`/`RLIT`/`RSRC`/`RTX2`) are O(1) strippable without altering `core_hash` or `plain_core_hash` |
| uniqueness | one entry per kind; `nonce_prefix` values pairwise different |
| no host data | none of the fields holds a path, name or time |

# 4. `DCVW` Layout (Kind 49)

| Part | Encoding |
| :--- | :--- |
| `wrap_count` | `ULEB` |
| records | `wrap_count` records of 100 bytes, sorted by `(recipient_key_id, tier, share_index)` |

Record (100 bytes):

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 16 | `recipient_key_id` | `key_id(P)` of the public key the wrap was made to ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 8.2); a lookup hint only |
| 16 | 1 | `tier` | `1` or `2`: which key is wrapped (tier 1 key `K1`, or master `K`) |
| 17 | 1 | `wrap_kind` | `0` direct (the wrapped value is the tier key), `1` share (a Shamir share of the tier key), `2` service (wrapped to a release-service key) |
| 18 | 1 | `share_index` | `0` unless `wrap_kind` is 1: the share index `1 .. 255` |
| 19 | 1 | `threshold` | `0` unless `wrap_kind` is 1: shares needed `2 .. 255` |
| 20 | 32 | `ephemeral_public` | `E` of the X25519 wrap |
| 52 | 48 | `wrapped` | 32-byte ciphertext plus 16-byte tag |

The same 100 bytes, padded to 128 with the `rec_id` and zero bytes, form the **container-level recovery-wrap record** used when the module is sealed ([`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 4).

# 5. Wrap Record Rules

| Rule | Statement |
| :--- | :--- |
| derivation | the construction of [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) Section 4; a record is valid only for the `DCVM` whose SHA-256 is in its derivation |
| add and remove | any holder of the key material may add records (re-wrapping); deleting a record never revokes what its recipient already obtained |
| `share` records | the set of records with equal `(tier)` and `wrap_kind` 1 forms one sharing; all must carry the same `threshold`; fewer than `threshold` distinct indices cannot reconstruct |
| `service` records | the recipient key is the key of a release service; what the service checks before it unwraps is its own policy ([`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md), R10-DCV-05) |
| recipient keys | an Ed25519 key converted by the birational map, or the separate X25519 key of the VC `enc_key` constraint ([`../seal/13-vc-scopes-constraints-and-extensions.md`](../seal/13-vc-scopes-constraints-and-extensions.md)) |
| emission rule | a writer wraps only to keys whose VC validated at emission time under its trust store and carries `source-recovery` ([`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) Section 2) |

# 6. The Extra Hash

`dcvbf_extra_hash` is the value the seal manifest tag `0017` carries ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 4.4). Definition:

```text
leaf(section)    = SHA-256( 0x00 || kind:u16le || lf:u16le || raw_size:u32le || payload )     (VBF leaf hash)
extra_input      = "DCVxtra" 0x00                          # 8 bytes
                || leaf(DCVM)
                || leaf(section) for every section of kind 50 .. 63 present, in table order
dcvbf_extra_hash = SHA-256(extra_input)
```

| Property | Statement |
| :--- | :--- |
| covers | the manifest, hence (through the commitments and the plaintext hashes) the identity of the recovery key and of every plaintext; and every encrypted section byte, including the text streams `RTX1` and `RTX2` (kinds 58 and 59 lie in the range 50 to 63, so no formula change is needed) |
| excludes | `DCVW` and the container-level recovery-wrap records |
| domain separation | the prefix `DCVxtra` differs from `VBFcore`, `VBFfull` and the leaf tag |
| independence | a module without recovery sections has no extra hash; it is plain VBF |
| computation cost | one pass over the recovery sections |

# 7. Parsing Limits

| Quantity | Limit |
| :--- | :--- |
| sections of kinds 48 to 63 | at most 16 (all kinds) |
| `section_count` in `DCVM` | at most 13 |
| `DCVW` records | at most 1024 |
| `enc_len` and `raw_len` of one section | at most `2^31 - 1`; ratio `raw_len / enc_len` at most 1024 (`ERR_DCV_RESOURCE_LIMIT`) |
| `seg_size_log2` | 12 to 24 |

Every count is checked against the remaining bytes before allocation, as in VBF ([`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 4.2).

# 8. Cross-Links

[`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) · [`11-relation-to-sealing.md`](11-relation-to-sealing.md) · [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md)
