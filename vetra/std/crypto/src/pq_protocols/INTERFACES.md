# pq_protocols module: interfaces and conventions

Facade `../pq_protocols.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $cr::pq_protocols;` (compile with `--root cr=<vetra>/std/crypto/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `pq_*`.

Functions (core): pq_mlkem_k pq_mlkem_ek pq_mlkem_dk pq_mlkem_ct pq_mlkem_ss pq_mlkem_check pq_mldsa_pk pq_mldsa_k pq_mldsa_sk pq_mldsa_sig pq_context_check pq_slh_param pq_slh_pk pq_slh_sk pq_slh_sig pq_fndsa_pk pq_fndsa_sk pq_fndsa_sig pq_hybrid_codepoint pq_hybrid_ecdh_len pq_hybrid_client_share pq_hybrid_server_share pq_hybrid_mlkem_first pq_hybrid_secret_len pq_rsa_check 

Stubs (answer `ERR_PQ_NOT_IMPLEMENTED`): pq_mlkem_keygen mlkem_encapsulate mlkem_decapsulate mldsa_keygen mldsa_sign mldsa_verify slh_keygen slh_sign slh_verify fndsa_keygen fndsa_sign fndsa_verify hybrid_keygen hybrid_encapsulate hybrid_decapsulate hpke_seal hpke_open rsa_keygen rsa_oaep_encrypt rsa_pss_sign rsa_pss_verify dsa_verify noise_init noise_write_message noise_read_message ratchet_init ratchet_encrypt ratchet_decrypt pqxdh_initiate age_encrypt age_decrypt tls_session_connect 
