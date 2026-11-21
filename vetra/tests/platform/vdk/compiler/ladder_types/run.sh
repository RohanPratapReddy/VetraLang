#!/bin/sh
# tests/platform/vdk/compiler/ladder_types/run.sh : unit tests of the parts sized_integers and constants_evaluator (language level 1a) with
# test mains assembled by mkunit.sh (a subset of the parts plus the main) and expectations from the awk model of the corpus generators.
# Format and oracles: docs/.vetra/tests/platform/vdk/compiler/ladder_types/FORMAT.md. Output: one "FAIL ladder_types/<name>: <detail>" line per failed check; last line the counts.
# Environment: PRIMITIVE (release primitive compiler, built when unset), TMPDIR, PARTS_DIR (part directory under test).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
t_init ladder_types
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
ARITH=$ROOT/tests/platform/vdk/seed/arith/u_sixty_four.awk
GEN=$HERE/../ladder_levels/gen
MODEL=$GEN/model.awk
t_primitive || { echo "FAIL ladder_types/primitive: the primitive compiler is not available"; exit 1; }
B=$T_DIR/bin; D=$T_DIR/data; W=$T_DIR/work
mkdir -p "$B" "$D" "$W"

# unit NAME PARTS MAIN : assemble the parts (and their requirements) with mkunit.sh and compile with the primitive compiler
unit() {
    _n=$1; _p=$2; shift 2
    if ! PARTS_DIR=$PARTS sh "$HERE/../core/mkunit.sh" -q -o "$B/$_n.vtra" -p "$_p" "$@" 2>"$B/$_n.log"; then
        t_fail "build.$_n" "mkunit failed: $(head -c 300 "$B/$_n.log" | tr '\n' '|')"; return 1
    fi
    if ! "$PRIMITIVE" "$B/$_n.vtra" -o "$B/$_n" --arena-mb 48 2>>"$B/$_n.log"; then
        t_fail "build.$_n" "primitive compiler failed: $(head -c 300 "$B/$_n.log" | tr '\n' '|')"; return 1
    fi
    t_pass "build.$_n"
}
# lines NAME GOT WANT : one check per expected line
lines() {
    _r=$(awk -v name="$1" 'FNR == NR { want[FNR] = $0; nw = FNR; next } { got[FNR] = $0; ng = FNR }
        END { n = (nw > ng) ? nw : ng; p = 0; f = 0
              for (i = 1; i <= n; i++) {
                  if (i <= nw && i <= ng && want[i] == got[i]) p++
                  else { f++; if (f <= 3) printf "D\t%d\t%s\t%s\n", i, (i <= ng ? got[i] : "<missing>"), (i <= nw ? want[i] : "<missing>") }
              }
              printf "T\t%d\t%d\n", p, f }' "$3" "$2")
    echo "$_r" | while IFS='	' read -r k a b c; do
        case $k in D) echo "FAIL ladder_types/$1: line $a: got '$b' want '$c'" ;; esac
    done
    _p=$(echo "$_r" | awk -F'\t' '$1 == "T" { print $2 }'); _f=$(echo "$_r" | awk -F'\t' '$1 == "T" { print $3 }')
    T_PASS=$((T_PASS + _p)); T_FAIL=$((T_FAIL + _f))
}

# ---- sized_integers: widths, fit, extension, operators, conversion and cast rules, unary kinds, suffix types ------------------------
if unit sized_probe sized_integers,units_loader "$HERE/probes/sized_probe.vtra"; then
    awk -f "$ARITH" -f "$MODEL" -f "$HERE/oracle/sized_unit.awk" -v IN="$D/sized.in" -v WANT="$D/sized.want" -v CONSTS="$PARTS/constants.tbl" /dev/null
    timeout 120 "$B/sized_probe" "$D/sized.in" > "$W/sized.got" 2> "$W/sized.err" || t_fail sized_probe "probe exited $?"
    lines sized "$W/sized.got" "$D/sized.want"
fi

# ---- constants_evaluator and the pre-scan: random constant expressions against the awk model, blocks used before their declaration ----
if unit const_probe prescan,constants_evaluator,memory_types,sized_integers,units_loader,aggregate_types,aggregate_conversions,sum_types,sum_conversions,overload_sets "$HERE/../aggregate_types/probes/forward_stubs.vtra" "$HERE/probes/const_probe.vtra"; then
    for seed in 1 2 3 4 5 6 7 8; do
        awk -f "$ARITH" -f "$MODEL" -f "$GEN/exprgen.awk" -f "$HERE/oracle/const_unit.awk" -v SRC="$D/const$seed.src" -v WANT="$D/const$seed.want" -v CONSTS="$PARTS/constants.tbl" -v SEED=$seed -v GROUPS=60 /dev/null
        timeout 60 "$B/const_probe" "$D/const$seed.src" > "$W/const$seed.got" 2> "$W/const$seed.err" || t_fail "const_random_$seed" "probe exited $?: $(head -c 200 "$W/const$seed.err")"
        lines "const_random_$seed" "$W/const$seed.got" "$D/const$seed.want"
    done
    # hand cases: NAME.src, NAME.want (stdout), NAME.err (the diagnostic line, absent when the probe must succeed)
    for src in "$HERE"/cases/*.src; do
        [ -f "$src" ] || continue
        nm=$(basename "$src" .src); base=${src%.src}
        ( cd "$HERE/cases" && timeout 20 "$B/const_probe" "$nm.src" $(cat "$base.flags" 2>/dev/null) > "$W/$nm.got" 2> "$W/$nm.err" ); rc=$?
        if [ -f "$base.err" ]; then
            [ "$rc" = 1 ] || { t_fail "case_$nm" "exit $rc, want 1"; continue; }
            cmp -s "$W/$nm.err" "$base.err" || { t_fail "case_$nm" "diagnostic $(head -c 200 "$W/$nm.err"), want $(head -c 200 "$base.err")"; continue; }
        else
            [ "$rc" = 0 ] || { t_fail "case_$nm" "exit $rc: $(head -c 200 "$W/$nm.err")"; continue; }
        fi
        if [ -f "$base.want" ]; then cmp -s "$W/$nm.got" "$base.want" || { t_fail "case_$nm" "output differs: $(head -c 300 "$W/$nm.got" | tr "\n" "|")"; continue; }; fi
        t_pass "case_$nm"
    done
fi

# ---- generated corpora: constants (400 random constant expressions) and sized (about 40,000 operator checks), run through the corpus runner ----
# The candidate compiler is built from the parts (the committed unit may be older than the parts under test) unless CANDIDATE names one.
if [ -z "${LADDER_TYPES_NO_GENERATED:-}" ]; then
    if [ -z "${CANDIDATE:-}" ]; then
        if sh "$ROOT/platform/vdk/tools/amalgam.sh" --dir "$PARTS" --out "$B/candidate.vtra" --arena-mb 48 --entry dr_run > "$B/candidate.log" 2>&1 \
            && "$PRIMITIVE" "$B/candidate.vtra" -o "$B/candidate" --arena-mb 48 >> "$B/candidate.log" 2>&1; then
            CANDIDATE=$B/candidate
        else
            t_fail build.candidate "cannot build the compiler from the parts: $(tail -c 300 "$B/candidate.log" | tr '\n' '|')"
        fi
    fi
    if [ -n "${CANDIDATE:-}" ]; then
        mkdir -p "$D/cases/constants" "$D/cases/sized"
        sh "$GEN/constants.sh" "$D/cases/constants" || t_fail gen.constants "generator failed"
        sh "$GEN/sized.sh" "$D/cases/sized" 2> "$W/gen_sized.log" || t_fail gen.sized "generator failed"
        for cat in constants sized; do
            out=$( CASES="$D/cases" CANDIDATE="$CANDIDATE" PRIMITIVE="$PRIMITIVE" sh "$HERE/../ladder_levels/run.sh" "$cat" 2>&1 )
            echo "$out" | sed -n 's/^FAIL ladder_levels\//FAIL ladder_types\/generated_/p'
            n=$(echo "$out" | sed -n 's/^ladder_levels: \([0-9]*\) passed, \([0-9]*\) failed.*/\1 \2/p')
            T_PASS=$((T_PASS + ${n% *})); T_FAIL=$((T_FAIL + ${n#* }))
        done
    fi
fi

t_summary
