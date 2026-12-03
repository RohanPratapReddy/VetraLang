# JAVASCRIPT AND TYPESCRIPT LOWERING TO VBF AND DCVBF: INDEX

- **NOTE**: Status **DESIGN** (add-only). Nothing described in this folder is implemented. This set specifies, end to end, how the translational engine lowers JavaScript and TypeScript to VBF and how the DCVBF recovery records describe the result. It expands Sections 26.7 and 26.8 of [`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md) ("the engine document"); those sections stay normative for the **typed profile**. Where this set goes further (the **managed profile**, which covers the whole language), the extension is marked **PROPOSED** and is listed as an open question in [`10-conformance-ledger-gaps-and-questions.md`](10-conformance-ledger-gaps-and-questions.md).
- **NOTE (numbers)**: only VBF and DCVBF opcodes, section kinds and feature bits that exist in the VBF and DCVBF documents are used. Everything new is called a proposal and carries no allocated number, except where a proposed value is needed to make the text precise; such a value is labelled `proposed` and may be changed by the owner or the registry.

## Language baselines (checked 2026-12-03)

| Language | Latest release used as the surface | Dialect word (`PGLM.dialect`, proposed) | Reference implementation for differential tests |
| :--- | :--- | :--- | :--- |
| JavaScript | ECMAScript 2026 (ECMA-262, 17th edition, approved 2026-06-30), strict and sloppy code, plus ECMA-402 for `Intl` | `2026` | Node.js 26 LTS line (V8), pinned by hash |
| JavaScript, next edition | finished (stage 4) proposals expected in the 2027 edition: explicit resource management (`using`, `await using`), `Temporal`, iterator chunking, includes and join, joint iteration, `Atomics.pause`, dynamic code brand checks | `2027` (accepted only per feature, Section 3.6 of file 3) | as above, where the pinned Node implements the feature |
| TypeScript | TypeScript 7.0 (the native compiler, `7.0.2` current stable; 7.1 is in beta and is not a baseline) | `700` (`major * 100 + minor`) | `tsc` 7.0 for accept or reject and emit; Node.js for run-time behaviour of the emitted JavaScript |

Host facts of 2026-12-03: `node` v24.21.0 is installed (older than the managed-profile baseline), `tsc` is not installed. Every run result in this set that says **real** was produced by that `node`; everything else is **expected by reasoning**.

## Files

| File | Content |
| :--- | :--- |
| [`1-pipeline-front-end-and-profiles.md`](1-pipeline-front-end-and-profiles.md) | the end-to-end pipeline, provider and front end, the two profiles, units and modules, phases, determinism of the lowering |
| [`2-values-types-and-memory.md`](2-values-types-and-memory.md) | value representation, types, objects, strings, the collected heap on Vetra memory safety and `$vmem` |
| [`3-expressions-statements-and-coercions.md`](3-expressions-statements-and-coercions.md) | lexical grammar, coercions, operators, statements, construct by construct |
| [`4-functions-objects-classes-and-modules.md`](4-functions-objects-classes-and-modules.md) | functions, closures, `this`, prototypes, classes, iteration, generators, modules, evaluation of code from strings |
| [`5-asynchrony-concurrency-and-memory-model.md`](5-asynchrony-concurrency-and-memory-model.md) | jobs, event loop, promises, `await`, agents, shared memory, mapping to Vetra async semantics |
| [`6-typescript.md`](6-typescript.md) | type system, checking, erasure, emit-affecting constructs, soundness and use of types |
| [`7-standard-library-and-foreign-calls.md`](7-standard-library-and-foreign-calls.md) | built-in objects, host interfaces, runtime-support imports, foreign calls, ledger coverage |
| [`8-emission-recovery-source-maps-errors-and-security.md`](8-emission-recovery-source-maps-errors-and-security.md) | VBF sections, features and operations, DCVBF records, source maps, error enums, determinism, security, what cannot be expressed today |
| [`9-worked-examples.md`](9-worked-examples.md) | source to bytecode listing |
| [`10-conformance-ledger-gaps-and-questions.md`](10-conformance-ledger-gaps-and-questions.md) | differential testing, conformance plan, requirement ledger, open questions with the default taken |
| [`11-word-format-64-bit.md`](11-word-format-64-bit.md) | the 64-bit word format of every operation and record, proposed assignments, source disagreements |

## Decisions in one table

| Id | Decision (default taken) |
| :-: | :--- |
| JSD-01 | Two profiles: `typed` (the base subset of engine Sections 26.7 and 26.8, unchanged) and `managed` (PROPOSED, whole language, level L2). |
| JSD-02 | The front end is a Vetra-written (`.vtra`) streaming reader for both languages; the pinned `node` and `tsc` are presence providers, accept or reject judges and test oracles. No JavaScript helper program ships with the toolchain. |
| JSD-03 | A dynamic value is one 64-bit word (NaN boxing); heap references are `(handle index, generation)` pairs, never raw addresses. |
| JSD-04 | The foreign heap is collected by a precise mark and sweep collector in the runtime support; roots are explicit shadow frames written by the lowered code. |
| JSD-05 | `eval`, the `Function` constructors, `import()` of a computed specifier outside the unit's closed module set, and `with` are refused in every profile. |
| JSD-06 | One agent runs on one Vetra worker; the event loop is a runtime-support routine with the Node ordering. |
| JSD-07 | TypeScript lowers with the semantics of its erased JavaScript. A type annotation never changes behaviour; it only selects a faster representation behind a check. |
| JSD-08 | Error enums `JsLoweringError` (`E1-1600..E1-1659`) and `TsLoweringError` (`E1-1660..E1-1699`) are proposed; generic causes stay in `PolyglotError`. |
| JSD-09 | Lowered output is expressed in the 64-bit word format (upper 32 bits header, lower 32 bits index or payload); existing classifiers and registry words are reused; missing words are proposals. |

## Cross-links

Engine document Parts 21 to 30 · [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) · [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) · [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md) · [`../../../../engines/memory-safety.md`](../../../../engines/memory-safety.md)
