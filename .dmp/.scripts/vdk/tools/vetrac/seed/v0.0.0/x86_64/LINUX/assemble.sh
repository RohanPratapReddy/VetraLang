#!/bin/sh
# Joins parts/*.vtra in the order of parts.list into the single unit stage1.vtra (the seed compiles one file).
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
OUT=${1:-$D/stage1.vtra}
: > "$OUT.new"
while read -r p; do
  [ -n "$p" ] || continue
  cat "$D/parts/$p.vtra" >> "$OUT.new"
  printf '\n' >> "$OUT.new"
done < "$D/parts.list"
mv "$OUT.new" "$OUT"
