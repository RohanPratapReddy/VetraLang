#!/bin/sh
# boot_vpi.sh UNIT [compiler args...] : run the bootstrap compiler ($BOOT_COMPILER) on UNIT at language level 5, the level that resolves directory
# packages (`$import: pkg::dir` -> dir/vpi.vtra, modules-and-package-manager.md section 10). The level pragma of the root unit decides the level of a
# compilation, so a root `$lang: N;` line is blanked in a scratch copy beside UNIT (line numbers of diagnostics stay); the units it imports keep
# their own pragmas. The features of levels 1 to 5 are on except those of level 4 (secrets, constant time intrinsics and secure_zero), whose reserved names collide with library
# function secure_zero of std/core (single-unit model); when that build fails the unit is built again with every feature of level 5 (units that use the
# intrinsic, as std/crypto does); a root of level 4 keeps every feature. Exit status is the last compiler run.
[ "$#" -ge 1 ] || { echo "usage: boot_vpi.sh UNIT [args...]" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "boot_vpi.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
U=$1; shift
T=${U%.vtra}.pkroot.vtra
trap 'rm -f "$T"' EXIT
trap 'exit 130' INT TERM
LV=$(sed -n '1,3s/^\$lang:[ 	]*\([0-9]*\);.*/\1/p' "$U" | head -n 1)
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$U" > "$T" || exit 2
[ "${LV:-1}" -ge 6 ] && { "$BOOT_COMPILER" "$T" "$@" --lang "$LV"; exit $?; }
[ "${LV:-1}" -ge 4 ] && { "$BOOT_COMPILER" "$T" "$@" --lang 5; exit $?; }
"$BOOT_COMPILER" "$T" "$@" --lang 5 --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02 2>/dev/null && exit 0
"$BOOT_COMPILER" "$T" "$@" --lang 5
