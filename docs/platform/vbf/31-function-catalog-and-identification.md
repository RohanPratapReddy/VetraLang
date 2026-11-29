# VBF: FUNCTION CATALOG AND IDENTIFICATION

- **NOTE**: Status **SPECIFIED, not built in this tree**; planned in `vetra/platform/vbf/function_catalog` (VBF side) and `vetra/platform/dcvbf/catalog` (DCVBF side); tests `tests/platform/vbf/check_catalog`, `tests/platform/dcvbf/check_catalog`, and the self check in `tests/platform/vbf/run.sh`. Companion of [`29-float-math-number-theory-and-complex-operations.md`](29-float-math-number-theory-and-complex-operations.md) (Sections 8 to 12) and [`../dcvbf/22-alternative-source-forms.md`](../dcvbf/22-alternative-source-forms.md).
- **NOTE (purpose)**: given a VBF or DCVBF module, name the registry rows of `docs/adv-math-calc` whose function it computes. A function is identified by its semantic hash (`canonical_dataflow`, document 29 Section 9): the index maps hash to row, so every form of a function (library call, inline, temporaries, definition plus call) reaches the same rows.
- **NOTE (scope decision)**: about 45,700 of the 48,961 registry rows are prose or pattern rows with no concrete function. They are **not** identified by a hash: their identity is the name and text pattern columns (`pattern_kind`, `head`, `arity`, `flat_regex`, `flat_chain`, `text_regex`, `name_regex`, ...) of `derivatives-unified.csv` as designed in `derivatives-regex.md` and the shadow-tree documents. Only rows with a converted form (hex present in column 43 or 44 of `derivatives-unified.csv`) are in the hash index; the pattern kind of such a row is stored with it.

## Table of Contents

1. [Index File](#1-index-file)
2. [Building the Index](#2-building-the-index)
3. [Matching](#3-matching)
4. [DCVBF](#4-dcvbf)
5. [Driver](#5-driver)
6. [Statistics](#6-statistics)
7. [Other Datasets](#7-other-datasets)
8. [Optional Section Maintenance](#8-optional-section-maintenance)
9. [Errors and Open Items](#9-errors-and-open-items)

---

# 1. Index File

`docs/adv-math-calc/calculus/grad/derivatives-function-index.table`, generated, plain text, LF only, no timestamps:

| Line | Content |
| :--- | :--- |
| `VFIDX 1 <flags> <nh> <np> <nd>` | header: format 1, the flags of the hashes (7), counts of `H`, `P` and `D` lines |
| `H <h7:64> <h3:16> <h1:16> <pid:5> <mask:4>` | one line per distinct (hash, pid): `h7` the semantic hash under flags 7, `h3` and `h1` the first 16 digits of the hash under flags 3 and 1, `mask` the forms (bit k = form k of column 43) with this function; sorted by the text after `H `, so a lookup by hash is a binary search |
| `P <pid:5> <m> <domain> <kind> <pattern_kind> <nforms> <nhash> <h7>...` | reverse index, strictly ascending pid: derivative method `e a l n` (the tag of column 42), domain, kind, pattern kind, number of hashed forms, the distinct hashes in ascending order |
| `D <pid:5> <m> <hex>` | the derivative VBF module (column 44) of a pid, ascending pid, only for derivative modules that verify at the canonical level |
| `Z <sha256:64>` | SHA-256 of every byte before this line |

The loader (`catalog_index_load_bytes`) refuses anything else: wrong digest (`ERR_VBF_CATALOG_CORRUPT_INDEX`), bad header, widths, characters, ordering, counts, an unknown method, a `D` line without a `P` line (`ERR_VBF_CATALOG_BAD_INDEX`), more than 16384 hash rows, 8192 rows or 8 MiB (`ERR_VBF_CATALOG_LIMIT`). The tests also feed files whose digest was recomputed after an edit, so the structure checks stand on their own.

# 2. Building the Index

`function_catalog/cli/build_index.sh [-c CSV] [-o INDEX] [-f FORMS]` (awk, sh, sort, sha256sum and one Vetra driver): `extract_forms.awk` writes the hex cells of columns 43 and 44 as tab separated lines; `cli/build_main.vtra` decodes every cell (strict hex, at most 262144 bytes), reads and verifies the module at the canonical level and writes the semantic hash of the first exported function under flags 7, 3 and 1 (a derivative module is only read and verified); `assemble_index.awk` groups the lines, `sort` orders them, the footer digest is added. The same CSV gives the same bytes (checked by `tests/platform/vbf/run.sh`, which also rebuilds the file into a scratch folder and compares it with the committed one). Prose rows are skipped (`extract_forms.awk`). Re-run after the front end converts more forms.

# 3. Matching

`catalog_identify(ix, module, entity, r)`: the module is decoded at the canonical level (read and verify), small pure callees are inlined, the semantic hash of the function of the entity is taken under flags 7, 3 and 1, and the matches are the `H` rows of that hash. `entity` is the entity number of a local function, or `CATALOG_FIRST_EXPORT`. A function outside the pure single block subset has no hash (`ERR_VBF_CATALOG_NOT_PURE`); a function that is not in the catalog is an answer with zero matches, not an error.

| Confidence | Meaning | Smallest flags |
| :-: | :--- | :-: |
| 3 | the hash under flags 1 (exact identities only) is equal | 1 |
| 2 | equal under flags 3 (class B named function identities, for example the library call of the logistic function against `1 / (1 + exp(-x))`) | 3 |
| 1 | equal only under flags 7 (class C, sign of zero relaxed: `0 - x` against `-x`), or identification by a bare hash (the flags of a bare hash are taken as 7) | 7 |

A different hash proves nothing (document 29 Section 10); an equal hash at confidence 3 proves equal dataflow. Matches are ordered by confidence, then pid; every pid appears once with the OR of its form masks. `catalog_identify_by_hash`, `catalog_pid_info` (domain, kind, pattern kind, method, hashes of a pid), `catalog_derivative_for(pid)` (the stored derivative module, or `CATALOG_TAG_ONLY` with the method tag when the row has none: the numeric central difference of document 29 is then the fallback) complete the API (`function_catalog/INTERFACES.md`).

Trivial dataflows share a hash across many rows (the identity `x` has 414 rows); all are returned (up to 512, `truncated` beyond). The caller narrows by domain or by the pattern columns.

# 4. DCVBF

`dcvbf/catalog`: `dcv_catalog_identify(ix, data, entity, a, r)` loads `RALT` and `RDER` (strict decoders of document 22, `ERR_VBF_CATALOG_BAD_SECTION` on a malformed payload), identifies the entity by hash and, when the module does not reach the pure subset, uses the hash recorded in `RALT`; a recorded hash that differs from the recomputed one is refused. `dcv_catalog_alternatives` and `dcv_catalog_alternative_source` return the alternative source forms of the matched entity, `dcv_catalog_derivative` the derivative source (first method present of exact, approx, lookup, numeric).

# 5. Driver

`function_catalog/cli/identify_main.vtra` (standard input commands, standard output lines): `index <path>`, `hex <cell>` (several modules separated by `|` or `;`), `bin <n>` followed by n raw bytes, `hash <64 hex>`, `derivative <pid>`, `tsv` (the rest of the input is the output of `extract_forms.awk`: every converted form of every row is identified and must find its own pid with its form bit; derivative modules must equal the stored ones). Output: `match pid=N domain=D kind=K pattern=P confidence=C flags=F forms=HEX method=M`, `nomatch`, `err NAME`.

# 6. Statistics

State of the committed CSV (2026-11-21, after the front end learned callables and `call.ind` landed; `fill_hex_cache.sh` converts 60,090 of 151,784 distinct segment texts): 45,668 prose rows (column 41 holds the catalog-bound form `pat_p<hex>`) are skipped on purpose (their converted forms are all the same callable applied to `x`, one hash for 45,708 rows; they are identified by their pattern columns). The remaining 3,291 rows have a converted cell: 13,502 converted forms, of which 11,439 hash and 2,063 are outside the pure single block subset (lookup table forms with a stack array and loops). 2,077 distinct semantic hashes; 5,011 (hash, row) lines; 454 hashes shared by more than one row (at most 416 rows per hash); 3,290 derivative modules (1,372 distinct), all verify. Index size 5,013,299 bytes. Self consistency: 11,439 of 11,439 hashable forms identify to their own row and form (100.00 percent; 4,913 with exactly one candidate row); 3,290 of 3,290 stored derivative modules equal the CSV cells.

# 7. Other Datasets

| File | Content | Hash index |
| :--- | :--- | :--- |
| `calculus/grad/derivatives-unified.csv` | 44 columns, expression, derivative, forms, hex | built (prose rows excluded) |
| `calculus/grad/derivatives-unified.csv` trailing rows | `@domain` rows (domain table) and `@set` rows (regex pattern sets) | no forms: the identification path of prose rows; skipped by `extract_forms.awk` |
| `limits`, `residues`, `vector-calc`, `transforms`, `discrete` (md catalogs and tree containers) | markdown tables of limits, residues, transforms, vector calculus and discrete mathematics | no CSV, no function expressions in a converted form in the legacy single-block pipeline; target of the generalized `adv-math-calc` analytical signature capture & direct DAG construction (`$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly`) across `calculus/`, `transforms/`, `discrete/`, and `math/` |

There is no integral, series or inverse-function table in `docs/adv-math-calc`. The pipeline is column based (`extract_forms.awk` reads columns 2, 7, 15, 26, 42, 43 and 44) and indexes any CSV with the 44 column layout; a catalog of another domain needs a table with converted forms first (the converter `derivative_segments` or an equivalent), then `build_index.sh -c <csv> -o <index>`.

To extend `VFIDX`, `SEMH`, and `GRAD` across all 4 `adv-math-calc` domains (`calculus/` gradients/integrals/limits/residues/ODE/PDE, `transforms/` Fourier/Laplace/Z/Mellin/Wavelet/NTT, `discrete/` difference eqs/sums/boolean/logic/proofs/sets/graphs, `math/` series/polys/linalg/optimization), analytical signature capture and direct DAG construction generalize beyond pure single-block functions to `$cls` (classes), `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, `$stmac`, and `$tensor`/`$poly`. In the Unified 64-Bit (8-Byte) Word Framing (`0x23` Math/Science/Automata/Engines), bulk `VFIDX`/`SEMH`/`GRAD` and `$tensor`/`$poly` constant arrays use **UVCF** ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 | Value:32]` + `K*N`, `Domain 26` subtype `3` `N=64`, `compressed=1` `1024×` cap).

# 8. Optional Section Maintenance

`VbfModule` now holds the payloads of `GRAD` and `SEMH` (`ngrad`, `grad_bytes`, `nsemh`, `semh_bytes`, copied by `vbf_read`); `vbf_pass_dce` keeps the derivative entities of kept functions, renumbers the `GRAD` rows through the entity map and drops the rows of removed functions, and renumbers and drops the `SEMH` rows; `vbf_ext_attach_module` attaches the two payloads to the bytes `vbf_write` produced (the writer itself does not emit them). `dcv_attach` writes `RALT` and `RDER` from `DcvModel.alt` and `dcv_load` (so `dcv_verify`) decodes them, checks one semantic hash per entity and that every uid is a local function.

# 9. Errors and Open Items

Errors: `ERR_VBF_CATALOG_*`, band `E14960..E14979` (names in `function_catalog/errors.vtra`). Open: the merge (`vbf_merge_remap_optional`) does not remap `GRAD` and `SEMH` chunks and `vbf_link_run` does not carry them (the stream view keeps no optional chunks); identical function folding does not move the rows of a folded function to its representative; the pattern matcher for prose rows is not built; the derivative function of a query is not hashed; rows whose forms the front end does not convert yet have no hash; functions with branches or loops have no semantic hash (document 29).
