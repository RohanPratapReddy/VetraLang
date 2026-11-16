#!/bin/sh
# build_unit.sh UNIT EXE : compiles one smoke unit of engines/advmath with the bootstrap compiler at language level 1; roots am (engines/advmath), sm (std/math/src), sc and stdlib (std/core/src), tk, sup, bt.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
CORE=${VT_CORE_ROOT:-$VETRA/std/core/src}
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$1" | head -n 1)
if [ "${LV:-1}" = 6 ]; then   # float units: level six with the float and package features, without the level four features
    T=${1%.vtra}.floatroot.vtra
    trap 'rm -f "$T"' EXIT
    sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
    exec "$BTC" "$T" -o "$2" --root am="$VETRA/engines/advmath" --root sm="$VETRA/std/math/src" --root sc="$CORE" --root stdlib="$CORE" --root tk="$VETRA/tests/stdlib/support_text" --root sup="$SR" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-56}" --lang 6 --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03
fi
exec env BOOT_COMPILER="$BTC" sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --root am="$VETRA/engines/advmath" --root sm="$VETRA/std/math/src" --root sc="$CORE" --root stdlib="$CORE" --root tk="$VETRA/tests/stdlib/support_text" --root sup="$SR" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-56}"
