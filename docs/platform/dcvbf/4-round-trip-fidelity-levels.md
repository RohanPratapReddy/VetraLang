# DCVBF: ROUND-TRIP FIDELITY LEVELS

- **NOTE**: "Back-conversion" is not one thing. This file defines three levels of exactness, what each promises, what each needs in the module, how each is **checked** (a claim without a check is not allowed), and which are achievable. The level a module claims is the `fidelity` byte of `DCVM` ([`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md)).
- **NOTE (status)**: DESIGN. Levels 1 and 2 depend on the canonical formatter `vetra fmt` ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md): idempotent, comment-preserving, docstring-preserving, 4-space indent), whose rules are documented in outline only and which has no version identity that a module can record (**PENDING CONVENTION R14-DCV2-04**, the successor of R10-DCV-02); the worked example uses a stand-in formatter and says so.

## Table of Contents

1. [The Three Levels](#1-the-three-levels)
2. [Level 0: Semantic Equivalence](#2-level-0-semantic-equivalence)
3. [Level 1: Canonical Formatted Source](#3-level-1-canonical-formatted-source)
4. [Level 2: Byte-Identical Source](#4-level-2-byte-identical-source)
5. [Achievability](#5-achievability)
6. [What Each Level Needs](#6-what-each-level-needs)
7. [Cross-Links](#7-cross-links)

---

# 1. The Three Levels

| Level | `fidelity` | Name | Promise |
| :-: | :-: | :--- | :--- |
| 0 | 0 | `semantic` | the recovered source, compiled with the recorded profile and the same compiler behaviour, yields a module whose `core_hash` equals `plain_core_hash`; names, comments and layout are not promised |
| 1 | 1 | `canonical` | the recovered text equals `fmt(original)`, where `fmt` is the canonical formatter named by `fmt_ident`; this includes all names, comments, doc comments, literal spellings, import order and sugar forms |
| 2 | 2 | `byte_identical` | the recovered bytes equal the original file bytes (whitespace, line endings, BOM, trailing spaces, comment alignment) |

Levels are ordered: a module claiming level 2 also satisfies 1 and 0 (the recovery of level 2 passes through level 1).

# 2. Level 0: Semantic Equivalence

| Aspect | Rule |
| :--- | :--- |
| check | recompile the recovered source tree (not the printed text) with the profile and options recorded in `META` (`pof`: profile and optimization level) and compare `core_hash` of the plain projection with `plain_core_hash`; for `adv-math-calc` entities (`$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and symbolic derivative/integral/transform/discrete/logic rule DAGs), verify `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)` and `0x81`–`0x84` recover source forms without losing `SEMH` `canonical_dataflow` equivalence |
| what a pass proves | the tree is a valid source for **this code** under this compiler behaviour; because uids are ASSIGNED canonically from the code and its imports, a recompile that reproduces the code also reproduces every uid, so the name table keyed by uid is consistent with the recompiled core |
| what a pass does not prove | that names, comments or layout match anything |
| dependence | exact only if the compiler is deterministic and the same lowering-relevant behaviour is available; across compiler versions the hash can differ for equivalent code, and the check then reports `ERR_DCV_CORE_MISMATCH` with a cause saying "toolchain differs" rather than "module differs" (the seal manifest `toolchain_id` helps decide, [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 4) |
| weaker fallback | behavioural equivalence cannot be proven by a hash; a tool may offer `--verify=skip` and prints that no verification happened |

# 3. Level 1: Canonical Formatted Source

| Aspect | Rule |
| :--- | :--- |
| definition | `canonical_text = fmt(source_text)` for each file, where `fmt` is deterministic and total on valid sources |
| carried | the source tree (`RAST`), the name table (`RNAM` rows and the names of `RTX1`), trivia, literal spellings, import statements (their texts in `RTX2`), and `canon_sha256` per file in `RSRC` |
| check | print the tree with `fmt` (the printer **is** the formatter), compute SHA-256, compare with `canon_sha256`; mismatch is `ERR_DCV_FIDELITY_UNMET` |
| why a hash and not the text | the module does not store the canonical text; storing it would duplicate the tree and double the size; the printer regenerates it |
| formatter identity | `fmt_ident` (a tool line, a string of segment S3 of `RTX1`, for example `vfmt::0:0:0`; the file's `fmt` field in `RSRC` indexes it) names the formatter and its version; a decompiler without that formatter reports `ERR_DCV_FORMATTER_MISMATCH` and may still print with its own formatter at level 0 quality |
| risk | a formatter change between emission and decompilation changes the output; hence the identity and the hash check |

# 4. Level 2: Byte-Identical Source

| Aspect | Rule |
| :--- | :--- |
| definition | `original = apply(layout_script, canonical_text)` (the script is the `nops` operations of the file entry in `RSRC`) |
| carried | the layout script in `RSRC`: a minimal edit script (copy, insert, skip) from canonical text to the original bytes, whose inserted bytes are strings of segment S6 of `RTX2` (tier 2), plus `size` and `sha256` of the original per file |
| check | apply the delta to the regenerated canonical text; compare length and SHA-256 with `size` and `sha256`; mismatch is `ERR_DCV_FIDELITY_UNMET` |
| cost | the delta is empty for a file already in canonical form and as large as the original text for a file unrelated to the formatter's choices; the writer may choose level 1 when the delta exceeds a size policy |
| EOL and BOM | recorded per file (`eol`, `flags`); the delta covers them when they differ from the canonical form |
| non-UTF-8 text | not representable in comments or literals as text; the canonical formatter is defined on UTF-8 sources only, a non-UTF-8 source file is **not** a conforming Vetra source and the writer refuses it |
| NUL bytes | the text streams are NUL-terminated strings, so a source file containing a NUL byte cannot be emitted (`ERR_DCV_SOURCE_INVALID`; alternative escape is **PENDING CONVENTION R14-DCV2-05**) |

# 5. Achievability

| Level | Achievable? | Condition |
| :--- | :--- | :--- |
| 0 | yes | source tree stored (`RAST`) and a deterministic compiler; check exact only with the emission toolchain |
| 1 | yes | additionally a formatter with a recordable identity and frozen output rules (`vetra fmt` plus R14-DCV2-04, the successor of R10-DCV-02); until `fmt_ident` is defined a producer must not claim level 1 outside tests |
| 2 | yes | level 1 plus the layout delta; always achievable because the delta can carry arbitrary bytes |
| exact reconstruction **without** the recovery sections | no | information-theoretically absent from the core ([`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md)) |
| any level for a **stripped** module | no | the data is gone; the plain projection is not recoverable ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) |
| any level when no key can open a wrap | no | recovery policy 0 or lost keys |

# 6. What Each Level Needs

| Section | Level 0 | Level 1 | Level 2 |
| :--- | :-: | :-: | :-: |
| `DCVM`, `DCVW` | yes | yes | yes |
| `RAST` | yes | yes | yes |
| `RNAM` and `RTX1` (name table and names, tier 1) | yes | yes | yes |
| `RLIT` | when literals exist | yes | yes |
| `RSRC` (file facts) | file names only (from `RTX1`) | with `canon_sha256` and the tool line `fmt_ident` | with the layout script, sizes, hashes |
| `RTRV` | no | yes (when comments exist) | yes |
| `RIMP` | no | yes (when imports exist) | yes |
| `RRES` | yes (completeness) | yes | yes |
| `RTX2` (tier 2 text: literal spellings, comment texts, layout inserts, attribute and import texts) | when `RLIT`, `RAST` attribute texts or `RIMP` exist | yes | yes |
| `RMAP` | no (verification aid) | no | no |
| `RLNK(64)`, `RALT(65)`, `RDER(66)` | when inode links or `adv-math-calc` DAGs exist | yes | yes |

`RTX2` is needed exactly when some tier 2 section refers to a string of it, and a tier 2 holder always holds the tier 1 key, so the decode order `RTX1` then `RTX2` is always possible. `RMAP` is never needed to print source; it supports debuggers and the verification of which instruction came from which node.

In the unified 64-bit framing (`operational-bytecodes-v14.xlsx`), `0x81` words (`RTRV`/`RLIT`/`RSRC`/`RTX2`) are O(1) strippable without altering `core_hash`, preserving Level 0 equivalence; Level 1 and Level 2 require `0x81`–`0x84` recovery payloads (and UVCF `Domain 26` subtype `3`, `N=64` bulk containers where used).

# 7. Cross-Links

[`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md)
