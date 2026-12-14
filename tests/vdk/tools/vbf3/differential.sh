#!/bin/sh
# Differential acceptance of the container of major 3: every program of tests/vetrac/compl/lang is compiled twice (the container of version 2
# and --container=unified) and turned into machine code by pbc twice; the two programs must be byte for byte the same. A program that compl
# does not compile, or that the unified writer refuses by name (a private compiler stream), is counted apart and not a failure.
# usage: differential.sh <compl> <pbc> <scratch>      (compl and pbc built from the tree with the unified container; scratch under /root/.tmp)
CC=${1:?usage: differential.sh <compl> <pbc> <scratch>}; PBC=${2:?}; S=${3:?}
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
same=0; diff=0; skipped=0; refused=0
for f in "$ROOT"/tests/vetrac/compl/lang/*.vtra; do
  b=$(basename "$f" .vtra)
  "$CC" --seed-dialect -o "$S/v.vbf" "$f" > /dev/null 2>&1 || { skipped=$((skipped+1)); continue; }
  if ! "$CC" --seed-dialect --container=unified -o "$S/u.vbf" "$f" > "$S/u.log" 2>&1; then
    grep -q "private stream" "$S/u.log" && { refused=$((refused+1)); continue; }
    echo "FAILED: $b: unified compile: $(tail -1 "$S/u.log")"; diff=$((diff+1)); continue
  fi
  "$PBC" --profile=release "$S/v.vbf" -o "$S/v.bin" > /dev/null 2>&1; rv=$?
  "$PBC" --profile=release "$S/u.vbf" -o "$S/u.bin" > "$S/p.log" 2>&1; ru=$?
  if [ $rv -ne $ru ]; then echo "FAILED: $b: pbc exit $rv (v2) and $ru (unified): $(tail -1 "$S/p.log")"; diff=$((diff+1)); continue; fi
  if [ $rv -eq 0 ] && ! cmp -s "$S/v.bin" "$S/u.bin"; then echo "FAILED: $b: machine code differs"; diff=$((diff+1)); continue; fi
  same=$((same+1))
done
echo "differential: $same identical, $diff failed, $refused refused by name, $skipped not compiled by compl"
[ $diff = 0 ]
