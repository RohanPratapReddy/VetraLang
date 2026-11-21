#!/bin/sh
# tests/platform/vdk/compiler/sum_types/run.sh : unit tests of the parts sum_types and sum_conversions (language level 2) and of their hooks in the type table,
# the conversions, the pre-scan, the aggregate types and the constants evaluator, with a test main assembled by mkunit.sh (a subset of the parts plus forward
# stubs plus the main). Format and oracles: docs/.vetra/tests/platform/vdk/compiler/sum_types/FORMAT.md. Output: one "FAIL sum_types/<name>: <detail>" line per failed check; last line the counts.
# Environment: PRIMITIVE (release primitive compiler, built when unset), TMPDIR, PARTS_DIR (part directory under test), CASES_DIR (hand cases directory),
# SUM_TYPES_NO_GENERATED=1 (skip the generated cases), SUM_TYPES_COUNT (random variant tables, default 60), SUM_TYPES_STEP (stride of the type pair grid, default 1).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
t_init sum_types
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
t_primitive || { echo "FAIL sum_types/primitive: the primitive compiler is not available"; exit 1; }
B=$T_DIR/bin; W=$T_DIR/work
mkdir -p "$B" "$W"

if ! PARTS_DIR=$PARTS sh "$HERE/../core/mkunit.sh" -q -o "$B/probe.vtra" -p sum_types,sum_conversions,overload_sets,aggregate_types,aggregate_conversions,memory_conversions,prescan,constants_evaluator,units_loader "$HERE/probes/forward_stubs.vtra" "$HERE/probes/sum_probe.vtra" 2>"$B/probe.log"; then
    t_fail build.probe "mkunit failed: $(head -c 300 "$B/probe.log" | tr '\n' '|')"; t_summary; exit 1
fi
if ! "$PRIMITIVE" "$B/probe.vtra" -o "$B/probe" --arena-mb 48 2>>"$B/probe.log"; then
    t_fail build.probe "primitive compiler failed: $(head -c 300 "$B/probe.log" | tr '\n' '|')"; t_summary; exit 1
fi
t_pass build.probe

# hand cases and generated cases: NAME.src, NAME.want (stdout) or NAME.err (the diagnostic line, the probe must exit 1), NAME.flags (the second argument of
# the probe: a decimal feature mask, L1 or L0; absent: level 2 with every feature)
run_dir() {
    for src in "$1"/*.src; do
        [ -f "$src" ] || continue
        nm=$(basename "$src" .src); base=${src%.src}
        ( cd "$1" && timeout 60 "$B/probe" "$nm.src" $(cat "$base.flags" 2>/dev/null) > "$W/$nm.got" 2> "$W/$nm.err" ); rc=$?
        if [ -f "$base.err" ]; then
            [ "$rc" = 1 ] || { t_fail "case_$nm" "exit $rc, want 1"; continue; }
            cmp -s "$W/$nm.err" "$base.err" || { t_fail "case_$nm" "diagnostic $(head -c 200 "$W/$nm.err"), want $(head -c 200 "$base.err")"; continue; }
        else
            [ "$rc" = 0 ] || { t_fail "case_$nm" "exit $rc: $(head -c 200 "$W/$nm.err")"; continue; }
            cmp -s "$W/$nm.got" "$base.want" || { t_fail "case_$nm" "output differs: got $(head -c 300 "$W/$nm.got" | tr '\n' '|') want $(head -c 300 "$base.want" | tr '\n' '|')"; continue; }
        fi
        t_pass "case_$nm"
    done
}
run_dir "${CASES_DIR:-$HERE/cases}"

# generated cases against the awk model
G=$T_DIR/generated
mkdir -p "$G"
if [ -n "${SUM_TYPES_NO_GENERATED:-}" ]; then
    :
elif awk -f "$HERE/oracle/sum_model.awk" -v OUT="$G" -v SEED=1 -v COUNT="${SUM_TYPES_COUNT:-60}" -v STEP="${SUM_TYPES_STEP:-1}" /dev/null; then
    run_dir "$G"
else
    t_fail gen.model "the generator failed"
fi

t_summary
