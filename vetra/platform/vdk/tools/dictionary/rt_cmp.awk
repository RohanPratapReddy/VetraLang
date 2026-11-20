# rt_cmp.awk : -v rows=FILE : compares assembled functions (stdin of the form name TAB hex TAB relocs) with harvested rows; prints id|variant|status|detail
# status: ok, bytes (prefix mismatch), relocs. The assembled function may carry alignment padding of the next function behind it; only the compiled length is compared.
function norm(r,   a, k, i, o, p) { k = split(r, a, ","); o = ""; for (i = 1; i <= k; i++) { split(a[i], p, ":"); o = o p[1] ":" p[2] "," } return o }
# equal outside the relocated fields (placeholder addends and holes depend on the layout of the chunk); enabled by RT_MASK_RELOC=1
function mask_ok(h, a, rel,   n, r, p, i, k, o, m) { if (ENVIRON["RT_MASK_RELOC"] != "1" || length(a) < length(h) && (length(h) - length(a) > 16 || substr(h, length(a) + 1) !~ /^0+$/)) return 0
  if (length(a) < length(h)) { h = substr(h, 1, length(a)) }  # zero tail: delay slot or alignment nop that the object listing attributes to the next symbol
  if (rel == "" && h == substr(a, 1, length(h))) return 1
  n = split(rel, r, ","); for (i = 1; i <= n; i++) { split(r[i], p, ":"); o = p[1] * 2; for (k = 1; k <= 8; k++) m[o + k] = 1 }
  for (i = 1; i <= length(h); i++) if (!(i in m) && substr(h, i, 1) != substr(a, i, 1)) return 0
  return 1 }
BEGIN { FS = "\t" }
{ h[$1] = $2; r[$1] = $3 }
END {
  FS = "|"
  while ((getline line < rows) > 0) { if (line ~ /^#/) continue; n = split(line, f, "|"); id = f[1]; fn = id; sub(/^.*\./, "", fn)
    if (!(fn in h)) { print id "|" f[3] "|missing|no function in the assembled object"; continue }
    ah = h[fn]; hx = f[5]
    if (substr(ah, 1, length(hx)) != hx && mask_ok(hx, ah, r[fn])) { if (norm(f[6]) == norm(r[fn])) { print id "|" f[3] "|ok|"; continue } }
    if (substr(ah, 1, length(hx)) != hx) { print id "|" f[3] "|bytes|compiled=" substr(hx, 1, 60) " assembled=" substr(ah, 1, 60) "|" ah "|" r[fn]; continue }
    if (norm(f[6]) != norm(r[fn])) { print id "|" f[3] "|relocs|compiled=" substr(norm(f[6]), 1, 60) " assembled=" substr(norm(r[fn]), 1, 60) "|" ah "|" r[fn]; continue }
    print id "|" f[3] "|ok|" }
}
