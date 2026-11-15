# std-math-library: coverage by `std/math/src/math` (language level 1c)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Section ids from `tests/tools/doc_sections.awk`. Floating point is rung G2f: every section that needs `f32` or `f64` is blocked and nothing is approximated with integers.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-math-library#advanced-mathematics-standard-li, #table-of-contents, #1 | informative | overview, contents, architecture |
| std-math-library#2 | blocked-by-rung | elementary scalar functions: `f64` (G2f) |
| std-math-library#3 | blocked-by-rung | matrix algebra and BLAS: `f64`, SIMD (G2f, G10) |
| std-math-library#4 | blocked-by-rung | FFT engine: `f64`, `Complex64` (G2f) |
| std-math-library#5 | blocked-by-rung | `$stmac` lifecycle machine for the FFT (G7) |
| std-math-library#6 | blocked-by-rung | geometry: `Vec3f`, `Quat4`, `Mat4x4` are `f32` (G2f) |
| std-math-library#7 | blocked-by-rung | `$export` list and worked example use floats and the export directive (G4a, G2f) |
| std-math-library#8 | subset | the integer part; see 8.1, 8.2 |
| std-math-library#8.1 | done | `MathError` with its 15 members, name, validity and `from_int` helpers; the status convention replaces `Result`; the float domain table rows (`sqrt_checked`, `log_checked`, `acos_checked`, `pow_checked`) are blocked-by-rung G2f; the integer rows (`checked_*`, `wrapping_*`, `saturating_*`) are built |
| std-math-library#8.2 | subset | checked, wrapping, saturating, overflowing and widening arithmetic for all eight integer types, the four division families with the document's table rows, gcd, lcm, extended gcd, mod_pow, mod_inverse, isqrt, icbrt, ilog2, ilog10, factorial (u128), comb, perm, is_prime, next_power_of_two, is_power_of_two, popcount, leading_zeros, trailing_zeros, rotate_left, rotate_right, byte_swap, bit_reverse; the generic spelling over `i8..i128` needs G3a (concrete instances stand in), 128 bit element types need G11 (`Math128` stands in for `u128` results; `widening_mul` of `u64` is built, 128 bit moduli are not); division families and number theory are built for `int64` and `uint64` only, narrower values are widened by the caller; `widening_mul` for narrow types is the 64 bit product; `icbrt`, `ilog2`, `ilog10`, `isqrt` are `uint64` forms; `isqrt` is digit by digit, not the `sqrtsd` seeded form (floats) and equally exact |
| std-math-library#8.3 | blocked-by-rung | float utilities (G2f) |
| std-math-library#8.4 | blocked-by-rung | numerical accuracy contract for floats |
| std-math-library#8.5 | blocked-by-rung | worked example mixes integer and float utilities (G2f) |
| std-math-library#8.6 | subset | tests and benchmarks: the integer part of the property list is `tests/stdlib/math` (generated exact tables, fixed seed properties, doc reference values); `$test:` and `$bench:` items need G6 |
| std-math-library#8.7 | subset | the integer names of the extended export list are built under their concrete names (table below); the float names are blocked |
| std-math-library#9, #9.1 to #9.9 | blocked-by-rung | geometry, FFT, window functions, GEMM (G2f, G10); `9.7` error mapping of those entry points likewise |
| std-math-library#9.10 | informative | migration table |
| std-math-library#9.11 | informative | conscious omissions |
| std-math-library#10, #10.1 to #10.15 | blocked-by-rung | vectorised elementary kernels (G2f, G10); `10.10` is informative |

Doc example census: 22 blocks, 15 gated, 3 module, 3 decl-only, 1 test (`tests/stdlib/math/doc_census.expect`).

## Name map of the integer part of the export list

The document names are generic over the integer width; the concrete names carry the type suffix `S` (`i8 i16 i32 i64 u8 u16 u32 u64`), see INTERFACES.md.

| Document name | Concrete name |
| :--- | :--- |
| checked_add, checked_sub, checked_mul, checked_div, checked_pow | math_checked_add_S, math_checked_sub_S, math_checked_mul_S, math_checked_div_S, math_checked_pow_S |
| wrapping_add, wrapping_mul | math_wrapping_add_S, math_wrapping_mul_S (and sub, neg) |
| saturating_add, saturating_sub, saturating_mul | math_saturating_add_S, math_saturating_sub_S, math_saturating_mul_S |
| overflowing_add, overflowing_mul | math_overflowing_add_S, math_overflowing_mul_S (and sub) |
| widening_mul | math_widening_mul_u64, math_widening_mul_i64 |
| div_floor, mod_floor, div_euclid, rem_euclid, div_ceil | math_div_floor_i64, math_mod_floor_i64, math_div_euclid_i64, math_rem_euclid_i64, math_div_ceil_i64 (and the u64 forms) |
| gcd, lcm, extended_gcd | math_gcd_u64, math_lcm_u64, math_extended_gcd_i64 (and the i64 forms) |
| mod_pow, mod_inverse | math_mod_pow_u64, math_mod_inverse_u64 |
| isqrt, isqrt_exact, icbrt, ilog2, ilog10 | math_isqrt_u64, math_isqrt_exact_u64, math_icbrt_u64, math_ilog2_u64, math_ilog10_u64 |
| factorial, comb, perm | math_factorial_u128, math_comb_u128, math_perm_u128 |
| is_prime, next_power_of_two, is_power_of_two | math_is_prime_u64, math_next_power_of_two_u64, math_is_power_of_two_u64 |
| popcount, leading_zeros, trailing_zeros, rotate_left, rotate_right, byte_swap, bit_reverse | math_popcount_S, math_leading_zeros_S, math_trailing_zeros_S, math_rotate_left_S, math_rotate_right_S, math_byte_swap_S, math_bit_reverse_S (S in u8 u16 u32 u64) |
| MathError | MathError (same enum) |

## Names of the document that are not provided (blocked-by-rung)

Floating point (G2f): abs, signum, clamp, min, max, minimum, maximum, lerp, midpoint, mul_add, sincos, to_radians, to_degrees, powi, frexp, ldexp, modf, ulp, next_up, next_down, is_close, ulps_between, fsum, kahan_sum, prod, dist, hypot_n, sqrt_checked, log_checked, acos_checked, pow_checked, rsqrt_fast, rsqrt_fast2, sqrt, rsqrt, sin, cos, tan, atan2, exp, log, log2, pow, E, PI, PI_2, PI_4, TAU, SQRT_2, LN_2, LN_10, EPSILON, EPSILON_F32, MIN_POSITIVE, MAX, the kernel names exp_f32x8, exp_f64x2, exp_f64x4, exp_f64x8, log_f32x8, log_f64x2, log_f64x4, log_f64x8, sincos_f32x8, sincos_f64x4 and the coefficient tables ATAN_A_F32_BITS, ATAN_A_F64_BITS, COS_C_F32_BITS, COS_C_F64_BITS, EXP_Q_F32_BITS, EXP_Q_F64_BITS, LOG_L_F32_BITS, LOG_L_F64_BITS, SIN_S_F32_BITS, SIN_S_F64_BITS, TWO_OVER_PI_1216, KernelScheme, KernelSpec, kernel_spec, FmaProfile.
Matrix, FFT, geometry (G2f, G10, G7): Mat4x4, Mat4x4Ext, Vec3f, Quat4, Quat4Ext, EulerAngles, Complex64, FftPlan, FftAlgo, WindowFunction, fft_1d, ifft_1d, fft_1d_with, fft_1d_async, fft_execute, the schedule constructor and its cache clear (names in tests/stdlib/math/RENAMES.md), fft_pipeline_fsm, gemm, gemm_async, gemm_raw, and the state structs $state_fft_configured, $state_fft_windowed, $state_fft_butterfly_exec, $state_fft_normalized, $state_fft_complete, $state_fft_numerical_overflow.
