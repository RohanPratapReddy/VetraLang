# ADV-MATH-CALC CATALOG COVERAGE INDEX (`docs/adv-math-calc` -> `docs/std/math`)

- **NOTE**: read-only catalog (`docs/adv-math-calc`, owner-locked); this map is add-only. Each continuous catalog = `<name>.md` (rule catalog) + `<name>-tree-container.md` (`$std::tree::<name>`, [`../graphs/std-trees-containers-library.md`](../graphs/std-trees-containers-library.md)) + `*-shadow-tree-engine.md` where present (AST-aligned rule matcher/technique ladder). Numeric leaves go to the host docs below. Tree errors: `E12600`..`E12979` (PENDING per-container slots). Discrete tree: `DISCRETE-INDEX.md`, 14 transform + 8 calculus + 14 math catalogs.
- Status: HOSTED = host doc has "Catalog methods" section; NEW = new doc created here; GAP = no numeric host beyond tree.

## 1. Continuous catalogs

| catalog (under `../../adv-math-calc/`) | topic | methods | host doc / section | status |
| :--- | :--- | :--- | :--- | :--- |
| `calculus/grad/derivatives.md` (+csv, regex, shadow engine) | derivatives/gradients | `derivative`, `gradient`, `jacobian`, `hessian`, regex rule match | [`std-advmath-calculus-limits-library.md`](std-advmath-calculus-limits-library.md) Catalog methods | HOSTED |
| `calculus/integral/integrals.md` (+shadow) | antiderivatives, definite, quadrature | `integrate`, `integrate_definite`, `integrate_numeric`, technique ladder | calculus-limits; numeric rows [`std-numerics-library.md`](std-numerics-library.md) | HOSTED |
| `calculus/limits/limits.md` (+shadow) | limits | `limit`, l'Hopital, Gruntz, squeeze | calculus-limits | HOSTED |
| `calculus/residues/residues.md` (+shadow) | residues, contour | `residue`, `contour_integral` | calculus-limits; `std-advmath-series-approx` (Laurent) | HOSTED |
| `calculus/differential-equations/ode/ode.md` | ODE classes+solutions | `ode_classify`, `ode_solve_symbolic`, fallback numeric | [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) | HOSTED |
| `calculus/differential-equations/pde/pde.md` | PDE | `pde_classify`, `pde_solve_separable` | diffeq | HOSTED |
| `calculus/vector-calc/curl`, `divergence` | curl/div identities | `curl`, `divergence` | [`std-advmath-geometry-fields-library.md`](std-advmath-geometry-fields-library.md) | HOSTED |
| `math/series/series.md` | series expansion/sums | `series_expand`, `series_sum`, convergence | [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) | HOSTED |
| `math/sequences/sequences.md` | sequences, recurrences | `sequence_closed_form`, `sequence_limit` | series-approx | HOSTED |
| `math/functional-approx/functional-approx.md` (+shadow) | Pade, Chebyshev, minimax | `approximate_function` | series-approx | HOSTED |
| `math/partial-fractions/*` | partial fractions | `apart`, `together` | [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) | HOSTED |
| `math/algebra/factor-expand`, `solve` | factor/expand, solve | `factor`, `expand`, `solve_equation` | [`std-advmath-roots-optimize-library.md`](std-advmath-roots-optimize-library.md), polynomials | HOSTED |
| `math/linear-algebra/eigen`, `matrix` | spectral theory, matrix identities | `eigen_catalog_lookup`, `matrix_identity` | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md), vectors-matrices | HOSTED |
| `transforms/fourier`, `inv-fourier` | CTFT pairs/properties | `fourier_rule`, `inv_fourier_rule` | [`std-transforms-library.md`](std-transforms-library.md) | HOSTED |
| `transforms/laplacian`, `inv-laplacian` | Laplace pairs | `laplace_rule`, `inv_laplace_rule` | transforms; LTI in [`std-control-library.md`](std-control-library.md) | HOSTED |
| `transforms/z-tranform`, `inv-z-transform` | Z pairs/ROC | `z_rule`, `inv_z_rule` | transforms; signals | HOSTED |
| `transforms/hankel-transform`, `mellin-transform` | Hankel, Mellin | `hankel_rule`, `mellin_rule` | transforms | HOSTED |

## 2. Discrete catalogs (`discrete/`, index `DISCRETE-INDEX.md`)

| catalog dir | topic | host doc / section | status |
| :--- | :--- | :--- | :--- |
| `transformations/dft`, `fft`, `fft2d-nd`, `dtft`, `real-trig`, `time-frequency` | DFT/FFT/DTFT/DCT/STFT | transforms Catalog methods; signals | HOSTED |
| `transformations/discrete-laplace`, `convolution` | lattice Laplace, convolution algos | [`std-advmath-discrete-transforms-library.md`](std-advmath-discrete-transforms-library.md) | NEW |
| `transformations/ntt`, `walsh-hadamard`, `dwt`, `graph-signal`, `hilbert-radon`, `hankel-mellin-kl` | NTT, WHT, wavelets, graph FT, Radon, KLT | discrete-transforms (+ transforms) | NEW |
| `calculus/*` (8 dirs) | finite diff, sums, difference eq, PDE lattice, DEC, q/time-scale, variational, asymptotics | [`std-advmath-discrete-calculus-library.md`](std-advmath-discrete-calculus-library.md) | NEW |
| `math/combinatorics`, `discrete-probability`, `recurrences-genfuncs` | counting, genfuncs | [`std-advmath-combinatorics-prob-library.md`](std-advmath-combinatorics-prob-library.md) | HOSTED |
| `math/graph-theory`, `discrete-optimization` | graphs, matroid/flow | [`../graphs/std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md) | HOSTED |
| `math/discrete-linear-algebra`, `algebraic-structures` | GF/lattice/Smith | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) | HOSTED |
| `math/discrete-geometry` | polytopes, matroids | [`std-advmath-geometry-fields-library.md`](std-advmath-geometry-fields-library.md) | HOSTED |
| `math/number-theory`, `boolean-algebra`, `logic-proofs`, `sets-relations-functions`, `automata-languages`, `coding-crypto`, `algorithm-complexity` | number theory, logic, automata, coding | [`std-advmath-discrete-math-library.md`](std-advmath-discrete-math-library.md) | NEW |

## 3. Gaps
- `$std::tree::<name>` for the 36 discrete containers not in bootstrap tables (PENDING rows).
- No numeric host for: Mellin/Hankel beyond FFTLog (transforms covers `fht`); `E12600..E12979` slots unassigned; ML integrals (P07.C19) route to `std-ml`/`std-dl-data-amp-distributions`.
