#!/bin/sh
# The kernel layers under execution: every test program of $vmem and of the __pipeline__, __vmmu__, __vctrl__ and __vetragot__ kernels is compiled with compl
# and pbc and run; its exit status must equal the number in name.rc (0 without one). One program at a time, with a progress bar.
# Usage: kernel_layers.sh <compl> <pbc> [layer ...]
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
export COMPL="$1" PBC="$2"; shift 2
LAYERS=${*:-"pipeline vmem vmmu vctrl vetragot priority"}
NATIVE=$ROOT/vetra/vdk/tools/vetrac/compile_native.sh
W=${TMPDIR:-/root/.tmp}/kernel_layers_$$
mkdir -p "$W" && trap 'rm -rf "$W"' EXIT
ulimit -c 0
. "$HERE/../progress.sh"
sources() {
  case $1 in
    vctrl|vetragot) ls "$HERE/kernels/$1"/t_*.vtra ;;
    *) ls "$HERE/kernels/$1"/*.vtra | grep -v '/common\.vtra$' ;;
  esac
}
total=0; for l in $LAYERS; do total=$((total + $(sources "$l" | wc -l))); done
progress_start "kernels" "$total"
pass=0; fail=0
for l in $LAYERS; do
  lp=0; lf=0
  for src in $(sources "$l"); do
    n=$(basename "$src" .vtra); dir=$(dirname "$src")
    want=0; [ -f "$dir/$n.rc" ] && want=$(cat "$dir/$n.rc")
    unit=$src
    # the controller tests are one unit with the kernel and their common set up
    if [ "$l" = vctrl ]; then unit=$W/${n}_all.vtra; cat "$ROOT/vetra/vdk/tools/vetrac/kernels/priority/__vctrl__/kernel.vtra" "$dir/common.vtra" "$src" > "$unit"; fi
    rm -f "$W/x"
    # name.prof holds the build switches of a test, one line
    prof=""; [ -f "$dir/$n.prof" ] && prof=$(grep -v "^#" "$dir/$n.prof")
    if ! timeout 600 sh "$NATIVE" $prof "$unit" -o "$W/x" >"$W/log" 2>&1 </dev/null; then
      echo "FAIL $l/$n (does not build) $(grep -m1 error "$W/log" | cut -c1-180)"; lf=$((lf + 1))
    else
      timeout 120 "$W/x" </dev/null >/dev/null 2>&1; got=$?
      if [ "$got" = "$want" ]; then lp=$((lp + 1)); else echo "FAIL $l/$n (status $got, expected $want)"; lf=$((lf + 1)); fi
    fi
    progress_step "$l/$n"
  done
  echo "$l: passed $lp, failed $lf"
  pass=$((pass + lp)); fail=$((fail + lf))
done
echo "kernel layers: passed $pass, failed $fail"
[ "$fail" -eq 0 ]
