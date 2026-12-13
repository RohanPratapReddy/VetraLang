#!/bin/sh
# the integer-only floating point of mvc (library/core/soft_float.vtra) against the float unit of this machine (x86_64)
# usage: soft_float.sh <pbc program> <mvc program> <scratch folder>      (scratch under /root/.tmp). Exit 0 when every result matched.
PBC=${1:?usage: soft_float.sh <pbc> <mvc> <scratch>}
MVC=${2:?usage: soft_float.sh <pbc> <mvc> <scratch>}
S=${3:?usage: soft_float.sh <pbc> <mvc> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
LIB=$ROOT/vetra/vdk/tools/vetrac/mvc/library/core/soft_float.vtra
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
{ cat "$LIB"; grep -v '^\$lang\|^# \[\$sync\]' "$HERE/soft_float_check.vtra"; } > "$S/unit.vtra"
"$MVC" build --float=scalar -o "$S/unit.vbf" "$S/unit.vtra" > "$S/mvc.log" 2>&1 || { echo "FAILED: mvc could not build the soft float unit"; exit 1; }
"$PBC" build "$S/unit.vbf" --target x86_64 -o "$S/unit" > "$S/pbc.log" 2>&1 || { echo "FAILED: pbc could not build the soft float unit"; exit 1; }
"$S/unit"; rc=$?
[ $rc = 0 ] && echo "ok  soft float: every result equals the hardware result" || { echo "FAILED: soft float, check number $rc"; exit 1; }
# the library builds for the 32 bit cores without a float unit
cat > "$S/firmware.vtra" <<'EOT'
# [$sync]: [$all]
$lang: 6;
$import: core;
$fn: main() -> int32 {
    $var: uint64 s <- soft_float_add_double(0x3FF8000000000000, 0x4002000000000000);
    $var: uint64 r <- soft_float_square_root_double(s);
    $if (soft_float_compare_double(s, r) > 0) { $ret 1; }
    $ret 0;
}
EOT
for T in riscv32 powerpc; do
  "$MVC" build --target=$T --profile=firmware -o "$S/firmware_$T.vbf" "$S/firmware.vtra" > "$S/fw_$T.log" 2>&1 && "$PBC" emit-asm "$S/firmware_$T.vbf" --target $T -o "$S/firmware_$T.s" >> "$S/fw_$T.log" 2>&1 \
    && echo "ok  soft float library assembled for $T" || { echo "FAILED: soft float library for $T"; exit 1; }
  rm -f "$S/firmware_$T.s"
done
exit 0
