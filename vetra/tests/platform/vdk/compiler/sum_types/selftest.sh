#!/bin/sh
# tests/platform/vdk/compiler/sum_types/selftest.sh : proves that the layer can fail. A deliberately wrong expectation and broken copies of the parts
# (mutants) must each make run.sh fail; the unmodified parts must pass. Uses the hand cases and a small generated set.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
. "$HERE/../core/partlib.sh"
t_init sum_types_selftest
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
t_primitive || { echo "FAIL sum_types_selftest/primitive: the primitive compiler is not available"; exit 1; }
export PRIMITIVE SUM_TYPES_COUNT=3 SUM_TYPES_STEP=6

# must_fail NAME : run.sh must exit 1 with the environment as set by the caller
must_fail() {
    if sh "$HERE/run.sh" > "$T_DIR/out" 2>&1; then t_fail "$1" "the layer passed but must fail"; else t_pass "$1"; fi
}
if sh "$HERE/run.sh" > "$T_DIR/out" 2>&1; then t_pass baseline_passes; else t_fail baseline_passes "$(tail -3 "$T_DIR/out" | tr '\n' '|')"; fi

# wrong expectation: a copy of the cases with one expected value changed
mkdir "$T_DIR/wrong"
cp "$HERE"/cases/* "$T_DIR/wrong/"
printf 'sum Shape size=24 align=8 slots=3 access=0\n' > "$T_DIR/wrong/layout_shape_with_unit_tuple_and_named_variants.want"
CASES_DIR=$T_DIR/wrong must_fail wrong_expectation
mkdir "$T_DIR/wrongerr"
cp "$HERE"/cases/* "$T_DIR/wrongerr/"
printf '[ERR_BOOT_001] E1000 type mismatch (reject_equality_of_payload_enums.src:6)\n' > "$T_DIR/wrongerr/reject_equality_of_payload_enums.err"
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
mutant payload_starts_at_the_wrong_offset sum_types.vtra 'off <- SUM_PAYLOAD_OFFSET;' 'off <- 4;'
mutant size_not_rounded sum_types.vtra 'top <- ag_round(top, SUM_ALIGN);' 'top <- top;'
mutant field_offset_not_aligned sum_types.vtra 'off <- ag_round(off, fa);' 'off <- off;'
mutant largest_payload_is_the_smallest sum_types.vtra '$if (off > top) {' '$if (off < top) {'
mutant recursion_not_detected sum_types.vtra '$if (sm_has(inner, SYF_LAYING) != 0) {' '$if (0) {'
mutant size_limit_changed sum_types.vtra '$if (top > OBJECT_MAX) {' '$if (top > OBJECT_MAX + 8) {'
mutant alignment_changed sum_types.vtra '$ret SUM_ALIGN;' '$ret 4;'
mutant slot_count_changed sum_types.vtra '$ret (su_size(tw) + 7) >&s 3;' '$ret (su_size(tw) + 7) >&s 4;'
mutant tags_start_at_one sum_types.vtra 'sm_set(vrec, SM_ADDR, sm_get(srec, SM_NPARAM));' 'sm_set(vrec, SM_ADDR, sm_get(srec, SM_NPARAM) + 1);'
mutant named_shape_is_tuple sum_types.vtra '$if (shape == 2) { $ret SYF_VNAMED; }' '$if (shape == 2) { $ret SYF_VTUPLE; }'
mutant variant_limit_changed sum_types.vtra '$if (sm_get(srec, SM_NPARAM) >= SUM_VARIANT_MAX) { $ret -1; }' '$if (sm_get(srec, SM_NPARAM) > SUM_VARIANT_MAX) { $ret -1; }'
mutant payload_field_limit_changed sum_types.vtra '$if (num > SUM_FIELD_MAX) { $ret -1; }' '$if (num > SUM_FIELD_MAX + 1) { $ret -1; }'
mutant comma_items_overcounted sum_types.vtra 'items <- items + seen;' 'items <- items + 2 * seen;'
mutant semicolon_items_overcounted sum_types.vtra 'items <- items + 1;' 'items <- items + 2;'
mutant prelude_name_changed sum_types.vtra '"None", 4) != 0 && su_shape(first) == 0' '"None", 3) != 0 && su_shape(first) == 0'
mutant fields_read_in_the_first_pass sum_types.vtra '$if (pass == 0) {' '$if (pass == 1) {'
mutant declaration_mark_ignored sum_types.vtra 'su_aux(srec) != mark' 'su_aux(srec) == mark'
mutant every_type_is_a_payload_enum sum_types.vtra '$ret (tw & TY_KIND_MASK) == TY_SUM;' '$ret (tw & TY_KIND_MASK) != TY_SUM;'
mutant prelude_tag_lost sum_types.vtra 'sm_set(prec, SM_ADDR, sm_get(vrec, SM_ADDR));' 'sm_set(prec, SM_ADDR, 0);'
mutant payload_enum_converts_to_anything sum_conversions.vtra '$if (dst == src) { $ret 1; }' '$if (0) { $ret 1; }'
mutant payload_enum_casts sum_conversions.vtra '$if (sc_involved(dst) != 0 || sc_involved(src) != 0) { $ret 0; }' '$if (sc_involved(dst) != 0 || sc_involved(src) != 0) { $ret 1; }'
mutant payload_enum_operand_accepted sum_conversions.vtra '$ret sc_fail(MSG_SUM_OPERAND, line);' '$ret -1;'
mutant unary_operand_rule_dropped sum_conversions.vtra '$if (sc_involved(nd_get(child, NF_TYPE)) == 0) { $ret -1; }' '$if (1) { $ret -1; }'
mutant condition_rule_dropped sum_conversions.vtra '$if (sc_involved(nd_get(node, NF_TYPE)) != 0) {' '$if (0) {'
mutant variant_constant_accepted sum_conversions.vtra '$if (sc_involved(sm_get(vrec, SM_TYPE)) != 0) {' '$if (0) {'
mutant size_hook_dropped memory_types.vtra '$if (su_owns(tw) != 0) { $ret su_size(tw); }' '$if (0) { $ret su_size(tw); }'
mutant aggregate_predicate_dropped memory_types.vtra '$if (su_owns(tw) != 0) { $ret 1; }' '$if (su_owns(tw) != 0) { $ret 0; }'
mutant binary_hook_dropped memory_conversions.vtra '$var: int64 sc <- sc_binary(op, left, right, line);' '$var: int64 sc <- -1;'
mutant unary_hook_dropped memory_conversions.vtra '$var: int64 sc <- sc_unary(op, child, line);' '$var: int64 sc <- -1;'
mutant nested_enum_not_prepared aggregate_types.vtra '$if (ty_kind(base) == TY_SUM) { $ret su_prepare(base, fld); }' '$if (0) { $ret su_prepare(base, fld); }'
mutant array_of_enums_cached_size aggregate_types.vtra '|| ty_kind(ag_base(tw)) == TY_SUM;' '|| 0;'
mutant prescan_hook_dropped aggregate_types.vtra '&& su_prescan(pass) != 0) {' '&& 0) {'
mutant constant_hook_dropped aggregate_conversions.vtra 'sc_const_check(vrec, line);' 'vrec <- vrec;'
t_summary
