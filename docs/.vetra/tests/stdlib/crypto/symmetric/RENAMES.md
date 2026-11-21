# Renames in tests/stdlib/crypto/symmetric and std/crypto/primitives

File and folder names carry no digits or hyphens. Code identifiers keep the algorithm spelling.

| Document name | File name | Code names |
| :--- | :--- | :--- |
| `std-crypto-primitives-library.md` module | `symmetric.vtra`, parts in `symmetric/` | |
| ChaCha20, XChaCha20, HChaCha20, Salsa20, XSalsa20 | `chacha.vtra` | `chacha20_xor`, `hchacha20`, `xchacha20_xor`, `salsa20_xor`, `hsalsa20`, `xsalsa20_xor` |
| Poly1305 | `poly_mac.vtra` | `poly1305_*`, `Poly1305` |
| AES block cipher | `aes.vtra` | `aes_*`, `AesKey` |
| AES modes, key wrap | `aes_modes.vtra` | `aes_ecb_*`, `aes_cbc_*`, `aes_ctr_xor`, `aes_xts_*`, `aes_kw_*`, `aes_kwp_*` |
| AES-GCM, CCM, CMAC, SIV | `aes_aead.vtra` | `aes_gcm_*`, `aes_ccm_*`, `aes_cmac*`, `aes_siv_*` |
| ChaCha20-Poly1305, XChaCha20-Poly1305, secretbox | `chacha_aead.vtra` | `chacha_poly_*`, `xchacha_poly_*`, `xsalsa_secretbox_*` |
| test units | `chacha_table`, `poly_table`, `aead_table`, `salsa_table`, `aes_table`, `gcm_table`, `vectors`, `aes_vectors`, `aead_vectors`, `negative`, `aes_negative` | |
