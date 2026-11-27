# VBF INTEGRITY: HASHES AND HOW THE SEAL SIGNATURE COVERS THEM

- **NOTE**: This file defines how a VBF module (format version **2.0**) is hashed (per-section leaf hashes, the core hash, the full hash and the derived interface hash), why the module carries **no signature of its own**, and the exact fields the seal manifest must carry so that its signature covers the VBF module. Status: **DESIGN**. The hash algorithm is SHA-256. Normative source of this version: `.dmp/.oth/round4/vbf-v2-format-contract.md` Section 9; ESTIMATE, MEASURED and COMPUTED have the meaning stated in [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md).
- **NOTE (what version 2 changes)**: (1) the set of core sections is `META`, `IMPI`, `TYPS`, `CNST`, `DATA`, `ENTY`, `EXPT`, `GRPH`, `FLOW`, `TREQ`, `PROF` (not `NAMS`, `IMPT`, `GLOB`, `FUNC`, `BODY`); (2) the **import closure enters the identity** through the `IMPI` leaf, which holds the `core_hash` of every imported module; (3) the module has **no name**, so two modules with equal code and equal imports have equal identity whatever their file name; (4) the interface hash is over exported **uids** and type structure, never over names; (5) `typehash` is now defined (it closes R8-VBF-19).
- **NOTE (consistency with the seal set)**: the seal set states that the portable payload is an encrypted VBF module and that plaintext hashes are reproducible ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md)). Its manifest entry `portable` already carries the fields of Section 4.1 ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 4.3); the remaining differences are listed in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) Section 6.

## Table of Contents

1. [Why Hash Logical Content](#1-why-hash-logical-content)
2. [Leaf, Core and Full Hash](#2-leaf-core-and-full-hash)
3. [Header Consistency and Verification Order](#3-header-consistency-and-verification-order)
4. [No Signature Inside VBF; Seal Binding](#4-no-signature-inside-vbf-seal-binding)
5. [The Interface Hash](#5-the-interface-hash)
6. [Comparison With `.vmar` Integrity](#6-comparison-with-vmar-integrity)
7. [Algorithm Agility](#7-algorithm-agility)
8. [UVCF Containers, 64-Bit Word Streams, and Analytical Sections (Additive)](#8-uvcf-containers-64-bit-word-streams-and-analytical-sections-additive)
9. [Cross-Links](#9-cross-links)

---

# 1. Why Hash Logical Content

| Requirement | Consequence |
| :--- | :--- |
| identity independent of compression | hashes are computed over **raw** (decompressed) payloads; the stored bytes of a compressed section are reproducible only with the VLZ reference encoder ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 5), and the seal binds the VBF hashes, not the file hash |
| identity includes the imports | an importer's identity depends on the `core_hash` of each module it imports (the `IMPI` leaf), so a rebuilt dependency makes a different importer ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)) |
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

`major` is `2`. `minor`, `optional_features` and `HAS_DEBUG` are **not** in the core hash: a minor revision that only adds optional sections, or the removal of debug data, does not change module identity. The core sections are those of the table of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5 below kind 32: `META`, `IMPI`, `TYPS`, `CNST`, `DATA`, `ENTY`, `EXPT`, `GRPH`, `FLOW`, `TREQ` and `PROF` (kind 9 is reserved and never present). Because `IMPI` is a core section, the `core_hash` values of the imported modules are inside this module's identity. Because no name exists anywhere in a core section, the file name of a module is not part of its identity.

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

A module without non-core sections still has a `full_hash` (it binds `minor` and `optional_features`). The formula is unchanged from the first draft; the `flags` word is the zero-extended `u16` header field.

## 2.3.1 Hash cost

Design target: hashing is linear in the raw size (one pass, SHA-256 throughput of the host, hardware accelerated where present); the number of SHA-256 compressions is `ceil((n + 9) / 64)` per section plus a constant for the two outer hashes. Computing leaf hashes while decompressing avoids a second pass.

## 2.4 Worked values

The module of [`18-worked-example.md`](18-worked-example.md) (`demo_sum`, 156 bytes) has five sections (`META`, `TYPS`, `ENTY`, `EXPT`, `FLOW`) and no non-core section; its leaf, core and full hashes are COMPUTED there byte by byte and cross-checked with `sha256sum`: `core_hash = fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3`, `full_hash = c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d4` (contract Section 12.2). The hash input of the core hash is `"VBFcore" 00 || 02 00 || 00 00 00 00 || 02 00 00 00 ||` the five leaves.

# 3. Header Consistency and Verification Order

A verifier computes and compares **in this order**; the first mismatch stops verification (check `container`, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 3):

| Step | Check |
| :-: | :--- |
| 1 | magic, `major` (must be 2), `header_size` (must be 96), flags, features, reserved bytes |
| 2 | section table well formed (variable length; `96 + table_length + sum(stored_size) == file_size`) |
| 3 | per section: decompress (capped; VLZ or zstd, ratio at most 1024), compute the leaf hash of the raw payload |
| 4 | `core_hash` equals the recomputed value |
| 5 | `full_hash` equals the recomputed value |
| 6 | **only then** parse payloads |

Parsing before hashing would expose the parser to bytes whose integrity is not yet established; the seal verifies its signature first (so hostile bytes rarely reach this far) and VBF verifies hashes next.

# 4. No Signature Inside VBF; Seal Binding

VBF has no `SIG` section and no signature field. Reasons: (1) the seal layer already signs a canonical **manifest** with a per-installation or publisher Ed25519 key and encrypts the payload ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) Section 3), so a second signature would duplicate trust decisions; (2) a signature inside the module would have to exclude itself from the hashes and would make stripping and re-sealing awkward; (3) VBF modules must also be usable unsigned in one trust domain (the seal's `internal` toggle).

## 4.1 What the seal manifest must carry for a VBF payload

| Manifest field | Source | Purpose |
| :--- | :--- | :--- |
| `vbf_major`, `vbf_minor` | header | readers can refuse before decrypting if they do not support the major; values `2`, `0` |
| `vbf_core_hash` (32 bytes) | header `core_hash` | **mandatory**: the signed identity of the code **and of its import closure** (the v2 `core_hash`) |
| `vbf_full_hash` (32 bytes) | header `full_hash` | optional: present when debug sections are shipped and must be bound (formula unchanged) |
| `vbf_required_features` | header | refuse early on unsupported features; the bits 13 `GRAPH`, 14 `VLZ` and 15 `UID64` are new, the early refusal rule is unchanged |
| `vbf_ptr_width`, `vbf_endian` | `META` (`ptr_width` and the endian bits of `pof`) | refuse a cross-platform target class the module is specialized against; meaning unchanged |
| `vbf_raw_size` | file size of the plaintext module (smaller than before: the module is nameless and uses the compact forms) | resource limit before decrypt-and-parse; the ratio cap 1024 is checked after decryption as before |
| `vbf_interface_hash` | Section 5 | link-time check of exports against the manifest (uid-ordered, nameless) |
| `payload_kind` | seal | identifies the payload as a VBF module (versus embedded source) |

The signature covers the manifest, hence covers `vbf_core_hash`, hence (SHA-256 collision resistance) covers every core section byte: code, types, constants, data, import identities, exports, target requirements. Debug data is covered only if `vbf_full_hash` is present. The layouts of the seal tags (`0011` portable, 118 bytes; `0017` source recovery, 74 bytes) do not change, only the values and the meaning of the hashes ([`../seal/3-container-format.md`](../seal/3-container-format.md) Sections 4.3 and 4.4).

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

**DCVBF payloads.** For a payload that is a DCVBF module ([`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)) the same chain applies to the module **as stored**: bit 12 is part of `required_features`, hence of `core_hash`, so `vbf_core_hash` is the DCVBF module's own core hash; the recovery sections (kinds 48 to 63, including the new text sections `RTX1` and `RTX2`, kinds 58 and 59) are non-core and enter `full_hash`; and the seal additionally binds them through `dcvbf_extra_hash`, whose formula is unchanged and which covers kinds 58 and 59 automatically (tag `0017` keeps its 74-byte layout; `dcvbf_major` is `2`, `dcvbf_minor` `0`; `dcvbf_required_features` copies the module header word, which may also carry bits 13 to 15) ([`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 3). The `plain_core_hash` of the plain projection is the v2 core hash with the kinds 48 to 63 removed and bit 12 cleared. `vbf strip` must not be applied to such a module; the only strip of a DCVBF module is the irreversible `vetra dcvbf strip-recovery` (option `--keep-debug` keeps the debug sections) ([`../dcvbf/9-strip-recovery-and-downgrade-resistance.md`](../dcvbf/9-strip-recovery-and-downgrade-resistance.md)).

# 5. The Interface Hash

`interface_hash` is **computed**, not stored in the header (it is derived from content already hashed):

```text
interface_hash = SHA-256( "VBFifce" 0x00 || for each exported uid, ascending:
                          kind:u8 || typehash(type of the entity) )
```

`kind` is the entity kind byte (`FUNC` 0, `GLOBAL` 1, `VARSET` 2) of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7.2, and the `tier` inside `S(ptr)` is a `u8` (the contract left both widths open; these are the choices of the prototype toolchain, which computed the interface hashes of `demo_sum` and `convert.vtra` with them, [`18-worked-example.md`](18-worked-example.md) Sections 5.4 and 8.1). **Exported entities carry no name**, so the hash contains none: it is over the exported uids in ascending order and the structure of their types. Entities that are alive only through the `KEEP` flag are not exported and are **excluded** from the interface hash (they are kept alive without becoming interface). `typehash` is SHA-256 of the canonical structural serialization `S(t)` of the type, so two modules with different type ids but equal types agree:

| Type | `S(t)` |
| :--- | :--- |
| `int` | `01 ULEB(width)` |
| `float` | `02 kind` |
| `ptr` | `03 tier S(pointee)` |
| `vec` | `04 S(elem) ULEB(lanes)` |
| `svec` | `05 S(elem) ULEB(min_lanes)` |
| `array` | `06 S(elem) ULEB(count)` |
| `struct` | `07 layout ULEB(align) ULEB(nfields) S(field)...` (the `NOMINAL` bit is part of `layout`; no name) |
| `handle` | `08 S(elem)` |
| `void` | `09` |
| `never` | `0A` |
| `fn` | `0B ULEB(n) S(param)... S(ret)` |
| `fnvar` | `0C ...` as `fn` with the variadic marker |
| `union` | `0D ULEB(align) ULEB(nfields) S(field)...` |
| `intptr` | `0E` |
| a pointee that closes a cycle | `F0 ULEB(distance on the current stack)` |

The serialization closes **R8-VBF-19**. The interface hash exists so a consumer or the seal can check that a lowered module exports exactly the interface the manifest promised, independent of table numbering. For a **library** the importer does not use this hash to bind (binding is by the exporter's `core_hash` in `IMPI`, [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 4); it is the check that two builds of the same interface agree.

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

SHA-256 is fixed for major version 2. A change of hash function is a **major** version change (the field widths in the header would change too); the seal manifest's algorithm agility ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md), cryptographic design file) is independent: it governs signatures and encryption, not VBF content hashes.

# 8. UVCF Containers, 64-Bit Word Streams, and Analytical Sections (Additive)

| Aspect | Rule |
| :--- | :--- |
| **UVCF Leaf Hashing** | Sections or bulk arrays encoded with UVCF ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) — 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) for `CNST`/`DATA`, tensors, `INOD`/`ELNK` DAG arrays, and `Domain 26` subtype `3` (`N=64`) 64-bit word streams — are hashed over their **raw (decompressed, decrypted)** payload. When `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap), `encrypted=1`, or `sealed=1` is set on a byte scalar (`N=8`) wrapper, leaf hashes and `core_hash` bind the logical UVCF bytes before transport wrapping. |
| **Core vs. Full Coverage of 64-Bit Domains** | Core sections (`core_hash`) cover `0x00` (56-bit Error Band), `0x01` (Fast-Ctrl Signals/Syscalls/IRQs), `0x02` (`$vmem`), `0x03` (Dunders & Kernels), `0x04` (Translational Engine), `0x20–0x24` (5 Consolidated System Domains), `0x80` (User IRQs), `0x82–0x84` (Dynamic Packages/Imports/Modules & Containers including `PGLM`/`GPUM`/`FRIT`/`GRPH`/`INOD`), and `0x85–0xFF` core payloads. Non-core sections (`full_hash` only) cover `0x81` (DCVBF Comments/Docstrings/Trivia), `ELNK(41)`, `GRAD(42)`, and `SEMH(43)`. |
| **`adv-math-calc` `SEMH(43)` Binding** | `SEMH(43)` stores `canonical_dataflow` (`h7`/`h3`/`h1`) semantic hashes plus `D_32` domain/codomain, differentiability, and piecewise breakpoints for `$fn`, `$cls`/`$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, and `$tensor`/`$poly`. Because `SEMH(43)` and `GRAD(42)` are non-core (`OPTIONAL`), stripping them preserves `core_hash` while `full_hash` binds them when present. |

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`18-worked-example.md`](18-worked-example.md) · [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)
