# advanced_schemes: gaps

Status words: `done`, `subset`, `blocked` (with the exact reason). The sub-modules `lattice_kem`, `lattice_sign`, `hash_sign`, `hybrid_kem`, `group_proofs` have their own INTERFACES.md; test sources: docs/.vetra/tests/stdlib/crypto/advanced_schemes/README.md. Requests to the language are in docs/std/language-feature-requests.md (section "advanced schemes stub removal").

## post quantum protocols (parts `post_quantum_core`, `post_quantum_errors`, `post_quantum_stubs`, `lattice_kem`, `lattice_sign`, `hash_sign`, `hybrid_kem`)

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 inventory, categories | done | tables as functions |
| 3 ML-KEM | done | keygen, encapsulate, decapsulate (implicit rejection), key checks; three sets; equal to openssl for keys, ciphertexts and rejection secrets (51 checks) |
| 4 ML-DSA | done | keygen, sign (deterministic and hedged, context), verify with strict hint decoding; three sets; equal to openssl for keys and all three signature kinds. Pre-hash HashML-DSA and the external mu interface are not built |
| 5 SLH-DSA | done | all six parameter sets in both the SHAKE and SHA-2 families; keys of all twelve sets and signatures of the fast sets equal to openssl; small-signature sets sign in minutes (run by hand with `gen_hash_sign.sh sign_slow`); HashSLH-DSA pre-hash is not built |
| 6 FN-DSA | blocked | Falcon signing needs binary64 FFT sampling in constant time; no floating point in `$const_time` code (request recorded). Sizes only (`pq_fndsa_*` in the core part); `pq_fndsa_keygen/sign/verify` still answer `ERR_PQ_NOT_IMPLEMENTED` |
| 7 hybrid KEMs | subset | X25519MLKEM768 (group 0) built and checked against its components; SecP256r1MLKEM768 and SecP384r1MLKEM1024 answer `ERR_PQ_HYBRID_GROUP_UNSUPPORTED`: there is no NIST curve key agreement in primitives (P-256 and P-384 point arithmetic over `bn_*` is not written) |
| 8 PQ HPKE | blocked | the code points of the KEM and KDF ids are pending in the document (`pq_hpke_seal/open` answer `ERR_PQ_NOT_IMPLEMENTED`) |
| 9 RSA | subset | key size floor only; 2048 bit arithmetic needs more than 16 limbs (request recorded) |
| 10 DSA | blocked | verify needs 2048 bit modular arithmetic |
| 11 ASN.1, X.509 entry | blocked | lives in x509_pki |
| 12 Noise | blocked | handshake patterns over X25519, ChaCha-Poly and SHA-256 are writable but have no vector source on the host; stubs |
| 13 Double Ratchet, PQXDH | blocked | stubs |
| 14 TLS 1.3 sessions, age | blocked | stubs; see ssl_tls (another wave) |

Constant time notes: the ML-KEM and ML-DSA ring arithmetic uses multiply-and-shift reduction with masked corrections; ML-DSA rounding divides by 2 gamma2 through a reciprocal multiply; rejection sampling branches on values derived from public seeds (ML-KEM matrix, ML-DSA matrix) or on secret-derived accept flags as FIPS 204 specifies (ExpandS, the signing loop). `$const_time` and `$secret` qualifiers are used by the shared `ct` helpers; the lattice functions themselves are ordinary language-level-one functions with masks and wipes (the compiler cannot prove more, see core GAPS.md).

## zero knowledge, multi party and homomorphic schemes (parts `proof_computation_core`, `proof_computation_errors`, `proof_computation_stubs`, `group_proofs`)

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 common types, tiers | subset | status codes and checks |
| 2 error taxonomy | done | umbrella plus ZkProofError, MpcError, FheError codes |
| 3.1 transcript | subset | Shake256 backend (cSHAKE256 "Vetra.ZK.Transcript.v1") only; Merlin/Strobe and Blake3 backends not built |
| 3.2 Pedersen commitments | subset | commit, open, homomorphism on ristretto255 (checked against the RFC 9496 vectors); the second generator is try-and-increment over SHAKE256 (document: Elligator-squared); vector Pedersen not built |
| 3.3 sigma protocols | done | Schnorr, DLEQ, one-of-two OR with strict decoding, rejection of identity and non canonical values |
| 3.4 Bulletproofs | subset | bit width and range-fit checks; the inner product argument is not built |
| 3.5 to 3.8 KZG, Plonk, Groth16, FRI-STARK | blocked | KZG, Plonk and Groth16 need a pairing friendly curve (BN254 / BLS12-381 field tower, Miller loop, final exponentiation) and 254 to 381 bit modular arithmetic at usable speed (request recorded); STARK needs a prime-field FFT and FRI over a 64 bit field with 128 bit products (no wide multiply intrinsic) |
| 4.1 sessions, channels | blocked | needs sockets |
| 4.2 to 4.3 OT, garbled circuits | blocked | not built (base OT on ristretto255 and Yao garbling are writable; no vectors, left out rather than shipped untested) |
| 4.4 secret sharing | done | Shamir over p = 2^31 - 1 and over the ristretto255 scalar field with Feldman and Pedersen verifiable sharing; additive sharing mod 2^64 |
| 4.5 Beaver, SPDZ | subset | Beaver share arithmetic; MACs not built |
| 4.6 threshold signing | subset | FROST(Ed25519, SHA-512) with a trusted dealer: round one, round two, share verification, aggregation; signatures verified by Ed25519 verification and openssl. DKG round (`zk_dkg_round`) and the ristretto255 ciphersuite are not built |
| 4.7 PSI | done | DH-PSI over ristretto255 (semi-honest); the document's `zk_psi_run` session driver is replaced by blind, reblind and intersect calls |
| 5.1 to 5.6 Paillier, BFV, CKKS, TFHE | subset | parameter floors, slot count, level rule only. Paillier needs a 2048 bit modulus and its square (more than 16 limbs); CKKS needs complex floating point; BFV and TFHE need RLWE polynomial arithmetic with NTT over 62 bit moduli and bootstrapping, not built |
