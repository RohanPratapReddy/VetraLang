# objrows.awk : llvm-objdump -d -r listing -> one line per function: name TAB hex TAB relocs
# -v le=1 (little endian words are printed as values and are reversed to memory order)
# -v symfile=FILE ("addr name" pairs; function starts of Mach-O objects, which carry no labels)
# relocs: off:type:symbol joined by commas, offsets relative to the first byte of the function.
function flush(   n) {
  if (macho) while (np > 0 && ptxt[np] ~ /^nop/) { hex = substr(hex, 1, length(hex) - length(parts[np])); np-- }
  np = 0
  if (name != "" && hex != "") print name "\t" hex "\t" rel
  name = ""; hex = ""; rel = ""
}
function rev(t,   r, i) { r = ""; for (i = length(t) - 1; i >= 1; i -= 2) r = r substr(t, i, 2); return r }
BEGIN {
  if (symfile != "") while ((getline l < symfile) > 0) { split(l, a, " "); sym[strtonum("0x" a[1])] = a[2] }
}
/file format mach-o/ { macho = 1 }
/^[0-9a-f]+ <.*>:$/ {
  if (!macho) { flush(); nm = $2; gsub(/^<|>:$/, "", nm); pending = nm; started = 0 }
  next
}
/\/\/ +[0-9A-F]+: +[0-9A-F]{8}( [0-9A-F]{8})* *$/ {
  # amdgpu listing: words are shown in a trailing comment
  line = $0; c = line; sub(/^.*\/\/ +/, "", c)
  addr = c; sub(/:.*/, "", addr); av = strtonum("0x" addr)
  w = c; sub(/^[0-9A-F]+: +/, "", w); n = split(tolower(w), tok, " ")
  if (pending == "") next
  if (!started) { flush(); name = pending; start = av; started = 1 }
  for (i = 1; i <= n; i++) hex = hex (le ? rev(tok[i]) : tok[i])
  last = av
  next
}
/^ *[0-9a-f]+:[ \t]+[0-9a-f][0-9a-f]+([ ]|\t)/ {
  line = $0
  addr = line; sub(/:.*/, "", addr); gsub(/ /, "", addr); av = strtonum("0x" addr)
  if (macho && (av in sym)) { flush(); pending = sym[av]; sub(/^_/, "", pending); started = 0 }
  if (pending == "") next
  if (!started) { flush(); name = pending; start = av; started = 1 }
  f = line; sub(/^ *[0-9a-f]+:[ \t]+/, "", f); sub(/\t.*/, "", f); sub(/ +$/, "", f)
  n = split(f, tok, " ")
  ih = ""
  for (i = 1; i <= n; i++) {
    t = tok[i]
    if (length(t) > 2 && le) t = rev(t)
    ih = ih t
  }
  hex = hex ih; np++; parts[np] = ih; ptxt[np] = line; sub(/^[^\t]*\t+/, "", ptxt[np])
  last = av
  next
}
/^\t+[0-9a-f]+: +[A-Za-z_0-9*]+/ {
  if (name == "") next
  l = $0; sub(/^\t+/, "", l)
  off = l; sub(/:.*/, "", off)
  rest = l; sub(/^[0-9a-f]+: +/, "", rest)
  ty = rest; sub(/[ \t].*/, "", ty)
  sy = rest; sub(/^[^ \t]+[ \t]*/, "", sy); sub(/[-+]0x[0-9a-f]+$/, "", sy)
  o = strtonum("0x" off) - start
  rel = rel (rel == "" ? "" : ",") o ":" ty ":" sy
  next
}
/^\t+[A-Z0-9_]*RELOC[A-Z0-9_]*\t/ {
  if (name == "") next
  l = $0; sub(/^\t+/, "", l)
  ty = l; sub(/\t.*/, "", ty)
  sy = l; sub(/^[^\t]*\t/, "", sy)
  rel = rel (rel == "" ? "" : ",") (last - start) ":" ty ":" sy
  next
}
END { flush() }
