# decimal: gaps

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
