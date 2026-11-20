#!/bin/sh
# build_unit.sh UNIT EXE : compile one smoke unit of engines/security at language level 1 with the roots en (the engine), tk (test kit), bt (seed libraries), ec (engine_controls).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../tools/boot_vpi.sh" "$1" -o "$2" --root en="$VETRA/engines" --root vk="$VETRA/platform/vdk" --root vm="$VETRA/platform/vvm" --root ec="$VETRA/engine_controls" --root tk="$VETRA/tests/stdlib/support_text" --root bt="$VETRA/platform/vdk/lib" --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03,F7.01,F7.02,F7.03,F8.01,F8.02,F8.03,F9.01,F9.02 --arena-mb "${VT_ARENA_MB:-56}"
