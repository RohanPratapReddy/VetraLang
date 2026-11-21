# Renames in tests/stdlib/crypto/rng and std/crypto/primitives

File names may not contain digits (layout rule). Algorithm and curve names that carry digits stay in code identifiers only.

| Document name | File name | Code names |
| :--- | :--- | :--- |
| `std-crypto-primitives-library.md` module | `math_rng.vtra`, parts in `math_rng/` | |
| `CtBigUint[LIMBS]` | `bignum.vtra` | `bn_*` over `&[uint64]` |
| `Fp25519`, `FpSecp256k1`, `FnSecp256k1`, `FpP256`, `Fq25519` | `field.vtra` | `fe25519_*`, `MR_P25519`, `MR_L25519`, `MR_P256K1`, `MR_N256K1`, `MR_P256`, `MR_N256` |
| `ChaCha20Rng`, `OsCsprng` | `chacha_rng.vtra` | `ChaChaRng`, `chacha_block`, `rng_chacha_*`, `rng_os_fill` |
| `MathRngError` | `errors.vtra` | `MR_E_*` |
| unit labels in tests | `bn_table fe_table chacha_table rng_table vectors props` | no digits |
