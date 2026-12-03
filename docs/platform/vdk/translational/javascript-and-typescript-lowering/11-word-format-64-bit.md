# 11. THE 64-BIT WORD FORMAT OF THE LOWERED OUTPUT

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). This file governs every instruction and record encoding of this set. The sibling sets for Go and Ruby reuse Sections 11.1 to 11.8 and define their own constants.
- **NOTE (sources)**: the framing and classifier headers are those of the operational bytecode table (`vetra/vdk/tools/vetrac/compl/bytecode/vbf/operational-bytecodes.vcf`, sections `header_classifiers` and `vbf_dcvbf_spec`, mirrored by the owner's spreadsheet), the word registry (`bytecode/vbf/registry/words.vcf`), and [`../../../vbf/3-container-header-and-section-table.md`](../../../vbf/3-container-header-and-section-table.md) Section 10, [`../../../vbf/5-function-bodies-ssa-and-control-flow.md`](../../../vbf/5-function-bodies-ssa-and-control-flow.md) Section 11, [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) Section 17. Nothing in those files was changed. Where they disagree, Section 11.10 records it.

# 11.1 Framing

```text
 63        56 55                      32 31                               0
 [classifier ] [        header : 24      ] [      index or payload : 32      ]
 printed 0xCC_HHHHHH_PPPPPPPP
```

Upper 32 bits are the header (classifier and 24 header bits); lower 32 bits are an index or a payload. A lowered unit is a run of such words, carried in UVCF `Domain 26` subtype 3 (`N = 64`). The byte-coded `FLOW` section stays the compact encoding of the same functions; the word run is the unified form required for translated output. The two must be a lossless image of each other (a writer that cannot express one from the other refuses).

## Classifiers used

| `CC` | Use in this set | Emitted |
| :-: | :--- | :---: |
| `0x00` | error words (diagnostics) | yes |
| `0x04` | unit descriptor of a translated block and function | yes |
| `0x20` | operations, operands, scope owners and delimiters | yes |
| `0x21` | `D_32` dtype identities (their payloads are used as type fields) | as payloads |
| `0x81` | DCVBF recovery index words | DCVBF only |
| `0x82` | dependency on a vendored foreign package | when a package is linked |
| `0x83` | imports: runtime support (`FRIT`) and translated modules | yes |
| `0x84` | functions, classes, blocks, types, constants, entities | yes |
| `0x01`, `0x02`, `0x03`, `0x80` | run-time control planes; their payloads are run-time identifiers, so a translator emits none | no |
| `0x05–0x1F`, `0x25–0x7F` | reserved or free system ranges | **never** |
| `0x22–0x24`, `0x85–0xFF` | not needed | no |

# 11.2 Header of `0x20` and `0x21` words

Header bit numbers below are relative to word bit 32.

| Header bits | Field | Value written by this lowering |
| :--- | :--- | :--- |
| 23:22 | format mode | `00` (VBF v2) |
| 21:20 | execution class | `00` compute; `01` async (`async.*`, parking calls); `10` sync gate (read-modify-write and `seqcst` atomics) |
| 19:18 | compression | `00` |
| 17 | canonical | 1 |
| 16 | continuation | 1 on an operation word or block head that is followed by operand or type words, else 0 |
| 15:13 | `$vmem` tier | `111` (register or stack) for value operations; `000` (tier 2) for memory and atomic operations |
| 12 | secret | 0 |
| 11:9 | order or floating policy | `000`; `100` `seqcst`; `101` strict floating point (every binary64 operation of JavaScript) |
| 8 | optional | 0 |
| 7:4 | format minor revision | `0x4` (v2.4, polyglot) |
| 3:0 | DCVBF tier and visibility | 0 |

| Header constant | Meaning | without / with continuation |
| :--- | :--- | :--- |
| `H.reg` | register operation, operand, type word | `0x02E040` / `0x03E040` |
| `H.flt` | binary64 operation | `0x02EA40` / `0x03EA40` |
| `H.mem` | load, store, address | `0x020040` / `0x030040` |
| `H.seq` | `seqcst` atomic | `0x220840` / `0x230840` |
| `H.asy` | async class | `0x12E040` / `0x13E040` |

# 11.3 Instruction records

An instruction is a **lead word** that names the operation, followed by **extension words** that carry its operand fields. An extension word keeps the classifier and header of the lead word; its payload is the field itself (an index or a value), not an identity. Every word of an instruction except the last has the continuation bit set, so a reader can skip an unknown instruction. The framing sources give the continuation bit but no extension form, so this rule is **proposed (TW64-P1)**; it is the same rule as the Python and Java lowering sets use for positional operand words.

| Template letter (VBF 6) | Words | Payload |
| :-: | :-: | :--- |
| type (written first when the lead word does not fix it, and for `t`) | 1 | the payload of the `D_32` dtype word, or `0x80000000 \| row` of a `TYPS` or `FTYP` row |
| `v` | 1 | function-local value number, absolute (the byte form stores relative distances) |
| `u`, `b` | 1 | the number; a trailing flag word `f` equal to 0 is omitted |
| `s` | one per 32 bits of the width | two's complement, low word first |
| `bytes(n)` | one per 32 bits | low word first |
| `X` | 1 | entity uid (imports are entities) |
| `L` | 1 + n | count, then n fields |
| `E` | 2 + n | block number, argument count, argument value numbers (the implicit result and exception parameters of `invoke` edges are not written) |
| `switch` case | | `s`, then `E` |

Results take value numbers in order of appearance after the entry parameters. Blocks have no head word: as in `FLOW`, they follow in canonical order, each ends with its terminator, and block parameters are derived. `0xFFFFFFFE` and `0xFFFFFFFF` are never fields: a value whose 32-bit chunk would equal one of them (for example the immediate `-1`) is written as `cref` to a `CNST` row.

## Operation identities

**Existing registry words** are used where exactly one VBF operation corresponds, given the type field (checked against `words.vcf`):

| VBF operation | Registry word (identity) |
| :--- | :--- |
| `iconst.*`, `fconst`, `cref` | `$const` `0x20_000000_0000006C` (type field first) |
| `zero` | `$zeroed` `0x20_000000_00000128` |
| `add.wrap`, `sub.wrap`, `mul.wrap` | `0x20_000000_00000074`, `..075`, `..076` |
| `fadd`, `fsub`, `fmul`, `fdiv` (`f64` type field, strict header) | `$add` `..00000000`, `$sub` `..001`, `$mul` `..002`, `$div` `..003` |
| `and`, `or`, `xor`, `not` | `0x20_000000_00010002`, `..00010003`, `..00010001`, `..00010000` |
| `icmp.eq`/`fcmp oeq`, `icmp.ne`/`fcmp une`, `<`, `>`, `<=`, `>=` (signedness or ordered float by type field) | `0x20_000000_00010013`, `..010`, `..011`, `..012`, `..014`, `..015` |
| `select` | `$cmov` `0x20_000000_00010040` |
| `bitcast` | `$bitcast` `0x20_000000_00000122` |
| `gaddr`, `faddr` | `$addr` `0x20_000000_00010087` |
| `br` | `$jmp` `0x20_000000_00010049` |
| `switch` | `$switch` `0x20_000000_00010026` |
| `ret`, `ret.void` | `$ret` `0x20_000000_0001004D` |
| `call`, `call.ind` (entity or value field) | `$call` `0x20_000000_0001009B` |

Emitted lead words carry the metadata header of Section 11.2; the registry identity is classifier and payload with the header masked.

**Proposed operation mirror (TW64-P2)** for every other VBF operation (`brif`, `brcmp.*`, `invoke`, `invoke.ind`, `resume`, `trap`, `load`, `store`, `gep.*`, `alloca`, `bounds`, `trap.if`, shifts and immediate forms, conversions, `atomic.*`, `async.*`, ...):

```text
classifier 0x20, sub-domain 0x0107 (js) or 0x0108 (ts)
payload    = (sub-domain << 16) | VBF opcode        (0x000 .. 0x1F4)
record ids = (sub-domain << 16) | 0x2000 .. 0x20FF  (DCVBF row records, Section 11.7)
```

Collision check (2026-12-03): the registry (`words.vcf`), the `.vcf` table and the spreadsheet use `0x20` sub-domains `0x0000` to `0x0003` only; the sibling sets propose `0x0101` and `0x0102` (C, C++), `0x0104` (Java) and `0x010C` (Python), all of the form `0x0100 + lang_id`. Nothing is allocated. The mirror is a property of VBF, not of a language: the recommendation is one shared sub-domain for all translators, obtained by renumbering the sets (question JSQ-10).

## Type fields (existing dtype payloads)

| Type | Registry word | Field payload |
| :--- | :--- | :--- |
| `void` | `0x21_000000_00000000` | `0x00000000` |
| `i1` | `0x21_000000_30000000` | `0x30000000` |
| `i16` | `0x21_000000_40001000` | `0x40001000` |
| `i32` | `0x21_000000_40002000` | `0x40002000` |
| `i64` (also the `jsv` word) | `0x21_000000_40004000` | `0x40004000` |
| `f64` | `0x21_000000_60004000` | `0x60004000` |

# 11.4 Function run and scope delimiters

```text
0x04_hhhhhh_bbbbffff     unit word of the function (Section 11.5)
0x84_hhhhhh_pppppppp     container word of the function
0x83_hhhhhh_pppppppp     one per import first used by this function, ascending row
0x20_C00000|n_FFFFFFFE   $start, container scope n
  instruction records in canonical block order
0x20_C00000|n_FFFFFFFF   $end
```

The delimiters use the specialised header `[kind:2 | scope:22]` (VBF 6 Section 17); container is kind 3, so container 1 opens with `0x20_C00001_FFFFFFFE`. Loop and conditional scopes (kinds 2 and 1) are optional accelerators that this lowering does not write. Registry words of language constructs (`$if`, `$loop`, `$try`, `$await`, `$yld`, `$lambda`, ...) describe source constructs, not operations; they appear in no code run, and a recovery viewer may show them.

# 11.5 Unit descriptor words, classifier `0x04`

Header: direction `23:22`, intermediate format `21:20`, mode `19:18`, fidelity `17:16`, `lang_id` `15:10`, stage `9:8`, target `7:4`, optimisation and cache `3:0`. Payload `[block id : 16 | function uid : 16]`; one word precedes each function container. A block has at most 65535 functions; a larger file is split into blocks.

| Case | JavaScript (`lang_id` 7) | TypeScript (`lang_id` 8) |
| :--- | :--- | :--- |
| forward to VBF, native transpile, semantic fidelity, parse and lower, host auto | `0x04_001C00_bbbbffff` | `0x04_002000_bbbbffff` |
| forward to DCVBF, byte-identical fidelity | `0x04_121C00_bbbbffff` | `0x04_122000_bbbbffff` |

# 11.6 Entity, type, constant and import words

`0x84` header: kind `23:20`, composition `19:18`, visibility `17:16`, `lang_id` `15:10`, execution profile `9:8`, section `7:4`, flags `3:0` (8 has recovery, 4 generic, 2 sealed, 1 task id). Payload `[module slot : 11 | entity uid : 20]`, or bit 31 set and a 31-bit row index.

| Word | JavaScript | TypeScript |
| :--- | :--- | :--- |
| local function (definition or reference), no recovery | `0x84_381C00_000uuuuu` | `0x84_382000_000uuuuu` |
| same with recovery | `0x84_381C08_...` | `0x84_382008_...` |
| exported function | `0x84_3A1C00_...` | `0x84_3A2000_...` |
| async function or generator (kind 9, async profile) | `0x84_981D00_...` | `0x84_982100_...` |
| class | `0x84_281C00_...` | `0x84_282000_...` |
| translated block (kind 13; section `RFBL` when recovery is present) | `0x84_D81CB8_...` | `0x84_D820B8_...` |
| pointer or other `TYPS` row (kind 11, section 1) | `0x84_B81C10_8rrrrrrr` | `0x84_B82010_8rrrrrrr` |
| function type row (kind 3, section 1) | `0x84_381C10_8rrrrrrr` | `0x84_382010_8rrrrrrr` |
| data entity (kind 11, section 0) | `0x84_B81C00_000uuuuu` | `0x84_B82000_000uuuuu` |
| `CNST` row (section value 12, **proposed** in the extension range, TW64-P5) | `0x84_B81CC0_8rrrrrrr` | `0x84_B820C0_8rrrrrrr` |

`0x83` header: kind `23:21`, binding mode `20:18`, composition `17:16`, `lang_id` `15:10`, visibility `9:8`, section `7:4`, flags `3:0` (8 used and verified). Payload `[package slot : 11 | ordinal : 20]`.

| Word | JavaScript | TypeScript |
| :--- | :--- | :--- |
| runtime support import (kind 6 `FRIT`, native transpile, section `FRIT`) | `0x83_CA1F18_8rrrrrrr` | `0x83_CA2318_8rrrrrrr` |
| selective import from another translated module (kind 1, direct hash, section `IMPI`) | `0x83_221C08_oooooooo` | `0x83_222008_oooooooo` |

A runtime import is written with the dense row form: bit 31 set and the `FRIT` row, whose bytes hold the `rt_id` (for example `0x83_CA1F18_80000000` is JavaScript `FRIT` row 0). The engine names the runtime functions but does not number them; the default taken for `rt_id` is the 1-based row order of the language table in engine Sections 26.7.4 and 26.8.4 (a two-name row counts twice). New managed-profile imports are proposed from `rt_id` `0x0100` upward in each language namespace (file 7). An instruction's `X` field names the import by its entity uid.


`0x82` vendored npm package (origin foreign ecosystem, import, pure foreign, pinned and locked, used only): `0x82_861C21_pppppppp` (JavaScript), `0x82_862021_pppppppp` (TypeScript).

# 11.7 DCVBF recovery words, classifier `0x81`

Recovery sections keep the byte layouts of DCVBF 24. Header: trivia kind `23:20`, attach position `19:17`, strippable `16`, key tier `15:14`, fidelity `13:12`, codec `11:10`, text format `9:8`, section `7:4`, segment `3:0`. The payload has bit 31 set and the dense row index.

| Record | Word for row 0 (the language is in the row fields and the block row) | Status |
| :--- | :--- | :--- |
| `RFBL` block row (kind 10, detached, Tier 2, byte fidelity, section 7, segment S11) | `0x81_AFA07B_80000000` | existing fields |
| `RFMP` span row (section 8, Tier 1) | `0x81_AF6080_80000000` | section value **proposed** (TW64-P3) |
| `RFRC` construct row (section 9, Tier 2, segment S13) | `0x81_AFA09D_80000000` | section value **proposed** |
| `RFNM` name row (section 10, Tier 1, segment S9) | `0x81_AF60A9_80000000` | section value **proposed** |
| source line comment (`RTRV`, leading, Tier 2, segment S4) | `0x81_01A004_80000000` | existing |

A `0x81` word has no continuation bit, so the row's fields follow as one record of the mirror sub-domain with a DCVBF header (`0x43C054` Tier 1 with continuation, `0x43C058` Tier 2; the last word clears bit 16, giving `0x42C054`, `0x42C058`). Fields are absolute values (the deltas of the section bytes belong to the bytes only). **Proposed (TW64-P4).**

| Record id | Row | Fields (one word each unless said) |
| :--- | :--- | :--- |
| `0x0107_2000` (`ts`: `0x0108_2000`) | `RFBL` | `lang_id`, form, file, start byte, end byte, line base, `text_sha256` (8 words), pinned line count, flags |
| `..._2001` | `RFMP` function | function uid, block row, `fn_start`, `fn_end`, span count, then per span instruction index, start offset, length |
| `..._2002` | `RFNM` | `lang_id`, role, visibility, scope, flags, two `S9` string indexes |
| `..._2003` | `RFRC` | function uid, code (`lang_id<<8 \| item`), index, argument count, arguments, `S13` text index |

# 11.8 Error words, classifier `0x00`

`[0x00 : 8 | namespace : 24 | local : 32]`, namespace 1 for the `E1-` codes.

| Code | Word |
| :--- | :--- |
| `E1-1018` `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `0x00_000001_000003FA` |
| `E1-1019` `ERR_TRANSLATE_LOWERING_FORBIDDEN` | `0x00_000001_000003FB` |
| JavaScript band `E1-1600..E1-1659` (proposed) | `0x00_000001_00000640` to `..._0000067B` |
| TypeScript band `E1-1660..E1-1699` (proposed) | `0x00_000001_0000067C` to `..._000006A3` |

# 11.9 What these words cannot yet do

| Gap | Statement |
| :--- | :--- |
| operations and operands | no source assigns a word to most VBF operations or defines an extension word (TW64-P1, P2) |
| widths | 16-bit block and function fields in the `0x04` payload, 11-bit slot and 20-bit entity in `0x84` and `0x83`; larger units need the dense row form, whose index tables are not defined |
| storage and identity | no section kind stores a word run and no hash or seal rule covers one; identity stays on the section bytes |
| pools and polyglot rows | `TYPS`, `CNST`, `DATA`, `FTYP`, `PGLM`, `FRIT` contents have no per-row word form; they travel as UVCF bulk payloads of their section bytes |
| tools | the current compiler emits section bytes only; the verifier checks only the scope delimiters (V10.12); VVM executes byte-coded `FLOW` |

A word run and the section bytes must regenerate each other exactly, and no information may exist in only one of them.

# 11.10 Disagreements between the sources (recorded, not repaired)

| Id | Disagreement | Default taken |
| :-: | :--- | :--- |
| TWD-1 | VBF 17 Section 10 shows `0x20_000020_00020001 # add.wrap d2, d1` (opcode in the header, operand numbers in the payload). The registry defines `0x20` payloads as `[sub:16 \| id:16]`; `0x00020001` is a container word and `add.wrap` has the registry word `$add_wrap`. | registry and spreadsheet |
| TWD-2 | VBF 6 Section 17 says `0x20` maps the core `FLOW` operations; no source gives a table from opcodes to words, and many operations have no row. | reuse plus mirror |
| TWD-3 | VBF 6 Section 17 assigns `0x25` to a keyword registry; VBF 9 Section 9, VBF 17 and the table treat `0x25–0x7F` as free and not to be emitted. | not emitted |
| TWD-4 | `vbf_unified_engine.vtra` writes `0x00010010` for `if`, `0x00010020` for loops and `0x00030010` for `ret`; the registry names those words `$neq`, `$if` and `$vtable_call`. It also puts the next SSA register in the header. | registry |
| TWD-5 | the same file packs `0x04` with 4 stage bits, 3 target bits and 3 option bits; the table gives 2, 4 and 4. | table |
| TWD-6 | VBF 17 shows `0x04_000002_00000001 # trans.marshal`; `0x04` has no operation field, and that header sets the cache bit. | `0x04` is a unit descriptor only |
| TWD-7 | VBF 17 shows `0x02_000010_00000004 # vmem.alloc tier=0`; under the table's `$vmem` header that value sets a protection key bit. | table |
| TWD-8 | the `0x84` kind list has "foreign block (`PGLM`/`GPUM`)" but its section list has no `PGLM` and no `CNST`. | `RFBL`, or 0 without recovery |
| TWD-9 | the `0x81` section list has no value for `RFMP`, `RFRC`, `RFNM` (`RFNM` appears only under `0x83`). | proposed values 8, 9, 10 |
| TWD-10 | registry rows have a zero header, while the table defines header fields for `0x20` and `0x21`. | identity masks the header |
| TWD-11 | the engine's runtime tables name `frt_` functions without numbering `rt_id`. | 1-based table row order; new from `0x0100` |
| TWD-12 | sibling lowering sets differ in the header of the scope delimiters (kind field) from the engine's scope kinds. | container is kind 3, as the engine source numbers it |
