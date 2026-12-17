#!/bin/sh
# The probe and the policy of the fabric on a host described by a tree of files. Usage: devices_policy.sh <compl> <pbc>
set -u
ulimit -c 0
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
export COMPL=${1:?compl} PBC=${2:?pbc}
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/fabric.XXXXXXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
H=$W/host
mkdir -p "$H/sys/devices/system/cpu" "$H/sys/devices/system/node/node0" "$H/sys/devices/system/node/node1" "$H/sys/bus/pci/devices" "$H/etc/vetra" "$H/proc"
printf '0-7\n' > "$H/sys/devices/system/cpu/online"
printf '0-1\n' > "$H/sys/devices/system/node/online"
printf '0-3\n' > "$H/sys/devices/system/node/node0/cpulist"
printf '4-7\n' > "$H/sys/devices/system/node/node1/cpulist"
printf 'Node 0 MemTotal:       8388608 kB\n' > "$H/sys/devices/system/node/node0/meminfo"
printf 'Node 1 MemTotal:       8388608 kB\n' > "$H/sys/devices/system/node/node1/meminfo"
pci() { # address class vendor device [extra file value]
  d=$H/sys/bus/pci/devices/$1; mkdir -p "$d"
  printf '%s\n' "$2" > "$d/class"; printf '%s\n' "$3" > "$d/vendor"; printf '%s\n' "$4" > "$d/device"
  [ -n "${5:-}" ] && printf '%s\n' "$6" > "$d/$5"
  return 0
}
pci 0000:01:00.0 0x030200 0x10de 0x2330 numa_node 0
pci 0000:02:00.0 0x030000 0x1002 0x744c mem_info_vram_total 17163091968
pci 0000:03:00.0 0x120000 0x1ae0 0x0062
pci 0000:04:00.0 0x020700 0x15b3 0xa2d6
pci 0000:00:02.0 0x030000 0x1234 0x1111
pci 0000:05:00.0 0x020000 0x8086 0x10fb
cat > "$H/etc/vetra/fabric.devices" <<'EOT'
# a launcher for each GPU, a heavier second one, an NPU the probe cannot see, a DPU taken out
bind gpu 0 /bin/launch_a
bind gpu 1 /bin/launch_b
weight gpu 1 900
device npu 4 1073741824 300 /bin/launch_npu
bind dpu 0 /bin/launch_d
down dpu 0
nonsense line
device gpu x
EOT
mkdir -p "$W/bin"
sh "$ROOT/vetra/vdk/tools/vetrac/compile_native.sh" "$HERE/devices_policy.vtra" -o "$W/t" >"$W/log" 2>&1 || { cat "$W/log"; echo "FAIL build"; exit 1; }
"$W/t" "$H"; got=$?
if [ "$got" = 0 ]; then echo "fabric devices and policy: passed"; else echo "FAIL fabric devices and policy: code $got"; exit 1; fi
