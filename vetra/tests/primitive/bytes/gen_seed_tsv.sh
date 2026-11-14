#!/bin/sh
# gen_seed_tsv.sh : regenerate seed.tsv (one line per construct row of seed contract sections A and B:
#   <name> TAB <hex bytes, no spaces>) from the output of the byte-oracle generator
#   (.dmp/.oth/round3/x86/tools/gen_seed_table.py; bytes there are computed with GNU as).
# Usage: gen_seed_tsv.sh [path-to-gen_seed_table.py] > seed.tsv      (or: ... | gen_seed_tsv.sh - > seed.tsv)
# The generator itself is not part of the repo build; only its output seed.tsv is kept.
set -eu
GEN=${1:-/root/projects/Vetra/.dmp/.oth/round3/x86/tools/gen_seed_table.py}
if [ "$GEN" = "-" ]; then cat; else python3 "$GEN"; fi | awk '
BEGIN {
  n = split("mov_rax_imm64 mov_eax_imm32 mov_rax_simm32 add sub imul and or xor shl shr sar neg not cmp sete setne setl setle setg setge setb setae not_logical test cqo_idiv floor_sign floor_adjust load_u8_idx store_u8_idx load_i64_ptr store_i64_ptr lea_local_disp8 load_local_disp8 store_local_disp8 load_local_disp32 lea_buf_elem load_field prologue epilogue spill_params push_pop call jmp jcc sys_read sys_write sys_close sys_mmap sys_open sys_exit eintr_test", slug, " ")
}
/^### C\./ { stop = 1 }
stop { next }
/^\| / && !/^\| Construct/ && !/^\| :---/ {
  if (match($0, /`[0-9A-F ]+` \|$/) == 0) { print "gen_seed_tsv: unparsable row: " $0 > "/dev/stderr"; exit 1 }
  hex = substr($0, RSTART + 1, RLENGTH - 4)
  gsub(/ /, "", hex)
  row++
  if (row > n) { print "gen_seed_tsv: more rows than slugs" > "/dev/stderr"; exit 1 }
  printf "%s\t%s\n", slug[row], hex
}
END { if (row != n) { print "gen_seed_tsv: expected " n " rows, got " row > "/dev/stderr"; exit 1 } }
'
