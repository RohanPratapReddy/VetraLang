# Lowering LLVM IR to VBF and DCVBF (translational engine)

- **NOTE**: Status **DESIGN** (add-only, documentation only). Nothing in this set is implemented. A search of `vetra/` on 2026-12-03 found no reader for LLVM textual IR or bitcode; the only LLVM related items seen are tool paths (an output kind name in `vdk/tools/vcmd/build.vtra`, the assemble and disassemble round trips of the lowering dictionary) and algorithm library names. Seen in the tree: `vetra/vdk/tools/vetrac/pbc/translate/core.vtra` is a bridge stub whose `translate_foreign_to_vbf` returns one `0x04` word as eight bytes and translates nothing (its `LANG` shift is 44, while the word header documents place `LANG` at bits 47:42); the status file of the `.vetra` translational engine says its translate stages are stubs answering `ERR_TRN_NOT_IMPLEMENTED`. No code was seen that writes `PGLM`, `FTYP`, `FRIT`, `FPAY`, `RFBL`, `RFMP`, `RFNM` or `RFRC`.
- **NOTE**: This set refines [`translational-engine.md`](../../../../engines/translational-engine.md) Sections 19.1 (LLVM bitcode path), 23 (levels and universal lowering rules), 24 (provider presence rule) and 27 (extension procedure). It replaces nothing. The C and C++ set rejects "consume LLVM IR" as the C and C++ front end ([`../c-and-cpp-lowering/1-pipeline-and-front-end.md`](../c-and-cpp-lowering/1-pipeline-and-front-end.md) Section 1.2); that decision stands. This path serves inputs that exist **only** as LLVM IR.
- **NOTE (LLVM-free back end)**: LLVM appears only as a foreign producer and as pinned input tools. The Vetra back end stays LLVM-free ([`../../3-compiler-pipeline-and-bytecode-generation.md`](../../3-compiler-pipeline-and-bytecode-generation.md)).
- **NOTE (64-bit words, owner rule)**: every VBF word is `0xCC_HHHHHH_PPPPPPPP`: classifier in bits 63:56, header in bits 55:32, payload or index in bits 31:0. Registry words are reused where they fit. New words are **pending proposals** in classifier `0x20`, sub-domain `0x0120`, awaiting one shared cross language scheme ([`14-vbf-emission-words-and-dcvbf-recovery.md`](14-vbf-emission-words-and-dcvbf-recovery.md)). The registry was not edited.
- **NOTE (no allocation)**: no opcode, word, `lang_id`, `tool_id`, section kind, feature bit, runtime ordinal or error number is allocated here. Proposals carry `LLV-P` identifiers.
- **NOTE (evidence labels)**: **OBSERVED** means seen on the development host on 2026-12-03 with LLVM and clang 21.1.8 on tiny samples written for this set (read only use; nothing installed). **UNVERIFIED** marks hand constructed words, bytes and listings: no Vetra tool produced or checked them. Counts of LLVM instructions, attributes, metadata kinds, calling conventions and intrinsics were read from the installed LLVM 21 headers.

## Documents

| Document | Contents |
| :--- | :--- |
| [`1-pipeline-input-forms-and-versions.md`](1-pipeline-input-forms-and-versions.md) | scope, input forms, provider tools, version and compatibility policy, pipeline |
| [`2-parsing-verification-and-untrusted-input.md`](2-parsing-verification-and-untrusted-input.md) | reader design, streaming, checks, limits, hostile input |
| [`3-modules-targets-types-and-layout.md`](3-modules-targets-types-and-layout.md) | modules, target triples, data layout, types, aggregates, specialization |
| [`4-constants-globals-linkage-and-initialization.md`](4-constants-globals-linkage-and-initialization.md) | constants, constant expressions, globals, linkage, visibility, comdat, aliases, initialization |
| [`5-instruction-mapping.md`](5-instruction-mapping.md) | every LLVM instruction with its VBF mapping |
| [`6-ssa-control-flow-and-poison-semantics.md`](6-ssa-control-flow-and-poison-semantics.md) | phi to block parameters, canonical CFG, poison, undef, freeze, wrap and exact flags, fast math, floating environment |
| [`7-memory-model-atomics-and-aliasing.md`](7-memory-model-atomics-and-aliasing.md) | memory model, alias metadata, atomics, orderings, volatile |
| [`8-calls-conventions-and-attributes.md`](8-calls-conventions-and-attributes.md) | calls, calling conventions, tail calls, parameter and function attributes, operand bundles |
| [`9-exceptions-and-coroutines.md`](9-exceptions-and-coroutines.md) | `invoke`, `landingpad`, funclets, `setjmp` style, coroutines |
| [`10-intrinsics.md`](10-intrinsics.md) | intrinsics by family with coverage counts |
| [`11-vectors-assembly-address-spaces-and-gpu.md`](11-vectors-assembly-address-spaces-and-gpu.md) | fixed and scalable vectors, inline and module assembly, address spaces, GPU targets |
| [`12-metadata-debug-info-and-machine-ir.md`](12-metadata-debug-info-and-machine-ir.md) | metadata kinds, module flags, debug information, source maps, machine IR |
| [`13-linking-lto-and-other-front-ends.md`](13-linking-lto-and-other-front-ends.md) | translation-link, LTO, foreign symbols, other front ends through LLVM and the direct language paths |
| [`14-vbf-emission-words-and-dcvbf-recovery.md`](14-vbf-emission-words-and-dcvbf-recovery.md) | sections, 64-bit words, proposals, collision check, DCVBF recovery and its limits |
| [`15-diagnostics-determinism-and-security.md`](15-diagnostics-determinism-and-security.md) | error codes, refusal rules, determinism, caching, security |
| [`16-verification-and-conformance-plan.md`](16-verification-and-conformance-plan.md) | verification layers, differential testing, conformance groups |
| [`17-worked-examples.md`](17-worked-examples.md) | loop with `phi`, poison under speculation, `cmpxchg`, exception pad, structure addressing |
| [`18-gaps-requirements-and-open-questions.md`](18-gaps-requirements-and-open-questions.md) | gaps in VBF, requirement ledger, decisions by default, open questions |

## The shape in one picture

```text
 LLVM bitcode / textual IR            (untrusted bytes)
        |  (1) Vetra container and identification checks
        |  (2) pinned providers: llvm-as / opt (verify, coroutine split) / llvm-dis
        v
 canonical textual IR of the pinned LLVM major
        |  (3) Vetra streaming reader: index pass, then one function at a time
        |  (4) Vetra legalisation: poison policy, GEP, vectors, atomics, EH, intrinsics
        v
 per-function SSA graph with block parameters
        |  (5) canonical writer: 64-bit words (byte FLOW by transcoding)
        v
 VBF core (META IMPI TYPS CNST DATA ENTY EXPT FLOW) + PGLM FTYP FRIT FPAY
        |  (6) only in a recoverable build
        v
 DCVBF recovery: RFBL RFMP RFNM RFRC, SRCH, DBGL
```

## Terms

| Term | Meaning |
| :--- | :--- |
| producer | whatever wrote the IR: clang, rustc, flang, a custom front end, a person |
| provider | a pinned LLVM tool the engine may start (translational-engine Section 24) |
| lowering | the Vetra component that turns IR into VBF |
| refinement | replacing a program behaviour by one the LLVM semantics allows (a fixed value for `undef` or `poison`, a trap for immediate undefined behaviour) |
| L1, L2, L3 | `typed_core`, `runtime_assisted`, `sealed_payload` (translational-engine Section 23.1) |
| accept, refuse | translate with the stated meaning, or stop with an error and write no module |
| St | support status in tables: **A** accepted at L1, **E** accepted by expansion into several operations, **R2** needs a runtime-support function (L2), **D** dropped (no semantic effect), **R** refused |

## The five decisions that shape everything

| Id | Decision |
| :--- | :--- |
| LLV-D01 | the lowering reads only the canonical text printed by the pinned `llvm-dis`; every input form is funnelled into it |
| LLV-D02 | **poison never traps**: each poison producing operation becomes a VBF operation with a defined non-trapping result, because optimised IR speculates such operations ([`6-ssa-control-flow-and-poison-semantics.md`](6-ssa-control-flow-and-poison-semantics.md)) |
| LLV-D03 | every module is **target specialised** (feature `SPEC`): LLVM IR has already fixed layout, ABI shape and pointer width |
| LLV-D04 | every LLVM `ptr` becomes `ptr<i8, tier 2>`; access types travel with the operations |
| LLV-D05 | anything not listed as supported is **refused** by name; nothing is silently approximated unless the approximation is a refinement stated in this set |
