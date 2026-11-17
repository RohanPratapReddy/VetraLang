#!/bin/sh
# run.sh : the gate of engine_controls (generated registry data in step with registry.table, then every unit with an expect file).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
fail=0
sh "$HERE/gen_registry.sh" --check || fail=1
sh "$HERE/gen_sweep.sh" --check || fail=1
sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@" || fail=1
[ "$fail" -eq 0 ] && echo "engine_controls: all passed" || echo "engine_controls: FAILURES"
exit $fail
