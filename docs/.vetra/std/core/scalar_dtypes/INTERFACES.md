# scalar_dtypes: interfaces

## decimal (parts `decimal_arith`, `decimal_convert`, `decimal_core`, `decimal_constants`, `decimal_digits`, `decimal_errors`, `decimal_hyper`, `decimal_special`, `decimal_text`, `decimal_transcend`, `decimal_trig`, `decimal_work`)

Facade `vpi.vtra`; import `$import: $sc::scalar_dtypes;`. Level 8. Prefix `dc_`; status `int64` (0 success, `ERR_DEC_*`; invalid operation, division by zero and capacity overflow are statuses like the default traps of the Python decimal module). Tag block 0xC_.

`Dec {bool sign; uint8 kind; int64 exp; uint64 ndig; Arr[uint8:192] dig}`: value = (-1)^sign * digits * 10^exp, one decimal digit per byte, most significant first, zero keeps its exponent. Kinds `DEC_FINITE/INF/QNAN/SNAN`. `DecCtx {prec (1 .. 64), rounding, emin, emax}` with the eight modes `DEC_ROUND_*`; `dc_ctx` sets the Python limits (emin -999999, emax 999999), `dc_ctx_limits` changes them: an adjusted exponent above emax is `ERR_DEC_OVERFLOW`, below emin the value is subnormal and rounds to the quantum emin - prec + 1 (zero clamps to it); `dc_is_normal` and `dc_is_subnormal` use emin. Values and results go through `&Dec`.

| Part | Exports |
| :--- | :--- |
| `errors` | status, `DEC_CAP` 192, `DEC_MAX_PREC` 64, kinds, rounding modes, `DEC_TAG` |
| `digits` | `dm_*` magnitude add, sub, compare, multiply, long division, integer square root |
| `core` | ctx, zero, inf, nan, from_parts, predicates, adjusted, round of digit strings, fix to precision, sign operations, cmp and relations, `dc_compare_total`, `dc_compare_total_mag` |
| `arith` | add, sub, mul, fma, div, rem, divmod, div_near, rescale, quantize, round, scaleb, shift, ulp, next_plus, next_minus, next_toward, max, min, max_mag, min_mag, normalize, sqrt, pow_int, `dc_op_*` hooks |
| `text` | `dc_from_str`, `dc_to_str`, `dc_to_sci_string`, `dc_to_eng_string` (400 byte buffers) |
| `convert` | from_int, from_uint, to_int, from_float (exact), to_float, from_frac, to_frac, as_tuple, hash |
| `constants` | pi, ln 2, ln 10, half ln 2 pi (130 digits), Bernoulli numbers B(2k) k = 1 .. 40 |
| `work` | working precision prec + 15 (at most 79) helpers, operand checks, padding of inexact results to the full precision |
| `transcend` | `dc_exp`, `dc_expm1`, `dc_exp2`, `dc_exp10`, `dc_ln`, `dc_log1p`, `dc_log2`, `dc_log10` (exact for powers of ten), `dc_pow` (integer exponents exact, real exponents exp(y ln x)), `dc_root`, `dc_cbrt`, `dc_rsqrt`: faithful rounding, operands are first rounded to prec + 15 digits; |x| of 1e11 or more overflows exp (tiny results round under the context mode) |
| `trig` | `dc_sin`, `dc_cos`, `dc_tan`, `dc_asin`, `dc_acos`, `dc_atan`, `dc_atan2`: exact reduction by pi/2 for |x| below 1e40 (larger: `ERR_DEC_OVERFLOW`) |
| `hyper` | `dc_sinh`, `dc_cosh`, `dc_tanh`, `dc_asinh`, `dc_acosh`, `dc_atanh` |
| `special` | `dc_agm`, `dc_gamma` (poles answer `ERR_DEC_INVALID`, |x| of 1e9 or more `ERR_DEC_OVERFLOW`), `dc_erf` |

Results are checked against the Python decimal module (prec 28 and 5, all eight rounding modes for quantize) and, for the functions, against bc -l (precision 28 and 60), hand-known exact answers and hostile operands.

## fraction (parts `fraction_base`, `fraction_convert`, `fraction_errors`)

Facade `vpi.vtra`; import `$import: $sc::scalar_dtypes;`. Level 8. Prefix `fr_`; status `int64` (0 success, `ERR_FRAC_*`). `Frac {bool sign; uint64 num; uint64 denom}` (24 bytes, 8 aligned); canonical form: denom != 0, zero is (false, 0, 1), gcd 1. Tag block 0xB_.

| Part | Exports |
| :--- | :--- |
| `errors` | status, `FRAC_SIZE`, `FRAC_ALIGN`, `FRAC_TAG`, `FRAC_DEFAULT_MAX_DENOM` |
| `base` | gcd, lcm, overflow checked mul and add, 128 bit product, make, new (signed pair), from_int, from_uint, reduce, neg, abs, add, sub, mul, div, inv, pow, cmp and relations, floor, ceil, trunc, round (half even, ndigits 0 to 18), divmod, fmod, predicates, hash, `fr_op_*` hooks |
| `convert` | from_float (exact), to_float, from_str, to_str, as_integer_ratio, to_mixed, continued fractions, limit_denominator, mediant, farey_neighbors |

Results that do not fit the uint64 magnitudes return `ERR_FRAC_OVERFLOW`; comparisons use exact 128 bit products.

## complex (parts `complex_base`, `complex_errors`, `complex_funcs`, `complex_kernel`, `complex_text`, `complex_vector`)

Facade `vpi.vtra`; import `$import: $sc::scalar_dtypes;` (`--root sc=<vetra>/std/core/src`). Level 8. Prefix `cx_`; status `int64` (0 success, `ERR_CMPLX_*`).

| Part | Exports |
| :--- | :--- |
| `errors` | `CX_OK`, `ERR_CMPLX_DIV_ZERO/DOMAIN/PARSE/OVERFLOW/BUFFER/LENGTH`; layout (`CX_SIZE_F32` 8, `CX_SIZE_F64` 16, aligns 4 and 8) and DCVBF tag constants |
| `kernel` | private binary64 kernel (`cxk_*`: exp, log, sin, cos, atan_two, hypot, pow, floor, round) copied from numerics_float so the module has no heavy imports |
| `base` | `Cmplx {float64 real, imag}`, `CmplxF` (float32), `CmplxI` (int64 Gaussian integers); make, polar, conj, neg, add, sub, mul, div (status), inv, scale, mag, phi, unit, lerp, addcmul, addcdiv, comparisons (equality componentwise, ordering by magnitude), isclose, rounding, `cx_op_*` hooks, `cxi_*` (add sub mul divmod gcd norm) |
| `funcs` | sqrt, rsqrt, square, pow, pow_int, root, exp family, log family, circular, hyperbolic, inverse circular and hyperbolic, sinc, heaviside, `cx_complex_step` and `cx_central_difference` (closures `fn(Cmplx) -> Cmplx`) |
| `text` | `cx_format` ("(a+bj)", shortest float text, needs 64 bytes), `cx_parse` ("a", "bj", "a+bj", optional parentheses) |
| `vector` | sum, prod, mean, dot, vdot, norm, polyval, fill, linspace, vander over `&[Cmplx]` |
| `fft` (folder) | `cxfft_forward`, `cxfft_inverse` (radix-2 for power of two lengths, direct sum otherwise, inverse scaled by 1/n), `cxfft_convolve_circular`, `cxfft_shift`, `cxfft_is_pow_two` |
| `linalg` (folder) | `cxla_matmul`, `cxla_matvec`, `cxla_transpose`, `cxla_conj_transpose`, `cxla_identity`, `cxla_trace`, `cxla_kron`, `cxla_norm_frobenius`, `cxla_lu_factor`, `cxla_lu_solve`, `cxla_det`, `cxla_solve`, `cxla_inverse` (row-major, caller scratch; singular gives `ERR_CMPLX_DIV_ZERO`) |
| `tensor` (folder) | `cxt_hadamard`, `cxt_cumsum`, `cxt_cumprod`, `cxt_norm_l1`, `cxt_norm_inf`, `cxt_argmax_mag`, `cxt_argmin_mag`, `cxt_sum_rows`, `cxt_sum_cols`, `cxt_offset`, `cxt_reverse` |
| `special` (folder) | `cxsp_gamma`, `cxsp_lgamma`, `cxsp_digamma` (poles give `ERR_CMPLX_DOMAIN`), `cxsp_erf`, `cxsp_bessel_i_zero` |
| `autograd` (folder) | `CxDual`, `cxad_*` arithmetic and elementary functions, `cxad_derivative`, `cxad_value_and_derivative`, `cxad_newton` (forward mode) |
| `layers` (folder) | `cxnn_linear`, `cxnn_layer_norm`, `cxnn_modrelu`, `cxnn_crelu`, `cxnn_zrelu`, `cxnn_cardioid`, `cxnn_softmax_magnitude` |

Values are passed and returned by value; division by zero inside formulas (tan, reciprocal) gives the nan complex.

## byte_dtype (parts `byte_ascii`, `byte_block`, `byte_codec`, `byte_errors`, `byte_word`)

Facade `vpi.vtra`; import `$import: $sc::scalar_dtypes;`. Level 1 (plus `hash` for xxhash). Prefix `byt_`; status `int64` (0 success, `ERR_BYTE_*`). Alignment of a byte is 1; owned buffers are 8 aligned.

| Part | Exports |
| :--- | :--- |
| `errors` | status, `BYTE_ALIGN`, `BYTE_BUFFER_ALIGN`, DCVBF tags (`BYTE_TAG_*`, 0x80 .. 0x88) |
| `word` | `Byte {uint8 raw}`; casts, nibbles, bit get/set/clear/toggle, and/or/xor/not, shl, shr, rotl, rotr, count/leading/trailing ones and zeros, reverse_bits, swap_bytes, parity, to/from le and be (words of 4, 8, 16, 32, 64 bits as `uint64`), byte array conversions, `byt_ct_eq`, `byt_ct_select` |
| `block` | wide blocks as `&[uint8]` (index 0 most significant): bitwise ops, shl, shr, rotl, rotr, counting, parity, swap, reverse, `byt_blk_ct_eq`, `byt_blk_ct_select`, zeroize, fill, copy |
| `ascii` | `byt_is_ascii*`, `byt_to_ascii_uppercase/lowercase` |
| `codec` | hex and base64 encode and decode, `byt_crc32c`, `byt_xxhash64` (xxh3 64), libc style `byt_memchr memrchr memcmp bcmp memcpy memmove memset memmem` |
