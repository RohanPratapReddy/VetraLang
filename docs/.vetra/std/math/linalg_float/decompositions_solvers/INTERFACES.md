# linalg_float decompositions_solvers: interfaces

Import `$import: $sm::linalg_float::decompositions_solvers;` (compile with `--root sm=<vetra>/std/math`, language level six with the float features). Status `int64`: 0, else a code of `advanced_math_common/gate` or of the module. Slices carry the lengths; matrices are row major.

Built: `ldec_krylov_work_len`, `ldec_solve_preconditioned_krylov_pipeline` (Jacobi preconditioned restarted GMRES, restart min(n, 30), relative preconditioned residual 1e-10, at most 50 restarts; ADV_E_SINGULAR on a breakdown or non finite data, LAF_E_NO_CONVERGENCE 12254), `ldec_eigh_jacobi` (cyclic Jacobi, eigenvalues ascending, unit vectors in columns, largest component positive).
