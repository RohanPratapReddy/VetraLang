#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one unit of tests/cli/handlers against the cli_handlers package and the test kit.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$VETRA/tests/tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" --root cli="$VETRA/cli/src"
