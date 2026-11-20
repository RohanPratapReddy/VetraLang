# fraction: interfaces

Facade `vpi.vtra`; import `$import: $sc::fraction;`. Level 8. Prefix `fr_`; status `int64` (0 success, `ERR_FRAC_*`). `Frac {bool sign; uint64 num; uint64 denom}` (24 bytes, 8 aligned); canonical form: denom != 0, zero is (false, 0, 1), gcd 1. Tag block 0xB_.

| Part | Exports |
| :--- | :--- |
| `errors` | status, `FRAC_SIZE`, `FRAC_ALIGN`, `FRAC_TAG`, `FRAC_DEFAULT_MAX_DENOM` |
| `base` | gcd, lcm, overflow checked mul and add, 128 bit product, make, new (signed pair), from_int, from_uint, reduce, neg, abs, add, sub, mul, div, inv, pow, cmp and relations, floor, ceil, trunc, round (half even, ndigits 0 to 18), divmod, fmod, predicates, hash, `fr_op_*` hooks |
| `convert` | from_float (exact), to_float, from_str, to_str, as_integer_ratio, to_mixed, continued fractions, limit_denominator, mediant, farey_neighbors |

Results that do not fit the uint64 magnitudes return `ERR_FRAC_OVERFLOW`; comparisons use exact 128 bit products.
