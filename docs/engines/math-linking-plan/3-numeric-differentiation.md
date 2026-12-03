# PART 3: NUMERIC DIFFERENTIATION AND DIFFERENTIABILITY VERDICTS

- **NOTE**: Subject: the owner's example. `g1 = (f(x0) - f(x0 - h))/h`, `g2 = (f(x0 + h) - f(x0))/h`; the gradient exists only if `|g1 - g2| < epsilon` and is about `mean(g1, g2)`; it does not exist if `|g1 - g2| > delta`.
- **NOTE**: The idea of comparing the two one-sided quotients is the right one. As stated, with one finite `h` and fixed thresholds, it can answer wrongly in both directions.

## Table of Contents

1. What the formula computes
2. Failure cases
3. Sound method ladder
4. The one-sided numeric gate
5. Prototype results
6. Several variables, and higher derivatives

# 1. WHAT THE FORMULA COMPUTES

`mean(g1, g2) = (f(x0 + h) - f(x0 - h))/(2h)` is the central quotient. Its limit is the **symmetric derivative**, which can exist where the derivative does not (`|x|` at 0 gives 0) (cited). So the mean may be used as the value only after the two one-sided limits have been shown to agree. Truncation error: `g1`, `g2` are first order (`-+ h f''/2`), the mean is second order (`h^2 f'''/6`) (cited). For a smooth function `g2 - g1` is about `h f''`, so the gap measures curvature at that `h`, not only non-smoothness. Differentiability is a statement about all sufficiently small `h`; **no finite set of samples proves or disproves it** for a black box.

# 2. FAILURE CASES

Emulation of the implemented `num_grad_guarded` (`h = 1e-5`, `epsilon = 1e-4`, `delta = 1e-2`):

| Input | Verdict returned | Truth | Cause |
| :--- | :--- | :--- | :--- |
| `cbrt` at 0 | smooth, 3841.79 | infinite slope | symmetric blow-up |
| step with `H(0) = 0.5` at 0 | smooth, 116666.7 | discontinuous | symmetric jump; no continuity test |
| `sign` at 0 | smooth, 233333 | discontinuous | same |
| `x sin(1/x)` at 0 with `h = 1/(1000 pi)` | smooth, 0, error 0 | no derivative | `h` aliases the oscillation |
| `sqrt(\|x\|)` at 0 | corner, -447 and 447 | infinite slopes | wrong class |
| `1e12 + x` at 0 | smooth, 0 | 1 | cancellation: both quotients are 0 |
| `x` at `1e12` | smooth, 0 | 1 | step not representable at that scale |
| `1e4 x^2` at 0 and at 1 | corner | smooth, 0 and 20000 | gap is curvature times `h` |
| `\|x\|` at `1e-6` | corner, -0.6 and 1.0 | 1 | `h` straddles the kink |
| `x\|x\|` at 0 | smooth, 3.3e-6 | 0 | acceptable value, but the error field is not a bound |
| `1e-6 \|x\|` at 0 | smooth, 0 | not differentiable | absolute threshold, small scale |

Structural problems: absolute thresholds are not scale free; an `epsilon` test joined by "or" with a second looser test; the cusp test practically cannot fire; values between `epsilon` and `delta` have no defined action; no round-off model (round-off in a quotient is about `u |f| / h`, so shrinking `h` eventually destroys the result: the best forward step is about `2 sqrt(u |f/f''|)`) (cited); no check of `f(x0)` or continuity; a non-finite value is not handled.

Further traps for any numeric gate: `sqrt(x^2 + 1e-20)` is smooth but looks like `\|x\|` at every practical step; `\|x - 1e-30\|` at 0 is differentiable with slope -1 but looks like a corner at 0 for every step above `1e-30`; a function that differs from a smooth one only at points the sampler never visits is invisible.

# 3. SOUND METHOD LADDER

| Rank | Method | Condition | Result strength |
| :-: | :--- | :--- | :--- |
| 1 | symbolic rules on the expression graph with domain conditions | expression known | exact on the domain where all conditions hold |
| 2 | one-sided symbolic derivatives and limits at special points (`abs`, `max`, `min`, `floor`, `sign`, piecewise, roots, logs) | breakpoints identifiable | exact decision: differentiable, corner, cusp, jump, vertical tangent |
| 3 | limit of the difference quotient through the limits engine | removable forms such as `x^2 sin(1/x)` | exact where the limits ladder succeeds |
| 4 | forward or reverse automatic differentiation of the program | source available, branch away from a switch | exact to rounding for the executed branch (cited); at a switch it yields a branch value, not a proof of differentiability. At a kink report a convention (Clarke element) as such (documented in the gradient specification) |
| 5 | complex step `Im f(x + i h)/h` with tiny `h`, hyper-dual for second order | `f` real analytic and evaluated with complex-analytic operations: no `abs`, comparisons, `max`, conjugation (cited) | near machine accuracy, no subtraction |
| 6 | the one-sided numeric gate (Section 4) | real black box | evidence only |
| 7 | noise-robust estimate (Savitzky-Golay, smoothing spline, regularised) with a noise model | noisy samples | estimate; **no differentiability verdict** |
| 8 | declared surrogate or subgradient | optimisation use, requested explicitly | convention, labelled |

Note on the existing code: the complex-step width was raised to `1e-8` to pass a test. The correct repair is complex elementary functions that keep the imaginary part accurate for tiny arguments, then restoring a tiny step.

If a function is only known to be locally Lipschitz, it is differentiable almost everywhere (cited: Rademacher), which says nothing about the particular point asked.

# 4. THE ONE-SIDED NUMERIC GATE (PROPOSED)

1. Evaluate `f(x0)`. Non-finite or outside the domain: `undefined_at_point` (a removable hole is a limits request).
2. Scale: `s = max(|x0|, caller scale, 1)` when no scale is given. Use steps `h_k = s c 2^(-4) r^k`, `c` not a simple multiple of `pi` or a power of two, and always use the **representable** step `(x0 + h) - x0`.
3. For each side separately, build quotients `q_k`. Estimate the noise of each as `eta (|f(x0 +- h_k)| + |f(x0)|)/h_k`, with `eta` the evaluation error of `f` (default a few units of rounding; the caller must raise it for noisy functions).
4. **Continuity first**: if `|f(x0 +- h_k) - f(x0)|` does not shrink, the side reports a jump.
5. **Divergence**: `|q_k|` growing steadily with noise negligible and a constant sign reports an infinite one-sided slope.
6. **Extrapolate** each side by Neville or Richardson on its own quotients. A one-sided quotient has all integer powers of `h`, so the central formula `(4 D(h/2) - D(h))/3` must not be applied to it. Take the entry with the smallest "difference of neighbours plus amplified noise" (the idea of Ridders' method, documented in the finite-difference catalog), and stop growing when the estimate worsens.
7. **Off-ladder probes** at randomly chosen steps near the accepted step must agree. This resists aliasing of oscillations with the geometric ladder. If they disagree: `no_limit_evidence`.
8. If the error estimate is large relative to the value: `undetermined` (slow convergence or noise).
9. Combine: gap `G = |L - R|`, error `E = E_L + E_R`, tolerance `T = atol + rtol max(|L|, |R|)`.
   - `G <= 4 E + T`: `derivative_evidence`, value `(L + R)/2`, error `max(E, G)`.
   - `G > 16 E + 4 T`: `corner_evidence`, both one-sided values reported.
   - between: `undetermined`. The owner's `epsilon` and `delta` become these two relative, error-aware thresholds, and the band between them is a normal answer.
10. If a ladder shows a change of behaviour at some step (a kink or a second scale), restart below that step while the noise floor allows.
11. Every answer carries `h_min`, the smallest step actually used: the verdict speaks only about scales above it.

Automatic `rtol` default 1e-6; `atol` has no safe default when the derivative may be zero, so the answer states the value used. A function evaluated in higher precision lowers `eta` and `h_min`.

# 5. PROTOTYPE RESULTS

A throw-away Python float64 version of steps 1 to 9 (no restart step) was run to test the design; it is not repository code.

| Input | Result | Comment |
| :--- | :--- | :--- |
| `sin` at 1, `exp` at 0 | derivative evidence, error about 1.5e-10 | correct |
| `\|x\|` at 0, `1e-6 \|x\|` at 0 | corner, -1 and 1 (scaled) | correct |
| `1e4 x^2` at 0 and 1 | derivative evidence, 0 and 20000.00000000002 | correct |
| `x` at `1e12` | derivative evidence, 1 | correct |
| `1e12 + x` at 0 | no value: noisy | honest; the old gate answered 0 |
| `cbrt`, `sqrt(\|x\|)` at 0 | no value: infinite slope | correct class |
| step, `sign` at 0 | no value: jump | correct |
| `x sin(1/x)`, `x sin(2 pi log2\|x\|)` at 0 | no value: unstable | correct refusal |
| `x\|x\|`, `\|x\|^1.5` at 0 | derivative evidence, 0 | correct |
| `x^2 sin(1/x)` at 0 | no value: unstable | too strict; rank 3 solves it exactly (0) |
| `\|x\|^1.05`, `x/ln\|x\|` at 0 | no value: noisy or slow | honest; true derivative 0 |
| `\|x\|` at `1e-6` | one side unstable | needs step 10; true value 1 |
| `\|x - 1e-30\|` at 0 | **corner (wrong)** | irreducible for sampling above `1e-30`; hence `corner_evidence` with `h_min`, never a proof |

# 6. SEVERAL VARIABLES AND HIGHER DERIVATIVES

- Existing partial derivatives, even all directional derivatives, do **not** imply differentiability. Numeric evidence for total differentiability needs: partials, then the remainder test `|f(x0 + v) - f(x0) - g . v| / |v|` over shrinking random directions; non-linearity of directional derivatives is evidence against.
- Continuity of partials near the point is a sufficient condition and can be proved symbolically.
- Jacobians: forward mode for few inputs, reverse for few outputs, coloured seeds for sparsity, implicit function theorem for solver outputs (documented in the gradient specification).
- Order `k` numeric derivatives lose digits quickly (optimal step grows like `u^(1/(k+p))` for order `p` formulas). Prefer jets for programs and the Cauchy integral on a circle for analytic functions; for real black boxes above second order return a wide error or `undetermined`.
- Domain edges: only one side exists; report a one-sided derivative as such.
