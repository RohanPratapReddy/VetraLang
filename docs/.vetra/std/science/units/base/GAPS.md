# units base: gaps (honest)

- No binary floating point storage (a level six evaluation module: to_f64, exp/sin of dimensionless values) and no Tn contraction, transpose or matrix-matrix product.
- Values are checked int64 rationals: magnitudes beyond int64 after exact normalisation are `ERR_UNIT_OVERFLOW` (YiB * 123456789 is representable only through the power of two field; sums that need alignment overflow).
- Irrational tags (pi, ln 2, ln 10) are exact symbols: mixing different tags is `conversion is not exact`; no numeric evaluation of them.
- BUILT (2026-11-21): alternative dimension sets (dimset), Buckingham pi helper (buckingham), equation homogeneity (homogeneity); the front end directives `$unit` and `$dim_check` exist in platform/vdk/frontend (see its GAPS). Not built: a `$dimset` source directive (the library functions are the interface).
- Printed tags (`*pi^k`) and absolute temperatures (printed as K) do not round trip through the parser.
- OQ-U1: the project convention KiB = 1024 BITS differs from ISO/IEC 80000-13 (KiB = 1024 bytes); kept as decided by the owner.
