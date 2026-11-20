#!/bin/sh
# build_drv.sh [outdir] : assemble + link the private driver drv.asm (symbols.inc + emitter.inc + stub fatal path,
# selftest enabled) and print the binary path.  Env PRIMITIVE_SRC overrides the primitive src directory.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
SRC=${PRIMITIVE_SRC:-$ROOT/platform/vdk/seed/src}
OUT=${1:-${TMPDIR:-/tmp}}
mkdir -p "$OUT"
# the real src dir is also on the include path: emitter.inc includes ../../../tests/platform/vdk/seed/bytes/expect.inc relative to it
as --64 -defsym DEBUG=1 -defsym SELFTEST=1 -I "$SRC" -I "$ROOT/platform/vdk/seed/src" \
   -I "$HERE" -I "$ROOT/tests/platform/vdk/seed/bytes" -o "$OUT/emit_drv.o" "$HERE/drv.asm"
ld -static -nostdlib -z noexecstack -z norelro --build-id=none -e _start -o "$OUT/emit_drv" "$OUT/emit_drv.o"
echo "$OUT/emit_drv"
