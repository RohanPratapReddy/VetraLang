# physics: interfaces

## foundations: dimensions, constants, uncertainty (parts `foundations`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12420..12439). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

scc_dim_mul/div/pow/eq/is_one, scc_const_mantissa, scc_const_exp10, scc_isqrt, scc_combine_quadrature, scc_solve_multiphysics (stub).

## mechanics and kinematics (parts `mechanics`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12480..12499). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mec_velocity, mec_displacement, mec_isqrt, mec_speed_from_distance, mec_leapfrog, mec_inertia_q16, mec_kinetic_x2, mec_quat_mul, mec_orbit_step (stub).

## optics (parts `optics`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12500..12519). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

opx_image_status, opx_image_distance, opx_magnification_q16, opx_fresnel_normal_q16, opx_abcd_mul, opx_abcd_lens, opx_abcd_free, opx_f_number_q16, opx_snell (stub).

## thermodynamics (parts `thermodynamics`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12540..12559). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

thm_c_to_mk, thm_mk_to_c_milli, thm_carnot_q16, thm_ideal_gas_pa, thm_heat, thm_stefan_boltzmann_wm2, thm_equilibrium_mk, thm_steam_table (stub).

## electrodynamics (parts `electrodynamics`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12460..12479). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

edy_cell, edy_in_grid, edy_neighbor, edy_courant_ok, edy_points_per_wavelength, edy_fdtd_step (stub).

## electrical power systems (parts `electrical_power_systems`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12440..12459). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

ele_series, ele_parallel, ele_divider, ele_wye_from_line_q16, ele_isqrt, ele_apparent, ele_power_factor_q16, ele_per_unit_q16, ele_cmul_q16, ele_rot_a_q16, ele_newton_raphson (stub).

## quantum (parts `quantum`)

Import `$import: $sm::physics::base;` (compile with `--root sm=<vetra>/std/science`). Status is an `int64` (0 success, else the band number 12520..12539). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

qtm_dim, qtm_apply_x/z/h/cnot, qtm_prob_q16, qtm_measure, qtm_ho_energy, qtm_box_level, qtm_hydrogen_mev, qtm_lindblad (stub).
