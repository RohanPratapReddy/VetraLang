#!/bin/sh
# Layer: the main compiler. Every case in lang/ is name.vtra with the expected exit code in name.rc (default 0) or an expected diagnostic in
# name.err (a substring that must appear on standard error, compile must fail). Usage: run_tests.sh [compiler]
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
COMPL=${1:-${TMPDIR:-/root/.tmp}/compl}
# compl writes the container and pbc, which stands beside it, makes the program: the wrapper does both steps
export COMPL=$COMPL
NATIVE=$(cd "$(dirname "$0")" && pwd)/../../../vetra/vdk/tools/vetrac/compile_native.sh
W=${TMPDIR:-/root/.tmp}/compl_tests_$$
mkdir -p "$W" && trap 'rm -rf "$W"' EXIT
pass=0; fail=0
. "$HERE/../../progress.sh"
progress_start "compl" $(($(ls "$HERE"/lang/*.vtra | wc -l) + $(ls -d "$HERE"/multi/*/ | wc -l)))
chk() { if [ "$2" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1"; fi; }
for src in "$HERE"/lang/*.vtra; do
  n=$(basename "$src" .vtra)
  progress_step "$n"
  prof=""; [ -f "$HERE/lang/$n.prof" ] && prof=$(cat "$HERE/lang/$n.prof")
  if [ -f "$HERE/lang/$n.err" ]; then
    out=$(timeout 60 sh "$NATIVE" $prof "$src" -o "$W/x" 2>&1 </dev/null); rc=$?
    echo "$out" | grep -q -F "$(cat "$HERE/lang/$n.err")"; r=$?
    [ $rc -ne 0 ] && [ $r -eq 0 ]; chk "$n (diagnostic)" $?
  else
    want=0; [ -f "$HERE/lang/$n.rc" ] && want=$(cat "$HERE/lang/$n.rc")
    rm -f "$W/x"
    timeout 60 sh "$NATIVE" $prof "$src" -o "$W/x" >"$W/log" 2>&1 </dev/null; crc=$?
    if [ $crc -ne 0 ]; then echo "FAIL: $n (compile failed)"; head -3 "$W/log"; fail=$((fail+1)); continue; fi
    timeout 10 "$W/x" </dev/null >/dev/null 2>&1; got=$?
    [ "$got" = "$want" ]; chk "$n (want $want got $got)" $?
  fi
done
# multi-file programs: multi/<name>/main.vtra (+ other files), expected exit code in multi/<name>/rc or a diagnostic substring in multi/<name>/err
for d in "$HERE"/multi/*/; do
  n=$(basename "$d")
  progress_step "multi $n"
  if [ -f "$d/err" ]; then
    out=$(timeout 60 sh "$NATIVE" "$d/main.vtra" -o "$W/x" 2>&1 </dev/null); rc=$?
    echo "$out" | grep -q -F "$(cat "$d/err")"; r=$?
    [ $rc -ne 0 ] && [ $r -eq 0 ]; chk "multi $n (diagnostic)" $?
  else
    want=0; [ -f "$d/rc" ] && want=$(cat "$d/rc")
    rm -f "$W/x"
    timeout 60 sh "$NATIVE" "$d/main.vtra" -o "$W/x" >"$W/log" 2>&1 </dev/null || { echo "FAIL: multi $n (compile failed)"; head -3 "$W/log"; fail=$((fail+1)); continue; }
    timeout 10 "$W/x" </dev/null >/dev/null 2>&1; got=$?
    [ "$got" = "$want" ]; chk "multi $n (want $want got $got)" $?
  fi
done
echo "compl layer: pass=$pass fail=$fail"
[ "$fail" = 0 ]
