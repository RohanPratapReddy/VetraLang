# vbf_verifier: status against docs/platform/vbf/13-verifier-rules-and-errors.md

The document was consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| checks container, features, encoding, decl, ident, types, cfg, ssa, typing, opcode, canonical for the implemented sections and operations | done |
| V4.05 (resolution of imported entities against the imported module) | skipped offline, as the document allows |
| check 18 recovery (DCVBF) | blocked: belongs to platform/dcvbf |
| the safe level and canonical level split | done (the canonical argument) |
| resource limits (verification time and memory policy, V16.xx by policy) | subset: capacity limits only, no wall clock policy |
| error registry mapping (E9467 and the others) | blocked: the registered band is pending (R8-VBF-06); the record carries check and rule |
| rigorous tests (one mutated module per rule id, fuzzing, large modules) | open |
