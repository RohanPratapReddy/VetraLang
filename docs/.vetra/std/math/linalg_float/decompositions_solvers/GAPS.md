# linalg_float decompositions_solvers: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| dense Jacobi preconditioned GMRES | done | tests solve_eigen: exact rational answer (11/19, 9/19, 34/19), residual of a 40 by 40 system, singular and empty cases |
| Jacobi eigen decomposition | done | tridiagonal (2, -1) eigenvalues 2 - 2 cos(k pi / 6), residual and orthogonality identities, 2 by 2 closed form |
| sparse input, ILUT and AMG preconditioners, QR, SVD, Schur | blocked | not built (dense Jacobi variants only); the document builds these on `SparseMat` and `LinearOperator` classes, which need classes and generics |
