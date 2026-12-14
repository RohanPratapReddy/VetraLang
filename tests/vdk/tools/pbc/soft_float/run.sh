#!/bin/sh
# the float operations as integer instructions against the float unit of this machine (x86_64)
# usage: run.sh <compl> <pbc> <scratch folder>      (scratch under /root/.tmp). Exit 0 when every checksum matched.
COMPL=${1:?usage: run.sh <compl> <pbc> <scratch>}
PBC=${2:?usage: run.sh <compl> <pbc> <scratch>}
S=${3:?usage: run.sh <compl> <pbc> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
bad=0
for f in "$HERE"/*_check.vtra; do
  b=$(basename "$f" .vtra)
  "$COMPL" --seed-dialect -o "$S/$b.vbf" "$f" > "$S/$b.log" 2>&1 || { echo "FAILED: $b did not compile"; bad=1; continue; }
  "$PBC" build "$S/$b.vbf" --target x86_64 -o "$S/$b.hw" >> "$S/$b.log" 2>&1 || { echo "FAILED: $b (hardware build)"; bad=1; continue; }
  "$PBC" build "$S/$b.vbf" --target x86_64 --refuse-direct=soft_float -o "$S/$b.soft" >> "$S/$b.log" 2>&1 || { echo "FAILED: $b (integer build)"; bad=1; continue; }
  timeout 120 "$S/$b.hw" > "$S/$b.hw.out"; timeout 300 "$S/$b.soft" > "$S/$b.soft.out"
  if [ -s "$S/$b.hw.out" ] && cmp -s "$S/$b.hw.out" "$S/$b.soft.out"; then echo "ok  $b"; else echo "FAILED: $b (the checksums differ)"; bad=1; fi
done
exit $bad
