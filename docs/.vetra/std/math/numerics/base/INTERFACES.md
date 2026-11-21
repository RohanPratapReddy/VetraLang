# numerics module: interfaces and conventions

Facade `../numerics.vtra`, parts `prng`, `dist`, `cmplx`, `fpbits`, `valarray`, `surface` in this folder. Import `$import: $sm::numerics::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-numerics-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`num_surface_name(i)`, `num_surface_kind(i)`) | the real types |

Built: splitmix, xoshiro, pcg, minstd, mt (engines match the C++ reference outputs), integer distributions, Q32.32 complex numbers, binary64 classification on bit patterns, valarray reductions. Prefix of the functions: `num_`. Gated entries answer `ADV_E_GATE_NUMERICS`.

Float scalar functions: see ../numerics_float (level six, own package) because a level one root cannot import a higher pragma unit.
