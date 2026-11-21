# DECIMAL FLOAT LIBRARY (::decimal_float)

- **NOTE**: Support module of the text readers and formatters (config_readers TOML floats, text_locale atof, str and format_string): the exact conversion between decimal text and binary64. Not a Python module; the reference behaviour is `float(text)` and the `%e`, `%f`, `%g` conversions of the C library and the Python `%` operator.
- **NOTE**: Snake_case, no digits in identifiers; round half to even; no allocation (fixed capacity big integers in static scratch).

## 1. Purpose
`df_from_decimal(digits, exp10)` gives the double nearest to the integer written by the digits times 10^exp10 (correct for any digit count: digits past 800 act as one sticky digit), `df_parse_float(text)` parses the text of `float()`, `df_format_fixed`, `df_format_exp` and `df_format_general` produce the exactly rounded digits of `%f`, `%e` and `%g`.

## 2. Algorithm
Both directions are one exact quotient of two big integers: a double is mantissa times 2^e, a decimal is digits times 10^e10; the quotient is found by shift and subtract over 54 quotient bits (parse) or the whole integer part (print), then rounded half to even by comparing twice the remainder with the divisor.

## 3. Error handling
`df_from_decimal` answers 1 for a byte that is not a decimal digit; every other function answers a length or 0. Overflow gives infinity, underflow gives zero.

## 4. Tests
`vetra/tests/stdlib/core/misc_modules/config_readers/toml_scalars` (the bit patterns of 24 hard values) and `vetra/tests/stdlib/core/system_services/locale_numeric` (about 110 `%` conversions, atof and str).
