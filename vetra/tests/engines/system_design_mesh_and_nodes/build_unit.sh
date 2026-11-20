#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the system_design_mesh_and_nodes smoke (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in support_text/build_unit.sh.
# The root pragma is blanked in a scratch copy and the level is passed by option (level nine keeps floats, generics, traits, closures on); imported units keep their pragmas.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=${1%.vtra}.lvroot.vtra
trap 'rm -f "$T"' EXIT
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$1" | head -n 1)
if [ "${LV:-1}" -le 5 ]; then exec sh "$HERE/../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core" --root en="$VETRA/engines" --root vk="$VETRA/platform/vdk" --root vm="$VETRA/platform/vvm" --root sd="$VETRA/std/loom" --root sl="$VETRA/std/loom" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text"; fi
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
"$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core" --root en="$VETRA/engines" --root vk="$VETRA/platform/vdk" --root vm="$VETRA/platform/vvm" --root sd="$VETRA/std/loom" --root sl="$VETRA/std/loom" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text" --lang "$LV"
