#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the db suite (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in support_text/build_unit.sh.
# The dataframe float column part needs language level 6, so units are built at level 9 with the root pragma blanked in a scratch copy.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=${1%.vtra}.pkroot.vtra
trap 'rm -f "$T"' EXIT
trap 'exit 130' INT TERM
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$T" || exit 2
"$BOOT_COMPILER" "$T" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core/src" --root sd="$VETRA/std/db/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" --lang 9
