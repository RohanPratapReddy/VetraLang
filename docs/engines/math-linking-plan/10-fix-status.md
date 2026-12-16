# PART 10: WHAT HAS BEEN FIXED, AND WHAT HAS NOT

- **NOTE**: Parts 1 to 9 describe the code at commit `f83282bf`. This part records the state after the fault fixing pass that followed. Finding identifiers are those of [part 1](1-existing-plan-and-audit.md). The trees have since moved to `vetra/vdk/tools/vetrac/engines/math` and `vetra/vdk/tools/vetrac/lookups`.
- **NOTE**: Nothing was compiled. Behaviour was checked by running the `.vtra` sources through the Python translator `tests/vdk/engines/math/vt2py.py`. This shows what the algorithms do in float64. It does not show that the sources compile, nor anything about types, ownership or integer widths in the compiled form.

## Table of Contents

1. Tests
2. Engine layer
3. Algorithms
4. Data
5. Corrections to parts 1 to 9
6. Still open
7. Faults outside these trees
8. Items for the owner

# 1. TESTS

`sh tests/vdk/engines/math/run.sh [compiler]` builds and runs `selftest.vtra` when a compiler is given, and otherwise runs it and the further checks through the translator.

| Set | Result (translator) |
| :--- | :--- |
| Self test, cases 1 to 15 (the original router self test) | 14 pass. **Case 10 fails.** |
| Self test, cases 16 to 28 (regressions) | all pass |
| `check_kernels.py` (761 checks, including randomised ones) and `check_engines.py` | all pass |

Case 10 is the original inverse Laplace case, `1/((s-1)(s-2))` at `t = 0.5`, exact value `e - e^0.5 = 1.069560557758917`. Partial fractions meet `1e-9` and Talbot with 32 nodes meets `1e-7`. Gaver-Stehfest with `N = 12` returns `2.877572293271247`: its samples start at `ln 2 / t`, left of the pole at 2. The case is kept as written. The guarded Stehfest routine returns undetermined for this input (case 27).

Cases 1, 2 changed only in the arguments of the gate, whose parameters now mean scale, relative and absolute tolerance.

# 2. ENGINE LAYER

| ID | State | What changed |
| :-- | :--- | :--- |
| C1 | fixed | The generator calls `domain_fallback_methods`; engines carry the methods of their domain. |
| C2 | partly | `solve()` routes a table miss for `calculus/grad`, `calculus/integral`, `calculus/limits`, `math/series`, `transforms/inv-laplacian`, `transforms/inv-z-transform`. The other router pipelines are reachable only by direct call. No hand-off budget exists yet, and none of these routes calls another engine. |
| C4, C6 | open | The listed absent algorithms are still absent. |
| E1 | fixed | The memo key covers expression text, point, tolerance and the other request fields, and the parameters; the stored answer keeps its own status and stamp. Requests with callables are not memoised. |
| E2 | open | Lookup is still by hash of the whitespace stripped text; only the memo compares the text. |
| E3 | fixed | The grad engine differentiates through the gate; the stamp is `FallbackNumeric`, otherwise the status is `Undetermined`. |
| E4 | fixed | Placeholder texts are `Unsupported`; table rows are stamped `CatalogUnchecked`; a non finite row value is `Undetermined`. |
| E5 | open | Positional kernel contract and missing side conditions. |
| new | fixed | One `GradShadowTree` (in `gst/tr.vtra`); the generated holder is `GradEngineMemo`. |

# 3. ALGORITHMS

| ID | State | What changed |
| :-- | :--- | :--- |
| A1, A2 | fixed | Causal inverse Z with the direct term and `c p^(n-1)`, keeping the sign of negative poles; `t < 0` gives 0; the stamp is given after a recombination check. |
| A3 | partly | Repeated or clustered poles, improper input and a failed recombination give an empty result (unsupported). Repeated and complex poles are not decomposed. |
| A4 | fixed | The gate of part 3: one sided ladders, noise floor, jump, infinite slope and oscillation classes. Verdicts are numeric evidence. A feature much narrower than the probed scales cannot be seen. |
| A5, A6 | fixed | One sided limit estimates with confirmation probes; divergence, disagreement, oscillation and undetermined are separate. The quotient route studies `num / den` itself. |
| A7, A8 | fixed | Forced subdivision and a computed convergence flag; tanh-sinh in complementary form with a tail and half density error. |
| A9 | fixed | Small angle coefficients. |
| A10, A11 | partly | RK4 error by step doubling; RK45 runs in both directions and never accepts a failed step; BDF reports Newton failure. Still scalar, without events, dense output or stiffness detection. |
| A12 | fixed | No bracket means failure. `y_final` holds the slope (now stated at the function). |
| A13 | fixed | Three node case uses both boundaries. Dirichlet data only. |
| A14, A15 | fixed by guard | `num_inv_laplace_checked` requires Talbot and Euler to agree and scans for singularities high above the axis; `num_inv_laplace_stehfest_checked` compares two orders. Transform engines offer only the guarded forms. In 500 random cases the contour check solved 335 and accepted no wrong value. Oscillatory inputs at large `t` come out undetermined. The scan ends at height `2000 / t`. |
| A16 | fixed | Guarded form with two radii; the radius must still be chosen inside the region of convergence by the caller. |
| A17 | fixed | Ordinary frequency has factor 1 and argument `2 pi xi`. |
| A18 | fixed | Wynn epsilon stops a column at rounding level; the accelerated value is given only when two lengths agree and the terms do not grow. |
| A19 | fixed | LU and CG return an empty result for singular or indefinite input; Jacobi and Aberth return empty without convergence. |
| A20 | fixed | Length checks. |
| A21 | partly | Modular multiplication without overflow, Pollard rho and Tonelli-Shanks guards, recurrence checked against all samples. Berlekamp-Massey is still in floating point. |

# 4. DATA

The workbooks were not changed. `tools/adv_math_gen/grad_overlay.py` keeps three row corrections in the generated derivative kernels, makes the fallback kernel `grad_nf` return nan instead of `0.0`, (it has to be run after any regeneration of `calculus/grad`, for which the repository holds no generator) and writes `tools/adv_math_gen/grad_placeholder_rows.csv`.

| Row | Workbook | Kernel |
| :-- | :--- | :--- |
| Rules 7, reciprocal | `(-1) * (1 / f(x)) ** 2` | factor `f'(x)` present |
| Rules 14, translation of input | `f( C + x)` | `f'(C + x)` |
| Expressions 30007, noncentral chi-square generating function | `square(k,lambda)`, derivative `d/dx(square(k,lambda))` | recorded as a placeholder, so engines answer unsupported |

# 5. CORRECTIONS TO PARTS 1 TO 9

1. The audit left out the hand written derivative engine already in `vetra/vdk/tools/vetrac/engines/math/calculus/grad` (`hs`, `cn`, `rs` catalog access, `gst/` shadow tree engine, `ag/` automatic differentiation, about 10.5 thousand lines). Statements about "the grad engine" in parts 1 to 9 concern the generated `engine.vtra` only, and designs there must be reconciled with this engine before they are built.
2. D4 said the binding contract of rule 14 is nowhere stated. It is: the parameter name table of the lookups gives `x;C;f,f_d1` for it, so `fs[1]` is `f'`.

# 6. STILL OPEN

1. Everything in the roadmap of part 9 beyond the faults above: structured expressions, matching, composite reductions such as partial fractions of a user expression, hand-off budgets, domain ladders.
2. Kernels read `p` and `fs` without checking their counts.
3. The derivative catalog's numeric rows have not been checked against numeric differentiation.
4. The generated grad engine consults no table.
5. Tolerances of several kernels are still fixed or absolute.

# 7. FAULTS OUTSIDE THESE TREES

| Where | Fault | Effect here |
| :--- | :--- | :--- |
| `vre/vlib/stdlib/math/core` `math_pow_f64` | the sign of a negative base is lost | the engines use their own integer power where it matters |
| same, `math_sqrt_f64`, `math_ln_f64`, `math_exp_f64` | return `0`, `-1e30`, `1e30` outside their range instead of nan or infinity | a value from these can pass a finiteness test |

# 8. ITEMS FOR THE OWNER

1. Fill or remove the 4,726 placeholder derivative rows listed in `tools/adv_math_gen/grad_placeholder_rows.csv`.
2. Correct Rules rows 7 and 14 and Expressions row 30007 in the workbook; the overlay can then be retired.
3. Build and run `sh tests/vdk/engines/math/run.sh <compiler>` on a machine where compiling is allowed.
4. Decide whether case 10 should stay a statement about Stehfest (it cannot pass in double precision with real axis samples) or be replaced by the guarded form. It was not changed here.
