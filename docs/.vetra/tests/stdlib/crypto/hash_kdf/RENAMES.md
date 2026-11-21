# Renames in tests/stdlib/crypto/hash_kdf and std/crypto/primitives

File and folder names may not contain digits (layout rule) except the tokens listed in `tests/tools/layout_digit_names.table` (spec-mandated: `sha1`, `sha256`, `sha384`, `sha3`, `blake2`, `blake3`, ...). Code identifiers (functions, constants) keep the algorithm spelling.

| Document name | File name | Code names |
| :--- | :--- | :--- |
| `std-crypto-primitives-library.md` module | `hash_kdf.vtra`, parts in `hash_kdf/` | |
| SHA-1 | `sha1.vtra` (token `sha1`) | `sha1_*`, `Sha1Ctx` |
| SHA-224, SHA-512/256, SHA-512/224 | `sha_ext.vtra` (the members the core hash module lacks) | `sha224_*`, `sha512t_*`, `sha512_256_digest`, `sha512_224_digest` |
| SHA-3, SHAKE, Keccak, cSHAKE, KMAC | `keccak.vtra` | `sha3_*`, `shake128_digest`, `keccak256_digest`, `kmac` |
| BLAKE2b, BLAKE2s | `blake2.vtra` (token `blake2`) | `blake2b_*`, `blake2s_*` |
| Argon2d, Argon2i, Argon2id | `argon_kdf.vtra` | `argon2_*`, `Argon2Variant` |
| PBKDF2 test table | `pbkdf_table.*` | `pbkdf2` |
| scrypt | `scrypt.vtra` | `scrypt_*` |
| `HashKdfError` variants | | `HK_E_*` constants (doc variant names in `hk_error_name`) |
| unit labels in tests | `digest_table digest_long shake_table blake_table hmac_table hkdf_table pbkdf_table scrypt_table argon_table kmac_table otp_table vectors props` | no digits |
