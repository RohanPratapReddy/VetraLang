# VBF CONFORMANCE AND TEST PLAN

- **NOTE**: This file defines what it means for a VBF writer, reader, verifier and lowering to conform, and the test layers that establish it: round-trip identity, parser fuzzing, differential lowering, determinism, size regression and negative tests. **Nothing is implemented**; the plan reuses the layer structure and the reject-corpus practice of the VVM set ([`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md), [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 13) and of the compiler testing layers in [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md). Pass criteria are exact (byte equality, exit status, payload text), never statistical, except the explicitly labelled size gates. Status: **DESIGN** (version 2.0).
- **NOTE (rules)**: tests that need native code for a foreign target run only where that target exists; they **SKIP** (not fail) elsewhere, and the number of skipped tests is reported.
- **NOTE (labels)**: a size number labelled ESTIMATE comes from a private re-encoding of the real v1 `convert.vtra` module with the v2 rules (format contract of round 4, `.dmp/.oth/round4/vbf-v2-format-contract.md`, Sections 3.6 and 12.3) and was a target for the encoder prototype; the prototype has run (results file `.dmp/.oth/round4/v2/results.md`) and its numbers replace the ESTIMATE rows: MEASURED means produced by the prototype toolchain on the real module; COMPUTED means produced by a script that implements the contract (the `demo_sum` bytes and hashes, the VLZ vectors). The size rows of Section 8 are exact baselines now.

## Table of Contents

1. [Conformance Levels](#1-conformance-levels)
2. [Test Layers](#2-test-layers)
3. [Round-Trip and Identity Tests](#3-round-trip-and-identity-tests)
4. [Fuzzing](#4-fuzzing)
5. [Negative Tests](#5-negative-tests)
6. [Differential Lowering](#6-differential-lowering)
7. [Determinism Tests](#7-determinism-tests)
8. [Size Regression](#8-size-regression)
9. [Test Vectors and Golden Files](#9-test-vectors-and-golden-files)
10. [Gates and Reporting](#10-gates-and-reporting)
11. [Cross-Links](#11-cross-links)

---

# 1. Conformance Levels

| Level | Meaning | Required tests |
| :-: | :--- | :--- |
| W | **writer** conforms: produces canonical modules | layers `canon`, `roundtrip`, `determinism`, `golden`, `uid` |
| R | **reader/verifier** conforms: accepts every valid module of its major and rejects every invalid one with the specified rule id | layers `negative`, `fuzz`, `golden`, `limits`, `vlz` |
| L | **lowering** conforms to a target: produces behaviour-identical code | layers `differential`, `determinism` |
| T | **tooling** conforms: `dis`/`asm`/`canon`/`strip`/`link`/`diff` obey their contracts | layers `roundtrip`, `tools` |

A set of results is reported per level and per target; "VBF-conformant" without a level is meaningless. A v2 reader additionally refuses every module of major 1 and a v1 reader refuses major 2 (rule `V1.03`).

# 2. Test Layers

| Layer | What it checks | Inputs | Oracle |
| :--- | :--- | :--- | :--- |
| `golden` | exact bytes and hashes of reference modules | the worked example ([`18-worked-example.md`](18-worked-example.md): the 156-byte `demo_sum` v2) and a growing set of modules | stored bytes and hashes, independently recomputed with `sha256sum` |
| `canon` | `canon(canon(x)) == canon(x)`; writers agree; every compact, immediate and fused form is used where required | modules from two independent writers (the compiler and the assembler) | byte equality |
| `roundtrip` | VIR to VBF to VIR identity; `.vbfs` round trip | VIR from the compiler test corpus | structural equality of VIR; byte equality of text and binary |
| `uid` | the stored entity numbering equals the canonical traversal (imports first, roots, discovery) | the corpus, plus shuffled-declaration variants of each module | byte equality; rule `V4.07` |
| `forms` | each compact, immediate and fused operation equals its expansion into general operations | generated functions | the reference interpreter (equal results and traps) |
| `tools` | `strip` keeps `core_hash`; `link` associativity and idempotence; `diff` levels | generated modules | stated properties |
| `negative` | every verifier rule rejects its violation with the right payload | the reject corpus (Section 5) | exact payload line |
| `limits` | every limit enforced before allocation | generated oversize inputs | rejection plus a memory bound |
| `fuzz` | no crash, hang or over-allocation on any input | mutation and generation (Section 4) | sanitizer-clean, bounded time and memory |
| `vlz` | the VLZ decoder reproduces every vector; the reference encoder reproduces every stream byte for byte | the vector table of Section 9 and generated data | byte equality |
| `word64` / `uvcf` | Unified 64-bit word framing (`[Classifier:8 \| Header:24 \| Payload:32]`) and UVCF bulk storage (`Domain 26` subtype `3` `N=64`, `compressed=1` `1024×` cap) | 64-bit word streams, `CNST`/`DATA`/tensor/`INOD`/`ELNK` arrays, `0x00–0xFF` classifier bands | byte equality and verifier acceptance/rejection |
| `adv-math-calc` | analytical signature capture (`SEMH`/`GRAD`/`VFIDX`) and direct DAG construction across `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly` | modules across `calculus/`, `transforms/`, `discrete/`, `math/` | semantic hash equality and `GRAD` verification |
| `differential` | behaviour equality across back ends and the VM | programs with known results | equal outputs, traps and exit statuses |
| `determinism` | bit-identical output across hosts, threads, runs | the corpus | byte equality |
| `size` | size regression and design-target tracking | the size corpus | stored baselines ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)) |

# 3. Round-Trip and Identity Tests

| Test | Statement |
| :--- | :--- |
| VIR round trip | for every MIR-level VIR module `v` of the compiler corpus that conforms to the VBF profile: `read(write(v))` is structurally equal to `v` (ignoring everything erased by design: names, struct names, loop-head hints, cold flags, the module name; the erased facts are compared through the DCVBF recovery sections when present); this is the **identity test** of the conversion table ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 6) |
| profile rejection | VIR that is **not** in the profile (contains LIR data, an unresolved `sizeof`, a profile-dependent flag) is rejected by the writer with a diagnostic, never written approximately |
| canonical fixed point | `canon(m) == m` for writer output; `canon` of a shuffled-but-equal module equals the writer's output |
| derived block parameters | for every function of the corpus, the parameters derived from the first incoming edges equal the parameters of the VIR block; a writer given VIR with a parameter whose incoming values are all equal writes no such parameter (`V10.09`) |
| parameter order | a block with several parameters orders them by the ascending key vector of its first edge; shuffled VIR gives the same bytes |
| edge encoding | for every terminator form, decode(encode(edges)) equals the edges: backward and forward targets, the first edge with and without arguments, a later edge with `A = 0`, two edges of one `brcmp` to the same block; the byte examples of [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 6.1 (`06`, `01 02`, `04`) are test vectors |
| compact forms | the canonical rules of [`6-operation-set.md`](6-operation-set.md) Section 9.4 are applied exactly: `load` with the pointee type and `m == 0x0F` is written `load.n`; an `icmp` feeding the `brif` that ends its block is written `brcmp`; a single-use constant operand is written in the immediate form; `sub.wrap` from 0 is `neg.wrap`; a standalone `i32` constant is `iconst.32` |
| uid assignment | the stored order of entity rows equals the traversal of Section 2.3 of the format contract: for `convert.vtra` (MEASURED by the prototype) the 19 exports are uids `0 .. 18` in source order and the helpers `clib_strto_scan`, `clib_tdiv`, `clib_digit_value` are 19, 20, 21; a producer that created entities in another order writes the same bytes |
| import identity | the `IMPI` identity of an imported module equals the `core_hash` of that module; rebuilding the dependency changes the identity and the importer fails to resolve it (`ERR_COMP_LINK_UNDEFINED_SYMBOL`) |
| text round trip | `asm(dis(m)) == m` for canonical `m`; `dis(asm(t)) == t` for printer output; the SDO form `(sources) -> dest : op` parses and prints back identically, and a destination that disagrees with the `dest_class` of the mnemonic is rejected |
| strip | `core_hash(strip(m)) == core_hash(m)`; `full_hash` differs when debug was present; a module has no `DBGN` to strip |
| hash recomputation | `vbf hash` equals independent `sha256sum` computations of the leaf, core and full inputs; the core hash covers the `IMPI` leaf (the import closure) |
| link | `link(link(a, b), c)` equals `link(a, b, c)` without weak conflicts; `link(a)` equals `a` for canonical `a`; linking renumbers uids and drops the resolved `IMPI` entries |
| VLZ | `decode(encode(x)) == x` for every input of the corpus and for random data; the reference encoder output is identical across implementations (Section 9) |

# 4. Fuzzing

| Target | Strategy | Properties |
| :--- | :--- | :--- |
| container parser (header, variable section table, `ULEB`/`SLEB`) | byte mutation of valid modules; header-field sweeps; boundary values (`0`, `1`, maxima, maxima plus one) for every size and count; table arithmetic off by one | never crashes; never allocates more than the limit; always returns a rule id |
| `IMPI` and `ENTY` parsers | random identities and ordinal deltas; counts that disagree with `sum(nused)`; entity kinds 3 to 7 and 11 to 15; `ext` words illegal for the kind; uids above `2^32 - 1` without `UID64` | rejects with `V4.nn` or `V7.nn`; bounded allocation before the counts are validated |
| type table | random graphs including cycles and by-value recursion | rejects by-value cycles; accepts pointer cycles; depth bound enforced |
| flow table parser and verifier | grammar-based generation of well-typed random functions plus mutations of operands, edge bytes (the `A` bit, the zigzag offsets, `nargs`), distances; blocks without an earlier first edge | no crash; dominance and type checks agree with a slow reference implementation; every violation of the first-edge rule is found |
| compact and fused forms | random operand types and pointees against every compact opcode | `V12.11` to `V12.18` and `V9.03` fire exactly when the typing rule is broken |
| decompression | zstd frames with lying sizes, VLZ streams with a distance beyond the history, a match beyond `raw_len`, more than 5 virtual bytes, `props` outside the accepted set, unknown `dict_id`, ratio bombs, truncated streams, a trailing `0x00` byte; UVCF `compressed=1` segments (`[codec:16][raw_length:64][frame]`) with `raw_length` exceeding the `1024×` cap or disagreeing with the frame | bounded output; rejection with `V1.10` or `V1.13`; ratio above 1024 rejected before allocation |
| `word64` & privilege boundary | reserved classifiers `0x05–0x1F`, malformed `0x00` 56-bit `err.vrg` bands, unmediated `0x80->0x01` Ring-3-to-Ring-0 Fast-Ctrl chaining | rejected fail-closed by verifier; no privilege escalation |
| `.vbfs` parser | random text; mutation of printer output | diagnostics with line and column; no crash |
| whole pipeline | mutate a **sealed** container's inner VBF through a test key | verification fails closed |

Fuzzing runs under address and undefined-behaviour sanitizers (the verifier is written in Vetra and is checked with `vetra fuzz`, [`../vdk/8-test-benchmark-and-fuzz-tools.md`](../vdk/8-test-benchmark-and-fuzz-tools.md)); corpora of crashes and rejects are stored by hash and become permanent `negative` tests. A fuzz run is a **gate** only in its smoke form (fixed iterations and seed); long runs are advisory.

# 5. Negative Tests

One test per rule id of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4 (including every new and changed v2 rule) and per row marked "canonical" in files 3 to 9. A test is a starting module (usually the worked example), a `patch` command (or `.vbfs` edit with `--no-verify`) and the expected payload line.

| Group | Examples |
| :--- | :--- |
| container | bad magic; `major` 1 and `major` 3; `header_size` 112 (`V1.04`); non-zero reserved `u16`; unknown required feature; section order swapped; kind 33 present; kind 9 present; a section with `raw_size` 0; table arithmetic off by one (`V1.14`); `file_size` off by one; leaf hash flip; `core_hash` flip; `full_hash` flip; compression bits set without `ZSTD` or `VLZ`; compression method 3; ratio 1025 |
| VLZ stream (`V1.13`) | `props` 0xFF; unknown `dict_id` 3; `raw_len` different from `raw_size`; a distance beyond the history; a match beyond `raw_len`; six virtual bytes read; ratio 1025; a stored stream ending in `0x00`; a `dict_id` other than 0 in a plain VBF section |
| features | use of `vec` without `VECTOR`; `invoke` without `EH`; `SPEC` set with no assumption; `stmac.step` or a `GRPH` section without `GRAPH`; a VLZ section without `VLZ`; `UID64` set with fewer than `2^32` enumerated things; a uid above `0xFFFFFFFF` without `UID64` |
| identity (`V4.01` to `V4.07`) | `IMPI` unsorted; two entries with one identity; `nused` 0 without `DEP_ONLY`; `DEP_ONLY` with `nused` 1; ordinals unsorted; a `NATIVE` identity of 8 bytes; an imported entity whose kind or type differs from the export (`V4.05`, load time); an import never referenced; a referenced import missing from `IMPI`; entity rows in discovery order that differs from the canonical traversal |
| types | by-value cycle; pointer to forward type (valid); tier 6; `int` width 0; `fn` with `void` parameter; float kind 6; struct with a name path (v1 form); duplicate types (canonical); types not in traversal order (canonical) |
| declarations (`V7.01` to `V7.10`) | row count differs from `sum(nused)` plus locals; import row of kind 0; local row of kind 8; kinds 3 and 11; `ext` on a `VARSET`; `EXT` with `ext` 0; `KEEP` on an exported row; roots not the first local uids; `EXPT` runs not maximal (also `V2-05`); an exported import; `META.entry` naming a global; `LIBRARY` flag with an entry; body count differs from `FUNC` rows; a `GRPH` node whose `prev` and `next` disagree, a pipeline with an edge, state machine events unsorted |
| target | an unknown arch registry number; variant sets unsorted by `(kind, set uid)`; an `impl` of the wrong type; a set without alternatives |
| opcode | opcode `17` (`iaddr`) and `C2` (`call.imp`); `FC`; `FF`; an immediate outside the signed range of the operand type (`V9.03`); `ret.void` in a non-void function; `ret.i` in a function returning `ptr` (`V9.04`); reserved 64-bit word classifiers `0x05–0x1F`; unmediated `0x80->0x01` IRQ chaining |
| bodies | block 0 the target of an edge; block without terminator; terminator in the middle; body not ending after a terminator; edge to a missing block; a later edge with a different argument count; later edge with the `A` bit set (`V10.10`); `A` clear on a first edge with arguments; block with no earlier incoming edge (`V10.08`); a parameter whose incoming values are all equal, a dead parameter, parameters out of key-vector order, congruent parameters (`V10.09`); unreachable block; operand distance 0; operand distance beyond `cur`; use not dominated by definition; `add.wrap` of `i32` and `i64`; `icmp` result used as `i32`; `ret` type mismatch; `release` load; `gep.field` index out of range; `trap` reason 12; `switch` cases unsorted; a pad block reached by a normal edge; layout not in reverse postorder (canonical, `V10.11`) |
| compact forms (`V12.11` to `V12.18`) | `load.n` of an untyped pointer; `store.n` with a value type different from the pointee; `store.i` through a pointer to `f32`; `gep.field.p` on a pointer to `i32`, field index out of range; `bounds` with signed operands or two types; `trap.if` on an `i32`; `extract` on an `i32`, `insert` index out of range; `iconst` value 128 of type `i8`; `ptrcast` changing the tier; `zext` from `i32` to `intptr` (valid) |
| canonical rows (`V2-01` to `V2-07`) | a dead pure instruction; `iconst` of an `i32` instead of `iconst.32`; `load` where `load.n` is required; `add.wrap` with a single-use constant second operand; `icmp` plus `brif` unfused; `sub.wrap` from a constant 0; non-maximal `EXPT` runs; unsorted `IMPI.used`; a section compressed with VLZ that does not shrink |
| limits | 2^22 + 1 instructions; 65536 edge arguments; 65 sections; `IMPI` with `2^16 + 1` entries; `ENTY` count 2^22 + 1; a count larger than the section |

Expected payloads are compared exactly (the VVM practice). Each negative test also asserts the **exit status** of `vetra vbf verify` (1) and the registry name; `fn=` in the payload is the **function uid**.

# 6. Differential Lowering

| Comparison | Method |
| :--- | :--- |
| native back end versus VM lowering | programs in the integer subset: lower to the native target and to `.vmar`; run both; compare standard output, exit status and trap reasons; the existing `differential` layers of the interpreter and bootstrap compilers are the model ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 9) |
| back end versus back end | the same module lowered for x86-64 and AArch64 run on their hosts (or under emulation where licensed); results equal bit for bit, including floating-point results for IEEE-defined operations |
| VBF path versus source path | the program compiled from source to native directly versus source to VBF to native: outputs equal |
| optimization levels | a module written at `-O0` and `-O2` lowers to behaviour-identical code |
| compact and fused forms | every compact, immediate and fused operation lowered natively equals the same program written with the general operations: `brcmp` versus `icmp` plus `brif`, `add.i` versus `iconst` plus `add.wrap`, `load.n` versus `load` with the explicit type, `store.i` versus `iconst` plus `store`, `bounds` versus a compare, a branch to a trap block and the trap, `trap.if`, `gep.elem.ps` versus `sext` plus `gep.elem` |
| floor division | `sdiv.fl` and `srem.fl` against a reference for all sign combinations and the minimum value; `sdiv.fl` of the minimum by `-1` traps `overflow`; divisor 0 traps `div0` |
| `intptr` conversions and indices | `zext`, `sext`, `trunc` between `iN` and `intptr` and `gep.elem.ps` and `gep.elem.pu` with negative and large indices, on a 32-bit and a 64-bit target: sign and zero extension to the target pointer width |
| aggregates | `extract` and `insert` on struct and array values; aggregate `load` and `store`; the scalarized string contract (pointer and length) |
| specialization | a module lowered for each allowed target class; a refused class is refused with `ERR_COMP_UNSUPPORTED_TARGET`, never lowered |
| legalization | operations at widths and lanes the target lacks (wide integers, `f16`, `svec`, unaligned vector lengths) compared to a scalar reference interpreter of VBF |
| traps | division by zero, `INT_MIN / -1`, shift range, `.ovf` overflow, out-of-range `fptosi`, `bounds`, `trap.if`: same trap reason on every target |
| memory order | litmus tests for the atomic orders (store buffering, message passing, IRIW) on targets with the hardware; SKIP otherwise |

A **reference interpreter** of VBF (a slow, obviously-correct evaluator of the verified module) is part of the test infrastructure; it is not a product component.

# 7. Determinism Tests

| Test | Method |
| :--- | :--- |
| producer determinism | compile the corpus twice, on two hosts, with different thread counts: identical VBF bytes |
| declaration-order independence | compile source files whose declarations are reordered (without changing the export and entry order): identical entity numbering outside the root block and identical bytes where the module is logically equal; a change of the root order changes the bytes only inside the root block (**PENDING CONVENTION (R14-VBF2-01)**) |
| path independence | compile from two different absolute build directories with `--remap-path-prefix`: identical bytes (a module contains no path) |
| time independence | compile with different system clocks and `SOURCE_DATE_EPOCH` values: identical bytes |
| name independence | rename every identifier of a source program consistently: identical VBF bytes (a module contains no names) |
| lowering determinism | lower twice with different thread interleavings: identical objects and executables; `--verify-reproducible` |
| cross-host lowering | lower the same module for one target on two host OSes: identical bytes |
| compression | compress with the **reference encoder** (normative greedy VLZ): identical stored bytes on every implementation; with another encoder: identical hashes, different stored bytes (the hashes cover the raw payload) |
| hash agreement | three independent implementations of leaf, core and full hash agree on the corpus |
| bootstrap | the compiler's `Stage 2 == Stage 3` check extended to VBF output: Stage 2 and Stage 3 emit identical VBF for the same source |

# 8. Size Regression

Per module of the size corpus a stored baseline (`S_vbf`, per-section bytes, instruction count, block count). Gates: a change that increases `S_vbf` of any module by more than 2 percent, or the corpus total by more than 1 percent, fails unless the change updates the baseline with a recorded reason. The design targets of [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 7 are tracked in reports, not gates, until measured. The worked example's sizes (156 bytes file, 25 bytes `FLOW`; COMPUTED) are part of the `golden` layer and fail on any unexplained change.

The prototype checklist for `convert.vtra` (every row below was **reproduced by the prototype toolchain** `tools_v2`, results file `.dmp/.oth/round4/v2/results.md`: the value is MEASURED, not an estimate any more, and is the baseline of the `size` layer; the two VLZ rows were corrected by the prototype, see the note under the table):

| Quantity | Baseline (MEASURED by the prototype) | Tolerance |
| :--- | :--- | :--- |
| uids | 19 exports at `0 .. 18` in source order, then discovered `clib_strto_scan` 19, `clib_tdiv` 20, `clib_digit_value` 21; no import row | exact |
| `META` | `00 00 00 41 00 01 00` (7 B) | exact |
| `IMPI` | one `DEP_ONLY` entry (35 B; the identity is a stand-in until `status.vtra` has a v2 module: **PENDING CONVENTION (R14-VBF2-04)**) | exact apart from the identity |
| `TYPS` | 23 entries, 112 B | exact |
| `ENTY` | 22 rows of 2 bytes plus the count, 45 B | exact |
| `EXPT` | `01 00 13` (3 B) | exact |
| `FLOW` | 1408 B; 399 instructions; 129 blocks; 22 `body_size` prefixes | within 3 percent |
| counts after fusion | `brcmp` 64 (53 immediate), `store.i` 42, `ret.i` 15, `bounds` 15, immediate arithmetic 20, `iconst` remaining about 11 | within 2 per kind |
| header and table | 96 + 19 B | exact |
| file, no compression | 1725 B (v1: 3649 B) | within 3 percent |
| `FLOW` with VLZ (`props 0x00`) | **808 B** stored (table entry `0A 04 A8 06 80 0B`; the first estimate of 684 B was not reproduced) | exact |
| file, `FLOW` compressed | **1127 B** (about -69 percent against the v1 file of 3649 B; the first estimate of 1003 B was not reproduced) | exact |
| `core_hash` of the uncompressed file | `6ca76ac17dbf4e23c5404ceac0809be5a264077d574a5d4a04e40ff7872183a2` (the compressed variant has another one, because the feature bit `VLZ` is part of `required_features`) | exact |

The prototype corrected the two VLZ rows because the private `FLOW` behind the first estimate had other byte content than the real lowering (same length 1408); the comparators agree with the correction (real `FLOW` bytes: `zlib -9` 812, `xz` raw 782). The prototype also ran the semantic layer on its output: 35,757 interpreter checks against the C-semantics model and the 307 generated cases of the x86 differential, 0 mismatches, 51 negative modules rejected by the expected rule id, 77 proofs, 0 failures.

Ablation protocol (regression of the individual rules, MEASURED, cumulative, `FLOW` bytes): v1 `BODY` 3002; no block header, derived parameters, edge repacking 2366; `iconst.<w>` 2210; `load.n`, `store.n`, `gep.field.p` 2020; `gep.elem.p*` 1958; `bounds` 1886; dead code removed 1874; `brcmp` register 1733; `brcmp` immediate 1626; immediate arithmetic and `neg` 1572; `store.i`, `ret.i` 1458; `sdiv.fl`, `srem.fl` 1408. A change that disables one rule must show the delta of its row; the table is the baseline of the `size` layer ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 6).

# 9. Test Vectors and Golden Files

| Vector | Where defined |
| :--- | :--- |
| `ULEB`/`SLEB` examples | [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 4.1 |
| entity row, `EXPT` run, `IMPI` examples | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| edge byte examples (`06`, `01 02`, `04`) | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 6.1 |
| full module with all hashes (`demo_sum`, 156 bytes) | [`18-worked-example.md`](18-worked-example.md) |
| `.vbfs` golden | [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) Section 6 and the worked example |
| VLZ vectors | the table below; the full table is in [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) |
| opcode table check | the table of [`6-operation-set.md`](6-operation-set.md) Section 16 (223 assigned operations, every other byte reserved) is checked mechanically against the implementation's opcode table (the VVM `tables` layer practice: byte, mnemonic, template and `dest_class` equal); the fused-branch opcodes are checked by the formula `E8 + (icmp opcode - 0x58)` and `F2 + (icmp opcode - 0x58)` |
| dictionary 1 | the SHA-256 of the frozen byte string (8780 bytes) is verified by the decoder; the generator output on the frozen snapshot must equal it (DCVBF; [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md)) |

VLZ vectors (COMPUTED with the private reference implementation, decoded back; `props 0x03`, `dict_id 0` unless stated):

| Input | Raw | Stream (hex) | Bytes |
| :--- | -: | :--- | -: |
| empty | 0 | `03 00 00` | 3 |
| `a` | 1 | `03 00 01 30 80` | 5 |
| `aaaa` | 4 | `03 00 04 30 e9 80` | 6 |
| `abcabcabc` | 9 | `03 00 09 30 99 4d da 66` | 8 |
| `FLOW` of `demo_sum` (25 bytes, `props 0x00`) | 25 | `00 00 19 0c 07 44 23 fd b1 d5 7a 58 6a b6 59 06 9d ff fa c9 96 0f 38 27 a6 20` | 26 (larger than the raw 25 bytes, so the section stays uncompressed) |

The decoder test reproduces the table; the reference-encoder test produces the same bytes from the inputs.

# 10. Gates and Reporting

| Gate | Condition |
| :--- | :--- |
| merge | `golden`, `canon`, `uid`, `roundtrip`, `negative`, `vlz`, smoke `fuzz`, `determinism` on the build host |
| release | all layers, `differential` on every target with hardware or an approved emulator, size baselines |
| report | per level and target: pass, fail, skip counts; the corpus commit; the build ids of writer, verifier, lowering |

# 11. Cross-Links

[`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`18-worked-example.md`](18-worked-example.md) · [`21-security-considerations.md`](21-security-considerations.md) · [`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md) · [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)
