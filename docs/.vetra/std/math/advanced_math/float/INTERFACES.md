# advanced_math_float: interfaces

## float (parts `float_*`)
Import `$sm::advmath_float` from a level six root. Slices are `&[float64]`; status int64 with results in out parameters. Names are those of the removed stubs (ser_*, dcalc_*, dtr_*, calc_gl_weights); signatures are listed at the head of each part.

## symbolic (parts `symbolic_*`)
`$import: $sm::advanced_math::float;` from a level six root. Text in, text out: `acat_<name>_text(str expr, int64 var, ..., &[uint8] out, &int64 n)` (var = letter index, x is 23). The level one stubs `acat_<name>` stay in advmath_catalog. Several results are separated by `;`, entries of a row by `,`.
