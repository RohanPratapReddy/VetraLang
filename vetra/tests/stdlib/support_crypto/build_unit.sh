#!/bin/sh
# build_unit.sh : compile one test unit with the bootstrap compiler against the std/core and std/crypto sources (path A of vtest.sh).
# Usage: sh build_unit.sh UNIT OUTPUT        Environment: BOOT_COMPILER (the bootstrap compiler executable, required), ARENA_MB (default 48).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" --root ck="$HERE" --root cr="${VT_CRYPTO_ROOT:-$VETRA/std/crypto/src}"
