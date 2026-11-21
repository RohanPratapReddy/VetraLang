# mutate.awk : one mutant of the input unit. Usage: awk -v kind=NAME -v seed=N -f mutate.awk UNIT > MUTANT
# kinds: delete_char duplicate_char swap_chars stray_byte delete_delimiter extra_delimiter truncate unterminated_string unterminated_comment
#        nul_byte invalid_utf8 long_identifier huge_number deep_nesting long_line delete_line duplicate_line swap_lines bad_literal
BEGIN { RS = "\001"; srand(seed) }
function pick(n) { return int(rand() * n) + 1 }
function rep(c, n,   r, i) { r = ""; for (i = 0; i < n; i++) r = r c; return r }
{ s = $0; n = length(s); if (n == 0) { printf "%s", s; next }
  p = pick(n); out = s
  if (kind == "delete_char") out = substr(s, 1, p - 1) substr(s, p + 1)
  else if (kind == "duplicate_char") out = substr(s, 1, p) substr(s, p)
  else if (kind == "swap_chars") { if (p < n) out = substr(s, 1, p - 1) substr(s, p + 1, 1) substr(s, p, 1) substr(s, p + 2) }
  else if (kind == "stray_byte") { split("` \\ \001 \177 # $ @ ? ~", b, " "); out = substr(s, 1, p) b[pick(9)] substr(s, p + 1) }
  else if (kind == "delete_delimiter" || kind == "extra_delimiter") {
      cnt = 0; for (i = 1; i <= n; i++) if (index("(){}[];", substr(s, i, 1))) pos[++cnt] = i
      if (cnt > 0) { q = pos[pick(cnt)]; if (kind == "delete_delimiter") out = substr(s, 1, q - 1) substr(s, q + 1); else { split("( ) { } [ ] ;", d, " "); out = substr(s, 1, q) d[pick(7)] substr(s, q + 1) } } }
  else if (kind == "truncate") out = substr(s, 1, p)
  else if (kind == "unterminated_string") out = substr(s, 1, p) "\"" substr(s, p + 1)
  else if (kind == "unterminated_comment") out = substr(s, 1, p) "/?" substr(s, p + 1)
  else if (kind == "nul_byte") out = substr(s, 1, p) sprintf("%c", 0) substr(s, p + 1)
  else if (kind == "invalid_utf8") out = substr(s, 1, p) sprintf("%c%c", 195, 40) substr(s, p + 1)
  else if (kind == "long_identifier") out = substr(s, 1, p) rep("a", 70000) substr(s, p + 1)
  else if (kind == "huge_number") out = substr(s, 1, p) " " rep("9", 5000) " " substr(s, p + 1)
  else if (kind == "deep_nesting") out = substr(s, 1, p) rep("(", 40000) substr(s, p + 1)
  else if (kind == "long_line") out = substr(s, 1, p) " " rep("+ 1 ", 60000) " " substr(s, p + 1)
  else if (kind == "bad_literal") { split("0x 0b2 1e 1.e5 0xg '' 'ab 12abc \"\\q\" 1__0", b, " "); out = substr(s, 1, p) " " b[pick(10)] " " substr(s, p + 1) }
  else if (kind == "delete_line" || kind == "duplicate_line" || kind == "swap_lines") {
      m = split(s, L, "\n"); k = pick(m); out = ""
      for (i = 1; i <= m; i++) { if (kind == "delete_line" && i == k) continue; line = L[i]
          if (kind == "swap_lines" && i == k && k < m) { out = out L[k + 1] "\n" L[k] "\n"; i++; continue }
          out = out line (i < m ? "\n" : ""); if (kind == "duplicate_line" && i == k) out = out line "\n" } }
  printf "%s", out }
