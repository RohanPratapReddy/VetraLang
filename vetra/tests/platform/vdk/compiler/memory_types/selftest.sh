#!/bin/sh
# tests/platform/vdk/compiler/memory_types/selftest.sh : proves that the layer can fail. A deliberately wrong expectation and broken copies of the
# parts (mutants) must each make run.sh fail; the unmodified parts must pass. Uses the hand cases only (MEMORY_TYPES_NO_GENERATED=1).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
. "$HERE/../core/partlib.sh"
t_init memory_types_selftest
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
t_primitive || { echo "FAIL memory_types_selftest/primitive: the primitive compiler is not available"; exit 1; }
export PRIMITIVE MEMORY_TYPES_NO_GENERATED=1

# check NAME : run.sh must exit 1 with the environment as set by the caller
must_fail() {
    if sh "$HERE/run.sh" > "$T_DIR/out" 2>&1; then t_fail "$1" "the layer passed but must fail"; else t_pass "$1"; fi
}
if sh "$HERE/run.sh" > "$T_DIR/out" 2>&1; then t_pass baseline_passes; else t_fail baseline_passes "$(tail -3 "$T_DIR/out" | tr '\n' '|')"; fi

# wrong expectation: a copy of the cases with one expected value changed
mkdir "$T_DIR/wrong"
cp "$HERE"/cases/* "$T_DIR/wrong/"
printf 'Arr[int32:5] size=21 align=4 slots=3 access=0\n' > "$T_DIR/wrong/array_int32_five.want"
CASES_DIR=$T_DIR/wrong must_fail wrong_expectation

# mutants of the parts: one source line is changed in a private copy of the part directory
mutant() {
    # mutant NAME FILE FROM TO
    d=$T_DIR/parts_$1
    mkdir "$d"; cp -R "$PARTS"/. "$d"/; mf=$(part_file "$d" "${2%.vtra}")
    awk -v from="$3" -v to="$4" '{ i = index($0, from); if (i > 0 && !done) { $0 = substr($0, 1, i - 1) to substr($0, i + length(from)); done = 1 } print } END { if (!done) exit 3 }' "$(part_file "$PARTS" "${2%.vtra}")" > "$mf.new" || { t_fail "$1" "mutation text not found"; return; }
    mv "$mf.new" "$mf"
    PARTS_DIR=$d must_fail "$1"
}
mutant ref_size_changed memory_types.vtra 'mt_intern(TY_REF, elem, 0, 8)' 'mt_intern(TY_REF, elem, 0, 4)'
mutant slice_slots_changed memory_types.vtra '$if (kind == TY_SLICE) { $ret 2; }' '$if (kind == TY_SLICE) { $ret 3; }'
mutant slot_rounding_changed memory_types.vtra 'num <- (mt_size(tw) + 7) >&s 3;' 'num <- (mt_size(tw) + 6) >&s 3;'
mutant array_limit_changed memory_types.vtra '$if (total > OBJECT_MAX) {' '$if (total > OBJECT_MAX + 1) {'
mutant zero_length_accepted memory_types.vtra '$if (un == 0) {' '$if (un == 1) {'
mutant intern_ignores_length memory_types.vtra 'load_i64(rec + 16) == length)' 'load_i64(rec + 16) != length)'
mutant null_rule_dropped memory_conversions.vtra '$if (ty_kind(dst) == TY_REF && mv_literal_zero(node) != 0) { $ret 0; }' '$if (0) { $ret 0; }'
mutant c_string_converts memory_conversions.vtra 'nd_get(node, NF_C) == 0 &&' ''
mutant scale_limit_dropped memory_conversions.vtra '$if (mt_size(mt_elem(ref)) > SCALE_MAX) {' '$if (0) {'
mutant pointer_minus_pointer_allowed memory_conversions.vtra '$if (op == TK_OP_MINUS && lref != 0 && mv_is_int(rt) != 0)' '$if (op == TK_OP_MINUS && lref != 0)'
mutant slice_compare_allowed memory_conversions.vtra 'mv_fail(MSG_COMPARE_SLICE, line);' 'sw <- sw;'
mutant cast_slice_allowed memory_conversions.vtra '$if (dk == TY_SLICE || dk == TY_ARRAY || sk == TY_SLICE || sk == TY_ARRAY) { $ret 0; }' ''
t_summary
