#!/bin/sh
# run.sh : the gate of the host probes of std/core/platform_info: the fixture parsers (platform_pure, known answers) and the live probes (probe_host) against uname(1), nproc(1) and
# /proc/cpuinfo. Prints "ok <name>" or "FAIL <name>" per check and "platform_info probes: n checks, m failures".
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
fail=0; total=0
check() { total=$((total + 1)); if [ "$2" = ok ]; then echo "ok $1"; else echo "FAIL $1"; fail=$((fail + 1)); fi; }
sh "$HERE/../../support/runtime/run_suite.sh" "$HERE" || fail=$((fail + 1))
T=$(mktemp -d "${TMPDIR:-/tmp}/pinfo.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/../../support/runtime/build_unit.sh" "$HERE/probe_host.vtra" "$T/probe" > "$T/build.out" 2>&1 || { echo "FAIL build probe_host"; cat "$T/build.out"; exit 1; }
"$T/probe" > "$T/out.txt"
want() { grep "^$1=" "$T/out.txt" | sed "s/^$1=//"; }
[ "$(want system)" = "$(uname -s)" ] && check probe_system ok || check probe_system fail
[ "$(want node)" = "$(uname -n)" ] && check probe_node ok || check probe_node fail
[ "$(want release)" = "$(uname -r)" ] && check probe_release ok || check probe_release fail
[ "$(want version)" = "$(uname -v)" ] && check probe_version ok || check probe_version fail
[ "$(want machine)" = "$(uname -m)" ] && check probe_machine ok || check probe_machine fail
[ "$(want machine_after_refresh)" = "$(uname -m)" ] && check probe_refresh_reprobes ok || check probe_refresh_reprobes fail
[ "$(want processor_shallow)" = "" ] && check probe_processor_shallow_is_empty ok || check probe_processor_shallow_is_empty fail
cpu=$(grep -m1 -E '^(model name|Model|Processor|cpu model)[[:space:]]*:' /proc/cpuinfo | sed 's/^[^:]*:[[:space:]]*//')
[ "$(want processor_deep)" = "$cpu" ] && check probe_processor_deep ok || check probe_processor_deep fail
[ "$(want cpus)" = "$(nproc)" ] && check probe_cpu_count_vs_nproc ok || check probe_cpu_count_vs_nproc fail
[ "$(want short_buffer)" = "-5" ] && check probe_short_buffer ok || check probe_short_buffer fail
[ "$(want uname)" = "0" ] && [ "$(want uname_short)" = "-5" ] && [ "$(want raw_system_matches)" = "1" ] && check probe_uname_record ok || check probe_uname_record fail
[ "$(want refresh)" = "0" ] && check probe_refresh ok || check probe_refresh fail
[ "$(want runtime_version)" = "0.1.0" ] && check probe_runtime_version ok || check probe_runtime_version fail
[ "$(want runtime_compiler)" = "vetra 0.1.0 [linux-x86_64]" ] && check probe_runtime_compiler ok || check probe_runtime_compiler fail
[ "$(want runtime_build)" = "0 8 0" ] && check probe_runtime_build ok || check probe_runtime_build fail
[ "$(want mac_probe)" = "-4" ] && [ "$(want android_probe)" = "-4" ] && check probe_other_platforms_unsupported ok || check probe_other_platforms_unsupported fail
# a pinned CPU set: taskset limits the affinity mask, the count follows it
if command -v taskset > /dev/null; then
    [ "$(taskset -c 0 "$T/probe" | sed -n 's/^cpus=//p')" = 1 ] && check probe_cpu_count_follows_affinity ok || check probe_cpu_count_follows_affinity fail
fi
echo "platform_info probes: $total checks, $fail failures"
[ "$fail" -eq 0 ]
