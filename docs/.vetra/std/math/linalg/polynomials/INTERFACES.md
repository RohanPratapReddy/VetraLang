# linalg_polynomials module: interfaces and conventions

Facade `../linalg_polynomials.vtra`, parts `intpoly`, `surface` in this folder. Import `$import: $sm::linalg::polynomials;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-linalg-polynomials-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`poly_surface_name(i)`, `poly_surface_kind(i)`) | the real types |

Built: integer polynomial arithmetic, composition, monic division, gcd mod p, resultant, Chebyshev, Hermite, Laguerre families. Prefix of the functions: `poly_`.
Also built here: `poly_mon_pack` and `poly_execute_groebner_buchberger_pipeline` (Buchberger over GF(p), grevlex, packed monomials of 8 bits per variable).
