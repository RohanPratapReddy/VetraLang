# linalg_tensors module: interfaces and conventions

Facade `../linalg_tensors.vtra`, parts `shape`, `surface` in this folder. Import `$import: $sm::linalg::tensors;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-linalg-tensors-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`ten_surface_name(i)`, `ten_surface_kind(i)`) | the real types |

Built: shape model: numel, strides, broadcast, ravel, unravel, permute, axis sum, transpose, tensordot as matmul. Prefix of the functions: `ten_`. Gated entries answer `ADV_E_GATE_MATRIX_TENSOR`.
