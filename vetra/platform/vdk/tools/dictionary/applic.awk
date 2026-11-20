# applic.awk : applies(pairs, arch, os, cpu) -> 1 when a target (targets.table columns arch, os, features cpu) can use a row with this applicability list
function applies(pairs, ta, to, tc,   n, i, p, q, am, om) {
  if (pairs == "any") return 1
  if (pairs == "none" || pairs == "") return 0
  n = split(pairs, p, ",")
  for (i = 1; i <= n; i++) { split(p[i], q, ":")
    am = (q[1] == "any" || q[1] == ta || (q[1] == "x86_16" && ta == "x86_32") || (q[1] ~ /^amdgcn\./ && ta == "amdgcn" && q[1] == "amdgcn." tc))
    om = (q[2] == "any" || q[2] == to || (q[2] == "linux" && to == "android"))
    if (am && om) return 1 }
  return 0
}
