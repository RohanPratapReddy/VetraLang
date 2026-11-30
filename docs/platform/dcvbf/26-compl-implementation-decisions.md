# DCVBF AND VBF CORE: DECISIONS TAKEN BY THE REFERENCE COMPILER (compl)

- **NOTE**: This file lists every place where the implementation in `vetra/vdk/tools/vetrac/compl` had to choose because a convention is pending, a section is not built, or the compiler has no information the format asks for. Each row names the default that was taken so that it can be changed in one place. Written 2026-11-30 while the owner was away; nothing here changes a normative file.
- **NOTE (status)**: what is built is in Section 1; what is not built is in Section 3; the questions for the owner are in Section 4.

## 1. Built

| Area | State |
| :--- | :--- |
| VBF core declaration sections | `META`, `IMPI` (native modules), `TYPS`, `CNST` (data addresses and byte constants), `DATA` (with relocations: data and function addresses inside data), `ENTY` (functions, one global for the data image); function bodies `FLOW` in SSA with canonical block order, `gaddr` |
| canonical forms | dead pure instruction removal, immediate forms, `neg`, fused compare and branch, `ret.i`, `store.i`, `load.n`, `store.n`, compact constants, types and constants numbered in order of first use |
| verifier | `compl --verify-core FILE [--canonical]` |
| back end | reads the core only (the provisional function section exists only in the bootstrap compiler) |
| DCVBF | manifest, wraps for tier 1 and tier 2 keys, sections `RSRC`, `RNAM`, `RTX1`, `RTX2`; sealing with XChaCha20-Poly1305 in segments; VLZ inner compression |
| certificates | `VCERT` files per `seal/12`: issue, parse, chain validation (signatures, validity, CA and path length, scope and constraint narrowing, subject binding, constraints `recovery_hashes` and `recovery_max_tier`) |
| authorization | at emission (`--recipient-vc`) and at recovery (`--dcv-recover --vc ... --anchor`) |
| commands | `--emit-dcvbf`, `--dcv-recover`, `--dcv-strip`, `--dcv-inspect`, `--vc-issue`, `--vc-verify`, `--verify-core`, `--crypto` |

## 2. Defaults taken where a convention is pending

| Pending item | Default taken | Where |
| :--- | :--- | :--- |
| `R14-VBF2-09` native namespace ids | namespace 1 = Linux system call table (ordinal = call number), namespace 2 = processor services (1 time stamp counter, 2 pause) | `vbfcore` writer, `core_backend` reader |
| `R8-VBF-09` capability classes of natives | 1 files for most calls, 2 memory for `mmap` family, 3 exit for `exit` and `exit_group`; processor services use 1 | writer |
| trap reasons of the compiler | overflow to 2, divide by zero to 1, no match to 8, unreachable to 7, bounds to 6 | writer and `lw_trap_kind` |
| shifts | the `.def` forms in every profile: the language gives 0 (the sign fill) for a count at least the width, also in `$dev` | writer |
| dictionary of the text streams | `RTX1` uses `dict_id 0`; `RTX2` uses `dict_id 2` primed with the plaintext of `RTX1` only (dictionary 1 of the spec is not frozen, so it counts as empty) | `dcv_build` |
| fidelity | the compiler keeps no syntax tree, so the canonical text is empty (tool line `compl-no-tree/1`) and the layout script of each file inserts the whole file: `fidelity` 2 is claimed and checked by the recovery (byte identical), but no `RAST` exists | `dcv_build` |
| names | `RNAM` holds the local function names that fit the symbol set; a function whose name does not (operators, instances) has no row | `dcv_build` |
| wraps | `--recipient` wraps the tier 1 key and the master key to the key; `--recipient-tier1` adds a tier 1 wrap for a second key; wraps sorted by key id and tier | `dcv_build` |
| `recovery_policy` | always 1 (recoverable only with a VC authorizing source recovery); `recovery_authority` zero unless `--authority` | `dcv_build` |
| raw keys | `--recipient KEY` and `--dcv-recover --raw-key` exist for the first stage (owner decision); the tool prints a warning that no authorization was checked | `dcv_build`, `dcv_recover_cli` |
| certificate scope bits and constraint tags | exactly the tables of `seal/12` | `vc_*` |
| revocation | not built: validation prints a warning and treats the chain as unrevoked | `vc_validate` |
| time | the local clock (`$sys_time`) unless `--at N` | commands |
| `vcfpack` (header.pdf container) | magic `0xCF`, version flags `0x10`, CRC-4 polynomial x^4 + x + 1, SEC-DED over the non power of two positions of a 71 bit Hamming code; Reed-Solomon polynomial `0x11D` with roots alpha^0 up to alpha^(2t-1) | `vcfpack.vtra` |

## 3. Not built

| Item | Why |
| :--- | :--- |
| the tree sections without `--emit-tree` | by default the compiler keeps no tree: the canonical text is empty and the layout script inserts the whole file; the tree sections are the opt-in capability of Section 5 |
| instruction rows of `RMAP`, `uid_ref` names in `RAST`, schema 1 of the construct registry | the compiler keeps no span for an instruction, only function names are keyed by uid, and the registry codes are not in the repository (Section 5) |
| block parameters in the back end | the verifier accepts them, the lowering refuses them (the writer produces none) |
| `switch`, `invoke`, vectors, aggregates, `srem.fl`, `fabs`, float predicates other than `oeq`, `une`, `olt`, `ole`, `ogt`, `oge` | no producer or consumer yet |
| `trap.if`, `bounds` canonical forms | the three trap terminators of the compiler stay as blocks |
| `dcvbf_extra_hash` separate from the full hash | `DCVW` is inside the full hash, so rewrapping changes it |
| dual control, `recovery_modules`, `recovery_publishers`, `product_prefixes` | need a seal manifest or approvals; a certificate that states them is refused for recovery |
| `ecc_mode` BCH or erasure, `stripe_parity` above 0 (vcfpack) | refused by the tool |

## 4. Answers of the owner (2026-11-30) and what they changed

1. **Data that holds addresses: a new kind, not initializer code.** Built as the `RELOC` flag of a `DATA` blob (a list of slots, each filled with the address of a function entity or of a place in a blob when the module is laid out; `vbf/4` Section 6, rules V6.12 and V6.13) and the constant kind `bytes` (`vbf/4` Section 5). The global variables of a module are one `GLOBAL` entity (the data image: mutable, aligned to 16, initial contents the first blob through a `bytes` constant, or zero initialized) addressed with `gaddr` plus a byte offset; the reference compiler keeps one image, so a separate entity per variable is a later refinement. Only a module that uses vector operations still has no `FLOW`.
2. **Fidelity 2 without a tree stays the default; the tree sections are an opt-in capability** (`--emit-tree`, Section 5).
3. **Dictionary 1 is not frozen until the syntax and the standard library settle**; it is trained on the standard library sources and carries its hash. Nothing is emitted against it now.
4. **Shifts: a count at least the width gives 0 (the sign fill for an arithmetic right shift) in every profile**; the writer already emits the `.def` forms everywhere. `vbf/6` should state it as the profile independent rule.

## 5. The optional tree capability (`--emit-tree`), 2026-11-30

`compl FILE --emit-dcvbf --emit-tree --recipient KEY` adds the sections `RMAP` (51, tier 1), `RTRV` (53), `RLIT` (54), `RAST` (55), `RIMP` (56) and `RRES` (57) (tier 2). A section with no content is omitted. Without the flag nothing changes. `--dcv-recover` reads the tree when it is there (the canonical text is printed from the tree, the layout script turns it into the file, both hashes are checked) and falls back to the whole-file insert when it is not. `compl --tree-check FILE...` runs the scanner, the printer, the layout script, the sections and the decoder over files that need not compile, and `--print` shows the canonical text.

| Item | Decision |
| :--- | :--- |
| schema | `ast_schema 0x7F`, the schema reserved for test schemas: the construct registry (schema 1) is not in the repository, so the codes below are this compiler's own. The tree is **lossless over tokens**, not a parse of the language |
| node kinds | file root `0x8600`, statement `0x8604`, block `0x8602` (the two codes of the worked example), paren group `0x7F01`, bracket group `0x7F02`, word `0x7F10` (names, `$words`, `@attributes`), number `0x7F11`, string `0x7F12`, char `0x7F13`, operator `0x7F14`, comma `0x7F15`, other byte `0x7F16` |
| attributes | tag `0x0C` explicit semicolon (flag, as in the worked example), `0x0D` unclosed delimiter (flag), `0x0E` `lit_ref` (as the spec), `0x10` `text_ref` (word, operator and other-byte spellings, which are the strings of segment S7), `0x11` `imp_ref`. Identifiers are text, not `uid_ref`: only function names are keyed by uid, so a local name has no uid to refer to |
| statements | a statement ends at `;`, at a line end outside parentheses when the last token is not an operator or comma and the next line does not start with a binary operator, a dot or `$else`, or at `}`. A wrong guess changes the canonical text only, never the recovery |
| comments | line comments `#` and block comments `/? ... ?/`: `RTRV` position 0 leading (statement leading comments sit on lines of their own), 1 trailing on the same line, 2 after an opener, 3 dangling before a closer or `;`, 4 shebang, 5 file end; kind 3 counts the blank lines before a statement |
| formatter | `compl-tree/1` (the tool line of `RTX1`): four space indent per block, one space between tokens except around `.`, `:` and `::`, before `,` `;` `)` `]`, after `(` `[`, and before a call or index; blocks always span lines; two spaces before a trailing comment. It is deterministic and total on any text, it is **not frozen** (`R14-DCV2-04`), and the module claims `fidelity` 2 only |
| layout script | per gap between two units (token, delimiter or comment) the common prefix and suffix are copied, the rest skipped and inserted; the printer and the scanner must emit the same units in the same order (a mismatch is an internal error, so a bug cannot produce a wrong recovery silently) |
| imports | the statement `$import: path`, `path::name`, `path::*` or `path::{a, b}`: form 0 whole or glob, 1 one name, 2 a list; the texts are the module spelling and the selections as written (an `as` stays inside the selection text); no alias at statement level |
| residue | top level statements of `$const`, `$struct`, `$enum`, `$union`, `$type`, `$trait`, `$alias` whose name fits the symbol set: reason `0x8908` (evaluated at compile time, source retained), item kind 2 for a constant and 3 for a type; the name is an `RNAM` row of role 7 at uid `core_uid_count + index` |
| `RMAP` | no instruction rows (`func_count` 0: the compiler keeps no span per instruction, so every instruction counts as generated); the entity rows map a local function to the first unused statement `$fn : name` of the same name |
| memory | the tree arrays are reserved from the source size and grow as far as the source does; 820 KB of compiler source takes about 1.7 s through `--tree-check` |
