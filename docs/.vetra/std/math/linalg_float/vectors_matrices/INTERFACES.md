# linalg_float vectors_matrices: interfaces

Import `$import: $sm::linalg_float::vectors_matrices;` (compile with `--root sm=<vetra>/std/math`, language level six with the float features). Status `int64`: 0, else a code of `advanced_math_common/gate` or of the module. Slices carry the lengths; matrices are row major.

Built: `vmat_execute_tiled_gemm_pipeline` (C = A B over float64 in 32 by 32 by 32 tiles; ADV_E_SHAPE when the inner extents differ, ADV_E_LENGTH for short buffers).
