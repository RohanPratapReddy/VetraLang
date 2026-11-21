#!/bin/sh
# gen.sh : regenerates the arithmetic differential corpus of this directory (POSIX sh + awk).
# Usage: sh gen.sh [outdir]       (default: this directory). Every <op>_<set>.vasm and <op>_<set>.out is derived with gen.awk and the exact 64-bit
# routines of ../../../vdk/seed/arith/u_sixty_four.awk; nothing here runs the machine or the compiler. See docs/.vetra/tests/platform/vvm/interpreter/FORMAT.md of the parent directory.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE}
mkdir -p "$OUT"
U64=$HERE/../../../vdk/seed/arith/u_sixty_four.awk
n=0
for op in add sub mul floordiv floormod udiv urem and or xor shl shr sar rotl rotr cmp_eq cmp_ne cmp_lt cmp_le cmp_ult cmp_ule \
          jmp_eq jmp_ne jmp_lt jmp_le jmp_ult neg not lnot add_imm shli ext_signed_byte ext_signed_half ext_signed_word ext_unsigned_byte ext_unsigned_half ext_unsigned_word; do
    n=$((n + 1))
    for set in edge random small; do
        LC_ALL=C awk -f "$U64" -f "$HERE/gen.awk" -v op=$op -v set=$set -v seed=$n -v outdir="$OUT" || exit 1
    done
done
