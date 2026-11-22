# advanced_schemes/lattice_sign: interfaces

ML-DSA of FIPS 204 (final text), `lvl` 0, 1, 2 = ML-DSA-44, 65, 87. Parts: `arith` (ring Z_8380417[X]/(X^256+1), NTT, Power2Round, Decompose, HighBits, LowBits, UseHint, ExpandA, ExpandS, SampleInBall, bit packing), `dsa` (keygen, sign, verify).

Public: `pq_mldsa_keygen(lvl, seed32, pk_out, sk_out)`, `pq_mldsa_sign(lvl, sk, msg, ctx, rnd32, sig_out)` (rnd all zero = deterministic, random bytes = hedged; message framing 0 || |ctx| || ctx || M of section 5.2), `pq_mldsa_verify(lvl, pk, msg, ctx, sig)`. Statuses: 0, `ERR_PQ_INVALID_PARAM_SIZE`, `ERR_PQ_CONTEXT_TOO_LONG`, `ERR_PQ_INVALID_SIGNATURE`, `ERR_PQ_MALFORMED_KEY` (a private key coefficient outside the bound of eta), `ERR_PQ_SIGN_LOOP_EXHAUSTED` (1024 rejected attempts).

Verification rejects every non canonical hint encoding (algorithm 21: counts above omega, non increasing positions, non zero tail) and responses at or above gamma1 - beta. Secrets are wiped on every exit. The rejection loop depends on secret data only through the accepted/rejected flag, as the standard allows.
