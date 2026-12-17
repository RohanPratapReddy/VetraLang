#!/bin/sh
# Joins shared x86_64/LINUX parts with FREEBSD-specific elf/direct/emitter overrides into stage1.vtra.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
L=$D/../LINUX
OUT=${1:-$D/stage1.vtra}
: > "$OUT.new"
while read -r p; do
  [ -n "$p" ] || continue
  if [ "$p" = direct ]; then
    cat "$D/parts/elf.vtra" >> "$OUT.new"
    printf '\n' >> "$OUT.new"
    cat "$D/parts/direct.vtra" >> "$OUT.new"
  elif [ "$p" = elf ]; then
    continue
  elif [ "$p" = emitter ]; then
    cat "$D/parts/emitter.vtra" >> "$OUT.new"
  else
    cat "$L/parts/$p.vtra" >> "$OUT.new"
  fi
  printf '\n' >> "$OUT.new"
done < "$L/parts.list"
mv "$OUT.new" "$OUT"
