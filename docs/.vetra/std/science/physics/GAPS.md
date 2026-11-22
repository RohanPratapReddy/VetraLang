# physics: gaps

## foundations: dimensions, constants, uncertainty (parts `foundations`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 manifest, registration | blocked | `$pkg` directive |
| 2 constants | subset | the five exact SI constants as mantissa and decimal exponent; measured CODATA constants with uncertainty blocked (float gate) |
| 2 units, dimensional analysis | subset | seven exponent dimension algebra; unit conversion factors and symbolic units blocked (floats, strings) |
| 3, 6 multiphysics state machine | blocked | directives; the coupled step is `scc_execute_coupled_step` of physics_float |
| 5 Buckingham Pi, GUM uncertainty | subset | quadrature combination in integers; Monte Carlo and correlated forms blocked (floats) |
| 4, 7 examples, addendum | blocked | floats |

## mechanics and kinematics (parts `mechanics`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 linear, projectile, orbital, fluid, relativistic kinematics | subset | constant acceleration in integers; projectile trig, orbits, Lorentz factor blocked (float gate) |
| 2 rotational, rigid body, Lagrangian | subset | moments of inertia for four bodies, kinetic energy; Lagrangian solvers blocked |
| 3 elasticity, fracture, aerodynamics | blocked | floats |
| 4 symplectic multibody pipeline, state machine | subset | constant force leapfrog step; directives blocked |
| 6 orbital extensions, rocket | blocked | floats; the leapfrog orbit step is `mec_orbit_step_float` of physics_float |
| 7 RNEA, CRBA, ABA, quaternions | subset | quaternion product in Q16; dynamics algorithms blocked |
| 8 structures, aerodynamics | blocked | floats |
| 9 error model | subset | band constants |

## optics (parts `optics`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 lenses, mirrors, ABCD, aberrations | subset | thin lens image distance and magnification, ABCD product, lens and free space matrices in Q16; lensmaker, aberration series blocked (float gate) |
| 2 Fresnel, polarization, diffraction | subset | normal incidence reflectance; angle dependent forms (Snell: `opx_snell_float` of physics_float), Jones calculus, diffraction blocked (trig, complex floats) |
| 3 Gaussian beams, thin films, nonlinear, Zernike | blocked | floats |
| 4 coherent pipeline, state machine | blocked | directives |
| 6 fiber, nonlinear extensions, 7 errors | subset | band constants |

## thermodynamics (parts `thermodynamics`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 equations of state, potentials, cycles | subset | ideal gas pressure, Carnot efficiency, heat, equilibrium; van der Waals and cubic EOS, cycle solvers blocked (float gate) |
| 2 statistical mechanics | blocked | exp and log need floats |
| 3 IAPWS-IF97, psychrometrics, combustion | blocked | the water and steam saturation line (region four of IAPWS-IF97) is `thm_saturation_pressure_t` and `thm_saturation_temperature_p` of physics_float; the other regions, psychrometrics and combustion are not built |
| 4 cycle pipeline, state machine | blocked | directives |
| 6, 7 steam tables, mixtures, flash, NASA polynomials | blocked | floats |
| 8 heat transfer, exchangers, radiation | subset | Stefan-Boltzmann emissive power in integers; correlations blocked |
| 9 error model | subset | band constants |

## electrodynamics (parts `electrodynamics`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 electrostatics, magnetostatics, Lorentz and Maxwell solvers | blocked | floats |
| 2 multipoles, waveguides, antennas, plasma MHD | blocked | floats, special functions |
| 3 FDTD pipeline, tier bindings, state machine | subset | lattice indexing, periodic neighbor, Courant check, points per wavelength; field updates are `edy_fdtd_step_float` of physics_float; directives blocked |
| 5 errors | subset | band constants |
| 6 normative formulas | blocked | floats |

## electrical power systems (parts `electrical_power_systems`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 circuits, phasors, multi wire | subset | series and parallel, divider, line to wye factor, complex product and Fortescue operator in Q16; polar phasors and transforms blocked (trig, float gate) |
| 2 transformers, motors, generators | blocked | floats |
| 3, 4, 5 load flow, faults, protection, Newton-Raphson, LTI control | blocked | Newton-Raphson load flow is `ele_newton_raphson` of physics_float; faults, protection and LTI control are not built |
| 5 state machine | blocked | directive |
| 7, 8, 9, 10 conventions and formulas | subset | per unit, power factor, apparent power |
| 11 error model | subset | band constants |

## quantum (parts `quantum`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 postulates, uncertainty, Schrodinger, approximations | subset | oscillator, box and hydrogen level tables in integers; solvers blocked (floats) |
| 2 relativistic QM, Dirac, QED, qubits, VQE | subset | real amplitude X, Z, H, CNOT gates, probabilities, measurement; complex amplitudes, rotations, VQE blocked (complex floats) |
| 3 Lindblad, fermionic many body, Kerr | blocked | the Lindblad master equation step is `qtm_lindblad_step` of physics_float; fermionic many body and Kerr are not built |
| 4 Liouville pipeline, state machine | blocked | directives |
| 6, 7 exports, formulas | blocked | floats |
