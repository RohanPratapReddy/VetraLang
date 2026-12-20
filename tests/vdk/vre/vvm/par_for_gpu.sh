#!/bin/sh
# The loop $par_for with the pool "gpu" on a real NVIDIA GPU: the result, and how the program ends when the driver refuses the kernel. The CUDA driver has threads
# of its own in the program, so an error has to end the whole process: every run has a time limit. Skipped (status 0) where nvidia-smi finds no GPU.
# Usage: par_for_gpu.sh <compl> <pbc>
set -u
ulimit -c 0
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
export COMPL=${1:?compl} PBC=${2:?pbc}
nvidia-smi -L 2>/dev/null | grep -q '^GPU ' || { echo "par_for_gpu: skipped, no NVIDIA GPU"; exit 0; }
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/parforgpu.XXXXXXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
pass=0; fail=0
. "$ROOT/tests/progress.sh"
progress_start "par_for on the gpu" 5
# check <name> <expected status> <folder of the PTX> <text that standard error has to hold, or "-" for an empty one>
check() {
  VETRA_PTX_DIR=$3 timeout -s KILL 30 "$W/loop" > "$W/out" 2> "$W/err"; rc=$?
  if [ "$4" = - ]; then [ ! -s "$W/err" ]; else grep -q "$4" "$W/err"; fi; text=$?
  if [ "$rc" = "$2" ] && [ "$text" = 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL $1: status $rc, expected $2 (137: it did not end)"; cat "$W/err"; fi
  progress_step "$1"
}
mkdir "$W/good" "$W/refused" "$W/no_entry" "$W/empty"
# the import path is relative: a folder name in an import holds no dot, and the scratch folder may be under one that has a dot
LIB=$(realpath --relative-to="$W" "$ROOT/vetra/vdk/vre/vlib/_base")
cat > "$W/loop.vtra" <<EOT
\$lang: 6;
\$import: $LIB/concurrency/execution/par;
\$import: $LIB/hw/gpu/par_gpu;
\$unsafe \$fn: main(argc: int64, argv: ptr) -> int64 {
    \$var: int64 n <- 1000;
    \$var: ptr a <- \$sys_mmap(n * 8) as ptr;
    \$var: ptr b <- \$sys_mmap(n * 8) as ptr;
    \$var: ptr c <- \$sys_mmap(n * 8) as ptr;
    \$var: int64 k <- 3;
    \$var: int64 i <- 0;
    \$while (i < n) { store_i64(a + i * 8, i * 2); store_i64(b + i * 8, 0 - 1); store_i64(c + i * 8, i); i <- i + 1; }
    \$par_for: (x in 5..n - 1; \$pool <- "gpu"; \$in <- (a: n * 8); \$inout <- (b: n * 8, c: n * 8); \$args <- (k)) {
        store_i64(b + x * 8, load_i64(a + x * 8) * k + x);
        store_i64(c + x * 8, load_i64(c + x * 8) + k);
    }
    i <- 0;
    \$while (i < n) {
        \$var: int64 want_b <- 0 - 1;
        \$var: int64 want_c <- i;
        \$if (i >= 5 && i < n - 1) { want_b <- i * 7; want_c <- i + 3; }
        \$if (load_i64(b + i * 8) != want_b) { \$ret 1; }
        \$if (load_i64(c + i * 8) != want_c) { \$ret 2; }
        i <- i + 1;
    }
    \$ret 0;
}
EOT
VETRA_PTX_DIR=$W/good sh "$ROOT/vetra/vdk/tools/vetrac/compile_native.sh" --privilege=off "$W/loop.vtra" -o "$W/loop" > "$W/log" 2>&1 || { echo "FAIL build"; cat "$W/log"; exit 1; }
progress_step "build"
echo "not a module" > "$W/refused/par_kernel_1.ptx"
sed 's/par_kernel_1(/another_kernel(/' "$W/good/par_kernel_1.ptx" > "$W/no_entry/par_kernel_1.ptx"
check runs_on_the_gpu_and_touches_only_its_range 0 "$W/good" -
check a_refused_kernel_ends_the_program 74 "$W/refused" "refused the PTX"
check a_missing_entry_ends_the_program 75 "$W/no_entry" "no entry of that name"
check no_kernel_file_runs_on_the_cpu 0 "$W/empty" "no gpu to run on"
echo "par_for_gpu: pass=$pass fail=$fail"
[ "$fail" = 0 ]
