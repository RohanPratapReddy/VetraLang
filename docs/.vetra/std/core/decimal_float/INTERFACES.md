# decimal_float: interfaces

Facade `vpi.vtra` (level 6); import `$import: $sc::decimal_float;`. Parts: `bignum` (`BigNum`, `bn_*`), `convert` (`df_from_decimal(digits, exp10, &float64) -> int64`, `df_scaled_round`, `df_decompose`, `df_infinity`), `parse` (`df_parse_float(text, &float64) -> int64`, 0 or 1), `format` (`df_format_fixed(x, frac, out)`, `df_format_exp(x, prec, upper, out)`, `df_format_general(x, prec, upper, alt, out)`, `df_exponent_estimate`; each returns the length, 0 when out is too short; x finite and not negative). Contracts are in the header comment of each file.
