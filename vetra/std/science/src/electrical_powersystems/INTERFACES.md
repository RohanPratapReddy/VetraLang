# electrical_powersystems module: interfaces and conventions

Facade `../electrical_powersystems.vtra`, part `core`. Import `$import: $sm::electrical_powersystems;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12440..12459). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

ele_series, ele_parallel, ele_divider, ele_wye_from_line_q16, ele_isqrt, ele_apparent, ele_power_factor_q16, ele_per_unit_q16, ele_cmul_q16, ele_rot_a_q16, ele_newton_raphson (stub).
