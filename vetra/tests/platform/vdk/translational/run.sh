#!/bin/sh
# run.sh : smoke gate of platform/vdk/translational (every unit with an expect file; rigorous tests are listed in the GAPS.md of the engine).
HERE=$(cd "$(dirname "$0")" && pwd)
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
export VTEST_NESTED=1
exec sh "$HERE/../../../tools/vtest.sh" "$HERE" "$@"
