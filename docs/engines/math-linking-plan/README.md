# MATH ENGINE LINKING PLAN: AUDIT, CAPABILITY LINKS, FALLBACK GRAPH, ROADMAP

- **NOTE**: This is a planning document set written before any change. Faults it reports have since been fixed in part: [part 10](10-fix-status.md) records what is fixed, what is still open and two corrections to the audit. Designs in parts 2 to 9 are not implemented unless part 10 says so.
- **NOTE**: Scope: `vetra/vdk/tools/vetrac/engines/math` (61 engines, `core`, `router`), `vetra/vdk/tools/vetrac/lookups`, `vetra/vdk/vre/vlib/_base/math`, and every folder of [`../../adv-math-calc`](../../adv-math-calc).
- **NOTE**: Code snapshot: commit `f83282bf` (branch `staging`). The `core` and `router` files audited here were read shortly before that commit; their modification times did not change afterwards. The trees have changed since (see part 10).
- **NOTE**: Evidence levels used below: **read** (source file read), **emulated** (the same algorithm re-run in Python float64, not compiled), **documented** (stated by a repository document), **cited** (external source, [part 9](9-roadmap-tests-questions-sources.md) Section 4), **proposed** (design in this set, not yet validated).

## Table of Contents

| Part | Content |
| :-: | :--- |
| 1 | [Existing plan: summary and critical audit](1-existing-plan-and-audit.md) |
| 2 | [Linking architecture: contract, reductions, fallback graph, termination, verification](2-linking-architecture.md) |
| 3 | [Numeric differentiation and differentiability verdicts](3-numeric-differentiation.md) |
| 4 | [Scrutiny of every other numeric fallback (ODE, quadrature, limits, inversion, acceleration, roots, linear algebra)](4-numeric-fallbacks.md) |
| 5 | [Calculus and math folders: capabilities, rules, fallbacks](5-calculus-and-math-domains.md) |
| 6 | [Transform folders: capabilities, rules, fallbacks, worked composite inversions](6-transform-domains.md) |
| 7 | [Discrete folders: capabilities, rules, fallbacks](7-discrete-domains.md) |
| 8 | [Coverage table: every folder and document of `docs/adv-math-calc`](8-coverage.md) |
| 9 | [Roadmap, test plan with reference values, open questions, sources](9-roadmap-tests-questions-sources.md) |
| 10 | [Fix status, corrections to the audit, remaining faults](10-fix-status.md) |

# 1. VERDICT ON THE EXISTING PLAN

| # | Finding (details and evidence in part 1) |
| :-: | :--- |
| 1 | The claimed per-engine fallback methods do not exist. The generator defines `domain_fallback_methods` and never calls it. Only `calculus/grad` has one extra method (`solve_numeric`). |
| 2 | No engine calls the router, so every cross-engine pipeline is unreachable from `solve()`. |
| 3 | The memo key hashes the expression only. A second request at another point or parameter returns the first value, stamped as exact. |
| 4 | Verification stamps are assigned without verification (`DerivativeVerified`, `RoundTripVerified`). |
| 5 | The inverse Z pipeline is wrong (`c r^n` where `c r^(n-1) u[n-1]` is required). |
| 6 | The differentiability gate accepts jumps, infinite slopes and cancellation noise as `Smooth`, and rejects smooth functions as corners. |
| 7 | Limit, quadrature, ODE, boundary value and numeric inversion routines report success or error bounds that are not established. |
| 8 | A test was moved away from a failing case (inverse Laplace poles flipped from `+1, +2` to `-1, -2`), then the self-test was deleted. No test remains. |
| 9 | Many functions listed in the plan and in the report are absent. |
| 10 | The plan never uses the fallback sections, rung orders, hand-off types or termination measures that the repository documents already specify. |

# 2. THE CENTRAL DESIGN DECISIONS PROPOSED HERE

1. **One typed request and one typed answer** for every engine, carrying domain, assumptions, convention, region of convergence, point and parameters ([part 2](2-linking-architecture.md) Section 1).
2. **Implement the documented ladders**, not a second ad hoc ladder (part 2 Section 3).
3. **Reductions are rewrite rules with side conditions and a decreasing measure**; hand-offs spend a bounded budget and may not revisit a request (part 2 Sections 2 and 5).
4. **A stamp is earned by a check that ran**, and the answer says which one (part 2 Section 6).
5. **Numeric methods return evidence, not truth**: value, error estimate, the scales actually probed, and `undetermined` as a normal result (parts 3 and 4).
6. **Fix the foundations before widening**: a structured expression form and real matching come before any composite simplification such as partial fractions on user input (part 9 Section 1).
