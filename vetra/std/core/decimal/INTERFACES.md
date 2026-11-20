# decimal: interfaces

Facade `vpi.vtra`; import `$import: $sc::decimal;`. Level 8. Prefix `dc_`; status `int64` (0 success, `ERR_DEC_*`; invalid operation, division by zero and capacity overflow are statuses like the default traps of the Python decimal module). Tag block 0xC_.

`Dec {bool sign; uint8 kind; int64 exp; uint64 ndig; Arr[uint8:192] dig}`: value = (-1)^sign * digits * 10^exp, one decimal digit per byte, most significant first, zero keeps its exponent. Kinds `DEC_FINITE/INF/QNAN/SNAN`. `DecCtx {prec (1 .. 64), rounding}` with the eight modes `DEC_ROUND_*`. Values and results go through `&Dec`.

| Part | Exports |
| :--- | :--- |
| `errors` | status, `DEC_CAP` 192, `DEC_MAX_PREC` 64, kinds, rounding modes, `DEC_TAG` |
| `digits` | `dm_*` magnitude add, sub, compare, multiply, long division, integer square root |
| `core` | ctx, zero, inf, nan, from_parts, predicates, adjusted, round of digit strings, fix to precision, sign operations, cmp and relations, `dc_compare_total`, `dc_compare_total_mag` |
| `arith` | add, sub, mul, fma, div, rem, divmod, div_near, rescale, quantize, round, scaleb, shift, ulp, next_plus, next_minus, next_toward, max, min, max_mag, min_mag, normalize, sqrt, pow_int, `dc_op_*` hooks |
| `text` | `dc_from_str`, `dc_to_str`, `dc_to_sci_string`, `dc_to_eng_string` (400 byte buffers) |
| `convert` | from_int, from_uint, to_int, from_float (exact), to_float, from_frac, to_frac, as_tuple, hash |
| `gated` | exp, ln, log10, pow, cbrt, trig, hyperbolic, gamma, erf, agm: `ERR_DEC_NOT_IMPLEMENTED` |

Results are checked against the Python decimal module (prec 28 and 5, all eight rounding modes for quantize).
