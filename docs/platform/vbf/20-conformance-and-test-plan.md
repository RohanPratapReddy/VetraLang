# VBF CONFORMANCE AND TEST PLAN

- **NOTE**: This file defines what it means for a VBF writer, reader, verifier and lowering to conform, and the test layers that establish it: round-trip identity, parser fuzzing, differential lowering, determinism, size regression and negative tests. **Nothing is implemented**; the plan reuses the layer structure and the reject-corpus practice of the VVM set ([`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md), [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 13) and of the compiler testing layers in [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md). Pass criteria are exact (byte equality, exit status, payload text), never statistical, except the explicitly labelled size gates.
- **NOTE (rules)**: tests that need native code for a foreign target run only where that target exists; they **SKIP** (not fail) elsewhere, and the number of skipped tests is reported.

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
| W | **writer** conforms: produces canonical modules | layers `canon`, `roundtrip`, `determinism`, `golden` |
| R | **reader/verifier** conforms: accepts every valid module of its major and rejects every invalid one with the specified rule id | layers `negative`, `fuzz`, `golden`, `limits` |
| L | **lowering** conforms to a target: produces behaviour-identical code | layers `differential`, `determinism` |
| T | **tooling** conforms: `dis`/`asm`/`canon`/`strip`/`link`/`diff` obey their contracts | layers `roundtrip`, `tools` |

A set of results is reported per level and per target; "VBF-conformant" without a level is meaningless.

# 2. Test Layers

| Layer | What it checks | Inputs | Oracle |
| :--- | :--- | :--- | :--- |
| `golden` | exact bytes and hashes of reference modules | the worked example ([`18-worked-example.md`](18-worked-example.md)) and a growing set of modules | stored bytes and hashes, independently recomputed with `sha256sum` |
| `canon` | `canon(canon(x)) == canon(x)`; writers agree | modules from two independent writers (the compiler and the assembler) | byte equality |
| `roundtrip` | VIR to VBF to VIR identity; `.vbfs` round trip | VIR from the compiler test corpus | structural equality of VIR; byte equality of text and binary |
| `tools` | `strip` keeps `core_hash`; `link` associativity and idempotence; `diff` levels | generated modules | stated properties |
| `negative` | every verifier rule rejects its violation with the right payload | the reject corpus (Section 5) | exact payload line |
| `limits` | every limit enforced before allocation | generated oversize inputs | rejection plus a memory bound |
| `fuzz` | no crash, hang or over-allocation on any input | mutation and generation (Section 4) | sanitizer-clean, bounded time and memory |
| `differential` | behaviour equality across back ends and the VM | programs with known results | equal outputs, traps and exit statuses |
| `determinism` | bit-identical output across hosts, threads, runs | the corpus | byte equality |
| `size` | size regression and design-target tracking | the size corpus | stored baselines ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)) |

# 3. Round-Trip and Identity Tests

| Test | Statement |
| :--- | :--- |
| VIR round trip | for every MIR-level VIR module `v` of the compiler corpus that conforms to the VBF profile: `read(write(v))` is structurally equal to `v` (ignoring names erased by design, which are compared through the debug sections when present); this is the **identity test** of the conversion table ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 6) |
| profile rejection | VIR that is **not** in the profile (contains LIR data, an unresolved `sizeof`, a profile-dependent flag) is rejected by the writer with a diagnostic, never written approximately |
| canonical fixed point | `canon(m) == m` for writer output; `canon` of a shuffled-but-equal module equals the writer's output |
| text round trip | `asm(dis(m)) == m` for canonical `m`; `dis(asm(t)) == t` for printer output |
| strip | `core_hash(strip(m)) == core_hash(m)`; `full_hash` differs when debug was present |
| hash recomputation | `vbf hash` equals independent `sha256sum` computations of the leaf, core and full inputs |
| link | `link(link(a, b), c)` equals `link(a, b, c)` without weak conflicts; `link(a)` equals `a` for canonical `a` |
| name alphabet | every name of the corpus encodes and decodes to itself; the test vectors of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3.9 pass in both directions |

# 4. Fuzzing

| Target | Strategy | Properties |
| :--- | :--- | :--- |
| container parser (header, table, `ULEB`/`SLEB`) | byte mutation of valid modules; header-field sweeps; boundary values (`0`, `1`, maxima, maxima plus one) for every size and count | never crashes; never allocates more than the limit; always returns a rule id |
| name pool decoder | random 6-bit streams; padding and delimiter mutations | rejects non-canonical pools; decoding then encoding equals the input for accepted pools |
| type table | random graphs including cycles and by-value recursion | rejects by-value cycles; accepts pointer cycles; depth bound enforced |
| body parser and verifier | grammar-based generation of well-typed random functions plus mutations of operands, block indices, distances | no crash; dominance and type checks agree with a slow reference implementation |
| decompression | zstd frames with lying sizes, ratio bombs, truncated frames | bounded output; rejection of ratio above 1024 |
| `.vbfs` parser | random text; mutation of printer output | diagnostics with line and column; no crash |
| whole pipeline | mutate a **sealed** container's inner VBF through a test key | verification fails closed |

Fuzzing runs under address and undefined-behaviour sanitizers (the verifier is written in Vetra and is checked with `vetra fuzz`, [`../vdk/8-test-benchmark-and-fuzz-tools.md`](../vdk/8-test-benchmark-and-fuzz-tools.md)); corpora of crashes and rejects are stored by hash and become permanent `negative` tests. A fuzz run is a **gate** only in its smoke form (fixed iterations and seed); long runs are advisory.

# 5. Negative Tests

One test per rule id of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4 and per row marked "canonical" in files 3 to 9. A test is a starting module (usually the worked example), a `patch` command (or `.vbfs` edit with `--no-verify`) and the expected payload line.

| Group | Examples |
| :--- | :--- |
| container | bad magic; `major` 2; non-zero reserved byte; unknown required feature; section order swapped; payload gap; payload overlap; `file_size` off by one; leaf hash flip; `core_hash` flip; `full_hash` flip; compression bits set without `ZSTD`; ratio 1025 |
| features | use of `vec` without `VECTOR`; `invoke` without `EH`; `SPEC` set with no assumption |
| names | leading digit; symbol outside the alphabet; 256-symbol name; unsorted names; duplicate names; unused name (canonical); non-zero padding; extra padding byte |
| types | by-value cycle; pointer to forward type (valid); tier 6; `int` width 0; `fn` with `void` parameter; duplicate types (canonical) |
| declarations | export index out of range; unsorted exports; two exports of one path; `FUNC` type not a function; body count mismatch; `PURE` function with a store |
| bodies | block 0 with parameters; block without terminator; terminator in the middle; edge to missing block; argument count mismatch; argument type mismatch; unreachable block; operand distance 0; operand distance beyond `cur`; use not dominated by definition; `add.wrap` of `i32` and `i64`; `icmp` result used as `i32`; `ret` type mismatch; `release` load; `gep.field` index out of range; `trap` reason 12; `switch` cases unsorted; `PAD` reached by a normal edge |
| limits | 2^22 + 1 instructions; 65536 edge arguments; 65 sections; name pool count larger than the section |

Expected payloads are compared exactly (the VVM practice). Each negative test also asserts the **exit status** of `vetra vbf verify` (1) and the registry name.

# 6. Differential Lowering

| Comparison | Method |
| :--- | :--- |
| native back end versus VM lowering | programs in the integer subset: lower to the native target and to `.vmar`; run both; compare standard output, exit status and trap reasons; the existing `differential` layers of the interpreter and bootstrap compilers are the model ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 9) |
| back end versus back end | the same module lowered for x86-64 and AArch64 run on their hosts (or under emulation where licensed); results equal bit for bit, including floating-point results for IEEE-defined operations |
| VBF path versus source path | the program compiled from source to native directly versus source to VBF to native: outputs equal |
| optimization levels | a module written at `-O0` and `-O2` lowers to behaviour-identical code |
| specialization | a module lowered for each allowed target class; a refused class is refused with `ERR_COMP_UNSUPPORTED_TARGET`, never lowered |
| legalization | operations at widths and lanes the target lacks (wide integers, `f16`, `svec`, unaligned vector lengths) compared to a scalar reference interpreter of VBF |
| traps | division by zero, `INT_MIN / -1`, shift range, `.ovf` overflow, out-of-range `fptosi`: same trap reason on every target |
| memory order | litmus tests for the atomic orders (store buffering, message passing, IRIW) on targets with the hardware; SKIP otherwise |

A **reference interpreter** of VBF (a slow, obviously-correct evaluator of the verified module) is part of the test infrastructure; it is not a product component.

# 7. Determinism Tests

| Test | Method |
| :--- | :--- |
| producer determinism | compile the corpus twice, on two hosts, with different thread counts: identical VBF bytes |
| path independence | compile from two different absolute build directories with `--remap-path-prefix`: identical bytes |
| time independence | compile with different system clocks and `SOURCE_DATE_EPOCH` values: identical bytes |
| lowering determinism | lower twice with different thread interleavings: identical objects and executables; `--verify-reproducible` |
| cross-host lowering | lower the same module for one target on two host OSes: identical bytes |
| compression | compress with the pinned encoder: identical stored bytes; with another encoder: identical hashes |
| hash agreement | three independent implementations of leaf, core and full hash agree on the corpus |
| bootstrap | the compiler's `Stage 2 == Stage 3` check extended to VBF output: Stage 2 and Stage 3 emit identical VBF for the same source |

# 8. Size Regression

Per module of the size corpus a stored baseline (`S_vbf`, per-section bytes, name pool bytes, instruction count). Gates: a change that increases `S_vbf` of any module by more than 2 percent, or the corpus total by more than 1 percent, fails unless the change updates the baseline with a recorded reason. The design targets of [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 7 are tracked in reports, not gates, until measured. The worked example's sizes (297 bytes file, 89 bytes core payload) are part of the `golden` layer and fail on any unexplained change.

# 9. Test Vectors and Golden Files

| Vector | Where defined |
| :--- | :--- |
| `ULEB`/`SLEB` examples | [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 4.1 |
| 6-bit name pool vectors | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3.9 |
| full module with all hashes | [`18-worked-example.md`](18-worked-example.md) |
| `.vbfs` golden | [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) and the worked example |
| opcode table check | the table of [`6-operation-set.md`](6-operation-set.md) is checked mechanically against the implementation's opcode table (the VVM `tables` layer practice: byte and mnemonic pairs equal) |

# 10. Gates and Reporting

| Gate | Condition |
| :--- | :--- |
| merge | `golden`, `canon`, `roundtrip`, `negative`, smoke `fuzz`, `determinism` on the build host |
| release | all layers, `differential` on every target with hardware or an approved emulator, size baselines |
| report | per level and target: pass, fail, skip counts; the corpus commit; the build ids of writer, verifier, lowering |

# 11. Cross-Links

[`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`18-worked-example.md`](18-worked-example.md) · [`21-security-considerations.md`](21-security-considerations.md) · [`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md) · [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)
