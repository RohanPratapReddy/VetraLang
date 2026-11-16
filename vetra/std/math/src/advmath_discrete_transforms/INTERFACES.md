# advmath_discrete_transforms module: interfaces and conventions

Facade `../advmath_discrete_transforms.vtra`, parts `integer`, `methods` in this folder. Import `$import: $sm::advmath_discrete_transforms;` (compile with `--root sm=<vetra>/std/math/src`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advmath-discrete-transforms-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advmath_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advmath_common/fixed`) or an exact rational `Rat` (`advmath_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`dtr_surface_name(i)`, `dtr_surface_kind(i)`) | the real types |

Built: NTT and convolution, Walsh-Hadamard, integer Haar, linear and cyclic convolution, Karatsuba. Prefix of the functions: `dtr_`. Gated entries answer `ADV_E_GATE`.
