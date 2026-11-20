#!/bin/sh
# gen_unix_aarch64.sh : (re)write the thin per-target files of the aarch64 unix-family kits (linux android freebsd netbsd openbsd macos ios).
# Every file only sets the target flags and includes the shared implementation in seed/targets/common. Deterministic.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../seed/targets}
mk() {  # os fmt extra-flags sysmap
    os=$1; fmt=$2; flags=$3; map=$4
    d=$OUT/aarch64/$os; mkdir -p "$d"
    {
        echo "# target.inc : flags of the aarch64 $os kit."
        echo ".set FMT_$fmt, 1"
        echo ".set ARCH_AARCH64, 1"
        for f in $flags; do echo ".set $f, 1"; done
    } > "$d/target.inc"
    head3() { printf '# %s : aarch64 %s kit.\n.include "target.inc"\n.include "common/aarch64.inc"\n' "$1" "$os"; }
    { head3 start.s; printf '.include "common/unix_aarch64_start.inc"\nFOOTER\n'; } > "$d/start.s"
    { head3 syscalls.s; printf '.include "common/unix_consts.inc"\n.include "sysall.inc"\n.include "common/%s"\n.include "common/unix_aarch64_sys.inc"\nFOOTER\n' "$map"; } > "$d/syscalls.s"
    { head3 abi.s; printf '.include "common/abi_aapcs_aarch64.inc"\nFOOTER\n'; } > "$d/abi.s"
    { head3 tls.s; printf '.include "common/unix_consts.inc"\n.include "common/tls_unix_aarch64.inc"\nFOOTER\n'; } > "$d/tls.s"
    { head3 atomics.s; printf '.include "common/atomics_aarch64.inc"\nFOOTER\n'; } > "$d/atomics.s"
    { head3 jit.s; printf '.include "common/unix_consts.inc"\n.include "common/jit_unix_aarch64.inc"\nFOOTER\n'; } > "$d/jit.s"
    { head3 header.s; printf '.include "common/hdr_data_arm.inc"\n.include "common/hdr_build_aarch64.inc"\nFOOTER\n'; } > "$d/header.s"
    { head3 selftest.s; printf '.include "common/unix_consts.inc"\n.include "common/selftest_unix_aarch64.inc"\nFOOTER\n'; } > "$d/selftest.s"
}
mk linux   ELF   "OS_LINUX OS_LINUXLIKE"                 sysmap_linux_aarch64.inc
mk android ELF   "OS_ANDROID OS_LINUXLIKE"               sysmap_linux_aarch64.inc
mk freebsd ELF   "OS_FREEBSD OS_BSDSTYLE"                sysmap_freebsd_aarch64.inc
mk netbsd  ELF   "OS_NETBSD OS_BSDSTYLE"                 sysmap_netbsd_aarch64.inc
mk openbsd ELF   "OS_OPENBSD OS_BSDSTYLE"                sysmap_openbsd_aarch64.inc
mk macos   MACHO "OS_MACOS OS_BSDSTYLE"                  sysmap_macos_aarch64.inc
mk ios     MACHO "OS_MACOS OS_IOS OS_BSDSTYLE"           sysmap_macos_aarch64.inc
