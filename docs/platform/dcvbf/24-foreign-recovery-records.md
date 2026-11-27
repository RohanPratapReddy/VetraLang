# DCVBF: FOREIGN RECOVERY RECORDS (RFBL, RFMP, RFNM, RFRC)

- **NOTE**: Status **DESIGN**, revision **2.5** (additive: section kinds `68` to `71`, recovery feature bits `4096`, `8192`, `16384`, `32768`; text segments `S9` to `S13`; modules without them are unchanged). Companion of [`../vbf/32-polyglot-sections-and-foreign-lowering.md`](../vbf/32-polyglot-sections-and-foreign-lowering.md) and of Parts 21 to 25 of [`../../engines/translational-engine.md`](../../engines/translational-engine.md). Style of [`22-alternative-source-forms.md`](22-alternative-source-forms.md) (`RALT`, `RDER`) and [`23-instantiation-provenance-and-class-descriptors.md`](23-instantiation-provenance-and-class-descriptors.md) (`RINS`): rows keyed by the function or entity uid, bounded strict decoders, text in the shared text streams, no new error code.
- **NOTE (purpose)**: a fused unit lowers each foreign block to ordinary VBF; plain VBF stores no names, spans or source. These records keep, per block, the **foreign source** (so recovery, debugging and the idiom-preserving emitter can show it), the **language tag and tool pins as used**, per-function **spans into the block text**, the **original spelling and mangled names**, and per-language **construct facts** (the RALT/RDER role for foreign code). Recovery needs the key of the tier like every recovery section; the plain module carries none of it.

## Table of Contents

1. [Kinds, Keys, Tiers](#1-kinds-keys-tiers)
2. [Text Segments](#2-text-segments)
3. [RFBL (68): Foreign Blocks](#3-rfbl-68-foreign-blocks)
4. [RFMP (69): Foreign Span Map](#4-rfmp-69-foreign-span-map)
5. [RFNM (70): Foreign Names and Spelling](#5-rfnm-70-foreign-names-and-spelling)
6. [RFRC (71): Per-Language Construct Records](#6-rfrc-71-per-language-construct-records)
7. [Recovery, Verifier Rules, Errors](#7-recovery-verifier-rules-errors)
8. [Language Construct Code Table](#8-language-construct-code-table)
9. [Integration and Open Items](#9-integration-and-open-items)
10. [Cross-Links](#10-cross-links)
11. [GPU Language Items (add-only)](#11-gpu-language-items-add-only-pending-convention-r15-poly-04-and-r15-poly-09)

---

# 1. Kinds, Keys, Tiers

| Kind | Name | `recovery_features` bit | Tier | Encrypted | Content |
| :-: | :--- | :-: | :-: | :-: | :--- |
| 68 | `RFBL` | 4096 | 2 | yes | one row per block of `PGLM`: block name, kind, properties text, fence form and tag, source file span, block text, tool lines as used |
| 69 | `RFMP` | 8192 | 1 | yes | per function entity of a block: source span in the block text and a delta-coded instruction span table |
| 70 | `RFNM` | 16384 | 1 | yes | per uid: original foreign spelling, mangled name, scope path, visibility, original type spelling |
| 71 | `RFRC` | 32768 | 2 | yes | per entity: language construct rows (shapes, idioms, macro and decorator facts, preprocessor expansion records) |

All four are non-core, `OPTIONAL` set by writers, in `full_hash` and in the `DCVM` section list; `kind_is_recovery` covers `48` to `71`; strip, hash, merge, reader and manifest treat them like `RALT` and `RINS`; the manifest accepts feature bits below `65536`. Rows are keyed by the **block index of `PGLM`** (`RFBL`) or by the **function entity uid / DCVBF uid** (others); a removed entity removes its rows at renumbering. Their presence requires `PGLM` (rule VR-20).

# 2. Text Segments

The records hold **no inline strings** (conventions of [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 1): strings are the k-th string of a segment of the shared text streams ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 10.1); five segments are appended after `S8`.

| Segment | Stream | Content, in this order | Count comes from |
| :-: | :--- | :--- | :--- |
| S9 | `RTX1` | foreign names: for each `RFNM` row the original spelling then the mangled name (two strings per row) | `RFNM.n_rows` |
| S10 | `RTX1` | tool lines as used: per `RFBL` row each pin's tool line (tool name, version string, argument vector joined by `0x1F`) | sum of pin counts |
| S11 | `RTX2` | block texts, in block index order (the exact bytes between the fence or braces, LF normalised) | `RFBL.n_rows` |
| S12 | `RTX2` | block header texts (the property list as written), fence tags, block names, in this order per row | `RFBL.n_rows` |
| S13 | `RTX2` | construct payload texts (macro bodies, decorator texts, original type spellings), in `RFRC` row order | `RFRC` rows with text |

`RTX1` and `RTX2` keep their rules (`dict_id` priming, strings end at `0x00`, no `0x00` inside a string: a block text with a NUL byte cannot be recorded, `ERR_DCV_SOURCE_INVALID`).

# 3. RFBL (68): Foreign Blocks

Payload (ULEB, one encoding per value): `n` (1 to 4096; equals `PGLM.nblocks`), then `n` rows in block index order:

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `lang_id` | `u8` | equals the `PGLM` block row |
| `form` | `u8` | `0` brace form, `1` fence form, `2` host-file marker form, `3` multi-language file part |
| `file` | `ULEB` | `RSRC` file index plus one (0 when the unit file is not recorded) |
| `start`, `end` | `ULEB`, `ULEB` | byte offsets of the block text in the **original** file bytes (`start <= end`, inside the file `size`) |
| `line_base` | `ULEB` | one-based line number in the file of the first byte of the text (so a foreign diagnostic maps to `file:line`) |
| `text_sha256` | 32 bytes | equals `PGLM.text_sha256` |
| `npin_lines` | `ULEB` | 0 to 8; the pin tool lines are the next `npin_lines` strings of S10 |
| `flags` | `u8` | bit 0 text is vetted source of a `kind 5` payload, bit 1 the block came through the direct path (no VBF function), bits 2 to 7 zero |

The block name, header text and fence tag are strings of S12 (three per row, in that order); the block text is a string of S11. A block that was built through the direct path still has a row (its text, pins and hash), which is what lets `vetra recover` show the source of code that never became VBF.

# 4. RFMP (69): Foreign Span Map

Payload: `n` (1 to `2^22`), rows sorted by strictly ascending `(uid, block)`: `uid` (ULEB delta, first absolute; function entity uids), `block` (`ULEB`), `fn_start`, `fn_end` (`ULEB` byte offsets **inside the block text**), `nspan` (`ULEB`, 0 to `2^16`), then `nspan` spans: `inst_delta` (`ULEB`, instruction index delta in `FLOW` order), `start_delta` (`SLEB`, against the previous span start, first against `fn_start`), `len` (`ULEB`). Spans are inside `[fn_start, fn_end]`; instruction indices strictly ascend. This is the foreign analogue of `RMAP`: a trap, a verifier note or a debugger frame in a lowered foreign function resolves to `file:line:col` of the block text through `RFBL.line_base`.

# 5. RFNM (70): Foreign Names and Spelling

Payload: `n` (1 to `2^22`), rows sorted by strictly ascending uid (delta): `lang_id` (`u8`), `role` (`u8`: `0` function, `1` type, `2` field, `3` parameter, `4` local, `5` global, `6` enum constant, `7` method, `8` namespace or module), `vis` (`u8`: `0` default, `1` public, `2` private, `3` protected, `4` internal, `5` file local), `scope` (`ULEB` uid of the enclosing entity plus one, 0 for the top of the block), `flags` (`u8`: bit 0 the spelling differs from the mangled name, bit 1 the symbol was exported to the fusion namespace, bit 2 the name was generated by the front end). The original spelling and the mangled name are the two strings of S9 of the row. The mangled name is the **link name** (C++ Itanium or MSVC mangling, Rust legacy or v0 mangling, Go `package.func`, Java `class.method(descriptor)`) as the producing tool wrote it, kept for audit; the VBF itself holds no name.

# 6. RFRC (71): Per-Language Construct Records

Payload: `n` (1 to `2^20`), rows sorted by strictly ascending `(uid, code, index)`: `uid` (ULEB delta), `code` (`ULEB`: the **foreign construct code** of Section 8, `lang_id` in the top byte of the 16-bit value), `index` (`ULEB`: ordinal of the row among rows of the same `(uid, code)`), `nargs` (`ULEB`, 0 to 16), `nargs` arguments `ULEB`, `text` (`ULEB`: 0 none, otherwise one plus the index of a string of S13). The meaning of the arguments is defined per construct code (Section 8 gives the shape); a decoder that does not know a code **keeps** the row opaque (it re-encodes identically) and a recompile refuses only when the code is needed to rebuild the chosen form. Rows hold facts that the VBF lowering made equal to other forms: the C `for` versus `while` form, the preprocessor expansion that produced a function, the Python comprehension kind and the decorator list, the JavaScript closure capture list, the Java checked exception list, the Rust attribute and derive list, the Go `defer` order, the Fortran `intent` of each dummy argument.

# 7. Recovery, Verifier Rules, Errors

| Topic | Rule |
| :--- | :--- |
| recovery | `dcv_foreign_block(a, block)` returns the block text and header; `dcv_foreign_span(a, uid, inst)` the span; `dcv_foreign_name(a, uid)` spelling and mangled name; `dcv_foreign_construct(a, uid, code)` the rows. Tier rules, authorization and audit are those of the recovery set ([`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md)); a tier 1 holder reads `RFMP` and `RFNM` only (names and map), a tier 2 holder everything |
| block hash binding | recovery refuses a block whose recorded `text_sha256` differs from `PGLM.text_sha256` (`ERR_DCV_CORE_MISMATCH`) |
| recompile check | the block text of `RFBL` is re-lowered by the pinned front end of the language (the tool line of S10 and the `PGLM` pin must match the available tool, else `ERR_TRANSLATE_FRONTEND_MISSING` or `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` as the cause) and the semantic hash of each function of the block is compared with the module (`ERR_DCV_CORE_MISMATCH` on a difference); this is the proof that the recorded foreign source is the source of the code |
| verifier rules (check 18 `recovery`, new rows) | `VR-20` kinds 68 to 71 require `PGLM`, `DCV` and the manifest bits; `VR-21` `RFBL` row count equals `PGLM.nblocks`, `lang_id` and `text_sha256` equal the `PGLM` row, `start <= end <= file size`; `VR-22` `RFMP`/`RFNM`/`RFRC` keys are function or DCVBF uids in range, inside the entity range of a block (for `RFMP`), strictly ascending; `VR-23` spans inside `[fn_start, fn_end]`, instruction indices ascending and below the function instruction count; `VR-24` text indices inside the segment counts of S9 to S13 and the streams end exactly after the last string; `VR-25` a block with flag `direct path` has no `RFMP` rows; `VR-26` construct codes of rows have the `lang_id` of the block that owns the uid |
| errors | no new code (the band `E7680..E7699` is full): malformed rows are `ERR_DCV_SOURCE_INVALID` (7695), limits `ERR_DCV_RESOURCE_LIMIT` (7697), a hash or manifest disagreement `ERR_DCV_MANIFEST_INVALID`/`ERR_DCV_CORE_MISMATCH`, an unknown feature bit `ERR_DCV_UNSUPPORTED_FEATURE` (7683), a recompile that cannot run because the tool is absent is reported with the cause `ERR_TRANSLATE_FRONTEND_MISSING` of the `PolyglotError` band |
| bounds | the decoders are bounded (counts against the remaining bytes, 4096 blocks, `2^22` rows, text per block 4 MiB, ratio cap 1024) and strict (trailing bytes, unordered rows and out-of-range references are refused; re-encoding gives the same bytes) |

# 8. Language Construct Code Table

A **foreign construct code** is a `u16`: the high byte is the `lang_id`, the low byte the item (`0` to `255`). It is a separate space from the owner's construct codes (those top nibbles are `0x1` to `0xE`; the foreign space is distinguished by the **row type** `RFRC`, never mixed with `RAST` kinds). Items `0x00` to `0x1F` are common to all languages; `0x20` and above are per language.

| Item | Common construct | Arguments |
| :-: | :--- | :--- |
| `0x00` | `loop_shape` | `0` counted for, `1` while, `2` do-while, `3` infinite, `4` iterator loop, `5` comprehension |
| `0x01` | `branch_shape` | `0` if, `1` else-if chain, `2` switch/match, `3` conditional expression, `4` guard clause |
| `0x02` | `error_shape` | `0` result value, `1` try/catch, `2` defer, `3` panic/recover, `4` checked exception list (text) |
| `0x03` | `macro_expansion` | origin function uid + 1 (0 none), text index of the macro name in S13 |
| `0x04` | `attribute_list` | text index of the attribute or annotation or decorator list |
| `0x05` | `generic_origin` | template or generic name text, instantiation arguments text (cooperates with `RINS`) |
| `0x06` | `import_origin` | text of the import or include or use statement that provided the symbol |
| `0x07` | `original_type` | text of the original type spelling of the entity |
| `0x08` | `visibility_original` | language visibility spelling text |
| `0x09` | `capture_list` | closure captures: count and the uids of captured values (arguments) |
| `0x0A` | `intent_flags` | per parameter bit pairs (Fortran `intent`, C `const`, Rust `&`/`&mut`, C# `in`/`out`/`ref`) |
| `0x0B` | `exception_spec` | list of exception class ids thrown (Java `throws`, C++ `noexcept`) |
| `0x0C` | `async_shape` | `0` coroutine, `1` generator, `2` async function, `3` goroutine, `4` task |
| `0x0D` | `numeric_semantics` | `0` wrap, `1` trap on overflow, `2` saturate, `3` bignum promotion, `4` float strict |
| `0x0E` to `0x1F` | reserved common | refused by a writer, kept by a reader |

Per language items (`0x20` and above) are listed in the language sections of the engine (translational engine Section 26.k.6 notes the DCVBF items it needs) and registered in the table `foreign_construct_codes` of the toolchain; unknown items are kept opaque. **PENDING CONVENTION (R15-POLY-04)**: the owner confirms the code space.

# 9. Integration and Open Items

The writer `dcv_attach` gains `dcv_foreign_*` functions (backlog, translational engine Part 30); the manifest `DCVM` writer sets the four bits when the sections exist. The module merge remaps `RFBL` block indices by the `PGLM` merge and `RFMP`/`RFNM`/`RFRC` keys by the VBF id remap table. Open: per-language item tables beyond the common items; byte vectors (none exist: the prototype does not build the encryption layer); the worked example in [`25-polyglot-recovery-worked-example.md`](25-polyglot-recovery-worked-example.md) shows the records in the clear.

Under the **Unified 64-Bit (8-Byte) Word Framing** (`[Byte 7 MSB Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]`), foreign recovery records align with classifiers `0x04` (Translational Engine), `0x81` (DCVBF `RTRV`/`RLIT`/`RSRC`/`RTX2`), `0x82`–`0x84` (dynamic packages/imports/modules & containers), and `0x85–0xFF` (dynamic workspace/3rd-party/FFI/JIT). Bulk `INOD`/`ELNK` DAG arrays, `CNST`/`DATA` pools, and `RTX1`/`RTX2` text runs (including segments `S9`–`S13`) map to UVCF `domain 26 subtype 3` (`N = 64`) and `compressed=1`/`encrypted=1`/`sealed=1` wrappers ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).

# 10. Cross-Links

[`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md) · [`21-recovery-inode-links.md`](21-recovery-inode-links.md) · [`22-alternative-source-forms.md`](22-alternative-source-forms.md) · [`23-instantiation-provenance-and-class-descriptors.md`](23-instantiation-provenance-and-class-descriptors.md) · [`25-polyglot-recovery-worked-example.md`](25-polyglot-recovery-worked-example.md) · [`../vbf/32-polyglot-sections-and-foreign-lowering.md`](../vbf/32-polyglot-sections-and-foreign-lowering.md) · [`../vbf/34-emission-tables-and-structured-control-flow.md`](../vbf/34-emission-tables-and-structured-control-flow.md) · [`../../engines/translational-engine.md`](../../engines/translational-engine.md)

---

# 11. GPU Language Items (add-only; PENDING CONVENTION R15-POLY-04 and R15-POLY-09)

The GPU base languages of the translational engine (`lang_id` 19 to 32, [`../../engines/translational-engine.md`](../../engines/translational-engine.md) Parts 31 to 39) need **no new DCVBF kind, recovery bit or text segment**: their blocks are ordinary `PGLM` blocks recorded by `RFBL` (68), spans in `RFMP` (69), spellings in `RFNM` (70), constructs in `RFRC` (71) with bits `4096` to `32768`. Checked 2026-11-21: nothing else claims `lang_id` 19 to 32 as the high byte of a foreign construct code. The per-language items below are the same eight for all of `lang_id` 19 to 32 (construct code = `lang_id << 8 | item`, items `0x20` and above, Section 8):

| Item | Name | Arguments |
| :-: | :--- | :--- |
| `0x20` | `kernel_qualifier` | text index of the spelling as written (`__global__`, `kernel`, `__kernel`, `@compute`, `[numthreads]`, `@triton.jit`, `#[spirv(compute)]`, `.entry`) |
| `0x21` | `launch_bounds_text` | text of `__launch_bounds__`, `reqd_work_group_size`, `local_size`, `@workgroup_size`, `numthreads` as written |
| `0x22` | `address_space_spelling` | per parameter: text of the address-space qualifier as written |
| `0x23` | `sync_scope_spelling` | text of the barrier or fence call and its scope as written |
| `0x24` | `target_arch_text` | architecture options as written (`-arch=sm_80`, `--offload-arch=gfx942`, `.target sm_80`, `-fsycl-targets`) |
| `0x25` | `provider_flags` | compile flags used by the provider (text), for the recompile check of Section 7 |
| `0x26` | `intrinsic_spelling` | builtin names used, for idiom-preserving emission |
| `0x27` | `shared_decl_form` | `0` static, `1` dynamic (`extern __shared__`, threadgroup argument, override size) |

Recovery rule: the recompile check of Section 7 for a GPU block needs the **provider** (presence rule, engine Part 24; an absent provider refuses the recompile and returns the stored text and the sealed payload bytes, which never need a tool to be read). Sealed device payloads (`FPAY` kinds 8 to 15, [`../vbf/32-polyglot-sections-and-foreign-lowering.md`](../vbf/32-polyglot-sections-and-foreign-lowering.md) Section 15) stay in the VBF image and are not copied into DCVBF.
