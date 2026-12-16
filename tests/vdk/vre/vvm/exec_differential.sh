#!/bin/sh
# Every running program of the compl tests is built as an executable and its container is run by the machine code runner three times
# (first run into an empty cache, second run from the cache, without the cache): output and exit status have to be those of the executable. Usage: exec_differential.sh <compl> <pbc> <vbf_exec> [name pattern]
set -u
ulimit -c 0
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
export COMPL=${1:?compl} PBC=${2:?pbc}
EXEC=${3:?vbf_exec}
PATTERN=${4:-*}
NATIVE=$ROOT/vetra/vdk/tools/vetrac/compile_native.sh
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/execdiff.XXXXXXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
total=0; pass=0; fail=0; skip=0
. "$ROOT/tests/progress.sh"
progress_start "exec differential" $(ls "$ROOT"/tests/vetrac/compl/lang/$PATTERN.vtra | wc -l)
for src in "$ROOT"/tests/vetrac/compl/lang/$PATTERN.vtra; do
  n=$(basename "$src" .vtra)
  progress_step "$n"
  [ -f "${src%.vtra}.err" ] && continue
  prof=""; [ -f "${src%.vtra}.prof" ] && prof=$(cat "${src%.vtra}.prof")
  rm -rf "$W/run"; mkdir -p "$W/run"; rm -f "$W/x" "$W/x.vbf"
  if ! timeout 60 sh "$NATIVE" $prof --emit-vbf "$W/x.vbf" "$src" -o "$W/x" >"$W/log" 2>&1 </dev/null || [ ! -x "$W/x" ]; then skip=$((skip+1)); continue; fi
  (cd "$W/run" && timeout 10 "$W/x" </dev/null >"$W/want.out" 2>/dev/null); want=$?
  flags=""; for f in $prof; do case $f in --profile=*|-O?) flags="$flags $f" ;; esac; done
  rm -rf "$W/cache"
  for mode in cold warm uncached; do
    total=$((total+1))
    rm -rf "$W/run"; mkdir -p "$W/run"
    if [ $mode = uncached ]; then how=--no-cache; else how=--cache-dir=$W/cache; fi
    (cd "$W/run" && timeout 30 "$EXEC" $how $flags "$W/x.vbf" </dev/null >"$W/got.out" 2>"$W/got.err"); got=$?
    if [ "$got" = "$want" ] && cmp -s "$W/want.out" "$W/got.out"; then pass=$((pass+1));
    else fail=$((fail+1)); echo "FAIL $n $mode want=$want got=$got $(head -c 160 "$W/got.err" | tr '\n' ' ')"; fi
  done
done
echo "exec differential: runs=$total pass=$pass fail=$fail not_built=$skip"
[ "$fail" = 0 ]
