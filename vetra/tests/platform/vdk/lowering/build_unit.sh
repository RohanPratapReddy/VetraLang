#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one unit of this folder against the lowering module (root vdk).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$VETRA/tests/tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-64}" --root vdk="$VETRA/platform/vdk"
