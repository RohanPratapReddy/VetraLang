#!/bin/sh
# gen_win_thumb.sh : (re)write the thin per-target files of the Windows on ARM (Thumb-2) kit. Deterministic.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../seed/targets}
d=$OUT/thumb/windows; mkdir -p "$d"
{
    echo "# target.inc : flags of the thumb windows kit."
    echo ".set FMT_COFF, 1"
    echo ".set ARCH_ARM32, 1"
    echo ".set MODE_THUMB, 1"
    echo ".set OS_WINDOWS, 1"
} > "$d/target.inc"
head3() { printf '# %s : thumb windows kit.\n.include "target.inc"\n.include "common/arm32.inc"\n' "$1"; }
{ head3 start.s; printf '.include "common/win_consts.inc"\n.include "common/win_thumb_macros.inc"\n.include "common/win_thumb_peb.inc"\n.include "common/win_thumb_start.inc"\nFOOTER\n'; } > "$d/start.s"
{ head3 syscalls.s; printf '.include "common/win_consts.inc"\n.include "common/win_thumb_sys.inc"\nFOOTER\n'; } > "$d/syscalls.s"
{ head3 abi.s; printf '.include "common/abi_aapcs_arm32.inc"\nFOOTER\n'; } > "$d/abi.s"
{ head3 tls.s; printf '.include "common/win_consts.inc"\n.include "common/tls_win_thumb.inc"\nFOOTER\n'; } > "$d/tls.s"
{ head3 atomics.s; printf '.include "common/atomics_arm32.inc"\nFOOTER\n'; } > "$d/atomics.s"
{ head3 jit.s; printf '.include "common/win_consts.inc"\n.include "common/win_thumb_api_list.inc"\n.include "common/jit_unix_arm32.inc"\nFOOTER\n'; } > "$d/jit.s"
{ head3 header.s; printf '.include "common/hdr_data_arm.inc"\n.include "common/hdr_build_arm32.inc"\nFOOTER\n'; } > "$d/header.s"
{ head3 selftest.s; printf '.include "common/win_consts.inc"\n.include "common/selftest_unix_arm32.inc"\nFOOTER\n'; } > "$d/selftest.s"
