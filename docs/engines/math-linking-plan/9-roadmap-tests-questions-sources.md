# PART 9: ROADMAP, TEST PLAN, OPEN QUESTIONS, SOURCES

## Table of Contents

1. Roadmap in dependency order
2. Test plan and reference values
3. Open questions for the owner
4. Sources

# 1. ROADMAP IN DEPENDENCY ORDER

| Stage | Content | Needs | Done when |
| :-: | :--- | :--- | :--- |
| A | Stop false success: full memo key or no memo; stamps only after checks; remove or fix A1 to A3, A5, A6, A9 to A11, A13, A18, A20, E1, E3, E4; a status for every non-success; correct claims in reports | nothing | every fault of part 1 has a failing-then-passing or honest-refusal test |
| B | Test suite outside the engine folders with the vectors of Section 2; hostile cases | A | suite runs; no reference value may be edited to pass |
| C | Typed expression graph, canonical form, structural matcher with parameters and side conditions, assumption engine, three-valued zero test | B | `sin x` variants and composite inputs reach the right rows |
| D | Data pipeline: structured rows with conditions and binding contract, corrections overlay, per-row numeric check | C | unchecked rows cannot be stamped exact |
| E | Exact arithmetic: big rationals, polynomials, square-free, factorisation, partial fractions, root isolation (evaluate reuse of `vlib/stdlib/math/linalg/polynomials`) | C | PF specification vectors pass and recombine |
| F | Evaluation back ends (float, complex with accurate tiny imaginary parts, dual, jet, interval) and the differentiation ladder of part 3 | C | part 3 table reproduced by repository tests |
| G | Request and answer contract, ladder driver, budgets, cycle guard, hand-off wiring into `solve()`, verification and stamps | C, D | every pipeline reachable from an engine; termination tests |
| H | Numeric kernel rebuild: quadrature, ODE with events and stiff solvers, roots, linear algebra, acceleration | B, F | part 4 failure cases return the stated statuses |
| I | Calculus ladders: limits, series, integral, residues | E, G, H | back checks green on catalog samples |
| J | Transforms: forward, inverse chain of part 2, Z with regions, Fourier conventions, Mellin, Hankel | E, G, I | part 6 vectors pass |
| K | Missing specifications (`ode`, `pde`, `curl`, `divergence`, inverse transforms, `solve`, `factor-expand`, `matrix`, `eigen`, discrete) | G | one specification per folder with ladder and measure |
| L | ODE, PDE, vector, matrix and eigen engines | E, H, K | refinement and substitution checks |
| M | Discrete folders, in the order number theory, discrete linear algebra, sums and finite differences, recurrences, transforms (convolution, DFT, FFT, NTT first), graph, logic, remaining | E, G, K | per folder vectors |
| N | Whole-system adversarial and random testing (fuzz expressions, cross-method, fault injection on budgets) | all | no wrong `exact`, `enclosed` or verified stamp in any run |

Ownership: stages touching `vdk/tools/vetrac/engines`, `vdk/tools/vetrac/lookups`, `vlib/_base/math` and `tools/adv_math_gen` must be coordinated with whoever is editing them. Changes to generated files belong in the generator.

# 2. TEST PLAN AND REFERENCE VALUES

Classes: reference vectors; hostile inputs (must refuse with the right status); metamorphic (linearity, shift, round trip, Parseval); verification (a planted wrong candidate must be rejected); termination (cyclic L'Hopital `sinh x/cosh x` at infinity, repeated integration by parts, transform sibling loops, budgets of 0 and 1); stamp honesty (no stamp without its check); determinism; memo (same expression, two points).

| Area | Input | Expected |
| :--- | :--- | :--- |
| derivative | `d(1/f)` | `-f'/f^2` |
| differentiability | cases of part 3 Section 5 | statuses listed there; `1e12 + x` never value 0 |
| integral | `x^(-1/2)` on `[0, 1]` | 2 |
| integral | `ln x` on `[0, 1]` | -1 |
| integral | `exp(-10^4 (x - 0.3)^2)` on `[0, 1]` | 0.017724538509055 |
| integral | `sin x / x` on `[0, inf)` | 1.5707963267949 |
| integral | `1/x` on `[-1, 2]` | diverges; principal value `ln 2` = 0.693147180560 only when asked |
| integral | `1/x` on `[1, inf)` | diverges |
| limit | `(1 - cos x)/x^2` at 0 | 0.5 |
| limit | `(x + sin x)/x` at infinity | 1, L'Hopital must not conclude |
| limit | `x^2 sin(1/x) / sin x` at 0 | 0 |
| limit | `1/x^2`, `ln\|x\|` at 0 | `+inf`, `-inf` (never a finite value) |
| limit | `cos(1/x)` at 0 | oscillates |
| series | `sum 1/k^2` | 1.644934066848 |
| series | Leibniz, 20, 30, 40 terms accelerated | 0.785398163397, stable |
| series | `sum 2^k`, harmonic | divergent or undetermined; never `1e30` |
| inverse Laplace | part 6 Section 2 | values there; delayed one is 0 for `t < 2` |
| inverse Laplace | `1/(s^2 + 1)` at `t` = 10, 30 | -0.544021110889, -0.988031624093, or `undetermined` |
| inverse Z | `1/(z - 2)`, causal | `x[0] = 0`, `x[1] = 1`, `x[3] = 4` |
| inverse Z | part 6 Section 2.3 | both columns |
| ODE | `y' = -1000 (y - cos t)`, `y(0) = 0`, at 1 | 0.541143235710 |
| ODE | `y' = y^2`, `y(0) = 1`, to 2 | leaves range near `t = 1` |
| ODE | `y' = y`, backward from `y(1) = e` to 0 | 1 |
| ODE events | ball from height 1, `g = 9.81`, restitution 0.5 | first impact 0.451523640986; accumulation at 1.354570922957 |
| heat | Crank-Nicolson, `u = (1, 0, 1)`, `dx = 1`, diffusivity 1, `dt = 0.1`, one step | interior value 0.181818181818 |
| roots | `(x - 1)^3` | one root, multiplicity 3, accuracy limit stated |
| eigen | `[[1, 1], [0, 1]]` | eigenvalue 1 twice, defective |
| number theory | `2^64 - 59`; `3825123056546413051`; 561 | prime; composite; composite |
| number theory | `(m - 1)^2 mod m`, `m = 2^64 - 59` | 1 |
| recurrence | Fibonacci index 90 | 2880067194370816120 |

Values in this table were recomputed with Python for this plan except the textbook constants.

# 3. OPEN QUESTIONS FOR THE OWNER

1. Is the target for exact results symbolic expressions, or are float64 values enough for some engines? Stage C depends on it.
2. May the current numeric core be replaced rather than patched, and who owns those files while another assistant edits them?
3. Corrections to `derivatives.xlsx`: overlay in the generator (proposed), or will the workbook be fixed at the source? Where do the true texts of the placeholder rows come from?
4. Default tolerances (proposed: relative 1e-6 for differentiation gate, 1e-10 requested for quadrature, 1e-8 for ODE) and whether `undetermined` is acceptable as a user-visible answer.
5. At kinks, should gradient requests used for optimisation default to a Clarke element, or refuse unless asked?
6. Default conventions: Laplace lower limit, Fourier pair, causal side for inverse Z when no region is given (proposed: refuse to guess and list the regions).
7. Is higher precision or big arithmetic available to these engines? Gaver-Stehfest and several checks need it.
8. May divergent series be summed (Borel, zeta) by default? Proposed: only on explicit request.
9. Are probabilistic answers (identity testing, probable primes, randomized rank) acceptable with a stated error probability?
10. Should the missing shadow-tree specifications be written before their engines (proposed)?
11. The self-test was removed. Where should permanent tests live?

# 4. SOURCES

Pages read:

- <https://en.wikipedia.org/wiki/Numerical_differentiation>
- <https://en.wikipedia.org/wiki/Symmetric_derivative>
- <https://en.wikipedia.org/wiki/Automatic_differentiation>
- <https://en.wikipedia.org/wiki/Rademacher%27s_theorem>
- <https://en.wikipedia.org/wiki/Dormand%E2%80%93Prince_method>
- <https://en.wikipedia.org/wiki/Runge%E2%80%93Kutta%E2%80%93Fehlberg_method>
- <https://en.wikipedia.org/wiki/Stiff_equation>
- <https://en.wikipedia.org/wiki/Crank%E2%80%93Nicolson_method>
- <https://en.wikipedia.org/wiki/L%27H%C3%B4pital%27s_rule>
- <https://en.wikipedia.org/wiki/Richardson%27s_theorem>
- <https://en.wikipedia.org/wiki/Risch_algorithm>
- <https://en.wikipedia.org/wiki/Knuth%E2%80%93Bendix_completion_algorithm>
- <https://en.wikipedia.org/wiki/Gosper%27s_algorithm>
- <https://en.wikipedia.org/wiki/Partial_fraction_decomposition>
- <https://en.wikipedia.org/wiki/Inverse_Laplace_transform>
- <https://en.wikipedia.org/wiki/Z-transform>
- <https://en.wikipedia.org/wiki/Tanh-sinh_quadrature>
- <https://en.wikipedia.org/wiki/Shanks_transformation>
- <https://en.wikipedia.org/wiki/Miller%E2%80%93Rabin_primality_test>

Located by web search; the claim used rests on the search excerpt, so read the source before relying on details:

- QUADPACK <https://netlib.org/quadpack/qag.f>; adaptive quadrature and unseen features <https://arxiv.org/pdf/cs/0303004>
- Numerical Laplace inversion framework <https://www.unm.edu/~aierides/505/UnifiedFrameworkForNLI.pdf>, <https://pubsonline.informs.org/doi/references/10.1287/ijoc.1050.0137>, <https://arxiv.org/pdf/2510.14799>
- Optimised Talbot contours <https://www.ams.org/mcom/2007-76-259/S0025-5718-07-01945-X/>, <https://people.maths.ox.ac.uk/trefethen/talbottalk.pdf>, <https://arxiv.org/pdf/1304.2505>
- Event detection <https://arxiv.org/pdf/2204.09948>, <https://www.mathworks.com/help/matlab/math/ode-event-location.html>, <https://reference.wolfram.com/language/tutorial/NDSolveWhenEvents.html>
- Complex step <https://mdolab.engin.umich.edu/wiki/guide-complex-step-derivative-approximation>, <https://nhigham.com/2020/10/06/what-is-the-complex-step-approximation/>
- Gruntz limits <https://research-collection.ethz.ch/bitstream/handle/20.500.11850/142608/eth-40284-02.pdf>, <https://diofant.readthedocs.io/en/stable/internals/gruntz.html>

Repository sources: the shadow-tree specifications and catalog fallback sections listed in [part 8](8-coverage.md), notably [`integrals.md`](../../adv-math-calc/calculus/integral/integrals.md), [`ode.md`](../../adv-math-calc/calculus/differential-equations/ode/ode.md), [`finite-difference-calculus.md`](../../adv-math-calc/discrete/calculus/finite-differences/finite-difference-calculus.md), [`inv-laplace-transforms.md`](../../adv-math-calc/transforms/inv-laplacian/inv-laplace-transforms.md), [`inv-z-transforms.md`](../../adv-math-calc/transforms/inv-z-transform/inv-z-transforms.md), [`fourier-transforms.md`](../../adv-math-calc/transforms/fourier/fourier-transforms.md), [`limits-shadow-tree-engine.md`](../../adv-math-calc/calculus/limits/limits-shadow-tree-engine.md), [`gradient-shadow-tree-engine.md`](../../adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md).
