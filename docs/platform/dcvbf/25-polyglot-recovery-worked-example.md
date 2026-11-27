# DCVBF: POLYGLOT RECOVERY WORKED EXAMPLE (THE C AND PYTHON UNIT)

- **NOTE**: Status **DESIGN**. The recovery records of [`24-foreign-recovery-records.md`](24-foreign-recovery-records.md) for the fused unit of [`../vbf/33-polyglot-worked-example.md`](../vbf/33-polyglot-worked-example.md), shown **in the clear** (the prototype does not build the encryption layer; no ciphertext vector exists). Counts and offsets are computed from the exact unit text of Section 1; bytes of rows are given as decoded fields.

## Table of Contents

1. [The Unit File](#1-the-unit-file)
2. [`DCVM` Additions](#2-dcvm-additions)
3. [`RFBL` Rows](#3-rfbl-rows)
4. [`RFMP`, `RFNM`, `RFRC` Rows](#4-rfmp-rfnm-rfrc-rows)
5. [Text Segments S9 to S13](#5-text-segments-s9-to-s13)
6. [Recovery Walk](#6-recovery-walk)
7. [Cross-Links](#7-cross-links)

---

# 1. The Unit File

The unit is the source of Section 1 of the VBF example saved as `fused_example.vtra` (the file offsets below count its bytes; line numbers are one-based). The C block begins on line 1 (brace form, header on the same line), the Python block on line 9, `fused_main` on line 14.

# 2. `DCVM` Additions

| Field | Value |
| :--- | :--- |
| `recovery_features` | bits `4096` (RFBL), `8192` (RFMP), `16384` (RFNM), `32768` (RFRC) set, plus the existing `INNER_VLZ` bit |
| entries added to the section list | kinds 68 (tier 2), 69 (tier 1), 70 (tier 1), 71 (tier 2), ascending after kind 59; `section_count` stays at most 13 plus the four new kinds (the limit of 13 is raised to 20 by this revision: **PENDING CONVENTION R15-POLY-05**) |
| `plain_core_hash` | the `core_hash` of the plain projection (kinds 17 and 18 stay: they are core) |

# 3. `RFBL` Rows

`n = 2`.

| Field | Block 0 | Block 1 |
| :--- | :--- | :--- |
| `lang_id` | 1 (C) | 12 (python) |
| `form` | 0 (brace) | 0 (brace) |
| `file` | 1 (`fused_example.vtra`, first file) | 1 |
| `start`, `end` | offsets of the text between the braces of the first block | same for the second block |
| `line_base` | 2 | 10 |
| `text_sha256` | `5c40fd2a7166f26bc8f2754fe7fcee09171a919f6fd1e404718a22fae2d753b2` | `a3eb9bef0d42f3b1e1517724da77f2cb25e56dda09776d41ab7de69ad42a107d` |
| `npin_lines` | 1 | 1 |
| `flags` | 0 | 0 |

Strings: S10 holds `clang NUL`-terminated tool line `clang 21.1.8 --target=x86_64-unknown-linux-gnu -std=c17 -fsyntax-only` joined with `0x1F`, and `python3 3.14.4 -I -B ast`; S11 holds the two block texts; S12 holds, per row, the block name (`c_sums`, `py_affine`), the header text (`$lang <- "c", $kind <- decl, $name <- "c_sums", $mode <- native_transpile, $export <- [sum_sq]`, and the python one) and the fence tag (empty: brace form).

# 4. `RFMP`, `RFNM`, `RFRC` Rows

| Section | Rows |
| :--- | :--- |
| `RFMP` | `uid 1` (C `sum_sq`), `block 0`, `fn_start 0`, `fn_end` = text length, `nspan 5`: the spans of `int s = 0;` (instruction 1), `i = 1` (instruction 2), the loop test `i <= n` (instruction 3 as the fused `brcmp.sle`), `s += i * i` (instructions 4 to 6), `return s;` (instruction 7); `uid 2` (Python `twice_plus_one`), `block 1`, `nspan 3`: the multiplication, the addition, the return |
| `RFNM` | uid 1: `lang 1`, role 0 function, vis 1 public, scope 0, flags bit 1 (exported): spelling `sum_sq`, mangled `sum_sq`; uid 2: `lang 12`, role 0, vis 1, scope 0, flags bit 1: `twice_plus_one`, `twice_plus_one`; the parameters and locals (`n`, `s`, `i`, `x`) are rows with role 3 or 4 keyed by their DCVBF value uids (`n`: role 3, `s` and `i`: role 4, `x`: role 3) |
| `RFRC` | uid 1: code `0x0100` (`loop_shape`, lang 1, item `0x00`) arg `0` (counted for); code `0x010D` (`numeric_semantics`) arg `1` (signed overflow traps in the `$dev` profile); code `0x0107` (`original_type`) text `int` for the parameter value uid; uid 2: code `0x0C0D` (`numeric_semantics`, python) arg `1` (checked, no bignum promotion because the annotation is `int` with `$int_width` 64); code `0x0C07` text `int` for the parameter |

# 5. Text Segments S9 to S13

| Segment | Strings (each ended by `0x00`) |
| :-: | :--- |
| S9 | `sum_sq`, `sum_sq`, `twice_plus_one`, `twice_plus_one`, then name pairs for the parameters and locals (`n`, `n`, `s`, `s`, `i`, `i`, `x`, `x`) |
| S10 | the two tool lines of Section 3 |
| S11 | the C block text, the Python block text |
| S12 | `c_sums`, the C header text, empty tag; `py_affine`, the Python header text, empty tag |
| S13 | `int`, `int` (two original type spellings) |

# 6. Recovery Walk

1. A holder of the tier 2 key calls `dcv_foreign_block(a, 1)`: gets the Python text and header; the hash of the text equals `PGLM.text_sha256` of block 1 (otherwise `ERR_DCV_CORE_MISMATCH`).
2. A trap `overflow` at instruction 5 of function uid 1 resolves through `RFMP` to the span of `s += i * i;`, line `line_base + 2` = 4 of the unit file, column 36 of that line in the C block text.
3. The emitter in `idiom` profile ([`../vbf/34-emission-tables-and-structured-control-flow.md`](../vbf/34-emission-tables-and-structured-control-flow.md) Section 5.4) targeting C reproduces `int sum_sq(int n)` with the counted `for` loop because `RFRC` says `loop_shape` counted and `RFNM` has the names; targeting JavaScript it produces the code of Section 6 of the VBF example with the same names, but `idiom` would write `for (let i = 1; i <= n; i++)` instead of the `while` shape.
4. With the tools present, `dcv_foreign_recompile(a, 0)` re-lowers the C text with `clang` 21.1.8 (pinned) and compares the semantic hash of `sum_sq` with the module; with the tool absent the answer is `ERR_DCV_UNSUPPORTED_FEATURE` with cause `ERR_TRANSLATE_FRONTEND_MISSING`.
5. Under the **Unified 64-Bit (8-Byte) Word Framing** (`[Classifier:8 | Header:24 | Payload/IDs:32]`), `RFBL`/`RFMP`/`RFNM`/`RFRC` and `S9`–`S13` map to classifiers `0x04` (Translational Engine), `0x81` (DCVBF trivia/text), `0x83` (imports), `0x84` (module containers), and `0x85–0xFF` (FFI/JIT), with bulk `INOD`/`ELNK` DAG arrays and `RTX1`/`RTX2` text runs wrapped via UVCF `domain 26 subtype 3` (`N = 64`) and `compressed=1`/`encrypted=1`/`sealed=1` ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).

# 7. Cross-Links

[`24-foreign-recovery-records.md`](24-foreign-recovery-records.md) · [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) · [`../vbf/33-polyglot-worked-example.md`](../vbf/33-polyglot-worked-example.md) · [`../../engines/translational-engine.md`](../../engines/translational-engine.md)
