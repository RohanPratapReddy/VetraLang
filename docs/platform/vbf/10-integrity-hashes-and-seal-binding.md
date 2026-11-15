# VBF INTEGRITY: HASHES AND HOW THE SEAL SIGNATURE COVERS THEM

- **NOTE**: This file defines how a VBF module is hashed (per-section leaf hashes, the core hash, the full hash and the derived interface hash), why the module carries **no signature of its own**, and the exact fields the seal manifest must carry so that its signature covers the VBF module. Status: **DESIGN**. The hash algorithm is SHA-256.
- **NOTE (consistency with the seal set)**: the seal set states that the portable payload is an encrypted VBF module and that plaintext hashes are reproducible ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md)). Its manifest entry `portable` already carries the fields of Section 4.1 ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 4.3); the remaining differences are listed in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) Section 6.

## Table of Contents

1. [Why Hash Logical Content](#1-why-hash-logical-content)
2. [Leaf, Core and Full Hash](#2-leaf-core-and-full-hash)
3. [Header Consistency and Verification Order](#3-header-consistency-and-verification-order)
4. [No Signature Inside VBF; Seal Binding](#4-no-signature-inside-vbf-seal-binding)
5. [The Interface Hash](#5-the-interface-hash)
6. [Comparison With `.vmar` Integrity](#6-comparison-with-vmar-integrity)
7. [Algorithm Agility](#7-algorithm-agility)
8. [Cross-Links](#8-cross-links)

---

# 1. Why Hash Logical Content

| Requirement | Consequence |
| :--- | :--- |
| identity independent of compression | hashes are computed over **raw** (decompressed) payloads |
| debug data removable without changing what a signature covers | two hashes: **core** (code-bearing sections) and **full** (core plus debug) |
| hash does not include itself | `core_hash` and `full_hash` are header fields **excluded** from their own inputs; they are not hashes of the header bytes |
| structure changes are detected | the section kinds, sizes and flags are inside the leaf hashes; the section table is thereby covered without hashing offsets (offsets are derivable from sizes) |
| domain separation | every hash input starts with a distinct tag so a leaf can never be confused with a core or full input |
| a skipped (unknown optional) section stays covered | its raw bytes enter the leaf hash like any other |

# 2. Leaf, Core and Full Hash

## 2.1 Leaf hash

For a section with kind `k` (`u16`), logical flags `lf` (`u16`: the section flags **with the compression bits cleared**, so only `OPTIONAL` remains), raw size `n` (`u32`) and raw payload `P`:

```text
leaf(section) = SHA-256( 0x00 || k:u16le || lf:u16le || n:u32le || P )
```

## 2.2 Core hash

Core sections are those of kinds below 32, in table order:

```text
core_input = "VBFcore" 0x00                     # 8 bytes: ASCII VBFcore, then NUL
          || major:u16le
          || required_features:u32le
          || (flags & 0x2):u32le                # content flags: LIBRARY only
          || leaf(s_1) || leaf(s_2) || ...      # core sections in table order
core_hash  = SHA-256(core_input)
```

`minor`, `optional_features` and `HAS_DEBUG` are **not** in the core hash: a minor revision that only adds optional sections, or the removal of debug data, does not change module identity.

## 2.3 Full hash

```text
full_input = "VBFfull" 0x00                     # 8 bytes
          || major:u16le || minor:u16le
          || flags:u32le
          || required_features:u32le
          || optional_features:u32le
          || core_hash                           # 32 bytes
          || leaf(s_1) || ...                    # non-core sections (kinds 32 and above) in table order
full_hash  = SHA-256(full_input)
```

A module without non-core sections still has a `full_hash` (it binds `minor` and `optional_features`).

## 2.3.1 Hash cost

Design target: hashing is linear in the raw size (one pass, SHA-256 throughput of the host, hardware accelerated where present); the number of SHA-256 compressions is `ceil((n + 9) / 64)` per section plus a constant for the two outer hashes. Computing leaf hashes while decompressing avoids a second pass.

## 2.4 Worked values

The module of [`18-worked-example.md`](18-worked-example.md) has six sections and no non-core section; its leaf, core and full hashes are computed there byte by byte and cross-checked with `sha256sum`.

# 3. Header Consistency and Verification Order

A verifier computes and compares **in this order**; the first mismatch stops verification (check `container`, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 3):

| Step | Check |
| :-: | :--- |
| 1 | magic, `major`, `header_size`, flags, features, reserved bytes |
| 2 | section table well formed |
| 3 | per section: decompress (capped), compute the leaf hash |
| 4 | `core_hash` equals the recomputed value |
| 5 | `full_hash` equals the recomputed value |
| 6 | **only then** parse payloads |

Parsing before hashing would expose the parser to bytes whose integrity is not yet established; the seal verifies its signature first (so hostile bytes rarely reach this far) and VBF verifies hashes next.

# 4. No Signature Inside VBF; Seal Binding

VBF has no `SIG` section and no signature field. Reasons: (1) the seal layer already signs a canonical **manifest** with a per-installation or publisher Ed25519 key and encrypts the payload ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) Section 3), so a second signature would duplicate trust decisions; (2) a signature inside the module would have to exclude itself from the hashes and would make stripping and re-sealing awkward; (3) VBF modules must also be usable unsigned in one trust domain (the seal's `internal` toggle).

## 4.1 What the seal manifest must carry for a VBF payload

| Manifest field | Source | Purpose |
| :--- | :--- | :--- |
| `vbf_major`, `vbf_minor` | header | readers can refuse before decrypting if they do not support the major |
| `vbf_core_hash` (32 bytes) | header `core_hash` | **mandatory**: the signed identity of the code |
| `vbf_full_hash` (32 bytes) | header `full_hash` | optional: present when debug sections are shipped and must be bound |
| `vbf_required_features` | header | refuse early on unsupported features |
| `vbf_ptr_width`, `vbf_endian` | `META` | refuse a cross-platform target class the module is specialized against |
| `vbf_raw_size` | file size of the plaintext module | resource limit before decrypt-and-parse |
| `vbf_interface_hash` | Section 5 | link-time check of exports against the manifest |
| `payload_kind` | seal | identifies the payload as a VBF module (versus embedded source) |

The signature covers the manifest, hence covers `vbf_core_hash`, hence (SHA-256 collision resistance) covers every core section byte: code, types, constants, data, imports, exports, target requirements. Debug data is covered only if `vbf_full_hash` is present.

## 4.2 Verification chain at the VRE

```text
seal signature over manifest  ->  manifest.vbf_core_hash
decrypt payload (AEAD tag authenticates the ciphertext)
recompute core_hash of the plaintext module  ==  manifest.vbf_core_hash  ==  header.core_hash
recompute full_hash (if bound)  ==  manifest.vbf_full_hash
parse + verify (safe level)  ->  lower  ->  check exports against vbf_interface_hash
```

Three agreeing values (manifest, header, recomputation) are required; any disagreement fails closed ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 5). The AEAD tag protects the ciphertext and the hash chain protects the plaintext structure; neither replaces the other.

## 4.3 Stripping and re-sealing

A recipient may strip debug sections: `core_hash` is unchanged, so a signature that bound only `vbf_core_hash` stays valid and the stripped module verifies against the same manifest. If the manifest bound `vbf_full_hash`, stripping invalidates it, and the recipient must not strip before verification.

**DCVBF payloads.** For a payload that is a DCVBF module ([`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)) the same chain applies to the module **as stored**: bit 12 is part of `required_features`, hence of `core_hash`, so `vbf_core_hash` is the DCVBF module's own core hash; the recovery sections (kinds 48 to 63) are non-core and enter `full_hash`; and the seal additionally binds them through `dcvbf_extra_hash` ([`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 3). `vbf strip` must not be applied to such a module; the only strip of a DCVBF module is the irreversible `vetra dcvbf strip-recovery` (option `--keep-debug` keeps the debug sections) ([`../dcvbf/9-strip-recovery-and-downgrade-resistance.md`](../dcvbf/9-strip-recovery-and-downgrade-resistance.md)).

# 5. The Interface Hash

`interface_hash` is **computed**, not stored in the header (it is derived from content already hashed):

```text
interface_hash = SHA-256( "VBFifce" 0x00 || for each export in EXPT order:
                          path-bytes(name) || kind:u8 || typehash(type of the export) )
```

where `path-bytes` is the sequence of segments rendered as ASCII names joined by the byte `0x3A 0x3A` (`::`) with a leading `$std` marker byte for `root`, and `typehash` is SHA-256 of the canonical structural serialization of the type (the type table entries it reaches, serialized with ids replaced by structural content, so two modules with different type ids but equal types agree). It exists so a consumer or the seal can check that a lowered module exports exactly the interface the manifest promised, independent of table numbering. The serialization of `typehash` input is **PENDING CONVENTION (R8-VBF-19)** until the first implementation fixes the byte-level form; the hash is part of the manifest only if both sides implement the same convention.

# 6. Comparison With `.vmar` Integrity

| Aspect | `.vmar` ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 8) | VBF |
| :--- | :--- | :--- |
| per-section check | CRC-32C | none in the table; SHA-256 leaf hashes are recomputed (CRC is not an integrity mechanism against an adversary and costs table bytes) |
| code hash | `code_sha256` over `CODE` | `core_hash` over all core sections |
| content hash | `content_sha256` over header parts and all sections except `SIG` | `full_hash` |
| signature | `SIG` section (design, rejected by the implemented VVM) | none; the seal manifest signs |
| debug independence | no | yes (core versus full) |

Accidental corruption in transit is detected by the same SHA-256 recomputation; a CRC is not needed.

# 7. Algorithm Agility

SHA-256 is fixed for major version 1. A change of hash function is a **major** version change (the field widths in the header would change too); the seal manifest's algorithm agility ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md), cryptographic design file) is independent: it governs signatures and encryption, not VBF content hashes.

# 8. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`18-worked-example.md`](18-worked-example.md) · [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)
