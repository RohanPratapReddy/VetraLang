# Renames in tests/stdlib/crypto/dh_ecc and std/crypto/primitives

File and folder names carry no digits or hyphens. Code identifiers keep the algorithm spelling.

| Document name | File name | Code names |
| :--- | :--- | :--- |
| `std-crypto-primitives-library.md` module | `dh_ecc.vtra`, parts in `dh_ecc/` | |
| X25519, Ed25519 to X25519 conversion | `montgomery.vtra` | `x25519_*`, `ed25519_pk_to_x25519`, `fe_pow_p58` |
| Ed25519, Ed25519ctx, Ed25519ph | `edwards.vtra` | `ed25519_*`, `ed25519ctx_*`, `ed25519ph_*`, `ed_pt_*` |
| test units | `montgomery_table`, `edwards_table`, `convert_table`, `variants_table`, `vectors`, `seal_vectors`, `negative` | |
