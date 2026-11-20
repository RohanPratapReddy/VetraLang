# zk_mpc_fhe: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 common types, tiers | subset | status codes and checks only |
| 2 error taxonomy | done | umbrella plus ZkProofError, MpcError, FheError codes from the doc bands |
| 3.1 to 3.3 transcript, Pedersen, sigma | blocked | needs Ristretto255 and Merlin over keccak wiring; stubs |
| 3.4 Bulletproofs | subset | bit width and range-fit checks |
| 3.5 to 3.8 KZG, Plonk, Groth16, FRI-STARK | blocked | needs pairings and big fields; stubs |
| 4.1 sessions, channels | blocked | needs sockets |
| 4.2 to 4.3 OT, garbled circuits | blocked | stubs |
| 4.4 secret sharing | subset | Shamir over p = 2^31 - 1 (split by polynomial evaluation, Lagrange reconstruction), additive sharing mod 2^64; VSS over a group blocked |
| 4.5 Beaver, SPDZ | subset | Beaver share arithmetic; MACs blocked |
| 4.6 to 4.7 threshold signing, DKG, PSI | blocked | stubs |
| 5.1 to 5.6 Paillier, BFV, CKKS, TFHE | subset | parameter floors, slot count, level rule; ciphertext arithmetic blocked |
