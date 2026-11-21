# derivative_segments

Generator of the four columns that follow the original 40 columns of `docs/adv-math-calc/calculus/grad/derivatives-unified.csv` (awk and sh only).

| Column | Name | Content |
| :--- | :--- | :--- |
| 41 | `vetra_segments` | `[form, form, ...]`: up to 10 equivalent Vetra code segments of the row's `expression`, one line each, statements separated by `;`. |
| 42 | `vetra_derivative_segment` | derivative as one Vetra line, starting with a method tag and a space. |
| 43 | `vbf_hex_segments` | `[hex, hex, ...]` aligned with column 41; the VBF module hex of each form, `none` where the form was not converted. |
| 44 | `vbf_hex_derivative` | VBF module hex of column 42, or `none`. |

Cells that contain a comma or a quote are wrapped in double quotes with embedded quotes doubled; the original 40 columns keep their exact bytes.

## Forms (column 41)

The expression text is parsed (candidates: the text, the part after `Name: `, the right side of ` = `, the part before `;` or `, `, a trailing derivative mark removed). Identifiers must be known functions (`exp ln sin ... erf Gamma psi sigmoid relu softplus gelu ...`), `pi`, `e`, single-letter or lettered-digit variables, or the abstract function names `f g h u v F G w` (also `f'`, `f''`, written `df`, `ddf`), which become function-valued parameters `fn(float64) -> float64 f`. When the text parses, the forms are, in this order and without duplicates:

1. inline with library names (`num_exp`, `num_log`, `lay_sigmoid`, `lay_relu`, `lay_softplus`, `num_erf`, `num_tgamma`, `sqrt`, `fabs`, ...; functions without a std name are written as their inline expansion, for example `atanh` as a logarithm);
2. inline with the document's names (`exp(x)`, `ln(x)`, `abs(x)`);
3. operator form (`e**(x)`, `x * x`, `x**0.5`);
4. fully expanded form (sigmoid, softplus, silu, gelu, ... written out);
5. multi-statement form with temporaries (`float64 t1 <- ...; y <- ...`);
6. `$fn` definition plus call (`$fn:"seg_p0001"(float64 x) -> float64 { $ret ...; }; y <- seg_p0001(x)`) and the same with temporaries;
7. approximation forms of a root call: Taylor or Pade polynomials, stable variants (softplus with `fmax` and `fabs`);
8. lookup-table form: 33 knots, linear interpolation, over the first interval of `[-4,4]`, `[0.05,8]`, `[0.01,1]`, `[-1,1]`, `[1,9]`, `[0,2*pi]` where the function is finite at all knots;
9. elementwise loop over a vector (rows of domain `ML` with one variable).

Rows whose expression is prose (about 93 percent of the registry: laws, tables, structures) cannot be translated; they get the catalog-bound forms `y <- pat_p<hex>(x)` and a `$fn` over the function-valued parameter, plus the library call forms of the matching tensor operation when the text names one (`lay_softmax`, `dlc_matmul`, `lay_mse`, `lay_cross_entropy`, `smm_transpose_ref`, `dlc_dot`, `dlc_sum`, `dlc_mean`). The pattern name `pat_p<hex>` is the pid of the registry row (`pat_p0001` for pid `0x0001`).

## Derivative segment (column 42) and tags

The generator tries in order:

| Tag | Meaning |
| :--- | :--- |
| `#exact` | the row's `derivative` field (or a candidate cut of it, also with a leading `gx = g * ` removed) parses and its value equals the central difference of the expression at up to ten sample points (tolerance `2e-5 * (1 + |cd|) * (1 + |x|)`, at least two valid points); A derivative that cannot be validated (the self check cannot evaluate a function of the expression) is never tagged `#exact`; it falls through to `#approx` or `#numeric`. Rows with abstract function parameters are written as a `$fn` over the parameters. |
| `#approx` | the derivative field did not check out, the expression is one root call (exp, sin, cos, sinh, cosh, atan, tanh, sigmoid, erf, log1p) of the bare variable: a Taylor polynomial of the derivative (accurate near 0). |
| `#lookup` | single variable, evaluable expression: a 33-knot table of central-difference values with linear interpolation, written as one `$fn`. |
| `#numeric` | fallback: central difference `dy <- (f(x + h) - f(x - h)) / (2 * h)` with `h <- 6.0554544523933395e-6 * (fabs(x) + 1.0 + fabs(fabs(x) - 1.0)) / 2.0`, that is `cbrt(eps) * max(|x|, 1)` for `float64` (max written with `fabs` only, so that it converts). The step variable is `hs` when the row has a variable named `h`. `f` is the `$fn` of the expression, or `pat_p<hex>` for prose rows. With several variables the derivative is taken with respect to `x` if present, else the first variable. |

## Hex columns

Columns 43 and 44 hold the VBF module bytes (hex, the `.vbf` image written by the front end converter) of each form wrapped as a function of the row's `float64` variables. `fill_hex_cache.sh` produces them:

1. `derivative_segments.sh -f` lists every segment text; they are deduplicated by text (151,784 distinct texts for 48,961 rows).
2. `wrap_forms.awk` wraps each text as one unit: a leading `$fn` definition is kept (its `float64 t <- ...` lines become `$var: float64 t <- ...`) and `$fn:"form_main"` returns the call; plain statements become the body of `form_main` over the free names, the last `y <- E` or `dy <- E` becomes `$ret E`. Texts without a usable shape (vector loops, bare library calls without assignment) become `$skip_unit;`, which the front end refuses.
3. `hex_convert_main.vtra` (built once with the bootstrap compiler; BOOT_COMPILER, or built from the committed unit when unset) reads units separated by `#form_break` and prints `ok HEX` or `err LINE MESSAGE` per unit through `cv_convert_stream`; the bytes are `cv_out[0:cv_stat[0]]` after the verifier accepted the module. Batches of 400 units, one process per core; a batch with a wrong line count is redone unit by unit (checked: batch and single conversion agree on a 300 unit sample).
4. The cache (`hex<TAB>text`, only for accepted units) goes to `derivative_segments.sh -x`; a text that is not in the cache keeps `none`. Hex is never guessed.

Column 43 keeps the full per-form list (the file is 52 MB, far below the 400 MB limit); no sidecar file.

Conversion state (front end of this tree, 2026-11-20): 2,802 of 151,784 distinct texts convert (1.8 percent). In the file: column 43 has 3,658 hex values for 105,448 forms (1,974 rows have at least one), column 44 has 385 of 48,961 (126 of 756 `#exact`, 259 of 46,688 `#numeric`, none of `#lookup` and `#approx`). Top refusal messages: `call of an unknown function` 95,052 (the `pat_p<hex>` catalog calls of prose rows, `num_*` library calls, `ln`, `abs`), `parameter type named not in the converted subset` 46,026 (function-valued parameters `fn(float64) -> float64`), `statement not in the converted subset` 3,519 (`$buf` tables, loops), `expected a punctuation token` 2,875 (`**` is not in the converted subset), `name not in the converted subset` 1,375 (`e`, `pi`). Calls the front end does not know yet: `num_log num_sin num_cos num_tan num_tgamma num_tanh num_atan num_cosh num_sinh num_riemann_zeta num_exp num_erf num_asin num_acos num_fmax`; `sin`, `exp`, `sqrt`, `fabs` and plain arithmetic convert. Re-run `sh fill_hex_cache.sh` after the front end learns more; it fills more cells and changes nothing else.

Conversion state after the math forms pass (2026-11-21): `**`, `pi e tau inf nan`, `abs min max sec csc cot Gamma lay_*` aliases, local `$buf` tables, `$callable` parameters and indirect calls are in the front end. The function-valued parameters (`fn(float64) -> float64`, same as `$callable[(float64) -> float64]`) now convert in the front end and stop at the VBF library, which has no `call.ind` row yet (`vbf.verify ... unknown mnemonic`); `pat_p<hex>(x)` calls stay refused (`call of an unknown function`). The `y` of a form is a free variable unless an earlier statement assigns it (wrap_forms.awk).

## Use

    sh derivative_segments.sh [-s STATS] [-x HEXCACHE] [CSV]

The script rewrites the CSV in place, is idempotent (columns 41 to 44 are recomputed from the first 40), and refuses to write when the first 40 columns would change. `docs/adv-math-calc/calculus/grad/tools/derivatives_unify.py` rebuilds only the 40 original columns; run this script after it. Test: `sh vetra/tests/tools/derivative_segments_test.sh`.

Float literals: integer constants of float expressions are written with a decimal point (`1.0`, `2.0 * x`), because the front end refuses `float64` mixed with integer operands; the exponent of `**` stays an integer.

Files: `derivative_segments.awk` (generator), `derivative_segments.sh` (in-place driver), `fill_hex_cache.sh`, `wrap_forms.awk`, `hex_convert_main.vtra` (hex columns), test `tests/tools/derivative_segments_test.sh`.
