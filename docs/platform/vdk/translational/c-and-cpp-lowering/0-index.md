# Lowering C and C++ to VBF and DCVBF (translational engine)

- **NOTE**: Status **DESIGN** (add-only, documentation only). Nothing in this set is implemented unless a sentence says **IMPLEMENTED**. The Vetra translational module holds descriptor, cache-key and pipeline rows only; its translate, discover, introspect, generate and bind entry points answer `ERR_TRN_NOT_IMPLEMENTED`. There is no C or C++ front end, and no compiler writes `PGLM`, `FTYP`, `FRIT`, `FPAY`, `EMHT`, `RFBL`, `RFMP`, `RFNM`, `RFRC` or any `frt.*` operation.
- **NOTE**: This set refines [`translational-engine.md`](../../../../engines/translational-engine.md) Sections 23 (levels and universal lowering rules), 24 (provider presence rule), 26.1 (C) and 26.2 (C++). It does not renumber or replace them. Where it covers a construct outside their base subset it says so; where it disagrees with them it records the point in [`13-limits-proposals-requirements-and-open-questions.md`](13-limits-proposals-requirements-and-open-questions.md).
- **NOTE (64-bit words, owner rule)**: all lowering to VBF and DCVBF follows the 64-bit word format `0xCC_HHHHHH_PPPPPPPP`: classifier and header in the upper 32 bits, index or payload in the lower 32 bits. Registry words and classifiers are reused where they fit; everything else is a proposed assignment in classifier `0x20`, sub-domain `0x0101` (C) or `0x0102` (C++) ([`9-vbf-and-dcvbf-emission-and-source-maps.md`](9-vbf-and-dcvbf-emission-and-source-maps.md)).
- **NOTE**: No opcode, 64-bit word, section kind, feature bit, `rt_id` or error number is allocated here. Everything new is a **proposal** with a `CCL-P` identifier.
- **NOTE (location)**: no existing document prescribed a place for this material, so the set is `docs/platform/vdk/translational/c-and-cpp-lowering/`.

## Documents

| Document | Contents |
| :--- | :--- |
| [`1-pipeline-and-front-end.md`](1-pipeline-and-front-end.md) | pipeline, chosen front end, invocation, translation phases, preprocessor, headers, intermediate form, units and linking |
| [`2-c-constructs-lowering.md`](2-c-constructs-lowering.md) | C89 to C23, construct by construct |
| [`3-types-layout-abi-and-numerics.md`](3-types-layout-abi-and-numerics.md) | types, layout, calling ABIs, integer and floating semantics |
| [`4-pointers-memory-and-behaviour-policy.md`](4-pointers-memory-and-behaviour-policy.md) | pointers, aliasing, provenance, `$vmem`, undefined, unspecified and implementation-defined behaviour |
| [`5-cpp-classes-templates-and-language-features.md`](5-cpp-classes-templates-and-language-features.md) | C++98 to C++23: classes, dispatch, RTTI, templates, overloads, constant evaluation, lifetime, lambdas, modules |
| [`6-exceptions-setjmp-and-coroutines.md`](6-exceptions-setjmp-and-coroutines.md) | exceptions, unwinding, `setjmp`/`longjmp`, coroutines |
| [`7-atomics-threads-assembly-and-vectors.md`](7-atomics-threads-assembly-and-vectors.md) | memory model, atomics, threads, Vetra async mapping, inline assembly, intrinsics, vectors |
| [`8-libraries-and-foreign-calls.md`](8-libraries-and-foreign-calls.md) | libc, libstdc++ and libc++ mapping, ledger analysis, foreign calls |
| [`9-vbf-and-dcvbf-emission-and-source-maps.md`](9-vbf-and-dcvbf-emission-and-source-maps.md) | 64-bit word format, classifiers, headers, operation and record words, byte sections and transcoding, recovery records, source maps |
| [`10-diagnostics-determinism-and-security.md`](10-diagnostics-determinism-and-security.md) | error band, refusal rules, determinism, caching, security |
| [`11-verification-and-conformance.md`](11-verification-and-conformance.md) | verification, differential testing against gcc and clang, conformance plan |
| [`12-worked-examples.md`](12-worked-examples.md) | one C and one C++ program from source to listing |
| [`13-limits-proposals-requirements-and-open-questions.md`](13-limits-proposals-requirements-and-open-questions.md) | what cannot be expressed yet, proposals, requirement ledger, decisions by default, open questions |

## The shape in one picture

```text
 C / C++ source + flags
        │  (1) pinned provider: clang / clang++ (presence rule, translational-engine Section 24)
        ▼
 per-declaration facts: resolved AST, record layouts, vtable layouts, constants, diagnostics
        │  (2) Vetra-written lowering, one declaration at a time
        ▼
 per-function SSA graph with block parameters
        │  (3) canonical writer: 64-bit words (byte FLOW by transcoding)
        ▼
 VBF core (META IMPI TYPS CNST DATA ENTY EXPT FLOW) + polyglot sections (PGLM FTYP FRIT EMHT)
        │  (4) only with a recoverable build
        ▼
 DCVBF recovery (RFBL RFMP RFNM RFRC, DBGL, SRCH)
```

## Terms

| Term | Meaning |
| :--- | :--- |
| provider | the foreign compiler that parses and type-checks the source |
| lowering | the Vetra component that turns provider facts into VBF |
| word | one 64-bit unit: classifier byte, 24-bit header, 32-bit index or payload |
| accept | a construct is lowered with the stated semantics |
| refuse | translation stops with a `PolyglotError` and writes no module |
| level | L0 `abi_stub`, L1 `typed_core`, L2 `runtime_assisted`, L3 `sealed_payload` (translational-engine Section 23.1) |
| base | inside the subset of Sections 26.1.1 or 26.2.1 |
| extended | specified here, outside the base subset; enabled only after its tests exist |

## References

| Reference | Use |
| :--- | :--- |
| ISO C: working drafts WG14 N1570 (C11) and N3220 (C23), `open-std.org/jtc1/sc22/wg14` | semantics of C |
| ISO C++: working draft N4950 (C++23) and `eel.is/c++draft` | semantics of C++ (translation phases `[lex.phases]`, data races `[intro.races]`) |
| `en.cppreference.com/w/c/language/translation_phases` | summary of C phases, C23 removal of trigraphs, `#embed` |
| Itanium C++ ABI, `itanium-cxx-abi.github.io/cxx-abi/abi.html` | virtual tables (2.5), VTT (2.6), array cookies (2.7), guard variables (2.8), mangling (5.1) |
| Itanium C++ ABI: exception handling, `itanium-cxx-abi.github.io/cxx-abi/abi-eh.html` | two-phase unwinding, `__cxa_*` |
| System V AMD64 psABI, `gitlab.com/x86-psABIs/x86-64-ABI` | x86-64 data layout and calls |
| AAPCS64, `github.com/ARM-software/abi-aa` | AArch64 calls |
| Microsoft x64 calling convention, `learn.microsoft.com/cpp/build/x64-calling-convention` | Windows x64 calls |

Draft standards are not the published ISO texts; where the two differ, the published standard wins.
