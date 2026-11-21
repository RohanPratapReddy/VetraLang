#!/bin/sh
# tests/platform/vdk/compiler/aggregate/types/selftest.sh : proves that the layer can fail. A deliberately wrong expectation and broken copies of the
# parts (mutants) must each make run.sh fail; the unmodified parts must pass. Uses the hand cases and a small generated set (AGGREGATE_TYPES_COUNT=3).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../../tools/lib.sh"
. "$HERE/../../core/partlib.sh"
t_init aggregate_types_selftest
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
t_primitive || { echo "FAIL aggregate_types_selftest/primitive: the primitive compiler is not available"; exit 1; }
export PRIMITIVE AGGREGATE_TYPES_COUNT=3

# must_fail NAME : run.sh must exit 1 with the environment as set by the caller
must_fail() {
    if sh "$HERE/run.sh" > "$T_DIR/out" 2>&1; then t_fail "$1" "the layer passed but must fail"; else t_pass "$1"; fi
}
if sh "$HERE/run.sh" > "$T_DIR/out" 2>&1; then t_pass baseline_passes; else t_fail baseline_passes "$(tail -3 "$T_DIR/out" | tr '\n' '|')"; fi

# wrong expectation: a copy of the cases with one expected value changed
mkdir "$T_DIR/wrong"
cp "$HERE"/cases/* "$T_DIR/wrong/"
printf 'a=0 b=4 c=8 size=17 align=8\n' > "$T_DIR/wrong/layout_uint8_int32_int64.want"
CASES_DIR=$T_DIR/wrong must_fail wrong_expectation
mkdir "$T_DIR/wrongerr"
cp "$HERE"/cases/* "$T_DIR/wrongerr/"
printf '[ERR_BOOT_001] E1000 type mismatch (reject_convert_zero_to_struct.src:3)\n' > "$T_DIR/wrongerr/reject_convert_zero_to_struct.err"
CASES_DIR=$T_DIR/wrongerr must_fail wrong_diagnostic_line

# mutants of the parts: one source line is changed in a private copy of the part directory
mutant() {
    # mutant NAME FILE FROM TO
    d=$T_DIR/parts_$1
    mkdir "$d"; cp -R "$PARTS"/. "$d"/; mf=$(part_file "$d" "${2%.vtra}")
    awk -v from="$3" -v to="$4" '{ i = index($0, from); if (i > 0 && !done) { $0 = substr($0, 1, i - 1) to substr($0, i + length(from)); done = 1 } print } END { if (!done) exit 3 }' "$(part_file "$PARTS" "${2%.vtra}")" > "$mf.new" || { t_fail "$1" "mutation text not found"; return; }
    mv "$mf.new" "$mf"
    PARTS_DIR=$d must_fail "$1"
}
mutant rounding_changed aggregate_types.vtra '$ret (value + align - 1) & ~(align - 1);' '$ret (value + align) & ~(align - 1);'
mutant offset_not_aligned aggregate_types.vtra 'off <- ag_round(off, fa);' 'off <- off;'
mutant struct_alignment_is_the_smallest aggregate_types.vtra '$if (fa > align) {' '$if (fa < align) {'
mutant slot_rounding_changed aggregate_types.vtra 'num <- (mt_size(tw) + 7) >&s 3;' 'num <- (mt_size(tw) + 6) >&s 3;'
mutant recursion_not_detected aggregate_types.vtra '$if (sm_has(inner, SYF_LAYING) != 0) {' '$if (0) {'
mutant size_limit_changed aggregate_types.vtra '$if (total > OBJECT_MAX) {' '$if (total > OBJECT_MAX + 1) {'
mutant nesting_limit_changed aggregate_types.vtra '$if (st_add(SL_FE_NEST, 1) > NEST_LIMIT) {' '$if (st_add(SL_FE_NEST, 1) > NEST_LIMIT + 1) {'
mutant function_pointer_access_changed aggregate_types.vtra '$ret AK_WORD;' '$ret AK_UINT32;'
mutant function_pointer_list_skips_parameters aggregate_types.vtra 'idx <- idx - 1;' 'idx <- idx - 2;'
mutant parameter_limit_changed aggregate_types.vtra '$if (count >= FNPTR_PARAM_MAX) {' '$if (count > FNPTR_PARAM_MAX) {'
mutant uint8_enum_limit_changed aggregate_types.vtra '$if (umax <= 255) { $ret TY_UINT8; }' '$if (umax <= 254) { $ret TY_UINT8; }'
mutant int8_enum_limit_changed aggregate_types.vtra '$if (min >= -128 && max <= 127) { $ret TY_INT8; }' '$if (min >= -127 && max <= 127) { $ret TY_INT8; }'
mutant enum_value_does_not_increment aggregate_types.vtra '$var: int64 val <- prev + 1;' '$var: int64 val <- prev + 2;'
mutant zero_converts_to_struct aggregate_conversions.vtra '$if (dk != TY_FNPTR && dst == src) { $ret 1; }' '$if (dk != TY_FNPTR && (dst == src || mv_literal_zero(node) != 0)) { $ret 1; }'
mutant function_pointer_takes_five aggregate_conversions.vtra '$ret nd_get(node, NF_TYPE) == dst || mv_literal_zero(node) != 0;' '$ret nd_get(node, NF_TYPE) == dst || nd_get(node, NF_TYPE) == TY_LIT;'
mutant enum_casts_to_everything aggregate_conversions.vtra '$if (sk == TY_ENUM) { $ret sz_is_int(dk) != 0; }' '$if (sk == TY_ENUM) { $ret 1; }'
mutant enum_plus_allowed aggregate_conversions.vtra '$ret mv_fail(MSG_ENUM_OPERATOR, line);' '$ret TY_BOOL;'
mutant struct_equality_allowed aggregate_conversions.vtra '$ret mv_fail(MSG_STRUCT_OPERAND, line);' '$ret TY_BOOL;'
mutant literal_length_unchecked aggregate_conversions.vtra '$if (nd_get(node, NF_B) != mt_length(dst)) {' '$if (0) {'
mutant unknown_variant_accepted aggregate_conversions.vtra '$if (vrec == 0) { $ret ce_fail(MSG_ENUM_UNKNOWN_VARIANT, vline); }' '$if (vrec == 0) { $ret 0; }'
mutant struct_field_check_back memory_types.vtra '$if (ag_values() != 0) {' '$if (0) {'
mutant struct_element_rejected memory_types.vtra 'kind == TY_STRUCT && ag_values() == 0' 'kind == TY_STRUCT'
mutant array_size_stale memory_types.vtra '$if (ag_owns(tw) != 0) { $ret ag_size(tw); }' '$if (0) { $ret ag_size(tw); }'
mutant enum_cast_not_known constants_evaluator.vtra 'cok <- ac_cast_ok(tw, st_get(SL_CE_TYPE));' 'cok <- -1;'
t_summary
