# advanced_schemes: interfaces

## post quantum protocols (parts `post_quantum_core`, `post_quantum_errors`, `post_quantum_stubs`)

Import `$import: $cr::advanced_schemes;` (compile with `--root cr=<vetra>/std/crypto`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `pq_*`.

Functions (core): pq_mlkem_k pq_mlkem_ek pq_mlkem_dk pq_mlkem_ct pq_mlkem_ss pq_mlkem_check pq_mldsa_pk pq_mldsa_k pq_mldsa_sk pq_mldsa_sig pq_context_check pq_slh_param pq_slh_pk pq_slh_sk pq_slh_sig pq_fndsa_pk pq_fndsa_sk pq_fndsa_sig pq_hybrid_codepoint pq_hybrid_ecdh_len pq_hybrid_client_share pq_hybrid_server_share pq_hybrid_mlkem_first pq_hybrid_secret_len pq_rsa_check

Real implementations live in sub-modules: `lattice_kem` (pq_mlkem_keygen, encapsulate, decapsulate, ek_check, dk_check), `lattice_sign` (pq_mldsa_keygen, sign, verify), `hash_sign` (pq_slh_keygen, sign, verify), `hybrid_kem` (pq_hybrid_keygen, encapsulate, decapsulate). Errors added: ERR_PQ_INVALID_SIGNATURE, ERR_PQ_MALFORMED_KEY, ERR_PQ_HYBRID_GROUP_UNSUPPORTED.

Stubs left (answer `ERR_PQ_NOT_IMPLEMENTED`, reasons in GAPS.md): pq_fndsa_keygen fndsa_sign fndsa_verify hpke_seal hpke_open rsa_keygen rsa_oaep_encrypt rsa_pss_sign rsa_pss_verify dsa_verify noise_init noise_write_message noise_read_message ratchet_init ratchet_encrypt ratchet_decrypt pqxdh_initiate age_encrypt age_decrypt tls_session_connect

## zero knowledge, multi party and homomorphic schemes (parts `proof_computation_core`, `proof_computation_errors`, `proof_computation_stubs`)

Import `$import: $cr::advanced_schemes;` (compile with `--root cr=<vetra>/std/crypto`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `zk_*`.

Functions (core): zk_mulmod zk_powmod zk_invmod zk_bits_check zk_range_fits zk_threshold_check zk_shamir_eval zk_shamir_reconstruct zk_additive_last zk_additive_sum zk_beaver_share zk_paillier_check zk_ring_dim_check zk_ckks_slots_check zk_level_after_mul 

Real implementations live in `group_proofs` (see its INTERFACES.md): transcript, Pedersen, Schnorr, DLEQ, OR, Feldman and Pedersen VSS, FROST, PSI.

Stubs left (answer `ERR_ZK_NOT_IMPLEMENTED`, reasons in GAPS.md): zk_bulletproof_prove bulletproof_verify kzg_commit kzg_open kzg_verify plonk_prove plonk_verify groth16_setup groth16_prove groth16_verify stark_prove stark_verify mpc_session_new ot_base ot_extend garble_circuit evaluate_garbled spdz_multiply dkg_round paillier_keygen paillier_encrypt paillier_decrypt bfv_encrypt bfv_multiply ckks_encode ckks_multiply tfhe_gate tfhe_bootstrap
