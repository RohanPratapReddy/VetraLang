# sysrows_sel.awk : sysins_samples.table rows that fit the target -> fnid|index|source_check|hexcsv|asm ; at most four per catalog row; -v arch -v os -v cpu -v cat
BEGIN { FS = "|"
  while ((getline l < cat) > 0) { if (l ~ /^#/) continue; split(l, c, "|"); if (c[3] ~ /^insgrp_/) { x = c[3]; sub(/^insgrp_/, "", x); id["instructions|" x] = c[1] } else if (c[3] ~ /^sysfam_/) { x = c[3]; sub(/^sysfam_/, "", x); id["syscalls|" x] = c[1] } }
}
/^#/ { next }
{ k = $1 "|" $2; if (!(k in id)) next
  if (!applies($3 ":" $4, arch, os, cpu)) next
  if ($6 == "" || $6 == "n/a") next
  if (cnt[k] >= 12) next
  cnt[k]++
  printf "c%s_s%d|%s|%s|%s|%s|%s\n", id[k], cnt[k], $5, $8, $7, $6, $3 }
