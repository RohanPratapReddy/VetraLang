#!/bin/sh
# Generates tests/platform/vdk/seed/encoder/classes.table (class name, '|', expected bytes) from encoder_classes.table.
# The expected bytes come from GNU as + objdump (private oracle) assembling the Intel text of every class.
# Usage: sh gen_encoder_classes.sh [outfile]       Needs: as, objdump, awk.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../../tests/platform/vdk/seed/encoder/classes.table}
T=$(mktemp -d "${TMPDIR:-/tmp}/encoder_classes.XXXXXX")
trap 'rm -rf "$T"' EXIT
awk -v mode=classtext -v classfile="$HERE/encoder_classes.table" -f "$HERE/encoder_forms.awk" "$HERE"/encoder_forms_*.table > "$T/c.s"
{ echo ".intel_syntax noprefix"; echo ".text"; cat "$T/c.s"; } > "$T/all.s"
as --64 -o "$T/all.o" "$T/all.s"
objdump -d -M intel --insn-width=16 "$T/all.o" | awk -F'\t' '/^ +[0-9a-f]+:\t/ { gsub(/ /, "", $2); print $2 }' > "$T/hex"
grep -v -e '^;' -e '^[ 	]*$' "$HERE/encoder_classes.table" | awk '{ print $1 }' > "$T/names"
[ "$(wc -l < "$T/names")" = "$(wc -l < "$T/hex")" ] || { echo "gen_encoder_classes: count mismatch" >&2; exit 1; }
paste -d'|' "$T/names" "$T/hex" > "$OUT"
