#!/bin/sh
# run_suite.sh SUITE [--both] [case ...] : run a stdlib suite with the shared harness (tests/tools/vtest.sh).
# Path A (bootstrap compiler build) always runs; --both adds path B (interpreter) for suites made of level-0 twin programs.
HERE=$(cd "$(dirname "$0")" && pwd)
TOOLS=$(cd "$HERE/../../../tools" && pwd)
SUITE=$1; shift
BOTH=
[ "${1:-}" = "--both" ] && { BOTH=1; shift; }
VTEST_PATH_A="sh $HERE/build_unit.sh"
export VTEST_PATH_A
if [ -n "$BOTH" ]; then VTEST_PATH_B="sh $HERE/interp_unit.sh"; else VTEST_PATH_B=; fi
export VTEST_PATH_B
exec sh "$TOOLS/vtest.sh" "$SUITE" "$@"
