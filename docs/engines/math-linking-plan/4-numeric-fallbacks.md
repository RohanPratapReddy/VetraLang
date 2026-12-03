# PART 4: SCRUTINY OF THE NUMERIC FALLBACKS

- **NOTE**: For each family: where it fails, how to make it sound, and what to return when it cannot succeed. Catalog fallback sections are the detailed source (documented).

## Table of Contents

1. Runge-Kutta and differential equations
2. Quadrature
3. Limits
4. Numeric inverse transforms
5. Sequence acceleration and series
6. Roots, systems, factorisation, partial fractions
7. Linear algebra and eigenvalues
8. Discrete and exact arithmetic
9. Partial differential equations and vector operators

# 1. RUNGE-KUTTA AND DIFFERENTIAL EQUATIONS

## 1.1 Order of attempts

Exact solvers first (separable, linear, exact, Bernoulli, homogeneous, constant coefficient by Laplace, matrix exponential, series at ordinary and regular singular points), verified by substitution **including initial data**; then numeric. Check existence and uniqueness: `y' = sqrt(|y|)`, `y(0) = 0` has more than one solution and a solver returns only one of them.

## 1.2 Where plain Runge-Kutta fails

| Failure | Detection | Response |
| :--- | :--- | :--- |
| fixed step, no error knowledge | | embedded pair (Dormand-Prince 5(4), FSAL; tableau cited) |
| local estimate mistaken for global error | | report local control; estimate global error by rerunning with tolerances reduced by 10 or by 100, or by defect on dense output (documented) |
| components of different size | | weighted RMS norm with `atol_i + rtol max(\|y_n\|, \|y_(n+1)\|)` |
| step collapses | `h` below a few units of `t` | fail with `step_underflow`; never accept the rejected step |
| finite time blow-up, `y' = y^2`, `y(0) = 1` | growth with `h` shrinking toward `t = 1` | `solution_leaves_range` with the estimated time, no value past it |
| backward integration | | signed step; test required |
| stiffness | repeated rejections with step near the stability limit; estimate `h rho(J)` near about 3.3 for the 5(4) pair (documented); eigenvalue estimate | switch to an L-stable implicit method (SDIRK, Radau IIA, BDF); A-stable linear multistep methods have order at most 2, BDF above 2 are not A-stable (cited) |
| implicit solve not converged | Newton residual and contraction rate | refresh Jacobian, cut step, else fail |
| discontinuity or switching right side | event or large rejected error | locate the event, restart on each side |
| events with an even number of sign changes inside a step, or tangential events | sign test misses them (cited) | evaluate the event function on dense output at several points, track derivative sign, bound the step by an event scale |
| accumulation of events (bouncing ball) | event intervals shrinking geometrically | stop with `event_accumulation` and the limit time (documented) |
| long-time Hamiltonian or oscillatory problems | energy drift | symplectic or exponential integrator, fixed step |
| differential-algebraic, delay, stochastic, boundary value | problem class | dedicated methods; RK on them is wrong. Boundary value: collocation or multiple shooting with a damped Newton, bracket checked, non-uniqueness reported |
| chaotic problems | sensitivity | state the horizon beyond which pointwise values are meaningless |

Runge-Kutta as an **integrator** of `y' = f(x)` is only a fixed quadrature rule; quadrature (Section 2) is better there. RK is the right fallback for integration only when the integral is part of a coupled system or a running integral with events.

# 2. QUADRATURE

| Issue | Rule |
| :--- | :--- |
| unseen features | any sampling rule can report a tiny error for a missed narrow peak (cited); `exp(-10^4 (x - 0.3)^2)` on `[0, 1]` can be reported as about 4.9e-12 by adaptive Simpson, true 1.772e-2 (documented). Use feature probes, breakpoints from symbolic analysis, a minimum subdivision, and two different rules. |
| error estimate | scale the Kronrod difference as in QUADPACK, `resasc * min(1, (200 e / resasc)^1.5)` (documented); stop only when two successive criteria hold |
| end-point singularity | tanh-sinh in the complementary form, so that `1 - x` is computed without cancellation (cited, documented); for exponents near -1 (below about -0.98 documented) subtract the singularity or substitute |
| interior singularity | split there; principal value and finite-part integrals only when requested, never silently |
| divergence | convergence decided by exponent tests or the limits engine; numeric growth gives `diverges` evidence, not a value |
| oscillation | Filon, Levin, Longman partition with acceleration, steepest descent; fix A9 |
| infinite range | maps chosen by decay class (algebraic, exponential, oscillatory), checked |
| several dimensions | adaptive cubature to about 4 to 6 variables, then quasi-Monte Carlo with randomised error estimate, then Monte Carlo with variance |
| tabulated or noisy data | rules for the given nodes; error limited by data |
| cancellation | report the absolute integral; if it exceeds the result by more than `1/rtol * u`, `ill_conditioned` |

# 3. LIMITS

Numeric sampling cannot prove a limit. Order: exact rungs (direct with continuity, algebraic repair, squeeze, growth comparison by Gruntz, which comes with a termination proof for exp-log functions given a zero oracle (cited), guarded L'Hopital, series), then numeric **evidence** only.

L'Hopital needs: a true `0/0` or `inf/inf` form (or `|g|` unbounded), differentiability near the point, `g' != 0` near it, and existence of `lim f'/g'` (cited). When the last fails nothing follows: `(x + sin x)/x` at infinity tends to 1 while the derivative quotient has no limit (cited). Guards as in [part 2](2-linking-architecture.md) Section 5.

Numeric evidence: approach from each side with several incommensurate sequences and random points; compensate evaluation (extended precision or rewriting); detect divergence by consistent monotone growth across decades, not by a fixed threshold (logarithms never reach it); detect oscillation by spread across sequences; accelerate only after the convergence type is probed (algebraic, geometric, logarithmic). Multivariable: paths can only **disprove**; existence needs a bound (polar or norm squeeze). Statuses: `limit_evidence`, `sides_differ_evidence`, `divergence_evidence`, `oscillation_evidence`, `undetermined`.

# 4. NUMERIC INVERSE TRANSFORMS

## 4.1 Laplace

| Method | Good for | Fails for | Check |
| :--- | :--- | :--- | :--- |
| fixed Talbot | singularities on or near the negative real axis, smooth `f` | poles far from the axis: degrades for frequency times `t` above about 10 (documented, emulated in part 1 A14) | node doubling; contour scale 0.8 and 1.25 (documented) |
| Weideman parabolic or hyperbolic, optimised Talbot | analytic outside a sector; optimised error near `3.89^(-N)` (cited) | same geometry limits | doubling |
| Euler, Fourier series, de Hoog | general, including oscillation | near discontinuities of `f` | parameter change |
| Gaver-Stehfest, Gaver-Wynn-rho | smooth non-oscillatory, real-axis only evaluation | oscillation, growth; needs about `1.1 N` significant digits (documented; multiprecision assumption cited) | change `N`; never beyond what the working precision allows |
| Weeks, Laguerre | many `t`, smooth | singular `f` | coefficient decay |
| rational approximation then residues | transfer-function data | branch points | residual on the line |

Procedure: obtain singularity data; shift so that all lie left of the contour (or remove right-half-plane poles by residues exactly); subtract delays (numeric contours fail with `e^(-as)`); run two methods of different families; answer only if they agree, else `undetermined`. At a jump the inversion gives the midpoint.

## 4.2 Z, Fourier, Mellin, Hankel

- Z: contour of radius `r` inside the stated region, FFT of `M` samples; error has a rounding part about `u r^(-n)`-scaled and an aliasing part `r^(-M) x[n+M]` (documented); require two radii. Without a region the inverse is not unique: `a^n u[n]` and `-a^n u[-n-1]` share one expression (cited).
- Fourier: state the convention pair; FFT with window, truncation, aliasing and wrap-around checks; non-uniform data by NUFFT or regularised solve; deconvolution is ill-posed and needs a noise level.
- Mellin: log substitution with a stated strip; Hankel: Ogata, Longman, FFTLog with ringing checks (documented).

# 5. SEQUENCE ACCELERATION AND SERIES

Classify first: geometric or alternating (Aitken, Shanks, Wynn, Euler, Chebyshev-weighted alternating sums), logarithmic (Richardson, Levin u, rho), divergent (summation method must be requested and named). Epsilon algorithm rules: when a denominator vanishes relative to its terms, treat the column as converged or stop; never insert a large constant (fault A18). Shanks and epsilon accelerate transients (cited) and can converge to a wrong value on irregular input, so require agreement of two columns and of two lengths, and keep the unaccelerated bound where one exists (alternating, integral test, geometric ratio). The harmonic series must come out as divergent or undetermined.

# 6. ROOTS, SYSTEMS, FACTORISATION, PARTIAL FRACTIONS

- Scalar: bracketing (bisection, Brent) when a sign change is verified; Newton with safeguard; even multiplicity has no sign change. Report residual, interval, and multiplicity estimate.
- Polynomials: exact square-free split and isolation first; Aberth with initial radii from a Newton polygon bound, per-root inclusion discs, clusters reported.
- Systems: damped Newton with Jacobian from part 3; interval or Krawczyk certification when existence matters; "no convergence" is not "no solution".
- Partial fractions: exact over rationals when coefficients are exact; numeric roots only with clustering detection; repeated or clustered poles through derivative formula, structured solve or reduction without full factorisation (documented); verify by recombining.

# 7. LINEAR ALGEBRA AND EIGENVALUES

Choose by structure; report condition estimate and backward error (relative error about `condition * u`, documented); pivoted factorisations; CG only after a symmetric positive definite check or with breakdown detection; rank by singular values with a stated threshold; eigenvalues with residuals, and a non-normality warning (pseudospectrum) where eigenvalues are unstable; defective matrices never get a fabricated eigenbasis.

# 8. DISCRETE AND EXACT ARITHMETIC

Exact or fail: wide or Montgomery multiplication; overflow checked; primality proven below the known base bounds (Miller-Rabin fixed bases, cited), probable prime above; factoring and discrete logarithm under budgets; NTT only with a suitable prime and length, otherwise multi-modular with a reconstruction bound; floating convolution rounded to integers only under a proved error bound; recurrence guessing validated on held-out terms and labelled conjecture; NP-hard problems return bound, gap, or heuristic result with that label.

# 9. PARTIAL DIFFERENTIAL EQUATIONS AND VECTOR OPERATORS

Diagnose type, boundary data and regularity first. Time explicit diffusion needs `dt <= h^2/(2 d nu)` (documented); hyperbolic problems a CFL condition and a shock-capturing method; Crank-Nicolson is unconditionally stable yet oscillates for large ratios on rough data (cited), so start with backward Euler steps. Always run a refinement study and report the observed order; a well-posedness failure (backward heat equation) is refused. Curl and divergence: symbolic, then automatic differentiation, then stencils whose step follows part 3, then circulation or flux integrals over shrinking loops and boxes (these also detect where the point value does not exist, with the same evidence-only statuses). Check identities `div curl = 0` and `curl grad = 0` as spot tests, and note that a singular field (point vortex) can have zero curl everywhere it is defined and non-zero circulation.
