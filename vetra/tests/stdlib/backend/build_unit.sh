#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the backend suite (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in support/text/build_unit.sh.
# backend_workers has a part at language level 8, so units are built at level 9 with the root pragma blanked in a scratch copy.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=${1%.vtra}.pkroot.vtra
trap 'rm -f "$T"' EXIT
trap 'exit 130' INT TERM
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
"$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core" --root stdlib="$VETRA/std/core" --root sb="$VETRA/std/backend" --root cr="$VETRA/std/crypto" --root sd="$VETRA/std/db" --root sn="$VETRA/std/net" --root sf="$VETRA/std/file" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" --lang 9
