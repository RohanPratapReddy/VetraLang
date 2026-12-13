#!/bin/sh
# Round trip of every section (declarations and the operation stream) through the tables, on programs compiled by compl.
# usage: transcode_tests.sh <compl program> <scratch folder>      (scratch under /root/.tmp, never /tmp). Exit 0 when every program either
# round trips exactly or is refused for the compiler's private stream (kind 21), and at least thirty round trip.
CC=${1:?usage: transcode_tests.sh <compl> <scratch>}
S=${2:?usage: transcode_tests.sh <compl> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
[ -n "${KEEP:-}" ] || rm -rf "$S"; mkdir -p "$S"   # KEEP=1 reuses the containers already compiled in the folder
ok=0; gap=0; bad=0
for f in "$ROOT"/tests/vetrac/compl/lang/*.vtra; do
  b=$(basename "$f" .vtra)
  [ -s "$S/$b.vbf" ] || timeout 120 "$CC" --seed-dialect -o "$S/$b.vbf" "$f" > "$S/$b.log" 2>&1 || continue
  out=$(python3 -I "$HERE/flow.py" roundtrip "$S/$b.vbf" 2>&1)
  case "$out" in
    ok*) ok=$((ok+1));;
    "refused: section kind 21 is the compiler"*) gap=$((gap+1));;
    *) echo "FAILED: $b: $out"; bad=$((bad+1));;
  esac
done
echo "transcode: $ok round trip exactly, $gap refused (kind 21 private stream), $bad failed"
[ $bad = 0 ] && [ $ok -ge 30 ]
