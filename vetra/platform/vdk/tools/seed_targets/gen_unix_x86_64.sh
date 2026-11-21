#!/bin/sh
# gen_unix_x86_64.sh : (re)write the thin per-target files of the x86_64 unix-family kits (linux android freebsd netbsd openbsd macos).
# Every file only sets the target flags and includes the shared implementation in seed/targets/common. Deterministic.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../seed/targets}
mk() {  # os fmt extra-flags sysmap
    os=$1; fmt=$2; flags=$3; map=$4
    d=$OUT/x86/sixtyfour/$os; mkdir -p "$d"
    {
        echo "# target.inc : flags of the x86_64 $os kit."
        echo ".set FMT_$fmt, 1"
        echo ".set ARCH_X86_64, 1"
        for f in $flags; do echo ".set $f, 1"; done
    } > "$d/target.inc"
    head3() { printf '# %s : x86_64 %s kit.\n.include "target.inc"\n.include "common/x86_64.inc"\n' "$1" "$os"; }
    { head3 start.s; echo '.include "common/unix_x86_64_start.inc"'; } > "$d/start.s"
    { head3 syscalls.s; printf '.include "common/unix_consts.inc"\n.include "sysall.inc"\n.include "common/%s"\n.include "common/unix_x86_64_sys.inc"\nFOOTER\n' "$map"; } > "$d/syscalls.s"
    { head3 abi.s; printf '.include "common/abi_sysv_x86_64.inc"\nFOOTER\n'; } > "$d/abi.s"
    { head3 tls.s; printf '.include "common/unix_consts.inc"\n.include "common/tls_unix_x86_64.inc"\nFOOTER\n'; } > "$d/tls.s"
    { head3 atomics.s; printf '.include "common/atomics_x86_64.inc"\nFOOTER\n'; } > "$d/atomics.s"
    { head3 jit.s; printf '.include "common/unix_consts.inc"\n.include "common/jit_unix_x86_64.inc"\nFOOTER\n'; } > "$d/jit.s"
    { head3 header.s; printf '.include "common/hdr_data.inc"\n.include "common/hdr_build_x86_64.inc"\nFOOTER\n'; } > "$d/header.s"
    { head3 selftest.s; printf '.include "common/unix_consts.inc"\n.include "common/selftest_unix_x86_64.inc"\n'; } > "$d/selftest.s"
}
mk linux   ELF   "OS_LINUX OS_LINUXLIKE"                 sysmap_linux_x86_64.inc
mk android ELF   "OS_ANDROID OS_LINUXLIKE"               sysmap_linux_x86_64.inc
mk freebsd ELF   "OS_FREEBSD OS_BSDSTYLE"                sysmap_freebsd_x86_64.inc
mk netbsd  ELF   "OS_NETBSD OS_BSDSTYLE"                 sysmap_netbsd_x86_64.inc
mk openbsd ELF   "OS_OPENBSD OS_BSDSTYLE"                sysmap_openbsd_x86_64.inc
mk macos   MACHO "OS_MACOS OS_BSDSTYLE"                  sysmap_macos_x86_64.inc
