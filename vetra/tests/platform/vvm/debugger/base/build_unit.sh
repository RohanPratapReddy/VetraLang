#!/bin/sh
# build_unit.sh UNIT EXE : compile one smoke unit of platform/vvm/debugger at language level 1 with the roots en (the engine), tk (test kit), bt (seed libraries), ec (engine_controls).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
SR=$VETRA/tests/stdlib/support/runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../../../tools/boot_vpi.sh" "$1" -o "$2" --root en="$VETRA/engines" --root vk="$VETRA/platform/vdk" --root vm="$VETRA/platform/vvm" --root ec="$VETRA/engine_controls" --root tk="$VETRA/tests/stdlib/support/text" --root bt="$VETRA/platform/vdk/lib" --root stdlib="$VETRA/std/core" --root sc="$VETRA/std/core" --arena-mb "${VT_ARENA_MB:-56}"
