#!/bin/sh
# Joins shared x86_64/LINUX v0.0.2 front end + aarch64/LINUX A64 backend with MACOS AArch64 OS/Mach-O overrides into vetrac2.vtra.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
X=$D/../../x86_64/LINUX/vetrac2.vtra
AL1=$D/../../../v_0_0_1/aarch64/LINUX
AL2=$D/../LINUX
OUT=${1:-$D/vetrac2.vtra}
between() { sed -n "/$1/,/$2/p" "$X" | sed '$d'; }
{
  sed -n '1,/^\/\/ --- Phase 3: Backend/p' "$X"
  between '^\/\/ BEGIN WTAB' '^\$fn: wt_emit_0('
  between '^# Parse `word(a, b, \.\.\.)`' '^\$fn: lower_vop_syscall('
  cat "$D/../../../v_0_0_0/x86_64/LINUX/parts/wtab_targets.vtra"
  printf '\n'
  sed -e '/^# --- the system words/,/^# --- places filled in later ---/{ /^# --- places filled in later ---/!d; }' \
      -e '/^# an address that is not known yet:/,/^\$fn: a64_call_fill(/{ /^\$fn: a64_call_fill(/!d; }' \
      "$AL1/parts/a64.vtra"
  printf '\n'
  cat "$D/parts/macos_os.vtra"
  printf '\n'
  sed -e 's/0x400078 + tgt/mac_code_off() + tgt/g' \
      -e 's/0x400078 + cpos/mac_rodata_off(cpos)/g' \
      -e '/^\$fn: write_elf64(/,/^\$fn: main(/{ /^\$fn: main(/!d; }' \
      "$AL2/parts/backend.vtra"
  between '^\/\/ --- VBF1 \/ DCV1' '^\$fn: write_elf64('
} > "$OUT.new"
for f in parse_fn_vbf wt_id wt_argc wt_fsig parse_word write_vbf_file load_vbf_file a64_addr_slot a64_addr_fill a64_sys_openat a64_sys_mmap a64_entry_args mac_code_off mac_rodata_off mac_sha256 lower_vbf_to_a64 write_elf64 main; do
  [ "$(grep -c "^\$fn: $f(" "$OUT.new")" = 1 ] || { echo "assemble: $f is not there exactly once" >&2; exit 1; }
done
mv "$OUT.new" "$OUT"
