#!/bin/sh
# usage: run.sh [compiler]   the priority fabric: ring zero boot of the two kernels (boot.vtra, own privilege line) and the whole fabric in one image (boot_fabric.vtra,
# built with --privilege=off, the loader and test mode)
C=${1:-/root/.tmp/compl_stable}
H=$(cd "$(dirname "$0")" && pwd)
cd "$H" || exit 1
rc=0
$C boot.vtra -o /root/.tmp/prio_boot.x 2>&1 | head -5; /root/.tmp/prio_boot.x; r=$?; echo "boot rc=$r"; [ $r -eq 0 ] || rc=1
$C --privilege=off boot_fabric.vtra -o /root/.tmp/prio_fabric.x 2>&1 | grep -v warning | head -5; /root/.tmp/prio_fabric.x; r=$?; echo "fabric rc=$r"; [ $r -eq 0 ] || rc=1
rm -f /root/.tmp/prio_boot.x /root/.tmp/prio_fabric.x
exit $rc
