# seal_verify: gaps against docs/platform/seal/6 and 10

| Section | State |
| :--- | :--- |
| 2 V1 locate and frame | subset: container at offset 0 of the buffer; trailer search and host sections (PE, ELF, Mach-O) not built |
| 2 V2 suite and format | done (major, suite id, min suite, algorithm ids) |
| 2 V3 canonical manifest | done for the written tags; limits of strings (UTF-8 check) not checked |
| 2 V4 scope and policy | subset: scope bits only; `seal.yml` floor and ceiling and the mode check are not built |
| 2 V5 signature | done for role 1 (strict verify, key validation, small order refused); required roles from policy, countersignature roles 2 .. 4 not checked |
| 2 V6 trust | subset: direct trust entry with scope and validity; certified keys through VC chains blocked on platform/vc (stub in seal_keystore); notary time not used |
| 2 V7 revocation | subset: revoked flag in the trust entry; revocation lists and freshness (`seal.revocation`) not built |
| 2 V8 rollback, expiry | done against the store mark and `not_after` |
| 2 V9 requirements | done: VBF major 2, payload kind 1, feature bits, min runtime, portable section present; DCVBF (kind 3, bit 12) refused |
| 2 V10 ciphertext integrity | done for every stored section |
| 2 V11, V12 recipient, wrap, commitment | done for suite 1; group keys (`GROUP_KEY` flag) not built |
| 2 V13 segments and plaintext hash | done for the VBF section; other kinds are not opened |
| 2 V14 inner verification | subset: the three agreeing values are manifest against module header (core hash, full hash when bound, required features, raw size, major); recomputing `core_hash` and `full_hash` from the plaintext, the interface hash, the ratio cap with VLZ decoding and the VBF verifier at the safe level are blocked on platform/vbf (vbf_hashes, vbf_verifier) |
| 2 V15 post rebuild semantics | blocked: needs lowering and linking (agent) |
| 3 gates | done as report state (see INTERFACES.md) |
| 4 asynchronous pipeline, 5 orders, cache, prefetch | not built (strict order only) |
| 6 TOCTOU, 7 debugger and grants, 8 checkpoints, JIT | not built |
| 9 SealError | done (seal_design/errors); causes are not carried (one code, one check number) |
| 10 plugins, native libraries, reproducible builds | not built |
| 10 conformance, failure modes (doc 10) | the cases of docs 9 section 10 rows 1 to 7 and 10 are covered by the small suite; rows 8, 9, 11 and the conformance matrix are for the final pass |

Rigorous tests still to write: one case per check and per error in the order table, row 8 (untrusted), row 9 (different key with fresh commitment), row 11 (header hash differs), expiry, rollback, revoked, feature bits, min runtime, uniform failure of V12 and V13, no plaintext remains after failure, fuzzed tampering of every byte.
