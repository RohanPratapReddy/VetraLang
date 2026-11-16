# seal_design: interfaces and conventions

Facade `../seal_design.vtra`, parts in this folder. Import `$import: $sl::seal_design;` (compile with `--root sl=<vetra>/platform/seal/src` plus the roots `sc`, `cr` of std/core and std/crypto). Level `$lang: 4;` because `std/crypto` (`crypto_core::ct`, `secret`) is level 4 and a root cannot be below its imports. The code itself is the concrete subset: `int64` status, caller slices, no allocation, no operating system call.

## Names

`errors`: `SEAL_OK` and `ERR_SEAL_*` (7640 .. 7659, the whole band of docs/platform/seal/6 section 9).
`bytes`: `seal_put16/32/64`, `seal_get16/32/64` (little endian), `seal_copy`, `seal_put_str`, `seal_fill`, `seal_eq` (public data), `seal_is_zero`, `seal_align`.
`tags`: `seal_tag_manifest/keyid/segment/wrap_info/wrap_aad` (write the tag plus NUL, return the end offset), `seal_tag_section_info`, `seal_tag_commit_info` (no NUL).
`keysched`: `seal_key_id`, `seal_section_key`, `seal_key_commit`, `seal_wrap_derive`, `seal_wrap_make(e, recipient_pk, cid, manifest_sha, K, E_out, wrapped_out)`, `seal_wrap_open(seed, E, cid, manifest_sha, wrapped, K_out)`.
`segments`: `seal_seg_count`, `seal_stored_len`, `seal_seg_aad`, `seal_segment_seal/open` (one segment, explicit index and `is_last`), `seal_section_seal/open` (all segments).

## Rules for consumers

* Cryptography is only called from `std/crypto` (`xchacha_poly_*`, `hkdf_*`, `x25519_*`, `ed25519_*`, `hash_oneshot`); nothing is implemented twice.
* `seal_wrap_open` and `seal_segment_open` report every failure as `ERR_SEAL_DECRYPT_FAILED` (no oracle); the plaintext buffer is wiped on failure.
* Randomness is never drawn here: container id, content key, ephemeral secret and nonce prefix are inputs of the caller.
