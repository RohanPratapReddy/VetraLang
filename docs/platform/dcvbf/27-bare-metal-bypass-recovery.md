# DCVBF: LOWERING AND RECOVERY OF BARE METAL BYPASS REGIONS

- **NOTE**: Status **DESIGN** (add-only; nothing is implemented). Language rules: [`../../conventions/bare-metal-bypass.md`](../../conventions/bare-metal-bypass.md). Core lowering: [`../vbf/35-bare-metal-bypass-lowering.md`](../vbf/35-bare-metal-bypass-lowering.md).
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_bypass.vtra`: recognition with fail-closed near misses (BM-001 to BM-003, BM-070), tags in strings and block comments inert (BM-004 without the lint), pairing and selectors with their words and masks (BM-010 to BM-012, BM-020, BM-021), the gates refuse, report, check and permit with level, manifest and hashes (BM-050 for hosted x86-64, BM-060, BM-061), a report line per region and an audit record for permit builds. Code generation: permit only for `$checks:$bounds` (inline array and slice checks) and `$checks:$overflow` in block regions inside function bodies; every other selector, the line form, bare functions, the shadow gate and every container output are refused. Section BARE and DCVBF recovery of bare modules are not implemented (no such container is produced; a reader refuses feature bit 20). Sync tags are refused (`E1-2449`). The 188 words are registry rows now.
- **NOTE (assignment status)**: words are assigned here and pending registry rows. **No new DCVBF section, attribute, recovery feature bit or `DcvbfError` code** is needed.

## Table of Contents

1. [What Is Where](#1-what-is-where)
2. [Lowering to DCVBF](#2-lowering-to-dcvbf)
3. [64-Bit Trivia Words](#3-64-bit-trivia-words)
4. [Recovery](#4-recovery)
5. [Verifier Additions](#5-verifier-additions)
6. [Strip, Seal, Merge, Back Conversion](#6-strip-seal-merge-back-conversion)
7. [Worked Example](#7-worked-example)
8. [Tests and Requirement Ledger](#8-tests-and-requirement-ledger)

---

# 1. What Is Where

| Information | Place | Protection |
| :--- | :--- | :--- |
| which instructions are unchecked, selectors, target, level | core section kind 22 `BARE` | cleartext, in `core_hash` |
| the tag comments, byte for byte, with their prose | `RTRV` (53) items of kind `5` (tool directive comment); text in segment `S5` of `RTX2` | tier 2 encryption |
| position among statements | `RTRV` node and position | tier 2 |
| indentation, line ends, file layout | `RSRC` layout script (fidelity 2), `vfmt` rules (fidelity 1) | tier 1 and 2 |
| names, spans | `RNAM`, `RMAP` as usual | tier 1 |

The machine meaning is never only in recovery data: a reader without keys still sees section 22.

# 2. Lowering to DCVBF

| Rule | Statement |
| :--- | :--- |
| DB-1 | the plain projection (core sections, feature bit 20) equals the plain VBF of the same build |
| DB-2 | when section 22 is present, `RTRV` and `RTX2` carry one item per tag **at every fidelity level, 0 included** (an exception to the table of [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md), where fidelity 0 carries no comments); a writer that cannot do this fails |
| DB-3 | the item text is the bytes from the `#` to the last byte before the line end, **unchanged**, including the trailing prose and any trailing blanks |
| DB-4 | opening and line tags: position leading (`0`) on the first node of the region; an empty region uses the node after it |
| DB-5 | closing tags: leading (`0`) on the first node after the region in the same list; dangling (`3`) on the enclosing block when the region ends the block; file end (`5`) when it ends the file |
| DB-6 | a line form has one item only; its end is the end of the file and has no item |
| DB-7 | several tags at one place keep source order (stable sort of `RTRV`) |
| DB-8 | tag-shaped text inside block comments, strings and doc strings is ordinary recovery data (kinds `1`, literal, `2`) and stays inert |
| DB-9 | the syntax tree gets no new construct: regions are rebuilt from the tag positions |
| DB-10 | size reduction options that drop comments never drop kind `5` tag items |

# 3. 64-Bit Trivia Words

The word view of a tag item uses classifier `0x81` with the existing field layout (`TRIVIA_KIND[55:52]`, `ATTACH_POS[51:49]`, `STRIPPABLE[48]`, `DCV_TIER[47:46]`, `FIDELITY[45:44]`, `TEXT_CODEC[43:42]`, `DOC_FMT[41:40]`, `DCV_SECTION[39:36]`, `SEG[35:32]`). Fields: kind `5` tool directive; strippable `0` (a trivia stripper keeps it; only the whole recovery layer can be removed); tier `2`; fidelity `2` (this item is byte exact in every module); codec `0` (`RTX2`); format `3` tool or directive; section `0` `RTRV`; segment `5`. Payload: bit 31 zero, `[node:15 | rtx2_index:16]`, or bit 31 one and a 31-bit row index.

| Position | Header | Word pattern |
| :--- | :--- | :--- |
| leading | `50A305` | `0x8150A305_pppppppp` |
| trailing on the same line | `52A305` | reserved: a tag is never trailing (refused) |
| inner | `54A305` | reserved: refused |
| dangling at the end of a block | `56A305` | `0x8156A305_pppppppp` |
| file start | `58A305` | `0x8158A305_pppppppp` |
| file end | `5AA305` | `0x815AA305_pppppppp` |

`pk` byte of the corresponding `RTRV` item: `0x28` leading, `0x2B` dangling, `0x2C` file start, `0x2D` file end, plus the line break count in bits 6 and 7.

Inside recovery data the selector words of the VBF document Section 7 appear with the DCVBF instance header `720868` (continuation `730868`), for example `0x20730868_00040001` for an opening tag that has selector words after it. They are derived from section 22 and the tag text and are never an independent authority.

# 4. Recovery

| Step | Rule |
| :--- | :--- |
| 1 | open the module under the ordinary authorization rules ([`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md)) |
| 2 | rebuild the source from `RAST` and the other records as usual |
| 3 | place every tag item at its position; emit its text **byte for byte** on a line of its own, indented by the layout rules of the fidelity level |
| 4 | classify every emitted comment with the rules of conventions 2.2; the set of candidates must be exactly the tag items, else refuse |
| 5 | parse the recovered tags, pair them, resolve masks, target and level |
| 6 | fidelity check of [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md): the recompilation reproduces `plain_core_hash`, therefore section 22 |
| 7 | fidelity 2: the file equals the original bytes, so the original manifest hash matches again |

| Refusal | Condition (all `E1-2424` `ERR_BARE_RECOVERY_MISMATCH`, wrapped by verifier check 18 as `E9467`) |
| :--- | :--- |
| missing tag | section 22 present and a row is not explained by a tag |
| added tag | a tag item, or a comment candidate, in a module without section 22 or outside its rows (otherwise recovery could **create** a bypass) |
| changed meaning | masks, form, target or level of the recovered tags differ from the rows |
| unpaired | a block tag without partner |

Recovery never authorizes anything: building the recovered tree needs `--bypass=permit`, a level and a manifest again. Recovered files have origin `generated` until listed. At fidelity 0 and 1 the bytes differ from the original, so they need new manifest rows.

The compilation of the recovery check itself runs in `check` plus comparison mode of the gate, which computes the section without emitting an executable artifact.

# 5. Verifier Additions

| Rule | Statement |
| :--- | :--- |
| VR-BARE-01 | public checks without keys: feature bit 20 requires `RTRV` and `RTX2` to be listed in `DCVM` |
| VR-BARE-02 | with tier 2: items of tag shape have kind `5`, position `0`, `3`, `4` or `5`, text beginning with `#` and matching the grammar |
| VR-BARE-03 | the number of tag items equals the number implied by the recovered regions (two per block region, one per line form) |
| VR-BARE-04 | no candidate comment of kind `0` exists in any module |
| VR-BARE-05 | `RMAP` spans of every instruction of a row lie inside the byte range of a tagged region |

# 6. Strip, Seal, Merge, Back Conversion

| Operation | Behaviour |
| :--- | :--- |
| strip recovery | removes `48..71` and bit 12 as always; section 22 and bit 20 stay; `core_hash` equals `plain_core_hash` |
| sealing | unchanged; the loader decision of the VBF document Section 6 happens after unsealing |
| linking and merging | tag items travel with their files; rows are merged; a result that cannot keep all items drops the whole recovery layer, never single tags |
| streaming recovery (`RTOK`, `RPAR`) | tag items are never inside pre-expansion token runs of a macro (macros cannot produce tags) |
| semantic hashes (`SEMH`), alternative forms (`RALT`) | a bare function is never equivalent to a guarded one |
| back conversion and emission to other languages ([`../vbf/34-emission-tables-and-structured-control-flow.md`](../vbf/34-emission-tables-and-structured-control-flow.md)) | refused for functions with rows by default; an explicit option emits them with a leading `foreign-comment:` note, which can never activate a bypass when translated back |

# 7. Worked Example

`sum_raw` of conventions Section 13.1, fidelity 2. Node and string indices are illustrative.

| Item | Node | `pk` | `S5` string (exact bytes) | 64-bit word |
| :--- | :-: | :-: | :--- | :--- |
| open | 9 (`$while`) | `0x68` | `# <BYPASS::$kernels:$all::$target:$x86_64::$host:$hosted>` | `0x8150A305_00090000` |
| close | 21 (`$ret`) | `0x68` | `# </BYPASS::$kernels:$all::$target:$x86_64::$host:$hosted>` | `0x8150A305_00150001` |

A region that ends its block (as in `clear_shared`, Section 13.3) has a dangling closing item: `pk` `0x6B`, word `0x8156A305_000i0001` with `i` the block node.

The line form of Section 13.2 has one item: `# <[BYPASS]::$kernels:$all::$target:$aarch64::$host:$firmware> everything below runs with translation off`, leading on the `$const` node, prose included.

# 8. Tests and Requirement Ledger

| Id | Requirement (status OPEN) | Test |
| :--- | :--- | :--- |
| DB-01 | tag items present at fidelity 0, 1, 2 | round trip, three levels |
| DB-02 | comment bytes identical, with unusual prose, tabs, trailing blanks, non-ASCII prose after `>` | byte comparison |
| DB-03 | recovered tree rebuilds the same `core_hash` | recompile |
| DB-04 | every refusal of Section 4 | tampered vectors |
| DB-05 | strip keeps section 22; old plain readers refuse | strip vectors |
| DB-06 | recovery does not authorize a build | gate test |
| DB-07 | verifier rules VR-BARE-01 to VR-BARE-05 | negative vectors |
