# advanced_math_float: interfaces

## float (parts `float_*`)
Import `$sm::advanced_math::float` from a level six root. Slices are `&[float64]`; status int64 with results in out parameters. Names are those of the removed stubs (ser_*, dcalc_*, dtr_*, calc_gl_weights); signatures are listed at the head of each part.

## symbolic (parts `symbolic_*`)
`$import: $sm::advanced_math::float;` from a level six root. Text in, text out: `acat_<name>_text(str expr, int64 var, ..., &[uint8] out, &int64 n)` (var = letter index, x is 23). Several results are separated by `;`, entries of a row by `,`.

## solvers (parts `solvers_*`)
Expression text stands for the function arguments of the document (variable letters a to z, x is 23). Each pipeline returns a status int64 (0 ok, 12004 argument, 12000 domain, 12008 inexact, 12005 singular) and writes values through slices and out parameters; signatures are at the head of each part.

## rules (parts `rules_*`)
`acat_*_rule` take a pair index and parameters and return the value through an out parameter; `acat_ode_solve_symbolic` prints text into a byte slice; the sequence closed form returns a basis (kind, power, modulus, argument, coefficient) evaluated by `acat_sequence_form_eval`.
