#!/bin/sh
# The job host (vvm/exec/kernel_host) with the kernels resident: order, dependencies, failures, more jobs than slots and hostile input.
# Usage: job_host.sh <compl> <pbc> <vbf_exec> [job_host already built]
set -u
ulimit -c 0
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
export COMPL=${1:?compl} PBC=${2:?pbc}
EXEC=${3:?vbf_exec}
HOST=${4:-}
NATIVE=$ROOT/vetra/vdk/tools/vetrac/compile_native.sh
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/jobhost.XXXXXXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
export XDG_CACHE_HOME=$W/cache HOME=$W
pass=0; fail=0
. "$ROOT/tests/progress.sh"
progress_start "job host" 10

if [ -z "$HOST" ]; then
  HOST=$W/job_host
  sh "$NATIVE" --privilege=off "$ROOT/vetra/vdk/vre/vvm/exec/kernel_host/main.vtra" -o "$HOST" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
fi
build() { # name source
  printf '$lang: 6;\n%s\n' "$2" > "$W/$1.vtra"
  sh "$NATIVE" --emit-vbf "$W/$1.vbf" "$W/$1.vtra" -o "$W/$1" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
}
build good '$fn: main(int64 argc, ptr argv) -> int64 { $ret 0; }'
build bad '$fn: main(int64 argc, ptr argv) -> int64 { $ret 7; }'
build slow '$fn: main(int64 argc, ptr argv) -> int64 { $var: int64 r <- $sys_call(35, 0, 0); $var: int64 i <- 0; $while (i < 200000000) { i <- i + 1; } $ret 0; }'

# name expected_status expected_sorted_job_lines commands
check() {
  progress_step "$1"
  printf "$4" | timeout 120 "$HOST" "$EXEC" >"$W/out" 2>"$W/err"; got=$?
  lines=$(grep '^job ' "$W/out" | sort -k2n | tr '\n' ';')
  if [ "$got" = "$2" ] && [ "$lines" = "$3" ]; then pass=$((pass+1))
  else fail=$((fail+1)); echo "FAIL $1: status $got (want $2)"; echo "  got  $lines" | cut -c1-600; echo "  want $3" | cut -c1-600; fi
}
G=$W/good.vbf; B=$W/bad.vbf; S=$W/slow.vbf
check one 0 'job 1 status 0;' "run $G\nstop\n"
check no_last_newline 0 'job 1 status 0;' "run $G"
check failure 1 'job 1 status 7;job 2 status 0;' "run $B\nrun $G\n"
check order 0 'job 1 status 0;job 2 status 0;' "run $S\nafter 1 $G\n"
check dropped_after_failure 1 'job 1 status 7;job 2 status dropped;job 3 status dropped;job 4 status 0;' "run $B\nafter 1 $G\nafter 2 $G\nrun $G\n"
want=""; cmds=""; i=1
while [ $i -le 200 ]; do want="${want}job $i status 0;"; cmds="${cmds}run $G\n"; i=$((i+1)); done
check more_jobs_than_slots 0 "$want" "$cmds"
# hostile input: none of it may end the host before the last good job has run
long=$(head -c 20000 /dev/zero | tr '\0' a)
head -c 100 "$G" > "$W/cut.vbf"; head -c 4096 /dev/urandom > "$W/noise.vbf"
check missing_and_broken 1 "job 1 status dropped;job 2 status 1;job 3 status 1;job 4 status 0;" "run $W/none\nrun $W/cut.vbf\nrun $W/noise.vbf\nrun $G\n"
check bad_commands 1 'job 1 status dropped;job 2 status 0;' "\nnonsense\nafter\nafter x y\nafter 999999999999999999999 $G\nrun $long\nafter 5 $G\nrun $G\n"
# the host takes a command while a job is running
progress_step commands_while_running
( printf "run $S\n"; sleep 1; printf "run $G\nstop\nrun $B\n" ) | timeout 120 "$HOST" "$EXEC" >"$W/out" 2>&1; got=$?
if [ $got = 0 ] && [ "$(grep -c 'status 0' "$W/out")" = 2 ] && ! grep -q 'job 3' "$W/out"; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL commands_while_running: $got"; cat "$W/out"; fi

# a worker is killed while its job runs: that job ends with the signal, the job does not outlive it, and a new worker takes the next ones
progress_step worker_killed
build long '$fn: main(int64 argc, ptr argv) -> int64 { $var: uint64 i <- 0; $while (i < 60000000000) { i <- i + 1; } $ret 0; }'
( printf "run $W/long.vbf\n"; sleep 3; i=0; while [ $i -lt 8 ]; do printf "run $G\n"; i=$((i+1)); done ) | "$HOST" "$EXEC" >"$W/out" 2>"$W/err" &
last=$!
job=""; i=0
while [ -z "$job" ] && [ $i -lt 40 ]; do
  sleep 0.05; i=$((i+1))
  for h in $(cat /proc/$$/task/$$/children 2>/dev/null); do
    [ "$(readlink "/proc/$h/exe")" = "$(readlink -f "$HOST")" ] || continue
    for w in $(cat /proc/$h/task/$h/children 2>/dev/null); do
      c=$(cat /proc/$w/task/$w/children 2>/dev/null); [ -n "$c" ] && { worker=$w; job=$c; }
    done
  done
done
[ -n "$job" ] && kill -9 $worker
wait $last; got=$?
sleep 0.2
if [ -n "$job" ] && [ $got = 1 ] && grep -q '^job 1 status 137' "$W/out" && [ "$(grep -c 'status 0' "$W/out")" = 8 ] && ! kill -0 $job 2>/dev/null; then pass=$((pass+1))
else fail=$((fail+1)); echo "FAIL worker_killed: status $got, job process '$job'"; cat "$W/out"; fi

echo "job host: passed $pass, failed $fail"
[ $fail = 0 ]
