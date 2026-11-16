# seal: overview of the build state

Per module files: `<module>/INTERFACES.md` and `<module>/GAPS.md`. Summary against docs/platform/seal/1 to 10:

| Doc | Module | State |
| :--- | :--- | :--- |
| 1, 2 | seal_design | done for suite 1 (errors, key schedule, wrap, segments) |
| 3 | seal_container | done for one section, one signature, one recipient; worked example reproduced byte for byte |
| 4, 8 | seal_keystore, seal_hardening | subset (in memory) and stubs |
| 5 | seal_cli | stub (toggles only) |
| 6, 10 | seal_verify | V1 .. V14 done as in seal_verify/GAPS.md; V14 recomputation and V15 blocked on VBF and the agent |
| 7 | seal_rematerialize | state machine and journal model; OS parts blocked |
| 9 | tests/platform/seal | worked example and four negative cases (plus scope, flags mirror, gate) |

Dependencies: `std/crypto` (symmetric, dh_ecc, hash_kdf, crypto_core), `std/core/hash` (SHA-256 core, CRC-32C, byte helpers). `platform/vbf` and `platform/vc` are not imported yet: the payload is opaque bytes plus the header words and four hash fields; the chain check is a stub.
