#!/bin/sh
# build_drv.sh [outdir] : assemble + link the private driver drv.asm (08_symtab.inc + 09_emit.inc + stub fatal path,
# selftest enabled) and print the binary path.  Env STAGE0_SRC overrides the stage0 src directory.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
SRC=${STAGE0_SRC:-$ROOT/bootstrap/stage0/src}
OUT=${1:-${TMPDIR:-/tmp}}
mkdir -p "$OUT"
# the real src dir is also on the include path: 09_emit.inc includes ../../../tests/stage0/bytes/expect.inc relative to it
as --64 -defsym DEBUG=1 -defsym SELFTEST=1 -I "$SRC" -I "$ROOT/bootstrap/stage0/src" \
   -I "$HERE" -I "$ROOT/tests/stage0/bytes" -o "$OUT/emit_drv.o" "$HERE/drv.asm"
ld -static -nostdlib -z noexecstack -z norelro --build-id=none -e _start -o "$OUT/emit_drv" "$OUT/emit_drv.o"
echo "$OUT/emit_drv"
