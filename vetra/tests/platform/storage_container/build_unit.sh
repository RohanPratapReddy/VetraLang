#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the storage container adapters (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in the graphs suite.
# The root pragma is blanked in a scratch copy and the level is passed by option; imported units keep their pragmas. Roots: sc sg bt tk vvm cr vr ps fx.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=${1%.vtra}.lvroot.vtra
trap 'rm -f "$T"' EXIT
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$1" | head -n 1)
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
"$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sc="$VETRA/std/core" --root sg="$VETRA/std/graphs" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" --root vvm="$VETRA/platform/vvm" --root cr="$VETRA/std/crypto" --root vr="$VETRA/platform/vre" --root ps="$VETRA/platform" --root fx="$VETRA/tests/platform/vre/registry" --lang "${LV:-8}"
