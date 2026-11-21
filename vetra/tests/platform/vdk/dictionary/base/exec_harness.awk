# exec_harness.awk : builds a C program that runs dictionary rows (machine code bytes in an executable buffer) against the natively compiled snippet functions.
# usage: awk -F'|' -v snip=SNIPPET_DIR_LIST_FILE -v dict=dictionary.table -v cat=catalog.table -v want="names" -f exec_harness.awk
# Input files: catalog, dictionary rows, snippet lines (all given by -v). Output: C source on stdout.
function sig(line,   r, p) { r = line; sub(/\(.*$/, "", r); sub(/ *c[0-9]+_[A-Za-z0-9_]*$/, "", r); return r }
BEGIN { FS = "|"
  nw = split(want, W, " "); for (i = 1; i <= nw; i++) ok[W[i]] = 1
  while ((getline l < cat) > 0) { if (l ~ /^#/) continue; split(l, c, "|"); nm[c[1]] = c[3] }
  while ((getline l < snip) > 0) { if (l !~ /^[A-Za-z_]/ || l !~ /\) \{ /) continue; n = l; sub(/\(.*$/, "", n); sub(/^.* /, "", n); src[n] = l }
  while ((getline l < dict) > 0) { if (l ~ /^#/) continue; split(l, d, "|"); if (d[4] != "ok" || d[7] != "" || d[2] !~ /_w(8|16|32|64)\.c_(two|zero)$/ || d[1] !~ /^[0-9]+$/) continue
    base = nm[d[1]]; if (!(base in ok)) continue
    tag = d[2]; stem = tag; sub(/\.c_(two|zero)$/, "", stem); found = ""; if (("c" d[1] "_" stem) in src) found = "c" d[1] "_" stem
    if (found == "") continue
    if (src[found] ~ /__int128|\*|void [a-z]/ || src[found] ~ /^void/) continue
    cnt++; name[cnt] = found "_" ((tag ~ /zero/) ? "o0" : "o2"); fnsrc[cnt] = src[found]; fnn[cnt] = found; hex[cnt] = d[6] }
  print "#include <stdio.h>\n#include <string.h>\n#include <sys/mman.h>"
  print "typedef __UINT8_TYPE__ u8; typedef __UINT16_TYPE__ u16; typedef __UINT32_TYPE__ u32; typedef __UINT64_TYPE__ u64;"
  print "struct vZ { char b[48]; }; struct vS { char a; __INT32_TYPE__ b; long c; short d; };"
  for (i = 1; i <= cnt; i++) { s = fnsrc[i]; sub("(^| )" fnn[i] "\\(", " ref_" name[i] "(", s); print s }
  print "static const u64 E[] = {0,1,2,3,5,7,0x7f,0x80,0xff,0x100,0x7fff,0x8000,0xffff,0x12345,0x7fffffff,0x80000000ULL,0xffffffffULL,0x123456789abcdefULL,0x7fffffffffffffffULL,0x8000000000000000ULL,0xffffffffffffffffULL};"
  print "static u64 lcg(u64 *s) { *s = *s * 6364136223846793005ULL + 1442695040888963407ULL; return *s >> 11 ^ *s << 7; }"
  print "static u8 *buf; static int total, fails; static u64 hash;"
  print "static void mix(u64 v) { hash = (hash ^ v) * 1099511628211ULL; }"
  for (i = 1; i <= cnt; i++) {
    s = fnsrc[i]; r = sig(s); par = s; sub(/^[^(]*\(/, "", par); sub(/\) \{.*$/, "", par)
    np = (par == "void" || par == "") ? 0 : split(par, P, ", ")
    ts = ""; for (k = 1; k <= np; k++) { t = P[k]; sub(/ [a-z]$/, "", t); ts = ts (k > 1 ? ", " : "") t }
    print "static void t" i "(void) { memcpy(buf, \"" gensub(/(..)/, "\\\\x\\1", "g", hex[i]) "\", " length(hex[i]) / 2 ");"
    printf "  %s (*f)(%s) = (%s (*)(%s))buf; int bad = 0; u64 seed = %d;\n", r, (np ? ts : "void"), r, (np ? ts : "void"), i
    if (np == 0) printf "  total++; { %s a = f(), b = ref_%s(); if (memcmp(&a, &b, sizeof a)) bad++; mix((u64)a); }\n", r, name[i]
    else if (np == 1) printf "  for (unsigned i = 0; i < 21 + 64; i++) { u64 x = i < 21 ? E[i] : lcg(&seed); total++; %s a = f((%s)x), b = ref_%s((%s)x); if (memcmp(&a, &b, sizeof a)) bad++; mix((u64)a); }\n", r, P[1] ~ / / ? gensub(/ [a-z]$/, "", 1, P[1]) : P[1], name[i], gensub(/ [a-z]$/, "", 1, P[1])
    else { printf "  for (unsigned i = 0; i < 21 * 21 + 64; i++) { u64 x, y, z; if (i < 441) { x = E[i / 21]; y = E[i %% 21]; z = E[(i * 7) %% 21]; } else { x = lcg(&seed); y = lcg(&seed); z = lcg(&seed); } total++; "
      for (k = 1; k <= np; k++) ty[k] = gensub(/ [a-z]$/, "", 1, P[k])
      args = ""; for (k = 1; k <= np; k++) args = args (k > 1 ? ", " : "") "(" ty[k] ")" substr("xyz", k, 1)
      printf "%s a = f(%s), b = ref_%s(%s); if (memcmp(&a, &b, sizeof a)) bad++; mix((u64)a); }\n", r, args, name[i], args }
    printf "  if (bad) { fails++; printf(\"FAIL %s %%d\\n\", bad); } else printf(\"PASS %s\\n\"); }\n", name[i], name[i]
    print "" }
  print "int main(void) { buf = mmap(0, 4096, PROT_READ | PROT_WRITE | PROT_EXEC, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0); if (buf == MAP_FAILED) { puts(\"SKIP no executable memory\"); return 0; }"
  for (i = 1; i <= cnt; i++) print "  t" i "();"
  print "  printf(\"SUMMARY functions=" cnt " calls=%d fails=%d hash=%016llx\\n\", total, fails, (unsigned long long)hash); return fails != 0; }"
}
