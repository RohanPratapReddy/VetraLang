# physics_float: interfaces

## float parts (parts `physics`)

Import `$sm::physics::float` from a level six root (math root reached by relative path). Status 0 or 12480 domain / 12481 length; results in out parameters.

Added parts (all float64, status 0 or SCF_E_DOMAIN 12480, SCF_E_LENGTH 12481, SCF_E_DIMENSION 12482, SCF_E_SINGULAR 12483, SCF_E_NO_CONVERGENCE 12484):
- `steam`: `thm_saturation_pressure_t(t_kelvin, &p_mpa)`, `thm_saturation_temperature_p(p_mpa, &t_kelvin)` (IAPWS-IF97 region four; 273.15 K to 647.096 K, 0.000611213 MPa to 22.064 MPa).
- `coupled`: `scc_execute_coupled_step(dt, a, a_dim, b, b_dim, &out)` dimension checked sum of two conserved quantities.
- `power_flow`: `ele_newton_raphson(n, kind, g, b, p, q, v, th, tol, max_iter, work, &iters)` polar Newton-Raphson load flow, Jacobian by central differences, work 4 n n + 8 n.
- `open_quantum`: `qtm_lindblad_step`, `qtm_lindblad_evolve`, `qtm_density_trace` (fourth order Runge-Kutta, hbar one, work 16 d d).
