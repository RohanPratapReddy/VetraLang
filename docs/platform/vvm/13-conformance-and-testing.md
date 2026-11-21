# VVM CONFORMANCE & TESTING

- **NOTE**: This file defines what it means for an implementation to *be* a VVM (conformance), the test layers that exist for the implemented machine, the layers designed for the tiers, the differential strategy against native code, the performance gates and the certification model (the analogue of the Java TCK). Sources: `docs/.vetra/platform/vvm/interpreter/README.md` and `spec/*.md` (implemented), the plan for the interpreter, JIT, debugger and testing ([`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 26.5, [`../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)).
- **NOTE (status marks)**: **IMPLEMENTED** (layers that run today), **DESIGN** (layers for JIT, sessions, concurrency), **PLATFORM** (the conformance levels and the certification suite name, **PENDING CONVENTION R6-VVM-05**).
- **NOTE**: tests are driven by POSIX `sh` plus coreutils and binutils; programs of the tests run in private scratch directories and the runner fails if a run leaves new untracked files in the repository.

## Table of Contents

1. [Conformance Model](#1-conformance-model)
2. [Conformance Levels](#2-conformance-levels)
3. [What a Conforming VVM Must Do](#3-what-a-conforming-vvm-must-do)
4. [Implemented Test Layers](#4-implemented-test-layers)
5. [Layer Details](#5-layer-details)
6. [Designed Layers for Tiers and Sessions](#6-designed-layers-for-tiers-and-sessions)
7. [Differential Testing Against Native Code](#7-differential-testing-against-native-code)
8. [Determinism Tests](#8-determinism-tests)
9. [Fuzzing](#9-fuzzing)
10. [Performance Gates and Benchmarks](#10-performance-gates-and-benchmarks)
11. [Self-Hosting and Metacircular Checks](#11-self-hosting-and-metacircular-checks)
12. [Doc-Drift Gates](#12-doc-drift-gates)
13. [Certification Suite (TCK Analogue)](#13-certification-suite-tck-analogue)
14. [Running the Tests](#14-running-the-tests)
15. [Worked Examples](#15-worked-examples)
16. [Cross-Links](#16-cross-links)

---

# 1. Conformance Model

A VVM implementation conforms when, for every image that the reference verifier accepts, it produces the same observable behaviour as the reference machine (exit status, standard streams, traps and their reasons), and rejects every image the reference verifier rejects with the same check name. The reference is the Tier 1 machine of `vetra/platform/vvm/interpreter` for the profiles it builds, and the engine document for the others.

Observable behaviour excludes timing, tier placement, and guest pointer values (which are arena-relative by definition and must be identical for the same arena layout).

---

# 2. Conformance Levels

| Level | Requirements | Status |
| :-: | :--- | :-: |
| C0 | container reader and writer; the 13-check verifier for ISA revision 1; reject texts identical | IMPLEMENTED |
| C1 | C0 plus the integer profile machine, exact traps, `(argc, argv)` entry, exit status, six natives, capability classes | IMPLEMENTED |
| C2 | C1 plus the debug hooks: step, poll, counters, trace, replay | IMPLEMENTED |
| C3 | C2 plus object profile P1, floating point PF, inline caches, sessions | DESIGN |
| C4 | C3 plus runtime profile P2: fibers, channels, pipelines, `$vmem` operations, atomics | DESIGN |
| C5 | C4 plus tiering: Tier 2 and Tier 3 equivalent to Tier 1, OSR, deoptimization, W^X cache | DESIGN |

Levels are cumulative. A product statement must name the level (for example "VVM C2, ISA revision 1").

---

# 3. What a Conforming VVM Must Do

| # | Requirement |
| :-: | :--- |
| 1 | refuse an image with a higher `isa_rev`, a non-empty set of undefined flags, non-zero reserved bytes or a missing required section |
| 2 | reject (never execute) any image failing any of the 13 checks; report the payload shape `<check>: fn=.. pc=.. <text>` |
| 3 | execute integer-profile opcodes with the exact semantics of the instruction-set reference (wrapping arithmetic, floor division, masked shifts, unsigned compares) |
| 4 | trap with the documented reason before the faulting instruction has effect |
| 5 | enforce bounds on every guest access, including the null page and read-only data |
| 6 | pass `(argc, argv)` and compute the exit status as specified |
| 7 | grant only the capability classes the session allows, rejecting images whose natives need others |
| 8 | be deterministic for a fixed image, arguments and native results |
| 9 | for tiered implementations, produce bit-identical results in every tier |

---

# 4. Implemented Test Layers

`sh tests/platform/vvm/interpreter/run.sh [layer]` with the layers:

| Layer | Purpose |
| :--- | :--- |
| `tables` | opcode table versus generated tables; 87 byte/mnemonic pairs against the engine document |
| `machine` | instruction handlers, calls, windows, memory |
| `arithmetic` | wrapping, floor and unsigned semantics, shifts, extensions |
| `verifier` | accept and reject corpora; 149 reject cases compared exactly |
| `container` | reader, writer, assembler agreement byte for byte; canonicalisation |
| `fuzz` | mutation fuzzing of the verifier; accepted mutants run with files denied |
| `determinism` | repeated runs and builds are identical |
| `selfcheck` | the tools check their own generated tables |
| `differential` | machine versus natively compiled program on corpora; performance script |
| `random_programs` | randomly generated programs compared against native |
| `bytecode_compiler` | compiler output: containers, diagnostics identical to the primitive compiler |
| `debugger` | scripted monitor sessions including reverse execution |

Format of test cases and expected files: `tests/platform/vvm/interpreter/FORMAT.md`.

---

# 5. Layer Details

## 5.1 `tables`

Reads `isa.tbl` and checks: the generated `isa_tables`, `dispatch_tree`, `opcodes.tbl` and `verify_messages` are current (`build.sh --check`), the documentation tables match, and the 87 assigned byte/mnemonic pairs of the engine document agree with the table.

## 5.2 `verifier`

| Corpus | Content |
| :--- | :--- |
| accept | well-formed images covering every opcode of the profile and every table feature |
| reject | 149 cases, each naming the check and the exact payload text, built with the assembler's deliberate corruption directives |

## 5.3 `container`

The Vetra container writer and the independent awk assembler must produce identical bytes; `canon` of a canonical image is a fixed point; `seal` of an edited image recomputes checksums.

## 5.4 `differential`

For every program of the corpora, the exit status of `vmtool exec` equals the exit status of the natively compiled program. Corpora exclude 22 snippets whose result is a host address (`tests/platform/vvm/interpreter/differential/skip.txt`). A performance script measures the machine against native (the table in the architecture file).

## 5.5 `debugger`

Scripted sessions with an expect-style harness in POSIX `sh`: breakpoints, stepping, watch, reverse stepping, `finish` values, trap stops.

---

# 6. Designed Layers for Tiers and Sessions

| Layer | Purpose | Status |
| :--- | :--- | :-: |
| tier equivalence | the same program in Tier 1, 2 and 3 gives identical output (including NaN payloads); random programs from the grammar fuzzer | DESIGN |
| OSR at every back edge | force OSR at iteration `k` for every `k` in `0..N` over a corpus of loops and compare final state | DESIGN |
| deopt torture | forced deoptimization at random guards; deopt-storm stress | DESIGN |
| W^X and code cache | W and X attempts, cache exhaustion, redefinition while running | DESIGN |
| sandbox escape | every capability key and every limit | DESIGN |
| session and REPL | redefinition, rollback on error, history, meta-commands | DESIGN |
| concurrency | in-process routine isolation, deterministic scheduler runs, channel and pipeline semantics | DESIGN |
| JIT hardening | blinding on versus off identical results | DESIGN |
| checkpoint | capture, restore on the same host, cross-hardware resume | DESIGN |

Design test example from the engine document:

```vetra
$test: "tier_equivalence_fib" {
    uint64 cold = fib(25);
    warm_up(fib, iterations <- 100000);
    uint64 hot = fib(25);
    assert_exact(cold == hot);
}
```

---

# 7. Differential Testing Against Native Code

Because the bytecode compiler reuses the bootstrap front end unchanged, a program is accepted or rejected exactly as the primitive compiler does, with the same tag, line and message. Runtime behaviour equals the native program except where the architecture file lists differences (guest addresses, wild pointers, `mmap` blocks). The comparison yields three independent assurance paths: compiler correctness (VM versus native), VM correctness (VM versus expectation) and, once the machine hosts the compiler, diverse double compilation.

| Comparison | Equal when |
| :--- | :--- |
| exit status | identical low 8 bits |
| standard output and error | identical bytes (pointer prints excluded) |
| compile diagnostics | identical tag, line, message and exit status 1 |
| traps | `vetra: runtime trap (arithmetic)` and exit 1 for division traps |

---

# 8. Determinism Tests

| Test | Assertion |
| :--- | :--- |
| repeated run | identical output and trace for the same image and arguments |
| repeated build | byte-identical image |
| trace equality | `--trace` output identical across runs and hosts |
| replay | a reverse step followed by a forward run reproduces the original output once |

---

# 9. Fuzzing

`vmtool fuzz f seed count [steps]` mutates an image deterministically from the seed, verifies each mutant, runs accepted mutants for `steps` instructions with files denied, and prints the counters (rejected, accepted, trapped, exited). The invariant is host safety: the fuzzer process must never crash. The testing engine design adds `$fuzz: "bytecode_verifier"` over image bytes with coverage-guided edge counters, VM-hosted first.

---

# 10. Performance Gates and Benchmarks

| Gate | Rule |
| :--- | :--- |
| sampling | pinned core, medians of at least 15 samples, thresholds with 2x slack; skipped on hosts failing a calibration check |
| deterministic mode | VM instruction counts (step counter) for CI regression gates |
| reported metrics | start-up latency, warm-up curve (time to peak throughput), steady-state throughput, deopt recovery time, compile throughput (functions per second), REPL latency, verifier MB/s |
| design targets | Tier 1 under about 5 cycles per simple bytecode; Tier 2 compile under 0.1 ms per function; JIT code within 1.5x of AOT `-O2` on numeric kernels after warmup |
| measured today | `33x`-`118x` slower than native on four programs (architecture file Section 5.3) |

Benchmark declaration form:

```vetra
$bench: "tier_warmup_curve_fib30"(iterations: 20, warmup: 0) {
    $measure: ["first_call_ns", "p50_ns_after_warmup", "time_to_peak_ms", "deopt_count"];
    fib(30);
}
```

---

# 11. Self-Hosting and Metacircular Checks

The Tier 1 machine is the universal stage-0 seed: it can run the compiler source under the VM, giving an independent route to bootstrap verification (diverse double compilation). Budgets for self-hosting-under-VM checks are fixed in the plan; the machine's measured slowness (Section 10) bounds what can be run in CI. This is DESIGN beyond the compiler subset that the bytecode compiler already accepts.

---

# 12. Doc-Drift Gates

| Gate | Compares |
| :--- | :--- |
| opcode table | `isa.tbl` versus `docs/engines/interpreter-engine.md` Section 19.2 (mechanical) and versus the generated table of the instruction-set reference of this set |
| verifier messages | `verifier_messages.tbl` versus the generated constants |
| generated sources | `build.sh --check` that everything generated is current |

The instruction-set reference of `docs/platform` is generated from `isa.tbl`; regenerating it after an ISA change is part of the change.

---

# 13. Certification Suite (TCK Analogue)

| Item | Proposal | Status |
| :--- | :--- | :-: |
| name | the VVM conformance suite | **PENDING CONVENTION (R6-VVM-05)** |
| content | the accept and reject corpora of the verifier, the arithmetic and machine corpora, the container byte-identity vectors, the trap vectors, capability vectors | PLATFORM |
| format | images plus an expected-result file per image (exit status, output, trap reason or verifier payload) | PLATFORM |
| runner | a launcher-independent script that drives any `vvm`-compatible launcher | PLATFORM |
| result | a conformance level statement (Section 2) and the list of failing vectors | PLATFORM |

Java's TCK is a separately licensed product; the Vetra suite is proposed as part of the product tree. Its distribution terms are not defined here.

---

# 14. Running the Tests

| Command | Effect |
| :--- | :--- |
| `sh tests/platform/vvm/interpreter/run.sh` | all layers |
| `sh tests/platform/vvm/interpreter/run.sh verifier` | one layer |
| `sh build.sh --check` (in the engine folder) | generated sources are current |
| `sh build.sh --budget` | symbol budget (about 3,100 of 32,768 for the combined unit) |
| `sh tests/platform/vvm/interpreter/differential/perf.sh` | performance table |

---

# 15. Worked Examples

## 15.1 A reject vector (shape)

An image whose `code_sha256` was corrupted with the assembler directive for a code-hash corruption must produce `header: fn=- pc=0 code_sha256 does not match the CODE section`, exit status 65, from every conforming launcher.

## 15.2 An arithmetic vector (shape)

An image computing floor division of `-7` by `2` returns exit status `252` (low 8 bits of `-4`); computing unsigned division of the same bits returns the corresponding unsigned quotient's low 8 bits.

---

# 16. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`14-versioning-and-compatibility.md`](14-versioning-and-compatibility.md) · [`../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)
