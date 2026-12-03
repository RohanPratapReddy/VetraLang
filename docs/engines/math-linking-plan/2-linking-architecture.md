# PART 2: LINKING ARCHITECTURE

- **NOTE**: Everything in this part is **proposed** unless marked documented. Code shapes are sketches, not final syntax. Names inside `vetra/` must follow [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) (snake_case; its Section 13 leaves type and variant casing open).

## Table of Contents

1. Request and answer contract
2. Reduction rules
3. Method selection and fallback graph
4. Hand-offs between engines
5. Termination guarantees
6. Verification and stamps
7. Error control and honest failure
8. Memo cache

# 1. REQUEST AND ANSWER CONTRACT

## 1.1 Expression form

A hash-consed typed expression graph (nodes: number as exact rational or float, symbol, bound variable, operator, function head, piecewise with conditions, integral, sum, limit, transform, distribution atom). Equality is structural after canonical ordering; a hash is only an index, and the node is compared on a hit. Numeric evaluation compiles the graph to a program that can run over float, complex, dual, jet and interval values. This one form replaces text matching, and replaces opaque `fs` callbacks wherever the function is known symbolically.

## 1.2 Request

| Field | Meaning |
| :--- | :--- |
| `kind` | differentiate, integrate, limit, sum, solve, transform (with direction), residue, expand, factor, decompose, ode, pde, eigen, count, and so on |
| `expr`, `variables` | the object and its bound variables |
| `want` | closed form, value at points, series to order `k`, bound, decision, plan |
| `assumptions` | domains (integer, real, complex, positive), parameter inequalities, smoothness promises |
| `convention` | transform kernel convention, one or two sided, lower limit `0-` or `0+`, branch cuts |
| `region` | region of convergence or the side to select (needed by every inverse Z, Laplace, Mellin) |
| `access` | symbolic, source program, analytic black box, real black box, noisy samples, fixed table |
| `tol` | relative and absolute tolerance, per component for vectors |
| `budget` | node, rewrite, evaluation, time and hand-off budgets |

## 1.3 Answer

| Field | Meaning |
| :--- | :--- |
| `status` | one of the statuses in Section 7 |
| `result` | expression, value, enclosure, series, or nothing |
| `conditions` | what must hold for the result (parameter set, region, side) |
| `stamp` | which check ran (Section 6) |
| `error` | estimate or bound, and which of the two it is |
| `probed` | for numeric work: smallest and largest step or radius, evaluation count |
| `trail` | rules and rungs applied, rungs refused and why |

# 2. REDUCTION RULES

A rule is `id, left pattern, right side, side conditions, region effect, measure effect, source`. A rule fires only when every side condition is **proved**; "unknown" is a refusal, and the answer may then carry the condition as an explicit hypothesis.

## 2.1 Structural reductions shared by many engines

| ID | Reduction | Side conditions | Used by |
| :-- | :--- | :--- | :--- |
| R1 | linearity over sums and constant factors | each part exists; regions intersect (and are re-derived after cancellation) | derivative, integral, all transforms, sums |
| R2 | expand products and powers of trigonometric and exponential factors into sums | finite expansion within the node budget | integrals, Fourier, Laplace |
| R3 | complete the square; split real and imaginary parts; rewrite damped sinusoids as complex exponentials | | transforms, integrals |
| R4 | polynomial division, then partial fractions (square-free, then over the requested field) | rational in the variable; exact arithmetic or conditioned numeric roots | integrals, inverse Laplace, inverse Z, sums, series |
| R5 | strip a delay `e^(-a s)` or `z^(-k)` and wrap the result in a shift with a unit step | `a >= 0` for the one-sided convention | inverse transforms |
| R6 | strip a shift or damping `F(s - a)`, `X(z/a)` | region moves with it | transforms |
| R7 | differentiate or integrate under the transform: `t^n f` and `F^(n)`, `f/t` and the integral of `F` | stated existence conditions at 0 and in the region | transforms |
| R8 | product to convolution, quotient `F(s)/s` to running integral, periodic factor `1/(1 - e^(-sT))` to periodisation | region | transforms |
| R9 | substitution (change of variable) | monotone on pieces, differentiable, limits mapped, singular points split off | integrals, limits, ODE |
| R10 | integration and summation by parts | boundary terms finite; measure must drop | integrals, sums |
| R11 | series or asymptotic expansion with order tracking | radius or asymptotic validity recorded; termwise operations justified | limits, integrals, inversion |
| R12 | algebraic repair of cancellation (conjugate, `log1p`, `expm1`, factoring the vanishing term) | | limits, numeric evaluation |
| R13 | piecewise split at breakpoints, sign changes and singularities | breakpoints found exactly or isolated by certified roots | all |
| R14 | closed form of a linear constant-coefficient recurrence or ODE through Z or Laplace, back through R4 | linear, constant coefficients, initial data given | difference equations, ODE |

## 2.2 The reduction chain for "not directly solvable" inverse transforms

Order of attempts for `L^(-1){F}` (the Z case is the same with `z`, regions and the `n` split):

1. Table row on the canonical form.
2. R1 on sums; R5 and R6 on delay and shift factors.
3. If rational: proper part by division (the polynomial part becomes impulse atoms), then R4, then rows per pole: simple `1/(s - a)`, repeated `(n-1)!/(s - a)^n`, complex pair folded to damped cosine and sine.
4. Else structural forms: R7 for `log` and `arctan` quotients (differentiate `F`, invert, divide by `-t`), R8 for products and periodic denominators, special-function rows (`e^(-a sqrt s)`, Bessel type).
5. Residue sum for meromorphic `F` with infinitely many poles, with a convergence statement; branch-cut contour for algebraic branch points.
6. Series in `1/s` inverted termwise (gives a convergent or asymptotic expansion in `t`).
7. Numeric inversion with a two-method agreement requirement ([part 4](4-numeric-fallbacks.md) Section 4).
8. `unsupported`, with the trail.

Worked example, checked numerically in [part 6](6-transform-domains.md) Section 2.

# 3. METHOD SELECTION AND FALLBACK GRAPH

## 3.1 Common shape

```mermaid
flowchart TD
  q[request] --> p[parse, canonical form, assumptions]
  p --> c{memo hit on full key}
  c -->|yes| out[answer with stored stamp]
  c -->|no| t[table row with side conditions]
  t -->|miss| r[exact structural reductions]
  r -->|miss| a[exact algorithms: decision procedures]
  a -->|miss| h[hand off to a peer engine]
  h -->|miss| s[series and asymptotics]
  s -->|miss| n[numeric method chosen by probes]
  n -->|fails| f[honest failure status]
  t --> v[verify]
  r --> v
  a --> v
  s --> v
  n --> v
  v -->|pass| out
  v -->|fail| next[reject candidate, continue ladder]
```

A candidate that fails verification is discarded and recorded; it is never returned with a weaker label unless the caller asked for unverified candidates.

## 3.2 Ladders already specified by the repository (documented; adopt them)

| Engine | Rung order in the shadow-tree specification | Measure |
| :--- | :--- | :--- |
| integral | Table, Linearity, Substitution, TrigHyp, Parts, Weierstrass, Algebraic, Reduction, PartialFractions, SpecialFunc, Risch, DefiniteRule, Feynman, Contour, SeriesTerm, TransformTable, Numeric | tower height, degree sum, node count |
| limits | Direct, Table, Algebraic, Squeeze, Growth (Gruntz), LHopital (guarded), Series, Asymptotic, OneSided, AtInfinity, ExpLog, Sequence, Multivariable, Complex, OfIntegral, Mode, Numeric | tower height, order to vanish, degree sum, node count |
| laplace | Table, Linearity, Delay, SShift, Scale, Derivative, ProductConv, Periodic, Special, Distribution, ValueTheorem, Ode, Pde, Transfer, PartialFractions, Residue, BranchCut, Sibling, Integral, Numeric | wrapper depth, node count, sibling hops left |
| fourier, hankel, mellin, z | see each specification; same shape, with duality or involution probes budgeted | wrapper depth, node count, budgets |
| residues | Table, Linearity, Classify, SimplePole, Quotient, OrderM, Laurent, Composite, LogDerivative, AtInfinity, SpecialFunc, PartialFractions, ContourPlan, SumKernel, ArgPrinciple, Inversion, Asymptotic, CauchyIntegral, NumericContour | pole count, max order, node count |
| partial fractions | Table, Linearity, Normalize, Divide, Factor, CoverUp, ResidueDeriv, BezoutCrt, Undetermined, Hermite, LogPart, RealForm, DomainForm, Leinartas, FiniteField, NumericRoots, Interpolation, Barycentric | see specification |
| series, sequences, functional-approx, gradient | see each specification | series: nodes, order, tower; sequences: recurrence order, degree, nodes; approximation: dimension, pieces, singular set, budget |

Folders **without** a specification: `ode`, `pde`, `curl`, `divergence`, `inv-fourier`, `inv-laplacian`, `inv-z-transform`, `solve`, `factor-expand`, `matrix`, `eigen` and all `discrete` folders. Parts 5 to 7 give their ladders; writing their specifications is an early roadmap item. The three inverse-transform folders should be directions of the forward engine's ladder, not separate rule sets.

## 3.3 Selection by probes

Before a numeric method is chosen, cheap probes classify the input (documented in the catalogs' fallback sections): access type; smoothness (Chebyshev coefficient decay); end-point exponent; interior singularity; oscillation count; tail decay; cancellation (sum of absolute values against the value); stiffness (spectral radius times step); conditioning (condition estimate, root clustering); structure (symmetry, definiteness, sparsity, periodicity, lengths with small prime factors). A probe only **steers**; it never proves a condition.

# 4. HAND-OFFS BETWEEN ENGINES

A typed request, never text. The specifications define the peers (documented); the links that matter:

| From | To | What is asked |
| :--- | :--- | :--- |
| integral | gradient | derivative of the candidate (verification), Leibniz rule |
| integral | partial fractions | rational integrand decomposition |
| integral | limits | improper end points, convergence |
| integral | residues, transforms, series, functional approximation | contour evaluation, transform pairs, termwise integration, quadrature |
| laplace, z | partial fractions | pole data with region side (`PfTransformRequest` is specified) |
| laplace, z, fourier | residues | contour closing and inversion sums |
| limits | gradient, series, integral, residues, sequences | L'Hopital derivative plans, expansions, improper limits |
| residues | series, gradient, partial fractions | Laurent coefficients, derivative formula, rational split |
| partial fractions | factor-expand, solve | factorisation, root isolation |
| ode, pde | transforms, eigen, matrix, solve | linear problems, modes, implicit stages |
| difference equations, recurrences | z, partial fractions, solve, sequences | characteristic roots, generating function inversion |
| discrete sums | finite differences, series, special sequences | indefinite summation, Euler-Maclaurin |
| ntt, fft, convolution, coding | number theory, algebraic structures | roots of unity, finite fields |
| graph signal, graph theory | eigen, matrix | spectra of Laplacians |

Reply statuses: solved, reduced sub-request, pass (not mine or not provable), failed with reason, budget exhausted. A missed optional reply skips the rung.

# 5. TERMINATION GUARANTEES

Rewrite systems do not terminate just because each rule looks like a simplification, and completion procedures can run forever (cited: Knuth-Bendix). The plan therefore requires all of:

1. **Phase separation.** Terminating canonicalisation rules (each decreases a fixed reduction order) are separate from search rules (parts, substitution, expansion, duality).
2. **Well-founded measure per ladder.** A `reduced` step must lower the engine's tuple lexicographically; otherwise the rung returns pass. Where a rule raises one component (parts, differentiation under a transform), it must lower an earlier one.
3. **Strict descent across hand-offs.** A child request inherits a measure not larger than the parent's and a hop counter that decreases. A global stack of canonical request hashes rejects a request already open (cycle); structural comparison confirms the hash hit.
4. **Bounded budgets** for nodes, rewrites, expansion size, derivative order, recursion depth, function evaluations and time. Every loop has a bound that does not depend on input values being nice.
5. **Special guards.** L'Hopital: cycle detector over quotients and reciprocals, growth detector, depth cap (documented). Duality and involution: one probe. Sibling transforms: bounded hops. Substitution: no inverse of a substitution already on the stack. Series: order cap with order doubling.
6. **Semi-decision honesty.** Zero testing for expressions with elementary functions is undecidable in general (cited: Richardson), so exact Risch-type integration is a semi-algorithm (cited). A zero test returns zero, non-zero, or unknown; unknown is never treated as either.
7. **Failure is final data**: budget exhaustion returns the best partial plan and the trail, never a guess.

The argument for termination is then: finitely many rungs, each either finishes, passes, or creates children with a strictly smaller measure in a well-founded order, under finite budgets. It does not show completeness, and the documents must not claim it.

# 6. VERIFICATION AND STAMPS

| Stamp | Earned only when |
| :--- | :--- |
| `table_checked` | row matched structurally, all side conditions proved, and the row passed the data check of part 1 Section 5 |
| `symbolically_verified` | a decision-capable identity check succeeded (rational and polynomial classes) |
| `back_checked` | the inverse operation reproduced the input: differentiate an antiderivative, substitute into the equation, forward transform an inverse, multiply out factors, recombine partial fractions |
| `numerically_spot_checked` | agreement at random points of the stated domain with a recorded tolerance, avoiding singular points, with enough points to separate constants and branches |
| `cross_method` | two independent numeric methods agree within the sum of their error estimates |
| `enclosed` | interval or ball arithmetic enclosure |
| `unverified` | none of the above |

Rules per operation: an integral is checked by differentiating (also across every piece, because antiderivatives with jumps differentiate correctly almost everywhere; check continuity at the joins) and, if definite, against quadrature. A transform pair is checked by quadrature of the defining integral inside the region. Roots are checked by residual **and** an enclosure or multiplicity test. A limit has no cheap inverse: check by one-sided numeric approach and report disagreement. A sum identity is checked on initial terms **and** by a telescoping certificate where one exists.

# 7. ERROR CONTROL AND HONEST FAILURE

Statuses: `exact`, `exact_conditional`, `approximate` (with estimate), `enclosed`, `series_only` (with validity), `reduced` (remaining sub-problem stated), `does_not_exist` (only with a proof), `evidence_does_not_exist` (numeric), `diverges`, `undetermined`, `ill_conditioned`, `stiff_method_required`, `domain_error`, `unsupported`, `budget_exhausted`.

Tolerance test: `error <= atol + rtol * scale`, per component, with a noise floor from function evaluation error. If the floor exceeds the tolerance, the answer is `ill_conditioned` with the achieved estimate, never a silent loosening. An estimate is labelled estimate; only enclosure methods say bound.

# 8. MEMO CACHE

Key: canonical expression, request kind, wanted form, assumptions, convention, region, evaluation point and parameters (bit patterns), tolerances, access type, rule set version and data version. Hit verifies the full key. Store only terminal answers with their stamp; never upgrade a stamp on retrieval; budget failures are stored only together with the budget.
