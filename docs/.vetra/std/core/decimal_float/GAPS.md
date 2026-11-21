# decimal_float: status

Exact conversion between decimal text and binary64 over fixed capacity big integers (6400 bits), round half to even, as a C library does. Built and tested against the reference float() and `%` formatting: random decimals with up to 30 digits and exponents to 330, midpoints between neighbouring doubles written exactly, subnormals, overflow and underflow (60000 conversions, no difference), the printf conversions f, e and g with precisions to 20 and the extremes of the range.

| Name | Status |
| :--- | :--- |
| `df_from_decimal` (digits and a power of ten to the nearest double) | built |
| `df_parse_float` (the text of float()) | built |
| `df_scaled_round`, `df_decompose` | built |
| `df_format_fixed`, `df_format_exp`, `df_format_general` (%f, %e, %g digits) | built |
| float32 and long double conversions | not built: no consumer; the conversion of a double to a narrower type is a language operation |

Limits: 800 significant digits are read exactly, further digits act as a sticky digit (which keeps the rounding exact); formatting precision up to about 400 digits; the module keeps static scratch big integers and is not thread safe.
