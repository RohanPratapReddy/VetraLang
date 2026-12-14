# VBF v3 build plan: one container for compl, mvc and pbc

Status: plan, written 2026-12-13. Target format: `.dmp/.vbf/vbf-v3-unified-container.md` (draft of 2026-12-12; decisions 1 to 6 confirmed by the owner). Nothing in this plan is built yet. Nothing here is a measurement; where a size or a speed matters the plan says what to measure.

Today (audited 2026-12-13, see [not-done.md](not-done.md)): compl and mvc write VBF 2.0 and DCVBF 2.0; mvc uses private core section kinds 21 to 24; the reader of pbc accepts major 2 and ignores the minor. No revision 2.1 to 2.4 is implemented anywhere.

## 1. What changes, by file

Line counts are today's, to show size, not effort.

| Role | File | Lines | What changes |
| :--- | :--- | --: | :--- |
| **writer** (compl) | `pbc/shared/container/vir.vtra` `vbf_begin`, `vbf_add_function`, `vbf_extra`, `vbf_finish`, `container_hashes` | 2416 | compl links this file from pbc (`compl/vpi.vtra`); the section writer becomes the v3 writer, the 56-byte VIR records become a view over the `GOT` arrays |
| writer (compl, recovery) | `compl/bytecode/dcvbf.vtra` | 468 | sections 48 to 59 become recovery tables (sub-domain `0004`); feature bit 12 stays |
| writer (pbc front ends) | `pbc/translate/_from/base/container.vtra` and the language lowerings that call `vbf_begin` | | same writer, through the shared library |
| writer (mvc) | `mvc/output/container.vtra`, `vbf.vtra` | 1160 | replaced: mvc's own container writer is dropped; mvc fills the shared library from its intermediate form; private kinds 21 to 24 disappear |
| writer (bootstrap) | `pbc/compile/seed/V1bs/container.vtra`, `seed/v_0_0_1/**` | | the seed writes the container that the first compl and pbc read; see decision D2 |
| **reader** (pbc) | `pbc/compile/reader/container.vtra` (`module_open`), `pbc/shared/container/vir.vtra` (`vbf_check`, `virb_open`, `virb_function`), `pbc/compile/reader/run.vtra` | 108 + | one reader of the preamble, directories and chunks; produces the same VIR the back ends use now |
| reader (back ends) | `pbc/compile/machine/from_vbf/virb.vtra`, `module.vtra`, `x86_64/linux.vtra` and the other direct writers that read VIR | | only where they touch the section layout; the instruction lowering is unchanged |
| reader (recovery) | `pbc/shared/container/recovery_core.vtra`, `recovery_tools.vtra`, `compl/bytecode/dcvbf_tools.vtra` | 10468 + | the recovery code reads its sections by kind number; it moves to table lookups. This is the largest single file |
| reader (executor) | `vdk/vre/vvm/exec/runner/vbf_run.vtra`, `container_run.vtra` | 541 + | read through the shared library |
| identity and seal | `container_hashes`, `seal` tools, `installer/core/{install,bootstrap}.vtra`, `vre/vlib/_base/ucf`, `vre/operation/registry/view.vtra` | | `core_hash` changes definition (`VBF3core`); every signature and pin over a core hash is recomputed |
| spec-aligned engine | `compl/bytecode/vbf/vbf_unified_engine.vtra` (2839, "v2.2", not linked by compl) | 2839 | retire it, or make it the v3 verifier (decision D5); the lexer and `vcf` tools stay |
| tests | `tests/vetrac/compl/vbf/*`, `flow_check.py`, `dcvbf_check.py`, `verify_check.py`, `tests/vdk/tools/mvc/*`, `tests/vdk/tools/pbc/*` | | rewritten against v3; plus the new differential tests of section 4 |
| docs | `docs/platform/vbf/*`, `docs/platform/dcvbf/*`, `docs/audit/*` | | the draft becomes the normative text; old revision notes are marked superseded |

## 2. Decisions the plan needs (recommended default first)

| # | Question | Recommended |
| :-: | :--- | :--- |
| D1 | Transition: does pbc read v2 while v3 is being brought in? | **Yes, until the cutover step; then the v2 reader and writer are deleted.** Writers move to v3 only after every reader reads v3, so no tool ever meets a file it cannot read. The end state is v3 only, as asked |
| D2 | The bootstrap seed writes which format? | **v2 until the first v3 compl and pbc exist, then the seed is regenerated from a v3 build.** The seed chain (`vcmd/build_compl.sh`, `build_pbc.sh`, `build_mvc.sh`, kept under the ignored `.dmp/.scripts`) must be updated by hand and cannot be committed |
| D3 | Where does the shared library live? | `vetra/vdk/tools/vetrac/pbc/shared/container/` (compl already links it from there); mvc needs the module added to its own list of units (`mvc/vpi.vtra` and its build script) |
| D4 | Result dtype of an operation (open item 9 of the draft): a shape item, or in the 24-bit word header? | **In the word header** (the draft's alternative): the word dictionary becomes (operation, flags, result dtype) triples. VIR needs result types and this adds no per-operation column. Measure the size once the writer exists |
| D5 | `vbf_unified_engine.vtra` | **Retire it** after the shared library passes the vector tests; it describes v2.2, which is superseded |
| D6 | Which tables may a firmware profile omit (open item 6) | decide with the first mvc firmware build (step F); default: all non-core tables, `GOW`/`GSH` shape tables must stay |
| D7 | Compression and encryption wrappers in the first cut | **Off.** Segments are plain UVCF; `zstd`/`VLZ`/sealed/encrypted wrappers are added after the plain path is verified |

## 3. Steps, in dependency order

Each step ends with its tests and is committed locally on `staging`; nothing is pushed or merged without the owner's word. Sizes: S about a day, M a few days, L a week or more (an honest guess, not a measurement).

**Step A: close the spec (S).** Settle D4 and D6 in the draft; move it into `docs/platform/vbf/` as the normative v3 text (new numbered files, old ones marked superseded); write the byte-exact test vectors with an independent script (python is allowed in tests): a small module's preamble, directories, one chunk, the three hashes. Exit: a reader written from the text alone can parse the vectors.

**Step B: container core library (L).** New module in `pbc/shared/container/` (Vetra only): preamble and directory records as structures; the one validation pass of section 13 of the draft; the writer (reserve directories, append 64-byte aligned UVCF segments, close and back-patch); `directory_hash`, leaf, `core_hash`, `full_hash`. Tests: round trip; one negative test for every validation rule (count overflow, offset outside the file, misaligned segment, overlapping chunks, id ranges that disagree, unknown required feature, unknown mandatory table); hash vectors from step A.

**Step C: structure tables (M).** `GMT`, `GMI`, `GIT`, `GTT`, `GCT`, `GVT`, `GFT`, `GAT`, `GRA`, `GBH`, `BIND`, and `GNT`, `GDM` as non-core. A mapping from each v2 section to its table, with the visibility column of `EXPT`. Tests: a v2 module read and re-written as v3 keeps every entity, type and constant (compared through a dump).

**Step D: code table `GOT` and the DIT (L).** Shape extraction (operation plus operand pattern, operands as distances, global items and block deltas), module tables `GOW`, `GDK`, `GSH`, `GSO`, per-chunk ranking (`local`, `idx`, `full`, bitsets, checkpoints), the chunk writer that closes early when the local table would pass 254 entries, and the reader with packed 16-byte shape records. Deliverable API: `got_function(cx, f)` that yields the same VIR records the back ends consume today (so back ends do not change). Tests: encode then decode every function of the real corpus (`tests/vetrac/compl/lang/*`, the compiler itself) and compare record by record; random access checks (`value id`, `block`, `escape rank` against a linear walk). Measures to take here, closing open item 7: size against today's `FLOW`, ns per operation, directory validation time.

**Step E: compl writer (M).** `vbf_begin` to `vbf_finish` and `container_hashes` call the library; the recovery emission in `dcvbf.vtra` writes recovery tables (sub-domain `0004`) with feature bit 12. Keep an option to write v2 until the cutover step (D1). Tests: `flow_check.py`, `dcvbf_check.py`, `verify_check.py` ported.

**Step F: pbc reader and back ends (L).** `module_open`, `vbf_check`, `virb_open`, `virb_function` read v3 and fall back to the v2 path by `major` (D1); `from_vbf` and the direct writers keep reading VIR. The recovery code (`recovery_core.vtra`) moves from section kinds to table lookups, file by file. Tests: the existing `run.sh` of `tests/vdk/tools/pbc/reference` and the full compl test list through a v3 container.

**Step G: mvc writer (L).** mvc fills the library from its intermediate form: operations into `GOT` (its IR becomes a view, as the draft says), symbols and attributes into `GVT`/`GFT` and `GAT`, the start-up text and linker script into `GBH` with `GAT` keys, the target facts into `GMT`, the recovery form into real recovery tables (today it is a manifest with no sections). The private kinds 21 to 24 and `mvc/output/container.vtra` are deleted. Decide D6 here. Tests: `tests/vdk/tools/mvc/run_tests.sh` with the output read by the v3 reader.

**Step H: other writers and readers (M).** `pbc/translate/_from/base/container.vtra` and the language lowerings; the executor (`vbf_run.vtra`, `container_run.vtra`); `ucf.vtra`; `registry/view.vtra`; installer; the translational engine fixtures. Each is a small change once the library exists.

**Step I: identity and seal (M).** New hash definitions are live from step B; this step recomputes everything that pins a core hash: seal signatures and test vectors, installer pins, `vdigest`, `vpackage`, the fixed-point check of the bootstrap. Tests: the seal conformance vectors of `tests/vdk/tools/seal`.

**Step J: differential acceptance (M).** The strongest check: for every program of the corpus, `compl` to v2 and to v3, then `pbc` to machine code, and require byte-identical programs; the same for mvc. Then the bootstrap fixed point: the compiler built by the v3 chain equals the compiler built by the next generation of itself.

**Step K: cutover and removal (S).** Make v3 the default and only writer; delete the v2 writer, the v2 reader, `vbf_unified_engine.vtra` (D5) and the private mvc writer; regenerate the seed (D2); update the build scripts and the docs; run the whole test list. Exit: no source file names a v2 section kind.

## 4. Acceptance (done means all of these)

1. compl, mvc and every pbc front end write only v3 (`major 3`, `minor 0`, preamble 192 bytes); a v2 file is refused with a message that says so.
2. One reader, one writer, in one library, used by all tools; no tool has a private layout.
3. Byte-identical machine code for the whole corpus against the v2 build (step J), and the bootstrap fixed point holds.
4. Every validation rule has a failing test; a fuzzed directory never causes an access outside the file.
5. The numbers the draft left open (open item 7) are measured and written into the spec: size against `FLOW`, ns per operation, validation time, the other tables.
6. Docs: the draft is the normative text; the superseded revisions are marked; `docs/audit` states what was and was not measured.

## 5. Risks

- **Bootstrap.** The seed chain writes the container that the first compiler reads; changing the format forces a regenerated seed and an updated, uncommitted `.dmp/.scripts` set. Mitigation: D1 and D2, and keeping a v2 path until the first complete v3 build.
- **`recovery_core.vtra` (10468 lines).** The recovery code assumes section kinds; it is the longest single migration and the likeliest to hide a dependency on byte layout.
- **Result types.** The shape coding was measured without implicit result types; folding them in changes the size (D4); the plan measures it in step D rather than assuming.
- **Hash identity.** Every signed or pinned artifact changes at once (step I); do it in one commit series, not piecemeal.
- **Scale of tests.** Step J compiles the whole corpus twice; with one heavy process at a time this is hours, not minutes.

## 6. First things to do

Steps A and B can start now and change nothing that exists: they add a spec text, a library and its tests. Everything after B depends on it.

## 7. Progress

- **Step A done (2026-12-13).** The draft is now the normative text `docs/platform/vbf/37-v3-unified-container.md`, with ten rulings (section 0) that close the gaps found while writing byte vectors: the four shape tables take slots 12 to 15; chunk rows are a byte run; hash encodings, `payload_offset`, mapped layout and chunk size limits are fixed; D4 (result dtype in the word header) and D6 (firmware profile may omit non-core tables only) are settled. An independent reference writer, reader and validator (`tests/vetrac/vbf3/reference.py`), the vector `vectors/minimal.vbf` with its hashes, and 30 tests (`run_tests.py`: the vector is accepted, every damaged copy is refused for the named rule) are in the repository. Not yet in the vector: SoA and multi-chunk tables, a `GOT` chunk, wrappers; they come with steps B and D.
- **Step B, first part done (2026-12-13).** `pbc/shared/container/unified.vtra`: the container core in Vetra, built by both compl (seed dialect) and mvc, using only byte and 64 bit memory builtins (mvc's development build traps on a shifted `uint8`, so bytes are widened first). It holds: incremental SHA-256, the writer (reserve directories, 64 byte aligned UVCF chunk segments, close packs the directories to the counts used and writes the three hashes and the preamble), the one validation pass of the reader with 31 named refusals, and the lazy hash check. Test `tests/vdk/tools/vbf3/run.sh <compiler> <pbc> <scratch>` (run with mvc and with compl): the Vetra writer produces the same bytes as the independent Python reference, its SHA-256 equals the system's, the vector is accepted and each of 31 damaged copies is refused for the rule the reference names. Two rulings added to the spec (R11 ids from 1, R12 chunk order). Still open in step B: multi-chunk and many-table cases (more than 16 tables, mode 1 headers for chunks over 8 KiB, SoA), accessors for readers, and linking the module into compl, mvc and pbc units (module lists and build scripts).

## 8. Revision after reading the writers (2026-12-13)

What the code showed, and what it changes in steps C to F:

- compl's v2 file is already made of the standard sections. `vbf_finish` (pbc/shared/container/vir.vtra) serializes its VIR to a private stream only to read it back, then `vbfcore_sections` (recovery_core.vtra) turns each function into the SSA operation stream of the document (`fl_function`) and builds IMPI, TYPS, CNST, DATA, ENTY, FLOW from it. pbc reads those standard sections. So the v3 tables hold the content of those sections; there is no private VIR format to carry (the plan's earlier phrase "compl's VIR becomes a view over GOT" is not needed for the first cut).
- mvc is the exception: it writes private kinds 21 to 24 from its own intermediate form, so its writer (step G) must build the tables natively.

Order change, to keep every step provable:

| Step | Was | Now |
| :-: | :--- | :--- |
| C | structure tables built by hand from compl state | **a transcoder in Vetra: v2 sections to v3 tables and back** (`pbc/shared/container/transcode.vtra`). META to `GMT`, IMPI to `GMI`/`GIT`, TYPS to `GTT`, CNST/DATA to `GCT`/`GBH`, ENTY to `GVT`/`GFT`, EXPT to the visibility column |
| D | `GOT`/DIT written by the compl writer | **FLOW to `GOT` and back through the DIT**, inside the same transcoder. Proof: for the real compl outputs, v2 to v3 to v2 gives the original bytes of every section |
| E | compl writer changed | compl builds v2 sections in memory as today and calls the transcoder to write v3; it never writes v2 to disk. The recovery sections become tables the same way |
| F | pbc reader replaced | pbc reads v3 and, through the transcoder, gets the section payloads in memory that its existing readers parse; its lowering is untouched, so machine code is identical by construction and step J measures it |
| L (new, last) | | native: compl and pbc read and write the tables directly and the in-memory v2 payloads, and the transcoder, are deleted. Only then is the acceptance item "no source file names a v2 section kind" true |

The in-memory v2 payloads in steps E and F are a transition, not a format on disk: nothing is written or read as v2 after the cutover (K). The plan states this so it is not mistaken for the end state.

## 9. Progress, step C (2026-12-13)

- `tests/vetrac/vbf3/transcode.py`: the reference transcoder between the declaration sections of version 2 (META, IMPI, TYPS, CNST, DATA, ENTY) and tables, lossless in both directions. The rows are in the spec (rulings R13 and R14); `GDB` and `GDR` took slots 16 and 17, so the library and vectors now have 18 fixed slots. FLOW is not yet a table (step D); the section payloads of the transcoded file are compared byte for byte after the round trip.
- Result on real compl output (all 370 programs of `tests/vetrac/compl/lang` that compl builds; `tests/vetrac/vbf3/transcode_tests.sh <compl> <scratch>`): **342 round trip exactly, 0 fail, 28 are refused by name** because they carry sections that have no table yet: kind 12 (profile hints) and kind 21 (the class section compl writes). Those are the next rows of work in step C, not failures of the method.
- Measured, and worth knowing: a small module is 1.2 KB of declaration sections and becomes about 14 KB as a container, because every table has a 192 byte directory record and every chunk is padded to 64 bytes (18 tables, 11 chunks). The draft's size estimates were for large modules (megabytes); small modules grow about tenfold. The fixed cost can be cut by a rule that a writer omits empty core tables only if the slots stay addressable, or by smaller records; this is for the owner to decide before step E, and is not done.
- Not yet ported to Vetra: the transcoder is Python (the reference, as `reference.py` is); the Vetra port compares its output byte for byte with it, as the container core did.

## 10. Progress, steps C and D reference (2026-12-13)

- **Every section of a compl file now round trips through the tables, byte for byte**: `tests/vetrac/vbf3/flow.py` (with `transcode.py`) codes META, IMPI, TYPS (now with class types, tag 15), CNST, DATA, ENTY, the class section and the operation stream FLOW. `tests/vetrac/vbf3/transcode_tests.sh <compl> <scratch>`: **370 of the programs in `tests/vetrac/compl/lang` round trip exactly, 0 fail, 2 are refused by name** (`atomic_128` and `atomic_128_misaligned`, which compl writes as its private kind 21 stream because FLOW cannot express wide atomics yet; v3 refuses them rather than carry a private stream).
- The operation coding is the Dynamic Indexing Table of the spec: shapes (opcode word plus operands in stream order with a kind each), per chunk the 254 most used shapes as one byte, an escape for the rest, bitsets and checkpoints, and a reader that needs only the three encodings (section R16). The reader of the reference is the O(1) algorithm of section 10, not a replay of the writer.
- **Measured size** (uncompressed, no codec): on mvc's own unit (1,106 functions, 107,252 operations) FLOW is 409,579 bytes and the five code tables are 398,684 bytes, **0.97 of FLOW**; the whole container is 620,992 bytes against 520,817 bytes of version 2 sections (**1.19**). The draft's model said 0.80 for the code; the difference is the item table and the shape offsets, and a 28 percent escape rate (30,028 of 107,252 operations are not among the 254 hottest shapes of their chunk). On a small module (7,177 operations) the code tables are 1.36 times FLOW and the container 1.9 times the sections. These are measurements of this layout, not of a tuned one; compression (zstd) is not applied.
- Decisions that follow from the numbers and belong to you: (1) whether to tune the layout before step E (smaller items, offsets derived instead of stored, a larger local table) or accept 0.97 for code and 1.19 overall; (2) the small-module overhead of section 9.
- Next: the Vetra port of the transcoder (`pbc/shared/container/transcode.vtra`), checked against these reference outputs byte for byte the way the container core was.

## 11. Progress, steps C to F wired (2026-12-13)

- **Layout tuned** (owner decision 1): no stored result and block bitsets, compact item table, shape offsets every 16th. Large module: container 0.95 of the v2 sections (was 1.19); the small-module floor (18 table records, 64 byte padding) is kept: it is the cost of the fixed slots of R1, and modules under about 10 KB are tests and firmware (owner decision 2: recommended, no change).
- **Transcoder in Vetra** (`pbc/shared/container/transcode.vtra`, both directions): 373 files, the bytes equal the Python reference and the sections read back identical (`tests/vdk/tools/vbf3/transcode_run.sh`).
- **Wired**: compl writes the container with `--container=unified` (`vbf_finish`, glue in `unified_glue.vtra`; the first stage has stand-ins in `unified_boot.vtra`); pbc reads it through `vbf_check`, which hands a major 3 file to the glue. Compiler and pbc rebuild themselves to a fixpoint with the new modules.
- **Differential acceptance** (`tests/vdk/tools/vbf3/differential.sh`): of the programs in `tests/vetrac/compl/lang`, 368 give byte-identical machine code from the v2 and the unified container; 2 (wide atomics) are refused by name; 143 are programs compl itself does not compile (the error tests).
- Not yet: recovery sections (DCVBF) as tables; mvc native writer (G); other tools (H); identity and seal over the tables (I); default switch and removal of v2 (K, L). Limit of the reference layout: one chunk per declaration table, so a module with more than about 2 MB in one table is refused.

## 12. Progress, the gaps of section 11 (2026-12-14)

- **Large modules**: every table is cut into chunks of at most 1 MiB at a row boundary (R4 keeps a chunk body under 2^24 bits). Tested with a 4096 byte limit on real files, written by the Vetra transcoder and by the reference with equal bytes, and read back. A single function of more than about 1 MiB of operation words still cannot be split (chunks of GOT hold whole functions) and is refused.
- **Recovery sections (DCVBF)** are carried as optional, non-core tables, one per section (kind word: sub domain 2, the section kind), until their content is described by tables of its own. They sit outside the core hash, so the module is built in three steps: the plain container (its core hash is the plain hash), the same with the recovery feature (its core hash keys the sections), then the container with the recovery tables. `pbc --dcv-verify` on a unified module recovers the source byte for byte and reports as the version 2 module does; the machine code is the same (`tests/vdk/tools/vbf3/recovery_differential.sh`: 5 programs).
- **Build from the seed**: `build_compl.sh` could not run in this environment (a quoted path and a `..` through a folder that does not exist under `.dmp`); fixed in the script (not in git). It then showed that my cleanup of mvc's "dead" helpers had broken the full pbc build (pbc shares them); the two mvc files are restored (docs/audit/not-done.md). The whole chain now builds and reaches its fixpoint.
- **mvc writes the container itself** (`mvc build --container=unified`, `mvc/output/container.vtra`): it fills the shared library through the transcoder from its own sections, so the file is the same as the reference makes of mvc's version 2 file (`tests/vdk/tools/vbf3/mvc_differential.sh`: pbc makes the same machine code from both, with and without the recovery manifest). The private kinds 21 to 24 are carried as core tables of their own (kind word: sub domain 2, the section kind, flags core and optional), their bytes verbatim; this also lets the 2 programs of compl with kind 21 through (370 of 370 round trip). A module that lacks declaration sections (mvc has none; two compl programs lack CNST and DATA) says so in the reserved field of its `GMT` row: bit k set means section k (2 to 6) is absent and is not written back. What is still a byte stream in one table, not yet rows: kinds 21 to 24 (the operation stream of mvc is not yet `GOT` rows), and the recovery sections.
- Not yet: identity and the seal over the hashes of major 3 (step I) and the default switch (step K). The recovery module of mvc is still the placeholder manifest it always was.
- **Identity and recovery tools over the hashes of major 3** (step I, as far as there is anything to change): the key-gated recovery (`dcv_load`, `--dcv-verify`, the report) takes the plain core hash from the leaf hashes of the tables (`container_unified_core_hash`), and `--dcv-strip` and `--dcv-rewrap` read and write the container of the major they were given (the identity hashes at 128 and 160). The stripped module is byte for byte the plain unified module, a rewrapped module recovers (`recovery_differential.sh`). The seal tool (`vetrac/seal`) keeps keys and encrypts files and never reads a container hash, so it has nothing to change.

## 13. Step K, the default switch (2026-12-14)

- **The full compiler, the pbc program and mvc write and read the container of major 3 only.** `--container=unified` is gone from compl and mvc (the container is no longer a choice); mvc's own writer of major 2 (`vbfw_leaf`, the table and hash code of `vbfw_container`) is deleted. A file of major 2 is refused by the full tools ("the container of major 2 is not read any more").
- **The seed-built first stage is the one place that keeps major 2.** It cannot carry the container library, so the code of major 2 (hashes, the header reader, the section writer, the recovery assembly) is moved out of `vir.vtra` and `dcvbf.vtra` into modules tagged `boot` (`pbc/shared/container/container_legacy.vtra`, `compl/bytecode/dcvbf_legacy.vtra`); the full build has refusing stand-ins with the same names in `unified_glue.vtra`, and `container_default_major` says 2 in the first stage and 3 in the full build. The chain is: seed to first stage (major 2) to the full compiler (major 3, built through the first stage's pbc) to itself; the fixpoint holds (stage3 equals stage4 for compl and pbc).
- **Acceptance** (compl and pbc built from the tree, mvc built by them): language suite `tests/vetrac/compl/run_tests.sh` 511 pass, 15 fail, and the same 15 fail with the build before the switch (traps exit 101, language features of other work); `tests/vdk/tools/vbf3/corpus.sh` every compilable program gives a container of major 3, equal when written twice, and pbc makes code from it; `transcode_tests.sh` 370 of 370 containers written by compl are byte for byte what the reference writes from their sections; `recovery.sh` 5 programs (recover, strip equals plain, rewrap recovers, same machine code); `mvc.sh` 4 containers (accepted by the reference, expected exit status, plain and recovery give the same code); `run.sh` library checks.
- **Retired**: the v2-against-v3 differential scripts (their acceptance was step J) are renamed `corpus.sh`, `recovery.sh`, `mvc.sh` and now check the one container directly.
- **Python checkers of compl that read the container of version 2 by hand** (`tests/vetrac/compl/*_check.py`, untracked files that are not part of this work) were not changed: they parse major 2 and need porting to read major 3. `tests/vetrac/vbf3/v2view.py` gives them the v2 sections of a major 3 file (`sections_of`, `parse_module`, `build_module`); a ported `verify_check` and `flow_check` and `core_check` passed with it (23, 24 and 26 checks) before I put the files back; the ones that write damaged sections need the damaged form to be expressible in tables (the transcoder refuses what the tables cannot hold, which counts as refused).
- Not done: native tables for the operation stream of mvc (kinds 21 to 24 still verbatim byte tables) and for the recovery sections (step L); mvc's recovery manifest is still the placeholder; the shared mvc helpers in pbc.

## 14. The edge and exception forms, and the checks over major 3 (2026-12-14)

- **Later edges carry their arguments with no count** (V10.03): the first edge to a block has the `A` bit and the count, a later edge to the same block repeats the arguments with neither. The reference (`flow.py`) and the Vetra transcoder (`transcode.vtra`) took a later edge to have none, so a module with block parameters (`--ssa`, hand written bodies) was misread; both now keep, per body, the number of arguments each block was given and read and write the later edges with them.
- **`tailcall` (05), `tailcall.ind` (0A), `invoke` (06) and `invoke.ind` (07)** had no template (tail calls) or no edges (invoke); a module with the exception feature could not be written. Templates now `XL`, `vtL`, `XLEE`, `vtLEE`.
- Both fixes are in the chain built from the tree; `transcode_tests.sh`: 370 of 370 containers written by compl are what the reference writes from their sections (the corpus has `try_catch` and other exception programs).
- **The checks over the sections of a container** (`tests/vetrac/vbf3/checks`: `flow_check`, `core_check`, `verify_check`, `data_check`, `agg_check`, `block_params_check`; copies of the untracked `tests/vetrac/compl` scripts, which are left as they were) read and rebuild major 3 through `v2view.py`. Results on the chain built from the tree: 24, 26, 23, 19 of 20, 43, 20 checks. `data_check` fails one check that also fails with the build before the switch: the module of `cls_virtual` is refused by `--verify-core --canonical` ("the type table holds an unused type"), a fault of the type table compl writes for that class, not of the container.
- Not done: the placeholder recovery manifest of mvc; native tables for mvc's operation stream and the recovery sections; moving mvc's shared helpers out of mvc's tree. The last needs the whole intermediate form of mvc (`middle`) split from its compiler: pbc's `native` back ends read it, and a pbc unit with only `common`, `platform` and `output/artifact` of mvc still has hundreds of unknown names.
- **Pass of 2026-12-14 (written, not built, not run).** The function section of mvc (kind 21) is carried as tables (kinds 21 and 25 to 30) and `DCVM`/`DCVW` as recovery tables (kinds 48, 49, 72), in `transcode.vtra`; ruling R18 of `docs/platform/vbf/37-v3-unified-container.md`. D6 settled earlier (R8). D5 carried out without the vector tests (the engine is deleted, its word helpers are in `vbf_words.vtra`). The shared mvc helpers are already in `pbc/lib`. Still open: a build and the differential tests, the reference writer `tests/vetrac/vbf3/transcode.py` for the new tables, `GOT` rows for mvc's operations.
