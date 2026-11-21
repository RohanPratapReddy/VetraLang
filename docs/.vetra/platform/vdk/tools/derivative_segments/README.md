# derivative_segments

Generator of the four columns that follow the original 40 columns of `docs/adv-math-calc/calculus/grad/derivatives-unified.csv` (awk and sh only).

The file also carries trailing `@domain` rows (id-space domain table) and `@set` rows (regex pattern sets) in the same 44 columns; the generator copies them through unchanged.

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

The script rewrites the CSV in place, is idempotent (columns 41 to 44 are recomputed from the first 40), and refuses to write when the first 40 columns would change. The 40 original columns are the committed data: the old Python scripts that built them were removed from the tree and remain in git history. Test: `sh vetra/tests/tools/derivative_segments_test.sh`.

Float literals: integer constants of float expressions are written with a decimal point (`1.0`, `2.0 * x`), because the front end refuses `float64` mixed with integer operands; the exponent of `**` stays an integer.

Files: `derivative_segments.awk` (generator), `derivative_segments.sh` (in-place driver), `fill_hex_cache.sh`, `wrap_forms.awk`, `hex_convert_main.vtra` (hex columns), test `tests/tools/derivative_segments_test.sh`.

## Pack forms of the rule rows (add-only, 2026-11-21)

The rows of kind `Rule` whose expression is a superposition of abstract function calls of the differentiation variable (constant factor, sum, difference, linear combination: `c * f(x)`, `f(x) + g(x)`, `f(x) - g(x)`, `a*f(x) + b*g(x)`), a product of such calls (`f(x) * g(x)`) or a chain of calls (`f(g(x))`, `f(u)`) get one more form in column 41 and a pack derivative in column 42, written with the compile-time packs of `docs/conventions/struct,classes-and-functions.md` Section 30.7:

| Shape of the expression | Definition used | Value form (column 41) | Derivative (column 42) |
| :--- | :--- | :--- | :--- |
| sum of terms `k_i * f_i(x)` | `superposition_rule` | `superposition_rule({k1, k2}, {f, g}, {{x}, {x}}, {{}, {}})` | the same call over the derivative callables: `superposition_rule({k1, k2}, {df, dg}, {{x}, {x}}, {{}, {}})` |
| product `f_1(x) * .. * f_n(x)` | `multivariate_product_rule` | `multivariate_product_rule({f, g}, {{x}, {x}}, {{}, {}})` | the sum over i of the product with the i-th factor replaced by its derivative: `multivariate_product_rule({df, g}, ..) + multivariate_product_rule({f, dg}, ..)` |
| chain `f_n(..f_1(x))` | `chain_rule` (innermost callable first) | `chain_rule({g, f}, {{x}, {}}, {{}, {}})` | the product of the derivatives, each at the value of the chain below it: `multivariate_product_rule({dg, df}, {{x}, {chain_rule({g}, {{x}}, {{}})}}, {{}, {}})` |

Each pack form is one text: the `$fn` definition(s) of the rule function (the owner's text), a wrapper `$fn:"seg_p<hex>p"(fn(float64) -> float64 f, .., float64 x) -> float64 { $ret <pack call>; }` over the parameters of the row, and the call `y <- seg_p<hex>p(f, .., x)` (derivative: `seg_p<hex>pd`, `dy <-`). `wrap_forms.awk` keeps the leading rule definitions as they are and builds `form_main` from the wrapper. The abstract functions are function-valued parameters, so the converter instantiates the rule once per shape with `$callable` parameters (indirect calls).

The derivative replaces the old column 42 text of the row only when it is `#exact`: the value of the pack derivative, built as a tree over the same sample callables as the other `#exact` checks (`f = sin`, `g = u*u + 1`, `h = exp(u/2)` with their analytic derivatives, `selfcheck`), equals the central difference of the expression. The check evaluates the tree that the pack call denotes (the pack functions themselves have no oracle run in this tool); the conversion check is the VBF verifier (`hex` columns). Rows changed: pids `0x0000`, `0x0001`, `0x0002`, `0x0003`, `0x0007`, `0x000e`, `0x00b6`. Not covered (no pack function expresses them): quotient and reciprocal rules, the power rules, rows whose terms are plain variables (`(u + v)'`), `n`-term sums without calls, matrix and integral rules.

## Precedence of the unary minus (add-only, 2026-11-21)

The conventions (`constants,notations-and-operators.md` Section 2.4, and the front end) bind a unary minus tighter than `**`: `-x**2` is `(-x)**2` in Vetra. The expression texts of the registry read `-x**2` the mathematical way, as `-(x**2)`, and the parser of this tool keeps that reading. The printer now writes the operand of a negation in parentheses whenever it is a power (`-(x**2)`, in the operator form `-(x * x)`), so no form relies on the precedence; every other place already parenthesised its operands (`wrap` with the binding level of each operator, the exponent in parentheses unless it is a number, a variable or a constant, `e**(..)`, `(..)**0.5`). The approximation templates start no term with a unary minus before a power.
