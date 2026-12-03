# LOWERING PYTHON TO VBF AND DCVBF (TRANSLATIONAL ENGINE, `lang_id` 12)

- **NOTE (status)**: **DESIGN**. Nothing described in this set is implemented. The translational engine module that exists is a subset (descriptor, cache key, pipeline rows, error band; every stage that needs a foreign tool answers "not implemented"), see `docs/.vetra/platform/vdk/translational/`. This set adds to, and does not replace, [`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md) (cited below as **TE**, with its section numbers), [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) (**VBF32**) and [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md) (**DCVBF24**).
- **NOTE (numbers)**: this set claims **no** VBF section kind, feature bit, opcode, DCVBF kind, recovery bit, text segment, registry error code or conventions id. It uses only numbers that VBF 2.x, VBF32 and DCVBF24 already define (those of VBF32 and DCVBF24 are themselves **PENDING CONVENTION** R15-POLY-02 to R15-POLY-05). All lowering output follows the **64-bit word format** `[classifier 63:56 | header 55:32 | payload or index 31:0]`, specified in [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Every new item is written as a **proposal** with an id `P-PY-nn` and is collected in [`17-limits-ledger-and-open-questions.md`](17-limits-ledger-and-open-questions.md).
- **NOTE (language baseline)**: the language surface described here is that of **CPython 3.15** (latest release when written, 2026-12-03: 3.15.2, taken from `docs.python.org/3/` and from the `v3.15.2` tag of the CPython repository: `Grammar/python.gram`, `Grammar/Tokens`, `Parser/Python.asdl`, `Include/opcode_ids.h`, `Include/internal/pycore_intrinsics.h`, `Include/internal/pycore_opcode_utils.h`, `Include/opcode.h`). The dev host used for the recorded program outputs has CPython **3.14.4**; every output or listing in this set that comes from the host says so.
- **NOTE (dunder spelling)**: Python protocol names are written here as Python writes them (`__init__`) because they name constructs of the source language. TE Section 4.3 stays in force: the Vetra side never contains `__xxx__`; lowered code has `$` hooks or no name at all (plain VBF holds no names).

## 1. What this set specifies

The path from Python source text to a verified VBF module with DCVBF recovery records, and the exact meaning that must be preserved on the way.

```text
 Python source (block of a fused unit, or a module named by an import descriptor)
      |
      v  [P1] provider probe: `.venv` interpreter, pins                          doc 1
      v  [P2] tokenizer + PEG parser (provider `ast.parse`, parse only)          doc 1
      v  [P3] declaration records, one top-level declaration at a time           doc 1
      v  [P4] symbol tables and binding analysis (engine's own)                  doc 2
      v  [P5] static typing, shape building, level decision per function         docs 2, 5
      v  [P6] lowering: constructs -> VBF operations and runtime imports         docs 3 to 9, 11, 12
      v  [P7] VBF as 64-bit word runs; PGLM, FTYP, FRIT, FPAY, GRPH, INST, EMHT  docs 18, 13
      v  [P8] DCVBF as 64-bit words: RFBL, RFMP, RFNM, RFRC, text segments       docs 18, 13
      v  [P9] VBF verifier (checks 1 to 19)  ->  interpreter / lowering / JIT
      v  [P10] differential test against the provider                            doc 16
```

CPython **bytecode is not an input** of this pipeline. The engine lowers from the syntax tree. The bytecode table ([`10-cpython-bytecode-mapping.md`](10-cpython-bytecode-mapping.md)) is a completeness and equivalence instrument: it shows, for every instruction of the reference implementation, where its effect lives in the lowered form or why it has none.

## 2. Files

| File | Content |
| :--- | :--- |
| [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md) | **read first**: word anatomy, classifiers, headers, operation identities, instruction and DCVBF record words, disagreements between sources, gaps |
| [`1-provider-and-front-end.md`](1-provider-and-front-end.md) | `.venv` provider, pins, probe, tokenizer, grammar, syntax tree, declaration stream, own parser versus `ast` |
| [`2-names-scopes-closures-and-static-types.md`](2-names-scopes-closures-and-static-types.md) | blocks, binding rules, symbol tables, closures, annotation scopes, type lattice, inference, specialisation, guards |
| [`3-expression-lowering.md`](3-expression-lowering.md) | every expression node |
| [`4-statements-patterns-and-type-parameters.md`](4-statements-patterns-and-type-parameters.md) | every statement node, every pattern node, type parameter lists |
| [`5-data-model-classes-and-decorators.md`](5-data-model-classes-and-decorators.md) | object layout, attribute lookup, descriptors, MRO, metaclasses, special methods, decorators |
| [`6-numerics-strings-bytes-and-containers.md`](6-numerics-strings-bytes-and-containers.md) | `int`, `bool`, `float`, `complex`, `str`, `bytes`, containers, hashing, iteration order |
| [`7-generators-async-and-exceptions.md`](7-generators-async-and-exceptions.md) | generators, coroutines, asynchronous generators, `asyncio`, exceptions, groups, context managers |
| [`8-memory-lifetimes-and-concurrency.md`](8-memory-lifetimes-and-concurrency.md) | reference counting replacement, cycles, finalisers, weak references, `$vmem`, GIL and free threading |
| [`9-imports-dynamic-code-security-and-determinism.md`](9-imports-dynamic-code-security-and-determinism.md) | import system, lazy imports, `eval`/`exec`, capability binding, determinism, security rules |
| [`10-cpython-bytecode-mapping.md`](10-cpython-bytecode-mapping.md) | every instruction of CPython 3.15.2 |
| [`11-c-extensions-buffers-and-tensors.md`](11-c-extensions-buffers-and-tensors.md) | C API, stable ABI, buffer protocol, DLPack, array code, tensor engine |
| [`12-standard-library-mapping.md`](12-standard-library-mapping.md) | policy and ledger figures for every standard library unit and for third party libraries |
| [`13-vbf-emission-and-dcvbf-recovery.md`](13-vbf-emission-and-dcvbf-recovery.md) | module layout, type rows, runtime imports, exceptions, source maps, recovery records |
| [`14-errors-and-diagnostics.md`](14-errors-and-diagnostics.md) | proposed `PythonLoweringError` sub-range and diagnostics |
| [`15-worked-examples.md`](15-worked-examples.md) | source, host bytecode listing, lowered `.vbfs`, recovery records |
| [`16-differential-testing-and-conformance.md`](16-differential-testing-and-conformance.md) | comparison with CPython, corpus, fuzzing, acceptance gates |
| [`17-limits-ledger-and-open-questions.md`](17-limits-ledger-and-open-questions.md) | what compiler, VBF and VVM cannot express yet, requirement ledger, proposals, decisions, open questions |

## 3. Levels and modes (fixed by TE, used everywhere here)

| Level | TE Section 23.1 | Meaning for Python |
| :-: | :--- | :--- |
| L0 | `abi_stub` | a C-ABI symbol called directly, no Python semantics. `ffi_direct` is **not** a valid mode of a Python block (TE Section 3.1); L0 is reached only through a C block or C import of the same unit (doc 11) |
| L1 | `typed_core` | statically typed code lowered to VBF operations on VBF types |
| L2 | `runtime_assisted` | L1 plus calls to the closed `frt_py_*` runtime-support table for Python semantics that have no VBF operation (strings, containers, managed objects, formatting, exceptions) |
| L3 | `sealed_payload` | a function or block kept as a CPython code object produced at build time, run by the pinned interpreter through `pay.run`; only under `$mode: vm_bridge` |
| R | refused | no lowering; a diagnostic names the construct and the span |

`$mode: native_transpile` reaches at most L2. `$mode: vm_bridge` may use L3 for whole functions or whole blocks. There is **never** a silent change of level that changes the mode: a function that needs L3 under `native_transpile` is an error (`ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`). The level of every function is printed by `vetra translate --explain` (proposal P-PY-01).

## 4. The central guarantee

For every program that the engine accepts at L1 or L2, the lowered program produces the **same observable behaviour** as the pinned CPython running the same source with the same inputs, where observable behaviour is: bytes written to standard output and standard error, the process exit status, the values returned across the fusion boundary, the class and message of an escaping exception, and the order of externally visible effects. The exceptions to this guarantee are a **closed list**, each one loud (a refusal, a trap or a boundary `Err`, never a different silent value) except where marked:

| Id | Difference | Loud | Where |
| :-: | :--- | :-: | :--- |
| DIFF-1 | an `int` result outside the declared width traps and stops the unit with an overflow error instead of growing | yes | doc 6 |
| DIFF-2 | a real power of a negative base with a non-integer exponent raises instead of returning `complex` | yes | doc 6 |
| DIFF-3 | iteration order of `set` and `frozenset` is insertion order (CPython: unspecified, hash dependent) | no | doc 6 |
| DIFF-4 | memory addresses, `id()` values and default `repr` text with addresses differ | no (use refused where the value flows to output, doc 8) | doc 8 |
| DIFF-5 | objects are reclaimed by scope ownership or by a tracing collector, not by reference counts; programs that can observe the moment of reclamation are refused | yes | doc 8 |
| DIFF-6 | `RecursionError` depth is the engine's configured limit, not CPython's | no | doc 7 |
| DIFF-7 | `MemoryError`, timing, resource limits and signal arrival points | no | doc 9 |
| DIFF-8 | traceback **text** is reconstructed from DCVBF spans and need not match byte for byte; without recovery data it holds no file names | no | doc 13 |

## 5. Decisions taken by default (summary)

The owner asked for no questions to be put during writing; each choice below is the recommended one and is recorded with its alternatives in doc 17 Section 4.

| Id | Decision |
| :-: | :--- |
| D-PY-01 | provider: the workspace virtual environment `.venv` (owner decision recorded in the project queue); a `PATH` interpreter is used only to create it |
| D-PY-02 | front end: the provider's `ast.parse` (parse only), consumed declaration by declaration; the engine builds its own symbol tables; an own tokenizer and parser is a later, differential-tested replacement |
| D-PY-03 | language surface 3.15; minimum provider stays 3.12.0 (TE Section 26.12.2); a construct newer than the provider fails in the provider's parser |
| D-PY-04 | lowering starts from the syntax tree, never from CPython bytecode |
| D-PY-05 | no boxed universal value at L1/L2 (TE Section 23.2.4); a value without a static type means L3 or a refusal |
| D-PY-06 | `int` is checked `int64`; `int1k` and big integers only on explicit request |
| D-PY-07 | aliased mutable objects live in a managed `$shared` arena with a tracing collector; unaliased objects are owned and freed at scope end |
| D-PY-08 | `asyncio` tasks run on one single-threaded lane per event loop, so interleaving happens only at `await` points |
| D-PY-09 | annotations are claims: checked at every boundary, never trusted for memory safety |
| D-PY-10 | `eval`, `exec`, `compile`, runtime-named import and runtime-named attribute access are refused at L1/L2, with no opt-in |
| D-PY-11 | a new error enum `PythonLoweringError` is proposed in the sub-range `E1-2200..E1-2279` |
| D-PY-12 | non-constant parameter defaults are supported (evaluated once at definition time) |
| D-PY-13 | lowering emits 64-bit word runs; section bytes are derived from them and stay the hashed identity |
| D-PY-14 | the identity of a `0x20`-`0x24` word is classifier plus payload; its header describes one use |
| D-PY-15 | a library symbol is usable natively only with a behaviour test against CPython |

## 6. Points where this design refines or differs from TE Section 26.12

| TE | TE says | This set | Where |
| :--- | :--- | :--- | :--- |
| 26.12.2 | provider `python3` on a pinned path; minimum 3.12.0 | looked up in the workspace `.venv`; surface 3.15, minimum unchanged | doc 1 |
| 26.12.3 | a non-constant default is refused | supported, evaluated once at definition | doc 2 |
| 26.12.4 | runtime import names without numbers | proposed `rt_id` numbering and further names | doc 13 |
| 26.12.9 | a host test prints `2**70` from the subset | needs a wide type or traps | doc 16 |

Where TE and this set differ and the owner has not decided, TE stays normative.

## 7. Cross-links

[`../../../vbf/3-container-header-and-section-table.md`](../../../vbf/3-container-header-and-section-table.md) Section 10 · TE Sections 1.3 to 1.5, 3, 4.3, 5, 6, 7, 13, 21 to 25, 26.12, 28 · [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) · [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) · [`../../../vbf/33-polyglot-worked-example.md`](../../../vbf/33-polyglot-worked-example.md) · [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md) · [`../../../../engines/memory-safety.md`](../../../../engines/memory-safety.md) · [`../../../../engines/tensor-engine.md`](../../../../engines/tensor-engine.md) · [`../../../../conventions/imports-and-exports.md`](../../../../conventions/imports-and-exports.md) Section 3
