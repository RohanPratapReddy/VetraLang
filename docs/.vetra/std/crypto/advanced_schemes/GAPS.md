# advanced_schemes: gaps

## post quantum protocols (parts `post_quantum_core`, `post_quantum_errors`, `post_quantum_stubs`)

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 inventory, categories | done | tables as functions |
| 3 ML-KEM | subset | sizes by formula (ek, dk, ct, ss), size check; NTT, sampling, keygen, encapsulate blocked until keccak and constant-time lanes are wired |
| 4 ML-DSA | subset | sizes and context rule; signing blocked |
| 5 SLH-DSA | subset | twelve-set table by shape (six shapes), pk, sk, sig by formula; hash-based signing blocked |
| 6 FN-DSA | subset | sizes; Falcon needs floats |
| 7 hybrid KEMs | subset | code points, share sizes, component order; combiner blocked |
| 8 PQ HPKE | blocked | codepoints pending in the doc |
| 9 RSA | subset | key size floor only; bignum arithmetic blocked |
| 10 DSA | blocked | verify needs bignum |
| 11 ASN.1, X.509 entry | blocked | lives in x509_pki |
| 12 Noise | blocked | needs dh_ecc and symmetric wiring; stubs |
| 13 Double Ratchet, PQXDH | blocked | stubs |
| 14 TLS 1.3 sessions, age | blocked | stubs; see ssl_tls |

## zero knowledge, multi party and homomorphic schemes (parts `proof_computation_core`, `proof_computation_errors`, `proof_computation_stubs`)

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
