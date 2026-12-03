# VC: BINARY FORMAT, CANONICAL RULES AND PEM-LIKE ARMOR

- **NOTE**: The byte-level layout of a VC file. Conventions follow the container and manifest of the seal set: fixed-width integers **little-endian**, canonical TLV `tag(u16) | len(u32) | value`, tags ascending and unique, strings UTF-8 without NUL ([`3-container-format.md`](3-container-format.md) Section 4). The signature is Ed25519 over `"vetra-seal/v1/keycert\0" || body` ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 8.1). Field names are those of [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1.
- **NOTE (status)**: DESIGN; verified bytes in [`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md).

## Table of Contents

1. [File Layout](#1-file-layout)
2. [Body Tags](#2-body-tags)
3. [Scopes Bit Set](#3-scopes-bit-set)
4. [Constraints Block](#4-constraints-block)
5. [Canonical Rules and Limits](#5-canonical-rules-and-limits)
6. [Derived Values](#6-derived-values)
7. [PEM-Like Text Armor](#7-pem-like-text-armor)
8. [Embedding in Containers and Bundles](#8-embedding-in-containers-and-bundles)
9. [Cross-Links](#9-cross-links)

---

# 1. File Layout

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `56 43 45 52 54 0D 0A 1A` (`VCERT`, CR, LF, Ctrl-Z; detects text-mode corruption, like the `VSEAL` magic) |
| 8 | 2 | `vc_major` | `1`; a reader refuses a higher major |
| 10 | 2 | `vc_minor` | `0`; a reader accepts any minor of its major (only ignorable additions) |
| 12 | 4 | `body_len` | length of the body |
| 16 | `body_len` | `body` | the **signed bytes**: canonical TLV (Section 2) |
| 16 + `body_len` | 2 | `sig_alg` | `1` = Ed25519 pure (RFC 8032); any other value is refused |
| +2 | 2 | `sig_len` | `64` |
| +4 | 64 | `signature` | Ed25519 signature over `"vetra-seal/v1/keycert\0" || body` by the key named `issuer_key` |

Total length `16 + body_len + 68`. There are no trailing bytes. The header (magic, versions, `body_len`) is not signed; every decision-relevant value is inside the signed body, and the body `version` must equal `vc_major` (mismatch refuses).

# 2. Body Tags

Tags are **critical** below `0x8000` (an unknown one makes the VC invalid) and **ignorable** from `0x8000` (skipped, but covered by the signature). Order in the body is ascending by tag; each tag at most once.

| Tag | Field | Encoding | Required | Rule |
| --: | :--- | :--- | :-: | :--- |
| `0001` | `version` | `u16` | yes | `1`; equals `vc_major` |
| `0002` | `serial` | 16 bytes | yes | unique per issuer key; random 128-bit values recommended; the unit of revocation |
| `0003` | `subject_key` | 32 bytes | yes | Ed25519 public key; must pass public key validation ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 2.4) |
| `0004` | `subject_name` | UTF-8, 1 to 256 bytes | yes | display name; **not trusted** for decisions except by `name_permit` |
| `0005` | `issuer_key` | 32 bytes | yes | Ed25519 public key of the signer; equals `subject_key` for a self-issued VC |
| `0006` | `issuer_name` | UTF-8, 1 to 256 bytes | yes | display name |
| `0007` | `not_before` | `u64` | yes | Unix seconds |
| `0008` | `not_after` | `u64` | yes | Unix seconds, greater than `not_before`; **zero is invalid** (every VC expires) |
| `0009` | `scopes` | `u32` | yes | bit set (Section 3); non-zero; undefined bits must be zero |
| `000A` | `path_len` | `u8` | when `org-ca` scope | number of further CA levels allowed below this one; `255` means unbounded; present only with `org-ca` |
| `000B` | `constraints` | nested entries (Section 4) | no | narrowing constraints |
| `8001` | `crl_points` | `u16` count, then entries `u8 len` + ASCII URL | no | ignorable hint of where a `VRL` feed may be fetched |
| `8002` | `contact` | UTF-8 | no | ignorable free text |

# 3. Scopes Bit Set

| Bit | Scope (seal name) | Owner's term |
| :-: | :--- | :--- |
| 0 | `seal-sign` | `code_signing` |
| 1 | `seal-recipient` | `seal_recipient` |
| 2 | `native` | |
| 3 | `image` | |
| 4 | `seal-debug` | |
| 5 | `seal-export` | |
| 6 | `source-recovery` | `code_recovery` |
| 7 | `org-ca` | `cert_sign` |
| 8 to 31 | reserved | zero |

Meanings and rules are in [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md). The bit assignment is new in this file (the seal text names the scopes only) and is stable once released.

# 4. Constraints Block

The value of tag `000B` is a sequence of **entries** `etag(u8) | elen(u16) | evalue`, ascending by `etag`, each at most once; an unknown `etag` below `0x80` makes the VC invalid (those constraint tags are critical); a later minor may add ignorable entries in the range `0x80` to `0xFF`, which are skipped.

| `etag` | Name | `evalue` encoding | Meaning |
| :-: | :--- | :--- | :--- |
| `01` | `product_prefixes` | `u16` count, then `u8 len` + UTF-8 each | seal `product_id` must start with one of the prefixes |
| `02` | `name_permit` | same encoding | for an `org-ca`: `subject_name` of issued VCs must start with one of the prefixes |
| `03` | `recovery_modules` | same encoding; each item a module path rendered `a::b` (segments in the identifier symbol set `[A-Za-z0-9_]`; a VC names source modules, which plain VBF does not store) | modules whose recovery is allowed |
| `04` | `recovery_publishers` | `u16` count, then 16-byte `key_id` each | signers of the sealed container whose modules may be recovered |
| `05` | `recovery_hashes` | `u16` count, then 32-byte hash each | `plain_core_hash` or DCVBF `core_hash` values that may be recovered |
| `06` | `recovery_max_tier` | `u8`: `1` or `2` | highest recovery tier the holder may be wrapped for |
| `07` | `recovery_approvals` | `u8 k`, `u8 n`, then `n` 16-byte approver `key_id`s | dual control: recovery needs `k` of the listed approvers ([`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md)) |
| `08` | `recovery_approver` | empty | the holder may act as an approver in dual control |
| `09` | `enc_key` | 32 bytes | a separate X25519 public key for wraps (no dual use, **R7-SEAL-11**) |

Rules: an empty list (count 0) matches nothing; an absent entry means no restriction on that dimension; `recovery_*` entries are meaningful only with scope `source-recovery`; `enc_key` must be a non-zero, non-small-order X25519 value; `k` at least 2 and at most `n`, `n` at most 16. Exact matching semantics: [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md) Section 3.

Chain rule (add-only): what a certificate authority states with `name_permit` and `product_prefixes` holds for every certificate below it, directly or through others. Their subject names must be covered by its `name_permit`, the lists they state themselves must stay inside its lists, and one that states no list inherits.

# 5. Canonical Rules and Limits

| Rule | Check |
| :--- | :--- |
| magic, `vc_major`, `sig_alg`, `sig_len` | `ERR_VC_MALFORMED`, `ERR_VC_UNSUPPORTED_VERSION`, `ERR_VC_ALGORITHM_UNSUPPORTED` |
| tags ascending, unique; each critical tag known; ignorable tags skipped | `ERR_VC_MALFORMED` |
| lengths exact per Section 2 (fixed-size fields have exactly their size); sum of entry lengths equals `body_len`; no padding | `ERR_VC_MALFORMED` |
| strings valid UTF-8, no NUL, length within bounds | `ERR_VC_MALFORMED` |
| `not_after` greater than `not_before` and non-zero | `ERR_VC_MALFORMED` |
| `scopes` non-zero, no undefined bit; `path_len` iff `org-ca` | `ERR_VC_MALFORMED` |
| `subject_key`, `issuer_key`, `enc_key` valid public values | `ERR_VC_KEY_INVALID` |
| total file size at most 64 KiB; constraint lists at most 1024 items; `crl_points` at most 8 | `ERR_VC_MALFORMED` |
| a chain at most 8 certificates | `ERR_VC_CHAIN_INVALID` |

A verifier checks lengths **before** allocating, as the container parsers do.

# 6. Derived Values

| Value | Definition |
| :--- | :--- |
| `subject_key_id` | `key_id(subject_key)` = `SHA-256("vetra-seal/v1/keyid\0" || subject_key)[0..16]` |
| `fingerprint` | `SHA-256("vetra-seal/v1/keyid\0" || subject_key)` as hex groups, shown to humans |
| `cert_id` | `SHA-256` of the complete VC file; used in audit records and as a cache key |
| revocation key | `(issuer_key_id, serial)` or `subject_key` ([`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md)) |

# 7. PEM-Like Text Armor

For e-mail, tickets and configuration, a VC has a text armor in the style of RFC 7468 (PEM):

```text
-----BEGIN VETRA CERTIFICATE-----
<base64 of the complete VC file, RFC 4648 standard alphabet with padding, 64 characters per line, LF line endings>
-----END VETRA CERTIFICATE-----
```

| Rule | Statement |
| :--- | :--- |
| label | `VETRA CERTIFICATE`; a CSR uses `VETRA CERTIFICATE REQUEST`, a revocation list `VETRA REVOCATION LIST` ([`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md), [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md)) |
| content | the **binary file exactly** (magic included), so the armor adds no semantics and the decoded bytes are what is hashed and signed |
| line length | 64 characters except the last line; a reader tolerates CR LF and other line lengths but a writer emits LF and 64 |
| no headers | no `Proc-Type`-style header lines; text between the markers is only base64 |
| several in one file | allowed (a chain, leaf first); order is not trusted by the verifier (chain building by keys) |
| trailing text | ignored outside the markers; inside the markers any non-base64 character other than whitespace is an error |
| not a security boundary | armor is transport; tampering is detected by the signature |

The registration of media types and extensions (`.vc`, `.vkey`, `.vcsr`, `.vrl`) is **PENDING CONVENTION (R10-DCV-07)**.

# 8. Embedding in Containers and Bundles

| Place | Rule |
| :--- | :--- |
| seal signature record `cert_len` ([`3-container-format.md`](3-container-format.md) Section 5) | the complete VC file, then zero padding to 8; for a chain, the leaf VC only unless the record states otherwise: intermediate certificates are carried by additional records or looked up from the store (the verifier never trusts an attached certificate as an anchor) |
| `.vkey` bundle | a self-issued VC ([`11-vc-overview-and-relation-to-x509.md`](11-vc-overview-and-relation-to-x509.md) Section 8) |
| DCVBF | VCs are **not** embedded in DCVBF modules; a presenter supplies its VC at recovery time |

# 9. Cross-Links

[`11-vc-overview-and-relation-to-x509.md`](11-vc-overview-and-relation-to-x509.md) · [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md) · [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md) · [`3-container-format.md`](3-container-format.md)
