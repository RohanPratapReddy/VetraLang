#!/bin/sh
# run.sh [case ...] : the gate of std/core/string/methods.vtra (known answer cases on path A; path B is SKIP(path-b)).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
