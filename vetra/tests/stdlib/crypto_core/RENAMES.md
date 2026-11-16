# Renames in tests/stdlib/crypto_core and std/crypto/src/crypto_core

File names may not contain digits (layout rule); spec-mandated tokens are listed in `tests/tools/layout_digit_names.table`. Names inside code may.

| Document spelling | Code name | Reason |
| :--- | :--- | :--- |
| `std-crypto-library.md` module `crypto_core.vtra` | `crypto_core.vtra`, parts in `crypto_core/` | scaffolding name |
| `ConstantTime::bytes_eq`, `constant_time_compare` | `bytes_eq`, `constant_time_compare` | no classes at this rung |
| `Choice`, `from_u8`, `unwrap_u8`, `not`, `and`, `or` | `ct_choice_from_u8`, `ct_choice_not`, `ct_choice_and`, `ct_choice_or`, `ct_choice_xor`; the choice is a 0/1 `uint64` | no methods on scalars |
| `declassify[T]` | `ct_declassify` | generic removed |
| `secure_zero_slice`, `secure_zero_array[T]` | `secure_zero_u8`, `secure_zero_u32`, `secure_zero_u64` | generic removed |
| `$trait CryptoRngCore` | `RandomSource` record | traits |
| unit labels in tests: `ct_words`, `ct_bytes`, `codec_table`, `pad_table` | no digits | layout rule |
