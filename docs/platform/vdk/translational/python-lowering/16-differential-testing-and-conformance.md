# DIFFERENTIAL TESTING AGAINST CPYTHON AND CONFORMANCE PLAN

- **NOTE**: Status **DESIGN**; no test of this plan exists. Index: [`0-index.md`](0-index.md). Test naming follows the project rules (snake_case, no digits or hyphens in test case names).

## 1. Oracle

The oracle is the **pinned `.venv` interpreter**. For a program `P` and input `I`:

```text
 reference:  <py> -I P  < I     ->  (stdout bytes, stderr class and message, exit status, effect log)
 lowered:    translate P -> VBF; verify; run on interpreter and on compiled code  < I  -> same tuple
 pass:       tuples equal, except differences allowed by the DIFF list of the index, each declared by the test
```

| Comparison point | Rule |
| :--- | :--- |
| standard output | byte equal |
| escaping exception | class name and message equal; traceback text not compared unless recovery data and a key are supplied |
| returned values at the fusion boundary | equal by type and value; floats bit equal (NaN: both NaN) |
| listed transcendental functions | within 1 ulp |
| effects | files written (name and content), sleep ordering, in order |
| allowed difference | the test header names the DIFF id; an undeclared difference fails |
| refusal | expected code, node and span must match exactly |
| trap | an expected `DIFF-1` overflow must trap; any other trap fails |

## 2. Test layers

| Layer | Content | Runs without a lowering tool |
| :--- | :--- | :-: |
| T1 front end | record stream round trip; spans inside parents; refusal of untrusted malformed streams (fuzzed) | no |
| T2 symbols | engine symbol tables against `symtable` for the corpus | no |
| T3 typing | expected types and expected refusals | no |
| T4 word encoding | encode and decode word runs; regeneration of section bytes; rules of doc 18 Section 10; reserved payload escapes | no |
| T5 verifier | every emitted module passes checks 1 to 19 | no |
| T6 behaviour | differential programs per construct (Section 3) | no |
| T7 recovery | fidelity 0 to 2; strip keeps `core_hash` | no |
| T8 determinism | two builds, two directories, two hosts: identical bytes | no |
| T9 security | exploit corpus (Section 6) | no |
| T10 performance | recorded, not gated, until the first stage passes | no |

## 3. Behaviour programs (minimum set)

| Area | Required cases |
| :--- | :--- |
| integers | floor division and remainder for all sign pairs; shifts; power; overflow traps at each boundary; `int()` parsing errors; hash |
| floats | repr thresholds, signed zero, infinities, NaN truth and equality, `divmod`, round half even, mixed comparisons above 2^53 |
| strings | non ASCII indexing and slicing, formatting mini language, `split` variants, encode errors |
| containers | insertion order, mutation during iteration errors, aliasing, slices with negative steps, key equality of `1`, `1.0`, `True` |
| scoping | late binding closures, `nonlocal`, comprehension isolation, class scope visibility, unbound local |
| classes | MRO diamonds, `super` chains, properties, descriptors, dataclass options, enum lookup |
| patterns | every pattern node, guard failure after binding, sequence versus string |
| generators | `send`, `throw`, `close`, delegation, cleanup order, PEP 479 |
| async | ordering of ready tasks, `gather` failure, `TaskGroup` cancellation, timeouts, swallowed cancellation |
| exceptions | chaining, `finally` overriding, `except*` splitting and combining, notes |
| context managers | suppression, multiple items with a failing enter, `contextmanager` errors |
| imports | cycles, lazy import failure at first use, `__all__` |
| lifetime | deterministic `__del__`, `weakref` after `del`, refusal cases |
| threads | locked counters; free-threaded provider where available |

## 4. Corpus

| Source | Use |
| :--- | :--- |
| hand-written programs of Section 3 | gate |
| selected tests of the CPython test suite from the pinned installation (`Lib/test`) | only tests whose subject is in the accepted surface; they are run as differential programs, never copied into the repository |
| generated programs: a typed random program generator over the accepted grammar | continuous |
| the ledger rows marked built or subset | one behaviour test per mapped symbol (rule 3 of doc 12) |
| every refusal in this set | one negative test each |

## 5. Fuzzing

| Target | Method |
| :--- | :--- |
| provider output reader | mutated streams; no crash, no unbounded allocation |
| lowering | grammar-aware generation; oracle comparison; reducer on failure |
| word decoder | random words and mutated runs; fail closed |
| verifier | mutated modules |
| formatter and number parsing runtime | against the oracle with random values, including all binary64 exponent ranges |

## 6. Security cases

`eval` and `exec` in all spellings; `getattr` with runtime names; `__class__` walking; `pickle` and `marshal` loading; format string attribute access; module shadowing; environment variables attempting to pick the interpreter; a tampered payload hash; a payload index out of range; bidirectional characters; deeply nested source; huge literals; archive bombs through mapped modules.

## 7. Existing named tests

TE 26.12.9 names `py_numeric_and_generator_semantics_match_host` (host output `385 [2, 4] [0, 2, 4, 6]` and `3.5 3 -4 2 1180591620717411303424 0.30000000000000004 -3 -1`), the string and dictionary round trip test, the fused block examples, `py_eval_is_refused`, `py_dunder_getattr_is_untranslatable` and `py_pickle_is_refused`. They are the first gate. The second program prints `2**70`, which needs the `int1k` or big width: under the default width it must trap (DIFF-1). That conflict must be resolved in the test by an annotation (Q-PY-15).

## 8. Stages and acceptance

| Stage | Scope | Gate |
| :--- | :--- | :--- |
| S1 | front end, symbols, typing of the L1 subset, refusals | T1 to T3 |
| S2 | functions, `int`, `float`, `bool`, control flow; section bytes and word runs | T4, T5, T6 integers and floats, the examples of doc 15 Sections 1 and 2 |
| S3 | strings, containers, classes, exceptions, generators, patterns | T6 for those areas, T7 |
| S4 | async, threads, imports, library mapping | T6, T8 |
| S5 | `vm_bridge`, payloads, extensions, arrays | T9 |

A stage passes when all its tests pass on the interpreter **and** on compiled output, with zero undeclared differences.
