#!/bin/sh
# tests/platform/vdk/compiler/aggregate/types/run.sh : unit tests of the parts aggregate_types and aggregate_conversions (language level 1c) and of their
# hooks in the type parser, the pre-scan, the constants evaluator and the type table, with a test main assembled by mkunit.sh (a subset of the parts
# plus forward stubs plus the main). Format and oracles: docs/.vetra/tests/platform/vdk/compiler/aggregate/types/FORMAT.md. Output: one "FAIL aggregate_types/<name>: <detail>" line per failed check; last
# line the counts.
# Environment: PRIMITIVE (release primitive compiler, built when unset), TMPDIR, PARTS_DIR (part directory under test), CASES_DIR (hand cases
# directory), AGGREGATE_TYPES_NO_GENERATED=1 (skip the generated cases), AGGREGATE_TYPES_COUNT (random struct tables, default 40).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../../tools/lib.sh"
t_init aggregate_types
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
t_primitive || { echo "FAIL aggregate_types/primitive: the primitive compiler is not available"; exit 1; }
B=$T_DIR/bin; W=$T_DIR/work
mkdir -p "$B" "$W"

if ! PARTS_DIR=$PARTS sh "$HERE/../../core/mkunit.sh" -q -o "$B/probe.vtra" -p aggregate_types,aggregate_conversions,memory_conversions,prescan,constants_evaluator,units_loader,sum_types,sum_conversions,overload_sets "$HERE/probes/forward_stubs.vtra" "$HERE/probes/aggregate_probe.vtra" 2>"$B/probe.log"; then
    t_fail build.probe "mkunit failed: $(head -c 300 "$B/probe.log" | tr '\n' '|')"; t_summary; exit 1
fi
if ! "$PRIMITIVE" "$B/probe.vtra" -o "$B/probe" --arena-mb 48 2>>"$B/probe.log"; then
    t_fail build.probe "primitive compiler failed: $(head -c 300 "$B/probe.log" | tr '\n' '|')"; t_summary; exit 1
fi
t_pass build.probe

# hand cases and generated cases: NAME.src, NAME.want (stdout) or NAME.err (the diagnostic line, the probe must exit 1), NAME.flags (the second
# argument of the probe: a decimal feature mask or L0)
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
if [ -n "${AGGREGATE_TYPES_NO_GENERATED:-}" ]; then
    :
elif awk -f "$HERE/oracle/aggregate_model.awk" -v OUT="$G" -v SEED=1 -v COUNT="${AGGREGATE_TYPES_COUNT:-40}" /dev/null; then
    run_dir "$G"
else
    t_fail gen.model "the generator failed"
fi

t_summary
