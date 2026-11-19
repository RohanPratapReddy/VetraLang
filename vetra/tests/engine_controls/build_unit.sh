#!/bin/sh
# build_unit.sh UNIT EXE : execution path A of the engine_controls suite. Compiles UNIT with the bootstrap compiler at language level 1 with the roots
# ec (engine_controls/src), tk (the test kit of tests/stdlib/support_text) and bt (the seed libraries). Environment: VT_ARENA_MB (default 56), VETRA_BTC.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$(dirname "$0")/../tools/boot_vpi.sh" "$1" -o "$2" --root ec="${VT_EC_ROOT:-$VETRA/engine_controls/src}" --root tk="$VETRA/tests/stdlib/support_text" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-56}"
