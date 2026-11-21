# advmath calculus: interfaces

Import `$import: $am::calculus::src::calculus;`. Entry: `cal_dispatch(method, variant, a, na, out, &nout)`; `cal_method_find(name)`. Arguments are int64 slices, polynomials constant term first, rational results num/den pairs.

| id | method | band | arguments -> output |
| :--- | :--- | :--- | :--- |
| 0 | derivative | exact | [c...] -> [c'...] |
| 1-3 | gradient, jacobian, hessian | gated | |
| 4 | integrate | exact | [c...] -> antiderivative num/den pairs (constant term 0) |
| 5 | integrate_definite | exact | [lo, hi, c...] -> [num, den] |
| 6 | integrate_numeric | fixed | [lo, hi, steps (even), c...] -> [Simpson value Q32.32] |
| 7 | limit | exact | [np, nq, p..., q...] at infinity -> [kind 0 finite/1 +inf/2 -inf, num, den] |
| 8 | residue | exact | [a, np, nq, p..., q...] simple pole -> [num, den] |
| 9 | contour_integral | exact | [k, a1..ak, np, nq, p..., q...] -> sum of residues (units of 2 pi i) |
| 10 | ode_solve_linear | exact | y' = a y + b: [a, b, y0] -> [eq num, eq den, dev num, dev den, a] |
| 11 | ode_classify | exact | [a, b, c] -> [0 over, 1 critical, 2 underdamped] |
| 12 | pde_classify | exact | [A, B, C] -> [0 hyperbolic, 1 parabolic, 2 elliptic] |
| 13-15 | pde_solve_separable, curl, divergence | gated | |

Errors: block E16001 (integral, 16001 + kind), E16011 limits, E16021 residues; gated or float variant answers `ADV_E_GATE`. Variants: 0 auto, 1 exact, 2 fixed, 3 float (gated).
