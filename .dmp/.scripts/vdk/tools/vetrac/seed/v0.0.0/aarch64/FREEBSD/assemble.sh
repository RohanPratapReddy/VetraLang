#!/bin/sh
# Joins shared x86_64/LINUX parts with FREEBSD AArch64 elf/emitter_arm overrides into stage1.vtra.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
L=$D/../../x86_64/LINUX
OUT=${1:-$D/stage1.vtra}
: > "$OUT.new"
while read -r p; do
  [ -n "$p" ] || continue
  if [ "$p" = elf ]; then
    cat "$D/parts/elf.vtra" >> "$OUT.new"
  elif [ "$p" = emitter_arm ]; then
    cat "$D/parts/emitter_arm.vtra" >> "$OUT.new"
  elif [ "$p" = driver ]; then
    sed 's/ss(st, 296, 3);/ss(st, 296, 3); ss(st, 352, 1);/' "$L/parts/$p.vtra" >> "$OUT.new"
  else
    cat "$L/parts/$p.vtra" >> "$OUT.new"
  fi
  printf '\n' >> "$OUT.new"
done < "$L/parts.list"
mv "$OUT.new" "$OUT"
