# REQUIREMENT LEDGER, PROPOSALS, OPEN QUESTIONS AND BUILD ORDER

- **NOTE**: Status of every requirement: **design** (nothing built). Tests are the names of [`16-verification-testing-and-conformance.md`](16-verification-testing-and-conformance.md).

## 1. Requirements

| Id | Requirement | File | Test | Status |
| :--- | :--- | :-: | :--- | :--- |
| JVL-001 | read class, JAR and jmod inputs from pinned sources only, rejecting hostile archives | 2 | `java_reader_rejects_hostile_archive` | design |
| JVL-002 | compile source with the pinned `javac`, no processors, no network | 2 | `java_vm_absent_vm_bridge`, `java_build_is_reproducible` | design |
| JVL-003 | accept majors 52 to the dialect; refuse preview without permission | 3 | `java_reader_rejects_truncated_class` | design |
| JVL-004 | verify every method by type checking | 3 | `java_verifier_rejects_bad_stack_map` | design |
| JVL-005 | eliminate the operand stack into minimal SSA | 3 | `java_stack_permutations_match` | design |
| JVL-006 | map all 202 instructions; refuse subroutines | 6 | `java_legacy_subroutine_refused` | design |
| JVL-007 | resolve all references at translation | 4 | `java_class_init_order_matches` | design |
| JVL-008 | JLS initialization order and failure semantics | 4 | `java_class_init_failure_matches` | design |
| JVL-009 | object layout, dispatch and type tests | 7 | `java_interface_default_dispatch`, `java_array_store_check_throws` | design |
| JVL-010 | exact integer, shift, division and floating semantics | 7 | `java_shift_counts_masked`, `java_float_to_int_saturates`, `java_nan_comparisons_match` | design |
| JVL-011 | implicit exceptions are catchable | 8 | `java_null_receiver_throws`, `java_finally_paths_match` | design |
| JVL-012 | precise collection with shadow roots and barriers | 9 | `java_gc_stress_every_safepoint` | design |
| JVL-013 | no data race becomes undefined behaviour | 10 | `java_final_field_publication_litmus` | design |
| JVL-014 | monitors released on every path | 10 | `java_monitor_released_on_throw` | design |
| JVL-015 | closed bootstrap list | 11 | `java_unknown_bootstrap_refused`, `java_lambda_capture_matches`, `java_record_methods_match`, `java_pattern_switch_matches` | design |
| JVL-016 | reflection, serialization and dynamic loading refused | 11, 15 | `java_reflection_refused` | design |
| JVL-017 | native code only through explicit static bindings | 12 | (to be named with the binding format) | design |
| JVL-018 | every platform member mapped or refused | 13 | `java_string_literals_interned`, `java_integer_cache_identity` | design |
| JVL-019 | deterministic canonical modules; recovery strippable | 14, 15 | `java_build_is_reproducible`, `java_recovery_strip_keeps_core_hash` | design |
| JVL-020 | every lowered item defined as 64-bit words; no reserved classifier; proposals never presented as allocated | 19 | `java_words_use_registry_identities`, `java_words_no_reserved_classifier`, `java_words_match_flow_bytes` | design |

## 2. Proposals (none allocated)

| Id | Proposal |
| :--- | :--- |
| JP-W1 | operation words in classifier `0x20`, sub-domain `0x0104`, for VBF operations without a registry word (file 19 Section 5) |
| JP-W2 | operand word framing under the `CONT` bit (file 19 Section 6) |
| JP-W3 | `0x81` section codes 8 `RFMP`, 9 `RFRC`, 10 `RFNM` (shared with the sibling language sets) |
| JP-01 | VBF reference-map section |
| JP-02 | Java `RFRC` items `0x26` to `0x2D` |
| JP-03 | new `frt_java_*` imports without claimed `rt_id` |
| JP-04 | canonical class listing as `RFBL` text for binary-only input |
| JP-05 | add data relocations to the uid discovery scan (until then `KEEP`) |
| JP-06 | raise or segment the 4096-block limit of `PGLM` |
| JP-07 | a catchable form of stack exhaustion for managed languages |
| JP-08 | codes `E1-1060` to `E1-1079` (file 15) |
| JP-09 | meaning of `PGLM.dialect` for Java: feature release number |

## 3. Open questions and the defaults taken

| Id | Question | Default |
| :--- | :--- | :--- |
| OQ-J01 | keep the `java_vm` provider and `vm_bridge`, given the older "no JVM bridge" wording? (also engine Part 30.1 question 5 and the queued owner list) | keep only as an explicit, experimental, sandboxed opt-in; never used for lowering; descriptor imports keep "no JVM bridge" |
| OQ-J02 | out-of-bounds and division by zero: catchable exceptions rather than traps (changes an engine test)? | exceptions |
| OQ-J03 | ship the platform surface as Vetra code, or translate JDK class files (license, size)? | Vetra code |
| OQ-J04 | lazy class initialization versus PGX-11 | lazy in whole programs; init phase first in fused blocks |
| OQ-J05 | linkage errors at translation instead of at run time | translation time |
| OQ-J06 | evaluate constant `MethodHandles.lookup` chains (needed for `VarHandle` and the foreign API) | no (refused) until confirmed |
| OQ-J07 | extend the bootstrap list beyond the two of engine 26.4.1 | yes, the list of file 11 |
| OQ-J08 | move `java.lang.invoke`, `java.lang.foreign` and related ledger rows into scope | leave; treat as refused |
| OQ-J09 | error members inside `PolyglotError` or a separate enum | `E1-1060..E1-1079` |
| OQ-J10 | accept vendored class files older than the engine minimum 65 | yes, from 52 |
| OQ-J11 | own Java source front end | not planned |
| OQ-J12 | default arena limit and collector tuning surface | 256 MiB per fused block |
| OQ-J13 | reproduce unspecified behaviour of the reference JDK (`HashMap` order, record hash) | yes where cheap |
| OQ-J14 | strings with compact storage | later |
| OQ-J15 | `assert` default per profile | on in `$dev`, off in `$release` |
| OQ-J16 | `System.exit` inside fused blocks | refused |
| OQ-J17 | `strictfp`-style determinism of `Math` transcendentals (same as `StrictMath`) | yes |
| OQ-J18 | maximum module size strategy for large applications | one module first; segmentation needs JP-06 |
| OQ-J19 | shadow roots now or wait for reference maps | shadow roots |
| OQ-J20 | merge the language-neutral proposed operation words and the operand word framing of all language folders into one | propose merge; Java uses `0x0104` until then |
| OQ-J21 | is the 64-bit word run the stored form of function bodies, or a transport form beside `FLOW`? | beside; `FLOW` is stored |
| OQ-J22 | `0x25` classifier: keyword registry (`vbf/6`) or reserved (registry, workbook, `vbf/3`, `vbf/9`) | reserved |
| OQ-J23 | values of the `$start`/`$end` `kind` field | 0 container, 1 loop, 2 conditional |

## 4. Build order

| Step | Deliverable | Depends on |
| :-: | :--- | :--- |
| 1 | VBF polyglot sections, extension opcodes and check 19 in the VBF tools | VBF 32 |
| 2 | owner decisions JP-W1 to JP-W3 and the word encoder/decoder with the registry guard | file 19 |
| 3 | class-file reader and verifier; stages C1, C2 | - |
| 4 | SSA construction and instruction lowering without objects; stage C3 | 1, 2, 3 |
| 5 | linker, layouts, dispatch, initialization, exceptions; stage C4 | 4 |
| 6 | allocation, shadow roots, non-collecting arena, then the collector; stage C6 | 5 |
| 7 | library wave 1, bootstraps; stage C5 | 5, 6 |
| 8 | monitors and threads; stage C7 | 6 |
| 9 | recovery and source maps; stages C8, C9 | 4 |
| 10 | fused blocks and the `javac` provider; engine tests | 7 |
