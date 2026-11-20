#!/bin/sh
# build_unit.sh UNIT EXE : compile one smoke unit of engines/testing_bench at language level 9 (the float part needs level 6) with the roots en (the engine), tk (test kit), bt (seed libraries), ec (engine_controls).
# The root pragma is blanked in a scratch copy so the compiler level comes from the command line.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
T=${1%.vtra}.pkroot.vtra
trap 'rm -f "$T"' EXIT
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
"$BTC" "$T" -o "$2" --root en="$VETRA/engines" --root vk="$VETRA/platform/vdk" --root vm="$VETRA/platform/vvm" --root ec="$VETRA/engine_controls" --root tk="$VETRA/tests/stdlib/support_text" --root bt="$VETRA/platform/vdk/lib" --arena-mb "${VT_ARENA_MB:-56}" --lang 9
