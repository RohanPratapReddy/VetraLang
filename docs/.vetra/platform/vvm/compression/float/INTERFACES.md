# compression_float: rounding modes and the level six quant_block path

Modules (all level six, import `$vvm::compression::float`): `bits`, `arith`, `convert`, `quant` (round to nearest even), and the mode parts `modes`, `directed_arith`, `directed_convert`, `directed_quant`, `quant_block`.

Mode argument (uint64): 0 to nearest ties to even (the default everywhere), 1 toward zero, 2 toward positive infinity, 3 toward negative infinity, 4 to nearest ties away from zero; a value above 4 is treated as 0 by the arithmetic and refused (ERR_CMP_BAD_PARAMS) by `cmpf_quant_block_encode`.

- `cmpf_add_m`, `cmpf_sub_m`, `cmpf_mul_m`, `cmpf_div_m` (a, b, mode): the native operation gives the nearest even result; the exact error (two sum in binary32; exact product and exact remainder in binary64) decides the neighbour; ties are detected from the spacing of the neighbour. Finite operands. Overflow: signed infinity for the modes that round away from zero for that sign, else the largest finite value. Exact zero sum of opposite signs: -0 in mode 3, +0 otherwise. Division by zero: signed infinity; zero numerator: signed zero.
- `cmpf_f32_to_int_m`, `cmpf_f32_from_int_m`, `cmpf_f16_from_f32_m(bits, mode, &ok)`: ok false and the signed infinity when the result in the mode exceeds 65504; modes that round the magnitude down give 65504 with ok true.
- `cmpf_sym_scale_m`, `cmpf_sym_code_m`, `cmpf_sym_value_m`, `cmpf_asym_*_m`, `cmpf_sym_group_m`, `cmpf_asym_group_m`: the rules of `quant` with every float step in the mode.
- `cmpf_quant_block_encode(src, dst, opt, work, mode, &CmpRes)`: the quant_block encoder with native float steps. Mode 0 writes the same bytes as `cmp_quant_block_encode` (tested over six tiers, group sizes 4 to 32, both layouts, both scale kinds); other modes write frames the stock decoder accepts. The symmetric error bound check runs for modes 0 and 4 only (a directed mode may leave an error up to one step).

Why a sibling entry point: the engine (`compression`, language level one) cannot import a level six module (compiler refusal ERR_BOOT_001: unit level differs from the root), so `cmp_encode` stays on the integer path (`soft_float`, which gained the same five modes as `cmp_f32_add_m` ... `cmp_f16_from_f32_m`, constants `CMP_RND_*`). A level six caller picks the float path by calling `cmpf_quant_block_encode`.

Tests: `tests/platform/vvm/compression/cmp_float_modes` (known answers from an independent exact rational oracle, differential native-float against integer path, order properties, groups, frames) and `cmp_float_level`.
