#!/bin/sh
# gen_unix_x86_32.sh : (re)write the thin per-target files of the i386 unix-family kits (linux android freebsd). Deterministic.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../seed/targets}
mk() {  # os flags sysmap
    os=$1; flags=$2; map=$3
    d=$OUT/x86/thirtytwo/$os; mkdir -p "$d"
    { echo "# target.inc : flags of the x86_32 $os kit."; echo ".set FMT_ELF, 1"; echo ".set ARCH_X86_32, 1"; for f in $flags; do echo ".set $f, 1"; done; } > "$d/target.inc"
    h() { printf '# %s : x86_32 %s kit.\n.include "target.inc"\n.include "common/x86_32.inc"\n' "$1" "$os"; }
    { h start.s; echo '.include "common/unix_x86_32_start.inc"'; } > "$d/start.s"
    { h syscalls.s; printf '.include "common/unix_consts.inc"\n.include "sysall.inc"\n.include "common/%s"\n.include "common/unix_x86_32_sys.inc"\nFOOTER\n' "$map"; } > "$d/syscalls.s"
    { h abi.s; printf '.include "common/abi_cdecl_x86_32.inc"\nFOOTER\n'; } > "$d/abi.s"
    { h tls.s; printf '.include "common/unix_consts.inc"\n.include "common/tls_unix_x86_32.inc"\nFOOTER\n'; } > "$d/tls.s"
    { h atomics.s; printf '.include "common/atomics_x86_32.inc"\nFOOTER\n'; } > "$d/atomics.s"
    { h jit.s; printf '.include "common/unix_consts.inc"\n.include "common/jit_unix_x86_32.inc"\nFOOTER\n'; } > "$d/jit.s"
    { h header.s; printf '.include "common/hdr_data.inc"\n.include "common/hdr_build_x86_32.inc"\nFOOTER\n'; } > "$d/header.s"
    { h selftest.s; printf '.include "common/unix_consts.inc"\n.include "common/selftest_unix_x86_32.inc"\n'; } > "$d/selftest.s"
}
mk linux   "OS_LINUX OS_LINUXLIKE"   sysmap_linux_x86_32.inc
mk android "OS_ANDROID OS_LINUXLIKE" sysmap_linux_x86_32.inc
mk freebsd "OS_FREEBSD OS_BSDSTYLE"  sysmap_freebsd_x86_32.inc
