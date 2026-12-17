#!/bin/sh
# The job host with a fabric of devices: pools of workers for the cores (pinned), GPUs that run through a launcher, jobs placed by want, shards shared over
# the devices by weight, and refusals. The host is described by a tree of files (--root), so the devices need not be there; the launcher is a script that
# records the device and the shard it is given and then runs the executor, so what is checked is the routing, the environment, the memory visibility and the
# failure handling, not a GPU. Usage: fabric_host.sh <compl> <pbc> <vbf_exec> [job_host already built]
set -u
ulimit -c 0
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
export COMPL=${1:?compl} PBC=${2:?pbc}
EXEC=${3:?vbf_exec}
HOST=${4:-}
NATIVE=$ROOT/vetra/vdk/tools/vetrac/compile_native.sh
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/fabrichost.XXXXXXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
export XDG_CACHE_HOME=$W/cache HOME=$W
pass=0; fail=0
. "$ROOT/tests/progress.sh"
progress_start "fabric host" 31
if [ -z "$HOST" ]; then
  HOST=$W/job_host
  sh "$NATIVE" --privilege=off "$ROOT/vetra/vdk/vre/vvm/exec/kernel_host/main.vtra" -o "$HOST" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
fi
build() { printf '$lang: 6;\n%s\n' "$2" > "$W/$1.vtra"; sh "$NATIVE" --privilege=off --emit-vbf "$W/$1.vbf" "$W/$1.vtra" -o "$W/$1" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }; }
build good '$fn: main(int64 argc, ptr argv) -> int64 { $ret 0; }'
build bad '$fn: main(int64 argc, ptr argv) -> int64 { $ret 7; }'
build slow '$fn: main(int64 argc, ptr argv) -> int64 { $var: int64 i <- 0; $while (i < 300000000) { i <- i + 1; } $ret 0; }'
G=$W/good.vbf; B=$W/bad.vbf; S=$W/slow.vbf
build calls '$unsafe $fn: main(int64 argc, ptr argv) -> int64 { $ret $sys_call(39); }'
C=$W/calls.vbf
sh "$NATIVE" --privilege=off "$ROOT/vetra/vdk/vre/vvm/exec/fabric/launchers/cuda.vtra" -o "$W/cuda_launcher" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
sh "$NATIVE" --privilege=off "$ROOT/vetra/vdk/vre/vvm/exec/fabric/launchers/amd.vtra" -o "$W/amd_launcher" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
sh "$NATIVE" --privilege=off "$ROOT/vetra/vdk/vre/vvm/exec/fabric/launchers/remote.vtra" -o "$W/remote_launcher" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
export VETRA_PBC=$PBC
cat > "$W/ranges.vtra" <<EOT
\$lang: 6;
\$import: $ROOT/vetra/vdk/vre/vvm/exec/fabric/shard::*;
\$unsafe \$fn: put(ptr buf, int64 at, int64 v) -> int64 {
    \$var: Arr[uint8:24] d;
    \$var: int64 n <- fab_number_text((&d) as ptr, v);
    \$var: int64 i <- 0;
    \$while (i < n) { store_u8(buf + at + i, d[i]); i <- i + 1; }
    \$ret at + n;
}
\$unsafe \$fn: main(int64 argc, ptr argv) -> int64 {
    \$var: ptr envp <- argv + (argc + 1) * 8;
    \$var: int64 total <- 1000;
    \$var: int64 i <- shard_index(envp);
    \$var: int64 n <- shard_count(envp);
    \$var: Arr[uint8:64] name;
    \$var: int64 at <- 0;
    \$var: ptr base <- "range.";
    \$while (load_u8(base + at) != 0) { name[at] <- load_u8(base + at); at <- at + 1; }
    at <- put((&name) as ptr, at, i);
    name[at] <- 0;
    \$var: Arr[uint8:64] text;
    \$var: int64 t <- put((&text) as ptr, 0, shard_start(total, n, i));
    text[t] <- 32; t <- t + 1;
    t <- put((&text) as ptr, t, shard_end(total, n, i));
    text[t] <- 10; t <- t + 1;
    \$var: int64 fd <- \$sys_call(2, (&name) as ptr, 577, 420);
    \$if (fd < 0) { \$ret 3; }
    \$sys_call(1, fd, (&text) as ptr, t);
    \$sys_call(3, fd);
    \$ret 0;
}
EOT
sed -i 's/fab_number_text/shard_put_number/' "$W/ranges.vtra"
cat >> "$W/ranges.vtra" <<'EOT'
$unsafe $fn: shard_put_number(ptr dst, int64 v) -> int64 {
    $var: Arr[uint8:24] digits;
    $var: int64 at <- 23;
    $var: int64 rest <- v;
    $loop { digits[at] <- (48 + rest % 10) as uint8; rest <- rest // 10; at <- at - 1; $if (rest == 0) { $break; } }
    $var: int64 n <- 23 - at;
    $var: int64 i <- 0;
    $while (i < n) { store_u8(dst + i, digits[at + 1 + i]); i <- i + 1; }
    $ret n;
}
EOT
sh "$NATIVE" --privilege=off --emit-vbf "$W/ranges.vbf" "$W/ranges.vtra" -o "$W/ranges" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
R=$W/ranges.vbf

# the host: four cores on two nodes, two GPUs (the second twice as heavy), a TPU that nothing can launch, a virtual video card that is no device
H=$W/host
mkdir -p "$H/sys/devices/system/cpu" "$H/sys/devices/system/node/node0" "$H/sys/devices/system/node/node1" "$H/sys/bus/pci/devices" "$H/etc/vetra"
printf '0-3\n' > "$H/sys/devices/system/cpu/online"; printf '0-1\n' > "$H/sys/devices/system/node/online"
printf '0-1\n' > "$H/sys/devices/system/node/node0/cpulist"; printf '2-3\n' > "$H/sys/devices/system/node/node1/cpulist"
printf 'Node 0 MemTotal:       4194304 kB\n' > "$H/sys/devices/system/node/node0/meminfo"; printf 'Node 1 MemTotal:       4194304 kB\n' > "$H/sys/devices/system/node/node1/meminfo"
pci() { d=$H/sys/bus/pci/devices/$1; mkdir -p "$d"; printf '%s\n' "$2" > "$d/class"; printf '%s\n' "$3" > "$d/vendor"; printf '%s\n' "$4" > "$d/device"; }
pci 0000:01:00.0 0x030200 0x10de 0x2330
pci 0000:02:00.0 0x030000 0x1002 0x744c
pci 0000:03:00.0 0x120000 0x1ae0 0x0062
pci 0000:00:02.0 0x030000 0x1234 0x1111
cat > "$W/launch.sh" <<'EOT'
#!/bin/sh
echo "$VETRA_DEVICE units=$VETRA_DEVICE_UNITS shard=$VETRA_SHARD of $VETRA_SHARDS group=${VETRA_GROUP:-0}" >> "$FABRIC_LOG"
exec "$@"
EOT
chmod +x "$W/launch.sh"
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 500\nweight gpu 1 1000\n' "$W/launch.sh" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
export FABRIC_LOG=$W/launch.log

run() { # commands -> $W/out
  rm -f "$H/run/vetra/hosts/weights"
  : > "$FABRIC_LOG"
  printf "$1" | timeout 120 "$HOST" "$EXEC" --root "$H" >"$W/out" 2>"$W/err"; got=$?
}
ok() { pass=$((pass+1)); }
bad_() { fail=$((fail+1)); echo "FAIL $1"; shift; for x in "$@"; do echo "  $x" | cut -c1-300; done; }

progress_step pools
run "pools\nstop\n"
want='device 0 cpu:0 state up units 2 workers 2 memory 4294967296 used 0 weight 16 node 0
device 1 cpu:1 state up units 2 workers 2 memory 4294967296 used 0 weight 16 node 1
device 2 gpu:0 state up units 0 workers 1 memory 0 used 0 weight 500 node -1
device 3 gpu:1 state up units 0 workers 1 memory 0 used 0 weight 1000 node -1
device 4 tpu:0 state detected units 0 workers 0 memory 0 used 0 weight 1024 node -1'
if [ "$got" = 0 ] && [ "$(grep '^device ' "$W/out")" = "$want" ]; then ok; else bad_ pools "status $got" "$(grep '^device ' "$W/out")"; fi

progress_step run_on_gpu
run "run on gpu $G\nstop\n"
if [ "$got" = 0 ] && grep -q '^job 1 status 0' "$W/out" && grep -q '^place 1 gpu:' "$W/out" && [ "$(wc -l < "$FABRIC_LOG")" = 1 ] && grep -q 'shard=0 of 1 group=0' "$FABRIC_LOG"; then ok; else bad_ run_on_gpu "status $got" "$(cat "$W/out")" "$(cat "$FABRIC_LOG")"; fi

progress_step run_on_exact_gpu
run "run on gpu:0 $G\nrun on gpu:1 $G\nstop\n"
if [ "$got" = 0 ] && grep -q '^place 1 gpu:0' "$W/out" && grep -q '^place 2 gpu:1' "$W/out" && grep -q '^gpu:0 ' "$FABRIC_LOG" && grep -q '^gpu:1 ' "$FABRIC_LOG"; then ok; else bad_ run_on_exact_gpu "status $got" "$(cat "$W/out")" "$(cat "$FABRIC_LOG")"; fi

progress_step refused_without_device
run "run on tpu $G\nrun on dpu $G\nrun on gpu:7 $G\nrun on cpu $G\nstop\n"
if [ "$got" = 1 ] && [ "$(grep -c 'error no device can run this job' "$W/out")" = 3 ] && grep -q '^job 1 status dropped' "$W/out" && grep -q '^job 4 status 0' "$W/out" && [ ! -s "$FABRIC_LOG" ]; then ok; else bad_ refused_without_device "status $got" "$(cat "$W/out")"; fi

progress_step preference_falls_to_next_kind
run "run on tpu,cpu $G\nstop\n"
if [ "$got" = 0 ] && grep -q '^place 1 cpu:' "$W/out" && grep -q '^job 1 status 0' "$W/out"; then ok; else bad_ preference "status $got" "$(cat "$W/out")"; fi

progress_step default_is_cpu_and_pinned
run "run $G\nrun $G\nrun $G\nrun $G\nstop\n"
cores=$(grep '^place ' "$W/out" | sed -n 's/.* core \([0-9]*\)$/\1/p' | sort -u | tr '\n' ' ')
if [ "$got" = 0 ] && [ "$(grep -c '^place [0-9]* cpu:' "$W/out")" = 4 ] && [ -n "$cores" ]; then ok; else bad_ default_cpu "status $got" "cores: $cores" "$(cat "$W/out")"; fi

progress_step cpu_and_gpu_at_once
run "run on gpu $S\nrun on cpu $S\nrun on gpu $S\nstop\n"
first_job=$(grep -n '^job ' "$W/out" | head -1 | cut -d: -f1); last_place=$(grep -n '^place ' "$W/out" | tail -1 | cut -d: -f1)
if [ "$got" = 0 ] && [ "$(grep -c '^place ' "$W/out")" = 3 ] && [ "$last_place" -lt "$first_job" ] && [ "$(grep -c 'status 0' "$W/out")" = 3 ]; then ok; else bad_ cpu_and_gpu_at_once "status $got" "$(cat "$W/out")"; fi

progress_step scatter_by_weight
run "scatter 12 on gpu $G\nstop\n"
n0=$(grep -c '^gpu:0 ' "$FABRIC_LOG"); n1=$(grep -c '^gpu:1 ' "$FABRIC_LOG")
shards=$(sed -n 's/.*shard=\([0-9]*\) of 12.*/\1/p' "$FABRIC_LOG" | sort -n | tr '\n' ' ')
if [ "$got" = 0 ] && grep -q '^group 1 shards 12 status 0' "$W/out" && [ "$n0" = 4 ] && [ "$n1" = 8 ] && [ "$shards" = "0 1 2 3 4 5 6 7 8 9 10 11 " ] && ! grep -q 'group=0' "$FABRIC_LOG"; then ok; else bad_ scatter_by_weight "status $got" "gpu0 $n0 gpu1 $n1 shards $shards" "$(cat "$W/out")"; fi

progress_step scatter_over_cores
run "scatter 8 on cpu $G\nstop\n"
c0=$(grep -c '^place [0-9]* cpu:0' "$W/out"); c1=$(grep -c '^place [0-9]* cpu:1' "$W/out")
if [ "$got" = 0 ] && grep -q '^group 1 shards 8 status 0' "$W/out" && [ "$c0" = 4 ] && [ "$c1" = 4 ]; then ok; else bad_ scatter_over_cores "status $got" "cpu0 $c0 cpu1 $c1" "$(cat "$W/out")"; fi

progress_step scatter_mixed
run "scatter 20 on gpu,cpu $G\nstop\n"
total=$(( $(grep -c '^place ' "$W/out") ))
if [ "$got" = 0 ] && grep -q '^group 1 shards 20 status 0' "$W/out" && [ "$total" = 20 ]; then ok; else bad_ scatter_mixed "status $got" "$(cat "$W/out")"; fi

progress_step scatter_failure_is_reported
run "scatter 6 on gpu $B\nstop\n"
if [ "$got" = 1 ] && grep -q '^group 1 shards 6 status 7' "$W/out"; then ok; else bad_ scatter_failure "status $got" "$(cat "$W/out")"; fi

progress_step launcher_missing
printf 'bind gpu 0 /nonexistent/launcher\nbind gpu 1 %s\n' "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
run "run on gpu:0 $G\nrun on gpu:1 $G\nrun on cpu $G\nstop\n"
if [ "$got" = 1 ] && grep -q '^job 1 status 70' "$W/out" && grep -q '^job 2 status 0' "$W/out" && grep -q '^job 3 status 0' "$W/out"; then ok; else bad_ launcher_missing "status $got" "$(cat "$W/out")"; fi
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 500\nweight gpu 1 1000\n' "$W/launch.sh" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"

progress_step bad_commands
run "run on $G\nrun on gpu,,cpu $G\nscatter 0 on gpu $G\nscatter 99 on gpu $G\nscatter x $G\nscatter 3 on tpu $G\nrun on gpu\nrun on cpu $G\nstop\n"
if [ "$got" = 1 ] && grep -q '^job [0-9]* status 0' "$W/out" && [ "$(grep -c '^job .* status 0' "$W/out")" = 1 ]; then ok; else bad_ bad_commands "status $got" "$(cat "$W/out")"; fi

progress_step order_and_device
run "run on gpu $S\nafter 1 on cpu $G\nafter 2 on gpu $B\nafter 3 on gpu $G\nstop\n"
if [ "$got" = 1 ] && grep -q '^job 1 status 0' "$W/out" && grep -q '^job 2 status 0' "$W/out" && grep -q '^job 3 status 7' "$W/out" && grep -q '^job 4 status dropped' "$W/out"; then ok; else bad_ order_and_device "status $got" "$(cat "$W/out")"; fi

progress_step weights_follow_measured_speed
cat > "$W/launch_fast.sh" <<'EOT'
#!/bin/sh
echo "$VETRA_DEVICE shard=$VETRA_SHARD" >> "$FABRIC_LOG"
sleep 0.1
exec "$@"
EOT
cat > "$W/launch_slow.sh" <<'EOT'
#!/bin/sh
echo "$VETRA_DEVICE shard=$VETRA_SHARD" >> "$FABRIC_LOG"
sleep 0.5
exec "$@"
EOT
chmod +x "$W/launch_fast.sh" "$W/launch_slow.sh"
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 1000\nweight gpu 1 1000\n' "$W/launch_fast.sh" "$W/launch_slow.sh" > "$H/etc/vetra/fabric.devices"
rm -f "$H/run/vetra/hosts/weights"
: > "$FABRIC_LOG"
{ printf "scatter 8 on gpu $G\n"; sleep 6; printf "pools\nscatter 12 on gpu $G\nstop\n"; } | timeout 120 "$HOST" "$EXEC" --root "$H" >"$W/out" 2>"$W/err"; got=$?
w0=$(sed -n 's/^weight gpu:0 1000 -> \([0-9]*\)$/\1/p' "$W/out"); w1=$(sed -n 's/^weight gpu:1 1000 -> \([0-9]*\)$/\1/p' "$W/out")
second0=$(sed -n '/^group 1 /,$p' "$W/out" | grep -c '^place [0-9]* gpu:0')
if [ "$got" = 0 ] && [ -n "$w0" ] && [ -n "$w1" ] && [ "$w0" -gt 1000 ] && [ "$w1" -lt 1000 ] && grep -q "^device 2 gpu:0 .* weight $w0 " "$W/out" && [ "$second0" -ge 7 ]; then ok; else bad_ weights_follow_measured_speed "status $got" "w0=$w0 w1=$w1 second0=$second0" "$(grep -v '^place' "$W/out")"; fi

progress_step learned_weights_are_kept
saved=$(cat "$H/run/vetra/hosts/weights" 2>/dev/null)
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 1000\nweight gpu 1 1000\n' "$W/launch_fast.sh" "$W/launch_slow.sh" > "$H/etc/vetra/fabric.devices"
printf 'pools\nstop\n' | timeout 60 "$HOST" "$EXEC" --root "$H" >"$W/out2" 2>&1
w0=$(sed -n 's/^device 2 gpu:0 .* weight \([0-9]*\) .*/\1/p' "$W/out2")
if echo "$saved" | grep -q '^weight gpu 0 ' && [ -n "$w0" ] && [ "$w0" != 1000 ] && echo "$saved" | grep -q "^weight gpu 0 $w0\$"; then ok; else bad_ learned_weights_kept "saved: $saved" "w0=$w0" "$(grep '^device' "$W/out2")"; fi

progress_step one_device_alone_keeps_weight
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 1000\nweight gpu 1 1000\n' "$W/launch_fast.sh" "$W/launch_slow.sh" > "$H/etc/vetra/fabric.devices"
run "scatter 6 on gpu:0 $G\nstop\n"
if [ "$got" = 0 ] && ! grep -q '^weight ' "$W/out" && grep -q '^group 1 shards 6 status 0' "$W/out"; then ok; else bad_ one_device_alone "status $got" "$(cat "$W/out")"; fi

progress_step device_memory_is_a_budget
size=$(wc -c < "$S")
printf 'device npu 1 %s 100 %s\nbind gpu 0 %s\n' "$((size / 2))" "$W/launch.sh" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
run "run on npu $G\nstop\n"
refused=$(grep -c 'error the container does not fit the memory of the device' "$W/out")
printf 'device npu 1 %s 100 %s\n' "$((size * 3 / 2))" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
run "run on npu $S\nrun on npu $S\nstop\n"
first_end=$(grep -n '^job 1 status 0' "$W/out" | cut -d: -f1); second_place=$(grep -n '^place 2 ' "$W/out" | cut -d: -f1)
if [ "$refused" = 1 ] && [ "$got" = 0 ] && [ -n "$first_end" ] && [ -n "$second_place" ] && [ "$second_place" -gt "$first_end" ] && grep -q '^job 2 status 0' "$W/out"; then ok; else bad_ device_memory "refused=$refused status $got first_end=$first_end second_place=$second_place" "$(cat "$W/out")"; fi

progress_step cuda_launcher_without_driver
printf 'bind gpu 0 %s\nbind gpu 1 %s\n' "$W/cuda_launcher" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
run "run on gpu:0 $G\nrun on gpu:1 $G\nstop\n"
if [ "$got" = 1 ] && grep -q '^place 1 gpu:0' "$W/out" && grep -q '^job 1 status 81' "$W/out" && grep -q '^job 2 status 0' "$W/out" && grep -q 'CUDA driver or the device is not there' "$W/err"; then ok; else bad_ cuda_without_driver "status $got" "$(cat "$W/out")" "$(cat "$W/err")"; fi

progress_step cuda_launcher_refuses_system_calls
run "run on gpu:0 $C\nstop\n"
if [ "$got" = 1 ] && grep -q '^job 1 status 90' "$W/out" && grep -q 'host system call' "$W/err" && grep -q 'cannot be turned into PTX' "$W/err"; then ok; else bad_ cuda_refuses_calls "status $got" "$(cat "$W/out")" "$(cat "$W/err")"; fi

progress_step one_program_spread_over_devices
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 30\nweight gpu 1 60\n' "$W/launch.sh" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
mkdir -p "$W/ranges_out"; rm -f "$W/ranges_out"/range.*
cd "$W/ranges_out"; run "scatter 13 on any $R\nstop\n"; cd "$ROOT"
cat "$W/ranges_out"/range.* 2>/dev/null | sort -n > "$W/ranges_all"
files=$(ls "$W/ranges_out" | grep -c '^range\.')
tiles=$(awk 'BEGIN{e=0;ok=1} {if ($1!=e) ok=0; e=$2} END{print (ok && e==1000) ? "yes" : "no"}' "$W/ranges_all")
if [ "$got" = 0 ] && [ "$files" = 13 ] && [ "$tiles" = yes ] && grep -q '^group 1 shards 13 status 0' "$W/out"; then ok; else bad_ one_program_spread "status $got files=$files tiles=$tiles" "$(cat "$W/ranges_all")" "$(cat "$W/out")"; fi

progress_step spread_follows_the_weights
g0=$(grep -c '^place [0-9]* gpu:0' "$W/out"); g1=$(grep -c '^place [0-9]* gpu:1' "$W/out"); cp=$(grep -c '^place [0-9]* cpu:' "$W/out")
if [ "$((g0 + g1 + cp))" = 13 ] && [ "$g1" -gt "$g0" ] && [ "$cp" -ge 1 ]; then ok; else bad_ spread_follows_weights "gpu0=$g0 gpu1=$g1 cpu=$cp"; fi

progress_step amd_launcher_without_runtime
printf 'bind gpu 0 %s\nbind gpu 1 %s\n' "$W/amd_launcher" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
run "run on gpu:0 $G\nrun on gpu:0 $C\nstop\n"
if [ "$got" = 1 ] && grep -q '^job 1 status 81' "$W/out" && grep -q '^job 2 status 90' "$W/out" && grep -q 'HIP runtime is not there' "$W/err"; then ok; else bad_ amd_launcher "status $got" "$(cat "$W/out")" "$(cat "$W/err")"; fi

progress_step remote_launcher_runs_through_the_transport
printf 'device dpu 4 0 64 %s\n' "$W/remote_launcher" > "$H/etc/vetra/fabric.devices"
export VETRA_REMOTE="sh -c" VETRA_TARGET=x86_64-linux
run "run on dpu $G\nrun on dpu $B\nstop\n"
unset VETRA_REMOTE VETRA_TARGET
if [ "$got" = 1 ] && grep -q '^place 1 dpu:0' "$W/out" && grep -q '^job 1 status 0' "$W/out" && grep -q '^job 2 status 7' "$W/out"; then ok; else bad_ remote_launcher "status $got" "$(cat "$W/out")" "$(cat "$W/err")"; fi

progress_step remote_launcher_needs_a_transport
unset VETRA_REMOTE
run "run on dpu $G\nstop\n"
if [ "$got" = 1 ] && grep -q '^job 1 status 92' "$W/out" && grep -q 'no transport is named' "$W/err"; then ok; else bad_ remote_no_transport "status $got" "$(cat "$W/out")" "$(cat "$W/err")"; fi

progress_step remote_device_is_a_pool_member
printf 'device dpu 4 0 64 %s\nbind gpu 0 %s\nweight gpu 0 64\n' "$W/remote_launcher" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
export VETRA_REMOTE="sh -c" VETRA_TARGET=x86_64-linux
run "scatter 8 on dpu,gpu $G\nstop\n"
unset VETRA_REMOTE VETRA_TARGET
if [ "$got" = 0 ] && grep -q '^group 1 shards 8 status 0' "$W/out" && [ "$(grep -c '^place [0-9]* dpu:0' "$W/out")" = 4 ] && [ "$(grep -c '^place [0-9]* gpu:0' "$W/out")" = 4 ]; then ok; else bad_ remote_pool "status $got" "$(cat "$W/out")"; fi

progress_step par_for_over_shards
cat > "$W/spread.vtra" <<EOT
\$lang: 6;
\$import: $ROOT/vetra/vdk/vre/vlib/_base/concurrency/execution/par;
\$import: $ROOT/vetra/vdk/vre/vvm/exec/fabric/shard::*;
\$import: $ROOT/vetra/vdk/vre/vlib/_base/sync/primitives/base/word_ops;
\$static: uint64 count;
\$static: Arr[uint8:8] one;
\$unsafe \$fn: mark(fd: int64, x: int64) -> void {
    one[0] <- 1;
    \$sys_call(18, fd, (&one) as ptr, 1, x);
    atomic_fetch_add_u64((&count) as ptr as &uint8, 1);
}
\$unsafe \$fn: put_number(ptr dst, int64 v) -> int64 {
    \$var: Arr[uint8:24] digits;
    \$var: int64 at <- 23;
    \$var: int64 rest <- v;
    \$loop { digits[at] <- (48 + rest % 10) as uint8; rest <- rest // 10; at <- at - 1; \$if (rest == 0) { \$break; } }
    \$var: int64 n <- 23 - at;
    \$var: int64 i <- 0;
    \$while (i < n) { store_u8(dst + i, digits[at + 1 + i]); i <- i + 1; }
    \$ret n;
}
\$unsafe \$fn: main(argc: int64, argv: ptr) -> int64 {
    \$var: ptr envp <- argv + (argc + 1) * 8;
    \$var: int64 fd <- \$sys_call(2, "marks", 1, 0);
    \$if (fd < 0) { \$ret 3; }
    \$par_for: (x in 0..5000; \$pool <- "shard"; \$chunk <- 16) { mark(fd, x); }
    \$sys_call(3, fd);
    \$var: Arr[uint8:64] name;
    \$var: ptr base <- "total.";
    \$var: int64 at <- 0;
    \$while (load_u8(base + at) != 0) { name[at] <- load_u8(base + at); at <- at + 1; }
    at <- at + put_number((&name) as ptr + at, shard_index(envp));
    name[at] <- 0;
    \$var: Arr[uint8:32] text;
    \$var: int64 t <- put_number((&text) as ptr, count as int64);
    text[t] <- 10; t <- t + 1;
    \$var: int64 out <- \$sys_call(2, (&name) as ptr, 577, 420);
    \$if (out < 0) { \$ret 4; }
    \$sys_call(1, out, (&text) as ptr, t);
    \$sys_call(3, out);
    \$ret 0;
}
EOT
sh "$NATIVE" --privilege=off --emit-vbf "$W/spread.vbf" "$W/spread.vtra" -o "$W/spread" >"$W/log" 2>&1 || { cat "$W/log"; exit 1; }
printf 'bind gpu 0 %s\nbind gpu 1 %s\nweight gpu 0 30\nweight gpu 1 60\n' "$W/launch.sh" "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
mkdir -p "$W/spread_out"; rm -f "$W/spread_out"/*; head -c 5000 /dev/zero > "$W/spread_out/marks"
cd "$W/spread_out"; run "scatter 9 on any $W/spread.vbf\nstop\n"; cd "$ROOT"
zeros=$(tr -d '\001' < "$W/spread_out/marks" | wc -c)
sum=$(cat "$W/spread_out"/total.* 2>/dev/null | awk '{s+=$1} END{print s+0}')
nfiles=$(ls "$W/spread_out" | grep -c '^total\.')
if [ "$got" = 0 ] && [ "$zeros" = 0 ] && [ "$sum" = 5000 ] && [ "$nfiles" = 9 ] && grep -q '^group 1 shards 9 status 0' "$W/out"; then ok; else bad_ par_for_over_shards "status $got unmarked=$zeros sum=$sum files=$nfiles" "$(cat "$W/out" | grep -v '^place\|^job')" "$(head -3 "$W/err")"; fi

progress_step device_jobs_live_in_the_vram_tier
printf 'bind gpu 0 %s\n' "$W/launch.sh" > "$H/etc/vetra/fabric.devices"
run "run on gpu:0 $G\nrun on cpu $G\nstop\n"
size=$(wc -c < "$G")
if [ "$got" = 0 ] && grep -q '^place 1 gpu:0 vram [0-9][0-9]*' "$W/out" && ! grep '^place 2 ' "$W/out" | grep -q vram && grep -q '^job 1 status 0' "$W/out"; then ok; else bad_ vram_tier "status $got" "$(cat "$W/out")"; fi

progress_step par_for_gpu_pool_runs_on_the_cpu_without_a_gpu
mkdir -p "$W/gp"
cat > "$W/gp/loop.vtra" <<EOT
\$lang: 6;
\$import: $ROOT/vetra/vdk/vre/vlib/_base/concurrency/execution/par;
\$import: $ROOT/vetra/vdk/vre/vlib/_base/hw/gpu/par_gpu;
\$unsafe \$fn: main(argc: int64, argv: ptr) -> int64 {
    \$var: int64 n <- 1000;
    \$var: ptr a <- \$sys_mmap(n * 8) as ptr;
    \$var: ptr b <- \$sys_mmap(n * 8) as ptr;
    \$var: int64 k <- 3;
    \$var: int64 i <- 0;
    \$while (i < n) { store_i64(a + i * 8, i * 2); i <- i + 1; }
    \$par_for: (x in 0..n; \$pool <- "gpu"; \$in <- (a: n * 8); \$out <- (b: n * 8); \$args <- (k)) {
        \$var: int64 v <- load_i64(a + x * 8);
        store_i64(b + x * 8, v * k + x);
    }
    \$var: int64 sum <- 0;
    i <- 0;
    \$while (i < n) { sum <- sum + load_i64(b + i * 8); i <- i + 1; }
    \$if (sum != 7 * (n * (n - 1) // 2)) { \$ret 1; }
    \$ret 0;
}
EOT
COMPL=$COMPL PBC=$PBC sh "$NATIVE" --privilege=off "$W/gp/loop.vtra" -o "$W/gp/loop" > "$W/gp/build.txt" 2>&1
"$W/gp/loop" 2> "$W/gp/err.txt"; got=$?
if [ "$got" = 0 ] && [ -s "$W/gp/loop.par_kernel_1.ptx" ] && grep -q "no gpu to run on" "$W/gp/err.txt"; then ok; else bad_ par_for_gpu_cpu "status $got" "$(cat "$W/gp/build.txt" "$W/gp/err.txt" | head -5)"; fi

progress_step par_for_gpu_pool_goes_through_the_launcher
cp "$W/gp/loop" "$W/gp/loop.par_kernel_1.ptx" "$W/gp/t1/" 2>/dev/null || { mkdir -p "$W/gp/t1"; cp "$W/gp/loop" "$W/gp/loop.par_kernel_1.ptx" "$W/gp/t1/"; }
cat > "$W/gp/t1/vetra_par_kernel" <<'EOT'
#!/usr/bin/python3 -I
import sys, mmap, struct
a = sys.argv
lo, n, k, fd, total = int(a[4]), int(a[5]), int(a[6]), int(a[7]), int(a[8])
open(sys.argv[0] + ".seen", "w").write(" ".join(a[2:]) + "\n")
params = [(int(a[9 + 2 * j]), int(a[10 + 2 * j])) for j in range(k)]
m = mmap.mmap(fd, total)
offs = []; at = 0
for kind, word in params:
    offs.append(at)
    if kind: at += (word + 7) // 8 * 8
for x in range(lo, lo + n):
    v = struct.unpack_from("<q", m, offs[0] + x * 8)[0]
    struct.pack_into("<q", m, offs[1] + x * 8, v * params[2][1] + x)
EOT
chmod +x "$W/gp/t1/vetra_par_kernel"
"$W/gp/t1/loop" 2> "$W/gp/t1/err.txt"; got=$?
if [ "$got" = 0 ] && [ ! -s "$W/gp/t1/err.txt" ] && grep -q '^par_kernel_1 0 0 1000 3 3 16000 1 8000 2 8000 0 3$' "$W/gp/t1/vetra_par_kernel.seen"; then ok; else bad_ par_for_gpu_launcher "status $got" "$(cat "$W/gp/t1/err.txt" "$W/gp/t1/vetra_par_kernel.seen" 2>&1 | head -5)"; fi

progress_step par_for_gpu_pool_stops_when_the_launcher_fails
sed -i 's/^import sys, mmap, struct$/import sys, mmap, struct\nsys.exit(7)/' "$W/gp/t1/vetra_par_kernel"
"$W/gp/t1/loop" 2> "$W/gp/t1/err.txt"; got=$?
if [ "$got" = 77 ] && grep -q "launch of the loop failed" "$W/gp/t1/err.txt"; then ok; else bad_ par_for_gpu_failure "status $got" "$(cat "$W/gp/t1/err.txt")"; fi

echo "fabric host: passed $pass, failed $fail"
[ "$fail" = 0 ]
