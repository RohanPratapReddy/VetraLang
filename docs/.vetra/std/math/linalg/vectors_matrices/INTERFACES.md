# linalg_vectors_matrices module: interfaces and conventions

Facade `../linalg_vectors_matrices.vtra`, parts `intmat`, `surface` in this folder. Import `$import: $sm::linalg::vectors_matrices;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-linalg-vectors-matrices-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`vmat_surface_name(i)`, `vmat_surface_kind(i)`) | the real types |

Built: dot, norms, cross, transpose, matmul (checked and Q32.32), matpow, kron, toeplitz, vandermonde, Bareiss determinant. Prefix of the functions: `vmat_`.
Also built here: `vmat_get_blas_funcs`, `vmat_get_lapack_funcs` (symbolic routine names by dtype) with the tables `vmat_blas_routine_name` and `vmat_lapack_routine_name`.
