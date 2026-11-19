#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one smoke unit of engines/tensor (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in the std suites.
# Level six roots are built with the level passed by option (imported units keep their pragmas), as in tests/stdlib/ml_dl/build_unit.sh.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=${1%.vtra}.lvroot.vtra
trap 'rm -f "$T"' EXIT
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$1" | head -n 1)
ROOTS="--root et=$VETRA/engines/tensor/src --root sm=$VETRA/std/ml_dl/src --root sc=$VETRA/std/core/src --root bt=$VETRA/bootstrap/lib --root tk=$VETRA/tests/stdlib/support_text"
if [ "${LV:-1}" -le 5 ]; then exec sh "$HERE/../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" $ROOTS; fi
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
"$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-48}" $ROOTS --lang "$LV"
