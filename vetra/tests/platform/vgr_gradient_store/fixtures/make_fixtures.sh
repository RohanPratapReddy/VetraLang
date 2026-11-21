#!/bin/sh
# make_fixtures.sh : regenerates the small source files of the gradient store tests from derivatives-unified.csv (POSIX sh + awk, line level only: no cell parsing).
# mini.csv         header, the first 140 entry rows, all @domain rows, the first 12 @set rows of every shard (362 rows)
# mini_banks.csv   the same with the entry rows 10, 11 and 12 moved to bank 1 (word32 0x0001pppp, bank cell 1): exercises the overflow id table
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=${1:-$HERE/../../../../../docs/adv-math-calc/calculus/grad/derivatives-unified.csv}
export LC_ALL=C
awk -F, 'NR == 1 { print; next } /^0x/ { n++; if (n <= 140) print; next } /^@domain/ { d[++nd] = $0; next } /^@set/ { if (++c[$2] <= 12) s[++ns] = $0; next } END { for (i = 1; i <= nd; i++) print d[i]; for (i = 1; i <= ns; i++) print s[i] }' "$SRC" > "$HERE/mini.csv"
awk 'BEGIN { FS = OFS = "," } NR == 1 { print; next } /^0x/ { n++; if (n >= 11 && n <= 13) { $3 = "0x0001" substr($3, 7); $4 = 1 } print; next } { print }' "$HERE/mini.csv" > "$HERE/mini_banks.csv"
