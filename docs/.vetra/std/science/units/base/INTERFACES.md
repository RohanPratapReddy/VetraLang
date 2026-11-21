# units base: interfaces

All functions return int64 status (0 ok) and write out records; records are `&[int64]` slices of 24 slots (slot layout in quantity.vtra header). Aliasing of out with an operand is allowed.
Status codes (registered): ERR_UNIT_DIMENSION_MISMATCH 12980, ERR_UNIT_ARGUMENT_NOT_DIMENSIONLESS 12981, ERR_UNIT_EXPONENT_NOT_RATIONAL 12982, ERR_UNIT_CONVERSION_NOT_EXACT 12983, ERR_UNIT_ABSOLUTE_TEMPERATURES_ADD 12984, ERR_UNIT_COLLIDES_WITH_SUFFIX 12985, ERR_UNIT_NEEDS_EXPLICIT_CONVERSION 12986, ERR_UNIT_UNKNOWN 12987, ERR_UNIT_CONTAINER_DIMENSION_MISMATCH 12988, ERR_UNIT_OVERFLOW 12989, ERR_UNIT_DIVIDE_BY_ZERO 12990, ERR_UNIT_SYNTAX 12991, ERR_UNIT_REGISTRY_FULL 12992, ERR_UNIT_BAD_ARGUMENT 12993, ERR_UNIT_CONTAINER_SHAPE 12994, ERR_UNIT_BUFFER_TOO_SMALL 12995.
Entry points: un_q_add/sub/mul/div/mod/floordiv/percent/neg/abs/min/max/cmp/eq/lt/pow/pow_q/root/sqrt/approx_equal, un_q_check_dimensionless, un_q_check_same_dimension, un_q_make, un_q_make_unit, un_q_in_units, un_q_convert_to, un_q_to_base, un_q_to_int, un_q_round_unit, un_dim_of, un_same_dimension, un_is_dimensionless, un_unit_find, un_register, un_register_record, un_register_expr, un_scope_push/pop, un_registry_reset/count, un_parse_unit_expr, un_parse_quantity, un_format, un_format_in_units, un_c_init/put/get/check/add/sub/hadamard/scale/sum/dot/matvec, un_tuple_put/get/same_dimensions/mul.

Added (status codes ERR_UNIT_DIMSET_UNREPRESENTABLE 12996, ERR_UNIT_DIMSET_UNKNOWN 12997, ERR_UNIT_PI_SIZE 12998):
- dimset: `un_dimset_project(a, set, out)` (set UN_DS_FULL 0, UN_DS_MECHANICS 1, UN_DS_CHARGE 2), `un_dimset_from_charge(a, out)`, `un_dimset_natural(a, &num, &den)` (exponent of energy, charge dimensionless).
- homogeneity: `un_dim_check_terms(recs, n)`, `un_dim_check_equation(recs, nl, nr)` (records back to back, 24 slots each).
- buckingham: `un_pi_groups(dims, n, basis, &rank, &count)` (n 1..16 variables, 8 integer exponents each, result rows of n integers).
