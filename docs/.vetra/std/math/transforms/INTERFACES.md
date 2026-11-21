# transforms module: interfaces and conventions

Facade `../transforms.vtra`, parts `fixedfft`, `surface` in this folder. Import `$import: $sm::transforms;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-transforms-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`tr_surface_name(i)`, `tr_surface_kind(i)`) | the real types |

Built: radix 2 FFT, DFT, DCT-II, power spectrum, fftshift in Q32.32 (exact modular forms are in advmath_discrete_transforms). Prefix of the functions: `tr_`. Gated entries answer `ADV_E_GATE`.
