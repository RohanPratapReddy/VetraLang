#!/bin/sh
# run.sh [test.vtra ...]: builds each test with COMPL and PBC and runs it; a test passes when it exits 0
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$HERE/../../..
W=${W:-${TMPDIR:-/root/.tmp}/vlib_run}; mkdir -p "$W"; ulimit -c 0
[ $# -gt 0 ] || set -- "$HERE"/*_test.vtra
bad=0
for t; do
  n=$(basename "$t" .vtra); rm -f "$W/$n"
  if sh "$ROOT/vetra/vdk/tools/vetrac/compile_native.sh" "$t" -o "$W/$n" >"$W/$n.log" 2>&1; then
    timeout 60 "$W/$n" >>"$W/$n.log" 2>&1; rc=$?
    echo "$n: exit $rc"; [ $rc -eq 0 ] || bad=1
  else echo "$n: does not build: $(grep -m1 -i error "$W/$n.log" | cut -c1-260)"; bad=1; fi
done
exit $bad
