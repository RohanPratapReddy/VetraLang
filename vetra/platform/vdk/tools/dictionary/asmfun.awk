# asmfun.awk : compiler assembly text -> per function normalized body
# -v names=f,g  -v cc=COMMENT  -v arch=ARCH ; prints: name TAB escaped_body TAB registers
# normalized: CFI and bookkeeping directives, comments, blank lines removed; labels kept.
function reg_ok(t) {
  if (arch ~ /^x86/) return t ~ /^%[a-z0-9]+$/
  if (arch == "aarch64") return t ~ /^([xwvqdsbhzp][0-9]+|sp|wsp|xzr|wzr)$/
  if (arch == "arm32" || arch == "thumb") return t ~ /^(r[0-9]+|sp|lr|pc|fp|ip|[dsq][0-9]+)$/
  if (arch ~ /^riscv/) return t ~ /^(a[0-7]|t[0-6]|s[0-9]+|sp|ra|gp|tp|zero|fa[0-7]|ft[0-9]+|fs[0-9]+)$/
  if (arch ~ /^mips|^loongarch/) return t ~ /^\$[a-z0-9]+$/
  if (arch ~ /^powerpc/) return t ~ /^(r|f|v|vs|cr)[0-9]+$/
  if (arch == "s390x") return t ~ /^%[rfv][0-9]+$/
  if (arch ~ /^sparc/) return t ~ /^%[a-z0-9]+$/
  return t ~ /^[%$]?[rfvxwqdsa][0-9]+$/
}
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/\|/, "\\p", s); return s }
function finish(   n, i, t, k, regs, list, tk) {
  if (cur == "") return
  list = ""
  n = split(allregs, tk, " ")
  asort(tk)
  for (i = 1; i <= n; i++) if (tk[i] != tk[i-1]) list = list (list == "" ? "" : ",") tk[i]
  pre = ""
  k = asorti(imp, ik)
  for (i = 1; i <= k; i++) { x = ik[i]; if (x != cur && (x in ft)) { t = ft[x]; sub(/^[ \t]+/, "", t); gsub(/[ \t]+/, " ", t); pre = pre esc(t) "\\n" } }
  print cur "\t" pre body "\t" list
  cur = ""; body = ""; allregs = ""; delete imp
}
FNR == NR { if ($0 ~ /^[ \t]*\.functype[ \t]/) { t = $0; sub(/^[ \t]*\.functype[ \t]+/, "", t); nm = t; sub(/[ \t].*/, "", nm); ft[nm] = $0 }; next }
BEGIN { n = split(names, nl, ","); for (i = 1; i <= n; i++) { want[nl[i]] = nl[i]; want["_" nl[i]] = nl[i] } ; pend = "" }
{
  line = $0
  sub(/\r$/, "", line)
  if (cur != "" && (line ~ /^[ \t]*\.cfi_endproc/ || line ~ /^[ \t]*\.size[ \t]/ || line ~ /-- End function/ || line ~ /^[ \t]*end_function/)) { finish(); next }
  if (line ~ /^[A-Za-z_][A-Za-z0-9_$@.]*:/) {
    lab = line; sub(/:.*/, "", lab)
    if (lab in want) { finish(); cur = want[lab]; body = ""; if (modeline != "") body = modeline "\\n"; if (tf) body = body ".thumb_func\\n"; tf = 0; body = body (body == "" ? "" : "\\n") lab ":"; next }
  }
  if (cur == "" && line ~ /^[ \t]*\.(arm|thumb|code[ \t]+[0-9]+)[ \t]*$/) { modeline = line; sub(/^[ \t]+/, "", modeline); gsub(/[ \t]+/, " ", modeline); next }
  if (cur == "" && line ~ /^[ \t]*\.thumb_func/) { tf = 1; next }
  if (line ~ /^[ \t]*\.functype[ \t]/ && cur == "") { next }
  if (cur == "") next
  # comments
  if (cc == "#" || cc == "//" || cc == "@" || cc == ";" || cc == "!") {
    if (line ~ ("^[ \t]*" (cc == "//" ? "//" : cc))) next
    c = (cc == "//" ? "//" : cc)
    i = match(line, "[ \t]+" c)
    if (i > 0) line = substr(line, 1, i - 1)
  }
  if (line ~ /^[ \t]*$/) next
  if (line ~ /^[ \t]*\.(cfi_[a-z_]+|file|ident|addrsig|addrsig_sym|size|type|section|text|globl|global|weak|hidden|protected|def|scl|endef|intel_syntax|att_syntax|loc|build_version|subsections_via_symbols|private_extern|ent|end|frame|mask|fmask|data|bss|pushsection|popsection|previous|comm|lcomm|org)([ \t]|$)/) next
  if (line ~ /^(\.Lfunc_end|\$func_end)[0-9]*:/) next
  if (line ~ /^[ \t]*\.p2align/ && body ~ /^[^\\]*$/ ) next
  sub(/^[ \t]+/, "", line)
  gsub(/[ \t]+/, " ", line)
  if (line ~ /^(call|return_call) [A-Za-z_]/) { x = line; sub(/^[a-z_]+ /, "", x); sub(/ .*/, "", x); imp[x] = 1 }
  isl = (line ~ /^[A-Za-z_.$][A-Za-z0-9_$.@]*:/)
  body = body "\\n" (isl ? "" : "    ") esc(line)
  t = line; gsub(/[^A-Za-z0-9%$_]/, " ", t)
  m = split(t, f, " ")
  for (i = 1; i <= m; i++) if (reg_ok(f[i])) allregs = allregs " " f[i]
}
END { finish() }
