#!/bin/sh
# tests/platform/vdk/compiler/frontend/run.sh : the front-end layer. The check-only bootstrap compiler (parts of platform/vdk/compiler/parts
# up to driver_check, run with --no-emit) is compared with the primitive compiler over the primitive corpus, over the layer's own cases
# and its unit tests. Format and rules: docs/.vetra/tests/platform/vdk/compiler/frontend/FORMAT.md in this directory.
# Usage: sh run.sh
# Environment: CANDIDATE (a ready check-only binary; default: built here from the parts), REFERENCE (release primitive compiler, built on
# demand), QUICK=1 (every eighth corpus file, no generated arithmetic programs), ARITH_SEED / ARITH_NRAND (as the differential layer),
# FRONTEND_PARTS (override of the part list), FRONTEND_CASES / FRONTEND_UNITS (other case and unit directories), CANDIDATE_OUT (copy of the
# built check-only compiler, used by selftest.sh), FUZZ_ITER / FUZZ_SEED / FUZZ_KEEP_DIR (fuzz differential), TMPDIR.
# POSIX sh + coreutils + awk only. One line FAIL frontend/<name>: <detail> per failure and a last line with the counts.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
SRC=$ROOT/platform/vdk/compiler/parts
: "${PRIMITIVE_DEBUG:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
. "$HERE/../core/partlib.sh"
t_init frontend
REFERENCE=${REFERENCE:-$PRIMITIVE}
[ -x "$REFERENCE" ] || { echo "FAIL frontend: no executable reference compiler: $REFERENCE"; exit 99; }

# the parts of the front end and everything it requires, in dependency order (a subset of order.txt; the full order may hold parts of
# other owners that are not needed here)
PARTS=${FRONTEND_PARTS:-"state strings syscalls hashing messages diagnostics regions levels tokens token_extensions suffix_families lexer lexer_extensions units_loader token_dump token_cursor nodes symbols sized_integers types attribution intrinsics constants_evaluator memory_types aggregate_types sum_types memory_conversions aggregate_conversions sum_conversions overload_sets prescan expression_parser expression_extensions operator_family memory_expressions aggregate_expressions sum_expressions method_calls statement_parser statement_extensions memory_statements aggregate_statements match_patterns declaration_parser declaration_extensions memory_declarations aggregate_declarations sum_declarations intrinsic_expressions float_types driver_check"}

# build_unit OUT.vtra MAIN.vtra [parts...] : amalgamates the parts, appends the main, writes the complete program
build_unit() {
    bu_out=$1; bu_main=$2; shift 2
    bu_parts=${*:-$PARTS}
    bu_dir=$T_DIR/parts.$$
    rm -rf "$bu_dir"; mkdir -p "$bu_dir"
    for bu_p in $bu_parts; do cp "$(part_file "$SRC" "$bu_p")" "$bu_dir/" || return 1; done
    cp "$SRC/constants.tbl" "$bu_dir/"
    for bu_p in $bu_parts; do echo "$bu_p"; done > "$bu_dir/order.txt"
    sh "$ROOT/platform/vdk/tools/amalgam.sh" --dir "$bu_dir" --out "$bu_dir/unit.vtra" > "$bu_dir/amalgam.log" 2>&1 || { cat "$bu_dir/amalgam.log"; return 1; }
    cp "$bu_dir/unit.vtra" "$bu_out"
    awk -f "$ROOT/platform/vdk/tools/subst_consts.awk" -v table="$SRC/constants.tbl" "$HERE/../aggregate/types/probes/forward_stubs_front.vtra" >> "$bu_out" || return 1
    awk -f "$ROOT/platform/vdk/tools/subst_consts.awk" -v table="$SRC/constants.tbl" "$bu_main" >> "$bu_out" || return 1
    rm -rf "$bu_dir"
}

# ---- the candidate ------------------------------------------------------------------------------------------------------------
if [ -z "${CANDIDATE:-}" ]; then
    printf '\n$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret dc_run(argc, argv);\n}\n' > "$T_DIR/check_main.vtra"
    build_unit "$T_DIR/check.vtra" "$T_DIR/check_main.vtra" || { t_fail build "cannot assemble the check-only compiler"; t_summary; exit 1; }
    "$PRIMITIVE" "$T_DIR/check.vtra" -o "$T_DIR/check" --arena-mb 48 > "$T_DIR/build.out" 2>&1 || { t_fail build "the primitive compiler rejected the check-only compiler: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/check
    [ -z "${CANDIDATE_OUT:-}" ] || cp "$CANDIDATE" "$CANDIDATE_OUT"
fi
[ -x "$CANDIDATE" ] || { echo "FAIL frontend: no executable candidate: $CANDIDATE"; exit 99; }

# ---- comparison of one program ------------------------------------------------------------------------------------------------
# stderr of a rejected program is one line  [ERR_BOOT_nnn] <message> (<name>:<line>)
diag_tag()  { sed -n '1s/^\[\(ERR_BOOT_[0-9]*\)\] .*$/\1/p' "$1"; }
diag_at()   { sed -n '1s/^.* (\([^ ()]*:[0-9]*\))$/\1/p' "$1"; }

# run_one NAME DIR FILE FLAGS... : reference (normal compile to a scratch file) against candidate (--no-emit)
run_one() {
    ro_name=$1; ro_dir=$2; ro_file=$3; shift 3
    rm -f "$T_DIR/ref.bin" "$T_DIR/cand.bin"
    ( cd "$ro_dir" && env -i timeout 30 "$REFERENCE" "$ro_file" -o "$T_DIR/ref.bin" "$@" ) > "$T_DIR/ref.out" 2> "$T_DIR/ref.err" </dev/null
    ro_rrc=$?
    ( cd "$ro_dir" && env -i timeout 30 "$CANDIDATE" "$ro_file" --no-emit "$@" ) > "$T_DIR/cand.out" 2> "$T_DIR/cand.err" </dev/null
    ro_crc=$?
    if [ "$ro_crc" != "$ro_rrc" ]; then
        t_fail "$ro_name" "exit status candidate $ro_crc, reference $ro_rrc (candidate stderr: $(head -c 200 "$T_DIR/cand.err" | tr '\n' '|'); reference: $(head -c 200 "$T_DIR/ref.err" | tr '\n' '|'))"; return
    fi
    if [ -s "$T_DIR/cand.out" ]; then t_fail "$ro_name" "candidate wrote to stdout"; return; fi
    case $ro_rrc in
        0)
            if [ -s "$T_DIR/cand.err" ]; then t_fail "$ro_name" "candidate wrote to stderr for an accepted program: $(head -c 200 "$T_DIR/cand.err" | tr '\n' '|')"; return; fi ;;
        1)
            if [ "$(wc -l < "$T_DIR/cand.err")" != 1 ]; then t_fail "$ro_name" "candidate stderr is not one line: $(head -c 200 "$T_DIR/cand.err" | tr '\n' '|')"; return; fi
            ro_tag=$(diag_tag "$T_DIR/ref.err")
            if [ "$ro_tag" = ERR_BOOT_002 ]; then
                # waiver W2 of the contract: capacity messages differ in text and threshold; tag and location still agree
                if [ "$(diag_tag "$T_DIR/cand.err")" != "$ro_tag" ] || [ "$(diag_at "$T_DIR/cand.err")" != "$(diag_at "$T_DIR/ref.err")" ]; then
                    t_fail "$ro_name" "candidate '$(head -c 200 "$T_DIR/cand.err")', reference '$(head -c 200 "$T_DIR/ref.err")'"; return
                fi
            elif ! cmp -s "$T_DIR/ref.err" "$T_DIR/cand.err"; then
                t_fail "$ro_name" "candidate '$(head -c 200 "$T_DIR/cand.err")', reference '$(head -c 200 "$T_DIR/ref.err")'"; return
            fi ;;
        *)
            if ! cmp -s "$T_DIR/ref.err" "$T_DIR/cand.err"; then t_fail "$ro_name" "stderr differs for exit status $ro_rrc"; return; fi ;;
    esac
    t_pass "$ro_name"
}

# ---- the primitive corpus -----------------------------------------------------------------------------------------------------
LAYERS="codegen diag disasm end_to_end lex parse selfhost"
list_corpus() { # $1 = arith dir, prints "<dir>|<file>" lines
    for l in $LAYERS; do
        ( cd "$PRIM/$l" && for f in ./*.vtra; do [ -f "$f" ] && echo "$PRIM/$l|${f#./}"; done )
    done
    if [ -d "$1" ]; then ( cd "$1" && for f in ./*.vtra; do [ -f "$f" ] && echo "$1|${f#./}"; done ); fi
}
if [ -z "${QUICK:-}" ]; then
    ARITH_NRAND=${ARITH_NRAND:-120} sh "$PRIM/arith/gen.sh" "$T_DIR/arith" "${ARITH_SEED:-1}" "${ARITH_NRAND:-120}" > /dev/null 2>&1 || true
fi
list_corpus "$T_DIR/arith" > "$T_DIR/corpus.all"
if [ -n "${QUICK:-}" ]; then awk 'NR % 8 == 1 || /selfhost/ { print }' "$T_DIR/corpus.all" > "$T_DIR/corpus.run"; else cp "$T_DIR/corpus.all" "$T_DIR/corpus.run"; fi
while IFS='|' read -r dir file; do
    n=${file%.vtra}
    flags=
    [ -f "$dir/$n.flags" ] && flags=$(cat "$dir/$n.flags")
    case $dir in "$T_DIR"/arith) label=arith/$file ;; *) label=$(basename "$dir")/$file ;; esac
    # shellcheck disable=SC2086
    run_one "corpus/$label" "$dir" "$file" $flags
done < "$T_DIR/corpus.run"
total=$((T_PASS + T_FAIL))
if [ "$total" -lt 100 ]; then t_fail corpus "only $total files compared"; fi


# ---- fuzz differential: the generators of the primitive fuzz layer feed both compilers for the same seeds -----------------------------
# FUZZ_ITER iterations (default 300; 0 skips), FUZZ_SEED (default 1). Inputs: mutated corpus programs, generated programs, random bytes,
# token soup. A divergence is reported as FAIL frontend/fuzz/<label>; the input is kept in FUZZ_KEEP_DIR when that is set.
FZ_ITER=${FUZZ_ITER:-300}
FZ_SEED=${FUZZ_SEED:-1}
if [ "$FZ_ITER" -gt 0 ]; then
    FZ_AWKP=$PRIM/fuzz/prng.awk
    FZ_DIR=$T_DIR/fz; mkdir -p "$FZ_DIR"
    : > "$FZ_DIR/corpus.lst"
    for f in "$PRIM"/end_to_end/*.vtra "$PRIM"/diag/*.vtra; do [ "$(wc -c < "$f")" -le 20000 ] && echo "$f" >> "$FZ_DIR/corpus.lst"; done
    fz_nE=$(ls "$PRIM"/end_to_end/*.vtra | wc -l | tr -d ' ')
    fz_nC=$(wc -l < "$FZ_DIR/corpus.lst" | tr -d ' ')
    fz_mutate() { od -An -v -tu1 "$2" | awk -v SEED="$1" -f "$FZ_AWKP" -f "$PRIM/fuzz/mutate.awk" > "$FZ_DIR/esc"; printf "$(cat "$FZ_DIR/esc")" > "$3"; }
    fz_i=0
    while [ "$fz_i" -lt "$FZ_ITER" ]; do
        fz_s=$((FZ_SEED * 1000003 + fz_i))
        fz_kind=$((fz_i % 6))
        fz_src=$FZ_DIR/in.vtra
        case $fz_kind in
            0|1) if [ $fz_kind = 0 ]; then fz_idx=$(awk -v S=$fz_s -v N=$fz_nC -f "$FZ_AWKP" -f "$PRIM/fuzz/pick.awk" /dev/null)
                 else fz_idx=$(awk -v S=$fz_s -v N=$((fz_nC - fz_nE)) -f "$FZ_AWKP" -f "$PRIM/fuzz/pick.awk" /dev/null); fz_idx=$((fz_idx + fz_nE)); fi
                 fz_base=$(sed -n "$((fz_idx + 1))p" "$FZ_DIR/corpus.lst"); fz_mutate "$fz_s" "$fz_base" "$fz_src"; fz_label=mut-$FZ_SEED-$fz_i ;;
            2) awk -v SEED=$fz_s -f "$FZ_AWKP" -f "$PRIM/fuzz/gen_prog.awk" /dev/null > "$fz_src"; fz_label=gen-$FZ_SEED-$fz_i ;;
            3) awk -v SEED=$fz_s -f "$FZ_AWKP" -f "$PRIM/fuzz/gen_bytes.awk" /dev/null > "$FZ_DIR/esc"; printf "$(cat "$FZ_DIR/esc")" > "$fz_src"; fz_label=bytes-$FZ_SEED-$fz_i ;;
            4) awk -v SEED=$fz_s -f "$FZ_AWKP" -f "$PRIM/fuzz/gen_soup.awk" /dev/null > "$fz_src"; fz_label=soup-$FZ_SEED-$fz_i ;;
            5) awk -v SEED=$fz_s -f "$FZ_AWKP" -f "$PRIM/fuzz/gen_prog.awk" /dev/null > "$FZ_DIR/g5.vtra"; fz_mutate "$fz_s" "$FZ_DIR/g5.vtra" "$fz_src"; fz_label=genmut-$FZ_SEED-$fz_i ;;
        esac
        fz_fail=$T_FAIL
        run_one "fuzz/$fz_label" "$FZ_DIR" in.vtra
        if [ "$T_FAIL" != "$fz_fail" ] && [ -n "${FUZZ_KEEP_DIR:-}" ]; then mkdir -p "$FUZZ_KEEP_DIR" && cp "$fz_src" "$FUZZ_KEEP_DIR/$fz_label.vtra"; fi
        fz_i=$((fz_i + 1))
    done
fi

# ---- the layer's own cases: cases/NAME.vtra with the expected outcome in cases/NAME.expect -----------------------------------------
# NAME.expect holds  ok  or the exact diagnostic line the PRIMITIVE compiler prints for NAME.vtra. Both compilers must produce it
# (the reference is checked too, so a golden cannot drift from the oracle). NAME.flags holds extra options.
CASES=${FRONTEND_CASES:-$HERE/cases}
UNITS=${FRONTEND_UNITS:-$HERE/units}
for f in "$CASES"/*.vtra; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .vtra)
    flags=
    [ -f "$CASES/$n.flags" ] && flags=$(cat "$CASES/$n.flags")
    want=$(head -n 1 "$CASES/$n.expect")
    # shellcheck disable=SC2086
    ( cd "$CASES" && env -i timeout 30 "$REFERENCE" "$n.vtra" -o "$T_DIR/ref.bin" $flags ) > /dev/null 2> "$T_DIR/ref.err" < /dev/null; rrc=$?
    # shellcheck disable=SC2086
    ( cd "$CASES" && env -i timeout 30 "$CANDIDATE" "$n.vtra" --no-emit $flags ) > "$T_DIR/cand.out" 2> "$T_DIR/cand.err" < /dev/null; crc=$?
    if [ "$want" = ok ]; then got_ref=ok; [ "$rrc" = 0 ] || got_ref=$(head -n 1 "$T_DIR/ref.err")
        got=ok; [ "$crc" = 0 ] && [ ! -s "$T_DIR/cand.err" ] || got=$(head -n 1 "$T_DIR/cand.err"); [ "$got" = ok ] || [ -n "$got" ] || got="exit $crc"
    else got_ref=$(head -n 1 "$T_DIR/ref.err"); got=$(head -n 1 "$T_DIR/cand.err"); [ "$crc" = 1 ] || got="exit $crc: $got"
    fi
    if [ "$got_ref" != "$want" ]; then t_fail "cases/$n" "the primitive compiler gives '$got_ref', the golden says '$want'"
    elif [ "$got" != "$want" ]; then t_fail "cases/$n" "candidate '$got', want '$want'"
    elif [ -s "$T_DIR/cand.out" ]; then t_fail "cases/$n" "candidate wrote to stdout"
    else t_pass "cases/$n"; fi
done

# ---- unit tests of the front end's own functions: units/NAME.vtra (a test main), expected stdout in units/NAME.out -------------------
# The unit is the parts of the list plus the test main (functions named t_*); it is compiled by the primitive compiler and run.
for f in "$UNITS"/*.vtra; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .vtra)
    if ! build_unit "$T_DIR/u_$n.vtra" "$f"; then t_fail "units/$n" "cannot assemble"; continue; fi
    if ! "$PRIMITIVE" "$T_DIR/u_$n.vtra" -o "$T_DIR/u_$n" --arena-mb 48 > "$T_DIR/u.build" 2>&1; then t_fail "units/$n" "the primitive compiler rejected the unit: $(head -c 300 "$T_DIR/u.build")"; continue; fi
    ( cd "$T_DIR" && env -i timeout 60 "./u_$n" ) > "$T_DIR/u.out" 2> "$T_DIR/u.err" < /dev/null
    if cmp -s "$T_DIR/u.out" "$UNITS/$n.out"; then t_pass "units/$n"; else t_fail "units/$n" "output differs: $(diff "$T_DIR/u.out" "$UNITS/$n.out" | head -n 4 | tr '\n' '|')"; fi
done

t_summary
