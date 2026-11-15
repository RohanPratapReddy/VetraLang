# gen_sort.awk : the expectations of one generated sorting case (gawk -M). Modes:
#   values  -v n= -v dist= -v seed= -v m= -v base=     print the n values of the case, one per line (the generator of the Vetra test, reimplemented)
#   digest  -v base= -v m=                             read the sorted values (sort -n) and print "digest sum idxsum": the weighted digest of the low 32 bits,
#                                                      the sum of the low 32 bits, and the sum over sampled keys of the index the midpoint search of glibc meets first
function low32(v,   r) { r = v % 4294967296; if (r < 0) r += 4294967296; return r }
BEGIN {
  if (mode == "values") {
    x = seed
    for (i = 0; i < n; i++) {
      x = (x * 1103515245 + 12345) % 2147483648
      if (dist == 0) raw = x; else if (dist == 1) raw = x % 5; else if (dist == 2) raw = i * 3; else if (dist == 3) raw = (n - 1 - i) * 3; else raw = 7
      printf "%d\n", base + raw % m
    }
    exit
  }
}
mode == "digest" { S[cnt++] = $1 }
END {
  if (mode != "digest") exit
  dg = 0; sm = 0
  for (i = 0; i < cnt; i++) { dg = (dg + low32(S[i]) * (i + 1)); sm += low32(S[i]) }
  step = int(cnt / 25); if (step < 1) step = 1
  isum = 0
  for (i = 0; i < cnt; i += step) {
    key = S[i]; l = 0; u = cnt; found = -1
    while (l < u) { idx = int((l + u) / 2); if (key < S[idx]) u = idx; else if (key > S[idx]) l = idx + 1; else { found = idx; break } }
    isum += found
  }
  printf "%d %d %d\n", dg, sm, isum
}
