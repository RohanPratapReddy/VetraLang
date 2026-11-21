#!/bin/sh
# ledger_build.sh : build or extend docs/std/ledger/<language>.tsv from raw dumps (POSIX sh + awk).
# Usage: sh ledger_build.sh LANG RAW_FILE... [-o OUT]   (OUT default: <repo>/docs/std/ledger/LANG.tsv; an existing OUT keeps its rows and order, new ids are appended)
# The raw files hold rows "unit<TAB>name<TAB>kind<TAB>signature<TAB>arity<TAB>notes"; they are concatenated in the given order, sorted (C locale, unique) and classified by area_rules.table.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
export LC_ALL=C
LANGK=$1; shift
OUT=$ROOT/docs/std/ledger/$LANGK.tsv
RAW=
while [ $# -gt 0 ]; do
    case $1 in -o) OUT=$2; shift 2 ;; *) RAW="$RAW $1"; shift ;; esac
done
[ -n "$LANGK" ] && [ -n "$RAW" ] || { echo "usage: ledger_build.sh LANG RAW_FILE... [-o OUT]" >&2; exit 2; }
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ledger.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
for r in $RAW; do [ -f "$r" ] || { echo "ledger_build.sh: missing raw file $r" >&2; exit 2; }; cat "$r"; done | awk -F'\t' 'NF >= 3' | sort -u -t '	' -k1,1 -k2,2 -k3,3 -k4,4 > "$TMP/raw"
EX=; [ -f "$OUT" ] && EX=$OUT
awk -v LANG="$LANGK" -v RULES="$HERE/area_rules.table" -v LIBRULES="$HERE/library_areas.table" -v EXISTING="$EX" -f "$HERE/ledger_build.awk" "$TMP/raw" > "$TMP/new" || exit $?
mv "$TMP/new" "$OUT"
echo "ledger_build: $LANGK: $(($(wc -l < "$OUT") - 1)) rows -> $OUT" >&2
