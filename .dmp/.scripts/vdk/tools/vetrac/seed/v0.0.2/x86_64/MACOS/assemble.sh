#!/bin/sh
# Joins shared x86_64/LINUX/vetrac2.vtra front end with MACOS OS/Mach-O backend overrides into vetrac2.vtra.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
X=$D/../LINUX/vetrac2.vtra
OUT=${1:-$D/vetrac2.vtra}
{
  sed -n '1,/^\$fn: lower_vop_syscall(/p' "$X" | sed '$d'
  cat "$D/parts/macos_os.vtra"
  printf '\n'
  sed -n '/^\$fn: lower_vbf_to_x86(/,/^\$fn: write_elf64(/p' "$X" | sed '$d' | \
    sed -e '/^    \/\/ Emit _start stub calling main_uid$/,/^    emit_u8(st, 0xB8); emit_u32(st, 231); emit_u8(st, 0x0F); emit_u8(st, 0x05);$/c\    mac_emit_start_v2(st);' \
        -e 's/emit_u8(st, 0x48); emit_u8(st, 0xB8);$/emit_u8(st, 0x48); emit_u8(st, 0x8D); emit_u8(st, 0x05);/' \
        -e 's/emit_u64(st, 0);/emit_u32(st, 0);/' \
        -e 's/store_i64(st + OFF_CODE_BUF + load_i64(sp + 0), 0x400078 + cpos + load_i64(sp + 8));/mac_patch_str(st, load_i64(sp + 0), cpos, load_i64(sp + 8));/g'
  sed -n '/^\$fn: main(/,$p' "$X"
} > "$OUT.new"
for f in mac_emit_sys_open mac_emit_sys_mmap mac_patch_str mac_sha256 lower_vop_syscall lower_vop_list lower_vbf_to_x86 write_elf64 main; do
  [ "$(grep -c "^\$fn: $f(" "$OUT.new")" = 1 ] || { echo "assemble: $f count != 1" >&2; exit 1; }
done
mv "$OUT.new" "$OUT"
