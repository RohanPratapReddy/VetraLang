# optics module: interfaces and conventions

Facade `../optics.vtra`, part `core`. Import `$import: $sm::optics;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12500..12519). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

opx_image_status, opx_image_distance, opx_magnification_q16, opx_fresnel_normal_q16, opx_abcd_mul, opx_abcd_lens, opx_abcd_free, opx_f_number_q16, opx_snell (stub).
