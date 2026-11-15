# Math module (integer part): interfaces and conventions

Facade `../math.vtra`, parts in this folder. Import `$import: $sm::math;` and compile with `--root sm=<vetra>/std/math/src`; the part `bitwise/bitutil`, `numtheory` and `int_wide` import parts of `std/core/src` (`hash/bytes`, `memory_ops_casting/bits`) by relative path, and `memory_ops_casting/bits` itself needs `--root stdlib=<vetra>/std/core/src`. Every part also imports on its own, for example `$import: $sm::math::numtheory;`. Language level 1c (`$lang: 1;`). The import root name `std` is rejected by the bootstrap compiler, hence `sm`.

Scope: section 8.1 (error model) and 8.2 (integer mathematics) of `std-math-library.md`. Everything that needs floating point (sections 2 to 4, 6, 8.3, 8.4, 9, 10) is recorded in `GAPS.md` and not built.

## Spelling of the doc surface

| Doc spelling | Concrete spelling here | Removal condition |
| :--- | :--- | :--- |
| `checked_add[I](a, b) -> Result[I, MathError]` | `math_checked_add_<S>(a, b, &W out) -> int64`; `<S>` is one of `i8 i16 i32 i64 u8 u16 u32 u64`, `W` is `int64` for signed and `uint64` for unsigned types (an address of a variable narrower than 64 bits cannot be taken) | generics (rung G3a) and `Result` (rung G3b): the templates become the generic source and the suffixed names stay as aliases |
| `Result[T, MathError]` | `int64` status: 0 on success, otherwise the registered code 12000..12014; the value goes through the last out parameter and is stored **only on success** | `Result` |
| `(I, bool)`, `(I, I)`, `(I, I, I)` | `overflowing_*` returns the flag and stores the wrapped value; `widening_mul` returns the low half and stores the high half; `extended_gcd` stores `g, x, y` | tuples (rung G3a) |
| `u128` results (`factorial`, `comb`, `perm`) | `$struct:Math128 { uint64 low; uint64 high; }` with `math128_*` helpers (rung G11 brings real 128 bit integers) | G11 |
| `u32` exponent and count | `uint64` | none |
| `popcount`, `leading_zeros`, `trailing_zeros`, `rotate_left`, `rotate_right`, `byte_swap`, `bit_reverse` | `math_popcount_<S>` ... for `u8 u16 u32 u64`, thin names over `popcount_<S>`, `countl_zero_<S>`, `countr_zero_<S>`, `rotl_<S>`, `rotr_<S>`, `byteswap_<S>`, `reverse_bits_<S>` of `memory_ops_casting` (reused by import) | generics |
| `MathError` enum (`uint16`) | the same enum, plus `MathError_name`, `MathError_valid`, `MathError_from_int` (an integer cannot be cast to an enum) and the status constants `MATH_OK`, `MATH_E_DOMAIN`, `MATH_E_OVERFLOW`, `MATH_E_ARGUMENT`, `MATH_E_INEXACT`, `MATH_E_NOT_COPRIME` | none |
| `Vetra / and %` (floored) vs the doc's `div_trunc` | the language `//` and `%` are floored; `math_div_trunc_i64`, `math_rem_trunc_i64` give the C and Rust forms | none |

Names: `math_<operation>_<suffix>`; constants `MATH_MIN_<S>`, `MATH_MAX_<S>` (suffix in lower case, signed as `int64`, unsigned as `uint64`); internal helpers have the prefix `mathi_` and are not part of the surface.

## Names of the exported functions

`errors`: `MathError`, `MathError_name/valid/from_int`, `MATH_OK`, `MATH_E_*`.
`int_wide` (i64, u64): `math_checked_add/sub/mul/div/pow`, `math_wrapping_add/sub/mul/neg`, `math_saturating_add/sub/mul`, `math_overflowing_add/sub/mul`, `math_widening_mul_u64`, `math_widening_mul_i64`, `MATH_MIN_I64`, `MATH_MAX_I64`, `MATH_MAX_U64`.
`int_narrow` (i8 i16 i32 u8 u16 u32): the same names with the suffix, `MATH_MIN_<S>`, `MATH_MAX_<S>`.
`division` (i64, u64): `math_div_trunc_i64`, `math_rem_trunc_i64`, `math_div_floor_i64`, `math_mod_floor_i64`, `math_div_euclid_i64`, `math_rem_euclid_i64`, `math_div_ceil_i64`, `math_div_floor_u64`, `math_mod_floor_u64`, `math_div_ceil_u64`.
`wide_integer`: `Math128`, `math128_make/from_u64/is_zero/eq/cmp/add/mul64/divmod64/to_decimal`, `math_mulmod_u64`.
`numtheory`: `math_gcd_u64/i64`, `math_lcm_u64/i64`, `math_extended_gcd_i64`, `math_mod_pow_u64`, `math_mod_inverse_u64`, `math_isqrt_u64`, `math_isqrt_exact_u64`, `math_icbrt_u64`, `math_ilog2_u64`, `math_ilog10_u64`, `math_factorial_u64/u128`, `math_comb_u128`, `math_perm_u128`, `math_is_prime_u64`, `math_next_power_of_two_u64`, `math_is_power_of_two_u64`.
`bitwise/bitutil`: `math_popcount`, `math_leading_zeros`, `math_trailing_zeros`, `math_rotate_left`, `math_rotate_right`, `math_byte_swap`, `math_bit_reverse`, `math_parity`, `math_gray_encode`, `math_gray_decode`, `math_abs_diff` with the suffixes `u8 u16 u32 u64`.
`bitextra`: `math_bit_test/set/clear/toggle`, `math_bit_extract/insert`, `math_sign_extend`, `math_interleave32`, `math_deinterleave_even/odd`, `math_lowest_set_bit`, `math_clear_lowest_bit`, `math_next_same_popcount`, `math_bit_select`.

All functions are pure computation on caller storage: nothing allocates, nothing calls the operating system, nothing traps (every division checks its divisor first). Not constant time: none of these functions may touch secrets (the document says the same).

## Behaviour notes worth knowing

* Narrow operands are computed exactly in 64 bit registers and range checked; the 64 bit signed product is detected with the exact 128 bit product (`hash_mul128` of `hash/bytes`, reused by import); unsigned products use its high half.
* `math_gcd_i64(MIN, 0)` returns the bit pattern of 2^63 (the value `MIN`): the magnitude does not fit; `math_extended_gcd_i64` answers `MATH_E_OVERFLOW` when an operand is `MIN`; `math_lcm_i64` returns the non negative lcm or `MATH_E_OVERFLOW`.
* `math_mod_pow_u64` and `math_mod_inverse_u64` are exact for every 64 bit modulus: the product is reduced from its 128 bit value by shift and subtract (`math_mulmod_u64`), never from a wrapped product. `modulus == 1` gives 0; `modulus == 0` is `MATH_E_ARGUMENT`.
* `math_is_prime_u64` is the deterministic Miller-Rabin of the document (seven bases) after trial division below 64; the answers are checked against coreutils `factor`.
* `math_comb_u128(n, k)` is 0 for `k > n` (Python `math.comb`); `math_perm_u128(n, k)` likewise; both answer `MATH_E_OVERFLOW` when the value needs more than 128 bits.
* `math_factorial_u128(n)` is exact for `n <= 34`, `math_factorial_u64(n)` for `n <= 20`; larger arguments give `MATH_E_OVERFLOW` (the document's `factorial(35)` rule).
