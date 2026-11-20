# sysins_scan.awk : one csv table of the system tables -> group, sample and row files (see gen_sysins_samples.sh); needs arch_keys.awk
function clean(t) { gsub(/\|/, "/", t); gsub(/\t/, " ", t); gsub(/\r/, "", t); return t }
function num(d,   m) {
  if (match(d, /(= |#|vector |number |code |EC |kernel signal number |signal number |status |HRESULT )?0x[0-9A-Fa-f]+/)) { m = substr(d, RSTART, RLENGTH); sub(/^[^0]*/, "", m); return strtonum(m) }
  if (match(d, /= -?[0-9]+/)) return substr(d, RSTART + 2, RLENGTH - 2) + 0
  if (match(d, /(vector|number|signal|code|errno|status|syscall #|#) ?[0-9]+/)) { m = substr(d, RSTART, RLENGTH); sub(/^[^0-9]*/, "", m); return m + 0 }
  return -1
}
NR == 1 { next }
{ n = csv($0, f); if (n < 9) next
  idx = f[1]; desc = clean(f[2]); osv = f[3]; arc = f[5]; asm = f[6]; hex = f[7]; chk = f[8]; grp = f[n]
  ak = akey(arc); ok = okey(osv); if (ak == "") ak = "none:" arc
  k = grp SUBSEP ak SUBSEP ok
  if (!(k in cnt)) { order[++no] = k; first[k] = idx }
  cnt[k]++
  has = (asm != "n/a" && asm != "" && asm !~ /^[A-Za-z_.]+\(/ && file != "interrupts" && file != "signals" && file != "errors")
  if (has) { acnt[k]++; rows[k, acnt[k]] = idx "\001" clean(asm) "\001" tolower(hex) "\001" clean(chk) }
  if (file == "interrupts" || file == "signals" || file == "errors")
    printf "%s|%s|%s|%s|%s|%d|%s\n", file, idx, ak, ok, grp, num(desc), (length(desc) > 160 ? substr(desc, 1, 160) : desc) > (tmp ".rows")
}
END {
  for (i = 1; i <= no; i++) { k = order[i]; split(k, p, SUBSEP)
    printf "%s|%s|%s|%s|%s|%d|%d\n", file, p[1], p[2], p[3], first[k], cnt[k], acnt[k] + 0 > (tmp ".groups")
    m = acnt[k] + 0; if (m == 0) continue
    step = (m > 12) ? m / 12 : 1; last = 0; taken = 0
    for (j = 0; j < 12 && j < m; j++) { r = int(j * step) + 1; if (r <= last) r = last + 1; if (r > m) break; last = r
      split(rows[k, r], q, "\001"); printf "%s|%s|%s|%s|%s|%s|%s|%s\n", file, p[1], p[2], p[3], q[1], q[2], q[3], q[4] > (tmp ".samples") }
  }
}
