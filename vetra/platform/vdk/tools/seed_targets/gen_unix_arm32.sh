#!/bin/sh
# gen_unix_arm32.sh : (re)write the thin per-target files of the arm32 unix-family kits (linux android freebsd).
# Every file only sets the target flags and includes the shared implementation in seed/targets/common. Deterministic.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../seed/targets}
mk() {  # os extra-flags sysmap
    os=$1; flags=$2; map=$3
    d=$OUT/arm32/$os; mkdir -p "$d"
    {
        echo "# target.inc : flags of the arm32 $os kit."
        echo ".set FMT_ELF, 1"
        echo ".set ARCH_ARM32, 1"
        for f in $flags; do echo ".set $f, 1"; done
    } > "$d/target.inc"
    head3() { printf '# %s : arm32 %s kit.\n.include "target.inc"\n.include "common/arm32.inc"\n' "$1" "$os"; }
    { head3 start.s; printf '.include "common/unix_arm32_start.inc"\nFOOTER\n'; } > "$d/start.s"
    { head3 syscalls.s; printf '.include "common/unix_consts.inc"\n.include "sysall.inc"\n.include "common/%s"\n.include "common/unix_arm32_sys.inc"\nFOOTER\n' "$map"; } > "$d/syscalls.s"
    { head3 abi.s; printf '.include "common/abi_aapcs_arm32.inc"\nFOOTER\n'; } > "$d/abi.s"
    { head3 tls.s; printf '.include "common/unix_consts.inc"\n.include "common/tls_unix_arm32.inc"\nFOOTER\n'; } > "$d/tls.s"
    { head3 atomics.s; printf '.include "common/atomics_arm32.inc"\nFOOTER\n'; } > "$d/atomics.s"
    { head3 jit.s; printf '.include "common/unix_consts.inc"\n.include "common/jit_unix_arm32.inc"\nFOOTER\n'; } > "$d/jit.s"
    { head3 header.s; printf '.include "common/hdr_data_arm.inc"\n.include "common/hdr_build_arm32.inc"\nFOOTER\n'; } > "$d/header.s"
    { head3 selftest.s; printf '.include "common/unix_consts.inc"\n.include "common/selftest_unix_arm32.inc"\nFOOTER\n'; } > "$d/selftest.s"
}
mk linux   "OS_LINUX OS_LINUXLIKE"     sysmap_linux_arm32.inc
mk android "OS_ANDROID OS_LINUXLIKE"   sysmap_linux_arm32.inc
mk freebsd "OS_FREEBSD OS_BSDSTYLE"    sysmap_freebsd_arm32.inc
