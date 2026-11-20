# vbf_verifier: status against docs/platform/vbf/13-verifier-rules-and-errors.md

The document was consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| atomic and vector operation typing, vector types (V2.01, V5.10, V12.05, V12.08, V12.22 to V12.25) | done (vetra/tests/platform/vbf/check_atomic_vector.vtra) |
| checks container, features, encoding, decl, ident, types, cfg, ssa, typing, opcode, canonical for the implemented sections and operations | done |
| consts and data (V6.01 to V6.10), global rows (V7.02, V7.03), float, pointer and conversion typing (V12.17 to V12.21), cref and gaddr | done |
| first-use order of constants and data blobs (canonical, doc 9 section 3.2) | open: types named by constants are ordered, the constant and blob order itself is not checked |
| V4.05 (resolution of imported entities against the imported module) | skipped offline, as the document allows |
| check 18 recovery (DCVBF) | blocked: belongs to platform/dcvbf |
| the safe level and canonical level split | done (the canonical argument) |
| resource limits (verification time and memory policy, V16.xx by policy) | subset: capacity limits only, no wall clock policy |
| error registry mapping (E9467 and the others) | blocked: the registered band is pending (R8-VBF-06); the record carries check and rule |
| rigorous tests (one mutated module per rule id, fuzzing, large modules) | open |
