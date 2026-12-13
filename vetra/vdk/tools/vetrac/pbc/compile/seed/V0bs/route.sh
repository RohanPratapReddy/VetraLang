#!/bin/sh
# route.sh <container.vbf> <assembly|c|llvm> <target> -o <program>: one route of the first bootstrap stage (see README.md). PBC names the pbc program (default: pbc on the PATH).
set -u
[ $# -ge 5 ] || { echo "usage: route.sh <container.vbf> <assembly|c|llvm> <target> -o <program>" >&2; exit 2; }
in=$1; route=$2; target=$3; [ "$4" = "-o" ] || { echo "route.sh: -o <program> expected" >&2; exit 2; }; out=$5
PBC=${PBC:-pbc}
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/v0bs.XXXXXX") || exit 2
trap 'rm -rf "${W:?}"' EXIT INT TERM
need() { command -v "$1" >/dev/null 2>&1 || { echo "route.sh: the route $route needs $1, which is not on the PATH" >&2; exit 3; }; }
case "$route" in
  assembly)
    need as; need ld
    "$PBC" emit-asm "$in" --target "$target" -o "$W/unit.s" || exit 4
    as -o "$W/unit.o" "$W/unit.s" || exit 4
    ld -o "$out" "$W/unit.o" || exit 4 ;;
  c)
    need cc
    "$PBC" emit-c "$in" -o "$W/unit.c" || exit 4
    cc -O1 -o "$out" "$W/unit.c" || exit 4 ;;
  llvm)
    echo "route.sh: the LLVM route needs the LLVM IR writer of pbc, which is not built yet (pbc/compile/language/llvm_ir)" >&2
    exit 5 ;;
  *) echo "route.sh: unknown route $route" >&2; exit 2 ;;
esac
