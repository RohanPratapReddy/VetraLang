# LOWERING JAVA TO VBF AND DCVBF (TRANSLATIONAL ENGINE)

- **NOTE**: Status **DESIGN**. Nothing in this folder is implemented. This folder specifies, end to end, how Java programs are lowered to VBF modules, and to DCVBF modules with source recovery, by the translational engine. It is the long form of [`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md) Section 26.4 (Java, `$lang: "java"`, `lang_id` 4) and Sections 23.2.2, 23.3 and 23.4.
- **NOTE (precedence)**: the VBF and DCVBF documents govern bytes ([`../../../vbf/`](../../../vbf/), [`../../../dcvbf/`](../../../dcvbf/)); the translational engine governs the provider table, fusion, marshaling classes and the exploit-class rules. Where this folder is more detailed than engine Section 26.4 it refines it. Where it **disagrees** the disagreement is listed in [`1-scope-decisions-and-status.md`](1-scope-decisions-and-status.md) Section 5 with the default taken; nothing in the engine document is rewritten by this folder.
- **NOTE (baseline)**: the language and class-file baseline is **Java SE 27** (September 2026): the Java Language Specification (JLS) and the Java Virtual Machine Specification (JVMS) of that release, class file major versions up to **71**. Checked on 2026-12-03 against `https://docs.oracle.com/javase/specs/`. Host observations (marked **real**) were made with `javac 25.0.5.1` (class file major 69).
- **NOTE (64-bit words, owner rule)**: all lowering to VBF and DCVBF follows the unified 64-bit word format, **upper 32 bits header, lower 32 bits index or payload** (`[classifier:8 | header:24 | payload:32]`). [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md) is normative for every instruction, entity, recovery record and source map of this folder.
- **NOTE (no allocation)**: this folder claims **no** VBF section kind, feature bit, opcode, DCVBF kind or runtime import ordinal. Everything new is listed as a **proposal** (`JP-nn`). The numbers it proposes to use are operation words in sub-domain `0x0104` of classifier `0x20` ([`19-unified-64-bit-words.md`](19-unified-64-bit-words.md) Section 5), three section codes of classifier `0x81` (Section 9 there) and error offsets `E1-1060..E1-1079` of the `PolyglotError` band; all are proposals ([`15-determinism-security-and-error-codes.md`](15-determinism-security-and-error-codes.md) Section 3).

## Files

| File | Content |
| :--- | :--- |
| [`1-scope-decisions-and-status.md`](1-scope-decisions-and-status.md) | goals, pipeline, decisions taken by default, differences from engine Section 26.4, what the compiler, VBF and VVM cannot express today |
| [`2-input-forms-and-front-end.md`](2-input-forms-and-front-end.md) | source, class, JAR and jmod inputs; pinned `javac`; the class-file reader; requirements of a future own source front end |
| [`3-class-files-constant-pool-and-verification.md`](3-class-files-constant-pool-and-verification.md) | class file structure, constant pool, attributes, descriptors, verification, operand stack elimination to SSA |
| [`4-loading-linking-and-initialization.md`](4-loading-linking-and-initialization.md) | closed world, class set, resolution, access control, preparation, class and interface initialization order, entry points |
| [`5-language-surface-lowering.md`](5-language-surface-lowering.md) | every construct of the JLS with its bytecode shape and lowering |
| [`6-bytecode-instruction-mapping.md`](6-bytecode-instruction-mapping.md) | all 202 instructions and the 3 reserved opcodes |
| [`7-objects-types-dispatch-strings-and-arrays.md`](7-objects-types-dispatch-strings-and-arrays.md) | type mapping, object layout, class records, inheritance, interfaces, dispatch, type tests, generics, boxing, strings, arrays, numerics |
| [`8-exceptions-and-traps.md`](8-exceptions-and-traps.md) | throwables, exception tables, `finally`, implicit exceptions, boundaries, traps |
| [`9-memory-management-and-references.md`](9-memory-management-and-references.md) | garbage collection on `$vmem`, roots, barriers, safepoints, reference objects, finalization, memory safety |
| [`10-concurrency-and-memory-model.md`](10-concurrency-and-memory-model.md) | Java memory model, atomics, monitors, platform and virtual threads, `java.util.concurrent`, mapping to Vetra async |
| [`11-invokedynamic-reflection-modules-and-patterns.md`](11-invokedynamic-reflection-modules-and-patterns.md) | `invokedynamic`, dynamic constants, lambdas, method and variable handles, reflection, annotations, modules, records, sealed types, patterns, `switch` |
| [`12-native-code-and-foreign-memory.md`](12-native-code-and-foreign-memory.md) | `native` methods, JNI, the Foreign Function and Memory API, the `vm_bridge` mode |
| [`13-standard-library-mapping.md`](13-standard-library-mapping.md) | how Java library calls resolve; coverage measured from the standard library ledger |
| [`14-vbf-emission-dcvbf-recovery-and-source-maps.md`](14-vbf-emission-dcvbf-recovery-and-source-maps.md) | sections, entities, canonical form, DCVBF records, source maps, proposals |
| [`15-determinism-security-and-error-codes.md`](15-determinism-security-and-error-codes.md) | determinism, security rules, diagnostics and error codes |
| [`16-verification-testing-and-conformance.md`](16-verification-testing-and-conformance.md) | verification layers, differential testing against a JDK, conformance plan |
| [`17-worked-examples.md`](17-worked-examples.md) | source, real `javap` listings, hand-written VBF text for four programs |
| [`18-requirements-ledger-and-open-questions.md`](18-requirements-ledger-and-open-questions.md) | requirement ledger, proposals, open questions with the defaults taken, build order |
| [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md) | the 64-bit word format of every lowered item, reused and proposed words, disagreements between documents, registry and workbook |

## Pipeline at a glance

```text
.java files ──(pinned javac, -proc:none)──┐
.class files ─────────────────────────────┤
.jar (vendored, hash pinned) ─────────────┼─> class set ─> class-file reader ─> verifier
.jmod (vendored, hash pinned) ────────────┘      (one method at a time after the declaration pass)
        ─> closed-world link (hierarchy, layouts, vtables, itables, init order)
        ─> per method: abstract interpretation ─> SSA with block parameters ─> Java checks, EH, GC roots
        ─> 64-bit word run ─> VBF writer (canonical) ─> core sections + PGLM/FTYP/FRIT ─> optional DCVBF recovery sections
        ─> vbf verify (checks 1..19) ─> VVM interpreter, JIT or AOT back end
```

## Related documents

[`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md) · [`../../../../engines/memory-safety.md`](../../../../engines/memory-safety.md) · [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) · [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) · [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md) · [`../../../vvm/15-jvm-comparison.md`](../../../vvm/15-jvm-comparison.md) · [`../../14-jdk-comparison.md`](../../14-jdk-comparison.md)
