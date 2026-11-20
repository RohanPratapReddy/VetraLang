#!/bin/sh
# derivative_segments.sh : add (or refresh) the four generated columns of derivatives-unified.csv in place.
# Usage: sh derivative_segments.sh [-s STATS] [-x HEXCACHE] [-f FORMSFILE] [CSV]
#   CSV       default: docs/adv-math-calc/calculus/grad/derivatives-unified.csv next to the vetra directory
#   -s FILE   write the counters (rows per method tag, parsed rows, forms per row) to FILE
#   -f FILE   write every segment text (columns 41 and 42, code part) to FILE, one per line, for fill_hex_cache.sh
#   -x FILE   converter cache, lines "hex<TAB>segment text"; segments without a line get the hex column value none
# The first 40 columns are copied byte for byte; the script verifies this and leaves the file untouched on a mismatch (exit 1).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
AWK=${AWK:-awk}
STATS=; HEX=; FORMS=
while getopts s:x:f: o; do case $o in s) STATS=$OPTARG ;; x) HEX=$OPTARG ;; f) FORMS=$OPTARG ;; *) echo "usage: derivative_segments.sh [-s STATS] [-x HEXCACHE] [-f FORMSFILE] [CSV]" >&2; exit 64 ;; esac; done
shift $((OPTIND - 1))
CSV=${1:-$VETRA/../docs/adv-math-calc/calculus/grad/derivatives-unified.csv}
[ -f "$CSV" ] || { echo "derivative_segments.sh: no such file: $CSV" >&2; exit 64; }
T=$(mktemp "${TMPDIR:-/tmp}/dseg.XXXXXX") || exit 99
trap 'rm -f "$T" "$T.a" "$T.b"' EXIT
$AWK -v stats="$STATS" -v hexcache="$HEX" -v forms_out="$FORMS" -f "$HERE/derivative_segments.awk" "$CSV" > "$T" || exit 2
# the first 40 columns must be unchanged: compare the text up to the end of field 40 of every record
cut40='function c(rec,    i, n, ch, q, k) { n = length(rec); q = 0; k = 1; for (i = 1; i <= n; i++) { ch = substr(rec, i, 1); if (ch == "\"") q = !q; else if (ch == "," && !q) { k++; if (k == 41) return substr(rec, 1, i - 1) } } return rec } { print c($0) }'
$AWK "$cut40" "$CSV" > "$T.a"; $AWK "$cut40" "$T" > "$T.b"
cmp -s "$T.a" "$T.b" || { echo "derivative_segments.sh: the original 40 columns changed; file left untouched" >&2; exit 1; }
cat "$T" > "$CSV"
