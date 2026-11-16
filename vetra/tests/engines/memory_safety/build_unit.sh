#!/bin/sh
# build_unit.sh UNIT EXE : compile one smoke unit of engines/memory_safety at language level 1 with the roots en (the engine), tk (test kit), bt (seed libraries), ec (engine_controls).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --root en="$VETRA/engines/memory_safety/src" --root ec="$VETRA/engine_controls/src" --root tk="$VETRA/tests/stdlib/support_text" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-56}"
