#!/bin/sh
# Generates the encoder known-answer tables of tests/platform/vdk/seed/encoder/cases.table and decode.table from encoder_forms_*.table.
# The expected bytes come from GNU as + objdump (the private oracle): every case is assembled as one instruction in
# Intel syntax (64-bit, .code32 and .code16 sections), disassembled with --insn-width, and the bytes are paired with the
# encoder driver input of the same case.  decode.table (rows flagged D, where GNU as prefers another encoding of the same
# instruction): driver input '|' the disassembly text GNU as + objdump give for the instruction; the test disassembles the
# encoder's own bytes and compares the text.
# Usage: sh gen_encoder_cases.sh [outfile]       (default: ../../../tests/platform/vdk/seed/encoder/cases.table)
# Output lines: <driver input fields> '|' <expected hex bytes>.   Needs: as, objdump, awk.  Exit 1 on any oracle error.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../../tests/platform/vdk/seed/encoder/cases.table}
DEC=$(dirname "$OUT")/decode.table
T=$(mktemp -d "${TMPDIR:-/tmp}/encoder_cases.XXXXXX")
trap 'rm -rf "$T"' EXIT
for x in c64.s c64.inp c32.s c32.inp c16.s c16.inp dec.s dec.inp dec2.inp dec2.exp; do : > "$T/$x"; done
awk -v mode=cases -v asmout="$T/c64.s" -v inpout="$T/c64.inp" -v asmout32="$T/c32.s" -v inpout32="$T/c32.inp" \
    -v asmout16="$T/c16.s" -v inpout16="$T/c16.inp" -v decodeasm="$T/dec.s" -v decodeinp="$T/dec.inp" -v decodeinp2="$T/dec2.inp" -v decodeexp2="$T/dec2.exp" \
    -f "$HERE/encoder_forms.awk" "$HERE"/encoder_forms_*.table
{ echo ".intel_syntax noprefix"
  echo '.section .t64,"ax"'; echo ".code64"; cat "$T/c64.s"
  echo '.section .t32,"ax"'; echo ".code32"; cat "$T/c32.s"
  echo '.section .t16,"ax"'; echo ".code16"; cat "$T/c16.s"
  echo '.section .tdec,"ax"'; echo ".code64"; cat "$T/dec.s"; } > "$T/all.s"
as --64 -o "$T/all.o" "$T/all.s" 2> "$T/as.err" || { grep -v Warning "$T/as.err" | head -20 >&2; exit 1; }
dis() { objdump -d -j "$1" -M "$2" --insn-width=16 "$T/all.o" | awk -F'\t' '/^ +[0-9a-f]+:\t/ { gsub(/ /, "", $2); print $2 }'; }
dis .t64 x86-64,intel > "$T/h64"; dis .t32 i386,intel > "$T/h32"; dis .t16 i8086,intel > "$T/h16"
for m in 64 32 16; do
  a=$(wc -l < "$T/c$m.inp"); b=$(wc -l < "$T/h$m")
  [ "$a" = "$b" ] || { echo "gen_encoder_cases: mode $m: $a cases but $b disassembled instructions" >&2; exit 1; }
done
{ paste -d'|' "$T/c64.inp" "$T/h64"; paste -d'|' "$T/c32.inp" "$T/h32"; paste -d'|' "$T/c16.inp" "$T/h16"; } > "$OUT"
objdump -d -j .tdec -M x86-64,intel --insn-width=16 "$T/all.o" | awk -F'\t' '/^ +[0-9a-f]+:\t/ { t = $3; sub(/ *#.*/, "", t); gsub(/ +/, " ", t); sub(/ +$/, "", t); print t }' > "$T/dtext"
[ "$(wc -l < "$T/dec.inp")" = "$(wc -l < "$T/dtext")" ] || { echo "gen_encoder_cases: decode count mismatch" >&2; exit 1; }
{ paste -d"|" "$T/dec.inp" "$T/dtext"; paste -d"|" "$T/dec2.inp" "$T/dec2.exp"; } > "$DEC"
