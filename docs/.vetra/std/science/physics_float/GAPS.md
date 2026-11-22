# physics_float: gaps

## float parts (parts `physics`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| mec_orbit_step_float, mec_lorentz_gamma, mec_projectile_range, opx_snell_float, opx_fresnel_reflectance, thm_van_der_waals_pressure, thm_partition_two_level, edy_fdtd_step_float, ele_phasor_polar, qtm_ry_probability_one | done | physics part; the level one stubs of the three `_float` names stay so level one roots keep linking |
| steam tables, Lindblad, Newton-Raphson network solver, multiphysics solver, state machines | blocked | tables, complex matrices, closures, directives |

| steam saturation line (IF97 region four) | done | tests science/solvers: the published verification values 0.00353658941, 2.63889776, 372.755919, 584.149488 |
| Newton-Raphson load flow | done | tests science/solvers: two bus network against a fixed point iteration of the complex power balance; a divergent load reports SCF_E_NO_CONVERGENCE |
| Lindblad step | done | tests science/solvers: amplitude damping exp(-gamma t) and Rabi oscillation sin(t)^2 |
| IF97 regions one to three and five, analytic Jacobian, sparse networks, Lindblad with time dependent operators | blocked | not built |
