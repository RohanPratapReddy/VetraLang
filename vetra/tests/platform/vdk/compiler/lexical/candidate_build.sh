#!/bin/sh
# candidate_build.sh OUTDIR : builds the lexical candidate (core parts + tokens + lexer + token_dump + candidate_main.vtra) with the
# primitive compiler and prints the path of the binary. Needs PRIMITIVE (release primitive compiler; default: built on demand).
# POSIX sh + awk only. The candidate is the bootstrap compiler's lexer driven by a tiny main; it understands
#   <source> -o <out> [--dump-tokens] [--dump-tokens-stored] [--eol-semicolons] [--arena-mb N]
HERE=$(cd "$(dirname "$0")" && pwd)
BOOT=$(cd "$HERE/../../../../../platform/vdk" && pwd)
OUT=${1:?usage: candidate_build.sh OUTDIR}
mkdir -p "$OUT" || exit 99
ORDER=$OUT/candidate_order.txt
printf '%s\n' state strings syscalls hashing messages diagnostics regions levels tokens token_extensions suffix_families lexer lexer_extensions token_dump > "$ORDER"
sh "$BOOT/tools/amalgam.sh" --order "$ORDER" --out "$OUT/candidate_unit.vtra" >/dev/null || { echo "candidate_build: amalgam failed" >&2; exit 1; }
awk -f "$BOOT/tools/subst_consts.awk" -v table="$BOOT/compiler/parts/constants.tbl" "$HERE/candidate_main.vtra" > "$OUT/candidate_main_subst.vtra" \
    || { echo "candidate_build: constant substitution failed" >&2; exit 1; }
cat "$OUT/candidate_unit.vtra" "$OUT/candidate_main_subst.vtra" > "$OUT/candidate.vtra"
if [ -z "${PRIMITIVE:-}" ]; then
    PRIMITIVE=$(sh "$BOOT/seed/build.sh" release "$OUT/primitive") || { echo "candidate_build: primitive build failed" >&2; exit 1; }
fi
"$PRIMITIVE" "$OUT/candidate.vtra" -o "$OUT/candidate" --arena-mb 48 || { echo "candidate_build: primitive compiler rejected the candidate" >&2; exit 1; }
echo "$OUT/candidate"
