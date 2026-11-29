# DCVBF: ALTERNATIVE SOURCE FORMS AND DERIVATIVE SEGMENTS (RALT, RDER)

- **NOTE**: Status **SPECIFIED, not built in this tree**; planned in `vetra/platform/dcvbf/sections/alt.vtra` and `vetra/platform/dcvbf/recompile/alt.vtra`; revision **2.3** (additive: section kinds `65` and `66`, recovery feature bits `512` and `1024`; modules without them are unchanged). Companion of [`../vbf/29-float-math-number-theory-and-complex-operations.md`](../vbf/29-float-math-number-theory-and-complex-operations.md) Section 9.
- **NOTE (purpose)**: several source forms of one function (library call, inline expression, temporaries, definition plus call, operator variants, lookup or approximation) are unified by VBF into one function entity with one semantic hash. DCVBF keeps the source forms: `RALT` attaches the set of alternative segments to the entity, `RDER` attaches the source of its derivative segment. Recovery rebuilds the source of any chosen form; the recompile check proves that every alternative still unifies to the recorded hash.

## Table of Contents

1. [Kinds and Keys](#1-kinds-and-keys)
2. [RALT](#2-ralt)
3. [RDER](#3-rder)
4. [Recovery](#4-recovery)
5. [Recompile Check](#5-recompile-check)
6. [Rules and Errors](#6-rules-and-errors)
7. [Integration and Open Items](#7-integration-and-open-items)

---

# 1. Kinds and Keys

| Kind | Name | Feature bit (`recovery_features`) | Content |
| :-: | :--- | :-: | :--- |
| 65 | `RALT` | 512 | alternative source segments of function entities |
| 66 | `RDER` | 1024 | derivative segment source links |

The free band after `RLNK` (64) is used: `kind_is_recovery` covers `48` to `66`, the manifest accepts these kinds and the two bits (bits of `recovery_features` from 11 up stay reserved), `strip` and the extra hash cover them, the VBF reader counts them as DCVBF kinds (feature bit 12 must be present when any is present). Rows are keyed by the **function entity uid**, the inode id of the entity (document 21); an entity that is removed by dead code elimination removes its rows with the renumbering of the other tables.

# 2. RALT

Payload (ULEB; one encoding per value): `n` (1 to 64), one byte `flags` (the `canonical_dataflow` flags of document 29, 0 to 7, with which the hashes were taken), then `n` rows sorted by strictly ascending `(uid, form, structure hash)`:

| Field | Encoding |
| :--- | :--- |
| `uid` | ULEB, the uid minus the previous row's uid (the first row absolute; 0 for another form of the same entity) |
| `form` | byte: 0 library call, 1 inline expression, 2 temporaries (multi-statement), 3 definition plus call, 4 operator or power variant, 5 lookup or approximation, 6 other, 7 reserved |
| `semantic hash` | 32 bytes: the semantic hash of this alternative after `canonical_dataflow`; equal for all alternatives of one entity |
| `structure hash` | 32 bytes: SHA-256 of `DCValt` and the bytes of this alternative's function body as the converter emitted it, before inlining and unification (proves the forms were different before they were unified) |
| `text length` | ULEB, at least 1 |
| `text` | the source segment, UTF-8, no zero byte |

The decoder is bounded (64 rows, 32 KiB of text), strict (trailing bytes, a byte above the form range, an empty text, a zero byte in a text, rows out of order or equal are refused) and re-encoding the decoded rows gives the same bytes.

# 3. RDER

Payload: `n` (1 to 64), rows sorted by strictly ascending `(uid, method)`: `uid` (ULEB delta), `method` byte (0 exact, 1 approx, 2 lookup, 3 numeric: the method tags of the `GRAD` section), `derivative entity + 1` ULEB (0 when the derivative has no entity of its own in the module), 32 bytes structure hash of the derivative segment, ULEB text length (at least 1), the text. The `vetra_derivative_segment` column of `derivatives-unified.csv` is the text of a row with the method of the column; the `GRAD` section carries the entity link and `RDER` the source. A reader that has both checks that the method tags agree and that the entity of the row equals the derivative of the `GRAD` row.

# 4. Recovery

`dcv_alt_count(a, uid)`, `dcv_alt_find(a, uid, form)` and `dcv_alt_source(a, row, out, n)` return the source of the chosen form; `dcv_der_find` and `dcv_der_source` the derivative segment. The text is stored in the record (recovery needs the key of the tier 1 layer like every recovery section; the plain VBF carries no source), so the rebuild of a form is the read of its row; the VBF function entity it belongs to is found through the uid and carries the semantic hash that all rows share (`dcv_alt_unified`).

# 5. Recompile Check

`dcv_alt_recompile(a, row)` (package `recompile`, needs `--root fe=<vetra>/platform/vdk/frontend`): the alternative's source (a complete unit exporting its entry function first) is lowered by the front end converter, the module is read, calls of small pure functions are inlined and the semantic hash of the first exported function is compared with the row. Status 0, `ERR_DCV_CORE_MISMATCH` (7688) when the hash differs, `ERR_DCV_UNSUPPORTED_FEATURE` (7683) when the converter or the pure subset does not accept the text. `dcv_alt_recompile_all(a)` checks every row; `dcv_alt_hashes(text, flags, sem, structure)` produces the two hashes for a producer. The level zero check of document 4 (core hash of the whole module) is unchanged.

# 6. Rules and Errors

No new error code (the band E7680 to E7699 is full): malformed rows are `ERR_DCV_SOURCE_INVALID` (7695), a buffer too small `ERR_DCV_RESOURCE_LIMIT` (7697), a recompile difference `ERR_DCV_CORE_MISMATCH` (7688), a text the converter does not accept `ERR_DCV_UNSUPPORTED_FEATURE` (7683).

# 7. Integration and Open Items

The sections attach to a plain or recoverable module with `dcv_rebuild` (kinds up to 66). The writer `dcv_attach` writes `RALT` and `RDER` from `DcvModel.alt` (`dcv_alt_add`, `dcv_der_add`), and `dcv_load` (so `dcv_verify`) decodes them, checks one semantic hash per entity and that every uid names a local function. The manifest `DCVM` writer does not set the bits 512 and 1024 (the manifest is not written by the library). The identification of the matched entity and the return of its alternatives and derivative source is `dcvbf/catalog` ([`../vbf/31-function-catalog-and-identification.md`](../vbf/31-function-catalog-and-identification.md)). The cross check of `RALT` rows against `SEMH` and of `RDER` rows against `GRAD` is left to the caller.

# 8. Unified 64-Bit Framing, UVCF Storage, and `adv-math-calc` DAG Recovery

Under the **Unified 64-Bit (8-Byte) Word Framing** (`[Byte 7 MSB Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]`), `0x81` (`ATTACH_POS=6` inode-hung `RTRV`/`RLIT`/`RSRC`/`RTX2` trivia/literals) and `0x84` container signatures pair with `RLNK`, `RALT`, and `RDER` to support analytical signature and DAG recovery across functions, classes (`$cls`), `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and `adv-math-calc` domains (gradients, integrals, transforms, discrete, logic). Alternative source forms (`RALT`) and derivative/adjoint/transform DAG segments (`RDER`) bind to VBF `SEMH` and `GRAD` entries via the entity inode ID, while bulk `INOD`/`ELNK` DAG arrays, `CNST`/`DATA` pools, and `RTX1`/`RTX2` text runs are packaged in UVCF (`domain 26 subtype 3`, `N = 64`) using `compressed=1`, `encrypted=1`, and `sealed=1` wrappers ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).
