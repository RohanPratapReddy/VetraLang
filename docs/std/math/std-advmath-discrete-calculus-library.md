# STANDARD DISCRETE CALCULUS LIBRARY ($std::advmath::discrete_calculus)

- **NOTE**: host for `adv-math-calc/discrete/calculus/*`; module `advmath_discrete_calculus.vtra`. `COMPUTE`, snake_case; errors `MathError` (numbers PENDING in `E12000`..`E12999`). Complements [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) and [`std-numerics-library.md`](std-numerics-library.md).

| method | inputs | outputs | errors | fallback | catalog dir |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `diff_forward`, `diff_backward`, `diff_central`, `fd_weights` (Fornberg) | samples, grid, order | stencil/values | `GridTooShort`, `NonMonotoneGrid` | lower order | `finite-differences` |
| `antidifference`, `sum_closed_form`, `gosper_sum` | term | closed form | `NotSummable` | numeric sum, Euler-Maclaurin | `discrete-sums` |
| `recurrence_solve`, `map_fixed_points`, `schur_jury_stable` | coefficients | solution/verdict | `Singular` | iterate | `difference-equations` |
| `lattice_pde_step`, `von_neumann_stable` | scheme | field/verdict | `CflViolated` | smaller step | `partial-difference-equations` |
| `dec_grad`, `dec_div`, `dec_curl`, `hodge_star`, `cotan_laplacian` | mesh/graph | cochains | `NotManifold` | combinatorial Laplacian | `discrete-vector-calculus` |
| `q_derivative`, `q_integral`, `timescale_delta` | f, q/mu | value | `QOutOfRange` | q->1 limit | `q-time-scale` |
| `symplectic_step`, `discrete_euler_lagrange` | action | trajectory | `NonConvergent` | implicit solve | `discrete-variational` |
| `asymptotic_of`, `stolz_cesaro`, `saddle_point_coeff` | sequence | expansion | `NoAsymptotic` | numeric extrapolation | `discrete-asymptotics` |
