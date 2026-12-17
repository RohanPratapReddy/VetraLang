#!/bin/sh
# What a host that dies leaves behind: workers and jobs do not outlive it, the host that comes next writes a post-mortem and ends any worker that is
# still there, a process number that was reused is not mistaken for a worker, a live host is left alone, and a host that ends well leaves no files.
# Usage: reaper_host.sh <compl> <pbc> <vbf_exec> [job_host already built]
set -u
ulimit -c 0
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
export COMPL=${1:?compl} PBC=${2:?pbc}
EXEC=${3:?vbf_exec}
HOST=${4:-}
NATIVE=$ROOT/vetra/vdk/tools/vetrac/compile_native.sh
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/reaperhost.XXXXXXXXXX") || exit 2
STARTED=""
cleanup() { for p in $STARTED; do kill -9 "$p" 2>/dev/null; done; rm -rf "$W"; }
trap cleanup EXIT
export XDG_CACHE_HOME=$W/cache HOME=$W
pass=0; fail=0
. "$ROOT/tests/progress.sh"
progress_start "reaper host" 9
if [ -z "$HOST" ]; then
  HOST=$W/job_host
  sh "$NATIVE" --privilege=off "$ROOT/vetra/vdk/vre/vvm/exec/kernel_host/main.vtra" -o "$HOST" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
fi
build() { printf '$lang: 6;\n%s\n' "$2" > "$W/$1.vtra"; sh "$NATIVE" --emit-vbf "$W/$1.vbf" "$W/$1.vtra" -o "$W/$1" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }; }
build good '$fn: main(int64 argc, ptr argv) -> int64 { $ret 0; }'
build long '$fn: main(int64 argc, ptr argv) -> int64 { $var: int64 i <- 0; $while (i < 4000000000) { i <- i + 1; } $ret 0; }'
G=$W/good.vbf; L=$W/long.vbf
S=$W/state; mkdir -p "$S"
H=$W/host; mkdir -p "$H/sys/devices/system/cpu"; printf '0-1\n' > "$H/sys/devices/system/cpu/online"
ok() { pass=$((pass+1)); }
bad_() { fail=$((fail+1)); echo "FAIL $1"; shift; for x in "$@"; do echo "  $x" | cut -c1-300; done; }
start_of() { sed 's/^.*) //' "/proc/$1/stat" 2>/dev/null | awk '{print $20}'; }
alive() { [ -d "/proc/$1" ] && [ "$(awk '{print $3}' "/proc/$1/stat" 2>/dev/null)" != Z ]; }
wait_for() { n=0; while [ $n -lt 100 ]; do grep -q "$1" "$2" 2>/dev/null && return 0; sleep 0.1; n=$((n+1)); done; return 1; }
quick() { printf 'stop\n' | timeout 60 "$HOST" "$EXEC" --root "$H" --state "$S" > "$W/q.out" 2>&1; }

progress_step hard_kill_leaves_no_process
mkfifo "$W/in1"
"$HOST" "$EXEC" --root "$H" --state "$S" < "$W/in1" > "$W/o1" 2>&1 &
HP=$!; STARTED="$STARTED $HP"
exec 3> "$W/in1"
printf 'run %s\n' "$L" >&3
wait_for '^place 1' "$W/o1" || bad_ hard_kill_setup "$(cat "$W/o1")"
WORKERS=$(sed -n 's/^worker [0-9]* \([0-9]*\) .*/\1/p' "$S/host.$HP")
[ -n "$WORKERS" ] || bad_ hard_kill_files "no host file" "$(ls "$S")"
kill -9 "$HP"; wait "$HP" 2>/dev/null; exec 3>&-
sleep 3
left=0
for p in $WORKERS; do alive "$p" && left=$((left+1)); n=$(ps -eo pgid= | awk -v g="$p" '$1==g' | wc -l); left=$((left+n)); done
if [ -n "$WORKERS" ] && [ "$left" = 0 ]; then ok; else bad_ hard_kill_leaves_no_process "survivors: $left" "$WORKERS"; fi

progress_step next_host_writes_postmortem
quick
pm=$(ls "$S" | grep '^postmortem\.' | head -1)
if grep -q "^postmortem host $HP workers_killed 0 in_flight 1" "$W/q.out" && [ -n "$pm" ] && grep -q '^job 1 was running on device 0 and did not end' "$S/$pm" && grep -q 'did not leave on its own' "$S/$pm" && [ ! -e "$S/host.$HP" ] && [ ! -e "$S/journal.$HP" ]; then ok; else bad_ postmortem "$(cat "$W/q.out")" "$(cat "$S/$pm" 2>/dev/null)" "$(ls "$S")"; fi

progress_step survivor_is_ended
sh -c 'exit 0' & DEAD=$!; wait "$DEAD"
sleep 60 & SP=$!; STARTED="$STARTED $SP"
ST=$(start_of "$SP")
printf 'host %s 1\nworker 0 %s %s 0\n' "$DEAD" "$SP" "$ST" > "$S/host.$DEAD"
printf 'submit 1 0\nplace 1 0\nsubmit 2 0\n' > "$S/journal.$DEAD"
quick
sleep 0.3
if grep -q "^postmortem host $DEAD workers_killed 1 in_flight 2" "$W/q.out" && ! alive "$SP" && [ ! -e "$S/host.$DEAD" ]; then ok; else bad_ survivor_is_ended "$(cat "$W/q.out")" "alive: $(alive "$SP" && echo yes)"; fi
grep -q 'job 2 was waiting' "$S/$(ls "$S" | grep '^postmortem\.' | tail -1)" || bad_ waiting_job_named "$(cat "$S/$(ls "$S" | grep '^postmortem\.' | tail -1)")"

progress_step reused_number_is_left_alone
sh -c 'exit 0' & DEAD2=$!; wait "$DEAD2"
sleep 60 & SP2=$!; STARTED="$STARTED $SP2"
printf 'host %s 1\nworker 0 %s 999 0\n' "$DEAD2" "$SP2" > "$S/host.$DEAD2"
quick
sleep 0.3
if grep -q "^postmortem host $DEAD2 workers_killed 0" "$W/q.out" && alive "$SP2"; then ok; else bad_ reused_number "$(cat "$W/q.out")" "alive: $(alive "$SP2" && echo yes)"; fi

progress_step live_host_is_left_alone
mkfifo "$W/in2"
"$HOST" "$EXEC" --root "$H" --state "$S" < "$W/in2" > "$W/o2" 2>&1 &
HB=$!; STARTED="$STARTED $HB"
exec 4> "$W/in2"
sleep 1
quick
printf 'run %s\nstop\n' "$G" >&4; exec 4>&-
wait "$HB"; code=$?
if [ "$code" = 0 ] && grep -q '^job 1 status 0' "$W/o2" && ! grep -q postmortem "$W/q.out" "$W/o2"; then ok; else bad_ live_host "exit $code" "$(cat "$W/o2")" "$(cat "$W/q.out")"; fi

progress_step clean_exit_leaves_no_files
left=$(ls "$S" | grep -c '^host\.\|^journal\.')
if [ "$left" = 0 ]; then ok; else bad_ clean_exit "$(ls "$S")"; fi

progress_step old_reports_are_pruned
i=0; while [ $i -lt 20 ]; do printf 'x\n' > "$S/postmortem.$(printf '%012d' "$i").1.txt"; i=$((i+1)); done
sh -c 'exit 0' & DEAD3=$!; wait "$DEAD3"
printf 'host %s 1\n' "$DEAD3" > "$S/host.$DEAD3"
quick
n=$(ls "$S" | grep -c '^postmortem\.')
if [ "$n" -le 16 ] && [ ! -e "$S/postmortem.000000000000.1.txt" ]; then ok; else bad_ prune "reports kept: $n"; fi

progress_step unreadable_state_is_not_fatal
printf 'run %s\nstop\n' "$G" | timeout 60 "$HOST" "$EXEC" --root "$H" --state /proc/nowhere/state > "$W/o3" 2>&1; code=$?
if [ "$code" = 0 ] && grep -q '^job 1 status 0' "$W/o3"; then ok; else bad_ unreadable_state "exit $code" "$(cat "$W/o3")"; fi

progress_step idle_workers_leave_with_the_host
mkfifo "$W/in3"
"$HOST" "$EXEC" --root "$H" --state "$S" < "$W/in3" > "$W/o4" 2>&1 &
HC=$!; STARTED="$STARTED $HC"
exec 5> "$W/in3"
sleep 1
WORKERS=$(sed -n 's/^worker [0-9]* \([0-9]*\) .*/\1/p' "$S/host.$HC")
kill -9 "$HC"; wait "$HC" 2>/dev/null; exec 5>&-
sleep 2.5
left=0; for p in $WORKERS; do alive "$p" && left=$((left+1)); done
quick
if [ -n "$WORKERS" ] && [ "$left" = 0 ]; then ok; else bad_ idle_workers "survivors: $left of $WORKERS"; fi

echo "reaper host: passed $pass, failed $fail"
[ "$fail" = 0 ]
