# merge.awk : merge the finding files into the final table.
# Usage: awk -f merge.awk -v gaps=gaps_dirs.lst -v docs=doc_files.lst -v passtag=PASSFILE finding1.tsv finding2.tsv ...
# Input rows: path line symbol kind severity method detail. Output (sorted by caller): id path line_or_symbol kind what severity owner_area ref pkg state found_by
BEGIN{ FS="\t"; OFS="\t"
  while ((getline l < gaps) > 0) G[l]=1
  while ((getline l < docs) > 0) D[l]=1
}
function mirror(p,   d, n, a, i) {      # code path -> directory in docs/.vetra that has a GAPS.md (walk up)
  d=p; sub(/\/[^\/]*$/,"",d); if (d==p) d=""
  while (d!="") { if (d in G) return "docs/.vetra/" d "/GAPS.md"; if (!sub(/\/[^\/]*$/,"",d)) break }
  return ""
}
function stddoc(d,   a,n,cat,mod) {
  n=split(d,a,"/")
  if (a[1]=="std" && n>=3) { cat=a[2]; mod=a[3]; gsub(/_/,"-",mod); if (("std/" cat "/std-" mod "-library.md") in D) return "docs/std/" cat "/std-" mod "-library.md" }
  if (a[1]=="engines" && n>=2) { mod=a[2]; gsub(/_/,"-",mod); if (("engines/" mod "-engine.md") in D) return "docs/engines/" mod "-engine.md" }
  return ""
}
function area(p,   a,n,t) {
  t=p
  if (t ~ /^docs\/\.vetra\//) sub(/^docs\/\.vetra\//,"",t)
  if (t ~ /^tests\/stdlib\//) { sub(/^tests\/stdlib\//,"std/",t) }
  else if (t ~ /^tests\/(platform|engines|non_std|cli|engine_controls)\//) sub(/^tests\//,"",t)
  n=split(t,a,"/")
  if (a[1]=="std") return (n>=3) ? a[1] "/" a[2] "/" a[3] : t
  if (a[1]=="platform") return (n>=3) ? a[1] "/" a[2] "/" a[3] : t
  if (a[1]=="engines" || a[1]=="non_std") return (n>=2) ? a[1] "/" a[2] : t
  if (a[1]=="cli" || a[1]=="engine_controls") return a[1]
  if (a[1]=="tests") return "tests/" a[2]
  if (a[1]=="docs") { return "ledger" }
  return t
}
function inflight(p, d,  t) {
  t=p; sub(/^docs\/\.vetra\//,"",t); sub(/^tests\/stdlib\//,"std/",t); sub(/^tests\//,"",t)
  if (t ~ /^platform\/vvm\/compression/ || t ~ /^platform\/vgr_gradient_store/ || t ~ /^platform\/vdk\/frontend/ || t ~ /^platform\/vdk\/compiler/) return 1
  if (p ~ /^docs\/engines\/ledger\/compress_sources\.tsv$/) return 1
  if (p == "tests/tools/rungs.table") return 1
  if (d ~ /(neural_blocks|content_classify|neural_mixing|neural_adapt|neural_seek|media_predict|wide_units|gradient_store)/) return 1
  return 0
}
function ledgerarea(p, d,   m) {
  if (p ~ /compress_sources/) return "platform/vvm/compression"
  if (p ~ /memory_safety/) return "engines/memory_safety"
  if (p ~ /vmem_store/) return "engines/vmem_succinct_store"
  if (p ~ /std\/ledger/) { if (match(d," in std/[a-z_]+/[a-z_]+")) { m=substr(d,RSTART+4,RLENGTH-4); return m } return "std/ledger" }
  return ""
}
{
  if (NF<7) next
  if ($1 ~ /platform\/vdk\/tools\/stub_audit\//) next          # the audit does not report on itself
  p=$1; ln=$2; sym=$3; kind=$4; sev=$5; meth=$6; det=$7
  key=p SUBSEP ln SUBSEP kind SUBSEP substr(sym,1,40)
  if (key in seen) { if (index(by[key], meth)==0) by[key]=by[key] "+" meth; next }
  seen[key]=1; by[key]=meth
  K[++nk]=key; P[key]=p; L[key]=ln; S[key]=sym; KD[key]=kind; SV[key]=sev; DT[key]=det
}
END{
  for (i=1;i<=nk;i++) {
    k=K[i]; p=P[k]
    ar=ledgerarea(p, DT[k]); if (ar=="") ar=area(p)
    ref=mirror(p); sd=stddoc(ar)
    if (p ~ /^docs\/std\/ledger/) ref=p "#" L[k]
    else if (p ~ /^docs\/engines\/ledger/) ref=p "#" S[k]
    else if (p ~ /^docs\/\.vetra\//) ref=p
    else if (p ~ /handlers\.table|rungs\.table|compiler_requests\.table|layout\.allow/) ref=p
    if (ref=="") ref=sd; else if (sd!="" && p !~ /^docs\//) ref=ref ";" sd
    pkg=ar; if (p ~ /^docs\/std\/ledger/ ) pkg="std ledger wave: " ar
    st=inflight(p, DT[k]) ? "in_flight" : "open"
    if (DT[k] ~ /neural_|content_classify|media_predict|wide_units|gradient_store/ && st=="open") st="in_flight"
    gsub(/[\t\n]/," ",DT[k]); gsub(/[\t\n]/," ",S[k])
    print p, L[k] ":" S[k], KD[k], DT[k], SV[k], ar, ref, pkg, st, by[k]
  }
}
