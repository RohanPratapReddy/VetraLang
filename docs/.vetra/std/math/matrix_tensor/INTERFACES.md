# matrix_tensor module: interfaces and conventions

Facade `../matrix_tensor.vtra`, parts `members`, `surface` in this folder. Import `$import: $sm::matrix_tensor;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-matrix-tensor-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`mten_surface_name(i)`, `mten_surface_kind(i)`) | the real types |

Built: the member table of the umbrella package. Prefix of the functions: `mten_`.
Also built here: `mten_torch_promote_types`, `mten_broadcast_shape`, `mten_errstate_pack`, `mten_errstate_field`, `mten_seterr_scoped`, `mten_seterr_restore`, `mten_linalg_tensor_pipeline_fsm` (transition function). Errors MTEN_E_BROADCAST 12363, MTEN_E_DTYPE 12365.
