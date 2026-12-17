#!/bin/sh
# Joins parts/*.vtra in parts.list order into the single unit vetrac1.vtra (the compiler reads one file).
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
OUT=${1:-$D/vetrac1.vtra}
: > "$OUT.new"
while read -r p; do
  [ -n "$p" ] || continue
  cat "$D/parts/$p.vtra" >> "$OUT.new"
done < "$D/parts.list"
mv "$OUT.new" "$OUT"
