# rt_gen.awk : harvested rows -> one assembly file with every function (llvm-mc input) and a line map.
# -F'|' -v fmt=elf|macho|coff|wasm -v arch=A -v bits=N -v skip=FILE(ids to leave out) -v mapf=FILE -v syntax=FIRSTLINE
# Local labels are renamed per function; labels used but not defined (constant pool, jump table) are defined as 16 byte holes in a data section.
function unesc(s,   n, i, c, d, o) { n = length(s); o = ""; i = 1
  while (i <= n) { c = substr(s, i, 1)
    if (c == "\\") { d = substr(s, i + 1, 1); if (d == "n") o = o "\n"; else if (d == "p") o = o "|"; else o = o "\\" d; i += 2 } else { o = o c; i++ } }
  return o }
BEGIN { if (skip != "") while ((getline l < skip) > 0) sk[l] = 1; ln = 0
  if (arch ~ /^(arm32|thumb)$/) pre = "\t.syntax unified\n"
  if (syntax != "") pre = pre syntax "\n"
  if (fmt == "wasm" || fmt == "ptx" || fmt == "spirv") nopad = 1
  print_pre = 1 }
function out(t,   m) { printf "%s\n", t; m = gsub(/\n/, "\n", t); ln += 1 + m }
/^#/ || NF < 7 { next }
{ id = $1; if (id in sk) next
  fn = id; sub(/^.*\./, "", fn)
  sym = fn; if (fmt == "macho") sym = "_" fn
  body = unesc($4)
  if (print_pre) { if (fmt != "wasm") out("\t.text"); if (pre != "") out(substr(pre, 1, length(pre) - 1)); print_pre = 0 }
  m = split(body, L, "\n"); delete def; delete use
  for (i = 1; i <= m; i++) { t = L[i]
    if (t ~ /^[A-Za-z_.$][A-Za-z0-9_.$]*:/) { x = t; sub(/:.*/, "", x); if (x != sym) def[x] = 1 }
    while (match(t, /(\.L[A-Za-z0-9_.$]*|\$(CPI|JTI|BB|func|tmp)[A-Za-z0-9_]*|L(CPI|JTI|BB|tmp|loh)[A-Za-z0-9_]*)/)) { x = substr(t, RSTART, RLENGTH); use[x] = 1; t = substr(t, RSTART + RLENGTH) } }
  # rename every local label (defined or only used) with the function suffix
  fk++
  nb = ""
  for (i = 1; i <= m; i++) { t = L[i]; r = ""
    while (match(t, /(\.L[A-Za-z0-9_.$]*|\$(CPI|JTI|BB|func|tmp)[A-Za-z0-9_]*|L(CPI|JTI|BB|tmp|loh)[A-Za-z0-9_]*)/)) { x = substr(t, RSTART, RLENGTH); r = r substr(t, 1, RSTART - 1) x "_f" fk; t = substr(t, RSTART + RLENGTH) }
    nb = nb (i > 1 ? "\n" : "") r t }
  if (fmt == "wasm") {
    if (nb ~ /__stack_pointer/ && !gsp) { out("\t.globaltype __stack_pointer, i" bits); gsp = 1 }
    for (i = 1; i <= m; i++) if (match(L[i], /^ *(call|return_call) [A-Za-z_][A-Za-z0-9_$.]*/)) { x = L[i]; sub(/^ *(call|return_call) /, "", x); sub(/[ \t].*/, "", x); if (x != sym && !(x in fdecl) && body !~ ("\\.functype " x " ")) { fdecl[x] = 1; out("\t.functype " x " () -> ()") } }
    out("\t.globl " sym)
  } else { if (!nopad) { if (arch ~ /^riscv/) out("\t.option push\n\t.option norelax\n\t.p2align 6\n\t.option pop"); else out("\t.p2align 6") } out("\t.globl " sym) }
  start[fk] = ln + 1; ids[fk] = id
  out(nb)
  if (nb ~ /\.fnstart/ && nb !~ /\.fnend/) out("\t.fnend")
  if (fmt == "wasm") out("\tend_function")
  for (x in use) if (!(x in def) && x !~ /^\.Lfunc_/ && x !~ /^\$func/) holes[x "_f" fk] = 1
}
END {
  if (fmt != "wasm") { n = 0; for (x in holes) { n++; if (n == 1) out(fmt == "elf" ? "\t.section .vdkhole,\"a\"" : "\t.data"); out(x ":"); out("\t.space 16") } }
  for (k = 1; k <= fk; k++) print start[k] "\t" ids[k] > mapf
}
