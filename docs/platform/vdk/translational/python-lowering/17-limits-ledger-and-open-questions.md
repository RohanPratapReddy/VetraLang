# LIMITS OF THE PRESENT TOOLS, REQUIREMENT LEDGER, PROPOSALS, DECISIONS AND OPEN QUESTIONS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

## 1. What cannot be expressed or done today

### 1.1 The compiler in the tree (`vetra/vdk/tools/vetrac/compl`, read on 2026-12-03; it is being changed by other work)

| Area | State | Effect on Python lowering |
| :--- | :--- | :--- |
| foreign front ends, translational stages | none; the translational engine module is a subset whose foreign stages answer "not implemented" | nothing in this set can run |
| polyglot sections `PGLM`, `FTYP`, `FRIT`, `FPAY`, foreign recovery records | not written (no occurrence in the compiler) | no manifest, no runtime imports, no payloads |
| 64-bit word runs | not emitted | doc 18 has no implementation |
| output | core VBF 2.0, DCVBF with its own recovery and tree sections | reusable writer for the core |
| wide integers | no `int1k` or big integer support found | only `int64` first |
| classes | single parent with virtual methods; static class members unsupported | multiple inheritance, class variables need work |
| closures | up to 32 captures | translation must refuse or box beyond it |
| decorators | on functions and methods, at most 8 | class decorators are done by the Python builder anyway |
| tuples, fields, type parameters, variants | at most 16, 96, 8, 1024 | same limits apply to lowered shapes |
| generators | coroutine stacks, not state structs | doc 7 form must be produced by the Python lowering itself |
| async | tasks on own stacks through runtime calls, not the `async.*` operations | the two schemes must be reconciled (Q-PY-13) |
| exceptions | kinds as hashes of names, no class hierarchy | Python's hierarchy needs class ids in the runtime |
| containers | `$list`, insertion-ordered `$dict`/`$set`, f-string formatting with specs, shortest float text | closest existing basis for the `frt_py_*` routines; behaviour must be re-tested against CPython |

### 1.2 VBF

| Id | Cannot express | Consequence |
| :-: | :--- | :--- |
| G-PY-01 | arbitrary precision integers | runtime handle only |
| G-PY-02 | managed allocation, write barriers, safepoints as operations | runtime imports |
| G-PY-03 | generator yield (`routine.yield` pending R8-VBF-13), thread spawn (`routine.spawn` pending) | state structs; `async.spawn` |
| G-PY-04 | channel operations pending | runtime library |
| G-PY-05 | class hierarchies and exception matching beyond a class value | tables in `DATA` plus tests |
| G-PY-06 | names in plain VBF versus names inside marshalled payloads | Q-PY-11 |
| G-PY-07 | stack maps for managed references in a portable module | lowering to machine code must derive them; no section states them |
| G-PY-08 | collection kind for an immutable map | flag proposal |
| G-PY-09 | tensor operations as VBF operations | runtime imports or `GRPH` |
| G-PY-10 | everything of VBF 2.4 and DCVBF 2.5 used here is itself pending convention and unimplemented | the whole polyglot part depends on it |
| G-PY-11 | the word-level gaps G-PY-W1 to W7 | doc 18 Section 9 |

### 1.3 VVM

The VBF executor of vvm document 37 is a design. Its stated subset does not cover (or its lowering refuses with `E9345`): complex operations `0x1D0` to `0x1E8`, saturating, overflow, carry, wide and rotate forms, `gep.byte`, the `memcpy` family, `switch`, `mul.wide` for 64 bits, `tailcall`, `invoke`, `resume`, `iconst.wide`, layout and target queries, domain operations, checked float forms, math extensions, streaming start.

| Id | Consequence for Python |
| :-: | :--- |
| G-PY-12 | without checked arithmetic (`*.ovf`), `invoke`, `resume` and `switch`, even the examples of doc 15 cannot run there |
| G-PY-13 | no statement of a single-threaded lane, of `frt.*` operations or of payload execution |

### 1.4 Ledgers and library

| Id | Gap |
| :-: | :--- |
| G-PY-14 | some module assignments of the standard library ledger look doubtful (doc 12 Section 5) |
| G-PY-15 | ledger status does not record behavioural equality with CPython |
| G-PY-16 | no `.venv` exists in the repository; the host interpreter is 3.14.4, so nothing about 3.15 was executed |
| G-PY-17 | the queued conversion tables under `.dmp/.conversion-tables/` do not exist yet |

## 2. Requirement ledger

All rows: status **DESIGN**, no test implemented.

| Id | Requirement | Doc | Test layer |
| :--- | :--- | :-: | :-: |
| REQ-PY-01 | pinned `.venv` provider, probe, offline, untrusted output | 1 | T1 |
| REQ-PY-02 | every syntax tree node accepted, lowered or refused with a code | 1, 3, 4 | T1, T6 |
| REQ-PY-03 | engine symbol tables equal reference scoping | 2 | T2 |
| REQ-PY-04 | static type for every value or refusal; no boxed universal value | 2 | T3 |
| REQ-PY-05 | late-binding closures and defaults evaluated once | 2 | T6 |
| REQ-PY-06 | left to right evaluation and single evaluation of targets | 3, 4 | T6 |
| REQ-PY-07 | checked integers, floor semantics, no silent wrap | 3, 6 | T6 |
| REQ-PY-08 | strict binary64, shortest round-trip text | 6 | T6 |
| REQ-PY-09 | code point string semantics, UTF-8 storage | 6 | T6 |
| REQ-PY-10 | insertion-ordered containers and mutation errors | 6 | T6 |
| REQ-PY-11 | closed-world class builder with C3 linearisation | 5 | T6 |
| REQ-PY-12 | static attribute resolution and descriptor priority | 5 | T6 |
| REQ-PY-13 | closed decorator and metaclass handling | 5 | T3, T6 |
| REQ-PY-14 | every special method mapped or refused | 5 | T6 |
| REQ-PY-15 | all pattern kinds with reference binding order | 4 | T6 |
| REQ-PY-16 | generator protocol including `send`, `throw`, `close`, delegation | 7 | T6 |
| REQ-PY-17 | coroutines, tasks, cancellation, groups | 7 | T6 |
| REQ-PY-18 | exception chaining, `finally`, `except*` | 7 | T6 |
| REQ-PY-19 | no unwinding across the fusion boundary | 7 | T6 |
| REQ-PY-20 | deterministic drop; no observable nondeterministic finalisation | 8 | T6 |
| REQ-PY-21 | collector with exact roots for the shared arena | 8 | T5, T6 |
| REQ-PY-22 | memory safety independent of annotations and of threads | 8 | T9 |
| REQ-PY-23 | static import graph including lazy imports | 9 | T6 |
| REQ-PY-24 | no unrestricted or remote dynamic code | 9 | T9 |
| REQ-PY-25 | capability declared for every outside effect | 9 | T9 |
| REQ-PY-26 | every CPython instruction accounted for | 10 | script check |
| REQ-PY-27 | extensions only through replacement, C library or interpreter | 11 | T9 |
| REQ-PY-28 | library symbols usable only with a behaviour test | 12 | T6 |
| REQ-PY-29 | all output as 64-bit words with defined classifiers | 18 | T4 |
| REQ-PY-30 | word run and section bytes are mutually derivable | 18 | T4 |
| REQ-PY-31 | single-threaded lane per event loop in the scheduler | 7 | T6 |
| REQ-PY-32 | only existing VBF operations and section kinds, others as proposals | 13, 18 | T5 |
| REQ-PY-33 | source map and recovery records without names in plain VBF | 13 | T7 |
| REQ-PY-34 | byte-identical builds | 9 | T8 |
| REQ-PY-35 | differential test against the pinned reference before a feature counts as done | 16 | T6 |

## 3. Proposals (nothing here is allocated or registered)

| Id | Proposal | Doc |
| :--- | :--- | :-: |
| P-PY-01 | `vetra translate --explain` prints level and storage class per function and site | 0 |
| P-PY-02 | `vetra translate provider setup python` | 1 |
| P-PY-03 | `PGLM` dialect `315` | 1 |
| P-PY-04 | descriptor option equivalent to `-O` | 1 |
| P-PY-05 | `locals()` snapshot for a frozen name set; (05b) inlined validating `__setattr__` | 2, 5 |
| P-PY-06 | Python-visible fixed width annotations (`vetra.int32`, `vetra.int1k`, `vetra.wrapping_int64`) | 2, 6 |
| P-PY-07 | `$int_width: big` | 6 |
| P-PY-08 | `$arrays: tensor` opt-in | 11 |
| P-PY-09 | `rt_id` numbering of the existing `frt_py_*` table | 13 |
| P-PY-10 | immutable-map flag in `FTYP` | 13 |
| P-PY-11 | new `frt_py_*` names and families | 13 |
| P-PY-12 | further `EMHT` idioms | 13 |
| P-PY-13 | Python `RFRC` items `0x24` to `0x28` | 13 |
| P-PY-14 | error enum `PythonLoweringError`, `E1-2200..E1-2279` | 14 |
| P-PY-20 | operation words: classifier `0x20`, sub-domain `0x010C` | 18 |
| P-PY-21 | extension words and rule W-IMM | 18 |
| P-PY-22 | `0x81` section codes 8 `RFMP`, 9 `RFRC`, 10 `RFNM` | 18 |
| P-PY-23 | `py.rec` row records `0x010C2000..0x010C2003` | 18 |

## 4. Decisions taken by default

| Id | Decision | Alternative | Why this one |
| :-: | :--- | :--- | :--- |
| D-PY-01 | `.venv` provider | pinned `PATH` interpreter | owner decision in the project queue |
| D-PY-02 | `ast` front end, own symbol tables | own parser now | exact fidelity, small, matches TE |
| D-PY-03 | surface 3.15, minimum 3.12.0 | 3.14 only | task asks for the latest release |
| D-PY-04 | lower from the tree | from bytecode | bytecode is unstable between versions and loses structure |
| D-PY-05 | no boxed universal value | an object tier | TE 23.2.4 |
| D-PY-06 | checked `int64` | automatic big integers | TE 26.12; predictable cost |
| D-PY-07 | four storage classes with a collected shared arena | reference counting | memory-safety engine |
| D-PY-08 | one lane per event loop | parallel tasks | Python programs depend on it |
| D-PY-09 | annotations checked, never trusted | trust annotations | safety |
| D-PY-10 | no dynamic code natively | opt-in evaluator | task and PGX rules |
| D-PY-11 | new error sub-range | extend `E1-1040..1079` | those slots are claimed by sibling sets |
| D-PY-12 | non-constant defaults supported | refuse (TE 26.12.3) | reproducible exactly by one evaluation at definition |
| D-PY-13 | emit word runs, derive section bytes | replace the byte encoding | keeps the defined hashes and verifier |
| D-PY-14 | word identity masks the header | header always zero | owner word rule needs header attributes |
| D-PY-15 | library symbols need a behaviour test | trust ledger status | ledger does not claim equality |

## 5. Open questions for the owner

| Id | Question | Default in force |
| :-: | :--- | :--- |
| Q-PY-01 | where is a word run stored in a VBF file, and is it ever the hashed form (replacing `FLOW` bytes)? | derived view, bytes hashed |
| Q-PY-02 | may `0x20`-`0x24` words carry non-zero headers? | yes, identity masks them |
| Q-PY-03 | one shared word sub-domain for VBF operations instead of one per language set? | per language (`0x010C`), merge later |
| Q-PY-04 | add a tagged two-form `int` that grows beyond 64 bits? | no |
| Q-PY-05 | which of `0x25` readings is right (keyword registry or reserved)? | reserved, unused |
| Q-PY-06 | should `.venv` replace `PATH` resolution in TE 26.12.2 and VBF32 pins? | yes, as doc 1 |
| Q-PY-07 | support user metaclasses through a translation-time interpreter? | no |
| Q-PY-08 | strings with lone surrogates natively? | no |
| Q-PY-09 | a restricted expression evaluator? | no |
| Q-PY-10 | emulate the CPython C API? | no |
| Q-PY-11 | may payloads (which contain names) sit in a plain VBF module? | yes, reported |
| Q-PY-12 | other implementations (PyPy) as provider? | no |
| Q-PY-13 | which async and generator scheme is normative: `async.*` and state structs, or the compiler's task stacks? | VBF operations and state structs |
| Q-PY-14 | accept the `$arrays: tensor` opt-in at all, or keep arrays in `vm_bridge`? | opt-in, later stage |
| Q-PY-15 | change the TE 26.12.9 host test that needs `2**70` to use an explicit wide type? | yes |
| Q-PY-16 | adopt `$gil` meanings for `native_transpile` (doc 8 Section 7.2) given TE 6 defines them for the interpreter? | yes |
| Q-PY-17 | the translational engine questions already queued (block syntax, kinds and operation numbers, error band, pivot) remain open and this set follows the current documents | unchanged |
