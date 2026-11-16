#!/bin/sh
# build_unit.sh : compile one test unit of the runtime library suite with the bootstrap compiler (path A of vtest.sh); roots: std core, bootstrap libs, test kits, seal (rematerialize hook) and vr, the runtime library. Usage: sh build_unit.sh UNIT OUTPUT   Environment: BOOT_COMPILER (required), ARENA_MB (default 64).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sc="$VETRA/std/core/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" --root ck="$VETRA/tests/stdlib/support_crypto" --root cr="$VETRA/std/crypto/src" --root sl="$VETRA/platform/seal/src" --root vr="$VETRA/platform/vre/src"
