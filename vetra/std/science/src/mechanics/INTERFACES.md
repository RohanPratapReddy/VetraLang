# mechanics module: interfaces and conventions

Facade `../mechanics.vtra`, part `core`. Import `$import: $sm::mechanics;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12480..12499). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mec_velocity, mec_displacement, mec_isqrt, mec_speed_from_distance, mec_leapfrog, mec_inertia_q16, mec_kinetic_x2, mec_quat_mul, mec_orbit_step (stub).
