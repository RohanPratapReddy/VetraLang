# seal_verify: interfaces and conventions

Facade `../seal_verify.vtra`, parts in this folder. Import `$import: $sl::seal_verify;`. Level `$lang: 4;`.

## Names

`policy`: `SealPolicy` (scopes_needed, min_suite, now, features_supported, runtime), `SealReport` (check, code, gate, plain_len, pub_off, container_id, key_id), `seal_report_init`, `seal_fail`.
`checks`: `seal_v_two` .. `seal_v_ten` (one function per check; V1 is `seal_frame` of seal_container), `seal_verify_public(c, &pol, &trust, scratch, &h, &m, &rep)` = V1 .. V10 in order.
`open`: `seal_open_key` (V11, V12), `seal_open_plain` (V13, V14), `seal_open(c, &pol, &trust, &recipient, scratch, plain_out, &rep)` = V1 .. V14.

## Rules

* The order is fixed; the first failing check gives the one outward `SealError` (`rep.code`) and its number (`rep.check`).
* Gates in `rep.gate`: 1 after V8 (signature gate G1), 2 after V10, 3 after V12 (decrypt gate G2), 4 after V14 (run gate G3). `seal_open_key` refuses a report below 2 and `seal_open_plain` one below 3 with `ERR_SEAL_INTERNAL`: decryption cannot start before the signature gate has opened.
* V4 reads `scopes_needed` as the scopes the load needs; each must be in the signed `intended_scopes`.
* V11 selects a wrap by the key id of the local key; a key that matches no wrap is `ERR_SEAL_NO_RECIPIENT` (V11). Opening a wrap with a wrong key whose id matches fails in V12 as `ERR_SEAL_DECRYPT_FAILED`; `seal_wrap_open` called directly gives that error for any wrong key.
* Manifest flip of a mirrored field (flags at container byte 100) is caught in V3, before the signature (the document lists V5 for "one bit of the manifest"; a non mirrored byte such as 110 gives V5).
