#!/bin/sh
# Joins the one source of v0.0.2 on RISC-V 64 from the one source of the x86-64 stage (its front end, the word table's names and argument
# counts, the parser of a word, the VBF writer and reader), the RISC-V word bodies of the first stage, the RISC-V sequences of v0.0.1 and the
# back end here. The pieces are cut at lines of the x86-64 source; a piece that has moved stops the build.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
X=$D/../../x86_64/LINUX/vetrac2.vtra
OUT=${1:?usage: assemble.sh output}
# lines from the one that matches $1 up to, without, the next one that matches $2
between() { sed -n "/$1/,/$2/p" "$X" | sed '$d'; }
{
  sed -n '1,/^\/\/ --- Phase 3: Backend/p' "$X"
  between '^\/\/ BEGIN WTAB' '^\$fn: wt_emit_0('
  between '^# Parse `word(a, b, \.\.\.)`' '^\$fn: lower_vop_syscall('
  cat "$D/../../../v_0_0_0/x86_64/LINUX/parts/wtab_targets.vtra"
  printf '\n'
  cat "$D/../../../v_0_0_1/riscv64/LINUX/parts/rv.vtra" "$D/parts/backend.vtra"
  between '^\/\/ --- VBF1 \/ DCV1' '^\$fn: write_elf64('
} > "$OUT.new"
for f in parse_fn_vbf wt_id wt_argc wt_fsig parse_word write_vbf_file load_vbf_file lower_vbf_to_rv write_elf64 main; do
  [ "$(grep -c "^\\\$fn: $f(" "$OUT.new")" = 1 ] || { echo "assemble: $f is not there exactly once" >&2; exit 1; }
done
mv "$OUT.new" "$OUT"
