#!/bin/sh
# A unit with the pragma `$lang: 6;` is compiled at level six with the float features (science_float).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$1" | head -n 1)
if [ "${LV:-1}" = 6 ]; then
    T=${1%.vtra}.floatroot.vtra
    trap 'rm -f "$T"' EXIT
    sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
    exec "$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-48}" --root stdlib="$VETRA/std/core/src" --root sc="$VETRA/std/core/src" --root sm="$VETRA/std/science/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" --lang 6 --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03
fi
exec sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core/src" --root sm="$VETRA/std/science/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text"
