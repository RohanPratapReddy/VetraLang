# thermodynamics module: interfaces and conventions

Facade `../thermodynamics.vtra`, part `core`. Import `$import: $sm::thermodynamics;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12540..12559). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

thm_c_to_mk, thm_mk_to_c_milli, thm_carnot_q16, thm_ideal_gas_pa, thm_heat, thm_stefan_boltzmann_wm2, thm_equilibrium_mk, thm_steam_table (stub).
