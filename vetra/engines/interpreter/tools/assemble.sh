#!/bin/sh
# assemble.sh : assembles a .vasm text into a .vmar container (POSIX sh + awk + sha256sum).
# Usage: sh assemble.sh input.vasm output.vmar
# ".include" lines are expanded first (expand.awk). Deterministic: the output depends only on the input text and spec/isa.tbl.
# Exit 0 on success, 1 on an assembly error (message on stderr), 2 on a usage error.
HERE=$(cd "$(dirname "$0")" && pwd)
[ "$#" -eq 2 ] || { echo "usage: assemble.sh input.vasm output.vmar" >&2; exit 2; }
IN=$1
OUT=$2
[ -f "$IN" ] || { echo "assemble.sh: cannot read $IN" >&2; exit 2; }
SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/vasm.XXXXXX") || exit 2
trap 'rm -rf "$SCRATCH"' EXIT
trap 'exit 130' INT TERM
DIR=$(cd "$(dirname "$IN")" && pwd)
LC_ALL=C awk -f "$HERE/expand.awk" -v dir="$DIR" "$IN" > "$SCRATCH/in.vasm" || exit 1
LC_ALL=C awk -f "$HERE/assemble.awk" -v isa="$HERE/../spec/isa.tbl" -v tmp="$SCRATCH/s" "$SCRATCH/in.vasm" > "$SCRATCH/out.vmar" || exit 1
cat "$SCRATCH/out.vmar" > "$OUT"
