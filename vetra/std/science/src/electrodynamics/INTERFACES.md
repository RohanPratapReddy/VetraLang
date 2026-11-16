# electrodynamics module: interfaces and conventions

Facade `../electrodynamics.vtra`, part `core`. Import `$import: $sm::electrodynamics;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12460..12479). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

edy_cell, edy_in_grid, edy_neighbor, edy_courant_ok, edy_points_per_wavelength, edy_fdtd_step (stub).
