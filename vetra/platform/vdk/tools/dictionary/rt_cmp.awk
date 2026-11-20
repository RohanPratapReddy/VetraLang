# rt_cmp.awk : -v rows=FILE : compares assembled functions (stdin of the form name TAB hex TAB relocs) with harvested rows; prints id|variant|status|detail
# status: ok, bytes (prefix mismatch), relocs. The assembled function may carry alignment padding of the next function behind it; only the compiled length is compared.
function norm(r,   a, k, i, o, p) { k = split(r, a, ","); o = ""; for (i = 1; i <= k; i++) { split(a[i], p, ":"); o = o p[1] ":" p[2] "," } return o }
BEGIN { FS = "\t" }
{ h[$1] = $2; r[$1] = $3 }
END {
  FS = "|"
  while ((getline line < rows) > 0) { if (line ~ /^#/) continue; n = split(line, f, "|"); id = f[1]; fn = id; sub(/^.*\./, "", fn)
    if (!(fn in h)) { print id "|" f[3] "|missing|no function in the assembled object"; continue }
    ah = h[fn]; hx = f[5]
    if (substr(ah, 1, length(hx)) != hx) { print id "|" f[3] "|bytes|compiled=" substr(hx, 1, 60) " assembled=" substr(ah, 1, 60) "|" ah "|" r[fn]; continue }
    if (norm(f[6]) != norm(r[fn])) { print id "|" f[3] "|relocs|compiled=" substr(norm(f[6]), 1, 60) " assembled=" substr(norm(r[fn]), 1, 60) "|" ah "|" r[fn]; continue }
    print id "|" f[3] "|ok|" }
}
