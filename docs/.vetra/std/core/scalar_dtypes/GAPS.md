# scalar_dtypes: gaps

## decimal (parts `decimal_arith`, `decimal_convert`, `decimal_core`, `decimal_digits`, `decimal_errors`, `decimal_gated`, `decimal_text`)

| Item | Status |
| :--- | :--- |
| construction, parsing, formatting (plain, scientific, engineering), add, sub, mul, div, fma, rem, divmod, remainder_near, quantize, rescale, round, scaleb, shift, next_*, ulp, compare, compare_total, min and max, sqrt, integer power, conversions to and from int, float64, Frac | done |
| nibble packed `Arr[uint4:N]` exponent and mantissa, `$_esize` / `$_msize` parameters, `float256` .. `float16k` unification | subset: one digit per byte, capacity 192 digits, precision at most 64; blocked on `uint4` array packing and a generic struct parameter |
| Karatsuba, NTT multiplication, Newton and Goldschmidt division | schoolbook only |
| exp, ln, log2, log10, expm1, log1p, exp2, exp10, pow with real exponent, cbrt, root, rsqrt, trig, hyperbolic, agm, gamma, erf (section 8) | stubs in `gated`; sqrt and integer power are built |
| exponent limits (Emin, Emax), overflow, underflow, subnormal, flags and traps beyond statuses, NaN payloads | not built; `is_subnormal` is false |
| huge exponent gaps in add (more than about 190 digits of alignment) | `ERR_DEC_OVERFLOW` instead of the shortcut path |
| `$operator` overloads, `$impl` / `$cls` composition | blocked: no user operator declaration; `dc_op_*` are the hooks |
| `from_float` of values needing more than 192 digits (exponent below about -250 or above 250) | `ERR_DEC_OVERFLOW` |

Rigorous tests needed later: exhaustive rounding grid, special values through every operation, power accuracy, long division with 64 digit operands, text round trips.

## fraction (parts `fraction_base`, `fraction_convert`, `fraction_errors`)

| Item | Status |
| :--- | :--- |
| construction, reduction, arithmetic with cross cancellation, comparisons, rounding, predicates, hash, text, float, continued fractions, limit_denominator, mediant, Farey neighbours | done over uint64 magnitudes |
| wider `$_dtype` (uint128 .. uint16k) and elastic `$vmem` width packing, SoA columns | blocked: no generic struct parameter; big integers not wired (std/math wide_integer is 128 bit only) |
| `from_decimal` and `to_decimal` | in `decimal` (`dc_to_frac`, `dc_from_frac`) |
| `$operator` overloads, `$impl` / `$cls` composition | blocked: no user operator declaration; `fr_op_*` are the hooks |
| `from_float` for float32 and float128 | float64 only |

Rigorous tests needed later: overflow edges at 2^64, round half even for ties at every ndigits, limit_denominator on random inputs against the oracle, Farey order up to 30.

## complex (parts `complex_base`, `complex_errors`, `complex_funcs`, `complex_gated`, `complex_kernel`, `complex_text`, `complex_vector`)

| Item | Status |
| :--- | :--- |
| layout, constructors, polar form, conjugate, arithmetic, comparisons, roots, powers, exp, log, trig, hyperbolic, inverses, sinc (doc 1, 3, 5.1, 6, 7, 11 comparisons, 4.1 zeros/ones/linspace/vander) | done over float64; accuracy about 1e-12 (series kernel) |
| integer complex (Gaussian) add, sub, mul, divmod, gcd | done over int64 |
| text format and parse | done |
| complex step derivative and central difference helpers | done (closure arguments) |
| generic `$cmplx($_dtype)` over other widths | float32 storage and int64 only; other widths blocked on a generic struct with `$_dtype` |
| `$operator` overloads and `$impl` / `$cls` composition | blocked: the compiler has no user operator declaration; `cx_op_*` functions are the hooks |
| multi-mode multiply/divide (matmul, kron, einsum), tensor storage (sections 1.3, 2), autograd, devices, decompositions, FFT, polynomials beyond polyval, deep learning layers, reductions beyond sum/prod/mean, indexing and reshaping (sections 2, 8 to 12) | stubs in `gated` |
| gamma, lgamma, digamma, erf, Bessel i0 on complex arguments | stub |
| random samplers, weight initializers | not built |
| fast math kernels (vectorised sin/cos/exp, hyper-dual numbers, jets, multicomplex) | not built; the kernel is scalar |

Rigorous tests needed later: branch cuts, signed zero, overflow near the magnitude limit, special values, accuracy against 1 ulp, all width variants.

## byte_dtype (parts `byte_ascii`, `byte_block`, `byte_codec`, `byte_errors`, `byte_word`)

| Item | Status |
| :--- | :--- |
| casts, nibbles, bit access, bitwise, shifts, rotates, counting, endianness, ASCII, hex, base64, crc32c, xxhash64, constant time select and compare, zeroize, libc byte routines | done |
| wide blocks byte128 .. byte1k | done as slices (bit loops, not word wide) |
| `$struct` / `$impl` / `$cls` composition, `$operator` overloads, widths as a generic `$_width` | blocked: no user operators or generic struct parameter; word functions take `bits` |
| `$byte` literals `b"..."` in `$rodata`, `transmute_to[T]`, `split_blocks`, `concat_blocks`, `as_bytes` views | not built |
| hardware lowering (POPCNT, LZCNT, BSWAP, ROL), SIMD memchr and memmem, `$vmem` compression and `$secret` exclusion | not built; portable loops only |
| `byte4` nibble packing in arrays | nibbles returned as `uint64`; packing blocked on `Arr[uint4:N]` |
| `Result[$list[byte], HexError]` typed returns | status codes instead |

Rigorous tests needed later: every width, shift counts at and beyond the width, malformed hex and base64, constant time checks, overlap for memmove.
