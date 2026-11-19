#!/bin/sh
# build_cli.sh : compile the `vetra` executable with the bootstrap compiler. Usage: sh build_cli.sh OUTPUT   Environment: BOOT_COMPILER (required), ARENA_MB (default 64).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
[ "$#" -eq 1 ] || { echo "usage: build_cli.sh OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_cli.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$(dirname "$0")/../tools/boot_vpi.sh" "$VETRA/cli/src/cli_main.vtra" -o "$1" --arena-mb "${ARENA_MB:-64}" --root bt="$VETRA/bootstrap/lib" --root stdlib="$VETRA/std/core/src" --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src"
