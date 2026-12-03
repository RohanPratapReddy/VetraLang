# 11. Verification and conformance

## 11.1 Checks on every translation

| Order | Check |
| :-: | :--- |
| 1 | provider pin, version, hash, probe |
| 2 | provider facts: schema of every node kind, no unknown kind |
| 3 | layout probe: sizes, alignments, offsets, enum values equal the provider's (generated `_Static_assert` unit) |
| 4 | per function: SSA verifier (dominance, types, edges, canonical order) |
| 5 | word-form verifier: classifier in the allowed set, no reserved payload, operand count matches the template, header values legal, scopes balanced |
| 6 | transcoding equivalence: byte form from word form, decoded back, equals the word form |
| 7 | VBF verifier checks 1 to 17, 18 (DCVBF) and 19 (polyglot, V19.01 to V19.44) at canonical level |
| 8 | recovery rules VR-20 to VR-26 when recovery is present |

## 11.2 Differential testing

| Axis | Method |
| :--- | :--- |
| oracle | each test program is built by pinned gcc **and** clang at `-O0` and `-O2` with sanitizers (`-fsanitize=undefined,address`) and run; only programs on which all four agree and no sanitizer fires are oracle programs |
| comparison | exit status, standard output, standard error, written files; floating output with a stated tolerance only where a library function is involved |
| profiles | translated `$dev` and `$release`; `$dev` must trap on every program that the sanitizer rejects for a class listed as "trap" in chapter 4 |
| generated programs | Csmith and YARPGen style generators for C; own template and class generator for C++ |
| ABI | for every aggregate shape of a generated corpus, a caller built by the oracle calls a translated callee and the reverse (translational-engine 18.6) |
| exceptions | event traces (constructors, destructors, handlers) compared line by line |
| atomics and threads | litmus tests; outcomes must be a subset of the outcomes the C++ model allows |
| reduction | a mismatch is reduced automatically and kept as a regression fixture |
| determinism | two hosts, two directories, shuffled environment: identical bytes |
| negative | one program per refusal row, asserting the exact error word and location |
| fuzzing | JSON reader, word decoder, record decoders |

## 11.3 Conformance plan

| Stage | Content | Exit criterion |
| :--- | :--- | :--- |
| S0 | word writer, word verifier, transcoder over hand-written functions | round trip over every operation family |
| S1 | provider driver, JSON reader, layout probes | all probes pass on the C sample corpus |
| S2 | C scalar core: expressions, statements, functions, globals | example 12 C golden; 1000 generated programs agree |
| S3 | C aggregates, bit-fields, pointers, strings, libc bridge, varargs | `gcc.c-torture/execute` subset list passes; every refusal has a test |
| S4 | C atomics, threads, vectors; `RFBL`/`RFMP`/`RFNM`/`RFRC` | litmus tests; recovery round trip |
| S5 | C++ without exceptions: classes, templates, dispatch, lambdas | example 12 class tests; ABI corpus |
| S6 | C++ exceptions, RAII, RTTI, coroutines, static initialisation | trace tests |
| S7 | translated library headers; modules; C++23 items | pinned library test subset |
| S8 | extended items (virtual bases, other targets) | their own layout differential tests |

Public suites (compiler test suites of the pinned toolchains, library test suites) are used under their licences as inputs only and are not copied into the tree. Progress is reported per row of chapters 2 and 5: a construct is `B` or enabled `X` only with a passing positive test, a negative test where a sub-form is refused, and a golden listing.

## 11.4 Tasks recorded by this document

| Id | Task |
| :--- | :--- |
| CCL-T01 | turn chapter 12 into golden files checked by the verifier |
| CCL-T02 | repeat the 64-bit collision check against all language sets before allocation |
| CCL-T03 | generate the library mapping table from the ledger |
| CCL-T04 | SHA-256 cache key in the translational module |
