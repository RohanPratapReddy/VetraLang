# control module: interfaces and conventions

Facade `../control.vtra`, parts `exact`, `surface` in this folder. Import `$import: $sm::control;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-control-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`ctl_surface_name(i)`, `ctl_surface_kind(i)`) | the real types |

Built: transfer function algebra, exact Routh and Jury stability, state space simulation, controllability, PID in Q32.32. Prefix of the functions: `ctl_`. Gated entries answer `ADV_E_GATE`.
