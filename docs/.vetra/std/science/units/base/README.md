# std/science/units/base

Quantities with dimension checking (exact rational values, rational dimension exponents over L M T I Th N J and Information with the bit as base). Design: docs/conventions/units-and-dimensional-analysis.md sections 10 to 15. Import: `$import: $sm::units::base;` (root `sm` = std/science).

Modules: errors, number (checked int64), dimension, quantity (24 slot record, value arithmetic), arith (dimension checked operations), registry (unit records, scoped user units), convert (make, in_units, convert_to, to_base, rounding, queries), text (parse and format), container (Vec, Mat, Tn, tuples).
Tests: vetra/tests/stdlib/science/units (base: arith, convert, text, registry, container; table: lookup). Gate: `sh vetra/tests/stdlib/science/units/run.sh`.

Added modules (2026-11-21): dimset (mechanics only, charge based, natural units maps on the exponent vector), homogeneity (sum and equation homogeneity checks, the library side of `$dim_check`), buckingham (Buckingham pi helper, exact integer nullspace). Tests: base/dimset, base/pi_groups, base/homogeneity.
