#!/bin/sh
# diff_host.sh : differential layer of the time suite against the host clocks (POSIX sh, date, awk): the native wall clock against date +%s read before and after the run
# (nanosecond bounds: the kernel clock lies between the two reads), the monotonic clock against /proc/uptime before and after, a 50 ms sleep (at least 50 ms, less than 2 s), the process cpu clock
# after a busy loop (positive, not above the elapsed wall time plus 100 ms). SKIP(tool) when date or /proc/uptime is missing., the measured time stamp counter frequency within 10 percent of the cpu MHz line of /proc/cpuinfo.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
command -v date > /dev/null || { echo "SKIP(date)"; exit 0; }
[ -r /proc/uptime ] || { echo "SKIP(/proc/uptime)"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/timediff.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
fail=0; total=0
check() { total=$((total + 1)); if [ "$2" = ok ]; then echo "ok $1"; else echo "FAIL $1 ($3)"; fail=$((fail + 1)); fi; }
sh "$HERE/../../support/runtime/build_unit.sh" "$HERE/diff_clock.vtra" "$T/diff_clock" > "$T/build.out" 2>&1 || { echo "FAIL build"; cat "$T/build.out"; exit 1; }
up_ms() { awk '{ printf "%d", $1 * 1000 }' /proc/uptime; }
d0=$(date +%s%N); u0=$(up_ms)
( cd "$T" && ./diff_clock > out.txt )
u1=$(up_ms); d1=$(date +%s%N)
real_s=$(awk '$1 == "real" { print $2 }' "$T/out.txt"); real_n=$(awk '$1 == "real" { print $3 }' "$T/out.txt"); mono=$(awk '$1 == "mono" { print $2 }' "$T/out.txt")
slept=$(awk '$1 == "slept" { print $2 }' "$T/out.txt"); cpu=$(awk '$1 == "cpu" { print $2 }' "$T/out.txt")
real=$((real_s * 1000000000 + real_n))
[ "$real" -ge "$d0" ] && [ "$real" -le "$d1" ] && check wall_clock_against_date_ns ok || check wall_clock_against_date_ns fail "$real not in $d0..$d1"
mono_ms=$((mono / 1000000))
[ "$mono_ms" -ge $((u0 - 10)) ] && [ "$mono_ms" -le $((u1 + 10)) ] && check monotonic_against_uptime ok || check monotonic_against_uptime fail "$mono_ms not in $u0..$u1"
[ "$slept" -ge 50000000 ] && [ "$slept" -lt 2000000000 ] && check sleep_50ms ok || check sleep_50ms fail "$slept"
wall_ms=$((u1 - u0))
[ "$cpu" -gt 0 ] && [ "$((cpu / 1000000))" -le $((wall_ms + 100)) ] && check cpu_clock ok || check cpu_clock fail "cpu $cpu wall ${wall_ms}ms"
tschz=$(awk '$1 == "tschz" { print $2 }' "$T/out.txt")
mhz=$(awk -F: '/^cpu MHz/ { printf "%d", $2 * 1000000; exit }' /proc/cpuinfo)
if [ -n "$mhz" ] && [ "$mhz" -gt 0 ]; then [ "$tschz" -ge $((mhz * 90 / 100)) ] && [ "$tschz" -le $((mhz * 110 / 100)) ] && check tsc_frequency_against_cpuinfo ok || check tsc_frequency_against_cpuinfo fail "$tschz vs cpuinfo $mhz"; else echo "SKIP(cpu MHz absent from /proc/cpuinfo)"; fi
echo "diff_host: $total checks, $fail failures"
[ "$fail" -eq 0 ]
