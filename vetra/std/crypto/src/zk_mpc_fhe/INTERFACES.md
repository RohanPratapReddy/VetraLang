# zk_mpc_fhe module: interfaces and conventions

Facade `../zk_mpc_fhe.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $cr::zk_mpc_fhe;` (compile with `--root cr=<vetra>/std/crypto/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `zk_*`.

Functions (core): zk_mulmod zk_powmod zk_invmod zk_bits_check zk_range_fits zk_threshold_check zk_shamir_eval zk_shamir_reconstruct zk_additive_last zk_additive_sum zk_beaver_share zk_paillier_check zk_ring_dim_check zk_ckks_slots_check zk_level_after_mul 

Stubs (answer `ERR_ZK_NOT_IMPLEMENTED`): zk_transcript_new transcript_challenge pedersen_commit pedersen_open schnorr_prove schnorr_verify dleq_prove dleq_verify or_prove bulletproof_prove bulletproof_verify kzg_commit kzg_open kzg_verify plonk_prove plonk_verify groth16_setup groth16_prove groth16_verify stark_prove stark_verify mpc_session_new ot_base ot_extend garble_circuit evaluate_garbled feldman_verify pedersen_vss_verify spdz_multiply frost_round_one frost_round_two dkg_round psi_run paillier_keygen paillier_encrypt paillier_decrypt bfv_encrypt bfv_multiply ckks_encode ckks_multiply tfhe_gate tfhe_bootstrap 
