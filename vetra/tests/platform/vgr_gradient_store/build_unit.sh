#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the gradient store (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in the storage container suite.
# The root pragma is blanked in a scratch copy, the level is passed by option, and the token @FIXTURES@ becomes the absolute folder of the fixture sources.
# Roots: sc stdlib sg bt tk vvm cr vr ps.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=${1%.vtra}.lvroot.vtra
trap 'rm -f "$T"' EXIT
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$1" | head -n 1)
sed -e '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' -e "s|@FIXTURES@|$HERE/fixtures|g" "$1" > "$T" || exit 2
"$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sc="$VETRA/std/core" --root stdlib="$VETRA/std/core" --root sg="$VETRA/std/graphs" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text" --root vvm="$VETRA/platform/vvm" --root cr="$VETRA/std/crypto" --root vr="$VETRA/platform/vre" --root ps="$VETRA/platform" --lang "${LV:-8}"
