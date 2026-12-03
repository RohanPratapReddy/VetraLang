# GO LOWERING TO VBF AND DCVBF: INDEX

- **NOTE**: Status **DESIGN** (add-only). Nothing described in this folder is implemented. This set specifies end to end how the translational engine lowers Go to VBF, with DCVBF recovery. It expands Section 26.6 of [`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md), which stays normative for the **base profile**. The **full profile** (whole language) is **PROPOSED** and listed in the open questions.
- **NOTE (numbers)**: only existing VBF and DCVBF opcodes, section kinds and feature bits are used as such; everything new is a proposal.

## Baseline (checked 2026-12-03)

| Item | Value |
| :--- | :--- |
| language | Go 1.27 (released 2026-08-19; latest patch 1.27.4), specification "language version go1.27" |
| memory model | "The Go Memory Model", version of June 6, 2022 |
| earlier changes that matter | 1.22 per-iteration loop variables and range over integers; 1.23 range over iterator functions and unbuffered timer channels; 1.26 `new(expr)`, self-referential type constraints; 1.27 generic methods, any field selector as a composite literal key, wider function type inference, `asynctimerchan` removed |
| dialect word (`PGLM.dialect`, proposed) | `127` |
| host on 2026-12-03 | `go1.26.8 linux/amd64`; results marked **real** come from it and use no 1.27 feature |
| `lang_id` / `tool_id` | 6 / 5 (`go_tool`) |

## Files

| File | Content |
| :--- | :--- |
| [`1-pipeline-front-end-and-profiles.md`](1-pipeline-front-end-and-profiles.md) | pipeline, provider, front end, profiles, packages, build constraints, determinism of the lowering |
| [`2-types-values-memory-and-collection.md`](2-types-values-memory-and-collection.md) | every type, representation, memory safety, escape analysis, the collector, stacks |
| [`3-declarations-expressions-and-statements.md`](3-declarations-expressions-and-statements.md) | the language construct by construct, including generics, interfaces, methods, closures, iterators |
| [`4-goroutines-channels-and-memory-model.md`](4-goroutines-channels-and-memory-model.md) | goroutines, scheduler, channels, `select`, `sync`, atomics, the memory model on Vetra concurrency |
| [`5-defer-panic-runtime-library-and-foreign-calls.md`](5-defer-panic-runtime-library-and-foreign-calls.md) | `defer`, `panic`, `recover`, run-time errors, runtime support, standard library, cgo and assembly, FFI |
| [`6-emission-words-recovery-errors-and-security.md`](6-emission-words-recovery-errors-and-security.md) | VBF sections and features, 64-bit words, DCVBF records, source maps, errors, determinism, security, what cannot be expressed today |
| [`7-worked-examples.md`](7-worked-examples.md) | source to bytecode listing and word runs |
| [`8-conformance-ledger-gaps-and-questions.md`](8-conformance-ledger-gaps-and-questions.md) | differential testing, conformance plan, requirement ledger, open questions |

## Decisions (default taken)

| Id | Decision |
| :-: | :--- |
| GOD-01 | Profiles `base` (engine 26.6 unchanged) and `full` (PROPOSED, level L1/L2, all of the language except the refusals of file 1). |
| GOD-02 | The front end is a Vetra-written reader **and type checker**; `go_tool` is the presence provider, judge and test oracle. |
| GOD-03 | The standard library is translated from the pinned `GOROOT/src` itself, with Vetra overlays for the runtime, system calls, reflection internals and assembly. |
| GOD-04 | Collected heap: precise, non-moving mark and sweep in runtime support; roots in shadow frames. |
| GOD-05 | Run-time errors are recoverable panics carried on VBF exception handling, never traps. |
| GOD-06 | By default all goroutines of a translated domain run on one worker with cooperative scheduling (sequentially consistent and reproducible); parallel execution is an explicit choice. |
| GOD-07 | Generics are monomorphised, including generic methods. |
| GOD-08 | Output uses the 64-bit word format; error enum `GoLoweringError` `E1-1700..E1-1759` (proposed). |
