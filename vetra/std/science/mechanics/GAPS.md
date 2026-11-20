# mechanics: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 linear, projectile, orbital, fluid, relativistic kinematics | subset | constant acceleration in integers; projectile trig, orbits, Lorentz factor blocked (float gate) |
| 2 rotational, rigid body, Lagrangian | subset | moments of inertia for four bodies, kinetic energy; Lagrangian solvers blocked |
| 3 elasticity, fracture, aerodynamics | blocked | floats |
| 4 symplectic multibody pipeline, state machine | subset | constant force leapfrog step; directives blocked |
| 6 orbital extensions, rocket | blocked | floats, `mec_orbit_step` stub |
| 7 RNEA, CRBA, ABA, quaternions | subset | quaternion product in Q16; dynamics algorithms blocked |
| 8 structures, aerodynamics | blocked | floats |
| 9 error model | subset | band constants |
