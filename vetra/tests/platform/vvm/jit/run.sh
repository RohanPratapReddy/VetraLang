#!/bin/sh
# run.sh : the tests of platform/vvm/jit (tiers, dispatch table, deopt, queue, cache, W^X, OSR, determinism; known values from closed forms), then the
# interpreter cases (interp/*.vasm run by vmtool with and without --jit; the outputs must be equal) when RUN_INTERP=1 or a vmtool is given in VMTOOL.
HERE=$(cd "$(dirname "$0")" && pwd)
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
sh "$HERE/../../../tools/vtest.sh" "$HERE" "$@"
rc=$?
if [ "${RUN_INTERP:-0}" = 1 ] || [ -n "${VMTOOL:-}" ]; then sh "$HERE/interp_cases.sh" || rc=1; fi
exit $rc
