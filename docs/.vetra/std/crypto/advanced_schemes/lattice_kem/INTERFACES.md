# advanced_schemes/lattice_kem: interfaces

ML-KEM of FIPS 203 (final text) for `lvl` 0, 1, 2 = ML-KEM-512, 768, 1024. Parts: `arith` (ring Z_3329[X]/(X^256+1): Barrett reduction, NTT, base case product, SampleNTT, SamplePolyCBD, ByteEncode/Decode, Compress/Decompress), `pke` (K-PKE keygen, encrypt, decrypt), `kem` (the KEM and the section 7 input checks).

Public: `pq_mlkem_keygen(lvl, seed64, ek_out, dk_out)` (seed = d || z), `pq_mlkem_encapsulate(lvl, ek, m32, ct_out, ss_out)`, `pq_mlkem_decapsulate(lvl, dk, ct, ss_out)`, `pq_mlkem_ek_check`, `pq_mlkem_dk_check`. Randomness (seed, message) is injected by the caller, so every function is deterministic. Statuses: 0, `ERR_PQ_INVALID_PARAM_SIZE`, `ERR_PQ_EK_MODULUS_CHECK`, `ERR_PQ_DK_HASH_CHECK`. Decapsulation implements implicit rejection (the secret J(z || ct) for a changed ciphertext, status 0).

Discipline: coefficient arithmetic has no division and no branch on a coefficient; the matrix is sampled where used (rejection sampling runs on the public seed rho); the ciphertext comparison and the real/rejection secret selection use masks; secrets (s, y, e, seeds, the message) are wiped with `secure_zero_*`.
