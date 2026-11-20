#!/bin/sh
# Build the primitive compiler. Usage: build.sh [release|debug|selftest|enctest] [outdir]
# Needs only GNU binutils (as, ld). Output: <outdir>/primitive_x86_64[-debug|-selftest]
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
VARIANT=${1:-release}
OUT=${2:-$HERE/build}
mkdir -p "$OUT"
case "$VARIANT" in
  release)  DEFS="-defsym LINUX=1 -defsym RELEASE=1"; NAME=primitive_x86_64 ;;
  debug)    DEFS="-defsym LINUX=1 -defsym DEBUG=1";   NAME=primitive_x86_64-debug ;;
  selftest) DEFS="-defsym LINUX=1 -defsym SELFTEST=1 -defsym DEBUG=1"; NAME=primitive_x86_64-selftest ;;
  enctest)  DEFS="-defsym LINUX=1 -defsym DEBUG=1 -defsym ENCTEST=1"; NAME=primitive_x86_64-enctest ;;
  *) echo "usage: build.sh [release|debug|selftest|enctest] [outdir]" >&2; exit 2 ;;
esac
as --64 $DEFS -I "$HERE/src" -o "$OUT/$NAME.o" "$HERE/primitive_x86_64.asm"
ld -static -nostdlib -z noexecstack -z norelro --build-id=none -e _start -o "$OUT/$NAME" "$OUT/$NAME.o"
echo "$OUT/$NAME"
