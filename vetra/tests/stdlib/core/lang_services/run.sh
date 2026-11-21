#!/bin/sh
# run.sh [case ...] : small smoke gate of native_ffi, windows_services, lang_services and import_system (path A).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
