# advanced_schemes/hash_sign: interfaces

SLH-DSA of FIPS 205 (final text), `set` 0..5 = 128s 128f 192s 192f 256s 256f, `fam` 0 = SHAKE, 1 = SHA-2. Parts: `address` (ADRS), `tweak` (parameter context, F, H, T_l, PRF, PRF_msg, H_msg for both families, MGF1, HMAC), `wots` (WOTS+), `tree` (XMSS, hypertree), `fors`, `slh` (interface).

Public: `pq_slh_keygen(set, fam, sk_seed, sk_prf, pk_seed, pk_out, sk_out)` (the three n byte seeds are injected), `pq_slh_sign(set, fam, sk, msg, ctx, opt_rand, sig_out)` (opt_rand empty = deterministic, n bytes = hedged), `pq_slh_verify(set, fam, pk, msg, ctx, sig)`. Statuses: 0, `ERR_PQ_INVALID_PARAM_SIZE` (set, family, any length), `ERR_PQ_CONTEXT_TOO_LONG`, `ERR_PQ_INVALID_SIGNATURE`.

Cost on the bootstrap compiler: key generation of a small-signature set 5 to 15 s, signing of a small-signature set minutes (the fast sets sign in a few seconds), which is why the suites sign only the fast sets and generate keys for all twelve.
