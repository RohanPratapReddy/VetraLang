# VERIFICATION, DIFFERENTIAL TESTING AND CONFORMANCE

- **NOTE**: Status **DESIGN**. No test exists yet. Test code is `.vtra` (owner rule); harness glue uses `sh` and `awk`. Test names are snake_case without digits or hyphens.

## 1. Verification layers

| Layer | Checks | When |
| :--- | :--- | :--- |
| input | pins, archive rules, class format | reading |
| JVM verification | type checking, structured monitors | before lowering each method |
| lowering invariants | SSA well formed, every throw path present, every live reference rooted at safepoints, every shared access atomic | `$dev` and test builds assert them |
| word run | every head word is an existing identity or a listed proposal; operand counts match templates; `$start`/`$end` balanced; `0xFFFFFFFE`/`0xFFFFFFFF` only as delimiters; no reserved classifier | always |
| word and byte equality | `FLOW` decodes to the same word run | always |
| VBF verifier | checks 1 to 19, canonical level | always |
| registry guard | reused words still carry the expected names; proposed words are still unallocated | test |

## 2. Differential testing against a JDK

| Item | Rule |
| :--- | :--- |
| oracle | the host JDK (observed: 25.0.5) running the same class files with `-Xint` and with the default JIT; `javap -c -v` as the reader oracle |
| compared | standard output bytes, exit status, thrown class name and message at the boundary, checksums of final heap-visible results printed by the program |
| excluded | stack traces, identity hashes, timing, multi-threaded interleavings (see litmus) |
| modes | VBF interpreter, JIT, AOT: three results must agree with the oracle |
| corpus | hand-written programs per construct of file 5 and per instruction of file 6; generated programs (random expression and control flow generators for integer, long, floating and conversion semantics); class files produced by an assembler of our own for shapes `javac` never emits (stack permutations, irreducible flow, overlapping handlers) |
| invalid corpus | mutated class files and archives: the reader must reject what `java -Xverify` rejects, or reject more with a Java error code |
| minimization | failing class files are reduced and kept |
| host limits | tests that need a JDK newer than the host (dialects 26 and 27) report SKIP, never pass |

## 3. Conformance plan

| Stage | Content | Exit criterion |
| :-: | :--- | :--- |
| C1 | class-file reader against `javap` over all classes of the host `java.base` (read only, nothing translated) | all parse; field by field equality of a printed listing |
| C2 | verifier agreement over the same set and the invalid corpus | no acceptance of a rejected class |
| C3 | integer and floating semantics, control flow, arrays | differential corpus green |
| C4 | objects, dispatch, exceptions, initialization order | order tests print the same sequence |
| C5 | strings, boxing, lambdas, records, switches | green |
| C6 | collector under stress (collect at every safepoint) | no difference, no verifier or memory fault |
| C7 | concurrency: monitor, volatile, final field, publication litmus tests with outcomes allowed by JLS 17 listed in the test | only allowed outcomes over many runs and with the deterministic scheduler |
| C8 | determinism: two builds, two directories, shuffled archive order | byte identical |
| C9 | DCVBF: strip equality, recompile check, tier access | pass |

The official compatibility test suite of the platform is licensed and is not used; no claim of Java compatibility may be made, only "the supported subset passes these tests".

## 4. Engine tests restated

| Engine test (26.4.9) | Expectation under this folder |
| :--- | :--- |
| `java_sum_sq_typed_core` | result 55; level 2 (runtime assisted), since allocation and strings use runtime support |
| `java_array_bounds_traps` | **changed**: `ArrayIndexOutOfBoundsException`, at the boundary `Err(Managed)`, not a trap (JD-07, OQ-J02) |
| `java_idiv_zero_converted` | `Err(Managed ArithmeticException)` |
| `java_min_div_minus_one` | result `MIN` |
| `java_forname_refused` | `E1-1019` (`0x00_000001_000003FB`) |
| `java_vm_absent_vm_bridge` | `E1-1000` (`0x00_000001_000003E8`) |

## 5. New test names (requirement mapping in file 18)

`java_reader_rejects_truncated_class`, `java_reader_rejects_hostile_archive`, `java_verifier_rejects_bad_stack_map`, `java_legacy_subroutine_refused`, `java_stack_permutations_match`, `java_shift_counts_masked`, `java_float_to_int_saturates`, `java_nan_comparisons_match`, `java_class_init_order_matches`, `java_class_init_failure_matches`, `java_interface_default_dispatch`, `java_array_store_check_throws`, `java_finally_paths_match`, `java_null_receiver_throws`, `java_string_literals_interned`, `java_integer_cache_identity`, `java_lambda_capture_matches`, `java_record_methods_match`, `java_pattern_switch_matches`, `java_unknown_bootstrap_refused`, `java_reflection_refused`, `java_gc_stress_every_safepoint`, `java_monitor_released_on_throw`, `java_final_field_publication_litmus`, `java_words_use_registry_identities`, `java_words_no_reserved_classifier`, `java_words_match_flow_bytes`, `java_build_is_reproducible`, `java_recovery_strip_keeps_core_hash`.
