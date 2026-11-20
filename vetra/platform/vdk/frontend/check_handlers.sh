#!/bin/sh
# check_handlers.sh : every row of handlers.table names a construct code of grammar.table, words are unique, the package exists and the status is known.
HERE=$(cd "$(dirname "$0")" && pwd)
LC_ALL=C awk -F'|' -v G="$HERE/grammar.table" -v D="$HERE" '
BEGIN { while ((getline l < G) > 0) { split(l, a, "|"); if (a[1] == "C") code[a[3] "|" a[2]] = 1 } bad = 0 }
/^#/ { next }
{ n++; if (seen[$1]++) { print "duplicate word " $1; bad++ }
  if (!(($1 "|" $2) in code)) { print "unknown code for " $1; bad++ }
  if ($5 !~ /^(done|part|todo|skip)$/) { print "bad status for " $1; bad++ }
  if (system("[ -d " D "/" $4 " ]") != 0) { print "no package " $4 " for " $1; bad++ } }
END { print "handlers.table: " n " rows, " bad " problems"; exit bad != 0 }' "$HERE/handlers.table"
