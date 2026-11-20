#!/bin/sh
# tests/platform/vdk/compiler/ladder_types/selftest.sh : proves that run.sh can fail. Each mutant (a deliberately broken compiler part or a
# deliberately wrong oracle) is run through run.sh in a private copy of the layer; every one must make it exit non-zero and print a FAIL line.
# The unmutated layer must pass first. About 3 minutes. Output: one line per mutant, last line the counts; exit 0 only when all mutants died.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
t_init ladder_types_selftest
t_primitive || { echo "FAIL selftest/primitive"; exit 1; }
PARTS=$ROOT/platform/vdk/compiler/parts

# the unmutated layer passes
if PRIMITIVE=$PRIMITIVE sh "$HERE/run.sh" > "$T_DIR/base.out" 2>&1; then t_pass baseline; else t_fail baseline "the layer fails without a mutant: $(tail -3 "$T_DIR/base.out" | tr '\n' '|')"; fi

# mutant_part NAME FILE FROM TO : a copy of the part directory with one line of a part changed
mutant_part() {
    mp_dir=$T_DIR/parts.$1
    rm -rf "$mp_dir"; mkdir -p "$mp_dir"; cp "$PARTS"/*.vtra "$PARTS"/order.txt "$PARTS"/constants.tbl "$PARTS"/*.table "$mp_dir/" 2>/dev/null
    awk -v from="$3" -v to="$4" 'index($0, from) && !done { i = index($0, from); $0 = substr($0, 1, i - 1) to substr($0, i + length(from)); done = 1 } { print }' "$mp_dir/$2.vtra" > "$mp_dir/$2.new"
    if cmp -s "$mp_dir/$2.vtra" "$mp_dir/$2.new"; then t_fail "mutant_$1" "the mutation did not change $2"; return; fi
    mv "$mp_dir/$2.new" "$mp_dir/$2.vtra"
    PARTS_DIR=$mp_dir PRIMITIVE=$PRIMITIVE sh "$HERE/run.sh" > "$T_DIR/$1.out" 2>&1; rc=$?
    if [ "$rc" -ne 0 ] && grep -q '^FAIL ladder_types' "$T_DIR/$1.out"; then t_pass "mutant_$1"; else t_fail "mutant_$1" "survived: exit $rc, $(tail -1 "$T_DIR/$1.out")"; fi
}
mutant_part fits_inverted sized_integers 'sz_extend(kind, pattern) == pattern;' 'sz_extend(kind, pattern) != pattern;'
mutant_part arithmetic_shift_lost sized_integers 'l >&s (r & 63); }' 'ul >&s (r & 63); }'
mutant_part signed_division_is_unsigned sized_integers '$ret l // r; }' '$ret ul // ur; }'
mutant_part width_of_int16 sized_integers '$if (kind == TY_INT16 || kind == TY_UINT16) { $ret 16; }' '$if (kind == TY_INT16 || kind == TY_UINT16) { $ret 32; }'
mutant_part unary_of_uint16_keeps_type sized_integers '$if (ck == TY_UINT16 || ck == TY_UINT32) { $ret TY_INT64; }' '$if (ck == TY_UINT32) { $ret TY_INT64; }'
mutant_part conversion_ignores_signedness sized_integers 'sz_signed(dk) == sz_signed(sk) &&' '1 == 1 &&'
mutant_part range_check_off constants_evaluator 'sz_fits(ty_kind(sm_get(rec, SM_TYPE)), val) == 0' 'sz_fits(ty_kind(sm_get(rec, SM_TYPE)), val) == 7'
mutant_part division_trap_ignored constants_evaluator '$if (st_get(SL_SZ_TRAP) != 0) {' '$if (st_get(SL_SZ_TRAP) == 7) {'
mutant_part cycle_not_detected constants_evaluator '$if (state == CS_EVALUATING) {' '$if (state == 7) {'
mutant_part attribution_signed_only_int64 attribution 'sz_signed(at_flag_eff(flags))' 'at_flag_eff(flags) == TY_INT64'

# wrong oracle: a copy of the layer whose awk model is broken must disagree with the compiler
X=$T_DIR/oracle_copy
mkdir -p "$X/tests/platform/vdk/compiler/ladder_levels" "$X/tests/platform/vdk/compiler/ladder_types"
mkdir -p "$X/platform"; ln -s "$ROOT/platform/vdk" "$X/platform/vdk"; ln -s "$ROOT/tests/platform/vdk/seed" "$X/tests/platform/vdk/seed"
for d in tools core; do ln -s "$ROOT/tests/platform/vdk/compiler/$d" "$X/tests/platform/vdk/compiler/$d"; done
for f in run.sh; do cp "$HERE/$f" "$X/tests/platform/vdk/compiler/ladder_types/$f"; done
for d in probes oracle cases; do cp -r "$HERE/$d" "$X/tests/platform/vdk/compiler/ladder_types/$d"; done
cp "$ROOT/tests/platform/vdk/compiler/ladder_levels/run.sh" "$X/tests/platform/vdk/compiler/ladder_levels/run.sh"
cp -r "$ROOT/tests/platform/vdk/compiler/ladder_levels/gen" "$X/tests/platform/vdk/compiler/ladder_levels/gen"
mkdir -p "$X/tests/platform/vdk/compiler/ladder_levels/selftest"
awk '/^    if \(op == "\+"\) return u_add\(a, b\)/ { print "    if (op == \"+\") return u_sub(a, b)"; next } { print }' "$ROOT/tests/platform/vdk/compiler/ladder_levels/gen/model.awk" > "$X/tests/platform/vdk/compiler/ladder_levels/gen/model.awk"
PRIMITIVE=$PRIMITIVE sh "$X/tests/platform/vdk/compiler/ladder_types/run.sh" > "$T_DIR/oracle.out" 2>&1; rc=$?
if [ "$rc" -ne 0 ] && grep -q '^FAIL ladder_types' "$T_DIR/oracle.out"; then t_pass mutant_wrong_oracle_model; else t_fail mutant_wrong_oracle_model "survived: exit $rc, $(tail -1 "$T_DIR/oracle.out")"; fi

# wrong expectation in a hand case of the corpus: the corpus runner must report it
C=$T_DIR/wrongcases
mkdir -p "$C/constants"
cp "$ROOT/tests/platform/vdk/compiler/ladder_levels/cases/constants/const_integer_literal.vtra" "$C/constants/"
echo 43 > "$C/constants/const_integer_literal.out"
sh "$ROOT/platform/vdk/tools/amalgam.sh" --dir "$PARTS" --out "$T_DIR/cand.vtra" --arena-mb 48 --entry dr_run > "$T_DIR/cand.log" 2>&1 \
    && "$PRIMITIVE" "$T_DIR/cand.vtra" -o "$T_DIR/cand" --arena-mb 48 >> "$T_DIR/cand.log" 2>&1 || t_fail build.candidate "cannot build the compiler: $(tail -c 200 "$T_DIR/cand.log")"
CASES=$C PRIMITIVE=$PRIMITIVE CANDIDATE=$T_DIR/cand sh "$ROOT/tests/platform/vdk/compiler/ladder_levels/run.sh" constants > "$T_DIR/wrong.out" 2>&1
if grep -q '^FAIL' "$T_DIR/wrong.out"; then t_pass wrong_expectation_is_reported; else t_fail wrong_expectation_is_reported "no FAIL line: $(head -c 200 "$T_DIR/wrong.out")"; fi
t_summary
