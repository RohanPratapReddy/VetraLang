# DCVBF: RELATION TO VBF AND THE EXTENSION MECHANISM

- **NOTE**: This file states exactly which VBF v2 facilities DCVBF uses, which it leaves unchanged, how the hashes behave, and what a plain VBF reader does with a DCVBF module. The extension mechanism is the one the VBF set documents for DCVBF ([`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 10, [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md)); nothing is invented here. DCVBF v2 (`dcv_major 2`) requires VBF v2 (`major 2`).
- **NOTE (status)**: DESIGN. Numbers are labelled ESTIMATE, MEASURED or COMPUTED.

## Table of Contents

1. [Reused Unchanged](#1-reused-unchanged)
2. [The Extension Points Used](#2-the-extension-points-used)
3. [Section Kind Assignment](#3-section-kind-assignment)
4. [Hashes and Identity](#4-hashes-and-identity)
5. [Behaviour of Readers](#5-behaviour-of-readers)
6. [Verifier Additions](#6-verifier-additions)
7. [What DCVBF Needs From VBF](#7-what-dcvbf-needs-from-vbf)
8. [Cross-Links](#8-cross-links)

---

# 1. Reused Unchanged

| VBF facility | Source | DCVBF use |
| :--- | :--- | :--- |
| 96-byte header, magic, variable-length section table (`kind` ULEB, `flags` u8, `stored_size` ULEB, `raw_size` ULEB only when compressed, offsets implicit) | [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) | identical; `major` 2, `minor` 0 |
| canonical `ULEB`, `SLEB`, little-endian fixed fields | same | every recovery section uses them |
| the uid space: 32-bit uids ASSIGNED by the canonical traversal, entity table `ENTY` with the row index as uid, upper 32 bits only with feature `UID64` | [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md), [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) | the keys of `RNAM`, `RMAP`, `RAST` uid references and `RRES` residue uids; the DCVBF uid space extends the core enumeration (Section 6.3 of [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md)) |
| the codec VLZ (stream header `props`, `dict_id`, `raw_len`, range coder bytes), the frozen dictionaries 1 and 2, the normative reference encoder and the decoder limits | [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) | inner compression of the text streams `RTX1` and `RTX2` |
| the 6-bit name alphabet (64 symbols) | version 1 of [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) | **not a storage form any more**: it survives as the validated symbol set of a name (`[A-Za-z0-9_]+`, first symbol not a digit, at most 255 bytes); names are written one byte per symbol and NUL-terminated |
| leaf, core and full hash | [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 2 | unchanged formulas; the core hash now includes the import closure through the `IMPI` leaf |
| canonical-form rules (minimal integers, sorted or dense tables, no empty sections, no hash tables stored) | [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) | apply to every recovery section; sparse key columns are delta coded as `key - previous - 1` |
| verifier, check list and error `ERR_INTERP_BYTECODE_VERIFY` | [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) | extended by one check (Section 6) |
| global limits | [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) | recovery sections obey them (2^31 - 1 per section, ratio cap 1024) |
| UVCF bulk container | [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md) | 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) for large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`), `Domain 26` subtype `3` (`N=64`), `compressed=1` (`[codec:16][raw_length:64][frame]`, VLZ `dict_id=1/2`), `encrypted=1`, `sealed=1` (tag `0017`) |

## 1.1 Unified 64-Bit (8-Byte) Operational Word Framing

DCVBF aligns with the Unified 64-Bit (8-Byte) VBF/DCVBF operational word (`operational-bytecodes-v14.xlsx`, `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12):

```text
[ Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0]) ]
```

| Classifier | Band / Role | DCVBF Relation |
| :-: | :--- | :--- |
| `0x00` | 56-bit Error Band (`[0x00:8 \| ns:24 \| local:32]`, `err.vrg`) | maps `DcvbfError` (`E7680..E7699`) |
| `0x01`–`0x04` | `0x01` Signals/Syscalls/`SIGTERM`/IRQs · `0x02` `$vmem` Control · `0x03` Dunders & Kernels · `0x04` Translational Engine | core execution/lowering; untouched by recovery stripping |
| `0x05`–`0x7F` | `0x05–0x1F` Reserved (`27`) · `0x20–0x24` 5 System Domains · `0x25–0x7F` Free Sys (`91`) | system-reserved / free system bands |
| `0x80` | User Custom IRQs (`R3<->R3` + `0x01` chaining) | user IRQ dispatch |
| `0x81` | DCVBF Comments, Docstrings, Trivia & Source-Recovery Annotations | `RTRV`/`RLIT`/`RSRC`/`RTX2`; **O(1) strippable without altering `core_hash`** |
| `0x82` | Dynamic Packages (Pure Vetra, Mixed, Pure Foreign) | package provenance & recovery metadata |
| `0x83` | Dynamic Imports (`IMPI`/`FRIT`/`RIMP`) | binds `RIMP` to core `IMPI`/`FRIT` import closure |
| `0x84` | Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`) | structural recovery & `adv-math-calc` DAGs (`RALT`/`RDER`/`RLNK`/`RAST`) |
| `0x85–0xFF` | Dynamic Workspace/3rd-Party/FFI/JIT | workspace, FFI, and JIT recovery extensions |

# 2. The Extension Points Used

| # | VBF extension point | DCVBF use |
| :-: | :--- | :--- |
| 1 | `required_features` bit 12 `DCV` | set in every DCVBF module; makes a plain VBF reader refuse the module |
| 2 | section kinds 48 to 63, non-core, hashed in `full_hash` | the recovery sections (Section 3) |
| 3 | format `major.minor` of VBF stays the base | DCVBF versions itself inside `DCVM` (`dcv_major 2`, `dcv_minor`) |
| 4 | vendor kinds 32768 and above | not used by this version; reserved for `OPTIONAL` DCVBF payloads of later versions |
| 5 | `optional_features` | not used (all 32 bits reserved and zero in 2.0) |
| 6 | feature bits 13 to 15 (`GRAPH`, `VLZ`, `UID64`) | set by the core when it uses them; not by DCVBF itself. The outer section compression of kinds 48 to 63 is always 0 (ciphertext is incompressible), so the header bit `VLZ` is not implied by `DCV`; the inner compression is declared in `DCVM` by `recovery_features` bit 3 |

Bit 12 is **never** set by plain VBF. The verifier rule "used implies declared" ([`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) check `features`) applies: a module with a section of kind 48 to 63 must declare `DCV`; a module declaring `DCV` must contain `DCVM` (kind 48).

# 3. Section Kind Assignment

Kinds 48 to 63 (all assigned since 2.1) are assigned by this set (VBF reserves them for it). All are non-core, so none enters `core_hash`; all enter `full_hash`.

| Kind | Name | Content | Encrypted | Tier | Required | Defined in |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- |
| 48 | `DCVM` | recovery manifest | no | - | yes | [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) |
| 49 | `DCVW` | recovery key wraps | no | - | yes (count may be 0) | same |
| 50 | `RSRC` | source file facts and layout script (the inserted bytes are text of `RTX2`) | yes | 1 | when fidelity at least `canonical` or any file is recorded | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) |
| 51 | `RMAP` | source map keyed by function uid | yes | 1 | no | same |
| 52 | `RNAM` | name table keyed by uid (rows; the strings are in `RTX1`) | yes | 1 | when any name is recovered | same |
| 53 | `RTRV` | trivia rows: comments, documentation, blank lines (texts in `RTX2`) | yes | 2 | no | same |
| 54 | `RLIT` | original literal kinds (spellings in `RTX2`) | yes | 2 | when `RAST` has literal references | same |
| 55 | `RAST` | source tree; node kinds are 16-bit construct codes | yes | 2 | when fidelity at least `semantic` through source | same |
| 56 | `RIMP` | import statements in original order (texts in `RTX2`) | yes | 2 | no | same |
| 57 | `RRES` | residue: source items absent from the core | yes | 2 | no | same |
| 58 | `RTX1` | tier 1 text stream (VLZ, `dict_id 1`): names, file names, tool lines | yes | 1 | when any tier 1 text exists | same |
| 59 | `RTX2` | tier 2 text stream (VLZ, `dict_id 2`): literal, comment, layout, attribute and import texts | yes | 2 | when any tier 2 text exists; requires `RTX1` | same |
| 60 | `RSYM` | symbol and type index | yes | 1 | no | [`20-recovery-instead-of-syntax-tree.md`](20-recovery-instead-of-syntax-tree.md) |
| 61 | `RRNG` | range index of `RAST` | yes | 1 | no | same |
| 62 | `RTOK` | pre-expansion tokens and expansion records | yes | 2 | no | same |
| 63 | `RPAR` | partial-module recovery | yes | 2 | no | same |

| 64 | `RLNK` | recovery links keyed by VBF inode id (kind number PENDING CONVENTION, band exhausted) | yes | 1 | no | [`21-recovery-inode-links.md`](21-recovery-inode-links.md) |
| 65 | `RALT` | alternative source segments of function entities (`adv-math-calc` / `SEMH` `canonical_dataflow`) | yes | 1 | no | [`22-alternative-source-forms.md`](22-alternative-source-forms.md) |
| 66 | `RDER` | derivative segment source links (`adv-math-calc` / `GRAD`) | yes | 1 | no | [`22-alternative-source-forms.md`](22-alternative-source-forms.md) |
| 68 | `RFBL` | foreign blocks: text, header, pins (add-only, revision 2.5) | yes | 2 | no | [`24-foreign-recovery-records.md`](24-foreign-recovery-records.md) |
| 69 | `RFMP` | foreign span map | yes | 1 | no | same |
| 70 | `RFNM` | foreign names and spelling | yes | 1 | no | same |
| 71 | `RFRC` | per-language construct records | yes | 2 | no | same |

Table order is ascending by kind; empty sections are omitted (VBF canonical rule on empty sections). `DCVW` is never omitted because a module with `DCV` and no wraps is meaningful (recovery policy 0, see [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 3), so `DCVW` with count 0 is the one-byte payload `00`.

# 4. Hashes and Identity

| Quantity | Behaviour |
| :--- | :--- |
| `core_hash` of the DCVBF module | computed by the VBF v2 formula over core sections (including the `IMPI` leaf, hence the import closure), `major`, `required_features` (bit 12 included) and the `LIBRARY` flag; **differs** from the plain projection because `required_features` differs |
| `plain_core_hash` | the v2 `core_hash` of the plain projection (remove kinds 48 to 63, clear bit 12, clear `HAS_DEBUG` if no other non-core section remains); stored in `DCVM`; this is the identity of the **code** independent of recoverability |
| `full_hash` | VBF formula; includes every recovery section, including `DCVW` |
| `dcvbf_extra_hash` | SHA-256 over the leaf hashes of `DCVM` and kinds 50 to 63 (not `DCVW`); `RTX1` and `RTX2` are covered automatically (kinds 58 and 59); defined in [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 6; the value the seal manifest tag `0017` signs |
| ciphertext sections | their stored bytes are the AEAD output; leaf hashes are over those stored bytes (raw size equals stored size, outer compression is 0); `pt_sha256` in `DCVM` is over the **raw** plaintext, after the inner VLZ decompression |

The reason `DCVW` is outside `dcvbf_extra_hash`: wraps may be added or replaced by a key holder without the publisher key (the seal set's rewrap principle, [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 7); `DCVM` is bound into every wrap through the wrap `info`, so a wrap cannot be moved to a different manifest. In a **sealed** container the recovery wraps are not kept in `DCVW` at all: they are container-level recovery-wrap records outside the signed bytes ([`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 4), and the module inside the container (its **sealed form**) carries `DCVW` with count 0 (payload `00`). Adding a recovery recipient then touches neither the module nor any signed byte, and `full_hash` of the sealed form is stable, so a seal manifest may bind `vbf_full_hash`, `vbf_core_hash` and `dcvbf_extra_hash` together. For an **unsealed** module, rewrap changes `DCVW` and therefore `full_hash` (never `core_hash` or the extra hash).

Because uids are ASSIGNED canonically from the code and its imports, every recovery table keyed by uid is bound to the same import closure as the core: a rebuilt dependency has a new `core_hash`, so the importer and its recovery sections are rebuilt together. Recovering names needs only the core and `RIMP`; imported entities have local alias names in `RNAM` and the module and selection spellings in `RIMP`.

# 5. Behaviour of Readers

| Reader | Behaviour on a DCVBF module |
| :--- | :--- |
| plain VBF reader (does not know bit 12) | refuses the whole module: unknown required feature ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)); it never silently drops recovery data |
| DCVBF-aware lowering reader | verifies container, hashes (including the leaf hashes of 48 to 63), runs the VBF checks on the core, **ignores the content** of 48 to 63 and lowers; needs no key |
| DCVBF-aware decompiler | additionally runs the recovery checks of [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) |
| `strip-recovery` tool | produces the plain projection |

A module whose `DCVM` declares a `recovery_features` bit the reader does not know **still lowers** (those bits concern only back-conversion); the reader reports that back-conversion is unsupported ([`17-versioning-and-compatibility.md`](17-versioning-and-compatibility.md)). The same holds for an unknown VLZ `dict_id` in a text stream: it is `ERR_DCV_UNSUPPORTED_FEATURE` for decoding and does not affect lowering.

# 6. Verifier Additions

One check is added after the VBF checks of [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) Section 3 and may be skipped on request exactly like check 17 `debug`:

| Check | Name | Content |
| :-: | :--- | :--- |
| 18 | `recovery` | `DCV` declared iff kind 48 present; `DCVM` and `DCVW` parse; section table entries for kinds 50 to 63 agree with the section list of `DCVM` (set, order, stored size equals encrypted length plus 16 per segment); `tiers_present` agrees with the sections; kinds 58 and 59 use `inner_comp 2` and the `INNER_VLZ` bit is set iff some entry uses it; `RTX2` is present only with `RTX1` (the `dict_id` values live inside the encrypted streams, so the rule that `RTX1` has `dict_id 1` and `RTX2` has `dict_id 2` is checked after decryption); `plain_core_hash` equals the recomputed plain projection hash; `recovery_policy` and wrap count agree; no reserved field non-zero; unknown kinds 60 to 63 only with `OPTIONAL` |

Check 18 never requires a key. The static checks on decrypted plaintext (name table rows ascending, uid ranges, segment counts consume the text exactly) belong to the decompiler ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 11) and run after decryption. Failures map to `DcvbfError` ([`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md)) as the cause of `ERR_INTERP_BYTECODE_VERIFY` check name `recovery`.

# 7. What DCVBF Needs From VBF

| Item | Status in the VBF set read for this document | Request |
| :--- | :--- | :--- |
| bit 12 `DCV`, kinds 48 to 63 | defined and reserved; kinds 58 and 59 named in the v2 section kind table | none |
| uid enumeration of the core | defined: entities with imports first, types, fields, per function values and blocks | the VBF canonical-form file states the enumeration (the recovery tables are checked against it) |
| check numbering | checks 1 to 17 (check 4 is `ident` in v2) | the VBF verifier file lists check 18 `recovery` as defined by DCVBF |
| the strip form | VBF Section 10 says "defined by the DCVBF set" | defined in [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md) |
| `vbf strip` on a DCVBF module | not stated | `vbf strip` must refuse a module with `DCV` (it would leave bit 12 without `DCVM`); the only strip is `vetra dcvbf strip-recovery` |
| the codec VLZ and the frozen dictionaries | defined in the VBF set (stream, model, dictionaries 1 and 2, reference encoder, limits) | none |
| vendor registry R14-VBF2-12 | pending | not needed by this version |
| see-also pointers | VBF files already name `../dcvbf/` | none |

# 8. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) · [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) · [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) · [`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)
