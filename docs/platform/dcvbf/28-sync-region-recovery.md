# DCVBF: LOWERING AND RECOVERY OF SYNC REGIONS

- **NOTE**: Status **DESIGN** (add-only; nothing is implemented). Language rules: [`../../conventions/sync-regions.md`](../../conventions/sync-regions.md). Core lowering: [`../vbf/36-sync-region-lowering.md`](../vbf/36-sync-region-lowering.md). Sibling design: [`27-bare-metal-bypass-recovery.md`](27-bare-metal-bypass-recovery.md).
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_sync.vtra` for hosted x86-64 at wait scope `task`: recognition shared with the bypass family, block and line forms (line form and functions declared inside a region are entered at their first statement), pairing, selectors with the nesting rules, gate and ceiling flags, manifest, report lines and the audit record. Generated: completion of `$async` calls at their statement (S-1), `$spawn:$join` with both `$errors` policies on every exit edge, `$spawn:$inline`, `$spawn:$detach`, `$select:$ordered`, `$order:$seqcst` and `$order:$fenced`. Kernel selectors are accepted: a program built by this compiler has no kernel that works in the background, so there is nothing further to wait for. Refused with `E1-2449`: held and stopped wait scopes, `$yield:$forbid`, `$poll:$spin`, budgets, `$depth:$dynamic`, `$chan:$handoff`, `$io:$durable`, `$device:$exit`, `$preempt:$defer`, `$cancel:$defer`, a region around `$yld`, a `$defer` or drop object inside a joining region, a spawn inside a spawned body of a joining region, a region no statement list enters, and every container output (section `SYNC` is not written yet). Differences: the report always says `effect=may_park` (no effect inference), the lints are not emitted, and a dependency file is one outside the directory of the main source file.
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
| waits, joins, spawns | ordinary instructions of `FLOW` | cleartext core |
| wait scope, yield, budget, kernel selectors and other settings | core section kind 23 `SYNC` | cleartext, in `core_hash` |
| the tag comments, byte for byte, with their prose | `RTRV` (53) items of kind `5` (tool directive comment); text in segment `S5` of `RTX2` | tier 2 encryption |
| position among statements | `RTRV` node and position | tier 2 |
| which waits were written and which were inserted | recovery tree: inserted waits have no source node | tier 1 |
| indentation, line ends, layout | `RSRC` (fidelity 2), `vfmt` rules (fidelity 1) | tier 1 and 2 |

The machine meaning is never only in recovery data.

# 2. Lowering to DCVBF

| Rule | Statement |
| :--- | :--- |
| DS-1 | the plain projection (core sections, feature bit 21) equals the plain VBF of the same build |
| DS-2 | when section 23 is present, `RTRV` and `RTX2` carry one item per sync tag **at every fidelity level, 0 included** (the same exception as for bypass tags); a writer that cannot do this fails |
| DS-3 | the item text is the bytes from `#` to the last byte before the line end, **unchanged**, trailing prose and blanks included |
| DS-4 | opening and line tags: position leading (`0`) on the first node of the region; an empty region uses the node after it |
| DS-5 | closing tags: leading (`0`) on the first node after the region in the same list; dangling (`3`) on the enclosing block when the region ends it; file end (`5`) when it ends the file |
| DS-6 | a line form has one item; its end has none |
| DS-7 | several tags at one place keep source order, **across both families** (stable sort of `RTRV`) |
| DS-8 | tag shaped text in block comments, strings and doc strings is ordinary recovery data and stays inert |
| DS-9 | the syntax tree gets no new construct; inserted waits and joins are marked synthetic and never emitted as source |
| DS-10 | size reductions that drop comments never drop kind `5` sync items |

# 3. 64-Bit Trivia Words

Classifier `0x81` with the existing field layout (`TRIVIA_KIND[55:52]`, `ATTACH_POS[51:49]`, `STRIPPABLE[48]`, `DCV_TIER[47:46]`, `FIDELITY[45:44]`, `TEXT_CODEC[43:42]`, `DOC_FMT[41:40]`, `DCV_SECTION[39:36]`, `SEG[35:32]`): kind `5`, strippable `0`, tier `2`, fidelity `2`, codec `0`, format `3`, section `0` `RTRV`, segment `5`. Payload: bit 31 zero, `[node:15 | rtx2_index:16]`, or bit 31 one and a 31-bit row index.

The word patterns are therefore those of a tool directive comment, the same as for bypass tag items; the two families are told apart by the text, not by the word.

| Position | Header | Word pattern |
| :--- | :--- | :--- |
| leading | `50A305` | `0x8150A305_pppppppp` |
| trailing on the same line | `52A305` | reserved: a tag is never trailing (refused) |
| inner | `54A305` | reserved: refused |
| dangling at the end of a block | `56A305` | `0x8156A305_pppppppp` |
| file start | `58A305` | `0x8158A305_pppppppp` |
| file end | `5AA305` | `0x815AA305_pppppppp` |

`pk` byte of the `RTRV` item: `0x28` leading, `0x2B` dangling, `0x2C` file start, `0x2D` file end, plus the line break count in bits 6 and 7. Inside recovery data the selector words of the VBF document Section 7 use the DCVBF instance header `520878` (continuation `530878`), for example `0x20530878_00050001` for an opening tag followed by selector words. They are derived from section 23 and the tag text and are never an independent authority.

# 4. Recovery

| Step | Rule |
| :--- | :--- |
| 1 | open the module under [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) |
| 2 | rebuild the source from `RAST` and the other records; synthetic waits and joins are omitted |
| 3 | place every tag item at its position; emit its text **byte for byte** on its own line, indented by the layout rules of the fidelity level |
| 4 | classify every emitted comment with the shared rules of conventions 2.2: the sync candidates must be exactly the sync items |
| 5 | parse, pair (also against bypass tags), resolve settings |
| 6 | the recompilation reproduces `plain_core_hash`, therefore `FLOW` and section 23 |
| 7 | fidelity 2: the file equals the original bytes, so the original manifest hash matches again |

| Refusal | Condition (all `E1-2465` `ERR_SYNCR_RECOVERY_MISMATCH`, wrapped by verifier check 18 as `E9467`) |
| :--- | :--- |
| missing tag | a row of section 23 is not explained by a tag |
| added tag | a sync item or candidate in a module without section 23, or outside its rows |
| changed meaning | masks, wait scope, budget, form, level or target of the recovered tags differ from the rows (a budget written `$default` must resolve to the row value) |
| unpaired or crossed | a block tag without partner, or crossing a bypass region |

Recovery authorizes nothing: building the recovered tree needs the ceiling flag again, and recovered files have origin `generated` until a manifest lists them.

# 5. Verifier Additions

| Rule | Statement |
| :--- | :--- |
| VR-SYNC-01 | public checks without keys: feature bit 21 requires `RTRV` and `RTX2` listed in `DCVM` |
| VR-SYNC-02 | with tier 2: sync items have kind `5`, position `0`, `3`, `4` or `5`, text beginning with `#` that matches the sync grammar |
| VR-SYNC-03 | the number of sync items equals the number implied by the recovered regions (two per block region, one per line form) |
| VR-SYNC-04 | no sync candidate comment of kind `0` exists in any module |
| VR-SYNC-05 | `RMAP` spans of every source instruction of a row lie inside the byte range of a tagged region |

**Reconciliation with the bypass rules**: in [`27-bare-metal-bypass-recovery.md`](27-bare-metal-bypass-recovery.md) (VR-BARE-02 to 05 and the "added tag" refusal) "tag item" and "candidate" mean **bypass** items and candidates; sync items are counted only by the rules above, and the reverse. A module with both families satisfies both rule sets over one `RTRV` table.

# 6. Strip, Seal, Merge, Back Conversion

| Operation | Behaviour |
| :--- | :--- |
| strip recovery | removes `48..71` and bit 12; section 23, bit 21 and the inserted waits stay; `core_hash` equals `plain_core_hash` |
| sealing | unchanged; the loader ceiling applies after unsealing |
| linking, merging | tag items travel with their files; a result that cannot keep all items drops the whole recovery layer, never single tags |
| streaming recovery (`RTOK`, `RPAR`) | tags are never inside pre expansion token runs of a macro |
| semantic hashes (`SEMH`), alternative forms (`RALT`) | a region changes the instructions, so hashes differ; two bodies with different sync rows are never equivalent |
| back conversion to other languages ([`../vbf/34-emission-tables-and-structured-control-flow.md`](../vbf/34-emission-tables-and-structured-control-flow.md)) | waits and joins are emitted as the target's await and join; wait scope `worker` or `process`, spin, forbid and preempt settings have no portable form and are refused by default; an explicit option emits them as a `foreign-comment:` note, which can never activate a tag on the way back |

# 7. Worked Example

`reload` of conventions Section 17.1, fidelity 2. Node and string indices are illustrative.

| Item | Node | `pk` | `S5` string (exact bytes) | 64-bit word |
| :--- | :-: | :-: | :--- | :--- |
| open | 12 (assignment to `cfg`) | `0x68` | `# <SYNC::$kernels:$all>` | `0x8150A305_000C0000` |
| close | 27 (`$ret`) | `0x68` | `# </SYNC::$kernels:$all>             # both children have finished` | `0x8150A305_001B0001` |

The text after `>` on the closing line is prose of the tag line and therefore part of the tag item. The comments inside the region (`# concurrent child`, `# complete here, ...`) are ordinary trailing comments of kind `0` and follow the ordinary fidelity rules.

The line form of conventions 17.3 has one item, `# <[SYNC]::$kernels:$all::$wait:$worker::$timeout:250ms> every function below runs without giving up its worker`, leading on the `drain_log` declaration, prose included.

# 8. Tests and Requirement Ledger

| Id | Requirement (status OPEN) | Test |
| :--- | :--- | :--- |
| DR-01 | sync items present at fidelity 0, 1, 2 | round trip, three levels |
| DR-02 | comment bytes identical, with unusual prose, tabs, trailing blanks, non ASCII prose after `>` | byte comparison |
| DR-03 | recovered tree rebuilds the same `core_hash`; synthetic waits never appear in source | recompile |
| DR-04 | every refusal of Section 4 | tampered vectors |
| DR-05 | strip keeps section 23; old plain readers refuse | strip vectors |
| DR-06 | recovery does not raise the ceiling | gate test |
| DR-07 | VR-SYNC-01 to VR-SYNC-05, and modules with both families | negative vectors |
