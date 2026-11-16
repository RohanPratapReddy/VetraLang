# security engine: interfaces

Import `$import: $en::security;` with roots `en` (`engines/security/src`), `bt` (`bootstrap/lib`), `tk` (test kit) for tests. Status values are `int64`: 0 success, else an error code of the `errors` part.

| Part | Functions and records |
| :-- | :-- |
| errors | `ERR_SECENG_*`, `sec_error_name` |
| ct | `ct_is_zero/eq/select/lt/bytes_eq/lookup/cond_swap`, `sec_zero` |
| taint | `sec_check_use`, `sec_check_tier`, `sec_key_event`, `USE_*`, `KEY_*` |
| caps | `sec_backend_aes_gcm/sha`, `sec_entropy_check`, `sec_rng_needs_reseed`, `sec_tee_check`, `sec_attest_check`, `RateBucket`, `rb_init/take` |
| stubs | `sec_aes_encrypt`, `sec_sha_hash`, `sec_mlock`, `sec_enclave_enter`, `sec_quote_verify`, `sec_seal`, `sec_csprng_fill` |

Enums are `$const` values with a name function; `Result[T, E]` is an `int64` status with out parameters (no payload enums at this language level).

`typed` (level 8): `Option`, `Result`, `EntropySource`, `CryptoBackend`, `NoEntropy`, `NoCrypto`, `sec_random_fill`, `sec_digest`, `sec_attest_result`, `sec_zero_result`, `sec_first_secret_error`, `rb_level`.
