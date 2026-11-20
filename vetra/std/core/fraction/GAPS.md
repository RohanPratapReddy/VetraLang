# fraction: gaps

| Item | Status |
| :--- | :--- |
| construction, reduction, arithmetic with cross cancellation, comparisons, rounding, predicates, hash, text, float, continued fractions, limit_denominator, mediant, Farey neighbours | done over uint64 magnitudes |
| wider `$_dtype` (uint128 .. uint16k) and elastic `$vmem` width packing, SoA columns | blocked: no generic struct parameter; big integers not wired (std/math wide_integer is 128 bit only) |
| `from_decimal` and `to_decimal` | in `decimal` (`dc_to_frac`, `dc_from_frac`) |
| `$operator` overloads, `$impl` / `$cls` composition | blocked: no user operator declaration; `fr_op_*` are the hooks |
| `from_float` for float32 and float128 | float64 only |

Rigorous tests needed later: overflow edges at 2^64, round half even for ties at every ndigits, limit_denominator on random inputs against the oracle, Farey order up to 30.
