# RUBY LOWERING TO VBF AND DCVBF: INDEX

- **NOTE**: Status **DESIGN** (add-only). Nothing described in this folder is implemented. This set specifies end to end how the translational engine lowers Ruby to VBF, with DCVBF recovery. It expands Section 26.14 of [`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md), which stays normative for the **base profile**. The **managed profile** (the whole language) is **PROPOSED**.
- **NOTE (evidence)**: `ruby` is not installed on the host. Every Ruby result in this set is **expected by reasoning**, not run.

## Baseline (checked 2026-12-03)

| Item | Value |
| :--- | :--- |
| language and reference implementation | Ruby (CRuby) 4.0; latest release 4.0.10 (2026-11-18). 4.1.0-preview1 is not a baseline |
| standard | ISO/IEC 30170:2012 (first edition, April 2012). It describes a much older core; it is used as a cross-check of core semantics, never as the surface |
| 4.0 changes that affect lowering | `*nil` no longer calls `nil.to_a`; a line starting with `\|\|`, `&&`, `and`, `or` continues the previous line; `Ractor::Port`, `Ractor#join` and `#value`, `Ractor.shareable_proc`; `Ractor.yield`, `take`, `close_incoming`, `close_outgoing` removed; `Set` is a core class; process creation through a leading pipe in `Kernel#open` and `IO` removed; `Ruby::Box` experimental |
| dialect word (`PGLM.dialect`, proposed) | `400` |
| `lang_id` / `tool_id` | 14 / 11 (`ruby`) |

## Files

| File | Content |
| :--- | :--- |
| [`1-pipeline-front-end-and-profiles.md`](1-pipeline-front-end-and-profiles.md) | pipeline, provider, front end, profiles, refusals, loading |
| [`2-values-objects-and-memory.md`](2-values-objects-and-memory.md) | values, objects, classes, strings and encodings, memory safety and collection |
| [`3-language-constructs.md`](3-language-constructs.md) | syntax and semantics construct by construct |
| [`4-methods-blocks-and-dynamic-features.md`](4-methods-blocks-and-dynamic-features.md) | dispatch, open classes, `method_missing`, blocks, procs, non-local exits, exceptions, evaluation policy |
| [`5-concurrency-fibers-threads-and-ractors.md`](5-concurrency-fibers-threads-and-ractors.md) | fibers, enumerators, threads, ractors, memory model, mapping to Vetra concurrency |
| [`6-library-emission-words-errors-and-security.md`](6-library-emission-words-errors-and-security.md) | runtime support, standard library, foreign calls, VBF sections, 64-bit words, recovery, source maps, errors, determinism, security, gaps |
| [`7-worked-examples.md`](7-worked-examples.md) | source to bytecode listing and word runs |
| [`8-conformance-ledger-gaps-and-questions.md`](8-conformance-ledger-gaps-and-questions.md) | differential testing, conformance plan, requirement ledger, open questions |

## Decisions (default taken)

| Id | Decision |
| :-: | :--- |
| RBD-01 | Profiles `base` (engine 26.14 unchanged) and `managed` (PROPOSED, level L2). |
| RBD-02 | The managed front end is a Vetra-written reader; the pinned `ruby` is presence provider, syntax judge and test oracle. |
| RBD-03 | A value is one tagged 64-bit word; objects are handles into a collected heap. |
| RBD-04 | Dynamic dispatch inside the guest (open classes, `method_missing`, `send`, `define_method`) is supported; code from strings and run-time loading are refused. |
| RBD-05 | One Ractor runs on one Vetra worker with a global-lock discipline; threads and fibers are routines with their own stacks. |
| RBD-06 | Output uses the 64-bit word format; error enum `RubyLoweringError` `E1-1800..E1-1859` (proposed). |
