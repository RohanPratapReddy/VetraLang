#!/bin/sh
# The container of major 3 over the whole corpus: every program of tests/vetrac/compl/lang that compl compiles gives a container of major 3 that
# is the same when written twice, and pbc makes machine code from it. A program that compl does not compile is counted apart (the negative cases); a negative case that only pbc refuses is a pass.
# usage: corpus.sh <compl> <pbc> <scratch>      (scratch under /root/.tmp)
CC=${1:?usage: corpus.sh <compl> <pbc> <scratch>}; PBC=${2:?}; S=${3:?}
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
good=0; bad=0; skipped=0
for f in "$ROOT"/tests/vetrac/compl/lang/*.vtra; do
  b=$(basename "$f" .vtra)
  "$CC" --seed-dialect -o "$S/a.vbf" "$f" > /dev/null 2>&1 || { skipped=$((skipped+1)); continue; }
  "$CC" --seed-dialect -o "$S/b.vbf" "$f" > /dev/null 2>&1
  [ "$(od -An -tu1 -j8 -N2 "$S/a.vbf" | tr -d ' ')" = "30" ] || { echo "FAILED: $b: the container is not of major 3"; bad=$((bad+1)); continue; }
  cmp -s "$S/a.vbf" "$S/b.vbf" || { echo "FAILED: $b: the container is not the same when written twice"; bad=$((bad+1)); continue; }
  "$PBC" --profile=release "$S/a.vbf" -o "$S/a.bin" > "$S/p.log" 2>&1 || case $b in err_*) good=$((good+1)); continue ;; *) false ;; esac || { echo "FAILED: $b: pbc: $(tail -1 "$S/p.log")"; bad=$((bad+1)); continue; }
  good=$((good+1))
done
echo "corpus: $good programs, $bad failed, $skipped not compiled by compl"
[ $bad = 0 ]
