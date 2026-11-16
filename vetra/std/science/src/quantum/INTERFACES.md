# quantum module: interfaces and conventions

Facade `../quantum.vtra`, part `core`. Import `$import: $sm::quantum;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12520..12539). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

qtm_dim, qtm_apply_x/z/h/cnot, qtm_prob_q16, qtm_measure, qtm_ho_energy, qtm_box_level, qtm_hydrogen_mev, qtm_lindblad (stub).
