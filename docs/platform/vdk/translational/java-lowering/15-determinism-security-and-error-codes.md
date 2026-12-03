# DETERMINISM, SECURITY AND DIAGNOSTICS

- **NOTE**: Status **DESIGN**. Engine Parts 24 (providers, PGX), 28 (errors) and [`../../../../conventions/error-handling-and-diagnostics.md`](../../../../conventions/error-handling-and-diagnostics.md).

## 1. Determinism

| Rule | Statement |
| :--- | :--- |
| inputs | the output is a function of: block and file bytes, vendored archive bytes, pin file, dialect, build options, engine and library version |
| `javac` | pinned by hash (launcher, `jrt` image listing, vendored library); explicit sorted file list; fixed options; empty environment |
| class order | binary name bytes; never archive, directory or hash map order |
| ids | VBF canonical traversal; interface numbers and class preorder follow it |
| timestamps, paths, user names | never enter the output; `SRCH` holds logical paths |
| initialization | order fixed by the program (file 4) |
| generated names | from content hashes |
| library behaviour | locale, charset, time zone data and line separator independent of the build host |
| floating point | strict operations; library transcendentals bit identical on all targets |
| check | two builds in different directories must be byte identical (`ERR_TRANSLATE_NONDETERMINISTIC`) |
| run time | identity hashes from a sequence counter; scheduling is not deterministic with more than one worker |

## 2. Security

| Id | Rule |
| :--- | :--- |
| JSEC-01 | no class is loaded, defined or fetched at run time; there is no remote class loading, no JNDI, no RMI |
| JSEC-02 | no deserialization of Java serial streams |
| JSEC-03 | no reflection by name; names present in data are never used for lookup |
| JSEC-04 | no annotation processors, compiler plugins, agents or build scripts run during translation; `javac` is the only external process for source input and runs without network, with a private output directory and bounded time and memory |
| JSEC-05 | archives are hostile input: bounded, path safe, pinned by hash; native code in archives is ignored |
| JSEC-06 | the class-file reader and verifier are fuzzed and refuse on any doubt; verification cannot be disabled |
| JSEC-07 | every library member with an external effect carries a capability checked at load (check 15) |
| JSEC-08 | no `Unsafe`, no forged references, no restricted foreign methods without an explicit grant |
| JSEC-09 | `vm_bridge` is off by default and always sandboxed |
| JSEC-10 | resource bounds: heap limit, stack depth, routine count; hash maps keep Java semantics, so collision flooding is limited by the tree bins of the reference algorithm |
| JSEC-11 | exception messages and class names in boundary errors are bounded and escaped |
| JSEC-12 | secrets: Java values never become `$secret`; a unit that passes secret data into Java needs an explicit declassification at the boundary |

## 3. Diagnostics

Existing members are used first: `ERR_TRANSLATE_FRONTEND_MISSING` ("java front end not installed: javac"), `..._VERSION_UNSUPPORTED`, `..._HASH_MISMATCH`, `..._CAPABILITY_MISSING`, `..._OFFLINE_ARTIFACT_MISSING`, `..._LOWERING_UNSUPPORTED` (construct outside the subset, unknown bootstrap), `..._LOWERING_FORBIDDEN` (reflection, serialization, dynamic loading), `..._MARSHAL_UNSUPPORTED`, `..._MARSHAL_LOSSY`, `..._LOWERING_EH_UNSUPPORTED`, `..._RECOVERY_ABSENT`, and the `TranslateError` members of the engine (`ERR_TRN_BLOCK_TYPE_ERROR` for `javac` diagnostics, `ERR_TRN_FOREIGN_EXCEPTION`). Error words are `0x00` band words: for example `E1-1018` is `0x00_000001_000003FA` and `E1-1019` is `0x00_000001_000003FB`.

**Proposed** Java members, in the free part of `PolyglotError` (`E1-1040..E1-1079`; this document takes only the upper half). They are not registered in `err.vrg`.

| Code | 64-bit word | Name | Raised when | File |
| :--- | :--- | :--- | :--- | :-: |
| `E1-1060` | `0x00_000001_00000424` | `ERR_TRANSLATE_JAVA_CLASS_FILE_MALFORMED` | format checking or static constraint failure; illegal flags; truncated or trailing bytes | 3 |
| `E1-1061` | `0x00_000001_00000425` | `ERR_TRANSLATE_JAVA_CLASS_VERSION_UNSUPPORTED` | major outside 52 to the dialect, or preview class file without permission | 3 |
| `E1-1062` | `0x00_000001_00000426` | `ERR_TRANSLATE_JAVA_VERIFICATION_FAILED` | type checking failure (class, method, offset) | 3 |
| `E1-1063` | `0x00_000001_00000427` | `ERR_TRANSLATE_JAVA_ARCHIVE_INVALID` | hostile or malformed JAR or jmod, limit exceeded while reading | 2 |
| `E1-1064` | `0x00_000001_00000428` | `ERR_TRANSLATE_JAVA_CLASS_UNRESOLVED` | referenced class missing from the class set | 4 |
| `E1-1065` | `0x00_000001_00000429` | `ERR_TRANSLATE_JAVA_LINKAGE_CONFLICT` | duplicate class, or a reference that would raise a linkage error on a JVM | 4 |
| `E1-1066` | `0x00_000001_0000042A` | `ERR_TRANSLATE_JAVA_SEALED_OR_NEST_VIOLATION` | permits list or nest membership inconsistent | 4 |
| `E1-1067` | `0x00_000001_0000042B` | `ERR_TRANSLATE_JAVA_MODULE_RESOLUTION` | unreadable or unexported reference, split package, missing module | 11 |
| `E1-1068` | `0x00_000001_0000042C` | `ERR_TRANSLATE_JAVA_BOOTSTRAP_ARGUMENT_INVALID` | listed bootstrap with arguments it does not accept, or cyclic dynamic constant | 11 |
| `E1-1069` | `0x00_000001_0000042D` | `ERR_TRANSLATE_JAVA_METHOD_HANDLE_NOT_CONSTANT` | handle or `VarHandle` not resolvable at translation | 11 |
| `E1-1070` | `0x00_000001_0000042E` | `ERR_TRANSLATE_JAVA_LIBRARY_MEMBER_UNMAPPED` | platform member without a mapping row | 13 |
| `E1-1071` | `0x00_000001_0000042F` | `ERR_TRANSLATE_JAVA_NATIVE_METHOD_UNBOUND` | `native` method without a binding | 12 |
| `E1-1072` | `0x00_000001_00000430` | `ERR_TRANSLATE_JAVA_FOREIGN_DESCRIPTOR_NOT_CONSTANT` | downcall symbol, descriptor or layout not constant | 12 |
| `E1-1073` | `0x00_000001_00000431` | `ERR_TRANSLATE_JAVA_LEGACY_INSTRUCTION` | `jsr`, `jsr_w` or `ret` | 6 |
| `E1-1074` | `0x00_000001_00000432` | `ERR_TRANSLATE_JAVA_MONITOR_UNSTRUCTURED` | monitor operations not properly nested | 3 |
| `E1-1075` | `0x00_000001_00000433` | `ERR_TRANSLATE_JAVA_MODULE_LIMIT_EXCEEDED` | VBF or `PGLM` limit exceeded by the class set | 14 |
| `E1-1076` | `0x00_000001_00000434` | `ERR_TRANSLATE_JAVA_ANNOTATION_PROCESSOR_REQUIRED` | sources need processor output | 2 |
| `E1-1077` | `0x00_000001_00000435` | `ERR_TRANSLATE_JAVA_ENTRY_POINT_INVALID` | no launchable or an ambiguous entry | 4 |
| `E1-1078` | `0x00_000001_00000436` | `ERR_TRANSLATE_JAVA_RUNTIME_UNAVAILABLE` | the program needs a runtime support feature that the selected target or release does not provide (for example the collector) | 9 |
| `E1-1079` | `0x00_000001_00000437` | reserved | - | - |

The slot width rule of the error conventions may require a different block shape (a separate `JavaTranslateError` enum with its own range, as the Python documents propose for their language); that is OQ-J09. Every diagnostic carries: language, block or class, method descriptor, bytecode offset, mapped source file and line when known, and the construct name.

## 4. Warnings

`finalize` override; `catch` of `StackOverflowError` (never runs); native libraries ignored in an archive; unreached members that would be refused; soft references (approximate policy).
