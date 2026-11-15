# gen_strings.awk : writes the case bodies of the string and memory property tests (gawk). Variables: mode (strings or memory), seed.
# The expectations are computed by awk models of the C contracts (character loops, index, array copies); nothing here shares code with the module.
function rnd(n) { seed = (seed * 1103515245 + 12345) % 2147483648; return int(seed / 65536) % n }
function rs(alpha, maxlen,   n, s, k) { n = rnd(maxlen + 1); s = ""; for (k = 0; k < n; k++) s = s substr(alpha, rnd(length(alpha)) + 1, 1); return s }
function ordc(c) { return ORD[c] }
function sgn(x) { return x < 0 ? -1 : (x > 0 ? 1 : 0) }
function lit(v) { return v < 0 ? "0 - " (0 - v) : v }
function cmpn(s, t, n,   i, a, b) { for (i = 1; n < 0 || i <= n; i++) { a = (i <= length(s)) ? ORD[substr(s, i, 1)] : 0; b = (i <= length(t)) ? ORD[substr(t, i, 1)] : 0; if (a != b) return sgn(a - b); if (a == 0) return 0 } return 0 }
function spanlen(s, set,   i) { i = 0; while (i < length(s) && index(set, substr(s, i + 1, 1)) > 0) i++; return i }
function cspanlen(s, set,   i) { i = 0; while (i < length(s) && index(set, substr(s, i + 1, 1)) == 0) i++; return i }
function lastpos(s, c,   i, r) { r = -1; for (i = 1; i <= length(s); i++) if (substr(s, i, 1) == c) r = i - 1; return r }
function hexs(arr, n,   i, s) { s = ""; for (i = 0; i < n; i++) s = s sprintf("%02x", arr[i]); return s }
BEGIN {
  for (i = 32; i < 127; i++) ORD[sprintf("%c", i)] = i
  A = "ab, ;"
  if (mode == "strings") {
    print "    chk_group(\"search_and_span\");"
    for (n = 0; n < 160; n++) {
      s = rs(A, 12); nd = rs("ab, ", 3); ch = substr(A, rnd(length(A)) + 1, 1); set = rs("ab, ;", 3); m = n % 14
      printf "    chk_u(\"len%d\", c_strlen(ck_cstr(a[0:64], \"%s\")), %d);\n", n, s, length(s)
      printf "    chk_u(\"nlen%d\", c_strnlen(ck_cstr(a[0:64], \"%s\"), %d), %d);\n", n, s, m, (length(s) < m ? length(s) : m)
      printf "    chk_i(\"chr%d\", ck_ptr_off(a.ptr, c_strchr(ck_cstr(a[0:64], \"%s\"), %d)), %d);\n", n, s, ORD[ch], (index(s, ch) ? index(s, ch) - 1 : -1)
      printf "    chk_i(\"rchr%d\", ck_ptr_off(a.ptr, c_strrchr(ck_cstr(a[0:64], \"%s\"), %d)), %d);\n", n, s, ORD[ch], lastpos(s, ch)
      printf "    chk_i(\"chr0_%d\", ck_ptr_off(a.ptr, c_strchr(ck_cstr(a[0:64], \"%s\"), 256)), %d);\n", n, s, length(s)
      printf "    chk_i(\"rchr0_%d\", ck_ptr_off(a.ptr, c_strrchr(ck_cstr(a[0:64], \"%s\"), 0)), %d);\n", n, s, length(s)
      printf "    ck_cstr(b[0:64], \"%s\");\n    chk_i(\"str%d\", ck_ptr_off(a.ptr, c_strstr(ck_cstr(a[0:64], \"%s\"), b.ptr)), %d);\n", nd, n, s, (nd == "" ? 0 : (index(s, nd) ? index(s, nd) - 1 : -1))
      printf "    ck_cstr(b[0:64], \"%s\");\n    chk_u(\"spn%d\", c_strspn(ck_cstr(a[0:64], \"%s\"), b.ptr), %d);\n", set, n, s, spanlen(s, set)
      printf "    chk_u(\"cspn%d\", c_strcspn(ck_cstr(a[0:64], \"%s\"), b.ptr), %d);\n", n, s, cspanlen(s, set)
      k = cspanlen(s, set)
      printf "    chk_i(\"pbrk%d\", ck_ptr_off(a.ptr, c_strpbrk(ck_cstr(a[0:64], \"%s\"), b.ptr)), %d);\n", n, s, (k >= length(s) ? -1 : k)
    }
    print "    chk_group(\"compare_and_copy\");"
    for (n = 0; n < 160; n++) {
      s = rs("ab", 5); t = rs("ab", 5); m = rnd(7)
      printf "    ck_cstr(b[0:64], \"%s\");\n    chk_i(\"cmp%d\", c_strcmp(ck_cstr(a[0:64], \"%s\"), b.ptr) as int64, %d);\n", t, n, s, cmpn(s, t, -1)
      printf "    chk_i(\"ncmp%d\", c_strncmp(ck_cstr(a[0:64], \"%s\"), b.ptr, %d) as int64, %d);\n", n, s, m, cmpn(s, t, m)
      # strncpy: 16 bytes of X, then strncpy(dst, src, m): the model copies, zero pads to m and leaves the rest
      printf "    c_memset(a.ptr, 88, 16);\n    c_strncpy(a.ptr, ck_cstr(b[0:64], \"%s\"), %d);\n", s, m
      for (i = 0; i < 16; i++) { if (i < m) c = (i < length(s)) ? ORD[substr(s, i + 1, 1)] : 0; else c = 88; out[i] = c }
      printf "    chk_true(\"ncpy%d\", ck_hex_eq(a.ptr, 16, \"%s\"));\n", n, hexs(out, 16)
      pre = rs("ab", 3)
      printf "    ck_cstr(a[0:64], \"%s\");\n    c_strncat(a.ptr, ck_cstr(b[0:64], \"%s\"), %d);\n    chk_str(\"ncat%d\", ck_view(a[0:64]), \"%s\");\n", pre, s, m, n, pre substr(s, 1, m)
      printf "    ck_cstr(a[0:64], \"%s\");\n    c_strcat(a.ptr, ck_cstr(b[0:64], \"%s\"));\n    chk_str(\"cat%d\", ck_view(a[0:64]), \"%s\");\n", pre, s, n, pre s
      printf "    c_strcpy(a.ptr, ck_cstr(b[0:64], \"%s\"));\n    chk_str(\"cpy%d\", ck_view(a[0:64]), \"%s\");\n", s, n, s
    }
    print "    chk_group(\"tokenizer\");"
    for (n = 0; n < 120; n++) {
      s = rs(A, 14); set = rs(", ;", 3); toks = ""; cur = ""; nt = 0
      for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (set != "" && index(set, c) > 0) { if (cur != "") { toks = toks cur "|"; cur = "" } } else cur = cur c }
      if (cur != "") toks = toks cur "|"
      printf "    ck_cstr(b[0:64], \"%s\");\n    ck_cstr(a[0:64], \"%s\");\n", set, s
      print "    o <- 0; save <- 0; p <- c_strtok_r(a.ptr, b.ptr, &save);"
      print "    $while (p != 0) {"
      print "        o <- o + c_strlen(p) + 1;"
      print "        p <- c_strtok_r(0, b.ptr, &save);"
      print "    }"
      printf "    chk_u(\"toklen%d\", o, %d);\n", n, length(toks)
      printf "    ck_cstr(a[0:64], \"%s\");\n    o <- 0; p <- c_strtok_r(a.ptr, b.ptr, &save);\n    $while (p != 0) {\n        c_strcpy(t.ptr + o, p); o <- o + c_strlen(p); t[o] <- 124; o <- o + 1;\n        p <- c_strtok_r(0, b.ptr, &save);\n    }\n    chk_str(\"tok%d\", t[0:o], \"%s\");\n", s, n, toks
    }
  } else {
    print "    chk_group(\"moves_and_fills\");"
    for (n = 0; n < 200; n++) {
      L = 24; for (i = 0; i < L; i++) buf[i] = rnd(256)
      hex = hexs(buf, L); so = rnd(L); do_ = rnd(L); m = rnd(L - (so > do_ ? so : do_) + 1)
      for (i = 0; i < L; i++) r[i] = buf[i]
      for (i = 0; i < m; i++) tmp[i] = buf[so + i]
      for (i = 0; i < m; i++) r[do_ + i] = tmp[i]
      printf "    ck_hex_decode(\"%s\", a[0:64]);\n    chk_i(\"mmove%d\", ck_ptr_off(a.ptr, c_memmove(a.ptr + %d, a.ptr + %d, %d)), %d);\n    chk_true(\"mmove_bytes%d\", ck_hex_eq(a.ptr, %d, \"%s\"));\n", hex, n, do_, so, m, do_, n, L, hexs(r, L)
      printf "    ck_hex_decode(\"%s\", a[0:64]);\n    c_memcpy(a.ptr + %d, a.ptr + %d, %d);\n    chk_true(\"mcpy_bytes%d\", ck_hex_eq(a.ptr, %d, \"%s\"));\n", hex, do_, so, m, n, L, hexs(r, L)
      ch = rnd(700) - 100; cb = ((ch % 256) + 256) % 256
      for (i = 0; i < L; i++) r[i] = buf[i]
      for (i = 0; i < m; i++) r[do_ + i] = cb
      printf "    ck_hex_decode(\"%s\", a[0:64]);\n    c_memset(a.ptr + %d, %s, %d);\n    chk_true(\"mset%d\", ck_hex_eq(a.ptr, %d, \"%s\"));\n", hex, do_, lit(ch), m, n, L, hexs(r, L)
      # memchr over [so, so+m)
      pos = -1; for (i = 0; i < m; i++) if (buf[so + i] == cb) { pos = so + i; break }
      printf "    ck_hex_decode(\"%s\", a[0:64]);\n    chk_i(\"mchr%d\", ck_ptr_off(a.ptr, c_memchr(a.ptr + %d, %s, %d)), %d);\n", hex, n, so, lit(ch), m, pos
      # memcmp of [so, so+m) and [do, do+m) when they fit
      mm = rnd(L - (so > do_ ? so : do_) + 1); res = 0
      for (i = 0; i < mm; i++) if (buf[so + i] != buf[do_ + i]) { res = sgn(buf[so + i] - buf[do_ + i]); break }
      printf "    chk_i(\"mcmp%d\", c_memcmp(a.ptr + %d, a.ptr + %d, %d) as int64, %d);\n", n, so, do_, mm, res
      # memccpy(dst = b, src = a + so, ch, m): copies up to and including the first match; returns the end offset in b or null
      for (i = 0; i < 24; i++) cp[i] = 90
      cnt = -1; for (i = 0; i < m; i++) { cp[i] = buf[so + i]; if (buf[so + i] == cb) { cnt = i + 1; break } }
      printf "    c_memset(b.ptr, 90, 24);\n    chk_i(\"mccpy%d\", ck_ptr_off(b.ptr, c_memccpy(b.ptr, a.ptr + %d, %s, %d)), %d);\n    chk_true(\"mccpy_bytes%d\", ck_hex_eq(b.ptr, 24, \"%s\"));\n", n, so, lit(ch), m, cnt, n, hexs(cp, 24)
    }
  }
}
