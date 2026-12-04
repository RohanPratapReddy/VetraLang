# VETRA CODE SEALING: THE SEALED CONTAINER FORMAT

- **NOTE**: This file defines the byte layout of the **sealed container** (magic `VSEAL`): the metadata block at the **top**, the canonical manifest, signature records, key-wrap records, the section table, the encrypted sections and the trailer; how the container rides inside PE, ELF and Mach-O files; and the `SIG` section of a `.vmar` image (the resolution of **R6-VVM-06** by design). The cryptography is in [`2-cryptographic-design.md`](2-cryptographic-design.md).
- **NOTE (status)**: DESIGN. The image format it extends is [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) (IMPLEMENTED for the integer profile); the implemented build rejects `SIGNED`. The portable payload is a **VBF module**: its byte format belongs to the VBF set ([`../vbf/`](../vbf/1-overview-and-goals.md), entry [`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md)) and is **not** defined here; the container only carries it as an opaque encrypted section and records its version, feature flags and content hash.
- **NOTE (conventions)**: all multi-byte integers are **little-endian** (the `.vmar` convention). Offsets are from the start of the container unless stated. `sha256` is SHA-256. Alignment padding is zero bytes and must be zero. Registration of the magic and the file extension is **PENDING CONVENTION (R7-SEAL-01)**.

## Table of Contents

1. [Layout Overview](#1-layout-overview)
2. [Fixed Header (64 Bytes)](#2-fixed-header-64-bytes)
3. [Metadata Block and Lengths](#3-metadata-block-and-lengths)
4. [The Manifest](#4-the-manifest)
5. [Signature Records](#5-signature-records)
6. [Key-Wrap Records (and 6.1 Recovery-Wrap Records)](#6-key-wrap-records)
7. [Section Table and Sections](#7-section-table-and-sections)
8. [Hosts: `.vmar`, PE, ELF, Mach-O, Detached](#8-hosts-vmar-pe-elf-mach-o-detached)
9. [Trailer](#9-trailer)
10. [Hash Coverage](#10-hash-coverage)
11. [Parsing Rules and Limits](#11-parsing-rules-and-limits)
12. [Cross-Links](#12-cross-links)

---

# 1. Layout Overview

```text
offset 0      +-----------------------------+
              | Fixed Header        64 B    |   magic, version, suite, flags, lengths, counts, crc
   64         +-----------------------------+
              | Manifest            manifest_len   (canonical TLV; the SIGNED bytes)
              | pad to 64                          |
              +-----------------------------+
              | Signature records   sig_len        (publisher, notary, org, local endorsement)
              | pad to 64                          |
              +-----------------------------+
              | Key-wrap records    wrap_len       (one per recipient; OUTSIDE the signed bytes)
              | Recovery-wrap records rwrap_count x 128 (DCVBF only; OUTSIDE the signed bytes; usually absent)
              | pad to 64                          |
              +-----------------------------+
              | Section table       32 B x n       (offsets and lengths; hashes are in the manifest)
              | pad to 64                          |
   meta_len   +=============================+   <- end of the METADATA BLOCK (top of the code)
              | Section 1 (ciphertext or clear)    |
              | pad to 64                          |
              | Section 2 ...                      |
              +-----------------------------+
              | Trailer             32 B           |   magic VSEALTRL, container offset and length, crc
              +-----------------------------+
```

The **metadata block** is bytes `0 .. meta_len - 1`: header, manifest, signatures, wraps, section table. It carries the public key(s) (inside the signature records), the signature, the wrapped content key(s) and the manifest, exactly as required: a tool reads the top of the file, verifies, and only then touches the payload.

---

# 2. Fixed Header (64 Bytes)

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `56 53 45 41 4C 0D 0A 1A` (`V S E A L`, CR, LF, Ctrl-Z; detects text-mode corruption, like the `.vmar` magic) |
| 8 | 2 | `format_major` | `1`; a reader refuses a higher major |
| 10 | 2 | `format_minor` | `0`; a higher minor is accepted (only ignorable additions) |
| 12 | 2 | `suite_id` | `1` = suite 1; must equal the manifest `suite` tag |
| 14 | 2 | `flags` | bit 0 `ENCRYPTED`, bit 1 `FAT` (several targets), bit 2 `HAS_COUNTERSIG`, bit 3 `DETERMINISTIC`, bit 4 `SOURCE_PAYLOAD` (portable payload is source, not VBF), bit 5 `DETACHED` (sign-only, sections are external), bit 6 `RECOVERY_WRAPS` (the container may carry container-level recovery-wrap records, Section 6.1; set by the sealer exactly when `payload_kind` is 3 and `ENCRYPTED` is set); bits 7 and above must be zero; must equal the manifest `flags` tag |
| 16 | 4 | `meta_len` | total length of the metadata block; multiple of 64 |
| 20 | 4 | `manifest_off` | `64` |
| 24 | 4 | `manifest_len` | exact length of the manifest bytes (not padded) |
| 28 | 4 | `sig_off` | 64-aligned |
| 32 | 4 | `sig_len` | exact length of the signature table (records are 8-aligned) |
| 36 | 4 | `wrap_off` | 64-aligned |
| 40 | 4 | `wrap_len` | `wrap_count x 104` (the key-wrap table only; the recovery-wrap table of `rwrap_count x 128` bytes follows it directly, Section 6.1) |
| 44 | 4 | `sect_off` | 64-aligned |
| 48 | 4 | `sect_len` | `section_count x 32` |
| 52 | 2 | `sig_count` | at least 1 (at least 1 publisher record) |
| 54 | 2 | `wrap_count` | 0 allowed only when `ENCRYPTED` is clear |
| 56 | 2 | `section_count` | at most 64 |
| 58 | 2 | `rwrap_count` | number of container-level recovery-wrap records (Section 6.1); `0` when absent (these two bytes were reserved and zero in earlier drafts, so a container without recovery wraps is byte-identical to one written before this field existed); nonzero only when flag bit 6 `RECOVERY_WRAPS` is set; at most 1024 |
| 60 | 4 | `hdr_crc32c` | CRC-32C (reflected polynomial `0x82F63B78`) of bytes `0 .. 59` |

The header is **not** signed; it holds only locators and counts. Everything a decision depends on (suite, flags) is repeated inside the signed manifest and the two must agree, so tampering with a header field either fails the CRC or the equality check.

---

# 3. Metadata Block and Lengths

| Rule | Check |
| :--- | :--- |
| `manifest_off = 64` and `manifest_off + manifest_len <= sig_off` | structure |
| `sig_off`, `wrap_off`, `sect_off` ascending, each a multiple of 64, tables non-overlapping | structure |
| `wrap_off + wrap_len + rwrap_count x 128 <= sect_off` (the recovery-wrap table, when present, starts at `wrap_off + wrap_len`; the zero padding to a multiple of 64 follows the last table), `sect_off + sect_len <= meta_len` | structure |
| `meta_len` multiple of 64 and at most `1 MiB` (a limit against memory exhaustion; **PENDING** tunable) | bounds |
| padding bytes between tables are zero | structure |
| first section offset is at least `meta_len` and 64-aligned (page-aligned `4096` when hosted in a PE, ELF or Mach-O segment, Section 8) | structure |
| the trailer ends at the end of the container | structure |

A violation is `ERR_SEAL_CONTAINER_INVALID`. Reading never trusts an offset before range-checking it, as in the `.vmar` loader.

---

# 4. The Manifest

The manifest is a **canonical TLV sequence**. Canonical means one byte string per meaning: tags ascending, each tag at most once, no padding inside, fixed field widths, strings UTF-8 without NUL, lists prefixed by a `u16` count.

```text
entry = tag(u16) | len(u32) | value(len bytes)
```

Tags below `0x8000` are **critical** (an unknown one makes the container invalid); tags from `0x8000` are ignorable by parsers that do not know them but are still covered by the signature.

| Tag | Name | Encoding | Required |
| --: | :--- | :--- | :-: |
| `0001` | `container_id` | 16 random bytes; unique per seal operation | yes |
| `0002` | `suite` | `u16`; equals header `suite_id` | yes |
| `0003` | `flags` | `u16`; equals header `flags` (including bit 6 `RECOVERY_WRAPS`, so the signature covers the fact that a DCVBF container may carry recovery wraps, while the records themselves and `rwrap_count` stay unsigned) | yes |
| `0004` | `product_id` | UTF-8, at most 256 bytes (for example `org.example.demo`) | yes |
| `0005` | `version` | UTF-8 version string | yes |
| `0006` | `release_counter` | `u64`, monotone per `(signer, product_id)`; rollback protection | yes |
| `0007` | `signed_at` | `u64` Unix seconds, **claimed by the signer** (a notary countersignature makes it trustworthy) | yes |
| `0008` | `not_after` | `u64` Unix seconds, `0` = no expiry | yes |
| `0009` | `intended_scopes` | `u8` bit 0 internal, bit 1 share, bit 2 cross; a container whose scope bit is clear is not rematerialized for that scope | yes |
| `000A` | `algs` | 5 bytes: hash, kdf, aead, sig, wrap ids (suite 1: `01 01 02 01 01`) | yes |
| `000B` | `seg_size_log2` | `u8`, `12 .. 24`, default `16` | yes |
| `000C` | `key_commit` | 32 bytes (Section 4.3 of the crypto file); absent when not encrypted | when `ENCRYPTED` |
| `000D` | `toolchain_id` | UTF-8: compiler name, version, build id. The compiler build id belongs **here**: VBF carries no producer string ([`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md)) | required when `payload_kind` is 1 or 3, else no |
| `000E` | `build_flags_sha256` | 32 bytes: digest of the canonical flag set used to build | no |
| `000F` | `targets` | `u16 count`, then target entries (below) | yes |
| `0010` | `sections` | `u16 count`, then section entries of 104 bytes (below) | yes |
| `0011` | `portable` | VBF facts (Section 4.3): version, required features, core and full hash, interface hash | when a portable payload exists |
| `0012` | `semantics` | `abi_sha256` (32) then `caps_sha256` (32): digests of the declared export table and of the declared capability list | no |
| `0013` | `rebuild` | `u16 count`, then `(u16 target_idx, 32 rebuild_sha256)`: expected digest of a byte-identical same-target rebuild with the recorded toolchain | no |
| `0014` | `min_runtime` | `u32`: packed `major.minor.patch` of the minimum VRE | no |
| `0015` | `interface_ref` | `u16 section_id` of a cleartext `INTERFACE` section | no |
| `0017` | `source_recovery` | present when `payload_kind` is 3: recovery policy, DCVBF version, the module header `required_features` word, `dcvbf_extra_hash`, recovery authority key (Section 4.4) | when `payload_kind = 3` |
| `8001` | `capabilities` | ignorable: list of UTF-8 capability names the code requests, for display | no |

## 4.1 Target entry (variable)

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `target_idx` (index used by sections and `rebuild`) |
| 2 | 1 | `os_id`: 1 Windows, 2 Linux, 3 macOS, 4 FreeBSD, 5 VVM (abstract), 6 bare metal |
| 3 | 1 | `arch_id`: 1 x86_64, 2 aarch64, 3 riscv64, 4 `vmar` (bytecode, architecture independent) |
| 4 | 1 | `container_kind`: 1 PE, 2 ELF, 3 Mach-O, 4 `.vmar` |
| 5 | 1 | `abi_id`: 1 platform default (SysV, MS x64, AAPCS64), others reserved |
| 6 | 2 | `isa_level`: baseline level of the machine slice (for example x86-64 level 3) |
| 8 | 2 | reserved, zero |
| 10 | 8 | `cpu_features`: bit mask the slice requires (`--mcpu` features); `0` = baseline |
| 18 | 1 | `triple_len` |
| 19 | `triple_len` | target triple string as in [`../../vetra/targets.md`](../../vetra/targets.md) Section 1 |

## 4.2 Section entry (104 bytes)

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `section_id` (unique, nonzero) |
| 2 | 2 | `kind` (Section 7.1) |
| 4 | 2 | `target_idx` (`0xFFFF` = not target specific) |
| 6 | 2 | `flags` (Section 7.2) |
| 8 | 8 | `pt_len`: plaintext length |
| 16 | 8 | `ct_len`: stored length (`pt_len + 16 x seg_count` for encrypted sections, `pt_len` otherwise) |
| 24 | 32 | `pt_sha256`: digest of the plaintext section |
| 56 | 32 | `ct_sha256`: digest of the stored bytes (equals `pt_sha256` for cleartext and external sections) |
| 88 | 16 | `nonce_prefix`: random per section (zero for cleartext sections) |

## 4.3 Portable payload facts (tag `0011`)

The fields are those the VBF set requires the seal manifest to carry ([`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4.1), packed in a fixed 118-byte value:

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `vbf_major`: the VBF format major (the **VBF version field**); `2` for VBF 2.0 (a reader that supports only major 1 or lower refuses before decrypting) |
| 2 | 2 | `vbf_minor`: `0` for VBF 2.0 |
| 4 | 4 | `vbf_required_features`: the **VBF feature flags** the module needs (a copy of the module header word; version 2 adds bit 13 `GRAPH`, bit 14 `VLZ` and bit 15 `UID64`); a VRE whose lowering lacks any set bit refuses with `ERR_SEAL_REBUILD_FAILED` before decrypting anything |
| 8 | 2 | `vbf_section_id`: the section holding the module |
| 10 | 1 | `payload_kind`: 0 none, 1 VBF, 2 source bundle, 3 DCVBF (VBF plus extra sections allowing back-conversion to Vetra source; see Section 4.4) |
| 11 | 1 | `vbf_ptr_width`: the module's `META.ptr_width` (a `ULEB` field of `META`; the manifest byte holds the same value), `0` = not specialized |
| 12 | 1 | `vbf_endian`: the endian value of the module (bits 5 to 6 of `META.pof`) in the **final VBF encoding**: `0` little, `1` big, `2` not specialized (erased); the meaning is unchanged |
| 13 | 1 | `flags`: bit 0 `FULL_HASH_PRESENT` |
| 14 | 8 | `vbf_raw_size`: size in bytes of the module file as stored and sealed (its stored form, including any per-section compression the producer applied; smaller than before because version 2 is nameless and compact); a resource limit checked before decrypt-and-parse. The decompression ratio cap of the VBF set (1024) applies after decryption |
| 22 | 32 | `vbf_core_hash`: the VBF `core_hash` (**mandatory; the signed identity of the code**; the version 2 value **includes the import closure** through the `IMPI` leaf) |
| 54 | 32 | `vbf_full_hash`: the VBF `full_hash` (formula unchanged), zero when bit 0 of `flags` is clear (present when debug sections are shipped and must be bound, and always for a DCVBF payload, where it is the full hash of the **sealed form**, Section 4.4) |
| 86 | 32 | `vbf_interface_hash`: the VBF interface hash (version 2: over the exported uids in ascending order and the structure of their types, no names), checked against the rebuilt exports |

The signature covers the manifest, hence `vbf_core_hash`, hence every core byte of the module. The container's own `pt_sha256` of the module section is **in addition**: it binds the exact plaintext bytes including non-core sections, while the VBF hashes bind the logical content and let a recipient strip debug sections without invalidating the signature when only the core hash was bound. The verification chain at the VRE ([`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4.2) needs three agreeing values (manifest, module header, recomputation) and fails closed otherwise; those checks are V13 and V14 of [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md).

## 4.4 Source recovery facts (tag `0017`, DCVBF payload)

A **DCVBF** (Dual Conversion Vetra Bytecode Format, the set [`../dcvbf/`](../dcvbf/)) is a VBF module plus extra sections that allow converting it back to Vetra source. It may be sealed as the portable payload (`--seal-payload=dcvbf`); recovery of source is allowed **only** to a holder of a **Vetra Certificate (VC)** authorized for it ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1). Plain VBF (`payload_kind = 1`) offers no source recovery. Facts about DCVBF that the seal relies on (stated by the VBF and DCVBF sets): a DCVBF module uses the **required feature bit 12 `DCV`**; its extra sections are **non-core VBF section kinds 48 to 63**, hashed into `full_hash`; and `required_features` is part of `core_hash`, so a DCVBF module's `core_hash` **differs** from the core hash of its plain projection (the same module without the extra sections and without bit 12). Consequently, for `payload_kind = 3` the fields of tag `0011` describe the **DCVBF module as shipped**: `vbf_required_features` has bit 12 set and `vbf_core_hash` is the DCVBF's own core hash. Following the DCVBF set ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 4), the manifest of a DCVBF payload binds `vbf_core_hash`, `vbf_full_hash` (`FULL_HASH_PRESENT` set) and `dcvbf_extra_hash` together. The three are consistent **only for the sealed form** of the module: inside the container the module carries `DCVW` with count 0 (the one-byte payload `00`) and the recovery wraps live in the container-level recovery-wrap records of Section 6.1, so `full_hash` does not change when a key holder adds or removes a recipient; an **unsealed** module keeps its wraps in `DCVW` and its `full_hash` does change on rewrap, which is why only the sealed-form value is ever bound. The roles stay distinct: `dcvbf_extra_hash` covers `DCVM` and the encrypted kinds 50 to 63 (not `DCVW`; domain prefix `DCVxtra`, [`../dcvbf/5-recovery-manifest-and-wrap-sections.md`](../dcvbf/5-recovery-manifest-and-wrap-sections.md) Section 6) and identifies the recovery layer, `vbf_full_hash` covers every section of the sealed form, and `vbf_core_hash` identifies the code (bit 12 included). A reader that does not know bit 12 refuses the module (an unknown required feature, V9); a VRE that supports `DCV` lowers the module by ignoring the non-core extra sections. **Resolved (R7-SEAL-21, decision of [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 4)**: recovery wraps are kept out of the module bytes that the container hashes as one section (`pt_sha256`, `ct_sha256`); they are container-level recovery-wrap records outside the signed bytes (Section 6.1), so changing a recovery wrap needs neither the publisher key nor a re-seal. `vetra seal` empties `DCVW` and writes the records; `vetra seal export --what=payload` moves them back into `DCVW` of the exported module. Tag `0017` adds a fixed 74-byte value:

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 1 | `recovery_policy`: 0 not recoverable (the extra sections are shipped but never released), 1 recoverable only with a VC authorizing `source-recovery` |
| 1 | 1 | reserved, zero |
| 2 | 2 | `dcvbf_major` (format major, owned by the DCVBF set; `2` for DCVBF 2.0, which requires VBF 2.0) |
| 4 | 2 | `dcvbf_minor` (`0`) |
| 6 | 4 | `dcvbf_required_features`: a copy of the **module header `required_features` word** (bit 12 `DCV` included; version 2 may also carry bits 13 to 15); the module header is authoritative and the two must agree. It is **not** the `recovery_features` word of the `DCVM` manifest (bits `INNER_ZSTD`, `SHARE_WRAP`, `SERVICE_WRAP` and, in version 2, bit 3 `INNER_VLZ`), which is internal to the module ([`../dcvbf/5-recovery-manifest-and-wrap-sections.md`](../dcvbf/5-recovery-manifest-and-wrap-sections.md) Section 3) |
| 10 | 32 | `dcvbf_extra_hash`: SHA-256 over `"DCVxtra" 0x00`, the leaf hash of `DCVM` and the leaf hashes of kinds 50 to 63 in table order, as defined by the DCVBF set; excludes `DCVW` and the recovery-wrap records; covered by the signature; consistent with `vbf_full_hash` in the sealed form (text above); in version 2 it covers the two text sections `RTX1` and `RTX2` (kinds 58 and 59) automatically, because they lie in the range 50 to 63 |
| 42 | 32 | `recovery_authority`: Ed25519 public key of the organization (VC issuer) whose chain must authorize recovery; 32 zero bytes = any organization trusted for scope `source-recovery` |

The DCVBF module is stored in a section of kind 9 `DCVBF_MODULE` (Section 7.1); the extra sections inside it are not separate container sections, so the container encrypts the module as one unit (only the recovery wraps are container-level records, Section 6.1) and the **agent** enforces the release rule of [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7.5.

---

# 5. Signature Records

The signature table is a sequence of variable-length records, each 8-aligned.

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `rec_len`: total record length including attached certificate bytes, multiple of 8 |
| 2 | 1 | `role`: 1 publisher, 2 notary (timestamp), 3 organization, 4 local endorsement |
| 3 | 1 | `sig_alg`: 1 = Ed25519 pure |
| 4 | 4 | reserved, zero |
| 8 | 32 | `public_key`: the signer's Ed25519 public key |
| 40 | 64 | `signature` |
| 104 | 2 | `cert_len`: length of an attached Vetra Certificate chain (`0` = none) |
| 106 | 6 | reserved, zero |
| 112 | `cert_len` | VC bytes (Vetra Certificate, format of [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md); R7-SEAL-10 resolved), then zero padding to 8 |

**Suite 2 record** (`sig_alg` 2, hybrid, [`2-cryptographic-design.md`](2-cryptographic-design.md) Section 3.1). Bytes 0 to 111 are laid out as above (`public_key` and `signature` hold the Ed25519 half), then:

| Offset | Size | Field |
| --: | --: | :--- |
| 112 | 2592 | `pq_public_key`: ML-DSA-87 |
| 2704 | 4627 | `pq_signature` |
| 7331 | 5 | zero |
| 7336 | `cert_len` | VC bytes, then zero padding to 8 |

`rec_len` is `7336 + cert_len` rounded up to 8. All records of a suite 2 container have `sig_alg` 2. Certificates for hybrid signers are not defined yet: `cert_len` is 0.

- The publisher signature message of suite 1 is `"vetra-seal/v1/manifest\0" || manifest_bytes`; other roles sign `"vetra-seal/v1/cosig\0" || role || manifest_bytes || publisher_signature` ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 3).
- The **public key sits next to its signature**, as required, but it is never trusted because it is there: trust comes from the trust store ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md)). The same rule as the VVM statement "verification keys are never taken from the image itself" ([`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) Section 9).
- A local endorsement (role 4) is added by an installation after a successful transaction and lives in the cache record, not in the shared file.

---

# 6. Key-Wrap Records

Fixed 104-byte records, **outside** the signed bytes (so re-sharing can add recipients without the publisher key).

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `rec_len` = `104` |
| 2 | 1 | `wrap_alg`: 1 = X25519-HKDF-SHA256-XChaCha20-Poly1305 (suite 1); 2 reserved for HPKE Base |
| 3 | 1 | `flags`: bit 0 `GROUP_KEY` (the recipient key is an organization or group key) |
| 4 | 4 | reserved, zero |
| 8 | 16 | `recipient_key_id` = `key_id(P)` |
| 24 | 32 | `ephemeral_public` = `E` |
| 56 | 48 | `wrapped_key`: 32-byte ciphertext of `K` plus the 16-byte tag |

An unencrypted (`sign`) container has `wrap_count = 0`.

## 6.1 Recovery-Wrap Records (DCVBF Payload)

Fixed **128-byte** records that wrap the **recovery key** of a DCVBF module to a Vetra Certificate holder; decided by [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 4 (option A: recovery wraps live outside the signed bytes, at container level). They sit in a table of `rwrap_count` records **directly after the key-wrap table** (at `wrap_off + wrap_len`), inside the metadata block, outside the signed bytes, before the section table. The count is announced in the fixed header (offset 58, `rwrap_count`) and the capability by flag bit 6 `RECOVERY_WRAPS` (repeated in the signed manifest `flags`).

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 2 | `rec_len` | `128` |
| 2 | 1 | `wrap_alg` | `1` = X25519-HKDF-SHA256-XChaCha20-Poly1305 (suite 1), as in the key-wrap record |
| 3 | 1 | `flags` | bit 0 `GROUP_KEY` (the recipient key is an organization or group key), as in the key-wrap record |
| 4 | 1 | `tier` | `1` or `2`: which recovery key is wrapped |
| 5 | 1 | `wrap_kind` | `0` direct, `1` share (a Shamir share of the tier key), `2` service |
| 6 | 1 | `share_index` | `0` unless `wrap_kind` is 1 |
| 7 | 1 | `threshold` | `0` unless `wrap_kind` is 1 |
| 8 | 16 | `recipient_key_id` | `key_id(P)`, same offset as in the key-wrap record |
| 24 | 32 | `ephemeral_public` | `E`, same offset |
| 56 | 48 | `wrapped` | 32-byte ciphertext plus 16-byte tag, same offset |
| 104 | 16 | `rec_id` | the module's `DCVM.rec_id`: which recovery set the record belongs to |
| 120 | 8 | reserved | zero |

| Rule | Statement |
| :--- | :--- |
| presence | records exist only when the container is `ENCRYPTED` and `payload_kind` is 3; flag bit 6 is set exactly in those containers (also when `rwrap_count` is currently 0, so that a key holder can add the first record without the publisher key); a container with bit 6 clear has `rwrap_count = 0` |
| meaning | identical to a `DCVW` record of the DCVBF module: the derivation binds the SHA-256 of the module's `DCVM`, so a record is valid only for the module whose `DCVM` it was made for; the module inside the container carries `DCVW` with count 0 |
| authenticity | none by itself, as for key wraps; the key commitment in `DCVM` (inside the signed `dcvbf_extra_hash`) decides whether an unwrapped key is the right one |
| editing | `vetra seal rewrap --recovery` (and `vetra dcvbf rewrap`) add or remove records and update `rwrap_count`, the padding, `meta_len`, `sect_off` and the section offsets, `hdr_crc32c` and the trailer's `container_len`; no signed byte changes, so the signature stays valid |
| sorting | records sorted by `(recipient_key_id, tier, share_index)` |
| limits | at most 1024 records; every record's `rec_len` is 128 and its reserved bytes zero, otherwise `ERR_SEAL_CONTAINER_INVALID` |
| integrity risk | an attacker who can edit the container can delete records (denial) or add junk records (ignored after a failed AEAD); it cannot make a wrong key accepted and cannot add a wrap without the key material |

The 128-byte record layout is that of [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 4; no byte vector of a record exists for the 156-byte VBF 2.0 example module, because the prototype of the DCVBF example builds the recovery plaintext layer only ([`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) Section 11). The worked container of [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md) has `rwrap_count = 0` and flag bit 6 clear.

---

# 7. Section Table and Sections

Section table entry, 32 bytes:

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `section_id` |
| 2 | 2 | `kind` |
| 4 | 2 | `target_idx` |
| 6 | 2 | `flags` |
| 8 | 8 | `offset` from the container start (64-aligned) |
| 16 | 8 | `stored_len` (equals manifest `ct_len`) |
| 24 | 4 | `seg_count` |
| 28 | 4 | reserved, zero |

The table holds locators only. Every identity-bearing value (lengths, hashes, kind, target) is in the manifest; a mismatch between table and manifest is `ERR_SEAL_CONTAINER_INVALID`.

## 7.1 Section kinds

| Kind | Name | Content | Encrypted by default |
| --: | :--- | :--- | :-: |
| 1 | `VBF_MODULE` | the portable VBF module (format owned by the VBF set) | yes |
| 2 | `MACHINE_SLICE` | a complete native image for one target: a PE, ELF or Mach-O file, or a `.vmar` | yes |
| 3 | `SOURCE_BUNDLE` | canonical source archive (only with `--seal-payload=source`) | yes |
| 4 | `DEBUG_SYMBOLS` | debug information for one target or for the VBF module | yes, `GRANT_REQUIRED` |
| 5 | `RESOURCES` | assets | yes |
| 6 | `HOST_STUB` | the unencrypted launcher stub of a native wrapper (Section 8.2) | no |
| 7 | `INTERFACE` | exported type and function signatures, so that a dependent can be compiled without decrypting the implementation | optional |
| 8 | `EXTERNAL_REF` | no bytes stored; names the digest of a sibling or host file (detached signature, `.vmar` `SIG`) | no |
| 9 | `DCVBF_MODULE` | the portable DCVBF module (format owned by the DCVBF set); used instead of kind 1 when `payload_kind` is 3 | yes |
| `0x8000+` | private | ignorable if the `IGNORABLE` flag is set | per flag |

## 7.2 Section flags

| Bit | Name | Meaning |
| --: | :--- | :--- |
| 0 | `CLEARTEXT` | stored unencrypted; `ct = pt` |
| 1 | `EXTERNAL` | bytes are not in the container (`EXTERNAL_REF`) |
| 2 | `IGNORABLE` | a reader that does not know the kind may skip it |
| 3 | `GRANT_REQUIRED` | decryption needs an explicit export or debug grant ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7) |
| 4 | `LAZY` | decrypt on first use, not at load |

## 7.3 Segment framing of an encrypted section

```text
stored section = seg(0) | seg(1) | ... | seg(n-1)
seg(i)         = ciphertext (len = min(S, plain_len - i*S)) | tag (16 bytes)
n              = max(1, ceil(plain_len / S)),  S = 2^seg_size_log2
```

A zero-length section is one empty segment (16 bytes, the tag), so that `is_last` and `plain_len` are authenticated.

## 7.4 Fat containers

A fat container (flag `FAT`) holds one `MACHINE_SLICE` per target, optionally one `VBF_MODULE` shared by all targets (`target_idx = 0xFFFF`) and per-target `DEBUG_SYMBOLS`. A consumer picks the slice matching its OS, architecture, `isa_level` and `cpu_features`; if none matches it rematerializes from the `VBF_MODULE` ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md)). Without a `VBF_MODULE` and without a matching slice the container cannot run there: `ERR_SEAL_SCOPE_DENIED` with the message "no slice and no portable payload for target".

---

# 8. Hosts: `.vmar`, PE, ELF, Mach-O, Detached

Where the container lives depends on the artifact:

| Artifact | Where the container is | Metadata at the top of |
| :--- | :--- | :--- |
| sealed `.vmar` or `.vseal` file | the whole file; offset 0 | the file |
| sign-only `.vmar` | the `SIG` section (Section 8.1) | the `SIG` payload (the block is the `SIG` payload start) |
| native executable or library (`.exe`, `.dll`, ELF, Mach-O) | a dedicated section or segment (Section 8.2) behind an unencrypted launcher stub | the section payload |
| detached | a sibling file `<name>.vsig` | the file |

## 8.1 The `.vmar` `SIG` section (R6-VVM-06)

A `.vmar` with flag `SIGNED` (bit 1) carries a `SIG` section (kind 10) whose payload is a **complete metadata block** with `DETACHED`, mode `sign`, `wrap_count = 0`, and one `EXTERNAL_REF` section whose `pt_sha256` equals the image's own `content_sha256` (which excludes `SIG`, so there is no circularity). Verification:

1. `SIGNED` set implies `SIG` present; `SIG` present without `SIGNED` is rejected.
2. parse the block, verify signature records, check trust;
3. check the `EXTERNAL_REF` digest equals the recomputed `content_sha256`.

This is the platform meaning of "the signature covers `content_sha256`". The VVM `header` check order is kept: verification happens in the `header` check before any other check treats the content as meaningful ([`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) Section 9); the `SIG` kind and `SIGNED` flag already exist in the format, so **no `isa_rev` change** is needed (**R7-SEAL-17** for ratification).

## 8.2 Native wrappers

A sealed native executable is **a small unencrypted launcher stub that carries a sealed container**. The OS loader runs the stub; the stub finds the container and asks the local seal agent (or the in-process verifier plus agent) to verify, rematerialize or select a slice, and execute ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md)). The original executable image is stored as an encrypted `MACHINE_SLICE`.

| Host | Placement | Locator | Notes |
| :--- | :--- | :--- | :--- |
| PE (`.exe`, `.dll`) | section named `.vseal`, read-only, not discardable, file-aligned to 512 and virtually page-aligned | trailer at end of file, else the PE section table | Authenticode, if applied, covers the wrapper and is independent of the seal; the Authenticode certificate table follows the overlay, so the trailer search skips it by reading the PE security directory first (**R7-SEAL-12**) |
| ELF (executable, `.so`) | section `.vseal` in a `PT_NOTE`-described read-only segment; note name `VETRA`, note type `0x5345414C` | trailer at end of file, else section headers | the stub is an ordinary static ELF |
| Mach-O (executable, `.dylib`) | segment `__VSEAL`, section `__seal`, read-only | trailer, else load commands | code signing and notarization apply to the stub; they must be re-applied after sealing (the segment is inside the signed range) |
| `.vmar` | none; the container is the file | offset 0 | |

The **stub is cleartext** (a `HOST_STUB` section hashed in the manifest) and cannot protect itself: an attacker who replaces the stub of a file they hold simply does not run the seal check on **their own copy**. That is outside the threat model (sealing cannot stop a person from running code on their own machine); what the stub guarantees is that the shipped file, run through the shipped stub, verifies. A stub must never contain secrets.

**Libraries loaded by foreign loaders** (a `.so` loaded by a non-Vetra process with `dlopen`, a `.dll` loaded with `LoadLibrary`) cannot be encrypted, because the foreign loader needs the machine code in clear. They are **signed detached** (`.vsig`, mode `sign`, `EXTERNAL_REF` of the library digest) and the check happens in the Vetra side that decides to load them (`natives.require_signed`, **R6-VRE-17**; [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 4). Libraries loaded only by the VRE module loader may be fully sealed and loaded from the protected region by the VRE's own loader.

## 8.3 Why not make the OS container itself the seal

An ELF or PE header must begin the file for the OS loader. Encrypted machine code cannot be mapped by the OS. So the sealed native file is a wrapper whose first bytes are the host header; the "top of the code" in the owner's sense is the top of the **Vetra payload region** (the section start), and the trailer provides uniform discovery. Files that are Vetra formats from byte 0 (`.vmar`, `.vseal`) have the metadata block at offset 0.

## 8.4 Detached Signature of a Boot (`vetra.boot.kernel`)

The sections above do not say how a `.vsig` is laid out when it covers the files a boot loader reads. This profile does. It is the reading of the check `verify/detached` of the `mvc` toolkit (a function over bytes the caller has read; Vetra ships no boot loader), **accepted as recommendation on 2026-12-04** under the standing instruction to follow the recommendation ([`../boot/1-machine-boot.md`](../boot/1-machine-boot.md) Section 9). The sealing tools do not write such a file yet; what they have to build is listed below the table.

| Item | Rule of the profile |
| :--- | :--- |
| file | the metadata block followed directly by the trailer, nothing else; `container_off` 0; `container_len` = `meta_len`; metadata at most 1 MiB. Name: `kernel.elf.vsig` beside the kernel |
| header | `format_major` 1, suite 1, flags `DETACHED`, with or without `DETERMINISTIC`; `sig_count` 1, `sig_len` 112, `wrap_count`, `wrap_len` and `rwrap_count` 0; `section_count` 1 to 3 and equal to the count in the manifest |
| manifest | tags `0001` to `000B`, `000F` and `0010` are required; `000D` and `000E` are accepted; `0011` to `0015` and `0017` are refused (`ERR_SEAL_REBUILD_FAILED`: a loader cannot meet them); unknown ignorable tags are accepted; `000C` is absent (nothing is encrypted) |
| product and trust | `product_id` is `vetra.boot.kernel`; the one signature record is the publisher's (role 1, Ed25519, `cert_len` 0), and its key equals the one the caller trusts. Countersignatures and certificates are refused |
| target | at least one entry with `os_id` 6, `arch_id` 1, `container_kind` 2, `abi_id` 1, `cpu_features` 0; `isa_level` is not looked at |
| sections | `section_id` 1 the kernel (required), 2 the initial files, 3 the command line; listed in rising order, in the manifest and in the table. `kind` 8 `EXTERNAL_REF`, flags exactly `CLEARTEXT` and `EXTERNAL`, `target_idx` `0xFFFF` or the target above; `pt_len` = `ct_len` = length of the file; `pt_sha256` = `ct_sha256` = SHA-256 of the file; `nonce_prefix` zero. Table entry: `offset`, `seg_count` and reserved 0, `stored_len` = `ct_len` |
| files and sections | every section needs its file and every file the caller hands over needs its section (`ERR_SEAL_MANIFEST_MISMATCH` otherwise). An empty file is not signed |
| release counter | compared with the lowest one the caller accepts (the highest a loader has stored); a lower one is `ERR_SEAL_ROLLBACK` |
| time | `not_after` is 0 (`ERR_SEAL_EXPIRED` otherwise): a loader has no trusted clock |
| not checked | revocation, the trust store, scope policy (`intended_scopes` only has to name defined scopes), `signed_at` |
| coverage | as Section 10: the minor format number and the header checksum are not signed |

What the sealing item has to build to write one:

| Need | Detail |
| :--- | :--- |
| a detached `sign` output | flags `DETACHED`, no content key, no key wraps, no payload sections: metadata block and trailer only |
| external sections | `EXTERNAL_REF` entries computed from files that stay outside, with the section ids above chosen by the role of each file (kernel, initial files, command line), not by their order on a command line |
| the bare metal target | `os_id` 6 with `container_kind` 2 and a triple string of at most 128 bytes |
| the product and the counter | `--product=vetra.boot.kernel` or an equivalent, and a release counter the signer raises with each release |
| publisher key export | the 32 byte public key in a form a program can build in |
| a test vector | one `.vsig` with its three files and public key, so that the check and the tool are checked against each other; until then the check has only read files its tests wrote |

---

# 9. Trailer

32 bytes at the end of the container, 16-aligned:

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 8 | `trailer_magic` = `56 53 45 41 4C 54 52 4C` (`VSEALTRL`) |
| 8 | 8 | `container_off`: offset of the container start within the host file |
| 16 | 8 | `container_len`: length from the container start to the start of the trailer |
| 24 | 4 | `trailer_crc32c`: CRC-32C of bytes `0 .. 23` |
| 28 | 4 | reserved, zero |

The trailer is an accelerator for discovery only (like a ZIP end-of-central-directory record). It is not trusted: the header at `container_off` must parse and verify independently, and a trailer whose offsets disagree is `ERR_SEAL_CONTAINER_INVALID`.

---

# 10. Hash Coverage

| Value | Covers | Signed |
| :--- | :--- | :-: |
| signature (publisher) | `DST || manifest bytes` | itself |
| manifest | identity, suite, algorithms, targets, section hashes (clear and cipher), VBF facts, key commitment | yes (by the signature) |
| `pt_sha256`, `ct_sha256` per section | each section's plaintext and stored bytes | via the manifest |
| segment AEAD tag | segment plaintext, `container_id`, `section_id`, index, last flag, plaintext length | by `K` |
| key-wrap record | `K` for one recipient, bound to `container_id` and `SHA-256(manifest)` | by the AEAD, not by the signature |
| recovery-wrap record | the DCVBF recovery key for one recipient, bound to the module's `DCVM` hash | by the AEAD, not by the signature; the recovery key is committed in `DCVM`, which is inside the signed `dcvbf_extra_hash` |
| header | locators and counts | by CRC only; suite and flags mirrored in the manifest |
| trailer | locators | by CRC only; not trusted |
| host wrapper headers (PE, ELF, Mach-O) | the stub's layout | no; only the stub bytes are hashed (as `HOST_STUB`) |

---

# 11. Parsing Rules and Limits

| Rule | Value |
| :--- | :--- |
| maximum sections | 64 |
| maximum targets | 32 |
| maximum signature records | 8 |
| maximum wrap records | 4096 (a group key is preferred for larger audiences, [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 6) |
| maximum recovery-wrap records | 1024 (`rwrap_count`, Section 6.1) |
| maximum metadata block | 1 MiB |
| manifest string lengths | `product_id` at most 256 bytes; `version` at most 64 bytes; `triple` at most 128 bytes |
| duplicate `section_id`, tag order violation, unknown critical tag, nonzero reserved bytes | `ERR_SEAL_CONTAINER_INVALID` |
| arithmetic | every length is range-checked in 64-bit arithmetic before use; sums that overflow are invalid |
| resources before verification | a parser allocates at most `meta_len` plus small constants before the signature verifies; section data is not read before |

---

# 12. Cross-Links

[`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`2-cryptographic-design.md`](2-cryptographic-design.md) · [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) · [`../dcvbf/5-recovery-manifest-and-wrap-sections.md`](../dcvbf/5-recovery-manifest-and-wrap-sections.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) · [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) · [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)
