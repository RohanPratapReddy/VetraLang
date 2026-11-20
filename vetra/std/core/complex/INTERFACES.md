# complex: interfaces

Facade `vpi.vtra`; import `$import: $sc::complex;` (`--root sc=<vetra>/std/core/src`). Level 8. Prefix `cx_`; status `int64` (0 success, `ERR_CMPLX_*`).

| Part | Exports |
| :--- | :--- |
| `errors` | `CX_OK`, `ERR_CMPLX_DIV_ZERO/DOMAIN/PARSE/NOT_IMPLEMENTED/OVERFLOW/BUFFER/LENGTH`; layout (`CX_SIZE_F32` 8, `CX_SIZE_F64` 16, aligns 4 and 8) and DCVBF tag constants |
| `kernel` | private binary64 kernel (`cxk_*`: exp, log, sin, cos, atan_two, hypot, pow, floor, round) copied from numerics_float so the module has no heavy imports |
| `base` | `Cmplx {float64 real, imag}`, `CmplxF` (float32), `CmplxI` (int64 Gaussian integers); make, polar, conj, neg, add, sub, mul, div (status), inv, scale, mag, phi, unit, lerp, addcmul, addcdiv, comparisons (equality componentwise, ordering by magnitude), isclose, rounding, `cx_op_*` hooks, `cxi_*` (add sub mul divmod gcd norm) |
| `funcs` | sqrt, rsqrt, square, pow, pow_int, root, exp family, log family, circular, hyperbolic, inverse circular and hyperbolic, sinc, heaviside, `cx_complex_step` and `cx_central_difference` (closures `fn(Cmplx) -> Cmplx`) |
| `text` | `cx_format` ("(a+bj)", shortest float text, needs 64 bytes), `cx_parse` ("a", "bj", "a+bj", optional parentheses) |
| `vector` | sum, prod, mean, dot, vdot, norm, polyval, fill, linspace, vander over `&[Cmplx]` |
| `gated` | stubs returning `ERR_CMPLX_NOT_IMPLEMENTED` |

Values are passed and returned by value; division by zero inside formulas (tan, reciprocal) gives the nan complex.
